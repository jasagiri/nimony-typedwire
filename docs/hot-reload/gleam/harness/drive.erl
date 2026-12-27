%% Runs in the node that has release 1. release_handler installs release 2,
%% goes back to 1, and installs 2 and then 3 (the misfit). One OS process.
%% With NOSWAP=1 nothing is installed: the test has to fail then.
-module(drive).
-export([main/0]).

main() ->
    try run() of
        ok -> halt(0)
    catch
        C:R:S ->
            io:format(standard_error, "~p:~p ~p~n", [C, R, S]),
            halt(1)
    end.

run() ->
    %% A counter outside the replaced module; the module counts in it at each step.
    elsewhere = ets:new(elsewhere, [named_table, public]),
    true = ets:insert(elsewhere, {n, 0}),
    ok = application:start(demo),
    {ok, Counter} = application:get_env(demo, counter),
    Loops = list_to_atom(os:getenv("LOOPS")),
    io:format("erlang/otp: ~s~n", [otp()]),
    Pid = whereis(demo_counter),
    Os = os:getpid(),
    _Local = spawn(Loops, loop_local, [self()]),
    _Qualified = spawn(Loops, loop_qualified, [self()]),
    [old] = tags(local),
    [old] = tags(qualified),
    _ = step(),
    {old, N1, 5, _} = step(),
    E1 = elsewhere(),
    Cart = gen_server:call(demo_counter, get_cart),

    install("2"),
    {new, N2, Price, Discount} = must(new),
    Pid = whereis(demo_counter),
    Os = os:getpid(),
    E2 = elsewhere(),
    State = case {N2 =:= N1 + 1, E2 =:= E1 + 1 andalso Price =:= 5} of
                {true, true} -> "yes";
                {false, true} -> "partly";
                _ -> "no"
            end,
    say("keeps-state", State,
        "release upgrade, same process: the counter that init/1 of the replaced module starts at 0 "
        "went on from ~0p to ~0p, the one in an ETS table from ~0p to ~0p, price ~0p",
        [N1, N2, E1, E2, Price]),

    Old = try Counter:discount(Cart) of V -> {has, V} catch error:E -> {raises, element_or(E)} end,
    case {Old, Discount} of
        {{has, _}, _} -> say("new-fields", "yes", "the old object has the field", []);
        {{raises, Why}, 1} ->
            say("new-fields", "partly",
                "only what code_change/3 converts by hand: the object in the server state got "
                "the field, a copy made before the upgrade raises ~0p", [Why]);
        {_, _} -> say("new-fields", "no", "old object: ~0p, state: ~0p", [Old, Discount])
    end,

    Local = tags(local),
    Qualified = tags(qualified),
    Loop = case {Local, Qualified} of
               {[new], [new]} -> "yes";
               {_, [new]} -> "partly";
               _ -> "no"
           end,
    say("loop-moves-on", Loop,
        "only a loop that calls itself with the module name: that one runs ~0p, the one with a "
        "local call still runs ~0p", [Qualified, Local]),

    install("1"),
    {old, N3, P3, _} = must(old),
    Pid = whereis(demo_counter),
    Back = N3 > N2 andalso P3 =:= 5,
    install("2"),
    {new, N4, _, _} = must(new),
    Pid = whereis(demo_counter),

    Result = install_result("3"),
    Misfit = case Result of
                 ok ->
                     {misfit, _, Kept, _} = must(misfit),
                     Fresh = Counter:price(Counter:new_cart()),
                     Kept = 5,
                     true = Fresh =/= Kept,
                     {"no", io_lib:format("installed: price is ~0p in the old object and ~0p in a "
                                          "new one", [Kept, Fresh])};
                 {error, Reason} ->
                     {new, N5, _, _} = step(),
                     true = N5 > N4,
                     {"yes", io_lib:format("refused: ~0p", [Reason])}
             end,
    say("refuses-misfit", element(1, Misfit), "~s", [element(2, Misfit)]),
    say("way-back", yes_no(Back),
        "release downgrade with release_handler:install_release: the old code ran again, the "
        "counter at ~0p, price ~0p", [N3, P3]),
    ok.

step() -> gen_server:call(demo_counter, step).

elsewhere() -> ets:lookup_element(elsewhere, n, 2).

must(Tag) ->
    case step() of
        {Tag, _, _, _} = R -> R;
        R -> error({the_code_did_not_arrive, Tag, R})
    end.

install(Vsn) -> ok = install_result(Vsn).

install_result(Vsn) ->
    case os:getenv("NOSWAP") of
        "1" -> ok;
        _ ->
            Rel = filename:absname("releases/" ++ Vsn ++ "/demo.rel"),
            Known = [V || {_, V, _, _} <- release_handler:which_releases()],
            case lists:member(Vsn, Known) of
                true -> ok;
                false ->
                    {ok, Vsn} = release_handler:set_unpacked(
                                  Rel, [{demo, Vsn, filename:absname("lib")}]),
                    case Vsn of
                        "1" -> ok;
                        _ -> {ok, _} = file:copy("releases/" ++ Vsn ++ "/relup.made",
                                                 "releases/" ++ Vsn ++ "/relup"), ok
                    end
            end,
            case release_handler:install_release(Vsn) of
                {ok, _, _} -> ok;
                Other -> {error, Other}
            end
    end.

%% The tags that a loop sends in 0.3 s, after the old messages are dropped.
tags(Which) ->
    drop(Which),
    timer:sleep(300),
    case lists:usort(collect(Which)) of
        [] -> error({the_loop_stopped, Which});
        L -> L
    end.

drop(Which) -> _ = collect(Which), ok.

collect(Which) ->
    receive
        {Which, Tag} -> [Tag | collect(Which)]
    after 0 -> []
    end.

element_or(Error) when is_tuple(Error) -> element(1, Error);
element_or(Error) -> Error.

yes_no(true) -> "yes";
yes_no(false) -> "no".

say(Key, Answer, Format, Args) ->
    io:format("~s\t~s\t~s~n", [Key, Answer, io_lib:format(Format, Args)]).

otp() ->
    File = filename:join([code:root_dir(), "releases", erlang:system_info(otp_release), "OTP_VERSION"]),
    {ok, V} = file:read_file(File),
    string:trim(V).

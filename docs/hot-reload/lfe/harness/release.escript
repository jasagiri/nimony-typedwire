#!/usr/bin/env escript
%% Makes three releases of the application "demo" from build/1, build/2, build/3:
%% .app, .appup, .rel and relup files, and the RELEASES file for release 1.
%%   release.escript COUNTER_MODULE LOOPS_MODULE

main([Counter0, Loops0]) ->
    Counter = list_to_atom(Counter0),
    Loops = list_to_atom(Loops0),
    {ok, Cwd} = file:get_cwd(),
    Rel = filename:join(Cwd, "releases"),
    Lib = filename:join(Cwd, "lib"),
    Env = [{counter, Counter}],
    lists:foreach(fun(N) -> app(N, Lib, Rel, Env, Counter, Loops) end, ["1", "2", "3"]),
    Path = [{path, [filename:join(Lib, "demo-*/ebin")]}],
    lists:foreach(
      fun(N) ->
          Dir = filename:join(Rel, N),
          ok = systools:make_script(name(Rel, N), [{outdir, Dir} | Path]),
          {ok, _} = file:copy(name(Rel, N) ++ ".boot", filename:join(Dir, "start.boot"))
      end, ["1", "2", "3"]),
    lists:foreach(
      fun({New, Old}) ->
          ok = systools:make_relup(name(Rel, New), [name(Rel, Old)], [name(Rel, Old)],
                                   [{outdir, filename:join(Rel, New)} | Path])
      end, [{"2", "1"}, {"3", "2"}]),
    ok = release_handler:create_RELEASES(code:root_dir(), Rel,
                                         name(Rel, "1") ++ ".rel", [{demo, "1", Lib}]).

name(Rel, N) -> filename:join([Rel, N, "demo"]).

app(N, Lib, Rel, Env, Counter, Loops) ->
    Ebin = filename:join([Lib, "demo-" ++ N, "ebin"]),
    ok = filelib:ensure_path(Ebin),
    Beams = filelib:wildcard("build/" ++ N ++ "/*.beam") ++ filelib:wildcard("harness/*.beam"),
    Modules = [begin
                   {ok, _} = file:copy(B, filename:join(Ebin, filename:basename(B))),
                   list_to_atom(filename:basename(B, ".beam"))
               end || B <- Beams],
    write(filename:join(Ebin, "demo.app"),
          {application, demo, [{description, "demo"}, {vsn, N}, {modules, Modules}, {registered, [demo_sup]},
                               {applications, [kernel, stdlib, sasl]},
                               {mod, {demo_app, []}}, {env, Env}]}),
    case N of
        "1" -> ok;
        _ ->
            Before = integer_to_list(list_to_integer(N) - 1),
            Steps = [{update, Counter, {advanced, []}}, {load_module, Loops}],
            write(filename:join(Ebin, "demo.appup"), {N, [{Before, Steps}], [{Before, Steps}]})
    end,
    Apps = [{A, vsn(A)} || A <- [kernel, stdlib, sasl]] ++ [{demo, N}],
    Dir = filename:join(Rel, N),
    ok = filelib:ensure_path(Dir),
    write(name(Rel, N) ++ ".rel",
          {release, {"demo", N}, {erts, erlang:system_info(version)}, Apps}),
    write(filename:join(Dir, "sys.config"), [{sasl, [{releases_dir, Rel}]}, {demo, Env}]).

vsn(App) ->
    _ = application:load(App),
    {ok, V} = application:get_key(App, vsn),
    V.

write(File, Term) -> ok = file:write_file(File, io_lib:format("~p.~n", [Term])).

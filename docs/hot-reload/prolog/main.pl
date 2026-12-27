% One process for all questions. The file of the module is replaced and make/0
% loads it again. With NOSWAP=1 nothing is replaced: the test has to fail then.
:- initialization(main, main).

say(Key, Answer, Format, Args) :-
    format("~w\t~w\t", [Key, Answer]),
    format(Format, Args),
    nl,
    flush_output.

swap(Version, Tag) :-
    (   getenv('NOSWAP', '1')
    ->  true
    ;   sleep(1.1),            % make/0 compares modification times
        atom_concat(Version, '/counter.pl', Source),
        copy_file(Source, 'work/counter.pl'),
        make
    ),
    counter:step(Now),
    (   Now == Tag
    ->  true
    ;   format(user_error, "the new code did not arrive: ~w, running ~w~n", [Version, Now]),
        halt(1)
    ).

% The tags that a loop sends in 0.3 s, after the old messages are dropped.
tags(Queue, Which, Tags) :-
    drop(Queue, Which),
    sleep(0.3),
    collect(Queue, Which, All),
    sort(All, Tags),
    (   Tags == []
    ->  format(user_error, "a loop stopped: ~w~n", [Which]), halt(1)
    ;   true
    ).

drop(Queue, Which) :- collect(Queue, Which, _).

collect(Queue, Which, [Tag|Tags]) :-
    Message =.. [Which, Tag],
    thread_get_message(Queue, Message, [timeout(0)]),
    !,
    collect(Queue, Which, Tags).
collect(_, _, []).

:- dynamic elsewhere/1.
elsewhere(0).

% The counter of the replaced file, the same without its guard, and the one here.
counts(Own, Unguarded, Elsewhere) :-
    counter:own(Own),
    flag(unguarded, Unguarded, Unguarded),
    elsewhere(Elsewhere).

main :-
    current_prolog_flag(version_data, swi(Major, Minor, Patch, _)),
    format("swi-prolog: ~w.~w.~w~n", [Major, Minor, Patch]),
    current_prolog_flag(pid, Process),
    make_directory_path(work),
    copy_file('v1/counter.pl', 'work/counter.pl'),
    use_module('work/counter'),
    message_queue_create(Recursive),
    message_queue_create(Repeating),
    thread_create(counter:loop_rec(Recursive), _, [detached(true)]),
    thread_create(counter:loop_repeat(Repeating), _, [detached(true)]),
    tags(Recursive, rec, [old]),
    tags(Repeating, rep, [old]),
    counter:default_cart(Cart),           % the object of the first version
    counter:step(old),
    counter:step(old),

    counts(Own0, Unguarded0, Before),
    swap(v2, new),
    counts(Own1, Unguarded1, After),
    counter:cart_price(Cart, Price),
    current_prolog_flag(pid, Same),
    (   \+ ( Same == Process, After =:= Before + 1, Price == 5 ) -> Keeps = no
    ;   Own1 =:= Own0 + 1 -> Keeps = yes
    ;   Keeps = partly
    ),
    say('keeps-state', Keeps,
        "make/0 in the same process: a counter that the file starts with a guarded assertz went on from ~w to ~w (one set by a plain flag/3 directive went from ~w to ~w), the one outside the file from ~w to ~w, price ~w",
        [Own0, Own1, Unguarded0, Unguarded1, Before, After, Price]),

    tags(Recursive, rec, FromRecursive),
    tags(Repeating, rep, FromRepeating),
    (   FromRecursive == [new], FromRepeating == [new] -> Loop = yes
    ;   FromRecursive == [new] -> Loop = partly
    ;   Loop = no
    ),
    say('loop-moves-on', Loop,
        "only a loop that calls its predicate again: the recursive loop runs ~w, the repeat loop still runs ~w",
        [FromRecursive, FromRepeating]),

    swap(fields, fields),
    counter:default_cart(Fresh),
    counter:cart_discount(Fresh, 1),
    (   catch(counter:cart_discount(Cart, _), _, fail) -> Field = yes ; Field = no ),
    (   counter:cart_price(Cart, _) -> Read = 'the new accessors read it'
    ;   Read = 'even cart_price/2 of the new version fails on it'
    ),
    say('new-fields', Field,
        "the cart made before is still ~q, a new one is ~q, and ~w", [Cart, Fresh, Read]),

    counts(O1, _, N1),
    swap(v1, old),
    counts(O2, _, N2),
    counter:cart_price(Cart, BackPrice),
    O2 =:= O1 + 1, N2 =:= N1 + 1, BackPrice == 5,
    say('way-back', partly,
        "no rollback command: the old source file put back and make/0 ran the old code again, with the counters at ~w and ~w and price ~w",
        [O2, N2, BackPrice]),

    swap(misfit, misfit),
    counter:default_cart(Misfit),
    Misfit \= Cart,
    say('refuses-misfit', no,
        "loaded without any message: the object made before is ~q, a new one is ~q", [Cart, Misfit]).

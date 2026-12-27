:- module(counter, [step/1, loop_rec/1, loop_repeat/1, default_cart/1, cart_price/2, cart_discount/2]).
:- use_module(library(record)).

:- record cart(price:string="5 EUR", discount:integer=1).

%   Two counters that this file starts at 0. own/1 is asserted only if it is not
%   there yet, so a reload leaves it alone. The flag is set at every load.
:- dynamic own/1.
:- ( own(_) -> true ; assertz(own(0)) ).
:- flag(unguarded, _, 0).

%!  step(-Tag) is det.  Also counts in a clause of the program, outside this file.
step(misfit) :-
    retract(own(N0)),
    N is N0 + 1,
    assertz(own(N)),
    flag(unguarded, U, U + 1),
    retract(user:elsewhere(E0)),
    E is E0 + 1,
    assertz(user:elsewhere(E)).

%   A loop made of a recursive call, the usual way in Prolog.
loop_rec(Queue) :-
    thread_send_message(Queue, rec(misfit)),
    sleep(0.01),
    loop_rec(Queue).

%   A failure driven loop: it never calls its own predicate again.
loop_repeat(Queue) :-
    repeat,
    thread_send_message(Queue, rep(misfit)),
    sleep(0.01),
    fail.

-module(loops).
-export([loop_local/1, loop_qualified/1]).

loop_local(To) ->
    To ! {local, new},
    timer:sleep(10),
    loop_local(To).

loop_qualified(To) ->
    To ! {qualified, new},
    timer:sleep(10),
    loops:loop_qualified(To).

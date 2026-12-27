-module(counter).
-behaviour(gen_server).
-export([start_link/0, init/1, handle_call/3, handle_cast/2, code_change/3]).
-export([new_cart/0, price/1, discount/1]).

-record(cart, {price = 5, discount = 1}).
-record(state, {count = 0, cart = #cart{}}).

start_link() -> gen_server:start_link({local, demo_counter}, counter, [], []).

init([]) -> {ok, #state{}}.

new_cart() -> #cart{}.

price(#cart{price = P}) -> P.

discount(#cart{discount = D}) -> D.

handle_call(step, _From, #state{count = N, cart = C} = S) ->
    ets:update_counter(elsewhere, n, 1),
    {reply, {new, N + 1, element(2, C), discount_of(C)}, S#state{count = N + 1}};
handle_call(get_cart, _From, S) ->
    {reply, S#state.cart, S}.

%% The object in the state may still have the old shape.
discount_of(#cart{discount = D}) -> D;
discount_of(_) -> none.

handle_cast(_Msg, S) -> {noreply, S}.

%% Up adds the field to the object in the state, down takes it away again.
code_change(_Vsn, {state, N, {cart, P}}, _Extra) -> {ok, #state{count = N, cart = #cart{price = P}}};
code_change({down, _}, {state, N, {cart, P, _}}, _Extra) -> {ok, {state, N, {cart, P}}}.

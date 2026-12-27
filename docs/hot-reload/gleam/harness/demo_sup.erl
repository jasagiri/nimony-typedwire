-module(demo_sup).
-behaviour(supervisor).
-export([start_link/0, init/1]).

start_link() -> supervisor:start_link({local, demo_sup}, demo_sup, []).

init([]) ->
    {ok, Counter} = application:get_env(demo, counter),
    Child = #{id => counter, start => {Counter, start_link, []}, modules => [Counter]},
    {ok, {#{}, [Child]}}.

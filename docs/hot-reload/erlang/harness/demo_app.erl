%% The application around the two modules under test: release handling needs a
%% supervision tree to find the processes that use a module.
-module(demo_app).
-behaviour(application).
-export([start/2, stop/1]).

start(_Type, _Args) -> demo_sup:start_link().

stop(_State) -> ok.

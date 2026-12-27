#!/bin/bash
set -eu
export ERL_LIBS=/opt/lfe
# lfe_comp in one node: lfec took more than 30 s for each file without a network.
mkdir -p build/1 build/2 build/3
erl -noshell -pa /opt/lfe/ebin -eval '
  [{ok, _, _} = lfe_comp:file(F, [return, {outdir, Out}]) || {V, Out} <- [{"v1", "build/1"},
     {"v2", "build/2"}, {"misfit", "build/3"}], F <- filelib:wildcard(V ++ "/*.lfe")],
  halt().' >&2
echo "lfe: $(erl -noshell -eval '{ok, [{application, lfe, P}]} = file:consult(code:where_is_file("lfe.app")), io:format("~s", [proplists:get_value(vsn, P)]), halt().')"
exec bash harness/run-release.sh counter loops -pa /opt/lfe/ebin

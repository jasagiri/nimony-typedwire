# Programs that change while they run

The sources of the videos 15 to 17 in [the pull request for live reload](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263). It needs a nimony with `nifexec`, which that pull request adds. Linux x86-64 and macOS arm64.

```sh
examples/live/demo.sh <bin directory with nimony, nifasm and nifexec>            # all three
examples/live/demo.sh <bin directory with nimony, nifasm and nifexec> upgrade    # one of them
```

`demo.sh` starts the programs in a temporary directory, reloads them, prints what they say, and fails if they say something else than in the video. It uses the ports 7071 to 7073 and 7399 of this machine.

| Directory | What changes | What stays |
|---|---|---|
| `upgrade` (15) | Accounts are counted in cents instead of euros. `step2.nim` forgets the conversion and cannot read the state, `step3.nim` has it. | The state in the `Slot`: 12 euros become 1200 cents, the days go on |
| `learns` (16) | The server gets the computation `square` (`step2.nim`). | The connection of `client.nim`, which has been asking for it |
| `rollout` (17) | Three workers get a new version, one after the other. `step2.nim` (version 2) rounds differently and is taken back, `step3.nim` (version 3) goes to all. | The three connections of `client.nim` |

- Each `step` is the whole program. A reload means: put the next step in the place of the source and run `nifexec reload`.
- `rollout` uses `examples/roll.nim`. `change.sh` is the command that brings a version to a worker. Between machines it would do that over `ssh`.
- To build a program yourself, pass `--path:<this repository>/src`.

# Video 17: three programs, one after the other, and back when it is wrong

Video 17 in [the comment on nimony#3651](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263).

[Explained on one page](explained/README.md), with a figure and what was printed in the video ([Japanese](explained/README.ja.md)); `explained/dist/` has it as HTML.

| File | In the video |
|---|---|
| `client.nim` | Connected to all three workers, asks for their version and for 9.95 with tax |
| `step1.nim` | Version 1 of the worker: 1094 |
| `step2.nim` | Version 2 rounds differently, 1095: the first worker gets version 1 back |
| `step3.nim` | Version 3, the same answers as version 1: it goes to all three |
| `change.sh` | Brings a version to a worker |

The command `roll` is [`examples/roll.nim`](../../roll.nim).
`../demo.sh <bin directory with nimony, nifasm and nifexec> rollout` runs it. More: [the other two](../README.md).

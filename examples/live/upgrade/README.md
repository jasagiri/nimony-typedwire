# Video 15: change the types, keep the state

Video 15 in [the comment on nimony#3651](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263).

[Explained on one page](explained/README.md), with a figure and what was printed in the video ([Japanese](explained/README.ja.md)); `explained/dist/` has it as HTML.

| File | In the video |
|---|---|
| `step1.nim` | The program as it is started: accounts in euros |
| `step2.nim` | The new types, in cents, without a conversion: the state cannot be read, the program runs on |
| `step3.nim` | With `upgrade`: 12 euros become 1200 cents, the days go on |

`../demo.sh <bin directory with nimony, nifasm and nifexec> upgrade` runs it. More: [the other two](../README.md).

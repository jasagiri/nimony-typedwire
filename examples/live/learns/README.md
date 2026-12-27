# Video 16: a server learns something while a client is connected

Video 16 in [the comment on nimony#3651](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263).

[Explained on one page](explained/README.md), with a figure and what was printed in the video ([Japanese](explained/README.ja.md)); `explained/dist/` has it as HTML.

| File | In the video |
|---|---|
| `client.nim` | Asks for `twice` and `square` over one connection, all the time |
| `step1.nim` | The server as it is started: it has no `square` |
| `step2.nim` | The server with `square`: the client gets 144 |

`../demo.sh <bin directory with nimony, nifasm and nifexec> learns` runs it. More: [the other two](../README.md).

# How the languages were tested

Each language has a directory of its own, and its `README.md` is the page of the language. For a language that we could run, the directory also has everything that is needed to do it again.

    docs/hot-reload/run.sh python     # needs podman or docker, or only a shell if there is a setup.sh

| File | What it is |
|---|---|
| `README.md` | the page of the language |
| `Containerfile` | the image with the runtime, with its version written out |
| `setup.sh` | instead of the `Containerfile`: installs the runtime below `$PREFIX`, without root |
| `v1/`, `v2/`, ... | the program before and after the change; other names say what is changed |
| `test.sh` | starts the program, replaces its code while it runs, and prints one line for each question |
| `result.txt` | what the last run printed, with the versions and the system. Written by `run.sh` |

## The five questions

The program counts, and it has an object that the first version made. It is one process from the beginning to the end of a test: one that was started again has not kept anything.

| Key | What the test does | "yes" |
|---|---|---|
| `keeps-state` | replaces a function after a counter has moved that the replaced file itself starts at 0, and one that lives elsewhere | the new code runs, and both counters and the object go on from where they were |
| `new-fields` | adds a field to the type of the object | the object made before has the field, with no code written for it |
| `loop-moves-on` | changes the body of a loop that never returns and that is not told of the change | the loop runs the new body |
| `refuses-misfit` | changes the type of a field that the object has | the change is refused and the program goes on as before, or the new code can never meet the old object |
| `way-back` | returns to the version before with what the language or tool has for that | the old code runs again with the state of now |

"Meant for production" is not a question for a test.

## Where the line is

- `keeps-state`: `partly` if only the counter elsewhere goes on, because the replaced file runs again from its top. A way of the language to prevent that, such as `defvar`, counts as `yes` when the test uses it; the third column names it. To put the counter into memory that the host owns is not such a way: then it is the counter elsewhere.
- `loop-moves-on`: this is about the loop itself. `partly` if it moves on only when it is written for that, as in Erlang with `?MODULE:loop()`. That a function which the loop calls is new in the next round is so nearly everywhere. It does not count, and the third column can say so. Nor does a round that something else starts, such as an event loop, a timer, a task or a trampoline: that is again a function which is called by its name, and any language with a timer can do it. What counts is a loop that goes to its own next round, by a tail call that does not grow the stack.
- `way-back`: `yes` for a command or call that is made for it. `partly` if the only way is to load the old source again, as in nimony. `no` if the state is lost by it.
- These lines hold for all languages, nimony too.

## Rules

- A line is `KEY<tab>ANSWER<tab>WHAT WAS SEEN`, with `yes`, `partly`, `no` or `not tested`. `test.sh` finds the answer from the output of the program; it does not have it written in.
- `partly` needs the condition in the third column. `not tested` needs the reason.
- Every test first sees the old behavior and then the new one. If the new code did not arrive at all, that is an error of the test and not a "no".
- A test uses the way that the page of the language describes as the one that keeps the most state.
- `test.sh` ends by itself and runs without a network.

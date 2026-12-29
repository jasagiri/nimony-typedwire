# Hot reload in Elm

[All languages](../README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Elm 0.19.1, elm-watch 1.2.9 and Node.js 26.15.1. `elm-watch hot` compiles the saved file and its client swaps the code in a Node.js process, not in a browser. The program is a `Platform.worker`. `docs/hot-reload/run.sh elm` does it again, and the program and its versions are in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | While `init` gave the same value, the counter that the program starts at 0 and a counter outside it went on under the new `update`, and the record kept `price` 5. |
| `new-fields` | no | With a field added to the record, elm-watch asked for a full reload. In a browser that starts the model anew. |
| `loop-moves-on` | no | A chain of tasks that never ends went on with its old body, while `update` was already the new one. |
| `refuses-misfit` | partly | A change of `price` from Int to String, which changes the value of `init`, asked for a full reload. A field that `init` leaves `Nothing`, changed from `Maybe Int` to `Maybe String`, was swapped in without a message, and the new code read the old number. |
| `way-back` | partly | Saving the old file again was one more swap, with the state of now. There is no command for it. |

Where this differs from the text below: keeping state is "yes" for a change that leaves `init` alone, and going back is possible by saving the old file, so it is not "no". The slip that elm-watch documents was seen.

Not tried: a browser, elm-hot and a `Browser` program with a view.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | model kept while init is unchanged |
| Changed types get new fields | no | field changes reload the page |
| A running loop moves on | no | a running task chain keeps old code |
| Refuses what does not fit | partly | many misfits reload; some slip through |
| Way back | partly | save the old file again |
| Meant for production | no | development tools only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| elm-watch hot mode | third party |  | Recompiles and swaps the code in the browser, falling back to a full page reload when init differs [^1][^2]. | 1.2.9, 13 Oct (year not shown) [^1] |
| elm-hot | third party | replaces code, keeps state | Code swapping infrastructure for Elm 0.19 that dev servers can inject [^3]. | npm 1.1.6, published 2021-01-27 [^3] |
| Elm Reactor hot swapping (historical) | official tool | replaces code, keeps state | In 2014 the official reactor swapped code and replayed recorded events [^4]. | described for Elm Platform 0.13, 2014 [^4] |

## How it works

- The current tools read are third party and inject new compiled code into the running browser page [^1][^2][^3].
- elm-watch runs the new init and compares it with the old result; if they differ, it reloads the whole page and says why [^2].
- Otherwise the model stays and the new update and view take over [^2].
- The earlier official approach relied on state being immutable data kept apart from pure functions [^5].

## Details

- **What is replaced**: The whole compiled program; the model is carried over [^2][^3].
- **State**: The model is kept while init gives the same result, and DOM state such as scroll also stays [^2].
- **Changed types**: No migration: elm-watch reloads the page if init adds, removes or renames record fields. Some custom type changes slip through and can fail later [^2].
- **Calls and loops in progress**: Not documented for tasks, timers or requests in flight [^2][^3].
- **Old and new code together**: Not documented. elm-hot describes deleting the old Elm object and evaluating the new code [^3].
- **Unsafe changes**: Often a full reload; some model or message type changes can crash later [^2].
- **Way back**: No code rollback is documented. The 2014 debugger could step back through state history [^4].
- **Production**: Development: elm-watch injects hot reloading only in its hot command [^2].
- **Platforms**: Browser; elm-watch needs Node.js 16 or later [^1].

## Where Elm is ahead

- Pure functions and immutable state make it easy to swap logic and keep the model [^5].
- When init no longer matches, elm-watch reloads and prints the reason [^2].

## Where nimony is ahead

- nimony adds fields to a global object and keeps its value; elm-watch reloads the page on such a change [^2].
- nimony refuses unsafe type changes before applying them; elm-watch says some slip through [^2].

## Sources

[^1]: [elm-watch repository and releases](https://github.com/lydell/elm-watch), 1.2.9
[^2]: [elm-watch: hot reloading](https://lydell.github.io/elm-watch/hot-reloading/)
[^3]: [elm-hot repository](https://github.com/klazuka/elm-hot), 1.1.6
[^4]: [Time travel made easy (official site source)](https://github.com/elm/elm-lang.org/blob/master/pages/news/time-travel-made-easy.elm), 2014-09-24
[^5]: [Interactive programming (official site source)](https://github.com/elm/elm-lang.org/blob/master/pages/news/interactive-programming.elm), 2013-09-05

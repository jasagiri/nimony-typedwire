# Hot reload in Elm

[All languages](README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | model kept if init is unchanged |
| Changed types get new fields | no | field changes reload the page |
| A running loop moves on | unknown | not documented |
| Refuses what does not fit | partly | many misfits reload; some slip through |
| Way back | no | no code rollback documented |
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

# Hot reload in ReScript

[All languages](../README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with ReScript 12.3.1, Vite 8.4.6, `@vitejs/plugin-react` 6.4.0, React 19.3.1 and Node.js 26.15.1. `rescript watch` compiles the saved file, and an unchanged Vite dev server applies React Fast Refresh to a page that happy-dom 21.0.4 loads in place of a browser. `docs/hot-reload/run.sh rescript` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | when the module hands its value on in import.meta.hot.data (through %raw): that counter went on from 31 to 64 and the one in React state from 30 to 62; a plain ref of the module starts again (31 to 31) |
| `new-fields` | no | a new object has the field discount, the object made before has only price |
| `loop-moves-on` | no | a running while loop goes on with the old body; a loop that calls itself by name again after an await (globalThis.again()) does get the new one, but the event loop starts that round, so it does not count |
| `refuses-misfit` | no | accepted without a message: price is a number in the object made before and a string in a new one |
| `way-back` | partly | no command: saving the old file is one more update, the counter in React state at 66 |

Also seen while the test was made:

- When the initial value written inside `useState(...)` changed, the component's state started again, without a message.
- A component that renders no JSX was not fast refreshed: the page was loaded again. So was one compiled with the suffix `.res.js`; the project template uses `.res.mjs`.

Where this differs from the pages read:

- Nothing in what was run contradicts them.

Not tried: a real browser.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | values handed over in hot.data stay |
| Changed types get new fields | no | old values are left as they were |
| A running loop moves on | no | the running loop keeps the old body |
| Refuses what does not fit | no | a changed record is accepted silently |
| Way back | partly | save the old file again |
| Meant for production | no | development only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| rescript watch with Vite and React Fast Refresh | third party | replaces code, keeps state | The compiler rebuilds .res files and Vite hot replaces the generated JavaScript modules [^1][^2]. | ReScript v12.3.1, 2026-08-24; create-rescript-app 1.12.1 [^3][^1] |
| rescript watch | official tool | loads new code, new state | Rebuilds on file changes; by itself it does not replace code in a running program [^2]. | build system introduced in v12 [^2] |

## How it works

- The project template pairs ReScript with Vite, the React plugin and React 19 [^1].
- Vite ignores .res files, so the refresh happens after the compiler writes new JavaScript [^1].
- Fast Refresh needs modules that export only components, so the template advises an interface file for each source file [^1].
- State rules are then those of React Fast Refresh [^4].

## Details

- **What is replaced**: A generated JavaScript module [^1].
- **State**: React Hook state is kept when Hook order and arguments are unchanged; the module itself runs again [^4].
- **Changed types**: Records compile to plain JavaScript objects; no migration of existing values is documented [^5].
- **Calls and loops in progress**: Not documented for loops and calls in progress [^1][^4].
- **Old and new code together**: Not documented for ReScript; Vite does not swap the originally imported module [^6].
- **Unsafe changes**: Exporting values that are not components disables Fast Refresh for that file, with a console message [^1].
- **Way back**: Not documented in the sources below.
- **Production**: Development: Fast Refresh is a development feature [^4].
- **Platforms**: Web through Vite, per the project template [^1].

## Where ReScript is ahead

- A ready project template with React Fast Refresh, so UI edits can keep component state [^1][^4].

## Where nimony is ahead

- nimony keeps globals and heap without depending on a UI framework; the state rules found for ReScript are those of React [^4].
- nimony adds fields to a live global object; ReScript records are plain JavaScript objects with no documented migration [^5].

## Sources

[^1]: [create-rescript-app (Vite template)](https://github.com/rescript-lang/create-rescript-app), 1.12.1
[^2]: [ReScript: build overview](https://rescript-lang.org/docs/manual/build-overview), v12
[^3]: [ReScript latest release](https://github.com/rescript-lang/rescript/releases/latest), v12.3.1
[^4]: [React Native: Fast Refresh](https://reactnative.dev/docs/fast-refresh), 2026-12-09
[^5]: [ReScript: records](https://rescript-lang.org/docs/manual/record)
[^6]: [Vite: HMR API](https://vite.dev/guide/api-hmr), v8.4.6

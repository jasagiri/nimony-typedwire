# Hot reload in ReScript

[All languages](README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | React Hook state, when safe |
| Changed types get new fields | unknown | no migration documented |
| A running loop moves on | unknown | not documented |
| Refuses what does not fit | partly | unsuitable modules lose Fast Refresh |
| Way back | unknown | not documented |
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

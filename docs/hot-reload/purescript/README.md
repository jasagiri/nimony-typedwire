# Hot reload in PureScript

[All languages](../README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with PureScript 0.15.17, Node.js 26.15.1 and Vite 8.4.6. `purs` compiles the saved file, and Vite HMR is applied by Vite's module runner in a Node.js process, not in a browser. The host accepts the new version of the module. No PureScript package is used. `docs/hot-reload/run.sh purescript` does it again, and the program and its versions are in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The counter that the host holds went on under the new module, and the object made before kept its `price`. A counter of the replaced module went on where the module hands it to its next version through `import.meta.hot.data`, with a foreign function written for it. A plain top level value started again. |
| `new-fields` | no | A new record had the field `discount`; the one made before had only `price`. |
| `loop-moves-on` | no | The loop that was running went on with the old body. |
| `refuses-misfit` | no | A change of `price` from Int to String was accepted without a message. The compiler checks the new source, not the records already made. |
| `way-back` | partly | Saving the old file again was one more update, with the counter of the host going on. There is no command for it. |

Where this differs from the text below: keeping state is "yes" under the condition above, which is the hand written save and restore that the text describes. Four questions that are "unknown" there are answered for this setup.

Not tried: spago, a browser, Halogen and the halogen-hmr example.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | a value passed through hot.data stays |
| Changed types get new fields | no | old records get nothing |
| A running loop moves on | no | the running loop keeps its old body |
| Refuses what does not fit | no | accepted without a check |
| Way back | partly | save the old file again |
| Meant for production | no | bundler HMR is for development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| JavaScript bundler HMR (for example Vite) | third party |  | PureScript compiles to JavaScript modules, which a bundler HMR API can replace [^1][^4]. | PureScript v0.15.17, 2026-11-13 [^5] |
| spago with an external watcher | official tool | restarts | spago dropped --watch from build and test and suggests an external watcher [^2]. | spago 1.0.6, 2026-11-29 [^6] |
| purescript-halogen-hmr-example | third party | replaces code, keeps state | An example that patches Halogen.Component to keep component state across reloads [^3]. | date not shown [^3] |

## How it works

- No official PureScript hot reload documentation was found in the sources read [^1][^2].
- A bundler HMR API works at module level on the emitted JavaScript [^4].
- Keeping application state has to be written by hand; a forum reply says Halogen has no general HMR support [^7].
- Otherwise a file watcher rebuilds and the page or process starts again [^2].

## Details

- **What is replaced**: A JavaScript module emitted by the compiler, if a bundler replaces it [^2][^4].
- **State**: Kept only if the program saves and restores it, for example through bundler hooks [^4][^7].
- **Changed types**: Not documented. A forum reply says saved state may need discarding when its shape changes [^7].
- **Calls and loops in progress**: Not documented in the sources below.
- **Old and new code together**: Vite does not swap the originally imported module [^4].
- **Unsafe changes**: Not documented. One Svelte integration reloads the whole page when shared PureScript library files change [^8].
- **Way back**: Not documented in the sources below.
- **Production**: Vite HMR is for development [^4].
- **Platforms**: Depends on the bundler; not documented for PureScript [^4].

## Where PureScript is ahead

- It runs in the browser through ordinary JavaScript tooling [^2][^4].

## Where nimony is ahead

- nimony keeps globals and heap without hand written save and restore; with Halogen this is manual [^7].
- nimony provides reload in its own toolchain; the current spago build has no watch option [^2].

## Sources

[^1]: [PureScript repository](https://github.com/purescript/purescript)
[^2]: [spago repository](https://github.com/purescript/spago), 1.0.6
[^3]: [purescript-halogen-hmr-example](https://github.com/nonbili/purescript-halogen-hmr-example)
[^4]: [Vite: HMR API](https://vite.dev/guide/api-hmr), v8.4.6
[^5]: [PureScript latest release](https://api.github.com/repos/purescript/purescript/releases/latest), v0.15.17
[^6]: [spago latest release](https://api.github.com/repos/purescript/spago/releases/latest), 1.0.6
[^7]: [PureScript Discourse: is hot reloading with Parcel possible](https://discourse.purescript.org/t/is-hot-reloading-with-parcel-possible-right-now/3533), 2023
[^8]: [svelte-purs repository](https://github.com/khengari77/svelte-purs)

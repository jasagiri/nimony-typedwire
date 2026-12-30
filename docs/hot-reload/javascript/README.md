# Hot reload in JavaScript

[All languages](../README.md) · Group: Web

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Node.js 26.15.1 and Vite 8.4.6. Vite HMR is applied by Vite's module runner in a Node.js process, not in a browser. The replaced module accepts its own updates. `docs/hot-reload/run.sh javascript` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | when the replaced module hands its value on in import.meta.hot.data: that counter of shop.js went on from 31 to 62 and the one in store.js from 31 to 62; a plain let of shop.js starts again (31 to 31) |
| `new-fields` | no | a new object has the field discount, the object made before has only price |
| `loop-moves-on` | no | a running for loop goes on with the old body; a loop that calls itself by name again after an await (store.api.again()) does get the new one, but the event loop starts that round, so it does not count |
| `refuses-misfit` | no | accepted without a message: price is a number in the object made before and a string in a new one |
| `way-back` | partly | no command: saving the old file is one more update, the counter in store.js at 65 |

Where this differs from the pages read:

- Nothing in what was run contradicts them. A counter declared with a plain `let` in the replaced module starts again at each update, because the module runs again; one handed on in `import.meta.hot.data` goes on.

Not tried: a browser, webpack, React Fast Refresh, Bun --hot and the LiveEdit of the inspector protocol.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | values handed over in hot.data stay |
| Changed types get new fields | no | old objects keep the old class |
| A running loop moves on | no | the running loop keeps the old body |
| Refuses what does not fit | no | a changed class is accepted silently |
| Way back | partly | save the old file again |
| Meant for production | no | HMR is documented for development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Vite HMR API | third party | replaces code, keeps state | Replaces ES modules that accept updates, without a page reload [^1]. | Vite 8.4.6, marked latest, 24 Dec (year not shown) [^13] |
| webpack Hot Module Replacement | third party | replaces code, keeps state | Swaps changed modules in a running application [^2][^3]. | v5.114.4, 2026-12-25 [^12] |
| React Fast Refresh | third party | replaces code, keeps state | Re-runs edited React modules and keeps local state of function components when safe [^4][^5]. | react-refresh 0.19.0 on npm; React Native docs updated 2026-12-09 [^14][^4] |
| Bun --hot | third party |  | Keeps the process and globalThis, then re-evaluates the watched files [^6]. | Bun v1.5.0, December 2026 [^15] |
| Bun frontend HMR | third party | replaces code, keeps state | Module level HMR in the Bun development server, with an API still in progress [^7]. | work in progress per its docs [^7] |
| Node.js --watch | official tool | restarts | Restarts the whole process when a watched file changes [^8]. | stable since v22.0.0 and v20.13.0 [^8] |
| Chrome DevTools Live Edit (V8 LiveEdit) | official tool | replaces code, keeps state | Patched function source in a running engine; now deprecated in the protocol and removed from V8 main [^9][^10][^11]. | Chrome announced removal in Chrome 145; V8 core deleted 2026-08-11 [^9][^11] |

## How it works

- The usual way is module level hot replacement in a bundler or dev server such as Vite or webpack [^1][^2].
- A module declares that it accepts updates; the new module is evaluated, and the old one can run a dispose handler and pass data forward [^1][^3].
- Vite does not swap the originally imported bindings by itself, so the accepting module must update what it exposes [^1].
- If no module accepts an update, webpack aborts it and a dev server usually reloads the page [^2].
- React Fast Refresh builds on this and keeps Hook state for function components, but not for class components [^4][^5].
- Node.js watch mode does no in-process replacement; it restarts the process [^8].

## Details

- **What is replaced**: A module (ES module or bundler module); React Fast Refresh also re-renders components [^1][^2][^5].
- **State**: A module keeps data across updates through hot.data, or because it was not re-run. React keeps useState and useRef values when Hook order and arguments are unchanged. Bun --hot keeps globalThis [^1][^2][^4][^6].
- **Changed types**: Not documented. No page read describes adding fields to existing objects. React resets Hook state when Hook order or arguments change [^4].
- **Calls and loops in progress**: Not documented for loops or calls in progress. Effects and memo hooks re-run after a React refresh [^4][^5]. The old Live Edit could not patch a function deeper in the stack or an async or generator function [^9].
- **Old and new code together**: Old and new module code can coexist: Vite does not swap the originally imported module, and Node loads a second instance for a different URL query [^1][^16].
- **Unsafe changes**: webpack aborts an unaccepted update and keeps the old code, or a dev server reloads; an error during evaluation can leave the module partly executed. React reloads fully for modules imported from outside React [^2][^3][^4].
- **Way back**: No dedicated way back is documented [^1][^2][^3].
- **Production**: Development. Vite guards let production builds drop the code, Bun production builds remove HMR calls, and React Fast Refresh is a development feature [^1][^7][^4].
- **Platforms**: Browsers and dev servers for bundler HMR; Bun --hot is server side only and does not watch node_modules [^2][^6].

## Where JavaScript is ahead

- A widely used edit loop for user interfaces, where components re-render and often keep local state after a save [^4][^5].
- Modules can take part in an update with accept and dispose handlers and hand data to the new version [^1][^3].
- It works in browsers, normally without reloading the page [^2].

nimony has a part of this as a [planned change](../nimony/README.md#planned-changes) that is not in its pull request: a way for the program to learn that its code was replaced. The pull request has no handler that disposes of the old version, but the program can ask with `hotCodeReloadPending` whether a new one waits and clean up then.

## Where nimony is ahead

- nimony redirects the old procedures themselves, so existing references to a proc run the new code; Vite does not swap the originally imported module [^1].
- nimony keeps heap and globals without the program declaring what to keep; bundler HMR hands module data over through hooks [^1][^3].
- nimony refuses a type change that would corrupt heap values; the pages read for these tools document no such check [^2][^4].

## Sources

[^1]: [Vite HMR API](https://vite.dev/guide/api-hmr), v8.4.6
[^2]: [webpack: Hot Module Replacement concepts](https://webpack.js.org/concepts/hot-module-replacement/), webpack 5
[^3]: [webpack: HMR API](https://webpack.js.org/api/hot-module-replacement/), webpack 5
[^4]: [React Native: Fast Refresh](https://reactnative.dev/docs/fast-refresh), 0.89, 2026-12-09
[^5]: [Next.js: Fast Refresh](https://nextjs.org/docs/architecture/fast-refresh), 2025-10-27
[^6]: [Bun: watch mode and hot](https://bun.sh/docs/runtime/watch-mode)
[^7]: [Bun: hot reloading in the dev server](https://bun.sh/docs/bundler/hot-reloading)
[^8]: [Node.js CLI docs (main branch source)](https://raw.githubusercontent.com/nodejs/node/main/doc/api/cli.md), main
[^9]: [Chrome blog: DevTools deprecates live editing](https://developer.chrome.com/blog/devtools-deprecates-live-editing), 2025-10-22
[^10]: [V8 js_protocol.pdl (setScriptSource)](https://chromium.googlesource.com/v8/v8/+/refs/heads/main/include/js_protocol.pdl), main
[^11]: [V8 commit: Remove LiveEdit core](https://chromium.googlesource.com/v8/v8/+/1d07b404b93a120929062e780ec1555a68fc0fc4), 2026-08-11
[^12]: [webpack releases](https://github.com/webpack/webpack/releases), v5.114.4
[^13]: [Vite releases](https://github.com/vitejs/vite/releases), v8.4.6
[^14]: [npm registry: react-refresh](https://registry.npmjs.org/react-refresh), 0.19.0
[^15]: [Bun latest release](https://github.com/oven-sh/bun/releases/latest), v1.5.0
[^16]: [Node.js ES modules](https://nodejs.org/api/esm.html), v26.15.1

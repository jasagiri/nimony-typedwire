# Hot reload in TypeScript

[All languages](../README.md) · Group: Web

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Node.js 26.15.1 and Vite 8.4.6. Vite HMR is applied by Vite's module runner in a Node.js process, not in a browser. The replaced module accepts its own updates. `docs/hot-reload/run.sh typescript` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | when the replaced module hands its value on in import.meta.hot.data: that counter of shop.ts went on from 31 to 62 and the one in store.js from 31 to 62; a plain let of shop.ts starts again (31 to 31) |
| `new-fields` | no | a new object has the field discount, the object made before has only price |
| `loop-moves-on` | no | a running for loop goes on with the old body; a loop that calls itself by name again after an await (store.api.again()) does get the new one, but the event loop starts that round, so it does not count |
| `refuses-misfit` | no | accepted without a message although it is a type error: price, a number in the interface, is a number in the object made before and a string in a new one |
| `way-back` | partly | no command: saving the old file is one more update, the counter in store.js at 66 |

Where this differs from the pages read:

- Nothing in what was run contradicts them.

Not tried: a browser, Bun --hot, `tsx watch`, Node.js type stripping and `tsc --watch`.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | values handed over in hot.data stay |
| Changed types get new fields | no | types erased; no migration documented |
| A running loop moves on | no | the running loop keeps the old body |
| Refuses what does not fit | no | reload path does not type check |
| Way back | partly | save the old file again |
| Meant for production | no | HMR is documented for development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Vite HMR | third party | replaces code, keeps state | Transpiles TypeScript without type checking and hot replaces the resulting modules [^1][^2]. | Vite 8.4.6, 24 Dec (year not shown) [^8] |
| Bun --hot | third party |  | Keeps the process and globalThis and re-evaluates the watched files [^3]. | Bun v1.5.0, December 2026 [^9] |
| tsx watch | third party | restarts | Reruns the script when a watched file changes [^4]. | version not stated [^4] |
| Node.js type stripping with --watch | official tool | restarts | Runs erasable TypeScript directly and restarts the process on changes [^5][^6]. | type stripping stable since v25.2.0 and v24.12.0 [^5] |
| tsc --watch | language | loads new code, new state | Recompiles on change; it does not replace code in a running program [^7]. | handbook page updated 2026-12-21 [^7] |

## How it works

- TypeScript types are removed at compile time, so the running program is JavaScript and hot replacement is the JavaScript mechanism [^10].
- In a browser project Vite transpiles the file and replaces the module through its HMR API [^1][^2].
- On the server, tsx watch and Node watch restart the program, while Bun --hot keeps the process [^3][^4][^6].
- Type errors do not block a reload in Vite or Node type stripping, because neither checks types [^1][^5].

## Details

- **What is replaced**: A module of the emitted JavaScript [^2].
- **State**: Same as JavaScript: with Vite, data passes through hot.data or stays in modules that are not re-run; Bun --hot keeps globalThis; a restart loses state [^2][^3][^4].
- **Changed types**: Not documented. Types do not exist at run time, so a changed interface or class field is not checked against live objects [^10].
- **Calls and loops in progress**: Not documented for loops and calls in progress [^2][^3].
- **Old and new code together**: In Vite the originally imported module is not swapped, so old and new code can coexist [^2].
- **Unsafe changes**: Vite and Node type stripping do not type check; tsc still emits JavaScript with type errors unless noEmitOnError is set [^1][^5][^10].
- **Way back**: No dedicated way back is documented [^2][^3].
- **Production**: Development. Vite HMR code is meant to be removed from production builds [^2].
- **Platforms**: Browsers through dev servers; Node, Bun and tsx on the server [^1][^3][^4][^5].

## Where TypeScript is ahead

- A browser edit loop through Vite that skips type checking and replaces modules without a page reload [^1][^2].
- Modules can hand data to their new version with import.meta.hot.data [^2].

## Where nimony is ahead

- nimony checks types when it builds the new version and refuses changes that would corrupt live data; Vite transpiles without checking types [^1].
- nimony adds fields to a global object and keeps its value; TypeScript types do not exist at run time [^10].
- nimony redirects old procedures so existing references run the new code; Vite does not swap the originally imported module [^2].

## Sources

[^1]: [Vite: features](https://vite.dev/guide/features), v8.4.6
[^2]: [Vite: HMR API](https://vite.dev/guide/api-hmr), v8.4.6
[^3]: [Bun: watch mode and hot](https://bun.sh/docs/runtime/watch-mode)
[^4]: [tsx: watch mode](https://github.com/privatenumber/tsx/blob/master/docs/watch-mode.md)
[^5]: [Node.js: TypeScript type stripping](https://nodejs.org/api/typescript.html), v26.15.1
[^6]: [Node.js CLI docs (main branch source)](https://raw.githubusercontent.com/nodejs/node/main/doc/api/cli.md), main
[^7]: [TypeScript: configuring watch](https://www.typescriptlang.org/docs/handbook/configuring-watch.html), 2026-12-21
[^8]: [Vite releases](https://github.com/vitejs/vite/releases), v8.4.6
[^9]: [Bun latest release](https://github.com/oven-sh/bun/releases/latest), v1.5.0
[^10]: [TypeScript handbook: basic types](https://www.typescriptlang.org/docs/handbook/2/basic-types.html), 2026-12-21

# Hot reload in WebAssembly

[All languages](../README.md) · Group: Web

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Node.js 26.15.1 as the engine and wabt 1.0.39 to compile the text format. The host owns a shared memory and a function table, instantiates the replaced module again, and the element segment of the new instance writes its functions into the table. `docs/hot-reload/run.sh webassembly` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | only what is in the memory of the host goes on: its counter from 31 to 52, also one that the module starts there once, from 31 to 52; a global of the module starts again (31 to 21) |
| `new-fields` | no | the new field of the old object reads 9, which is the price of the object behind it |
| `loop-moves-on` | no | the running loop goes on with the old body; its thread is not reached |
| `refuses-misfit` | no | accepted without a message: the bits of the integer 5 are read as the float 7.006492321624085e-45 |
| `way-back` | partly | no command: instantiating the old module again puts the old functions back, the counter at 55 |

Where this differs from the pages read:

- Nothing in what was run contradicts them.

Not tried: wasmCloud, the component model, a browser, and engines other than V8.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | only memory that the host passes in |
| Changed types get new fields | no | no migration documented |
| A running loop moves on | no | the running thread keeps the old body |
| Refuses what does not fit | no | imports are checked, data layout is not |
| Way back | partly | instantiate the old module again |
| Meant for production | partly | wasmCloud rolls out new instances |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Re-instantiating a module (JavaScript API) | language | loads new code, new state | A compiled module can be instantiated again, which creates a new instance [^1][^2]. | core specification labeled 3.0, 2026-12-11 [^1] |
| Table.set with shared memory | language | replaces code, keeps state | A function table slot can be changed to point to another function; it is not presented as a hot swap tool [^3][^4]. | Table.set widely available since 2017 [^3] |
| wasmCloud component update | third party | loads new code, new state | Rolls out new component instances in place of old ones [^5][^6]. | v2.14.0, 16 Dec (year not shown) [^8] |

## How it works

- The specification pages read describe no operation that replaces a loaded module; instantiation makes new instances [^1].
- A host program could build its own swap from shared memory and tables by rewriting table slots [^3][^4].
- The linking conventions describe loading libraries at run time, not unloading or replacing them [^7].
- Among the platforms read, wasmCloud replaces components at the instance level, with old and new briefly running together [^5].

## Details

- **What is replaced**: A module instance; at the smallest, a single table slot [^1][^3].
- **State**: A new instance has its own globals and memories unless the host passes in shared ones [^1][^4].
- **Changed types**: Not documented. No migration of data in linear memory is described [^1][^7].
- **Calls and loops in progress**: wasmCloud lets accepted calls drain on a retired instance, and its v1 development loop finishes the current message first [^5][^9].
- **Old and new code together**: wasmCloud rolling updates start new instances before stopping old ones [^5].
- **Unsafe changes**: Instantiation fails on mismatched imports and Table.set rejects wrong element types; data layout mismatches are not addressed [^2][^3].
- **Way back**: No rollback command is documented in the pages read [^5][^6].
- **Production**: wasmCloud rollouts are a deployment feature; table based swapping is not documented as an update method [^5][^3].
- **Platforms**: Engines with the JavaScript API for table changes; wasmCloud on Kubernetes or a host [^3][^6].

## Where WebAssembly is ahead

- New instances receive only the imports the host gives them, which keeps versions isolated [^1][^2].
- Host platforms such as wasmCloud roll out new components while draining old calls [^5].

## Where nimony is ahead

- nimony keeps globals and heap in place across a code change; the WebAssembly pages read define no replacement operation [^1].
- nimony redirects old procedures without host code; in WebAssembly a host must manage shared tables and memory itself [^4][^7].

## Sources

[^1]: [WebAssembly core specification: module execution](https://webassembly.github.io/spec/core/exec/modules.html), 3.0, 2026-12-11
[^2]: [MDN: WebAssembly.instantiate](https://developer.mozilla.org/en-US/docs/WebAssembly/JavaScript_interface/instantiate_static), 2025-10-30
[^3]: [MDN: WebAssembly.Table.set](https://developer.mozilla.org/en-US/docs/WebAssembly/JavaScript_interface/Table/set), 2025-04-22
[^4]: [WebAssembly design: dynamic linking](https://github.com/WebAssembly/design/blob/main/DynamicLinking.md)
[^5]: [wasmCloud: operator resources](https://wasmcloud.com/docs/kubernetes-operator/crds/), 2026-12-18
[^6]: [wasmCloud: documentation](https://wasmcloud.com/docs/), 2026-06-10
[^7]: [WebAssembly tool conventions: dynamic linking](https://github.com/WebAssembly/tool-conventions/blob/main/DynamicLinking.md)
[^8]: [wasmCloud releases](https://github.com/wasmCloud/wasmCloud/releases), v2.14.0
[^9]: [wasmCloud v1: update components](https://wasmcloud.com/docs/v1/developer/components/update/), 2026-06-10

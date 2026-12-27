# Hot reload in WebAssembly

[All languages](README.md) · Group: Web

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | new instance, unless host shares memory |
| Changed types get new fields | no | no migration documented |
| A running loop moves on | unknown | not documented |
| Refuses what does not fit | partly | only imports and element types checked |
| Way back | unknown | no rollback documented |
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

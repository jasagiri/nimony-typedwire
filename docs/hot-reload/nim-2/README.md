# Hot reload in Nim 2

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with Nim 2.4.4, `--hotCodeReloading:on --mm:orc --threads:off`. The program calls `performCodeReload()` on command after the reloadable module was built again. Reproduce it with `docs/hot-reload/run.sh nim-2`; the program and the script are in [this directory](./), the output in [`nim-2/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new code ran; the counter of the reloaded module and one in the main module both went on, and the object kept its value. |
| `new-fields` | no | Adding a field ended the program at the reload: `the type of global shop changed`. The global is a `ref` to the object. |
| `loop-moves-on` | no | A loop that called `performCodeReload()` itself went on with its old body, and a proc it called was still the old one. |
| `refuses-misfit` | partly | A changed type that a global shows ended the whole program, so the new code never met the old object. A changed type of an object that only a `RootRef` global refers to was accepted, and its `int32` 3 reads as a `float32`. |
| `way-back` | partly | There is no revert. Only loading the old source again: it ran the old code and the counter went on. |

Differences from the pages below:

- A changed field type behind a `ref` global was detected too. An object held only through its base type was not checked; the page had types used only for heap objects as unknown.
- Building while the program runs stopped with `Text file busy` on the main program file; the script removes the file before it builds.

Not tested: std/dynlib, hotreload-nim, the devel compiler (which refuses instead of ending), Windows, macOS and arm64.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | globals and threadvars are kept |
| Changed types get new fields | no | type changes are not migrated |
| A running loop moves on | no | reloaded procs must be off the stack |
| Refuses what does not fit | partly | checks global types; 2.4.4 stops program |
| Way back | partly | only by loading the old source again |
| Meant for production | no | deprecated, limited testing |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| --hotCodeReloading:on with std/hotcodereloading | language | replaces code, keeps state | A compiler mode that rebuilds modules as shared libraries and swaps them into the running program when the program calls performCodeReload() [^1][^3]. | Deprecated: the 2.4.4 and devel compilers warn about it, and on 2026-10-13 the maintainer decided not to remove it for now [^4][^5][^6]. Fixes were merged into devel between October and December 2026 [^7][^8][^9]. |
| hotreload (whirlinggizmo/hotreload-nim) | third party | replaces code, keeps state | A library that rebuilds reloadable modules as a shared library and swaps them in when the main loop calls reloader.update(), keeping globals marked {.hot.} [^10]. | Latest commit seen dated 2026-12-16; needs Nim 2.2 or later [^10][^11]. |
| std/dynlib | language | loads new code, new state | Loading primitives from which programs can build their own library reload; any state saving is the program's job [^12][^13]. | Part of the standard library [^12]. |
| RuNim | third party | restarts | Compiles and runs a Nim file, and with --watch recompiles it when it changes [^14]. | Latest commit seen dated 2019-11-14 [^15]. |

## How it works

- The program is built with --hotCodeReloading:on, which also turns on useNimRtl and requires the nimrtl and nimhcr libraries [^1][^5].
- Each module becomes a dynamic library, and procs are called through a jump table so their code can be swapped [^1][^3].
- The compiler does not watch files: you recompile while the program runs, and the program itself calls performCodeReload() [^1].
- The main module cannot be reloaded, so code that changes goes into other modules [^1].

## Details

- **What is replaced**: A whole module. The main module is excluded [^1][^3].
- **State**: Existing global and thread-local values are kept. New globals are initialized, and other top-level code does not run again [^1].
- **Changed types**: Fields are not migrated. The docs say reloading is not possible once a type definition changes. In 2.4.4 a changed type of a global or threadvar stops the program with a message [^2]. In devel the reload of a changed global is refused with CodeReloadRefusedError before anything is reloaded (merged 2026-12-17), while a changed threadvar stops the program at its next use [^1][^9].
- **Calls and loops in progress**: Procs from reloadable modules should not be on the call stack during performCodeReload(), so the reload loop belongs in the main module. Existing closure iterator instances finish in old code [^1].
- **Old and new code together**: With arc or orc, replaced libraries stay loaded, so memory grows with each reload [^1]. The runtime source says old libraries are otherwise unloaded, and code from them on the stack may crash [^3].
- **Unsafe changes**: A changed global or threadvar type is detected, with the outcome described under layout [^1][^2]. The docs do not say that every other type change is detected (for example types only used for heap objects): unknown, not documented in the sources below. On musl without -d:musl a reload may keep running old code [^1].
- **Way back**: Unknown: no way back to a previous version is documented in the sources below [^1][^3].
- **Production**: Not presented as a production feature. It is deprecated, and the docs list untested areas such as most threaded use [^1][^5].
- **Platforms**: Tested: Linux amd64 (glibc and musl), musl arm64, Windows amd64, macOS arm64, with orc or refc, debug and release builds, --threads:off [^1]. macOS arm64 also with the C++ backend [^1]. Devel notes glibc arm64 passes tests without a CI job [^1]. The docs also describe a JavaScript mode used with browser reload tools [^1]; in the runtime source, JS module change detection is a stub [^3].

## Where Nim 2 is ahead

- It ships in a released compiler and covers more targets, including Windows, Linux arm64 and the C++ backend, plus a JavaScript mode [^1][^5].
- Code can register beforeCodeReload and afterCodeReload handlers, and can ask whether any module or a given module changed [^1].
- The program chooses the moment of the reload by calling performCodeReload() itself [^1].

nimony has a part of this as a [planned change](../nimony/README.md#planned-changes) that is not in its pull request: a way for the program to learn that its code was replaced. The pull request has a place where the program lets a new version in, `maybeHotCodeReload`, and `hotCodeReloadPending` says before that whether one waits.

## Where nimony is ahead

- nimony can add fields to a global object and keep its value; Nim's built-in mode does not migrate changed types [^1][^2].
- nimony lets a running loop move to new code at its next round under stated conditions; Nim asks that reloaded procs not be on the call stack [^1].
- nimony relinks the whole program without an agent in it, while Nim needs the nimhcr runtime, cannot reload the main module and asks the program to trigger the reload [^1][^3].

## Sources

[^1]: [Nim doc/hcr.md, devel branch](https://raw.githubusercontent.com/nim-lang/Nim/devel/doc/hcr.md), devel, read 2026-12-27
[^2]: [Nim doc/hcr.md, tag v2.4.4](https://raw.githubusercontent.com/nim-lang/Nim/v2.4.4/doc/hcr.md), 2.4.4
[^3]: [Nim lib/nimhcr.nim, devel branch](https://raw.githubusercontent.com/nim-lang/Nim/devel/lib/nimhcr.nim), devel, read 2026-12-27
[^4]: [RFC 573: Remove hot code reloading support](https://github.com/nim-lang/RFCs/issues/573), opened 2026-07-25, closed 2026-10-13
[^5]: [Nim compiler/commands.nim, tag v2.4.4](https://raw.githubusercontent.com/nim-lang/Nim/v2.4.4/compiler/commands.nim), 2.4.4
[^6]: [Nim compiler/commands.nim, devel branch](https://raw.githubusercontent.com/nim-lang/Nim/devel/compiler/commands.nim), devel, read 2026-12-27
[^7]: [Nim pull request 26444: fix hot code reloading with ARC/ORC and on macOS arm64](https://github.com/nim-lang/Nim/pull/26444), merged 2026-10-13
[^8]: [Nim pull request 26490: nimhcr fixes](https://github.com/nim-lang/Nim/pull/26490), merged 2026-10-17
[^9]: [Nim pull request 26592: refuse a reload whose global types changed](https://github.com/nim-lang/Nim/pull/26592), merged 2026-12-17
[^10]: [hotreload-nim README](https://raw.githubusercontent.com/whirlinggizmo/hotreload-nim/main/README.md)
[^11]: [hotreload-nim commit history](https://github.com/whirlinggizmo/hotreload-nim/commits), latest 2026-12-16
[^12]: [Nim std/dynlib documentation](https://nim-lang.org/docs/dynlib.html), generated 2026-12-14
[^13]: [Hot Loading Code in Nim (16BPP.net)](https://16bpp.net/page/hot-loading-code-in-nim/)
[^14]: [RuNim README](https://github.com/s0kil/RuNim)
[^15]: [RuNim commit history](https://github.com/s0kil/RuNim/commits), latest 2019-11-14

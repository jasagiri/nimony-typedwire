# Hot reload in D

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with ReloadeD (commit 8752638) and LDC 1.43.0. ReloadeD's README says it was tested only on Windows; here it ran on Linux after removing a stray `source/app.d` from its library sources. The host owns the data and ReloadeD watches the client library. Reproduce it with `docs/hot-reload/run.sh d`; the program and the script are in [this directory](./), the output in [`d/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | The counter and the object that the host owns went on; a global of the library started again. |
| `new-fields` | no | A library that declares one more field reads the variable behind the object (1234). |
| `loop-moves-on` | no | New calls ran the new library; then the thread inside the loop, whose library had been unloaded, ended the process with a segmentation fault. |
| `refuses-misfit` | no | Changing the `int` to a `float` was accepted, and the old value reads as 7.00649e-45. |
| `way-back` | partly | ReloadeD has no revert. Only putting the older library back: it ran the old code and the counter went on. |

Differences from the pages below:

- ReloadeD worked on Linux, which its README does not claim.
- The page had the loop, the refusal and the way back as not documented.

Not tested: `Runtime.loadLibrary` without ReloadeD, LDC `@dynamicCompile`, the crash handler of ReloadeD, and the D garbage collector heap in the library.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | only data the host owns |
| Changed types get new fields | no | struct changes need a restart |
| A running loop moves on | no | the library under the loop is unloaded, and it crashes |
| Refuses what does not fit | no | a changed type was loaded without a check |
| Way back | partly | only by putting the older library back |
| Meant for production | no | reloaders found are experimental |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Runtime.loadLibrary and unloadLibrary | official tool | loads new code, new state | Load and unload a D shared library with its runtime set-up; building blocks, not a reload tool [^1][^2]. | Documented in 2.114.0, released 2026-11-01 [^3] |
| ReloadeD | third party | replaces code, keeps state | Swaps a dynamic library when its file changes and passes host-owned data to it [^4]. | 0.1.5, 2019-06-13; last commit 2020-01-17 [^5] |
| LDC @dynamicCompile | language | loads new code, new state | Compiles marked functions at run time and can compile them again with new values; it does not load edited source [^7][^8]. | In LDC 1.43.0, 2026-08-30; a regression with LLVM 20 was noted in 1.41.0 [^9] |

## How it works

- No official edit and continue or hot replacement for D was found in the pages read [^1][^10].
- Developers build the reloadable part as a shared library and load it again [^4][^6].
- ReloadeD calls an unload hook, swaps the library file, loads it and calls a load hook [^4].
- State that must survive is owned by the host and passed to the library [^4][^6].

## Details

- **What is replaced**: A whole shared library [^4].
- **State**: Data owned by the host survives when the host passes it to the new library [^4][^6]. Library globals and the collector heap: not documented for ReloadeD.
- **Changed types**: No automatic migration was found. One game developer restarts on struct changes, except for new fields that fit in reserved padding [^6].
- **Calls and loops in progress**: One developer had to keep threads from running library code at unload [^6]. Endless loops: not documented in the sources below.
- **Old and new code together**: ReloadeD unloads the old library before loading the new one [^4].
- **Unsafe changes**: Old function pointers into an unloaded library crash [^6]. ReloadeD has an optional crash handler that returns to the host [^4]. A layout check: not documented in the sources below.
- **Way back**: Not documented in the sources below.
- **Production**: ReloadeD calls itself experimental [^4]. For the runtime calls: not documented in the sources below.
- **Platforms**: ReloadeD was tested on Windows only according to its README [^4]. Forum reports describe unload problems on macOS and Windows that may be out of date [^11][^12].

## Where D is ahead

- LDC can compile marked functions again at run time with new constant values [^7][^8].

## Where nimony is ahead

- nimony patches the running program without splitting it into a host and a library [^4].
- nimony adds fields to a global object; a D developer reports restarting on struct changes [^6].

## Sources

[^1]: [core.runtime Runtime.loadLibrary](https://dlang.org/library/core/runtime/runtime.load_library.html), 2.114.0
[^2]: [core.runtime Runtime.unloadLibrary](https://dlang.org/library/core/runtime/runtime.unload_library.html), 2.114.0
[^3]: [D change log](https://dlang.org/changelog/), 2026-11-01
[^4]: [ReloadeD repository](https://github.com/SrMordred/reloaded)
[^5]: [ReloadeD commits](https://github.com/SrMordred/reloaded/commits), 2020-01-17
[^6]: [Forum post on a hand-made DLL reload](https://forum.dlang.org/thread/tlbdydtzjnntghgvflod@forum.dlang.org?page=2), 2017-06
[^7]: [New LDC feature: dynamic compilation](https://digitalmars.com/d/archives/digitalmars/D/announce/New_LDC_feature_dynamic_compilation_49434.html), 2017-11-13
[^8]: [ldc.dynamic_compile source](https://github.com/ldc-developers/ldc/blob/master/runtime/jit-rt/d/ldc/dynamic_compile.d)
[^9]: [LDC change log](https://github.com/ldc-developers/ldc/blob/master/CHANGELOG.md), 2026-08-30
[^10]: [Forum thread on hot reloading](https://forum.dlang.org/thread/dqjhqlvgcgyydkllyvrv@forum.dlang.org), 2025
[^11]: [Forum thread on unload crashes on macOS](https://forum.dlang.org/thread/djruqfxncgomirilcvko@forum.dlang.org), 2015
[^12]: [Forum thread on unloadLibrary on Windows](https://forum.dlang.org/thread/hdophqbfiujpraurtlsr@forum.dlang.org), 2012-2014

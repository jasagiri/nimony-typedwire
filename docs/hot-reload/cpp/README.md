# Hot reload in C++

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with jet-live (commit 394948e) and g++ 14.2.0, a debug build. The program keeps one thread in a loop while jet-live recompiles the saved file and patches the process. Reproduce it with `docs/hot-reload/run.sh cpp`; the program and the script are in [this directory](./), the output in [`cpp/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | The counters in `shop.cpp` and `main.cpp` and a global object with external linkage went on. Of a `static` struct in the changed file only the first member did; the others came back with their initial values. |
| `new-fields` | no | A field added to the global object reads the variable behind it (1234). |
| `loop-moves-on` | no | New calls ran the new code; the thread already inside the loop went on with the old body. |
| `refuses-misfit` | no | Changing the `int` to a `float` was accepted, and the old value reads as 0.000000. |
| `way-back` | partly | jet-live has no revert. Only loading the old source again: it ran the old code and the counter went on. |

At a glance, the partly for new fields is from the documents (migration hooks and reinstancing), not from this run.

Differences from the pages below:

- The jet-live README says that static and global state is kept unchanged; members of a `static` struct after the first were not.
- No crash was seen with the changed layout of the global object.

Not tested: Live++, Visual Studio, Unreal Engine (Windows or a licence) and RuntimeCompiledCPlusPlus, whose undo of compiled constructors was not tried; objects on the heap.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | part of a static struct starts again |
| Changed types get new fields | partly | user migration hooks or engine reinstancing |
| A running loop moves on | no | a running function must be entered again |
| Refuses what does not fit | no | a changed type is applied; Visual Studio refuses |
| Way back | partly | old source again; RuntimeCompiledCPlusPlus has undo |
| Meant for production | no | development and debugging tools |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Live++ | third party | replaces code, keeps state | Compiles changes and patches them into the running program [^1][^2]. | 2.11.5, 2026-10-23 [^4] |
| Visual Studio Hot Reload and Edit and Continue | official tool | replaces code, keeps state | Applies source edits to a running C++ app from Visual Studio [^5][^6]. | Ships with Visual Studio; documentation updated 2026-10-08 [^6] |
| jet-live | third party | replaces code, keeps state | Recompiles changed files into a shared library and redirects old functions to the new ones [^8]. | No releases; last commit 2026-03-02 [^8] |
| Unreal Engine Live Coding | third party | replaces code, keeps state | Rebuilds C++ modules and patches them into the running editor or game; it integrates Live++ [^9]. | Documented for Unreal Engine 5.9 [^9] |
| RuntimeCompiledCPlusPlus | third party | replaces code, keeps state | Rebuilds changed classes, saves their state, constructs new objects and restores the state [^10][^11]. | No releases; last commit 2026-11-02 [^10] |

## How it works

- The C++ language has no reload; tools add it [^1][^5][^8].
- Live++ compiles in the background, loads the new code, links it to the running program and patches the executable [^2].
- Visual Studio recompiles the edited files and needs particular compiler and linker options [^6].
- jet-live loads a new shared library and redirects old functions to it, reusing the existing statics and globals [^8].
- RuntimeCompiledCPlusPlus swaps objects behind virtual interfaces instead of patching functions [^11].

## Details

- **What is replaced**: Changed object files in Live++ [^2], edited source files in Visual Studio [^6], functions in jet-live [^8], modules in Unreal [^9], runtime classes in RuntimeCompiledCPlusPlus [^11].
- **State**: Globals and heap stay. Live++ keeps the original instance of mutable globals and function statics, so a changed initial value has no effect, and new thread-local globals are not supported [^2][^3]. jet-live makes new code use the existing statics and globals [^8]. Visual Studio does not support most changes to global or static data [^6].
- **Changed types**: Live++: the user migrates existing objects with hooks, and stack objects cannot be migrated [^2]. Visual Studio refuses class layout changes and asks for a rebuild [^6]. jet-live will probably crash [^8]. Unreal recreates instances of its reflected types, and pointers held by user code must be updated [^9].
- **Calls and loops in progress**: In Live++ a running loop can handle some items with old code and the rest with new code unless the program chooses when to patch, and a function on the stack must be entered again before its own change shows [^2]. Visual Studio keeps running stale code for some edits to functions on the stack [^7]. A function that never returns is not discussed in the sources below.
- **Old and new code together**: Yes. Old code stays in the executable with Live++ [^2], and old and new code can run at the same time in Live++ and Visual Studio [^2][^7].
- **Unsafe changes**: Visual Studio refuses unsupported edits, though some static library and IDL changes are silently not applied [^6]. jet-live may crash [^8]. Unreal without object reinstancing usually crashes on large changes [^9].
- **Way back**: RuntimeCompiledCPlusPlus documents undo and redo of compiled object constructors, off by default [^12]. Visual Studio can stop an apply in progress [^7]. For the other tools: not documented in the sources below.
- **Production**: Development and debugging tools [^2][^5][^8][^9]. RuntimeCompiledCPlusPlus is not meant for end users [^10].
- **Platforms**: Live++: Windows, Xbox and PlayStation [^1]. Visual Studio: not with optimized code [^6]. jet-live: Linux x86_64 and macOS arm, debug builds [^8]. RuntimeCompiledCPlusPlus: Windows, Linux, macOS [^10].

## Where C++ is ahead

- Live++ runs on Windows and game consoles and works with optimized builds [^1].
- Live++ lets the program write hooks that migrate existing objects when a layout changes, and choose when patches apply [^2].
- Unreal recreates existing instances of its reflected types after a structural change [^9].
- RuntimeCompiledCPlusPlus can undo to an earlier compiled version [^12].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: going back to the version before with `nifexec revert`.

## Where nimony is ahead

- nimony refuses a changed type that may have values on the heap; jet-live documents that layout changes will probably crash [^8].
- nimony keeps a global object and gives it the new fields without user code; Live++ needs migration hooks [^2].
- nimony accepts new fields in a global object; Visual Studio does not support class layout changes [^6].
- nimony needs no IDE; Visual Studio applies edits through its own tooling [^5][^6].

## Sources

[^1]: [Live++ home page](https://liveplusplus.tech/)
[^2]: [Live++ documentation](https://liveplusplus.tech/docs/documentation.html)
[^3]: [Live++ FAQ](https://liveplusplus.tech/faq.html)
[^4]: [Live++ releases](https://liveplusplus.tech/releases.html), 2026-10-23
[^5]: [Write and debug running code with Hot Reload](https://learn.microsoft.com/en-us/visualstudio/debugger/hot-reload), 2026-10-08
[^6]: [Supported code changes (C++)](https://learn.microsoft.com/en-us/visualstudio/debugger/supported-code-changes-cpp), 2026-10-08
[^7]: [Edit and Continue (Visual C++)](https://learn.microsoft.com/en-us/visualstudio/debugger/edit-and-continue-visual-cpp), 2026-10-08
[^8]: [jet-live repository](https://github.com/ddovod/jet-live), 2026-03-02
[^9]: [Using Live Coding, Unreal Engine documentation](https://dev.epicgames.com/documentation/en-us/unreal-engine/using-live-coding-to-recompile-unreal-engine-applications-at-runtime), UE 5.9
[^10]: [RuntimeCompiledCPlusPlus repository](https://github.com/RuntimeCompiledCPlusPlus/RuntimeCompiledCPlusPlus), 2026-11-02
[^11]: [How it works, RuntimeCompiledCPlusPlus wiki](https://github.com/RuntimeCompiledCPlusPlus/RuntimeCompiledCPlusPlus/wiki/How-it-works)
[^12]: [Undo and Redo via the Object Constructor History](https://github.com/RuntimeCompiledCPlusPlus/RuntimeCompiledCPlusPlus/wiki/Undo-and-Redo-via-the-Object-Constructor-History)

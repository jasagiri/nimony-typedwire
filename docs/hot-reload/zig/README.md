# Hot reload in Zig

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with zig 0.17.1. The library reload practice: a host owns the state, loads a shared library, takes its functions, and closes the old library after loading the new one. Reproduce it with `docs/hot-reload/run.sh zig`; the program and the script are in [this directory](./), the output in [`zig/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | The counter and the object that the host owns went on; a global of the library started again. |
| `new-fields` | no | A library that declares one more field reads the variable behind the object (1234). |
| `loop-moves-on` | no | A thread inside the loop went on with the old body while new calls ran the new library. Closing the old library under it ended the process with a segmentation fault. |
| `refuses-misfit` | no | Changing the `i32` to an `f32` was accepted, and the old value reads as 7e-45. |
| `way-back` | partly | The practice has no revert. Only loading the older library: it ran the old code and the counter went on. |

Differences from the pages below:

- The page had the running loop as not documented.

Not tested: rl, which falls back to the previous library after a crash, the compiler's hot code swapping proof of concept, and `--watch` restarts.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | host heap survives, library globals reset |
| Changed types get new fields | no | field changes need a restart |
| A running loop moves on | no | stays old; closing the old library under it crashes |
| Refuses what does not fit | no | layout changes can corrupt memory |
| Way back | partly | only by loading the older library |
| Meant for production | no | development practice |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Incremental compilation with --watch | official tool | restarts | Rebuilds only what changed; it does not touch a running process, so a restart is up to the user [^1]. | Much improved in 0.17.0; latest release 0.17.1, 2026-11-02 [^1][^2] |
| Built-in hot code swapping | official tool | replaces code, keeps state | Unfinished proof of concept in which the compiler writes new code into a running child process [^3][^4]. | Issue open since 2016; 0.17.0 release notes do not mention it [^1][^3] |
| Shared library reload | third party | replaces code, keeps state | The host program unloads a game library, loads the new build and keeps its own heap data [^6][^7]. | A practice, not one product; write-up of 2026-05-19 [^7] |
| rl | third party | replaces code, keeps state | Library for reloading a shared library with a fixed state layout [^8]. | Latest commit 2026-12-18, updated to Zig 0.17.1 [^8] |

## How it works

- No supported way in the official toolchain to patch a running Zig process was found [^1].
- zig build with -fincremental --watch rebuilds quickly, and the program is then restarted [^1][^9].
- To keep state, developers put reloadable code in a shared library that the host loads again [^6][^7].
- The host owns the state and fetches the function pointers again after each load [^7].
- A compiler proof of concept redirects calls through a table that the linker updates in the running process [^4].

## Details

- **What is replaced**: A whole shared library in the usual practice [^7][^8]. A function or symbol in the compiler proof of concept [^4][^5].
- **State**: In a library reload, heap data owned by the host survives and file-level globals reset [^7].
- **Changed types**: Not supported in the library practice. Adding a field can overrun nearby memory without an error [^7], and rl needs a full restart for any change of its state fields [^8].
- **Calls and loops in progress**: One game pauses its server thread at a sync point before unloading [^7]. In the compiler design, calls in progress finish in old code [^5]. Endless loops: not documented in the sources below.
- **Old and new code together**: The library practice unloads the old library [^7]. In the compiler design, new code is appended and old code stays [^5].
- **Unsafe changes**: A layout change can corrupt memory and a stale function pointer can crash [^7]. rl catches a crash and returns to the previous library, but state may be left inconsistent [^8].
- **Way back**: rl returns to the previous library after a crash [^8]. A dedicated command: not documented in the sources below.
- **Production**: Development [^7]. The compiler proof of concept is not on by default on macOS and was not fully working on Windows [^10][^11].
- **Platforms**: The library practice depends on the program; rl is tested on Windows [^8]. The compiler proofs of concept were for Linux, macOS and Windows in part [^3][^10][^11].

## Where Zig is ahead

- The library reload practice unloads old code, so reloads do not pile it up [^7].
- rl can fall back to the previous library when new code crashes [^8].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: memory of old code that is used again once nothing leads to it. It does not go back when new code crashes.

## Where nimony is ahead

- nimony patches the running program without splitting it into a host and a library [^7].
- nimony adds fields to a global object; in the Zig library practice this can overrun memory [^7].
- nimony refuses changes it cannot carry over; the Zig sources read document no such check [^7][^8].

## Sources

[^1]: [Zig 0.17.0 release notes](https://ziglang.org/download/0.17.0/release-notes.html), 2026-10-01
[^2]: [Zig downloads](https://ziglang.org/download/), 2026-11-02
[^3]: [Issue 68, hot code swapping](https://github.com/ziglang/zig/issues/68), opened 2016-01-14
[^4]: [Hot-code swapping in Zig, Jakub Konka](https://www.jakubkonka.com/2022/03/16/hcs-zig.html), 2022-03-16
[^5]: [Issue 5260, incremental linking design](https://github.com/ziglang/zig/issues/5260)
[^6]: [Hotreloading in Zig, Ziggit thread](https://ziggit.dev/t/hotreloading-in-zig/1737), 2023-09
[^7]: [How I made my Zig gameplay code hot reloadable](https://www.madrigalgames.com/blog/how-i-made-my-zig-gameplay-code-hot-reloadable/), 2026-05-19
[^8]: [rl repository](https://github.com/JustinBraben/rl), 2026-12-18
[^9]: [Watch and run step, Ziggit thread](https://ziggit.dev/t/watch-and-run-step/12831)
[^10]: [Pull request 14986, macOS proof of concept](https://github.com/ziglang/zig/pull/14986), 2023-03-19
[^11]: [Pull request 15125, Windows COFF proof of concept](https://github.com/ziglang/zig/pull/15125), 2023-03-30

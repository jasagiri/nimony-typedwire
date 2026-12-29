# Hot reload in V

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with V 0.5.3 (the weekly.2026.50 release, c5e0272) and gcc, built with `v -live`. One thread stays in a loop while the source is saved. Reproduce it with `docs/hot-reload/run.sh v`; the program and the script are in [this directory](./), the output in [`v/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new code ran and the counter and a `__global` went on; the object on the heap kept its value. |
| `new-fields` | no | A field added to the struct reads the variable behind the object (1234). |
| `loop-moves-on` | no | A loop outside live functions ran the new body of the live function it calls, but its own body does not change. While a live function that loops forever was running, the next call of a live function did not return. |
| `refuses-misfit` | no | Changing the `int` to an `f32` was accepted, and the old value reads as 7e-45. |
| `way-back` | partly | `v -live` has no revert. Only loading the old source again: it ran the old code and the counter went on. |

Differences from the pages below:

- The page had the running loop as partly, because a loop can call a live function; what a loop calls does not count here.
- When a struct that gained a field was followed by other fields in an outer struct, the new code read those at shifted places, and the counter read as garbage.

Not tested: the arm64 live reload (macOS only) and `v watch`.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | docs: heap and globals are kept |
| Changed types get new fields | no | type changes need a restart |
| A running loop moves on | no | only the live functions it calls are new |
| Refuses what does not fit | no | no layout check documented |
| Way back | partly | only by reloading older source |
| Meant for production | unknown | arm64 path is experimental |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| v -live with @[live] functions | language | replaces code, keeps state | Rebuilds marked functions as a shared library and loads it into the running program [^1][^2]. | Stopped reloading under the newer V3 compiler; fix merged 15 October 2026 [^3][^4]. Release 0.5.3 is dated 5 December 2026, but it was not verified that it contains the fix [^9]. The docs built 26 December 2026 still say it has no effect [^1]. |
| Native arm64 live reload (-b arm64) | language | replaces code, keeps state | Experimental macOS ARM64 path that swaps @[live] functions by installing new machine code and updating a function pointer [^1][^7]. | Merged 28 October 2026 [^7]; a robustness follow-up merged 18 December 2026 [^8]. |
| v watch | official tool | restarts | Watches source files, then rebuilds and reruns the program, which resets its runtime state [^1][^11]. | Described in current docs built 26 December 2026 [^1]. |

## How it works

- You mark functions with @[live], build with v -live, and a separate thread watches the source files that hold them [^1][^2].
- On a change it compiles a shared library, closes the previous one, opens the new one and binds each live function to a function pointer [^5][^6].
- Each live function is a wrapper that takes a recursive mutex, calls through the pointer and unlocks; the library swap takes the same mutex [^2][^5][^6].
- The experimental arm64 path instead checks for changes in loops of the main module and installs new code before the next iteration [^7].

## Details

- **What is replaced**: Functions marked @[live], including ones in imported modules. Unmarked functions need a restart. main runs only once even if marked [^1][^2].
- **State**: The docs say heap variables, globals and locals outside @[live] functions are kept [^1]. How code in the new library reaches the program's globals is not documented in the sources below.
- **Changed types**: Not supported. Types cannot be modified while the program runs, and data structure changes need a manual restart, which loses the state [^1][^10].
- **Calls and loops in progress**: The library swap waits for the mutex that every live call holds, so a call in progress finishes in the old code [^2][^6]. Inferred from the same design: a live function that never returns keeps the lock and blocks the swap. A loop outside live functions gets new code at its next call to a live function [^5][^6].
- **Old and new code together**: On the C path the old library is closed before the new one is opened, under the mutex [^5]. The arm64 path keeps old code pages executable so saved function pointers keep working [^7].
- **Unsafe changes**: A failed rebuild keeps the previous code [^1][^5]. If the new library cannot be opened, the program exits [^5]. No check for changed type layouts is documented in the sources below; a maintainer wrote in 2021 that such a change makes the old memory state invalid [^10].
- **Way back**: No dedicated way is documented in the sources below. Restoring the old source would trigger another reload, as for any edit [^1].
- **Production**: unknown: not documented in the sources below. The arm64 path is labelled experimental [^1].
- **Platforms**: The shared library path uses the C backend [^2]; its code has branches for Windows, macOS and other POSIX systems [^5][^6]. The arm64 path is macOS ARM64 only; Linux ARM64 and amd64 are not supported [^1][^12].

## Where V is ahead

- The shared library path goes through the C backend and has Windows support in its code [^2][^5].
- Reload is part of the program itself: saving a file is enough to trigger the rebuild and swap [^1][^2].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: a reload when a source file is saved.

## Where nimony is ahead

- nimony's unmerged pull request lets a global object gain fields and keep its value; V does not allow type changes while running [^1].
- It refuses changes such as removed fields or renumbered enum values; no such check is documented for V [^1][^10].
- It redirects every old proc, so functions need no marking; V reloads only functions marked @[live] [^1].

## Sources

[^1]: [V Documentation: Other V Features (hot code reloading)](https://docs.vlang.io/other-v-features.html), last updated 2026-12-26, commit 433f02c
[^2]: [vlib/v/live/README.md](https://github.com/vlang/v/blob/master/vlib/v/live/README.md), master
[^3]: [Issue 30198: -live never reloads with the V3 compiler](https://github.com/vlang/v/issues/30198), 2026-10-11, closed 2026-10-15
[^4]: [Pull request 30656: restore live reload in V3](https://github.com/vlang/v/pull/30656), merged 2026-10-15
[^5]: [vlib/v/live/executable/reloader.c.v](https://raw.githubusercontent.com/vlang/v/master/vlib/v/live/executable/reloader.c.v), master
[^6]: [vlib/v/gen/c/live.v](https://raw.githubusercontent.com/vlang/v/master/vlib/v/gen/c/live.v), master
[^7]: [Pull request 31231: hot code reloading in native backends](https://github.com/vlang/v/pull/31231), merged 2026-10-28
[^8]: [Pull request 31402: live reload robustness](https://github.com/vlang/v/pull/31402), merged 2026-12-18
[^9]: [V release 0.5.3](https://github.com/vlang/v/releases/tag/0.5.3), 2026-12-05
[^10]: [Discussion 11048: limitations of V's hot code reloading](https://github.com/vlang/v/discussions/11048), 2021
[^11]: [cmd/tools/vwatch.v](https://raw.githubusercontent.com/vlang/v/master/cmd/tools/vwatch.v), master
[^12]: [Issue 31298: native hot reload for amd64/riscv64](https://github.com/vlang/v/issues/31298), opened 2026-10-28, status comment 2026-12-06

# Hot reload in Odin

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with Odin dev-2026-12a and the host program of the hot reload template (commit 901bb85), unchanged, with a game package that reads commands instead of opening a window. Reproduce it with `docs/hot-reload/run.sh odin`; the program and the script are in [this directory](./), the output in [`odin/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | The counter and the object in the game memory went on; a global of the game library started again. |
| `new-fields` | no | An added `i32` fitted in the padding of the game memory, was not noticed, and read the variable behind the object (1234). An added `i64` made the game memory grow, and the host started the state again. |
| `loop-moves-on` | no | A thread inside the loop went on with the old body while new calls ran the new library. |
| `refuses-misfit` | partly | Refused only when the size of the game memory changes: an `i32` changed to `i64` started the state again, so the new code never met it. An `i32` changed to `f32` was accepted and reads as 7.00649e-45. |
| `way-back` | partly | The template has no revert. Only putting the older library back: it ran the old code and the counter went on. |

Differences from the pages below:

- A field that fits in padding does not change the size of the game memory, so the size check does not see it.

Not tested: the other demo, `core:dynlib` alone, Windows and macOS, and the reload and reset keys of the game.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | game memory survives, library globals reset |
| Changed types get new fields | no | size change restarts the state |
| A running loop moves on | no | swap happens only between update calls |
| Refuses what does not fit | partly | size check only |
| Way back | partly | only by putting the older library back |
| Meant for production | no | development only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Odin + Raylib hot reload template | third party | replaces code, keeps state | A host program reloads the game library and hands it the same game memory [^1][^2]. | Archived 2026-12-13; last commits 2026-08-08 [^6] |
| core:dynlib | official tool | loads new code, new state | Standard library for loading and unloading shared libraries, with help for loading a new version [^7]. | Documentation generated 2026-12-26 [^7] |
| Hot-reload-of-code-in-Odin-on-file-update | third party | replaces code, keeps state | Small demo that swaps one plugin library while the host keeps its arrays [^8]. | Two commits, August 2023 [^8] |

## How it works

- Odin has no reload in the language; programs load a library again themselves [^7].
- In the template, the host watches the game library, copies it to a numbered name and loads it [^2].
- The new library receives a pointer to the game memory struct that the old one allocated [^2][^3].
- If the size of that struct changed, the game is shut down and started again inside the same process [^2].

## Details

- **What is replaced**: The whole game library; the host program is not rebuilt while it runs [^2][^4].
- **State**: The game memory struct on the heap survives [^3][^4]. Library globals reset and must be pointed into that struct again [^4].
- **Changed types**: Fields are not migrated. A size change causes a full restart of the game state [^2]. A change that keeps the size is not caught by that check [^2]. The author warns that layout changes can use wrong memory and that a size check does not help when a struct reached through a pointer changes [^4].
- **Calls and loops in progress**: The host checks for a new library between calls to the update function, so an update that never returns is never replaced [^2].
- **Old and new code together**: Yes. The template keeps old libraries loaded until a full reset or shutdown [^2].
- **Unsafe changes**: A size change restarts the state [^2]. Stored procedure pointers can break, and the author says not every crash can be avoided [^4].
- **Way back**: Not documented in the sources below.
- **Production**: Development only; release builds compile the game into the program [^1][^4].
- **Platforms**: Windows, macOS and Linux; not the web build [^1][^5].

## Where Odin is ahead

- The template runs on Windows as well as macOS and Linux [^1].
- When the state struct changes size, the template restarts the game state on its own [^2].
- A key press can force a reload or a full reset [^3].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: starting the new version when a change does not fit.

## Where nimony is ahead

- nimony adds fields to a global object and keeps its value; the template restarts the state when the struct size changes [^2].
- nimony lets a loop go on in the new version at its next round; the template swaps only between update calls [^2].
- nimony needs no host and library split [^1].

## Sources

[^1]: [Odin + Raylib hot reload template](https://github.com/karl-zylinski/odin-raylib-hot-reload-game-template)
[^2]: [Template host source, main_hot_reload.odin](https://github.com/karl-zylinski/odin-raylib-hot-reload-game-template/blob/main/source/main_hot_reload/main_hot_reload.odin)
[^3]: [Template game source, game.odin](https://github.com/karl-zylinski/odin-raylib-hot-reload-game-template/blob/main/source/game.odin)
[^4]: [Hot Reload Gameplay Code, Karl Zylinski](https://zylinski.se/posts/hot-reload-gameplay-code/), 2023-09-15
[^5]: [Template README](https://github.com/karl-zylinski/odin-raylib-hot-reload-game-template/blob/main/README.md)
[^6]: [Template commit history (archived)](https://github.com/karl-zylinski/odin-raylib-hot-reload-game-template/commits/main), 2026-12-13
[^7]: [Package core:dynlib](https://pkg.odin-lang.org/core/dynlib/), 2026-12-26
[^8]: [Hot reload of code in Odin on file update](https://github.com/joaocarvalhoopen/Hot-reload-of-code-in-Odin-on-file-update), 2023-08

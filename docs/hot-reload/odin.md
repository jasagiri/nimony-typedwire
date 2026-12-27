# Hot reload in Odin

[All languages](README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | game memory survives, library globals reset |
| Changed types get new fields | no | size change restarts the state |
| A running loop moves on | no | swap happens only between update calls |
| Refuses what does not fit | partly | size check only |
| Way back | unknown | not documented |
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

# Hot reload in Rust

[All languages](README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | process memory stays, some thread locals reset |
| Changed types get new fields | no | struct changes can crash |
| A running loop moves on | partly | needs a subsecond::call boundary |
| Refuses what does not fit | no | layout changes are not refused |
| Way back | unknown | not documented |
| Meant for production | no | development tools |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Subsecond (Dioxus) | third party | replaces code, keeps state | Patches functions of a running program through a jump table, driven by the dx tool [^1][^3]. | subsecond 0.7.10, 2026-07-30; 0.8.0-alpha.4, 2026-11-27 [^4] |
| hot-lib-reloader | third party | replaces code, keeps state | Reloads a Rust dynamic library while state held by the executable stays [^6]. | 0.8.2, 2025-08-11 [^7] |

## How it works

- Rust has no reload in the language; libraries and tools add it [^1][^6].
- With Subsecond the program calls hot code through subsecond::call, and dx builds patches and installs a new jump table [^1][^3].
- A stale call unwinds to the nearest such call boundary, which runs again with the new code [^1][^2].
- With hot-lib-reloader the reloadable code is a dynamic library; a watcher closes the old one, loads the new one, and calls look up symbols by name [^6][^8][^9].

## Details

- **What is replaced**: Functions in the main crate for Subsecond; other workspace crates are not patched [^1][^3]. A whole dynamic library for hot-lib-reloader [^6].
- **State**: Globals and heap of the process stay [^1]. In Subsecond, thread locals of the patched crate reset, new globals are never dropped and changed static initializers are not seen [^1]. In hot-lib-reloader, state should live in the executable; library globals must be set up again [^6].
- **Changed types**: Not supported. Subsecond does not reload struct changes, and a new function that gets an old struct crashes [^1][^2]. hot-lib-reloader states that such changes are undefined behavior and likely crash [^6].
- **Calls and loops in progress**: Subsecond acts at call boundaries: a change to a running loop unwinds to the boundary [^1]. In the hot-lib-reloader source, a call holds a read lock, so a library function that never returns would block the reload [^8][^9]. State and the outer loop belong in the executable [^6].
- **Old and new code together**: Subsecond never unloads patch libraries, so old code stays in memory [^2]. hot-lib-reloader closes the old library before loading the new one [^8].
- **Unsafe changes**: Layout changes are not refused and can crash [^2][^6]. In hot-lib-reloader a changed signature likely crashes and a missing symbol panics [^6][^9].
- **Way back**: Not documented in the sources below. The hot-lib-reloader source deletes the old loaded copy [^8].
- **Production**: Development. Subsecond patches only with debug assertions, and dx calls hot-patching experimental in 0.7 [^1][^3]. hot-lib-reloader describes itself as a development tool [^6]. The Dioxus 0.8.0-alpha.0 notes turn hot-patching on by default [^5].
- **Platforms**: Subsecond: major platforms including wasm, not iOS devices [^1]. hot-lib-reloader: enabled by a feature flag; macOS needs code signing [^6].

## Where Rust is ahead

- Subsecond supports Linux, macOS, Windows, Android, the iOS simulator and WebAssembly, but not iOS devices [^1].
- Subsecond can restart a changed loop by unwinding to a call boundary, without waiting for the next round, when the loop is inside that boundary [^1].
- hot-lib-reloader gives the program hooks before and after each reload [^6].

## Where nimony is ahead

- nimony adds fields to a global object and keeps its value; Subsecond does not reload struct changes [^1].
- nimony refuses the type changes it cannot carry over; hot-lib-reloader documents them as undefined behavior [^6].
- nimony needs no wrapper around hot calls; Subsecond patches what is reached through subsecond::call [^1].
- nimony replaces code in the whole program; Subsecond patches only the main crate [^1].

## Sources

[^1]: [subsecond crate documentation](https://docs.rs/subsecond/latest/subsecond/)
[^2]: [subsecond source, lib.rs](https://github.com/DioxusLabs/dioxus/blob/main/packages/subsecond/subsecond/src/lib.rs)
[^3]: [Hot reload, Dioxus 0.7 guide](https://dioxuslabs.com/learn/0.7/essentials/ui/hotreload), 0.7
[^4]: [subsecond releases on docs.rs](https://docs.rs/crate/subsecond/latest), 2026-11-27
[^5]: [Dioxus releases](https://github.com/DioxusLabs/dioxus/releases)
[^6]: [hot-lib-reloader README](https://github.com/rksm/hot-lib-reloader-rs)
[^7]: [hot-lib-reloader on docs.rs](https://docs.rs/crate/hot-lib-reloader/latest), 2025-08-11
[^8]: [hot-lib-reloader source, lib_reloader.rs](https://github.com/rksm/hot-lib-reloader-rs/blob/master/src/lib_reloader.rs)
[^9]: [hot-lib-reloader source, code_gen.rs](https://github.com/rksm/hot-lib-reloader-rs/blob/master/macro/src/hot_module/code_gen.rs)

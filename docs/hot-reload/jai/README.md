# Hot reload in Jai

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Not run: the compiler is not public.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | third-party example hands over heap pointer |
| Changed types get new fields | no | example does not detect layout changes |
| A running loop moves on | no | example swaps between update calls only |
| Refuses what does not fit | no | example has no layout check |
| Way back | unknown | not documented |
| Meant for production | unknown | no official statement; example is debug only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| jai-code-hot-reloading-example (colinbellino) | third party | replaces code, keeps state | A small example, not an official tool, in which a host program reloads app code built as a dynamic library and hands a state pointer across [^1][^2]. | Last commit seen is a merge on 8 February 2025; described as a simple example [^3]. |
| jai-hot-reload (judah-caruso) | third party | replaces code, keeps state | A template in which a host program owns the memory and reloads the program as a library; it resets the state when the state size changes [^8][^9]. | Updated 8 May 2025 [^8]. |

## How it works

- The sources opened here contain no official Jai documentation and no statement by Jonathan Blow about reloading a running program.
- A third-party example builds the app as a dynamic library and the host as a separate program [^1][^4].
- The host watches the library file, and loads a numbered copy of it so that the original can be rebuilt [^5].
- When the file changes, the host calls the app's unload procedure to get a state pointer, unloads the old library, loads the new one, and passes the pointer to reload [^2][^6].
- This is a pattern written by the program author, not a language feature shown in these sources.

## Details

- **What is replaced**: In the third-party example, the whole app dynamic library is replaced; the host program is not [^1][^4].
- **State**: In the example, app state is allocated on the heap, unload returns its pointer, and reload assigns it to the new library's global [^6]. Automatic preservation of globals is unknown: not documented in the sources below.
- **Changed types**: No migration is documented. The example's author notes that it does not detect memory layout or size changes, and that such changes break in unintended ways [^1]. A second third party template resets the state when the size of its state changes [^9].
- **Calls and loops in progress**: The example's host swaps libraries from its own loop, between calls to update [^2]. What happens to a thread still running old code is unknown: not documented in the sources below.
- **Old and new code together**: The example unloads the old library before loading the new one, so it does not keep both versions [^2]. The second template keeps older libraries loaded after a reload that keeps state [^9].
- **Unsafe changes**: The example does not check for layout changes [^1]. It checks that the new library loaded, but only after unloading the old one [^2][^5].
- **Way back**: Unknown: not documented in the sources below.
- **Production**: The example is built in debug mode, and its author says a release build should disable code loading [^1]. No official position was found.
- **Platforms**: The example names dll, dylib and so files and is built for debug x64 [^1][^5]. The compiler was reported to be in beta as of August 2023 [^7].

## Where Jai is ahead

- The library approach in the third-party example handles Windows dll files as well as dylib and so files [^1][^5], while nimony's live reload covers Linux x86-64 and macOS arm64.
- In that example the app's own unload and reload procedures give the program an explicit place to clean up and hand over state [^1][^6].

## Where nimony is ahead

- nimony redirects old procedures inside the running program, so no split into host and library is needed; the Jai example requires that split and exported unload and reload procedures [^1][^6].
- nimony can add fields to a global object and keep its value, and refuses unsafe type changes; the Jai example does not detect layout changes [^1].
- nimony keeps globals in place without user code; the Jai example passes a state pointer by hand [^6].

## Sources

[^1]: [colinbellino/jai-code-hot-reloading-example README](https://github.com/colinbellino/jai-code-hot-reloading-example)
[^2]: [main.jai in the same repository](https://github.com/colinbellino/jai-code-hot-reloading-example/blob/main/main.jai)
[^3]: [Commit history of the same repository](https://github.com/colinbellino/jai-code-hot-reloading-example/commits/main), 23 August 2024 to 8 February 2025
[^4]: [build_app.jai in the same repository](https://raw.githubusercontent.com/colinbellino/jai-code-hot-reloading-example/main/build_app.jai)
[^5]: [app_loader.jai in the same repository](https://raw.githubusercontent.com/colinbellino/jai-code-hot-reloading-example/main/app_loader.jai)
[^6]: [app.jai in the same repository](https://raw.githubusercontent.com/colinbellino/jai-code-hot-reloading-example/main/app.jai)
[^7]: [Wikipedia: Jai (programming language)](https://en.wikipedia.org/wiki/Jai_%28programming_language%29), status as of August 2023
[^8]: [jai-hot-reload README (judah-caruso)](https://github.com/judah-caruso/jai-hot-reload), updated 2025-05-08
[^9]: [jai-hot-reload source/host.jai](https://github.com/judah-caruso/jai-hot-reload/blob/main/source/host.jai)

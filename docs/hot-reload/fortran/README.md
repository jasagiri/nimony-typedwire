# Hot reload in Fortran

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with gfortran 15.2.0. A Fortran host opens a shared library with `dlopen` through `iso_c_binding`, looks its procedures up again after each load and closes the old library. Reproduce it with `docs/hot-reload/run.sh fortran`; the program and the script are in [this directory](./), the output in [`fortran/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | The counter and the object that the host owns went on; a module variable of the library started again. |
| `new-fields` | no | A library whose type has one more field reads the variable behind the object (1234). |
| `loop-moves-on` | no | A thread inside the loop went on with the old body while new calls ran the new library. Closing the old library under it ended the process with a segmentation fault. |
| `refuses-misfit` | no | Changing the `integer` to a `real` was accepted, and the old value reads as 7.00649E-45. |
| `way-back` | partly | Nothing to go back with. Only loading the older library: it ran the old code and the counter went on. |

No difference from the pages below was seen.

Not tested: stdlib_load_library, libfde, LFortran and Intel Fortran.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | host data stays, reloaded library globals reset |
| Changed types get new fields | no | no data migration in library reload |
| A running loop moves on | no | new code needs a fresh symbol lookup |
| Refuses what does not fit | no | library interface is not checked |
| Way back | partly | only by loading an older build |
| Meant for production | unknown | no statement about live replacement |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Shared library reload (dlopen, LoadLibrary; stdlib_load_library) | third party | loads new code, new state | A host program opens a shared library and looks up its symbols at run time; stdlib_load_library is a community standard library module for this, not part of the Fortran language [^1][^2]. | Module merged into fortran-lang/stdlib on 4 October 2026; which release ships it is unknown (not documented in the sources below) [^1] |
| libfde | third party | loads new code, new state | Fortran extension library whose page lists plugin loading and dynamic reload of code parts, without explaining how reload treats state [^3]. | unknown (not documented in the sources below) [^3] |
| LFortran interactive mode and Jupyter kernel | third party | loads new code, new state | In a live session, a later cell can declare a name again, but the new declaration shadows the old one and earlier compiled code keeps calling the old one, so this replaces code only for later cells [^4]. | Alpha; latest release found is v0.71.0, dated 16 December (year not shown on the page) [^5][^6] |
| Visual Studio Hot Reload (formerly Edit and Continue) with Intel Fortran | official tool | replaces code, keeps state | The Microsoft page on supported native changes is about C++; whether any Fortran code can be edited while debugging is unknown (not documented in the sources below) [^7][^8]. | Intel notes (updated 2018) only describe Fortran debugging of mixed-language programs with native edit and continue enabled for the C/C++ part [^8] |

## How it works

- No source opened here documents a way, built into Fortran or a Fortran compiler, to replace procedures in a running program.
- The usual building block is to put code in a shared library and load it at run time with dlopen on POSIX or LoadLibrary on Windows, which stdlib_load_library wraps for Fortran [^1].
- To reload, the program closes the library, opens the new build and looks up the addresses again; this sequence is assembled from the loader calls and is not a Fortran feature [^1][^2].
- The old library is only unloaded when its reference count reaches zero and nothing else needs it, and otherwise opening it again returns the object already in memory [^2].
- Swapping a shared library without relinking the main program is documented for gfortran and Intel Fortran, but that page does not describe doing it during a run [^9].

## Details

- **What is replaced**: With library reload, a whole shared library [^1][^2]. In LFortran interactive mode, one cell of declarations, which shadows and does not replace earlier ones [^4].
- **State**: The process keeps running, so data owned by the host stays. Static and global variables of an unloaded library start again from fresh initialization when it is loaded again [^2].
- **Changed types**: unknown for Fortran (not documented in the sources below). The loader calls give no data migration [^1][^2].
- **Calls and loops in progress**: unknown (not documented in the sources below). With a reloaded library the program has to look up the new address to call new code [^1].
- **Old and new code together**: An old library can stay resident while references to it remain [^2]. In LFortran, old and new declarations both stay alive, and old code keeps using the old one [^4].
- **Unsafe changes**: A replacement library's interface is not checked by the compiler or linker, so it must match exactly [^9]. The result of a mismatch is unknown (not documented in the sources below). LFortran has an open bug where redefining a bind(C) procedure is accepted but the old body still runs [^10].
- **Way back**: No dedicated way is documented for Fortran; loading an older library build is the manual option.
- **Production**: Library loading is offered as a base for plugins and optional back ends, with no statement about live replacement in production [^1]. LFortran calls itself alpha and names GFortran for production use [^5].
- **Platforms**: Library loading: POSIX systems and Windows [^1]. LFortran runs on Linux, macOS, Windows and WebAssembly [^5].

## Where Fortran is ahead

- LFortran offers an interactive prompt and Jupyter kernel where new code can be added to a live session, though the project is alpha [^4][^5].
- Loading a new shared library works with established compilers on both Windows and POSIX systems, while nimony's live reload targets only Linux x86-64 and macOS arm64 [^1][^9].

## Where nimony is ahead

- nimony redirects existing callers to the new procs, while in LFortran code compiled earlier keeps the old definition [^4].
- nimony keeps globals in place across a reload, while an unloaded and reloaded library starts its static and global variables again [^2].
- nimony refuses several data layout changes that would break live values, while a swapped Fortran library gets no interface check from the compiler or linker [^9].

## Sources

[^1]: [feat (system): run-time loading of shared libraries, fortran-lang/stdlib PR 1216](https://github.com/fortran-lang/stdlib/pull/1216), merged 4 October 2026
[^2]: [dlopen(3), Linux manual page](https://man7.org/linux/man-pages/man3/dlopen.3.html)
[^3]: [Zorkator/libfde README](https://github.com/Zorkator/libfde)
[^4]: [Interactive evaluation: one TranslationUnit per cell, LFortran docs](https://docs.lfortran.org/en/interactive_cells/)
[^5]: [LFortran home page](https://lfortran.org/)
[^6]: [LFortran release v0.71.0](https://github.com/lfortran/lfortran/releases/tag/v0.71.0), 16 December
[^7]: [Supported Code Changes (C++), Visual Studio](https://learn.microsoft.com/en-us/visualstudio/debugger/supported-code-changes-cpp), updated 8 October 2026
[^8]: [Intel Parallel Studio XE 2019 Composer Edition Fortran Debug Solutions Release Notes](https://www.intel.com/content/www/us/en/developer/articles/release-notes/intel-parallel-studio-xe-2019-composer-edition-fortran-debug-solutions-release-notes.html), updated 11 April 2018
[^9]: [Managing libraries (static and dynamic libraries), fortran-lang.org](https://fortran-lang.org/learn/building_programs/managing_libraries/)
[^10]: [LFortran issue 18104: redefining a bind(C) procedure is silently ignored](https://github.com/lfortran/lfortran/issues/18104), opened 17 November 2026

# Hot reload in Delphi / Object Pascal

[All languages](README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## Checked by running

On 2026-12-27 hotfpc 1.2.1 was run on Linux x86-64 with Free Pascal 3.2.2, with `--no-restart` and once without it. Delphi itself needs a license and was not run. Run it again with `docs/hot-reload/run.sh delphi-object-pascal`; the code is in [`delphi-object-pascal/`](delphi-object-pascal/).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new routine ran in the same process; a counter of the replaced unit and one of another unit went on, and the object kept its value. |
| `new-fields` | no | hotfpc reported `restart needed` for the changed class and did not swap. Without `--no-restart` the program was started again and the counter began anew. |
| `loop-moves-on` | no | The running routine went on with the old body. A routine that calls itself in tail position, compiled with `-O2`, also went on with the old body. |
| `refuses-misfit` | yes | A field changed from `Integer` to `Single` was not swapped and the program went on, with `--no-restart`. Without it the program is started again, so new code never meets the old object. |
| `way-back` | partly | There is no command for it. Saving the old source swapped the old code in, and the counter went on. |

The answer at a glance stays `partly` because of the gaps that the hotfpc documentation names, which were not tried. Not tried: delphi-hotreload, runtime packages, and Free Pascal dynamic packages.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | hotfpc swaps keep them; restarts lose them |
| Changed types get new fields | no | layout change forces a restart |
| A running loop moves on | no | running routine keeps old code until return |
| Refuses what does not fit | partly | detected cases restart; documented gaps remain |
| Way back | partly | save the old source again |
| Meant for production | no | documented as a development tool |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| hotfpc | third party | replaces code, keeps state | For Free Pascal: swaps saved unit changes into the running program, and restarts it with fresh state when a swap does not fit [^1][^2][^3]. | Releases from 1.0.0 (13 Nov) to 1.2.1 (26 Nov); the release page shows no year [^4]. |
| delphi-hotreload | third party | replaces code, keeps state | Delphi 12 plugin for VCL Win32 that applies form file edits and routine body changes to the running exe; structural changes need a restart that restores part of the screen state [^5]. | v0.1.0, first public release, dated 23 Nov with no year on the page [^6]. |
| Runtime packages (BPL), LoadPackage and UnloadPackage | language | loads new code, new state | A program can load and unload packages of compiled code, but it must store and restore any state across a reload itself [^7][^8]. | Discussed as a Delphi facility in forum posts; official documentation pages refused automated fetching [^7][^8]. |
| Free Pascal and Lazarus dynamic packages | language | loads new code, new state | Packages of components and code that can be loaded at run time; the source does not say whether they can be unloaded or replaced [^9]. | Reported on 20 Oct 2026, with no version number given [^9]. |

## How it works

- The sources below document no official Delphi feature that replaces code in a running program; the best documented way found for Object Pascal is the third party tool hotfpc for Free Pascal [^1][^7].
- You start the program through hotfpc, which adds a small agent unit; on each save it compiles the change, loads the new code, binds it to existing variables and redirects the old routines to it [^1].
- If an edit changes something the running program depends on, hotfpc names the declaration and restarts the program, which loses state; an option keeps the old code running instead [^2][^3].
- For Delphi 12, the delphi-hotreload plugin copies changed routines into the running exe and puts a jump at each old routine [^5].
- Without such tools, Delphi programmers can split code into runtime packages and write the state save and restore themselves, or restart [^7].

## Details

- **What is replaced**: hotfpc: changed unit code, redirected routine by routine; the main program block is not swapped [^1][^3]. delphi-hotreload: changed routine bodies and form file differences [^5]. Packages: a whole package [^7][^8].
- **State**: A hotfpc swap keeps variables, objects, open files and threads; a restart keeps no state and skips finalization sections [^1][^3]. delphi-hotreload keeps objects, forms and globals for body changes; its restart restores open screens and typed text but not modal forms or data-bound controls [^5]. A unit initialization section does not run again after a swap [^2].
- **Changed types**: hotfpc restarts when a variable's size or a record or class layout changes, when virtual methods or the parent class change, and in units when a field moves or changes type; existing data is not converted [^2][^10]. delphi-hotreload needs a restart for new fields, virtual methods, published members and global variables [^5].
- **Calls and loops in progress**: In hotfpc a routine that is running during a swap keeps its old code until it returns, and later calls run the new code [^2]. So an endless loop in such a routine, or in the main block, stays in old code; the second point follows from the documented rule [^2]. delphi-hotreload: unknown, not documented in the sources below [^5].
- **Old and new code together**: In hotfpc old and new code coexist: running routines and the main block keep old code, old entry points jump to new code (nested routines are an exception), and memory for new code is never freed [^2][^3]. delphi-hotreload removes its earlier hooks before it applies a new patch [^12].
- **Unsafe changes**: hotfpc restarts on the layout changes it detects, and a compile error leaves the running code unchanged [^1][^2]. Its documented gaps: a same-size type change in the program file is not detected and can be swapped incorrectly, and on Linux a thread that blocks the agent's signal can cause races [^3]. delphi-hotreload applies nothing on a compile error; other unfit changes are unknown beyond the restart cases [^5]. Unloading a Delphi package can cause access violations, as one forum case reports [^8].
- **Way back**: hotfpc: unknown, not documented in the sources below. delphi-hotreload: its design note says that restoring the source and patching again restores the original code; no separate rollback command is described [^12].
- **Production**: Development. hotfpc advises shipping a plain fpc build [^3]. delphi-hotreload says it is for development and releases should be built without it [^5].
- **Platforms**: hotfpc: macOS arm64 and x86-64, Linux x86-64 and arm64, Windows x86-64, with Free Pascal 3.2.2 or later; no 32-bit targets and no hardened macOS programs [^3][^11]. delphi-hotreload: Delphi 12, VCL, Win32 only [^5].

## Where Delphi / Object Pascal is ahead

- hotfpc also runs on Windows, Linux arm64 and macOS x86-64, and restarts the program by itself when a change cannot be swapped [^2][^11].
- delphi-hotreload applies form file edits, such as added or removed components, to live forms without compiling, and restores parts of the screen after a restart [^5].

nimony has a part of this as an [extension](nimony.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: starting the new version when a change does not fit.

## Where nimony is ahead

- nimony can add fields to a global of object type and keep its value, while hotfpc restarts on a field addition and delphi-hotreload requires a restart for new fields [^5][^10].
- nimony moves a loop to the new version at its next round under stated conditions, while hotfpc keeps a running routine in old code until it returns [^2].

## Sources

[^1]: [frostney/hotfpc README](https://github.com/frostney/hotfpc)
[^2]: [hotfpc guide: saves and restarts](https://raw.githubusercontent.com/frostney/hotfpc/main/docs/guides/saves-and-restarts.md)
[^3]: [hotfpc reference: limits](https://raw.githubusercontent.com/frostney/hotfpc/main/docs/reference/limits.md)
[^4]: [hotfpc releases](https://github.com/frostney/hotfpc/releases)
[^5]: [LuizZamzicki/delphi-hotreload README (Portuguese)](https://raw.githubusercontent.com/LuizZamzicki/delphi-hotreload/main/README.md)
[^6]: [delphi-hotreload release v0.1.0](https://github.com/LuizZamzicki/delphi-hotreload/releases/tag/v0.1.0)
[^7]: [Delphi-PRAXiS: Hot Reload in Delphi?](https://en.delphipraxis.net/topic/5750-hot-reload-in-delphi/)
[^8]: [Delphi-PRAXiS: passing a record to a dynamic package procedure](https://en.delphipraxis.net/topic/10626-whats-the-proper-way-to-pass-a-record-to-a-dynamic-package-procedure/)
[^9]: [Hackaday: Lazarus and the Free Pascal compiler gain dynamic package support](https://hackaday.com/2026/10/20/lazarus-and-the-free-pascal-compiler-gain-dynamic-package-support/), 2026-10-20
[^10]: [hotfpc guide: edits](https://raw.githubusercontent.com/frostney/hotfpc/main/docs/guides/edits.md)
[^11]: [hotfpc documentation site](https://frostney.github.io/hotfpc/)
[^12]: [delphi-hotreload design note (COMO-FUNCIONA.md)](https://github.com/LuizZamzicki/delphi-hotreload/blob/main/docs/COMO-FUNCIONA.md)

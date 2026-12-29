# Hot reload in Beef

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 Beef was not run. Beef swaps code only for a program that runs under its IDE; the releases are Windows installers, and hot swapping on Linux needs the IDE built from source with an LLDB backend that is in no release. Building the IDE from source was not tried. `docs/hot-reload/run.sh beef` prints the answers below from [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | not tested | No release that could be run on Linux x86-64 has hot swapping. |
| `new-fields` | not tested | No release that could be run on Linux x86-64 has hot swapping. |
| `loop-moves-on` | not tested | No release that could be run on Linux x86-64 has hot swapping. |
| `refuses-misfit` | not tested | No release that could be run on Linux x86-64 has hot swapping. |
| `way-back` | not tested | No release that could be run on Linux x86-64 has hot swapping. |

The answers at a glance are still those of the pages listed below.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | process keeps running; code patched in place |
| Changed types get new fields | no | layout change refused while old instances live |
| A running loop moves on | no | running method stays in old code |
| Refuses what does not fit | yes | unfit layout change is a compile error |
| Way back | unknown | no dedicated way documented |
| Meant for production | no | documented as an IDE development feature |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Beef IDE hot compile (hot code swapping) | official tool | replaces code, keeps state | The IDE recompiles changed source and patches the new object files into the program it is running [^1][^9]. | In the repository; Linux default enabled 2026-11-30 [^3]. Latest release page seen is 0.43.5, dated 19 March with no year shown [^8]. |

## How it works

- You run the program through the IDE, edit the source and request a compile [^1].
- If the compile succeeds, new object files are patched into the running executable [^1].
- A jump to the new method is inserted at the start of each changed method [^1].
- On Windows this relies on the IDE's own debugger engine [^4]. An LLDB backend for Linux with hot compile was merged in October 2026 [^2].
- Debug configurations on Linux now enable hot swapping by default, as on Windows [^3].
- The BeefBuild command line tool disables hot swapping [^5].

## Details

- **What is replaced**: Changed methods are redirected, and the unit loaded into the program is the new object file [^1].
- **State**: The running process is patched, so it is not restarted [^1]. In the LLDB backend, data in a hot loaded object stays bound to its original storage, but data whose type changed size uses new storage [^2]. How that new storage is initialized is unknown (not documented in the sources below).
- **Changed types**: Struct and class layouts may change only if the program can use the new layout exclusively [^1]. Live allocations of the old layout, or use of it on the active call stack, give a compile error [^1]. A test shows the change being accepted after the live instance is deleted [^7]. Existing objects are not migrated to a new layout [^1].
- **Calls and loops in progress**: New code is used only for methods called after the patch, so a long running method keeps executing old code [^1].
- **Old and new code together**: Old and new code can run at the same time [^1]. The IDE keeps the old source mapping for stepping and breakpoints in replaced methods [^1]. The LLDB backend frees some unreferenced old images and pins others [^2].
- **Unsafe changes**: A layout change that does not fit is a compile error, not a crash or data corruption [^1]. In the LLDB backend, a lambda with incompatibly changed captures is not redirected, and calling the old version stops with an error [^2]. A failed hot load on LLDB is undone; if the undo fails the program stays stopped and must be restarted [^6].
- **Way back**: unknown (not documented in the sources below). The automatic undo of a failed load is not a way to return to an earlier version [^6].
- **Production**: A development feature: it is documented for applications executed through the IDE [^1]. Production use is not documented in the sources below.
- **Platforms**: Windows, and Linux through LLDB in the current repository [^2][^3]. Defaults cover non-release configurations, and a Linux platform selected from a Windows host (WSL) is excluded [^3]. The FAQ still describes hot swapping as tied to the Windows debugger [^4]. Whether Linux support is in a tagged release is unknown. macOS hot swapping is not documented in the sources below.

## Where Beef is ahead

- Changed struct and class layouts are accepted, including for heap types, when no old instances are live or on the stack [^1][^7].
- The documentation says virtual methods can be added and removed during a hot compile [^1].
- The IDE debugger can step through replaced old methods and move new breakpoints onto them [^1].

## Where nimony is ahead

- nimony can add fields to a global object and keep its value. Beef does not document this, and its LLDB backend gives data that changed size new storage [^2].
- nimony covers macOS arm64, for which the Beef sources below document no hot swapping [^2][^3].

## Sources

[^1]: [Beef documentation: Hot Compiling](https://www.beeflang.org/docs/ide/hotcompile/)
[^2]: [beefytech/Beef PR 2527: LLDB Linux debugger support, including hot compilation](https://github.com/beefytech/Beef/pull/2527), merged 2026-10-06
[^3]: [beefytech/Beef PR 2628: Default to hot swapping on Linux as on Windows](https://github.com/beefytech/Beef/pull/2628), merged 2026-11-30
[^4]: [Beef FAQ](https://www.beeflang.org/docs/faq/)
[^5]: [beefytech/Beef issue 2564: Duplicate hot-swap symbols](https://github.com/beefytech/Beef/issues/2564), closed 2026-10-10
[^6]: [beefytech/Beef PR 2562: undo a failed hot load](https://github.com/beefytech/Beef/pull/2562), merged 2026-10-09
[^7]: [Beef test script HotSwap_LiveTypes](https://raw.githubusercontent.com/beefytech/Beef/master/IDE/Tests/Test1/scripts/HotSwap_LiveTypes.txt)
[^8]: [beefytech/Beef releases, tag 0.43.5](https://github.com/beefytech/Beef/releases/tag/0.43.5)
[^9]: [beefytech/Beef repository README](https://github.com/beefytech/Beef)

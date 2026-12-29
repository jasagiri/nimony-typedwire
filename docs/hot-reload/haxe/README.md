# Hot reload in Haxe

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 a Haxe 4.3.7 program was run on Linux x86-64 with `hl --hot-reload` and `hl.Api.checkReload()`, on HashLink 1.16.0 and, for comparison, on the VM built from the master branch at commit 458d8cc. Run it again with `docs/hot-reload/run.sh haxe`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | 1.16: the new function ran in the same process; the counter and a static of the replaced class went on. master: the same. |
| `new-fields` | no | 1.16: the reload was taken without an error, a new object had the field and the old one did not. master: the old object got the field with the value 1 of the initializer. |
| `loop-moves-on` | no | The running loop went on with the old body, on both. |
| `refuses-misfit` | no | 1.16: the VM logged that the type had changed and ran the new code; a new object held `"five"`, the old one 5. master: the change was applied without a message, and the old object held `"five"` instead of 5. |
| `way-back` | partly | There is no rollback of its own. Compiling the first version again and reloading ran the old code, and the counter went on. |

On master, a first version of the test did not reload at all while the running `main` function used the changed class: the VM said that the reload was delayed because of it. Not tried: hotreload-hx, haxe-modular, haxe-loader and cppia.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | global storage is reused |
| Changed types get new fields | no | not in 1.16; unreleased master upgrades objects |
| A running loop moves on | no | the running loop keeps the old body |
| Refuses what does not fit | no | 1.16 logs the change and goes on |
| Way back | partly | reload the version before |
| Meant for production | no | experimental, meant for development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| HashLink hot reload (hl --hot-reload, hl.Api.checkReload) | official tool | replaces code, keeps state | The HashLink JIT VM loads changed bytecode into the running program and switches changed functions to new code [^1]. | Marked experimental; HashLink 1.12 (2022-04-28) lists it [^1][^3]; latest release 1.16 is dated 2026-08-03 [^4]. |
| HashLink hot reload rewrite (master branch) | official tool | replaces code, keeps state | A newer implementation in the VM source that also upgrades live objects when a class changes [^19]. | Added 18 November 2026, latest commit seen 25 December 2026; not part of release 1.16 [^20]. |
| hotreload-hx | third party | replaces code, keeps state | Reloads Haxe compiled to JavaScript in a browser or Node, keeping static variables and reachable objects [^8]. | Repository created 2026-09-29, last push 2026-12-26 [^9]. |
| haxe-modular (standalone HMR) | third party | loads new code, new state | Reloads split JavaScript modules through LiveReload while the app keeps running; new instances use new code and existing instances keep old code, so it is module reloading rather than full hot code replacement [^10]. | Not archived, last push 2026-04-02 [^11]. |
| haxe-loader for Webpack | third party | loads new code, new state | Runs the Haxe compiler inside Webpack and can be used with Webpack's hot module replacement; the README does not document that Haxe state survives [^12]. | Not archived, last push 2023-02-27 [^13]. |
| cppia (cpp.cppia.Module) | language | loads new code, new state | A C++ host loads, boots and runs script modules at run time [^14][^15]. | In the Haxe 4.3.7 API [^15]; a request for a way to release old modules, opened 2026-10-20, shows as closed with no linked fix [^16]. |

## How it works

- The main way is HashLink: start the program with hl --hot-reload and call hl.Api.checkReload() in the main loop, or compile Heaps projects with -D hot-reload [^1].
- The call checks the bytecode file for changes and, when it changed, the VM compiles the changed functions and patches calls to use them [^1].
- In the 1.16 source, the new module shares the old module's global storage and appends new globals after it [^2].
- The method patch overwrites the start of the old function with a jump through a function pointer slot [^7].
- Haxe can also compile HashLink to C for release builds [^5][^6]; the sources below do not document hot reload for that mode.
- The master branch has a newer implementation that stops all threads while it patches [^19]. The sources below document it only as code, not in a manual [^19].

## Details

- **What is replaced**: Functions. The VM matches them by signature and recompiles those whose body hash differs; new functions are compiled too [^17][^2].
- **State**: The global storage is reused, so global values stay; new globals are zeroed and then initialized [^17][^2]. The wiki says static variables of newly added types are not initialized [^1]. In the master branch, globals are matched to their old slots and new ones are added in reserved space [^19].
- **Changed types**: The wiki says adding, removing, modifying or moving a class field makes hot reload fail, because existing objects use the old layout [^1]. The 1.16 source logs a changed type and does not abort at that point [^2]. The unreleased master branch is different: it finds live objects and rebuilds them, matching fields by name; added fields get constants taken from the constructor or zero, and removed fields are dropped [^19].
- **Calls and loops in progress**: Not documented in the sources below. From the source, only the entry of an old function is redirected [^7], so we infer that a running call, including an endless loop, stays in old code while the functions it calls can change. In the master branch, a reload that would change a type used by a function on a stack is delayed and tried again [^19].
- **Old and new code together**: Old and new compiled code can exist together: the new module is added next to the old one [^17]. How long old code stays during hot reload is not documented in the sources below.
- **Unsafe changes**: The wiki says class field changes fail and warns that a reload may cause bugs or not work [^1]. In the 1.16 source a changed type is logged while the reload goes on, so do not assume such a change is refused safely [^2]. A JIT failure makes the patch return false [^2]. The master branch refuses some changes and keeps the previous code running, for example removing an enum constructor that a live value uses [^19].
- **Way back**: Unknown: not documented in the sources below.
- **Production**: The wiki calls it experimental [^1]. The HashLink site suggests the JIT for daily development and HL/C for final releases [^5].
- **Platforms**: HashLink JIT mode. The site lists x86 and x86-64 for the JIT [^5]. An AArch64 backend with lightly tested hot reload was merged on 2026-12-05, after release 1.16 [^18][^4].

## Where Haxe is ahead

- HashLink hot reload is part of released versions of an official VM, listed since 1.12 [^3], and is turned on with a runtime flag and one call [^1].
- For JavaScript targets, the third party hotreload-hx gives added fields their initializers on existing objects, carries over some renamed fields, and updates old closures' named calls [^8].
- The unreleased master branch upgrades existing heap objects when their class changes, while nimony refuses a changed type that may have values on the heap [^19].

## Where nimony is ahead

- nimony adds fields to a global object and keeps its value, while the released HashLink hot reload does not support class field changes [^1].
- nimony refuses changes it finds unsafe, while the HashLink 1.16 source only logs a changed type and continues [^2].
- nimony can continue a loop in new code at its next round under stated conditions, while the HashLink patch redirects only function entry (inference) [^7].

## Sources

[^1]: [Hot Reload, HashLink wiki](https://github.com/HaxeFoundation/hashlink/wiki/Hot-Reload)
[^2]: [HashLink 1.16 src/module.c](https://cdn.jsdelivr.net/gh/HaxeFoundation/hashlink@1.16/src/module.c), 1.16
[^3]: [HashLink release 1.12 (GitHub API)](https://api.github.com/repos/HaxeFoundation/hashlink/releases/tags/1.12), 2022-04-28
[^4]: [HashLink releases (GitHub API)](https://api.github.com/repos/HaxeFoundation/hashlink/releases?per_page=5), 2026-08-03 for 1.16
[^5]: [HashLink home page](https://hashlink.haxe.org/)
[^6]: [HashLink/C Compilation, Haxe Manual](https://haxe.org/manual/target-hl-c-compilation.html)
[^7]: [HashLink pull request 932 diff (hl_jit_patch_method)](https://patch-diff.githubusercontent.com/raw/HaxeFoundation/hashlink/pull/932.diff), merged 2026-12-05
[^8]: [hotreload-hx README](https://github.com/whirlinggizmo/hotreload-hx)
[^9]: [hotreload-hx repository data](https://api.github.com/repos/whirlinggizmo/hotreload-hx), 2026-12-26
[^10]: [haxe-modular Hot Module Replacement guide](https://raw.githubusercontent.com/elsassph/haxe-modular/master/doc/hmr-usage.md)
[^11]: [haxe-modular repository data](https://api.github.com/repos/elsassph/haxe-modular), 2026-04-02
[^12]: [webpack-haxe-loader README](https://github.com/jasononeil/webpack-haxe-loader)
[^13]: [webpack-haxe-loader repository data](https://api.github.com/repos/jasononeil/webpack-haxe-loader), 2023-02-27
[^14]: [Getting started with cppia, Haxe Manual](https://haxe.org/manual/target-cppia-getting-started.html)
[^15]: [cpp.cppia.Module API](https://api.haxe.org/cpp/cppia/Module.html), Haxe 4.3.7
[^16]: [libhxcpp issue 238: CPPIA module release API](https://github.com/openfl/libhxcpp/issues/238), 2026-10-20
[^17]: [HashLink 1.14 src/module.c](https://cdn.jsdelivr.net/gh/HaxeFoundation/hashlink@1.14/src/module.c), 1.14
[^18]: [HashLink pull request 932: AArch64 JIT backend](https://github.com/HaxeFoundation/hashlink/pull/932), merged 2026-12-05
[^19]: [HashLink src/reload.c (master branch)](https://raw.githubusercontent.com/HaxeFoundation/hashlink/refs/heads/master/src/reload.c), master, read 2026-12-27
[^20]: [Commit history of HashLink src/reload.c](https://github.com/HaxeFoundation/hashlink/commits/master/src/reload.c), 2026-11-18 to 2026-12-25

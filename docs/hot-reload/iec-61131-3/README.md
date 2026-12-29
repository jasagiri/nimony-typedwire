# Hot reload in IEC 61131-3 (CODESYS, TwinCAT)

[All languages](../README.md) · Group: Industrial and database

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Not run: it needs the CODESYS or TwinCAT tools and a controller.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | variables keep values |
| Changed types get new fields | yes | instances copied, new fields initialised |
| A running loop moves on | partly | cyclic programs yes; inner loops undocumented |
| Refuses what does not fit | partly | many refused; pointer risks remain |
| Way back | unknown | no revert command described |
| Meant for production | yes | used on plants, with warnings |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| CODESYS Online Change | official tool | replaces code, keeps state | Downloads only the changed parts into the running PLC application without stopping it [^1]. | A third party tracker lists V3.5 SP22 Patch 6 add-on update, 2026-12-09 [^2]. |
| TwinCAT 3 PLC Online Change | official tool | replaces code, keeps state | The same kind of change for TwinCAT PLC projects [^3][^4]. | TwinCAT 3.1 Build 4026 is the current build [^5]. |
| Full download | official tool | loads new code, new state | Used when an online change is not possible; the application is initialised again [^1][^6]. | Part of both tools [^1][^3]. |

## How it works

- The engineering tool compares the edited project with the running one and offers an online change at login [^1][^4].
- Only modified parts are loaded; the running application is not stopped or restarted [^1][^3].
- If a function block declaration changed, instances are moved to new memory: values are copied and FB_Exit, FB_Init and FB_Reinit run with a copy flag [^6][^7].
- The program is run cyclically by a task; during the change itself the program cannot run, which can cause jitter [^8][^9].

## Details

- **What is replaced**: Changed program units; affected function block instances are copied [^1][^10].
- **State**: Variables keep their values; application initialisation such as homing is not run again [^1][^3].
- **Changed types**: Added, removed or retyped variables cause all instances of that block to be copied; a memory reserve can avoid copying for new variables [^10][^11]. New variables get their declared initial value [^6].
- **Calls and loops in progress**: Programs are called cyclically, so later cycles run the new code [^8]. The exact switch moment and endless loops are not documented in the sources below.
- **Old and new code together**: Old and new instances exist only during the copy [^6]. Running two code versions of PLC blocks is not documented in the sources below. TwinCAT C++ modules use a separate mechanism where a new module version is created while the old one runs and the switch is made between task cycles [^15].
- **Unsafe changes**: Some changes are refused and need a full download, for example changed check functions, task configuration or block base types [^1][^12]. Pointers can keep old addresses; TwinCAT 4026 updates many of them [^1][^13].
- **Way back**: unknown: a revert command is not documented in the sources below. The boot application is only updated if you choose to [^14].
- **Production**: Meant for running plants; both vendors warn that errors can damage equipment or injure people [^1][^3].
- **Platforms**: CODESYS and TwinCAT runtimes, engineering on Windows [^2][^5].

## Where IEC 61131-3 (CODESYS, TwinCAT) is ahead

- Instances of changed function blocks are moved, with hooks that let the program adjust them [^6].
- It is a routine, vendor supported operation on running industrial controllers [^1][^3].
- Variables can be removed or added in function blocks during the change [^10].

## Where nimony is ahead

- nimony refuses a changed type that may have values on the heap; the PLC documents read do not describe heap objects at all [^1][^6].
- nimony targets general native programs, while this works inside a PLC runtime [^1][^3].

## Sources

[^1]: [CODESYS command: Online Change](https://content.helpme-codesys.com/en/CODESYS%20Development%20System/_cds_cmd_online_change.html), no date shown
[^2]: [CODESYS release tracker (third party)](https://updatealert.io/updates/codesys/codesys-development-system/variants/codesys-development-system-v3-5-sp2x/2026-12-09/codesys-v3-5-sp22-patch-6-add-on-update-codesys-v3-5-sp22-patch-6), 2026-12-09
[^3]: [Beckhoff: command Online Change](https://infosys.beckhoff.com/content/1033/tc3_plc_intro/2531444363.html), no date shown
[^4]: [Beckhoff: performing an online change](https://infosys.beckhoff.com/content/1033/tc3_plc_intro/2528041355.html), no date shown
[^5]: [TwinCAT 3.1 Build 4026](https://www.beckhoff.com/en-en/products/automation/twincat/twincat-3-build-4026/), 2026
[^6]: [CODESYS: FB_Init, FB_Reinit, FB_Exit](https://content.helpme-codesys.com/en/CODESYS%20Development%20System/_cds_method_fb_init_fb_reinit.html), no date shown
[^7]: [Beckhoff: FB_init operating cases](https://infosys.beckhoff.com/content/1033/tc3_plc_intro/6415331211.html), no date shown
[^8]: [CODESYS: configuring a task](https://content.helpme-codesys.com/en/CODESYS%20Development%20System/_cds_creating_task_configuration.html), no date shown
[^9]: [Beckhoff: attribute call_after_online_change_slot](https://infosys.beckhoff.com/content/1033/tc3_plc_intro/2529606283.html), no date shown
[^10]: [ABB AC500: object interface](https://help.plc.abb.com/_cds_obj_interface.html), no date shown
[^11]: [CODESYS: configuring memory reserve](https://content.helpme-codesys.com/en/CODESYS%20Development%20System/_cds_configuring_memory_reserve.html), no date shown
[^12]: [ABB AC500: command Online Change](https://help.plc.abb.com/AB270_en/_cds_cmd_online_change.html), no date shown
[^13]: [Beckhoff: POINTER](https://infosys.beckhoff.com/content/1033/tc3_plc_intro/2529453451.html), no date shown
[^14]: [ABB AC500: generating boot applications](https://help.plc.abb.com/AB270_en/_cds_creating_a_boot_application.html), no date shown
[^15]: [Beckhoff: TwinCAT C++ Online Change](https://infosys.beckhoff.com/content/1033/tc3_c/6777821323.html), no date shown

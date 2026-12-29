# Hot reload in Erlang

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 on 2026-12-27 with Erlang/OTP 29.2.1 (image erlang:29.2.1.0-slim), with release_handler, .appup and relup. `docs/hot-reload/run.sh erlang` repeats it; the code is in [this directory](./).

One program runs in one OS process. Its gen_server and its two loops are upgraded from release 1 to release 2 with release_handler:install_release, taken back to release 1, then upgraded to release 2 and to release 3, where the type of a field differs. The .appup, .rel and relup files are made by the script in harness/ with systools.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The same process ran the new code. The counter that init/1 of the replaced module starts at 0 and one in an ETS table outside it both went on, and so did the record of the object. |
| `new-fields` | partly | The object in the server state has the field because code_change/3 builds it. A copy of the object that was made before the upgrade does not have it. |
| `loop-moves-on` | partly | A loop that calls itself with the module name runs the new body. A loop that calls itself locally still runs the old one. |
| `refuses-misfit` | no | Release 3 changes the price from an integer to a pair of strings and converts nothing. It was installed without a complaint. |
| `way-back` | yes | release_handler:install_release of release 1 ran the old code again with the counter of now. |

Differences from the documentation:

- None. The five answers are the ones of the table below.

Not tried: The shell commands c and l, upgrade instructions that restart the runtime system, and upgrades across several nodes.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | process state survives a switch |
| Changed types get new fields | partly | by hand in code_change |
| A running loop moves on | partly | needs a fully qualified self call |
| Refuses what does not fit | no | no data shape check before loading |
| Way back | yes | release downgrade with down instructions |
| Meant for production | yes | release handling for running systems |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Code server (code:load_file, code:purge, code:soft_purge, shell c/l) | language | replaces code, keeps state | Loads a new version of a module into the running system, keeping one old version beside it [^1][^2][^8]. | Part of Erlang/OTP. Latest release OTP-29.2.1, 2026-12-21 [^10]. |
| sys and OTP behaviours (code_change) | official tool | replaces code, keeps state | Suspends a process, lets it convert its state, then resumes it [^3][^5]. | Part of Erlang/OTP [^10]. |
| release_handler with .appup and relup (SASL) | official tool | replaces code, keeps state | Upgrades or downgrades a whole release at runtime, and restarts the runtime system when some instructions require it [^3][^4]. | Part of Erlang/OTP [^10]. |

## How it works

- Code is replaced module by module. A module has a current version and can have one old version [^1].
- A process moves to the current version when it makes a fully qualified call such as m:loop() [^1]. A local call stays in the version the process is running [^1].
- For releases, an .appup file says per application how to upgrade and downgrade, and systools builds a relup from these files [^3].
- For a changed state format, the release handler suspends the processes with sys:suspend, calls sys:change_code, which runs code_change/3 in gen_server, and then resumes them [^3][^5].
- release_handler unpacks, installs and then makes the new release permanent [^3][^4].

## Details

- **What is replaced**: A module. A release upgrade applies a list of instructions over many modules and applications [^1][^3].
- **State**: There is no replacement of the heap. Process state stays in the process and is used by the new code after the process switches [^1][^3].
- **Changed types**: A record is a tuple after compilation, so a changed record definition does not change tuples that already exist [^6]. code_change/3 is where the program converts its state to the new format [^5][^9].
- **Calls and loops in progress**: A call in progress keeps running old code until it makes a fully qualified call [^1]. A loop that only calls itself locally never switches [^1]. OTP behaviours call the callback module from the behaviour module, so a new callback module is picked up without a custom loop [^3].
- **Old and new code together**: At most two versions exist, current and old [^1]. Loading a third version through the code server purges the old one and terminates processes still in it [^1]. code:load_file returns not_purged if old code already exists [^2]. code:soft_purge refuses to purge while processes linger; code:purge kills them [^2].
- **Unsafe changes**: Data shapes and function types are not checked at load time in the sources below. Loading is refused for a bad file, a failing on_load function, a sticky directory or unpurged old code [^2]. If code_change/3 returns an error during a release upgrade, the upgrade fails and rolls back to the old release [^5]. A fun that refers to purged code raises an exception when used [^7].
- **Way back**: Yes. .appup and relup describe downgrades, code_change receives {down,Vsn}, and install_release can go back to the earlier version [^3][^5]. If a new release is not made permanent, a reboot uses the old one [^3].
- **Production**: Production use is intended: release handling upgrades a running target system [^3]. The same document says that dependencies can make it complicated and recommends small, backwards compatible steps [^3].
- **Platforms**: The BEAM virtual machine [^1]. Release handling needs Kernel, STDLIB and SASL, an embedded system and heart for reboots [^3].

## Where Erlang is ahead

- Old and new versions run side by side, and each process chooses when to switch [^1].
- The program can convert any state in code_change/3, not only add fields [^5][^9].
- Release handling gives a described upgrade and downgrade of a whole system, also coordinated across nodes with sync_nodes [^3].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: going back to the version before with `nifexec revert`, for one program and one version.

## Where nimony is ahead

- nimony moves a loop to the new version at its next round without a special call form, when the code before the loop and the frame size stay the same. Erlang needs a fully qualified call [^1].
- nimony refuses some type changes that do not fit existing values. The Erlang loading functions do not list such a check [^2].
- nimony runs native code with no VM. Erlang code runs on the BEAM [^1].

## Sources

[^1]: [Erlang Reference Manual: Compilation and Code Loading](https://www.erlang.org/doc/system/code_loading.html)
[^2]: [Kernel: code module](https://www.erlang.org/doc/apps/kernel/code.html)
[^3]: [OTP Design Principles: Release Handling](https://www.erlang.org/doc/system/release_handling.html)
[^4]: [SASL: release_handler module](https://www.erlang.org/doc/apps/sasl/release_handler.html)
[^5]: [STDLIB: gen_server module](https://www.erlang.org/doc/apps/stdlib/gen_server.html)
[^6]: [Erlang Reference Manual: Records](https://www.erlang.org/doc/system/ref_man_records.html)
[^7]: [ERTS: erlang module (check_process_code, purge_module)](https://www.erlang.org/doc/apps/erts/erlang.html)
[^8]: [STDLIB: c module (shell commands)](https://www.erlang.org/doc/apps/stdlib/c.html)
[^9]: [OTP Design Principles: Appup Cookbook](https://www.erlang.org/doc/system/appup_cookbook.html)
[^10]: [erlang/otp latest release (GitHub API)](https://api.github.com/repos/erlang/otp/releases/latest), OTP-29.2.1, 2026-12-21

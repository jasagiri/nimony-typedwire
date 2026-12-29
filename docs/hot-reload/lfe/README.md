# Hot reload in LFE (Lisp Flavoured Erlang)

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 on 2026-12-27 with LFE 2.2.2 (built from the release archive) on Erlang/OTP 29.2.1, with release_handler, .appup and relup. `docs/hot-reload/run.sh lfe` repeats it; the code is in [this directory](./).

One program runs in one OS process. Its gen_server and its two loops are upgraded from release 1 to release 2 with release_handler:install_release, taken back to release 1, then upgraded to release 2 and to release 3, where the type of a field differs. The .appup, .rel and relup files are made by the script in harness/ with systools.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The same process ran the new code. The counter that init/1 of the replaced module starts at 0 and one in an ETS table outside it both went on, and so did the record of the object. |
| `new-fields` | partly | The record in the server state has the field because code_change/3 builds it. A record made before the upgrade raises badrecord. |
| `loop-moves-on` | partly | A loop that calls itself with the module name runs the new body. A loop that calls itself locally still runs the old one. |
| `refuses-misfit` | no | Release 3 changes the price from an integer to a pair of strings and converts nothing. It was installed without a complaint. |
| `way-back` | yes | Installing release 1 again ran the old code with the counter of now. |

Differences from the documentation:

- Way back is not documented for LFE, but Erlang release handling works with compiled LFE modules.

Not tried: The LFE shell commands (c) and (l), and upgrade instructions that restart the runtime system.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | process state survives a switch |
| Changed types get new fields | partly | by hand, as in Erlang |
| A running loop moves on | partly | needs a fully qualified self call |
| Refuses what does not fit | no | no data shape check described |
| Way back | yes | release downgrade, as in Erlang |
| Meant for production | unknown | manual shows development use |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| LFE shell commands (c File) and (l Module) | language | replaces code, keeps state | (c) compiles and loads a file and (l) loads modules in the running shell [^1][^2]. | LFE v2.2.2, 2026-08-05 [^5]. |
| Erlang code server and release handling | official tool | replaces code, keeps state | LFE code is compatible with normal Erlang code, so the BEAM mechanisms apply [^3][^6]. | Part of Erlang/OTP [^6]. |

## How it works

- LFE is a Lisp syntax front end to the Erlang compiler, and its output is compatible with Erlang code [^3].
- In the shell, (c "my-module.lfe") recompiles a file and the new code is loaded at once [^2].
- Code replacement then follows the Erlang rules: current and old versions, and a switch at a fully qualified call [^6].
- Release upgrades with appup are an Erlang feature; no LFE specific guide was found in the sources below [^7].

## Details

- **What is replaced**: A module [^2][^6].
- **State**: Process state stays; the switch follows Erlang rules [^6].
- **Changed types**: Records are tuples with the record name first, as in Erlang, so existing values keep their old shape [^4]. A conversion has to be written by hand [^7].
- **Calls and loops in progress**: A call in progress stays in old code until a fully qualified call [^6].
- **Old and new code together**: Current and old. A third load purges the old version and terminates processes in it [^6].
- **Unsafe changes**: Not documented for LFE in the sources below. The Erlang loading rules describe no check of data shape [^6].
- **Way back**: Not documented for LFE in the sources below.
- **Production**: The manual presents reloading as a development aid [^2]. Production upgrades with LFE are not documented in the sources below.
- **Platforms**: The BEAM; LFE needs Erlang installed [^3].

## Where LFE (Lisp Flavoured Erlang) is ahead

- Old and new versions can run side by side, as on any BEAM language [^6].
- Modules can be reloaded from a Lisp shell inside the running system [^1][^2].

## Where nimony is ahead

- nimony moves a loop to the new version at its next round without a special call form. On the BEAM a fully qualified call is needed [^6].
- nimony refuses some type changes that do not fit existing values. The loading rules LFE relies on describe no such check [^6].
- nimony runs native code with no VM. LFE runs on the BEAM [^3].

## Sources

[^1]: [lfe(1) manual page source](https://raw.githubusercontent.com/lfe/lfe/develop/doc/src/lfe.1.md), develop branch
[^2]: [LFE Machine Manual: Loading](https://cnbbooks.github.io/lfe-manual/part1/repl/files/load.html)
[^3]: [LFE README](https://raw.githubusercontent.com/lfe/lfe/develop/README.md), develop branch
[^4]: [LFE guide (lfe_guide.7)](https://raw.githubusercontent.com/lfe/lfe/develop/doc/src/lfe_guide.7.md), develop branch
[^5]: [lfe/lfe latest release](https://api.github.com/repos/lfe/lfe/releases/latest), 2026-08-05
[^6]: [Erlang Reference Manual: Compilation and Code Loading](https://www.erlang.org/doc/system/code_loading.html)
[^7]: [OTP Design Principles: Release Handling](https://www.erlang.org/doc/system/release_handling.html)

# Hot reload in Elixir

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 on 2026-12-27 with Elixir 1.20.5 on Erlang/OTP 29.2.1 (image elixir:1.20.5-otp-29-slim), with release_handler, .appup and relup. `docs/hot-reload/run.sh elixir` repeats it; the code is in [this directory](./).

One program runs in one OS process. Its gen_server and its two loops are upgraded from release 1 to release 2 with release_handler:install_release, taken back to release 1, then upgraded to release 2 and to release 3, where the type of a field differs. The .appup, .rel and relup files are made by the script in harness/ with systools.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The same process ran the new code. The counter that init/1 of the replaced module starts at 0 and one in an ETS table outside it both went on, and so did the struct of the object. |
| `new-fields` | partly | The struct in the server state has the field because code_change/3 puts it there. A struct made before the upgrade raises badkey. |
| `loop-moves-on` | partly | A loop that calls itself with the module name runs the new body. A loop that calls itself locally still runs the old one. |
| `refuses-misfit` | no | Release 3 changes the price from an integer to a pair of strings and converts nothing. It was installed without a complaint. |
| `way-back` | yes | Installing release 1 again ran the old code with the counter of now. |

Differences from the documentation:

- None for the five answers. The releases were made with systools directly, not with Mix.

Not tried: IEx r and recompile, Phoenix.CodeReloader, Castle and Distillery.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | process state survives a switch |
| Changed types get new fields | partly | by hand in code_change |
| A running loop moves on | partly | needs a fully qualified self call |
| Refuses what does not fit | no | no data shape check before loading |
| Way back | yes | through release downgrade |
| Meant for production | partly | possible, not supported by mix release |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| IEx r/1 and recompile/1 | official tool | replaces code, keeps state | Recompiles modules and reloads them in the running shell session, without restarting applications [^1]. | Ships with Elixir; latest release v1.20.5, 2026-10-29 [^8]. |
| Phoenix.CodeReloader | third party | replaces code, keeps state | Recompiles and reloads project code from a plug as requests arrive [^4]. | Documentation read for Phoenix 1.8.19 [^4]. |
| OTP release_handler with appup and relup | official tool | replaces code, keeps state | Hot upgrade of a release; mix release does not support it out of the box [^2][^9]. | Part of Erlang/OTP [^9]. |
| Castle (with Forecastle) | third party | replaces code, keeps state | Adds appup compilation, relup generation and upgrade commands to Mix releases [^5]. | 1.3.1, 2026-11-03 [^6]. |
| Distillery | third party | restarts | An older release builder for Mix projects; hot upgrade support was not checked in this research [^7]. | 2.1.1, 2019-07-01 [^7]. |

## How it works

- Elixir runs on the BEAM, so it uses Erlang code replacement: a current and an old version of each module, and a switch at a fully qualified call [^9].
- In development, r and recompile in IEx load new code into the running session [^1].
- A GenServer converts its state in the code_change/3 callback when a new version is loaded through an upgrade [^3].
- mix release does not provide hot upgrades by default, because each process must be written for them and appup and relup files are needed [^2].
- Castle adds these steps to Mix releases, including install, commit and downgrade instructions [^5].

## Details

- **What is replaced**: A module. r reloads all modules defined in the same file together [^1].
- **State**: Process state stays. Running processes use the new code after a fully qualified call [^9].
- **Changed types**: A struct is a map with a __struct__ key [^10]. Existing maps do not get a key added to a definition by loading code; code_change/3 has to convert the state [^3][^10].
- **Calls and loops in progress**: A call in progress stays in old code until a fully qualified call is made [^9]. A loop with only local calls stays in old code [^9].
- **Old and new code together**: Current and old. A third load purges the old version and terminates processes still in it [^9].
- **Unsafe changes**: No check of data shape is described. The Mix documentation shows a state format change that would crash without code_change/3 and handling of old messages [^2]. If code_change/3 returns an error, the change fails and the previous state is kept [^3].
- **Way back**: Yes for releases: code_change/3 receives {:down, vsn} [^3], and Castle generates downgrade instructions [^5].
- **Production**: r is documented for development and debugging only [^1]. Release upgrades are possible in production but the Mix documentation says they are rarely a viable option [^2].
- **Platforms**: BEAM [^9]. Castle needs Elixir 1.18 or later and a Unix release that includes ERTS; Windows launchers are not supported [^5].

## Where Elixir is ahead

- Old and new versions run side by side [^9].
- State of any shape can be converted by code_change/3, in both directions [^3].
- Castle can upgrade and downgrade a running release with a provisional state until commit [^5].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: a provisional version that goes back unless it is committed in time.

## Where nimony is ahead

- nimony moves a loop to the new version at its next round without a special call form. On the BEAM a fully qualified call is needed [^9].
- nimony refuses some type changes that do not fit existing values. The sources below describe no such check for Elixir [^2][^3].
- nimony runs native code with no VM. Elixir runs on the BEAM [^9].

## Sources

[^1]: [IEx.Helpers](https://hexdocs.pm/iex/IEx.Helpers.html)
[^2]: [mix release: Hot Code Upgrades](https://hexdocs.pm/mix/Mix.Tasks.Release.html)
[^3]: [GenServer (code_change/3)](https://hexdocs.pm/elixir/GenServer.html)
[^4]: [Phoenix.CodeReloader](https://hexdocs.pm/phoenix/Phoenix.CodeReloader.html), Phoenix 1.8.19
[^5]: [Castle README](https://hexdocs.pm/castle/readme.html), 1.3.1
[^6]: [hex.pm package: castle](https://hex.pm/api/packages/castle), 2026-11-03
[^7]: [hex.pm package: distillery](https://hex.pm/api/packages/distillery), 2019-07-01
[^8]: [elixir-lang/elixir latest release](https://api.github.com/repos/elixir-lang/elixir/releases/latest), 2026-10-29
[^9]: [Erlang Reference Manual: Compilation and Code Loading](https://www.erlang.org/doc/system/code_loading.html)
[^10]: [Elixir guide: Structs](https://hexdocs.pm/elixir/structs.html), Elixir 1.20

# Hot reload in Gleam

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 on 2026-12-27 with Gleam 1.19.2 on Erlang/OTP 29.1.1 (image ghcr.io/gleam-lang/gleam:v1.19.2-erlang), with release_handler, .appup and relup. `docs/hot-reload/run.sh gleam` repeats it; the code is in [this directory](./).

One program runs in one OS process. Its gen_server and its two loops are upgraded from release 1 to release 2 with release_handler:install_release, taken back to release 1, then upgraded to release 2 and to release 3, where the type of a field differs. The .appup, .rel and relup files are made by the script in harness/ with systools. The gen_server is written in Gleam, without gleam_otp.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The same process ran the new code. The counter that init/1 of the replaced module starts at 0 and one in an ETS table outside it both went on, and so did the record of the object. |
| `new-fields` | partly | code_change, written by hand, has to look at the size of the record, which the types cannot say. A record made before the upgrade raises badarg. |
| `loop-moves-on` | partly | Only a loop that calls itself through erlang:apply runs the new body. A normal Gleam loop still runs the old one. |
| `refuses-misfit` | no | Release 3 changes the price from an integer to a pair of strings and converts nothing. It was installed without a complaint. |
| `way-back` | yes | Installing release 1 again ran the old code with the counter of now. code_change also has to handle this direction. |

Differences from the documentation:

- Way back is possible through Erlang release handling, as for Erlang. The files and the conversion are written by hand.
- An external function that names its own module is still compiled as a local call. The loop had to use erlang:apply to get a fully qualified self call.

Not tried: radiate, olive, halo, glcode, the gleam_otp actor and the JavaScript target.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | process state survives a reload |
| Changed types get new fields | partly | by hand; stock actor lacks change_code |
| A running loop moves on | partly | needs a fully qualified self call |
| Refuses what does not fit | no | Upgrades are not type checked |
| Way back | yes | release downgrade, written by hand |
| Meant for production | partly | reload tools are for development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Erlang code loading and release handling | official tool | replaces code, keeps state | The Gleam FAQ says the usual Erlang reloading features work, without type checking of the upgrade [^1]. | Gleam v1.19.2, 2026-10-12 [^9]. |
| radiate | third party | replaces code, keeps state | Watches directories, recompiles the project and reloads changed modules without restarting the VM; for development [^2]. | 1.0.0, 2025-08-13 [^3]. |
| olive | third party | replaces code, keeps state | Development proxy that rebuilds, hot reloads changed modules and refreshes the browser [^4]. | 2.0.0, 2025-07-18; its page says it is no longer in active development [^4][^12]. |
| halo | third party | replaces code, keeps state | A REPL that rebuilds and reloads changed Gleam modules [^5]. | 0.1.0, 2023-06-20 [^13]. |
| glcode | third party | replaces code, keeps state | Gleam bindings to the Erlang code module [^6]. | 1.1.0, 2024-04-05 [^6]. |

## How it works

- Gleam compiles to Erlang, so on the BEAM it uses Erlang code replacement [^1][^10].
- Development tools run gleam build and load the changed modules into the running VM [^2][^5].
- A process picks up new code through calls to another module or fully qualified calls; a loop that calls itself locally stays on the old version [^5][^10].
- Upgrades of running processes cannot be type checked, because the types of the running code are not known [^1].

## Details

- **What is replaced**: A module [^2][^10].
- **State**: Process state stays in the running VM. olive warns that global state can cause problems with updated code [^4].
- **Changed types**: Custom type variants with fields are Erlang tagged tuples, so existing values keep their old shape [^7]. A conversion has to be written by hand; the FAQ says state upgrade callbacks may be more complex to write in Gleam [^1]. The stock gleam_otp actor does not handle the change_code system message yet (a TODO in its source) [^8].
- **Calls and loops in progress**: A loop with fully qualified calls jumps to the newest version; with local calls it stays on the old one [^5]. halo needs old running code to be killed before a second reload [^5]. olive cannot reload the module that holds main [^4]. The compiler refers to a function of the same module used as a value without a module name, and to one of another module with it [^11]. Erlang code replacement of funs needs the qualified form [^10].
- **Old and new code together**: Current and old; a third load purges the old version and terminates processes in it [^10].
- **Unsafe changes**: Not type checked. The FAQ says you get the usual Erlang level of safety [^1]. halo says changing types or signatures is likely to cause failures [^5].
- **Way back**: Not documented for Gleam in the sources below. Erlang release handling supports downgrades [^14].
- **Production**: The reload tools are for development [^2][^4]. The FAQ says Erlang features work and that Gleam OTP libraries favour type safety over upgrades [^1].
- **Platforms**: The BEAM only; this page does not cover the JavaScript target. radiate warns that on macOS the watched directory must be "." or an absolute path [^2].

## Where Gleam is ahead

- Old and new versions of a module can run side by side on the BEAM [^10].
- The mature Erlang release tools are available to Gleam programs [^1][^14].

## Where nimony is ahead

- nimony moves a loop to the new version at its next round without a special call form. A local Gleam loop stays old [^5].
- nimony refuses some type changes that do not fit existing values. Gleam upgrades are not type checked [^1].
- nimony runs native code with no VM. Gleam on this path runs on the BEAM [^1].

## Sources

[^1]: [Gleam FAQ: Can Gleam use Erlang hot code reloading?](https://gleam.run/frequently-asked-questions/)
[^2]: [radiate documentation](https://hexdocs.pm/radiate/), 1.0.0
[^3]: [hex.pm package: radiate](https://hex.pm/api/packages/radiate), 2025-08-13
[^4]: [olive documentation](https://hexdocs.pm/olive/), 2.0.0
[^5]: [halo documentation](https://hexdocs.pm/halo/), 0.1.0
[^6]: [hex.pm package: glcode](https://hex.pm/api/packages/glcode), 2024-04-05
[^7]: [Gleam externals guide (custom types)](https://gleam.run/documentation/externals/)
[^8]: [gleam_otp source: gleam_otp_external.erl](https://raw.githubusercontent.com/gleam-lang/otp/main/src/gleam_otp_external.erl), main branch
[^9]: [gleam-lang/gleam latest release](https://api.github.com/repos/gleam-lang/gleam/releases/latest), 2026-10-12
[^10]: [Erlang Reference Manual: Compilation and Code Loading](https://www.erlang.org/doc/system/code_loading.html)
[^11]: [Gleam compiler source: compiler-core/src/erlang.rs](https://raw.githubusercontent.com/gleam-lang/gleam/main/compiler-core/src/erlang.rs), main branch
[^12]: [hex.pm package: olive](https://hex.pm/api/packages/olive), 2025-07-18
[^13]: [hex.pm package: halo](https://hex.pm/api/packages/halo), 2023-06-20
[^14]: [OTP Design Principles: Release Handling](https://www.erlang.org/doc/system/release_handling.html)

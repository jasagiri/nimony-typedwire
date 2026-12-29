# Hot reload in Mojo

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 Mojo was not run: the Mojo 1.3.0 packages are under the MAX Platform Software License, whose terms have to be agreed to before use, and a build of the compiler from source was not attempted. `docs/hot-reload/run.sh mojo` prints the answers below from [this directory](./).
| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | not tested | The terms of the license were not agreed to. |
| `new-fields` | not tested | The terms of the license were not agreed to. |
| `loop-moves-on` | not tested | The terms of the license were not agreed to. |
| `refuses-misfit` | not tested | The terms of the license were not agreed to. |
| `way-back` | not tested | The terms of the license were not agreed to. |

The answers at a glance are still those of the pages listed below.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | no documented hot replacement; restart instead |
| Changed types get new fields | no | no data migration documented |
| A running loop moves on | no | no documented replacement |
| Refuses what does not fit | unknown | no replacement feature to check changes |
| Way back | no | no dedicated way found |
| Meant for production | no | no hot reload feature documented |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| mojo.importer (Python interop) | official tool | restarts | Python recompiles a changed Mojo module, and the edit takes effect the next time Python runs, not in the running process [^3]. | Documented for current Mojo; 1.3.0 is dated December 17, 2026 [^3][^4] |
| %%mojo notebook cells | official tool | restarts | Each Mojo cell in Jupyter must be a complete program with its own main function, so an edited cell is a new program and not a patch of a running one [^2]. | In the 1.3.0 docs [^2] |
| create watch (Create framework) | third party | restarts | It stops the program and starts it again when a .mojo file is saved; reloading in place is only an open proposal [^5]. | Proposal issue opened December 26, 2026 [^5] |
| Mojo REPL redefinition | official tool | loads new code, new state | A later REPL cell can define a function again, but functions compiled earlier keep calling the old one [^13]. | Reported in 2023; no newer statement was found [^13]. |

## How it works

- The Mojo sources opened here document no way to replace the code of a running program while keeping its state [^3][^10][^11].
- A search of the Mojo issue tracker for the phrase hot reload returned no results on December 27, 2026 [^11].
- In practice you run the edited program again; the Python importer and a third party watch command both work this way [^3][^5].
- There is a REPL, but its docs say it has known issues, is not under active development and has no stability guarantees [^1].
- Mojo can build shared libraries and load them at run time [^6][^7]. A third party proposal would use this for reload, with a new file name per build and old libraries kept loaded [^5].
- A 2023 issue reports that a redefined function in a later REPL cell does not change earlier compiled callers [^13]. What happens to a redefined struct is not documented in the sources below.

## Details

- **What is replaced**: No unit of hot replacement is documented. The third party proposal would swap a whole program built as a shared library [^5].
- **State**: No official feature keeps state across a code change [^3][^11]. A restart loses it [^5]. The third party proposal aims to keep state but is not shipped [^5].
- **Changed types**: No migration of existing data is documented. The third party proposal says restarting is safe for changed structs, and keeping state would need proof that old and new layouts match [^5].
- **Calls and loops in progress**: unknown: not documented in the sources below. There is no official replacement feature, and a restart ends all calls and loops [^5].
- **Old and new code together**: No official mechanism. In the third party proposal old libraries stay loaded for the rest of the run because live values can point into them [^5]. In the REPL, old and new definitions of a function can both be in use (reported in 2023) [^13].
- **Unsafe changes**: unknown: not documented in the sources below. The Mojo ABI is currently not stable [^8], which matters for anyone loading separately built libraries by hand.
- **Way back**: unknown: not documented in the sources below. With a restart you build and run the older source again (no dedicated feature found) [^3][^5].
- **Production**: No hot reload feature exists to rate. The REPL has no stability guarantees [^1].
- **Platforms**: Mojo runs on Mac and Linux, and on Windows through WSL [^9]. The REPL was designed for CPU only and does not work with GPU, according to a Modular team member [^12].

## Where Mojo is ahead

- For hot code replacement, the sources show nothing that Mojo does and nimony does not. As a separate kind of interactive use, Mojo ships a REPL, though it is not actively developed [^1], and supports Jupyter notebooks [^2].

## Where nimony is ahead

- nimony's proposed live reload (an unmerged pull request) swaps code in a running native program and keeps globals and heap; Mojo's documented routes pick up edits only in a new run [^3].
- It lets an object global gain fields and keep its value, and refuses several changes that do not fit; no such handling is documented for Mojo [^3][^11].
- A loop can continue in new code at its next round under stated conditions; Mojo documents no way to do this [^11].

## Sources

[^1]: [mojo repl](https://mojolang.org/docs/cli/repl/), version 1.3.0 docs
[^2]: [Jupyter notebooks](https://mojolang.org/docs/tools/notebooks/), version 1.3.0 docs
[^3]: [Calling Mojo from Python](https://mojolang.org/docs/manual/python/mojo-from-python/)
[^4]: [Mojo v1.3.0 release notes](https://mojolang.org/releases/v1.3.0/), December 17, 2026
[^5]: [create issue 366: Reload a running program in place with create watch](https://github.com/create-framework/create/issues/366), December 26, 2026
[^6]: [Compilation targets](https://mojolang.org/docs/tools/compilation/), version 1.3.0 docs
[^7]: [Using Mojo's C foreign function interface](https://mojolang.org/docs/manual/c-ffi/)
[^8]: [Mojo stability guarantees](https://mojolang.org/docs/api-docs/stability/)
[^9]: [Mojo FAQ](https://mojolang.org/docs/faq/)
[^10]: [Mojo roadmap](https://mojolang.org/docs/roadmap/)
[^11]: [modular/modular issue search for hot reload](https://github.com/modular/modular/issues?q=%22hot+reload%22), fetched December 27, 2026
[^12]: [Does Mojo REPL support GPU? (forum)](https://forum.modular.com/t/does-mojo-repl-support-gpu.json), May 2026
[^13]: [Modular issue 415: make def definitions dynamic to callers](https://github.com/modular/modular/issues/415), opened 2023-06-28, shown open

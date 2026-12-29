# Hot reload in OCaml

[All languages](../README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 on 2026-12-27 with OCaml 5.5.2 with Dynlink, native plugins (image ocaml/opam:debian-13-ocaml-5.5). `docs/hot-reload/run.sh ocaml` repeats it; the code is in [this directory](./).

A host program holds a counter and a table of functions, and each plugin starts a counter of its own. Each version is a plugin that registers itself, loaded with Dynlink.loadfile_private. The type of the cart is in a module of the host; the versions with another type are built against their own copy of it.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | Only the counter of the host went on, and only calls through its table reach the new code. The counter that the plugin itself starts at 0 started again. |
| `new-fields` | no | The plugin with a new field was refused: interface mismatch on Cart. |
| `loop-moves-on` | partly | A loop whose last call goes through the table of the host runs the new body. A plain recursive loop still runs the old one. |
| `refuses-misfit` | yes | The plugin with a string as price was refused and the program went on as before. |
| `way-back` | partly | There is no rollback command. Loading the old plugin file again ran the old code, with the counter and the cart of the host. |

Differences from the documentation:

- A changed type of a shared record is refused, so the answer is yes. A type that only the plugin knows was not tested.

Not tried: Hotcaml, dune build --watch, bytecode plugins.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | host state stays if you design for it |
| Changed types get new fields | no | changed interfaces are refused |
| A running loop moves on | partly | only if it looks up new code |
| Refuses what does not fit | yes | interface mismatch raises an error |
| Way back | partly | no rollback; load the old plugin |
| Meant for production | partly | plugins yes; hot reload not a goal |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Dynlink | official tool | loads new code, new state | Standard library that loads bytecode files or native plugins into a running program; it cannot unload them [^1][^2]. | Ships with OCaml; manual for 5.4 read, latest release listed 5.5.2 on 2026-10-23 [^2][^3]. |
| Hotcaml | third party | replaces code, keeps state | An interpreter that watches sources and reloads changed modules and their dependents; other modules keep their state [^4][^5]. | No releases; last commit shown 2022-07-09 [^4]. |
| dune build --watch and dune exec -w | official tool | restarts | Rebuild on change, and for exec restart the program [^6][^7]. | exec -w since Dune 3.7.0 (2023-02-20) [^7]. |

## How it works

- A program loads a new plugin with Dynlink; the plugin runs its top level code and must register itself, for example in a table of functions [^2].
- loadfile refuses a unit whose name is already loaded; loadfile_private allows loading it again and leaves several copies of the code [^2].
- State that must survive lives in the host module that the plugin also uses [^8].
- Forum advice for full updates is to save the state, start the new binary and load the state again [^9].

## Details

- **What is replaced**: A compilation unit or library file with Dynlink [^1][^2]; a module with Hotcaml [^4][^5].
- **State**: Dynlink does not replace anything. A new private copy initialises its own top level values, so kept state belongs in the host. This follows from [^2] and [^8].
- **Changed types**: No migration of existing values is documented. Dynlink refuses a plugin built against different interfaces [^1][^2].
- **Calls and loops in progress**: Calls in progress and endless loops are not documented in the sources below. Old code stays loaded, so running old code keeps running. A loop that looks up the function in a registry each round would reach the new one. Both points follow from [^2].
- **Old and new code together**: Yes, without end: loaded units cannot be unloaded [^2][^9].
- **Unsafe changes**: Dynlink raises an error, for example for an already loaded name or inconsistent interfaces [^2].
- **Way back**: unknown: not documented in the sources below.
- **Production**: Dynlink is documented for plugins; one forum reply says it is not meant for hot reloading [^2][^9]. Hotcaml is a development tool [^5].
- **Platforms**: Bytecode and native programs [^1][^2]. One user reported that loading the same file name again ran the old native code [^8].

## Where OCaml is ahead

- Dynlink checks interfaces at load time and raises an error on a mismatch [^1][^2].
- Plugin loading also works with bytecode [^1].

## Where nimony is ahead

- nimony changes existing procs in place; with Dynlink the program must call new code through its own registry [^2].
- nimony can give a global object new fields; OCaml documents no such step [^1][^2].

## Sources

[^1]: [OCaml manual: the dynlink library](https://ocaml.org/manual/5.4/libdynlink.html), OCaml 5.4
[^2]: [Dynlink API](https://ocaml.org/manual/5.4/api/Dynlink.html), OCaml 5.4
[^3]: [OCaml releases](https://ocaml.org/releases), 5.5.2, 2026-10-23
[^4]: [Hotcaml repository](https://github.com/let-def/hotcaml), last commit shown 2022-07-09
[^5]: [Discussion of Hotcaml with its author](https://news.ycombinator.com/item?id=29998957), 2022-01
[^6]: [Dune usage: watch mode](https://dune.readthedocs.io/en/stable/usage.html), no date shown
[^7]: [Dune 3.7.0 changelog](https://ocaml.org/changelog/2023-02-20-dune-370), 2023-02-20
[^8]: [Replacing part of a running OCaml program using Dynlink (forum)](https://discuss.ocaml.org/t/replacing-part-of-a-running-ocaml-program-using-the-dynlink-library/12973), 2023-09
[^9]: [How can you do hot reloading in OCaml? (forum)](https://discuss.ocaml.org/t/how-can-you-do-hot-reloading-in-ocaml/18969), 2026-12

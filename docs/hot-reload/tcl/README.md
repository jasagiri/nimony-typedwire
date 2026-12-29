# Hot reload in Tcl

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Tcl 9.0.4 (conda-forge). `docs/hot-reload/run.sh tcl` does it again, and the program and its versions are in [this directory](./). The changed file is sourced again in the running interpreter, from inside the running loop. Its procedures are replaced with `proc` and its class is changed with `oo::define`.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | A counter outside the file and one that the file sets only if `info exists` says it is not there went on under the new procedure, and the object made before kept `price` 5. A variable set with a plain `set` at the top of the file started again. |
| `new-fields` | no | A new object had `discount` 1. The old object had the new method, and it failed with "no such variable". |
| `loop-moves-on` | partly | A plain loop went on with the old body. A loop that ends each round with `tailcall` to its own name ran the new body, over 5000 rounds. |
| `refuses-misfit` | no | A change of `price` from a number to a list of two words was taken without a word; the old object kept "5". |
| `way-back` | partly | Sourcing the old file again ran the old procedure with the count of now. There is no command for it, and nothing keeps the version before. |

Where this differs from the text below: what reaches an existing object is the methods, not a value for a new variable. A running loop and a way back are not "unknown".

Not tried: `oo::objdefine` for one object.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | variables survive, sourced file code reruns |
| Changed types get new fields | no | new methods reach old objects, values do not |
| A running loop moves on | partly | only a loop written with `tailcall` |
| Refuses what does not fit | no | no compatibility check is documented |
| Way back | partly | source the old file again |
| Meant for production | unknown | not stated |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| proc and source | language | replaces code, keeps state | proc replaces any existing command of the same name, and source runs a script file in the current interpreter [^1][^2]. | Core commands, documented in the core-8-6-branch [^1][^2]. |
| oo::define (TclOO) | language | replaces code, keeps state | Changes a class at run time, and the change also applies to its existing instances and subclasses [^3]. | Core command, documented in the core-8-6-branch [^3]. |

## How it works

- A running program sources a changed file, or evaluates new proc commands. Each proc replaces the command that had that name [^1][^2].
- For objects, oo::define changes methods of a class that already has instances [^3].
- Namespaces are dynamic, so commands and variables can be added or removed at any time [^4].

## Details

- **What is replaced**: A command or procedure [^1]. A class or object definition for TclOO [^3].
- **State**: Redefining a procedure is a command operation and does not by itself reset variables. A sourced file does run every command in it again [^1][^2].
- **Changed types**: Class changes apply to existing instances [^3]. Values for newly declared instance variables are not set up by any documented step [^3].
- **Calls and loops in progress**: unknown: not documented in the sources below. namespace delete keeps a namespace alive while a procedure in it is running [^4].
- **Old and new code together**: unknown: not documented in the sources below.
- **Unsafe changes**: No compatibility check is documented. If a sourced script fails, source returns the error, and the commands that ran before it are not described as undone [^2].
- **Way back**: unknown: not documented in the sources below.
- **Production**: unknown: not documented in the sources below.
- **Platforms**: No limit is stated in the manual pages read [^1][^3].

## Where Tcl is ahead

- Tcl can replace a procedure or change a class with ordinary commands of the language, with no tool or build step [^1][^3].
- A method can be changed for a single object with oo::objdefine [^3].

## Where nimony is ahead

- nimony refuses changes that the existing data cannot take and switches all procs while the program is stopped. The Tcl manual pages describe no such check [^1][^3].

## Sources

[^1]: [proc manual page](https://github.com/tcltk/tcl/blob/core-8-6-branch/doc/proc.n), core-8-6-branch
[^2]: [source manual page](https://github.com/tcltk/tcl/blob/core-8-6-branch/doc/source.n), core-8-6-branch
[^3]: [oo::define manual page](https://github.com/tcltk/tcl/blob/core-8-6-branch/doc/define.n), core-8-6-branch
[^4]: [namespace manual page](https://github.com/tcltk/tcl/blob/core-8-6-branch/doc/namespace.n), core-8-6-branch

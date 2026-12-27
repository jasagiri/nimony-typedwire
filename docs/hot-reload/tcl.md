# Hot reload in Tcl

[All languages](README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | variables survive, sourced file code reruns |
| Changed types get new fields | partly | class changes reach existing instances |
| A running loop moves on | unknown | not documented |
| Refuses what does not fit | no | no compatibility check is documented |
| Way back | unknown | not documented |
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

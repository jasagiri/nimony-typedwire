# Hot reload in Bash

[All languages](README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | same shell, variables stay |
| Changed types get new fields | no | no record types to migrate |
| A running loop moves on | unknown | not documented |
| Refuses what does not fit | no | only syntax and readonly errors |
| Way back | unknown | not documented |
| Meant for production | unknown | not stated |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| source and function redefinition | language | replaces code, keeps state | The . (source) builtin runs a file in the current shell, so its function definitions replace the earlier ones [^1]. | Documented in the Bash reference manual source [^1]. |
| trap | language | replaces code, keeps state | Runs given commands when the shell receives a signal, so a script can be told to source a file again [^1]. | Built in [^1]. |
| exec | language | restarts | Replaces the shell with another program without creating a new process [^1]. | Built in [^1]. |

## How it works

- A long running shell script can source a file that defines functions again. The commands run in the current shell context [^1].
- A script can trigger that itself from a trap on a signal. This is a pattern built from the two builtins, not a documented reload feature [^1].
- A function can be removed with unset -f [^1].

## Details

- **What is replaced**: A function, or all commands of a sourced file [^1].
- **State**: Sourced commands run in the current shell, so shell variables stay unless the file assigns them again [^1].
- **Changed types**: Not applicable in the usual sense: Bash has no user defined record types, and none is described in the manual pages read [^1].
- **Calls and loops in progress**: unknown: not documented in the sources below.
- **Old and new code together**: unknown: not documented in the sources below.
- **Unsafe changes**: A function definition fails if there is a syntax error or a readonly function of that name. No other check is documented [^1].
- **Way back**: unknown: not documented in the sources below.
- **Production**: unknown: not documented in the sources below.
- **Platforms**: Runs where Bash runs. No reload specific limit is documented [^1].

## Where Bash is ahead

- A shell can redefine a function or run a new file at any time with no tool and no build step [^1].
- A readonly function cannot be redefined, which lets a script protect chosen functions [^1].

## Where nimony is ahead

- nimony checks whether a change fits the data and switches all procs while the program is stopped. The Bash manual describes no reload step of that kind [^1].

## Sources

[^1]: [Bash Reference Manual source (bashref.texi)](https://github.com/gitGNU/gnu_bash/blob/master/doc/bashref.texi), mirror, master branch

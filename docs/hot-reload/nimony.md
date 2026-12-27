# Hot reload in nimony

[All languages](README.md) · Group: Native

`nifexec`, the live reload of the native backend, is proposed in [nimony#3651](https://github.com/nim-lang/nimony/pull/3651) and not merged. This page describes that pull request as of 2026-12-27. It was tested on Linux x86-64 and macOS arm64.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | globals, heap and threads stay |
| Changed types get new fields | partly | globals do; types with values on the heap are refused |
| A running loop moves on | partly | when the code before the loop stays the same |
| Refuses what does not fit | yes | with the reason; it cannot see addresses the program hides |
| Way back | partly | reload the source of the version before |
| Meant for production | no | a proposal that is not merged |

## How it works

- `nifexec run` starts the program, `nifexec reload` brings it up to date. The program needs no code for this and no writable code pages.
- The whole program is linked again at a new address, with the old globals in place. Then it is stopped with all its threads, and the start of every old proc becomes a jump to the new one.
- A reload that cannot be applied changes nothing: the program runs on as it was.

## Details

- **What is replaced**: every proc of the program.
- **State**: module-level code does not run again. A new global starts at its constant initial value, or zeroed.
- **Changed types**: a global whose object type gets new fields, or another order of them, moves to a new place with its values. A field that is gone or has another type is refused. So is a changed type that a `ref`, a `seq` or a pointer can lead to. With [typedwire](../../README.md#hand-the-state-of-a-running-program-to-its-next-version) the program can convert such values itself.
- **Calls and loops in progress**: a call finishes in the code it was started in. A loop goes on in the new version with its next round, if the code before the loop and the size of the frame are the same. The answer names the procs that still run old code.
- **Old and new code together**: any number of versions can be in use. Suspended calls finish in the version they were started in.
- **Unsafe changes**: enum values that are gone or have another number, other methods of a class, and changed types as described above are refused.
- **Way back**: there is no command for it. Reload the source of the version before.
- **Platforms**: Linux x86-64 and macOS arm64. The native backend only, not the C backend.

## What it does not do

- The memory of old code is not used again, so a program can take a limited amount of reloads: 1 GB of code on Linux, 640 MB on macOS.
- Values on the heap are not converted.
- It does not run on Windows.

The full list is in `doc/live_reload.md` of the pull request.

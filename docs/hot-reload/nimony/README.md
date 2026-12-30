# Hot reload in nimony

[All languages](../README.md) · Group: Native

`nifexec`, the live reload of the native backend, is proposed in [nimony#3651](https://github.com/nim-lang/nimony/pull/3651) and not merged. This page describes that pull request as of 2026-12-30. It was tested on Linux x86-64 and macOS arm64.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | globals, heap and threads stay |
| Changed types get new fields | partly | globals do; types with values on the heap are refused |
| A running loop moves on | partly | when the code before the loop stays the same |
| Refuses what does not fit | yes | with the reason; it cannot see addresses the program hides |
| Way back | partly | reload the source of the version before |
| Meant for production | no | a proposal that is not merged |

## With the planned changes

What the answers become with the changes under [Planned changes](#planned-changes). Those are on branches, but they are not published, and it is not decided which of them will come.

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | globals, heap and threads stay |
| Changed types get new fields | partly | also behind a `ref` and in a `seq` of a global, with conditions |
| A running loop moves on | partly | when the code before the loop stays the same |
| Refuses what does not fit | yes | with the reason; it cannot see addresses the program hides |
| Way back | yes | `nifexec revert`; the state stays |
| Meant for production | no | a proposal that is not merged |

## How it works

- `nifexec run` starts the program, `nifexec reload` brings it up to date. The program needs no code for this and no writable code pages. If it calls `maybeHotCodeReload`, it chooses the place where a new version is applied: `nifexec reload --at-call` waits for that call, and `hotCodeReloadPending` says whether a version waits.
- The whole program is linked again at a new address, with the old globals in place. Then it is stopped with all its threads, and the start of every old proc becomes a jump to the new one.
- A reload that cannot be applied changes nothing: the program runs on as it was.

## Details

- **What is replaced**: every proc of the program.
- **State**: module-level code does not run again. A new global starts at its constant initial value, or zeroed.
- **Changed types**: a global whose object type gets new fields, or another order of them, moves to a new place with its values. An array may get more elements. A field that is gone or has another type is refused. So is a changed type that a `ref`, a `seq` or a pointer can lead to. With [typedwire](../../../README.md#hand-the-state-of-a-running-program-to-its-next-version) the program can convert such values itself.
- **Calls and loops in progress**: a call finishes in the code it was started in. A loop goes on in the new version with its next round, if the code before the loop and the size of the frame are the same. The answer names the procs that still run old code.
- **Old and new code together**: any number of versions can be in use. Suspended calls finish in the version they were started in.
- **Unsafe changes**: enum values that are gone or have another number, a new method of a class that exists, a method with other parameters or another result, and changed types as described above are refused. A class may start or stop to override a method that it inherits, and the objects that are there follow.
- **Way back**: there is no command for it. Reload the source of the version before.
- **Platforms**: Linux x86-64 and macOS arm64. The native backend only, not the C backend.

## Planned changes

The languages of this comparison can do things that the pull request cannot. These changes add some of them. Each is on a branch of its own that builds on the pull request, or on an earlier state of it, and passes its tests there, except for Linux arm64, whose tests are still to be confirmed. None is published. Which of them will come, and when, is up to the maintainers of nimony.

| Change | What it does | As in |
|---|---|---|
| `nifexec revert` | brings the version before back, without its source and without a build. The state stays | [Erlang](../erlang/README.md), [C](../c/README.md) (kernel live patches), [C++](../cpp/README.md) (RuntimeCompiledCPlusPlus), [Go](../go/README.md) (patching libraries) |
| `nifexec reload --provisional:SECONDS`, `nifexec commit` | goes back to the version before unless the new one is confirmed in time. A program that crashes is not brought back | [Elixir](../elixir/README.md) (Castle) |
| New fields for objects on the heap | an object that a `ref` points to, or an element of a `seq` that a global holds, keeps its values and gets the new fields, zeroed. Not with inheritance, and zero has to be a value of the new field | [Dart](../dart/README.md), [C#](../c-sharp/README.md), [Visual Basic](../visual-basic/README.md), [GDScript](../gdscript/README.md), [Smalltalk](../smalltalk/README.md) |
| `nifexec reload --drop-fields` | lets a global lose fields of its type. What they owned is not freed | [GDScript](../gdscript/README.md), [MATLAB](../matlab/README.md) |
| `reloaded` of `std/livereload` | tells the program that its code was replaced | [Nim 2](../nim-2/README.md), [Rust](../rust/README.md) (hot-lib-reloader), [JavaScript](../javascript/README.md), [Clojure](../clojure/README.md) |
| `nifexec run --restart` | starts the new version when the running program cannot take it. The state is lost then | [Odin](../odin/README.md), [Go](../go/README.md) (air), [Delphi](../delphi-object-pascal/README.md) (hotfpc) |
| `nifexec run --watch` | reloads when a source file is saved | [V](../v/README.md), [Ruby](../ruby/README.md) (Rails), [Swift](../swift/README.md) (Injection), [Julia](../julia/README.md) (Revise) |
| Windows x86-64 | the live reload on Windows. Tested on Windows 11, without the tests that need libraries, signals or a C compiler | [C++](../cpp/README.md), [C#](../c-sharp/README.md) |
| Linux arm64 | the live reload on Linux arm64 | [Delphi](../delphi-object-pascal/README.md), [Nim 2](../nim-2/README.md) |

## What it does not do

- The memory of old code is not used again: an address of old code can be where no search finds it. This stays so, so a program can take a limited amount of reloads: 1 GB of code on Linux, 640 MB on macOS.
- Values on the heap are not converted.
- It does not run on Windows or on Linux arm64, without the planned changes.

The full list is in `doc/live_reload.md` of the pull request.

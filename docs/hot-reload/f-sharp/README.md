# Hot reload in F#

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with the .NET SDK 10.0.405 and FsiX.Daemon 0.1.4, the third-party way that the table below says keeps the most state. A compiled program runs inside FsiX, and new definitions of its functions are evaluated while it runs. `docs/hot-reload/run.sh f-sharp` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | in the same process the counter of the replaced file went on from 21 to 58 and the one of Outside.fs from 21 to 58, price 5; only the changed functions are evaluated |
| `new-fields` | no | a type declared again is another type; the object made before has no field discount |
| `loop-moves-on` | partly | only a loop made of functions that call each other by name, with tail calls on; a running while loop goes on with the old body although FsiX reports it as reloaded |
| `refuses-misfit` | yes | a type declared again is another type: a function that takes it does not compile against the object made before, and the program goes on |
| `way-back` | partly | no command: evaluating the old definitions again patches them in, the counter at 83 |

Where this differs from the pages read:

- FsiX applies changes to a compiled .NET program, although the shipped tools do not. It reports a never-returning loop as reloaded, but the loop that is already running goes on with the old body.
- A type declared again does not change the compiled objects, and a function that takes the new type does not compile against them.
- FsiX 0.1.4 is built for .NET 10 and does not start on a machine with .NET 11 alone.

Not tried: Elmish.HMR with Fable, `dotnet watch` for F#, the unreleased compiler support, and Windows.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | FsiX patches the compiled program |
| Changed types get new fields | no | a type declared again is another type |
| A running loop moves on | partly | only functions that call each other by name |
| Refuses what does not fit | yes | an old object is not of the new type |
| Way back | partly | evaluate the old definitions again |
| Meant for production | no | DEBUG builds only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Compiled F# hot reload | official tool | replaces code, keeps state | Not available in shipped tooling: Visual Studio does not apply F# edits while debugging [^1]. | In progress; method-body-only delta support merged 2026-12-21, targeting SDK 11.0.200 [^3]; dotnet watch integration open and on hold [^4] |
| dotnet watch | official tool | restarts | Reruns the app when files change, which for F# means a restart while hot reload is missing [^5][^1]. | Part of the .NET SDK since .NET 6 [^5] |
| F# Interactive | language | loads new code, new state | A session where new input can use earlier definitions; a redefinition creates new code and does not patch old callers [^6][^7]. | Official page dated 2026-11-06 [^6] |
| FsiX | third party | replaces code, keeps state | A REPL that patches the original assembly when a function is redefined with the same name and signature [^8]. | Latest version 0.1.4; the release year shown was unclear [^9] |
| Elmish.HMR (Fable, JavaScript target) | third party | replaces code, keeps state | Swaps the JavaScript module and restores the saved Elmish model [^10][^11]. | 9.0.0, 2026-04-21 [^12] |

## How it works

- There is no shipped way to hot reload compiled F# on .NET, so the usual way is to restart, for example with dotnet watch [^1][^5].
- Web apps compiled to JavaScript with Fable can use the bundler hot module replacement with Elmish.HMR, which saves the model and gives it to the new code [^10][^11].
- For exploration people load code into F# Interactive [^6].

## Details

- **What is replaced**: Elmish.HMR: a JavaScript module [^11]. FsiX: a function [^8]. The unmerged or partial compiler work: method bodies [^3].
- **State**: Elmish.HMR keeps the model and skips init; state outside the model is not covered [^11].
- **Changed types**: Elmish.HMR checks the restored model only for null, not for a changed type [^11]. The compiler work requires a restart for type layout changes [^3].
- **Calls and loops in progress**: unknown: not documented in the sources below.
- **Old and new code together**: In F# Interactive, instances created before a type was redefined keep the old definition (third party, 2012) [^7].
- **Unsafe changes**: The merged compiler work asks for a restart on added or removed declarations, signature and layout changes [^3]. Elmish.HMR does not check the model type [^11].
- **Way back**: unknown: not documented in the sources below.
- **Production**: Development. Elmish.HMR is compiled in only when DEBUG is set [^10].
- **Platforms**: Elmish.HMR works with Webpack, Vite and Parcel [^10]. Compiled .NET: not available [^1].

## Where F# is ahead

- F# Interactive gives an interactive session in which new code can be tried against earlier definitions [^6].
- With Fable, a browser UI can keep its model across edits [^10].

## Where nimony is ahead

- nimony can replace procs in a running native program; shipped F# tooling does not apply edits to a running .NET program [^1].
- nimony keeps globals and heap, and refuses changes to types that may have heap values. Elmish.HMR does not check the restored model type [^11].

## Sources

[^1]: [Write and debug running code with Hot Reload in Visual Studio](https://learn.microsoft.com/en-us/visualstudio/debugger/hot-reload), 2026-10-08
[^3]: [dotnet/fsharp pull request 20025](https://github.com/dotnet/fsharp/pull/20025), merged 2026-12-21
[^4]: [dotnet/sdk issue 55464](https://github.com/dotnet/sdk/issues/55464), last comment 2026-10-30
[^5]: [dotnet watch](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-watch), 2026-03-30
[^6]: [F# Interactive](https://learn.microsoft.com/en-us/dotnet/fsharp/tools/fsharp-interactive/), 2026-11-06
[^7]: [Dave Fancher: F# Interactive (FSI)](https://davefancher.com/2012/11/18/f-interactive-fsi/), 2012-11-18
[^8]: [FsiX Readme](https://github.com/soweli-p/FsiX/blob/master/Readme.md), no date shown
[^9]: [FsiX.Daemon on NuGet](https://www.nuget.org/packages/FsiX.Daemon), 0.1.4
[^10]: [Elmish.HMR documentation](https://elmish.github.io/hmr/), no date shown
[^11]: [elmish/hmr: hmr.fs](https://github.com/elmish/hmr/blob/master/src/hmr.fs), no date shown
[^12]: [elmish/hmr changelog](https://github.com/elmish/hmr/blob/master/src/CHANGELOG.md), 9.0.0, 2026-04-21

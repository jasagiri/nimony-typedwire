# Hot reload in C#

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with the .NET SDK 11.0.101 and its `dotnet watch`, without a debugger. `docs/hot-reload/run.sh c-sharp` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | in the same process the counter that Shop.cs starts at 0 went on from 31 to 80 and the one of Program.cs from 31 to 80, price 5 |
| `new-fields` | yes | the old object has the field, with the value 0; an object made after the change has 7 |
| `loop-moves-on` | no | the running loop goes on with the old body (no debugger is attached) |
| `refuses-misfit` | yes | refused (error ENC0009: Updating the type of field requires restarting the application.), a restart is offered; after No the program goes on, and hot reload stays suspended until a restart |
| `way-back` | partly | no command: saving the old bodies with the added field left in runs them again with the state of now; saving the whole version before is refused (error ENC0033: Deleting field 'Discount' requires restarting the application.) |

Where this differs from the pages read:

- After the answer No to the restart question, `dotnet watch` says that hot reload is suspended until Ctrl+R. The program goes on, but later saves are not applied to it.
- Removing a field that an earlier reload added needs a restart too (ENC0033), so the whole source of the version before cannot be saved back.
- An object made before the change has the added field with the default value of its type (0), not with the value of its initializer (7).
- `dotnet watch` reads the answer to its question only from a terminal. The test gives it one with `script`.

Not tried: Visual Studio and its debugger (so no remap of a running frame; the "partly" for the running loop at a glance comes from its documentation), Windows, a direct call of `MetadataUpdater.ApplyUpdate`, and collectible `AssemblyLoadContext`.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | process and its objects stay |
| Changed types get new fields | yes | added fields start at the default value |
| A running loop moves on | partly | debugger remap only; otherwise next call |
| Refuses what does not fit | yes | tools refuse rude edits; raw API weaker |
| Way back | partly | save the old code; added fields must stay |
| Meant for production | no | Debug configurations only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| .NET Hot Reload / Edit and Continue (Visual Studio) | official tool | replaces code, keeps state | Applies compiled changes to the running process, from the debugger or without it [^1]. | Current; VS 2026 18.13.2 (2026-12-16) includes a Hot Reload fix [^11] |
| dotnet watch | official tool | replaces code, keeps state | Watches files and applies hot reload, and restarts the process when an edit cannot be applied [^3]. | Part of the .NET SDK since .NET 6; .NET 10 and 11 supported, patched 2026-12-08 [^10] |
| MetadataUpdater.ApplyUpdate | language | replaces code, keeps state | Runtime API that applies metadata, IL and PDB deltas to one loaded assembly [^4]. | Available in .NET 6 to 11 [^4] |
| Collectible AssemblyLoadContext | language | loads new code, new state | Unloads a set of assemblies so that a new version can be loaded, as for plugins [^6]. | Documented runtime feature, page dated 2026-03-30 [^6] |

## How it works

- The compiler produces a delta with metadata, IL and debug data, and the runtime applies it to a loaded assembly [^4].
- The runtime adds a new IL version for each changed or added method [^8].
- Methods already executing keep the old IL, and new executions use the new IL [^4].
- Under a debugger, the runtime can offer to move a frame that runs old code into the new version at a sequence point [^9].
- After an update, registered handlers can clear caches or redraw [^5].

## Details

- **What is replaced**: Methods, fields and types of a loaded assembly, delivered as a delta [^4][^7].
- **State**: The process keeps running, so existing state stays. A rebuild and restart loses it [^1].
- **Changed types**: Added instance fields are kept in side storage attached to each object, not in the object layout [^8]. Changing the type of a field or renaming it needs a restart [^12]. Field removal is not in the supported list [^7]. The value an old object sees in a new field is not stated in the sources below.
- **Calls and loops in progress**: Running methods keep the old code [^4]. A debugger can remap a paused frame at a sequence point [^9]. Active statements cannot be edited [^2]. Never-returning loops are not discussed in the sources below.
- **Old and new code together**: Yes. Old IL in running frames exists next to new IL for new calls [^4]. How long old versions stay in memory is not stated in the sources below.
- **Unsafe changes**: Visual Studio and dotnet watch report unsupported edits and offer a restart or continuing without the change [^1][^3]. A direct ApplyUpdate call throws for some bad updates, but process state is not guaranteed if a delta holds unsupported changes [^4].
- **Way back**: unknown: not documented in the sources below.
- **Production**: Development. Visual Studio supports it only in Debug configurations [^1].
- **Platforms**: .NET Framework under the debugger and .NET 6 or later without it; Linux and macOS debugging needs .NET 8, Arm64 needs .NET 7. Not for optimized code, trimmed or ReadyToRun builds [^1][^2].

## Where C# is ahead

- It can add methods, types, lambdas and async code to existing types, and supports generics from .NET 8 [^7].
- New fields can be added to instances of a class that already live on the heap [^8].
- It works with a debugger that can move a paused frame into new code [^9].
- It runs on more platforms, including Windows [^1].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: new fields for objects behind a `ref`, not with inheritance and not for elements of a `seq`.

## Where nimony is ahead

- nimony does this for native code with no virtual machine and no agent in the program.
- A nimony loop can continue in the new version at its next round without a debugger, if the code before it and the frame size stay the same. In .NET, running methods keep the old IL unless a debugger remaps them [^4][^9].
- nimony does not need a debug build. Visual Studio Hot Reload does not support optimized code [^1][^2].

## Sources

[^1]: [Write and debug running code with Hot Reload in Visual Studio](https://learn.microsoft.com/en-us/visualstudio/debugger/hot-reload), 2026-10-08
[^2]: [Supported code changes (C# and Visual Basic)](https://learn.microsoft.com/en-us/visualstudio/debugger/supported-code-changes-csharp), 2026-10-08
[^3]: [dotnet watch](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-watch), 2026-03-30
[^4]: [MetadataUpdater.ApplyUpdate](https://learn.microsoft.com/en-us/dotnet/api/system.reflection.metadata.metadataupdater.applyupdate), 2026-05-27
[^5]: [MetadataUpdateHandlerAttribute](https://learn.microsoft.com/en-us/dotnet/api/system.reflection.metadata.metadataupdatehandlerattribute), 2026-05-27
[^6]: [How to use and debug assembly unloadability in .NET](https://learn.microsoft.com/en-us/dotnet/standard/assembly/unloadability), 2026-03-30
[^7]: [Roslyn: EnC Supported Edits](https://github.com/dotnet/roslyn/blob/main/docs/wiki/EnC-Supported-Edits.md), describes .NET 8
[^8]: [dotnet/runtime: encee.cpp](https://github.com/dotnet/runtime/blob/main/src/coreclr/vm/encee.cpp), main branch
[^9]: [ICorDebugManagedCallback2::FunctionRemapOpportunity](https://learn.microsoft.com/en-us/dotnet/core/unmanaged-api/debugging/icordebug/icordebugmanagedcallback2-functionremapopportunity-method), 2025-08-30
[^10]: [.NET support policy](https://dotnet.microsoft.com/en-us/platform/support/policy/dotnet-core), read 2026-12-27
[^11]: [Visual Studio 2026 release notes](https://learn.microsoft.com/en-us/visualstudio/releases/2026/release-notes), 18.13.2, 2026-12-16
[^12]: [Edit and Continue errors](https://learn.microsoft.com/en-us/visualstudio/debugger/edit-and-continue-errors), 2026-10-08

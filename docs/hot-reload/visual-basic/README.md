# Hot reload in Visual Basic

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with the .NET SDK 11.0.101 and its `dotnet watch`. `docs/hot-reload/run.sh visual-basic` does it again. `dotnet watch` does not hot reload Visual Basic, and Visual Studio, which the answers below "At a glance" rest on, was not run.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | no | dotnet watch cannot apply a change to a .vb file (error ENC1009: Visual Basic does not support Hot Reload); the restarted process has another id and its counter is at 21 after 31 |
| `new-fields` | no | the object made before is gone with its process; the new process makes its object with the field (discount 7) |
| `loop-moves-on` | no | the running loop ends with its process; a new process runs the new loop (loop=new) |
| `refuses-misfit` | yes | the new code never meets the object made before: the program is restarted, and the price of its new object is a String |
| `way-back` | no | saving the version before restarts the program: its counter is at 21 after 62 |

Where this differs from the pages read:

- `dotnet watch` says that Visual Basic does not support hot reload (ENC1009) and offers a restart. It is not a way to replace code that keeps state for a Visual Basic project.

Not tried: Visual Studio and its debugger, Windows, and a direct call of `MetadataUpdater.ApplyUpdate`. The answers in "At a glance" come from the pages, not from a run.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | process and its objects stay |
| Changed types get new fields | partly | fields can be added, not retyped |
| A running loop moves on | partly | debugger remap only; otherwise next call |
| Refuses what does not fit | yes | unsupported edits are flagged |
| Way back | unknown | no revert found |
| Meant for production | no | Debug configurations only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| .NET Hot Reload / Edit and Continue (Visual Studio) | official tool | replaces code, keeps state | Applies edits to the running program from the debugger, or in break mode [^1][^3]. | Current; documentation dated 2026-10-08 [^1] |
| dotnet watch | official tool | restarts | Restarts on a change of a Visual Basic file: version 11.0.101 reports that Visual Basic does not support hot reload (see above) [^4]. | Part of the .NET SDK since .NET 6 [^4] |

## How it works

- Visual Basic shares the .NET mechanism with C#: deltas are applied to a loaded assembly [^5].
- In Visual Studio you edit in break mode and continue, or apply changes while the app runs [^3][^1].
- Running methods keep the old code and new executions use the new code [^5].

## Details

- **What is replaced**: A delta for an assembly: changed or added methods, fields and types [^5][^6].
- **State**: The app keeps running. Rebuild and restart loses all state [^1].
- **Changed types**: Added instance fields are held outside the original object layout [^7]. A change of field type needs a restart [^8]. Field removal and renaming are not in the supported list [^6].
- **Calls and loops in progress**: Running methods keep the old code [^5]. A debugger can remap a paused frame at a sequence point [^9]. Active statements cannot be edited [^2]. Never-returning loops are not discussed in the sources below.
- **Old and new code together**: Old code stays for executions in progress [^5].
- **Unsafe changes**: The editor marks unsupported edits, which must be undone or the program restarted [^3]. Visual Basic methods with On Error or Resume, and some query clauses, cannot be edited [^2][^6].
- **Way back**: unknown: not documented in the sources below.
- **Production**: Development. Visual Studio supports it only in Debug configurations [^1].
- **Platforms**: .NET Framework, .NET Core and .NET 5 or later under the debugger; not optimized code or dump files [^1][^2].

## Where Visual Basic is ahead

- It can add methods and types to a running program, and you can edit while stopped in a debugger [^3][^6].
- New fields can be added to classes whose instances already exist [^7].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: new fields for objects behind a `ref`, not with inheritance and not for elements of a `seq`.

## Where nimony is ahead

- nimony does this for native code with no virtual machine.
- A nimony loop can continue in the new version at its next round without a debugger. In .NET, running methods keep the old code [^5].

## Sources

[^1]: [Write and debug running code with Hot Reload in Visual Studio](https://learn.microsoft.com/en-us/visualstudio/debugger/hot-reload), 2026-10-08
[^2]: [Supported code changes (C# and Visual Basic)](https://learn.microsoft.com/en-us/visualstudio/debugger/supported-code-changes-csharp), 2026-10-08
[^3]: [Edit and Continue (Visual Basic)](https://learn.microsoft.com/en-us/visualstudio/debugger/edit-and-continue-visual-basic), 2026-10-08
[^4]: [dotnet watch](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-watch), 2026-03-30
[^5]: [MetadataUpdater.ApplyUpdate](https://learn.microsoft.com/en-us/dotnet/api/system.reflection.metadata.metadataupdater.applyupdate), 2026-05-27
[^6]: [Roslyn: EnC Supported Edits](https://github.com/dotnet/roslyn/blob/main/docs/wiki/EnC-Supported-Edits.md), describes .NET 8
[^7]: [dotnet/runtime: encee.cpp](https://github.com/dotnet/runtime/blob/main/src/coreclr/vm/encee.cpp), main branch
[^8]: [Edit and Continue errors](https://learn.microsoft.com/en-us/visualstudio/debugger/edit-and-continue-errors), 2026-10-08
[^9]: [ICorDebugManagedCallback2::FunctionRemapOpportunity](https://learn.microsoft.com/en-us/dotnet/core/unmanaged-api/debugging/icordebug/icordebugmanagedcallback2-functionremapopportunity-method), 2025-08-30

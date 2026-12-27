# Hot reload in Visual Basic

[All languages](README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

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
| dotnet watch | official tool | replaces code, keeps state | Hot reloads or restarts on file changes; the page does not say explicitly that Visual Basic files hot reload [^4]. | Part of the .NET SDK since .NET 6 [^4] |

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

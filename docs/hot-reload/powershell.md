# Hot reload in PowerShell

[All languages](README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | session stays; module variables undocumented |
| Changed types get new fields | no | classes need a new session |
| A running loop moves on | unknown | not documented |
| Refuses what does not fit | partly | types and assemblies cannot be changed |
| Way back | unknown | no revert found |
| Meant for production | unknown | not stated |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Redefining functions in the session | language | replaces code, keeps state | A function can be changed through the Function: drive while the session lives [^1]. | PowerShell 7.7.1 and 7.6.11 released 2026-12-08 [^8] |
| Import-Module -Force / Remove-Module | language | loads new code, new state | Removes a loaded module and imports it again; nested modules, classes and enums are not refreshed [^2][^3]. | Built in [^2] |
| Pode file monitoring | third party | restarts | Restarts the web server after a file changes [^9]. | Pode v2.14.2, 2026-11-01 [^10] |
| PowerShell Universal app reload | third party | loads new code, new state | Reloads an app when its files change; by default variables do not carry over between runs [^11]. | Documentation mentions version 2027.1.1 [^11] |

## How it works

- A function lives until the session ends, and you can replace it in the session [^1][^4].
- A module is reloaded with Import-Module -Force, which only refreshes the root module functions [^2][^3].
- Classes and .NET types cannot be reloaded; you start a new session [^3][^5].

## Details

- **What is replaced**: A function, or a module [^1][^2].
- **State**: The session goes on. Whether -Force resets module script variables is not documented in the sources below [^2].
- **Changed types**: PowerShell classes cannot be unloaded or reloaded in a session [^3]. Add-Type types cannot be changed; use a new name or a new session [^5]. What happens to existing objects is not documented in the sources below.
- **Calls and loops in progress**: unknown: not documented in the sources below.
- **Old and new code together**: Binary assemblies stay loaded after Remove-Module [^6]. An issue reports that an old class definition stayed in use after redefinition [^7].
- **Unsafe changes**: Importing a newer version of an assembly fails and needs a new session [^2]. A read-only function needs -Force to change [^1].
- **Way back**: unknown: not documented in the sources below.
- **Production**: unknown: not documented in the sources below. The reload advice for classes is framed around development [^3].
- **Platforms**: PowerShell 7 [^8]; the pages read describe the 7.6 version [^2].

## Where PowerShell is ahead

- It is an interactive session where a single function can be changed by hand with no build step [^1].
- It runs scripts, so no compile and link is needed to change a function [^1].

## Where nimony is ahead

- nimony can give a global of an object type new fields and keep its value. PowerShell classes cannot be reloaded in a session [^3].
- nimony refuses changes to types with possible heap values before applying anything. The PowerShell pages do not describe such a check [^3].

## Sources

[^1]: [about_Function_Provider](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_function_provider), 2026-01-19
[^2]: [Import-Module](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/import-module), 2025-07-24
[^3]: [about_Classes](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_classes), 2026-01-22
[^4]: [about_Functions](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_functions), 2026-06-16
[^5]: [Add-Type](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/add-type), 2026-06-16
[^6]: [Remove-Module](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/remove-module), 2026-01-19
[^7]: [PowerShell issue 2449](https://github.com/PowerShell/PowerShell/issues/2449), open, last comment 2026-07-18
[^8]: [PowerShell releases](https://github.com/PowerShell/PowerShell/releases), 2026-12-08
[^9]: [Pode: File Monitoring restarts](https://raw.githubusercontent.com/badgerati/Pode/develop/docs/Tutorials/Server%20Operations/Restarting/Type/FileMonitoring.md), develop branch
[^10]: [Pode latest release (GitHub API)](https://api.github.com/repos/badgerati/Pode/releases/latest), v2.14.2, 2026-11-01
[^11]: [PowerShell Universal: building dashboards](https://docs.devolutions.net/powershell-universal/apps/building-dashboards.md), no date shown

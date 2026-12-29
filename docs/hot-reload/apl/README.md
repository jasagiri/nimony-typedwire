# Hot reload in APL (Dyalog)

[All languages](../README.md) · Group: Industrial and database

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Not run: Dyalog APL needs a licence that we have not agreed to.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | workspace stays; class namespace emptied |
| Changed types get new fields | partly | instances updated; new values undocumented |
| A running loop moves on | no | pendent function keeps old definition |
| Refuses what does not fit | partly | warnings and fix errors only |
| Way back | unknown | not documented |
| Meant for production | unknown | not documented |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Editor and ⎕FX | official tool | replaces code, keeps state | Functions on the stack, suspended or pendent, can be edited in the live workspace [^1][^2]. | Dyalog 21.0, announced 2026-11-17 [^6] |
| Class re-fix with editor or ⎕FIX | official tool | replaces code, keeps state | Fixing an edited class script updates existing instances [^3]. | Dyalog 21.0, announced 2026-11-17 [^6] |
| Link | official tool | replaces code, keeps state | Keeps source files and the running workspace in step [^5]. | user guide version 4.1 [^5] |

## How it works

- You edit a function or class in the live workspace with the editor or ⎕FX and ⎕FIX [^1][^3].
- A pendent function, one waiting for a call to return, keeps its old definition until it completes [^1][^2].
- Dyalog repairs the state indicator when a new definition changes syntax, local names or labels [^1].
- With .NET available, Link updates the workspace when source files change [^5].

## Details

- **What is replaced**: A function, operator or whole class script [^1].
- **State**: The workspace stays loaded. A re-fixed class gets a new class script, and the namespace around the class is emptied [^1].
- **Changed types**: Existing instances are updated to include the new class definition [^3]. The values of new fields in old instances are not documented in the sources below. Field initialisers are evaluated when the class is fixed [^4].
- **Calls and loops in progress**: Suspended functions can be edited. Pendent ones run the old version until they complete or are cleared [^1][^2].
- **Old and new code together**: Yes. ⎕STACK can show the old version still on the stack [^2].
- **Unsafe changes**: The editor warns when you edit a pendent operation [^1]. A class that fails to fix reports DOMAIN ERROR [^4].
- **Way back**: Unknown: not documented in the sources below.
- **Production**: Unknown: not documented in the sources below.
- **Platforms**: Automatic update from files needs .NET [^5].

## Where APL (Dyalog) is ahead

- A stopped function can be edited and resumed in place [^1].
- Existing class instances pick up a changed class [^3].

## Where nimony is ahead

- nimony lets a loop go on in the new version at its next round; a pendent Dyalog function keeps the old one until it completes [^2].

## Sources

[^1]: [Dyalog APL Programmer's Guide 14.1](https://docs.dyalog.com/14.1/Dyalog%20APL%20Programmer%27s%20Guide.pdf), 14.1
[^2]: [Dyalog help, SI Stack](https://help.dyalog.com/12.0/html/si%20stack.htm), 12.0
[^3]: [Dyalog, Object Oriented Programming for APL Programmers](https://docs.dyalog.com/19.0/Object%20Oriented%20Programming%20for%20APL%20Programmers.pdf), 19.0
[^4]: [Dyalog help, Field Statement](https://help.dyalog.com/19.0/Content/Language/Object%20Oriented%20Programming/Field%20Statement.htm), 19.0
[^5]: [Link User Guide](https://dyalog.github.io/link/4.1/), 4.1
[^6]: [Dyalog news](https://www.dyalog.com/news.htm), 2026-11-17

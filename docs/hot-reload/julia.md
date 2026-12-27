# Hot reload in Julia

[All languages](README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | session data stays |
| Changed types get new fields | no | old instances keep the old type |
| A running loop moves on | partly | only through invokelatest, else old code |
| Refuses what does not fit | partly | old and new types stay distinct |
| Way back | unknown | no dedicated command documented |
| Meant for production | no | development tool |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Method and type redefinition | language | replaces code, keeps state | New definitions take effect in a new world age, and from 1.12 types and constants can be redefined [^3][^5]. | Julia 1.12 and later for struct redefinition [^5]. |
| Revise.jl | third party | replaces code, keeps state | Watches source files and patches the changed definitions into the running session [^1]. | v3.18.0, dated 2026-10-25 [^6]. |

## How it works

- A new method definition becomes visible in a new world age, at later top level statements, not inside a function that is already running [^3][^4].
- Revise notices a changed file and inserts the changed definitions into the session. Deleted definitions are removed too [^1].
- Revise revises struct definitions by default on Julia 1.12 and later [^2][^6].

## Details

- **What is replaced**: A definition: method, type or constant [^1][^3].
- **State**: The session and its data stay. Revise does not follow dependencies of top level code on data [^2].
- **Changed types**: A redefined struct is an entirely new type. Existing instances keep the old type [^3].
- **Calls and loops in progress**: A task sees only the methods that existed when it started. A long running loop keeps the old definitions unless it calls through invokelatest or is restarted [^2].
- **Old and new code together**: Yes. Old code and old types remain for code pinned to an older world age. The sources give no time limit [^2][^3].
- **Unsafe changes**: Old instances are not converted. Changes such as macros do not reach code that already expanded them, and some cases need a restart [^2][^3].
- **Way back**: Edit the source back. Revise applies that like any other change. No separate rollback command is documented [^1].
- **Production**: Revise is described as a tool for keeping development sessions running longer [^1].
- **Platforms**: Struct revision needs Julia 1.12 or later. Some network file systems and WSL2 setups need extra options [^1][^2].

## Where Julia is ahead

- Julia can redefine a struct in any way, because the new one is a separate type and old values stay valid [^3].
- Revise applies saved edits by itself and also removes deleted definitions, with no reload command [^1].
- It works inside a normal Julia session with no extra build step [^1].

## Where nimony is ahead

- nimony gives new fields to a global object and keeps its value. Julia leaves the old instance on the old type [^3].
- nimony moves a loop to the new code at its next round under its conditions, with no change in the source. A Julia loop needs invokelatest [^2].

## Sources

[^1]: [Revise.jl documentation, Home](https://timholy.github.io/Revise.jl/stable/), stable
[^2]: [Revise.jl, Limitations](https://timholy.github.io/Revise.jl/stable/limitations/), stable
[^3]: [The World Age mechanism (Julia manual)](https://docs.julialang.org/en/v1/manual/worldage/), Julia 1.13.5
[^4]: [Methods (Julia manual)](https://docs.julialang.org/en/v1/manual/methods/), v1
[^5]: [Julia v1.12 release notes](https://github.com/JuliaLang/julia/blob/release-1.12/NEWS.md), 1.12
[^6]: [Revise.jl releases](https://github.com/timholy/Revise.jl/releases), v3.18.0, 2026-10-25

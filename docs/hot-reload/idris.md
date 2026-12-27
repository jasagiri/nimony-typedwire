# Hot reload in Idris 2

[All languages](README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | restart the program |
| Changed types get new fields | no | no live replacement |
| A running loop moves on | no | restart the program |
| Refuses what does not fit | unknown | no live replacement to check |
| Way back | no | no live replacement |
| Meant for production | no | reload is a REPL feature |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| REPL :reload | official tool | loads new code, new state | Loads the current file again after clearing the context [^1][^2]. | Idris 2 v0.8.0, 2025-10-31 [^3]. |
| REPL :exec | official tool | restarts | Compiles an expression to a temporary program and runs it [^4][^5]. | Same release [^3]. |

## How it works

- Idris 2 documents no way to replace code in a running program.
- During development you edit, reload the file in the REPL and run it again [^1][^4].

## Details

- **What is replaced**: The loaded file in the REPL [^2].
- **State**: A reload clears the compiler context before loading [^2]. A running program is not affected.
- **Changed types**: Does not apply: there is no live data to change.
- **Calls and loops in progress**: Does not apply.
- **Old and new code together**: Does not apply to running programs.
- **Unsafe changes**: Does not apply.
- **Way back**: Does not apply; not documented in the sources below.
- **Production**: Development only; this is inferred from [^1].
- **Platforms**: unknown: not documented in the sources below.

## Where Idris 2 is ahead

- Nothing documented for changing running programs.

## Where nimony is ahead

- nimony can change a running program and keep its globals and heap; Idris 2 documents only reload in the REPL and running again [^1][^4].

## Sources

[^1]: [Idris 2 REPL command parser](https://raw.githubusercontent.com/idris-lang/Idris2/main/src/Idris/Parser.idr), main branch
[^2]: [Idris 2 REPL source](https://raw.githubusercontent.com/idris-lang/Idris2/main/src/Idris/REPL.idr), main branch
[^3]: [Idris 2 releases](https://github.com/idris-lang/Idris2/releases.atom), v0.8.0, 2025-10-31
[^4]: [Chez Scheme code generator](https://idris2.readthedocs.io/en/latest/backends/chez.html), no date shown
[^5]: [Idris 2 Chez backend source](https://raw.githubusercontent.com/idris-lang/Idris2/main/src/Compiler/Scheme/Chez.idr), main branch

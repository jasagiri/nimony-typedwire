# Hot reload in Prolog (SWI-Prolog)

[All languages](../README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 on 2026-12-27 with SWI-Prolog 11.0.4 (image swipl:11.0.4), with make/0. `docs/hot-reload/run.sh prolog` repeats it; the code is in [this directory](./).

The program copies another version of the module file over the loaded one and calls make/0. One counter is in the file, asserted only if it is not there yet, and one is a clause of the program outside the file, and the cart is a term of library(record) made by the first version.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | A counter that the file starts with a guarded assertz went on, as did one outside the file and the cart. One that a plain flag/3 directive sets started again. |
| `new-fields` | no | The cart made before is still cart(5), a new one is cart(5,1). The accessors of the new version fail on the old term. |
| `loop-moves-on` | partly | A loop made of a recursive call runs the new body. A repeat loop still runs the old one. |
| `refuses-misfit` | no | A record with a string as price was loaded without a message. |
| `way-back` | partly | There is no rollback command. Putting the old file back and calling make/0 ran the old code again, with the counters and the cart of now. |

Differences from the documentation:

- Asserted clauses survive a reload, so state kept that way stays.
- A changed record type is neither converted nor refused.

Not tried: Fixing code at a debugger break, global variables, and the atomic view of other threads beyond the two loops.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | asserted clauses survive a reload |
| Changed types get new fields | no | old terms keep their shape |
| A running loop moves on | partly | recursive loops do, repeat loops do not |
| Refuses what does not fit | no | a changed record loads silently |
| Way back | partly | no rollback; reload the old file |
| Meant for production | unknown | safe with threads; no policy |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| make/0 and consult | official tool | replaces code, keeps state | make/0 loads again every source file that changed since it was loaded [^1][^2]. | SWI-Prolog 11.0.4, 2026-12-21 [^5] |
| Logical update view | language | replaces code, keeps state | A running goal does not see clauses added or removed after it started [^3]. | part of the ISO standard behaviour [^3] |

## How it works

- Edit the files and call make/0 in the running system [^1][^2].
- The loader compares new clauses with the old ones and changes only what differs [^1].
- Other threads see the change to a file atomically [^1].
- You can fix code at a debugger break, reload, and retry the predicate [^1].

## Details

- **What is replaced**: A source file, applied predicate by predicate [^1][^2].
- **State**: Predicates of a reloaded file are made to match the file [^1]. initialization/1 goals run again after loading [^1][^6]. Global variables are kept per thread [^7].
- **Changed types**: Unknown: not documented in the sources below.
- **Calls and loops in progress**: A goal keeps seeing the clauses that existed when it started; a new call sees the new ones [^3]. From this we infer that a loop made of recursive calls reaches the new code with its next call. For a loop that never calls its own predicate again, such as one with `repeat`, nothing is documented.
- **Old and new code together**: Old clauses stay until the clause garbage collector reclaims them [^1][^3].
- **Unsafe changes**: Operator, module name and multifile changes can need a restart, usually shown by permission, syntax or existence errors [^1].
- **Way back**: Unknown: not documented in the sources below.
- **Production**: The manual says reloading is safe while other threads run the code [^1]. It does not state a production policy.
- **Platforms**: Versions before 7.3.12 wiped all clauses of a file first [^1].

## Where Prolog (SWI-Prolog) is ahead

- A running goal keeps a consistent view while new calls get the new code [^3].
- Reloading is a single call, make/0, inside the running system [^2].

## Where nimony is ahead

- nimony keeps globals and heap and can add fields to a global object; SWI-Prolog documents reload in terms of clauses, not record layouts [^1].

## Sources

[^1]: [SWI-Prolog manual 4.3 Loading files and reloading](https://www.swi-prolog.org/pldoc/man?section=consulting), 11.x
[^2]: [SWI-Prolog make/0](https://www.swi-prolog.org/pldoc/doc_for?object=make/0)
[^3]: [SWI-Prolog manual 4.14.1.1 Update view](https://www.swi-prolog.org/pldoc/man?section=update)
[^5]: [SWI-Prolog stable downloads](https://www.swi-prolog.org/download/stable/src), 2026-12-21
[^6]: [SWI-Prolog initialization/1](https://www.swi-prolog.org/pldoc/doc_for?object=%28initialization%29/1)
[^7]: [SWI-Prolog manual, Global variables](https://www.swi-prolog.org/pldoc/man?section=gvar)

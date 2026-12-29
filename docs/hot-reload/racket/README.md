# Hot reload in Racket

[All languages](../README.md) · Group: Image based: Lisp, Smalltalk, Forth

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Racket 9.4 (minimal) and the `reloadable` package at commit 2c2320ae3f38. Each new version of the reloadable module was saved over the old file and loaded with `reload!`. `docs/hot-reload/run.sh racket` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | state that the module declares with `make-persistent-state`, the object in it and a counter outside went on; a plain variable of the module started over |
| `new-fields` | no | the prefab struct made before is not one of the new struct type, and the new accessor raises an error on it |
| `loop-moves-on` | partly | a named `let` kept its body, while the procedure it calls ran the new code; a procedure of the module that calls itself by its name ran the new body |
| `refuses-misfit` | no | another type of value for a field was accepted; the kept struct still holds a number |
| `way-back` | partly | saving the source of the version before loads the old code again; the persistent state stays |

Where this differs from the pages: a loop inside the module picked up the new code without an entry point, when it calls itself or another procedure by name. A change that does not fit was not refused.

Not tried: `enter!` and `dynamic-rerequire` on their own, DrRacket, a change of a constant with constant enforcement on, Typed Racket.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | declared persistent state survives |
| Changed types get new fields | no | the old struct is of another type |
| A running loop moves on | partly | a loop calling itself by name moves on |
| Refuses what does not fit | no | accepts another type of value |
| Way back | partly | load the old source again |
| Meant for production | partly | a package targets web servers |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| enter! and dynamic-rerequire | official tool | loads new code, new state | Reloads modules whose files changed, for use in an interactive session [^1]. | Racket 9.4, December 2026 [^5] |
| reloadable | third party | replaces code, keeps state | Reloads code in long-running programs and keeps the state that is declared persistent [^6][^7]. | package page updated 2026-05-29 [^7] |
| DrRacket Run | official tool | loads new code, new state | Run evaluates the program again and clears old definitions from the interaction window [^4]. | Racket 9.4, December 2026 [^5] |

## How it works

- dynamic-rerequire records file times and loads a changed module again, including changed dependencies [^1].
- Redeclaring an instantiated module instantiates it again right away, and new variable definitions assign the old variables [^2].
- Module variables without set! are constants and cannot be redefined by redeclaring the module [^3].
- The reloadable package splits a program into a permanent part and a reloadable part, linked through entry points [^6].

## Details

- **What is replaced**: A module [^1][^2].
- **State**: The module body runs again, so its definitions are assigned again [^2]. With reloadable, values made by make-persistent-state are set up only once [^6].
- **Changed types**: The struct form typically creates a new structure type [^8]. Migration of old instances is not documented in the sources below.
- **Calls and loops in progress**: Unknown: not documented in the sources below.
- **Old and new code together**: A variable with no counterpart in the new module continues to exist but is no longer visible to the module body [^2].
- **Unsafe changes**: Redefining a constant raises an error [^3]. Instantiation can still fail after a redeclaration succeeded [^2].
- **Way back**: Unknown: not documented in the sources below.
- **Production**: The reloadable package is meant for long-running programs such as web servers [^6][^7].
- **Platforms**: Only modules first loaded through dynamic-rerequire are reloaded [^1]. Stray compiled .zo files disturb reloadable [^6]. compile-enforce-module-constants can turn constant enforcement off [^3].

## Where Racket is ahead

- The reload unit is a module, and the program says which values are kept [^6].

## Where nimony is ahead

- nimony keeps globals without declaring them persistent; in Racket a reloaded module assigns its definitions again [^2].
- nimony redirects old procs in a running native program; reloadable needs a permanent part that calls through entry points [^6].

## Sources

[^1]: [Racket Reference 18.5 Interactive Module Loading](https://docs.racket-lang.org/reference/interactive.html), 9.4
[^2]: [Racket Reference 1.1 Evaluation Model, Module Redeclarations](https://docs.racket-lang.org/reference/eval-model.html), 9.4
[^3]: [Racket Guide 6.6 Assignment and Redefinition](https://docs.racket-lang.org/guide/module-set.html)
[^4]: [DrRacket, Interactions Window](https://docs.racket-lang.org/drracket/interactions-window.html)
[^5]: [Download Racket](https://download.racket-lang.org/), December 2026
[^6]: [reloadable README](https://git.leastfixedpoint.com/tonyg/racket-reloadable/raw/branch/master/README.md)
[^7]: [Racket package page: reloadable](https://pkgs.racket-lang.org/package/reloadable), 2026-05-29
[^8]: [Racket Reference 5.2 Creating Structure Types](https://docs.racket-lang.org/reference/structures.html), 9.4

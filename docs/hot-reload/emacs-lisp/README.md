# Hot reload in Emacs Lisp

[All languages](../README.md) · Group: Image based: Lisp, Smalltalk, Forth

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Emacs 31.1 in batch mode. Each new version of the source was evaluated in the running Emacs, and the loop ran in a thread of its own. `docs/hot-reload/run.sh emacs-lisp` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | the new function ran, the counter in a `defvar` went on and the struct made before kept its value |
| `new-fields` | no | reading the added slot of the object made before signals `args-out-of-range`, for `cl-defstruct` and for EIEIO |
| `loop-moves-on` | no | the body of the running loop stayed; a function that the loop calls by name ran the new code |
| `refuses-misfit` | no | a slot type changed from `integer` to `string` was accepted, the old struct still holds a number |
| `way-back` | partly | evaluating the source of the version before runs the old code again with the state of now |

Where this differs from the pages: none that changes an answer of the page. A call of a `cl-defstruct` constructor that was expanded before the change still used the old default, as the page says of `defsubst`.

Not tried: `unload-feature`, `eval-defun` and native compilation.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | defvar keeps values; eval-defun resets |
| Changed types get new fields | no | old struct and EIEIO objects lack the slot |
| A running loop moves on | no | own body stays; calls by name update |
| Refuses what does not fit | no | defun redefines primitives silently |
| Way back | partly | unload-feature for libraries |
| Meant for production | unknown | not documented |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| eval-defun and friends | language | replaces code, keeps state | C-M-x, C-x C-e and eval-buffer evaluate code in the running Emacs [^2]. | Emacs 31.1, 2026-08-24 [^8] |
| load and unload-feature | language | replaces code, keeps state | unload-feature removes the definitions of a library and restores former autoloads [^3]. | Emacs 31.1, 2026-08-24 [^8] |

## How it works

- You edit a definition and evaluate it in the same running Emacs [^2].
- defvar does not change a variable that already has a value [^1].
- C-M-x and C-x C-e are special: they reset a defvar to its initial value [^1][^2].
- Natively compiled code needs small trampolines so that redefined primitives take effect [^4].

## Details

- **What is replaced**: One top level form, a region, a buffer or a library [^2].
- **State**: Variables with values keep them under defvar. eval-defun resets them; eval-region and eval-buffer do not [^1][^2].
- **Changed types**: Redefining a cl-defstruct with existing instances is not documented in the sources below. In EIEIO, defclass reuses the old class object so that existing references stay valid [^6]; what old instances get is not documented.
- **Calls and loops in progress**: Unknown: not documented in the sources below.
- **Old and new code together**: Calls that were inlined with defsubst keep the old definition until the caller is compiled again [^5].
- **Unsafe changes**: defun redefines any function, even primitives such as car, without warning [^7]. Without a needed trampoline, native code ignores the redefinition of a primitive [^4].
- **Way back**: unload-feature undoes the definitions of a library and restores former autoloads [^3]. It is not a general undo.
- **Production**: Unknown: not documented in the sources below.
- **Platforms**: With native compilation, speed 2 or higher needs trampolines for primitives [^4]. Speed 3 allows dangerous optimisations [^9].

## Where Emacs Lisp is ahead

- Any single form can be evaluated in the running program without a build [^2].
- unload-feature removes a whole library again [^3].

## Where nimony is ahead

- nimony refuses some unsafe changes; Emacs redefines even primitives without warning [^7].
- nimony redirects calls to old procs; calls inlined by defsubst keep the old body until recompiled [^5].

## Sources

[^1]: [Emacs Lisp Reference Manual, variables.texi](https://github.com/emacs-mirror/emacs/blob/master/doc/lispref/variables.texi), master
[^2]: [GNU Emacs Manual, building.texi (Lisp Eval)](https://github.com/emacs-mirror/emacs/blob/master/doc/emacs/building.texi), master
[^3]: [Emacs Lisp Reference Manual, loading.texi (Unloading)](https://github.com/emacs-mirror/emacs/blob/master/doc/lispref/loading.texi), master
[^4]: [Emacs Lisp Reference Manual, compile.texi (Native compilation)](https://github.com/emacs-mirror/emacs/blob/master/doc/lispref/compile.texi), master
[^5]: [Emacs Lisp Reference Manual, Inline Functions](https://www.gnu.org/software/emacs/manual/html_node/elisp/Inline-Functions.html)
[^6]: [eieio-core.el](https://github.com/emacs-mirror/emacs/blob/master/lisp/emacs-lisp/eieio-core.el), master
[^7]: [Emacs Lisp Reference Manual, functions.texi](https://github.com/emacs-mirror/emacs/blob/master/doc/lispref/functions.texi), master
[^8]: [Emacs tags](https://github.com/emacs-mirror/emacs/tags), 2026-08-24
[^9]: [comp.el (native-comp-speed)](https://github.com/emacs-mirror/emacs/blob/master/lisp/emacs-lisp/comp.el), master

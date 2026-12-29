# Hot reload in Common Lisp

[All languages](../README.md) · Group: Image based: Lisp, Smalltalk, Forth

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with SBCL 2.6.11. Each new version of the source was compiled and loaded into the running image. `docs/hot-reload/run.sh common-lisp` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | the new function ran; a counter outside and one that the replaced file declares with `defvar` both went on, and the object made before kept its value |
| `new-fields` | yes | the CLOS instance made before has the added slot with its `:initform` |
| `loop-moves-on` | partly | a loop form kept its body while a global function that it calls ran the new code; a function declared `notinline` that calls itself by name in tail position ran the new body, and ten million such calls did not exhaust the stack |
| `refuses-misfit` | partly | a `defstruct` whose slot type changed was refused with an error and the program went on; a `defclass` whose slot type changed was accepted, and the old object still held a number in a slot declared `string` |
| `way-back` | partly | loading the source of the version before runs the old code again with the state of now; the added slot and its value are dropped |

Where this differs from the pages: the loop moves on only when it is written as a function that calls itself. SBCL also took the return type of a function from the file it compiled: without `notinline`, the running loop of the first version signalled a type error, and the process ended, once a later version returned a string of another length. The test declares that function `notinline`; `KEEP_DERIVED_TYPES=1` leaves the declaration out and shows the error.

Not tried: SLIME, restarting a frame in the debugger, `update-instance-for-redefined-class`, block compilation and other implementations.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | defvar keeps values in the running image |
| Changed types get new fields | yes | CLOS instances; defstruct redefinition undefined |
| A running loop moves on | partly | a loop calling itself by name moves on |
| Refuses what does not fit | partly | some errors, some cases undefined |
| Way back | partly | load the old source again |
| Meant for production | partly | reported use on Deep Space 1 |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Redefinition in the running image | language | replaces code, keeps state | Definitions, including classes, can be evaluated again while the program runs [^1][^2]. | ANSI standard; HyperSpec pages dated 1996-2005 [^1] |
| SBCL | third party | replaces code, keeps state | A native compiler whose debugger can restart a frame with a newly defined function [^7]. | 2.6.11, 2026-11-29 [^8] |
| SLIME | third party | replaces code, keeps state | C-c C-c in Emacs compiles the form at point and loads it into the running Lisp [^9]. | manual for version 2.24 [^9] |

## How it works

- You send a new definition to the running image, for example one form at a time from SLIME [^9].
- Redefining a class changes the existing class object, and its instances are updated no later than the next slot access [^1].
- You can write methods on update-instance-for-redefined-class to convert old data [^2].
- defvar keeps a value that already exists, while defparameter assigns it again [^3].
- The compiler may bind calls inside a file or recursive calls to the old definition unless the function is declared notinline [^4].

## Details

- **What is replaced**: One definition: a function, variable, class or other form [^1][^9].
- **State**: The image keeps running. defvar leaves a bound variable alone; defparameter always assigns a new value [^3].
- **Changed types**: CLOS: new slots get their initform, removed slots are discarded and their values are passed to update-instance-for-redefined-class [^1][^2]. defstruct: redefinition has undefined consequences [^6]. SBCL offers restarts; with continue, old accessor calls signal an error in safe code [^7].
- **Calls and loops in progress**: Redefining a recursive function while it runs has undefined consequences in the cases where the compiler assumed self calls [^4]. SBCL can restart a frame in the debugger with the new function [^7]. What an ordinary running frame does is not documented in the sources below.
- **Old and new code together**: Old code can stay in use. In SBCL, block compiled functions keep calling the old function after the global definition changes [^7].
- **Unsafe changes**: Where compile time and run time definitions differ, the standard allows an error, or the old or the new definition prevails [^4]. Redefining a defstruct is undefined [^6].
- **Way back**: Unknown: not documented in the sources below.
- **Production**: Ron Garret reports using a REPL on the Deep Space 1 spacecraft in May 1999 to fix a race condition [^10].
- **Platforms**: The behaviour depends on the implementation and its compiler settings. notinline forbids inlining [^5]. SBCL compiles some calls to standard functions in a way that forbids redefinition [^7].

## Where Common Lisp is ahead

- A program can convert existing objects to a new class layout with its own method, including values of removed slots [^2].
- Single functions can be replaced without building the whole program again [^9].

## Where nimony is ahead

- nimony refuses a change to a type that may have values on the heap; the standard leaves defstruct redefinition undefined [^6].
- nimony redirects every old proc to the new one; a Common Lisp compiler may keep calling the definition from the same file unless it is notinline [^4].

## Sources

[^1]: [CLHS 4.3.6 Redefining Classes](https://www.lispworks.com/documentation/HyperSpec/Body/04_cf.htm), 1996-2005
[^2]: [CLHS update-instance-for-redefined-class](https://www.lispworks.com/documentation/HyperSpec/Body/f_upda_1.htm), 1996-2005
[^3]: [CLHS defparameter, defvar](https://www.lispworks.com/documentation/HyperSpec/Body/m_defpar.htm), 1996-2005
[^4]: [CLHS 3.2.2.3 Semantic Constraints](https://www.lispworks.com/documentation/HyperSpec/Body/03_bbc.htm), 1996-2005
[^5]: [CLHS inline, notinline](https://www.lispworks.com/documentation/HyperSpec/Body/d_inline.htm), 1996-2005
[^6]: [CLHS defstruct](https://www.lispworks.com/documentation/HyperSpec/Body/m_defstr.htm), 1996-2005
[^7]: [SBCL User Manual](https://www.sbcl.org/manual/index.html)
[^8]: [SBCL News](https://www.sbcl.org/news.html), 2026-11-29
[^9]: [SLIME manual, Compilation](https://slime.common-lisp.dev/doc/html/Compilation.html), version 2.24
[^10]: [Ron Garret, Lisping at JPL](https://flownet.com/gat/jpl-lisp.html), 2002

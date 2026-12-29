# Hot reload in Self

[All languages](../README.md) · Group: Image based: Lisp, Smalltalk, Forth

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 the VM of Self 2024.1 was built from its source for 32-bit x86 and run on Linux x86-64, with a world built from the same source without its user interface. The program ran as Self processes while commands typed at the prompt replaced slots. `docs/hot-reload/run.sh self` runs this again; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The change names only the slots that change, so a counter declared with the first version went on, as did one outside it. |
| `new-fields` | no | A data slot added to the prototype reached new clones, not the object cloned before. |
| `loop-moves-on` | no | The running `loop` kept the old block. A method that calls itself took up the new body, but each call grows the stack: 100000 calls deep ended with `the stack has grown too big`. |
| `refuses-misfit` | no | Changing the initial value of a slot from a number to a string was accepted without a message; the old object kept its number. |
| `way-back` | partly | Adding the old method slots again ran the old code with the state of now. |

Not tried: the programming environment with its outliners, its copy-down of slots and its debugger. The answer at a glance on new fields stays that of the pages, because of the copy-down.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | objects stay in the live world |
| Changed types get new fields | partly | slots added per object; copy-down |
| A running loop moves on | no | running loop stays old; self-calls overflow |
| Refuses what does not fit | no | a changed slot value is accepted |
| Way back | partly | add the old method slots again |
| Meant for production | unknown | not documented |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Self programming environment | language | replaces code, keeps state | Slots are added and methods edited in live objects, from outliners and the debugger [^1]. | Self 2024.1, August 2024 [^3] |
| Dynamic deoptimization in the VM | language | replaces code, keeps state | Compiled code that inlined a changed method is replaced so that the change takes effect [^2]. | described in 1992; part of the Self system [^2] |

## How it works

- You change an object directly: add, remove or edit a slot, or edit a method [^1].
- The system records which compiled code depends on what, and discards or deoptimizes code after a change [^2].
- Activations are clones of method objects, so editing a method does not change an activation that already runs [^2].
- The Self world is saved as a snapshot, and the Transporter files slots out as source modules [^1].

## Details

- **What is replaced**: A single slot, which may hold data or a method [^1].
- **State**: Objects live in the running world, which can be saved as a snapshot [^1].
- **Changed types**: Slots are added to an object itself. The environment can copy slot changes down to objects declared as copied from it [^1]. The effect on other existing clones is not documented in the sources below.
- **Calls and loops in progress**: A running activation is a clone of the method and keeps its code. Later calls use the new definition, even where it had been inlined [^2].
- **Old and new code together**: The old activation and the new method exist together until the old one returns [^2].
- **Unsafe changes**: Primitives are safe: a failing one calls a user error handler, which usually opens the debugger [^2].
- **Way back**: Unknown: not documented in the sources below.
- **Production**: Unknown: not documented in the sources below.
- **Platforms**: A virtual machine with a world snapshot. The ChangeLog lists the macOS port as deprecated in 24.01 and new builds on NetBSD and FreeBSD (x86) [^4]; a later entry says building on macOS works again [^4].

## Where Self is ahead

- Data and code are changed slot by slot inside live objects [^1].
- Changes work even with optimised, inlined code, because the VM deoptimizes it [^2].

## Where nimony is ahead

- nimony gives a changed global object type its new field in one reload; in Self, copying slot changes down is set up per prototype in the environment [^1].

## Sources

[^1]: [Self Handbook (Release 2017.1)](https://handbook.selflanguage.org/SelfHandbook2017.1.pdf), 2017.1
[^2]: [Holzle, Chambers, Ungar, Debugging Optimized Code with Dynamic Deoptimization](https://bibliography.selflanguage.org/_static/dynamic-deoptimization.pdf), PLDI 1992
[^3]: [Self home page](https://selflanguage.org/), August 2024
[^4]: [Self ChangeLog](https://github.com/russellallen/self/blob/master/ChangeLog.md), 24.01 and Changes in Master

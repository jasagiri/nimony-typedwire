# Hot reload in Perl

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Perl 5.44.0 (conda-forge) and Module::Refresh 0.18. `docs/hot-reload/run.sh perl` does it again, and the program and its versions are in [this directory](./). The changed `Shop.pm` is saved over the old one and `Module::Refresh->refresh` is called, from inside the running loop.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | Called by name (`Shop->can`), the new sub went on with the counter from 1 to 2 and the old object kept `price` 5. A call `Shop::step(...)` compiled before the change died with "Undefined subroutine". A counter that the file declares with `our` and `//=` went on; a `my` variable set with `=` at its top started again. |
| `new-fields` | no | A new object had the added hash key; the old one did not. |
| `loop-moves-on` | partly | A plain loop went on with the old body. A loop that goes to its own name with `goto &{Shop->can(...)}` in each round ran the new body, over 10000 rounds. Perl warned "Can't undef active subroutine" and the refresh went on. |
| `refuses-misfit` | no | A change of `price` from a number to an array was taken without a word; the old object still had the number. |
| `way-back` | partly | Loading the old file again ran the old sub with the count of now. There is no command for it, and nothing keeps the version before. |

Where this differs from the text below: subroutines are not redefined in place under Module::Refresh 0.18. It removes the name, so calls compiled earlier and a reference kept with `\&Shop::step` died. A running loop and a way back are not "unknown".

Also observed (`do.pl`): with `do "./Shop.pm"` instead, a call compiled before reached the new sub, while a kept reference and a running loop stayed on the old one. Not tried: `require` after deleting the `%INC` entry by hand.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | data stays; calls compiled earlier die |
| Changed types get new fields | no | no object update step is documented |
| A running loop moves on | partly | only a loop written with `goto &sub` |
| Refuses what does not fit | no | no compatibility check is documented |
| Way back | partly | load the old file again |
| Meant for production | no | described for iterative development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| do and require | language | loads new code, new state | do FILE compiles and runs a file every time, while require skips a file already listed in %INC [^1]. | Built into Perl, documented in the blead branch [^1]. |
| Module::Refresh | third party | replaces code, keeps state | Finds changed files in %INC, removes their subroutines and requires them again in the running process [^2]. | Tag 0.18 dated 2022-05-09 [^3]. |

## How it works

- A program can run a changed file again with do, or delete its %INC entry and require it again [^1][^2].
- With do or require, subroutines are redefined in place in their package, and Perl can warn that a subroutine was redefined [^4]. Module::Refresh removes the names first, so calls compiled before the change do not reach the new subroutines (see "Checked by running").
- Module::Refresh first undefines the subroutines that came from the changed file, then requires the file again [^2].
- An object is a data structure tied to a package that provides its methods, so it stays as data while the package code changes [^5].

## Details

- **What is replaced**: A file [^1][^2].
- **State**: The process keeps running. Module::Refresh says it can mess up global variables that were set earlier [^2].
- **Changed types**: Objects are ordinary data such as hashes [^5]. No step that updates existing objects is documented in the sources below [^2].
- **Calls and loops in progress**: unknown: not documented in the sources below.
- **Old and new code together**: unknown: not documented in the sources below.
- **Unsafe changes**: No check for data compatibility is documented. In the Module::Refresh source, the old subroutines are removed before require, and a failed require only warns [^2].
- **Way back**: unknown: not documented in the sources below.
- **Production**: Module::Refresh describes itself as made for simple iterative development in persistent environments [^2].
- **Platforms**: Module::Refresh turns on a Perl debugger flag to trace where subroutines were defined [^2].

## Where Perl is ahead

- Perl can reload a file at run time with no build step, using do or require [^1].

## Where nimony is ahead

- nimony switches all procs while the program is stopped and refuses changed types it cannot keep. Module::Refresh removes subroutines first and only warns if the new file fails to load [^2].

## Sources

[^1]: [perlfunc: do and require](https://github.com/Perl/perl5/blob/blead/pod/perlfunc.pod), blead branch
[^2]: [Module::Refresh source and documentation](https://github.com/bestpractical/module-refresh/blob/master/lib/Module/Refresh.pm), version 0.18
[^3]: [Module::Refresh tags](https://github.com/bestpractical/module-refresh/tags), 2022-05-09
[^4]: [perldiag: Subroutine %s redefined](https://github.com/Perl/perl5/blob/blead/pod/perldiag.pod), blead branch
[^5]: [perlobj](https://github.com/Perl/perl5/blob/blead/pod/perlobj.pod), blead branch

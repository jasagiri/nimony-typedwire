# Hot reload in Ruby

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Ruby 4.0.10 (conda-forge) and no gem. `docs/hot-reload/run.sh ruby` does it again, and the program and its versions are in [this directory](./). The way is `load` of the changed file in the running process, which reopens the class and the module.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | A counter outside the file and one that the file sets with `||=` went on under the new method, and the object made before kept `price` 5. A counter set with a plain `=` at the top of the file started again. |
| `new-fields` | no | A new object had `discount` 1. The old object had the reader method, and it returned nil. |
| `loop-moves-on` | no | The running loop went on with the old body. |
| `refuses-misfit` | no | A change of `price` from Integer to Array was taken without a word; the old object still had the Integer. |
| `way-back` | partly | Loading the old file again ran the old method with the count of now. There is no command for it, and nothing keeps the version before. |

Where this differs from the text below: with `load` the old object stays in the same class, so its methods change. The old class of a Rails reload does not come into it. A running loop and a way back are not "unknown".

Not tried: Zeitwerk and Rails reloading.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | load reopens the class, data stays |
| Changed types get new fields | no | new field reads nil on old objects |
| A running loop moves on | no | the running method keeps its old body |
| Refuses what does not fit | no | stale objects are possible |
| Way back | partly | load the old file again |
| Meant for production | no | reloading is meant for development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Kernel#load and reopening classes | language | replaces code, keeps state | load runs a file again, and a class or module can be reopened to add, change or remove methods [^1][^2]. | Part of Ruby, documented in the master branch [^1][^2]. |
| Zeitwerk | third party | loads new code, new state | Removes the loaded constants it manages and loads them again from the current files [^3]. | Tag v2.8.3 dated 2026-08-01 [^4]. |
| Rails code reloading | third party | loads new code, new state | When files change, unloads the autoloaded constants before the next request is processed [^5]. | Documented in the Rails Guides, v8.1.4.1 [^5]. |

## How it works

- load executes a file again every time it is called, while require skips a file already listed in $LOADED_FEATURES [^1].
- A reopened class keeps the same class object, and its methods can be added, changed or removed [^2].
- Zeitwerk reload removes the classes and modules it loaded and lets them load again. Reloading must be enabled before setup [^3].
- Code that stored a reloadable object elsewhere has to refresh it, because it still holds the old one [^3][^5].

## Details

- **What is replaced**: A file for load [^1]. All reloadable constants for Zeitwerk [^3].
- **State**: The process and code outside the reloaded constants keep their state. Reloaded classes are new objects [^3][^5].
- **Changed types**: After a Rails reload, old instances keep the old class [^5]. A step that adds new data to existing objects is not documented in the sources below.
- **Calls and loops in progress**: unknown: not documented in the sources below. Zeitwerk says the client must make sure no other thread is reloading or autoloading [^3].
- **Old and new code together**: Yes. Old class objects live on in anything that still refers to them [^3][^5].
- **Unsafe changes**: Not refused for data compatibility. Zeitwerk raises an error when a file does not define the expected constant [^3].
- **Way back**: unknown: not documented in the sources below.
- **Production**: Zeitwerk says testing and production services normally have no use for reloading [^3]. Rails enables it by default in development only [^5].
- **Platforms**: Zeitwerk 2.7 and later needs Ruby 3.2 or newer [^3].

## Where Ruby is ahead

- Ruby can change or remove methods of a class at run time with ordinary code, and existing instances of the same class object are affected [^2].
- Rails reloads changed code by itself before the next request, with no command to run [^5].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: a reload when a source file is saved.

## Where nimony is ahead

- nimony keeps the value of a global object that gets new fields. A Rails reload leaves old instances on the old class [^5].
- nimony refuses a change that does not fit the data already in the program. Zeitwerk leaves it to the client to avoid stale objects [^3].

## Sources

[^1]: [Kernel load and require (load.c documentation)](https://github.com/ruby/ruby/blob/master/load.c), master branch
[^2]: [Modules and classes syntax](https://github.com/ruby/ruby/blob/master/doc/syntax/modules_and_classes.rdoc), master branch
[^3]: [Zeitwerk README](https://github.com/fxn/zeitwerk), main branch
[^4]: [Zeitwerk tags](https://github.com/fxn/zeitwerk/tags), 2026-08-01
[^5]: [Autoloading and Reloading Constants (Rails Guides)](https://guides.rubyonrails.org/autoloading_and_reloading_constants.html), v8.1.4.1

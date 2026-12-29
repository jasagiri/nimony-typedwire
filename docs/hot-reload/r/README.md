# Hot reload in R

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with R 4.5.3 (conda-forge). `docs/hot-reload/run.sh r` does it again, and the program and its versions are in [this directory](./). The changed file is sourced again into the global environment of the running session, from inside the running loop.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | A counter outside the file and one that the file sets only if `exists()` says it is not there went on under the new function, and the object made before kept `price` 5. A variable set with a plain `<-` at the top of the file started again. |
| `new-fields` | no | A new object had `discount` 1; the old one read NULL. |
| `loop-moves-on` | partly | A plain loop went on with the old body. A loop that ends each round with `Tailcall`, which R documents as experimental, ran the new body, over 20000 rounds. |
| `refuses-misfit` | no | A change of `price` from a number to two strings was taken without a word; the old object kept the number. |
| `way-back` | partly | Sourcing the old file again ran the old function with the count of now. There is no command for it, and nothing keeps the version before. |

Also observed: a file with a syntax error after a good line was refused, and none of it ran.

Where this differs from the text below: "refuses what does not fit" is "no" here. The "partly" was for syntax errors, which say nothing about whether the data fits. A running loop, new fields and a way back are not "unknown".

Not tried: `pkgload::load_all`, `box::reload`, `assignInNamespace` and Shiny.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | source keeps other objects in the session |
| Changed types get new fields | no | old objects get nothing |
| A running loop moves on | partly | only a loop written with `Tailcall` |
| Refuses what does not fit | no | data is not checked |
| Way back | partly | source the old file again |
| Meant for production | no | development use |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| source | language | replaces code, keeps state | Parses a whole file and evaluates its expressions in a chosen environment of the running session [^1]. | Part of base R, documented in the R source tree [^1]. |
| pkgload::load_all | official tool | loads new code, new state | Sources all R files of a package again into a new namespace without installing it [^2]. | pkgload 1.5.3 tagged in June 2026 [^3]. |
| box::reload | third party | loads new code, new state | Unloads a module and its dependencies and loads them again from source [^4]. | box v1.2.3 tagged 2026-08-16 [^5]. |
| assignInNamespace | language | replaces code, keeps state | Replaces a function inside a loaded package namespace [^6]. | Part of the utils package; meant for package development [^6]. |
| shiny.autoreload | third party | loads new code, new state | Watches the app directory and reloads all connected sessions when files change [^7]. | Documented in the Shiny source as a development feature [^7]. |

## How it works

- A running session can source an edited file again, and new definitions overwrite the names they assign [^1].
- For packages, load_all runs the unload hooks of the old namespace but does not unload it, so old references keep working [^2].
- box::reload reloads modules, but other references to the old module remain unchanged [^4].

## Details

- **What is replaced**: A file for source [^1], a package for load_all [^2], a module for box::reload [^4].
- **State**: source assigns into the chosen environment, so other objects stay [^1]. load_all and box::reload build the code again [^2][^4].
- **Changed types**: unknown: not documented in the sources below.
- **Calls and loops in progress**: unknown: not documented in the sources below.
- **Old and new code together**: Yes. Old namespaces and old module references stay usable after a reload [^2][^4].
- **Unsafe changes**: A syntax error stops source before any code runs, because the file is parsed first [^1]. No check of existing data is documented [^1][^2].
- **Way back**: unknown: not documented in the sources below.
- **Production**: box says unloading and reloading should not be used in production code [^4]. Shiny autoreload is for development only [^7].
- **Platforms**: No limit is stated in the pages read [^1][^2].

## Where R is ahead

- R replaces functions from inside the session with plain source, without a build step [^1].
- A file with a syntax error changes nothing [^1].

## Where nimony is ahead

- nimony refuses changes that would break existing data. The R sources below describe no such check [^1][^2].
- nimony calls reach new code through old procedure pointers. In box, old references stay on the old module [^4].

## Sources

[^1]: [source help page (source.Rd)](https://github.com/wch/r-source/blob/trunk/src/library/base/man/source.Rd), trunk
[^2]: [pkgload load_all documentation (load.R)](https://github.com/r-lib/pkgload/blob/main/R/load.R), main branch
[^3]: [pkgload tags](https://github.com/r-lib/pkgload/tags), June 2026
[^4]: [box unload and reload documentation (unload.r)](https://github.com/klmr/box/blob/main/R/unload.r), main branch
[^5]: [box tags](https://github.com/klmr/box/tags), 2026-08-16
[^6]: [getFromNamespace help page](https://github.com/wch/r-source/blob/trunk/src/library/utils/man/getFromNamespace.Rd), trunk
[^7]: [Shiny options documentation (shiny-options.R)](https://github.com/rstudio/shiny/blob/main/R/shiny-options.R), main branch

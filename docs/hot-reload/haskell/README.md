# Hot reload in Haskell

[All languages](../README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 on 2026-12-27 with ghc-hotswap 0.1.0.0 with GHC 8.4.4 (image haskell:8.4.4). The package needs the ghci package below 8.6, so a current GHC was not used. `docs/hot-reload/run.sh haskell` repeats it; the code is in [this directory](./).

A host program holds a counter and a cart, the object file starts a counter of its own, and swapSO loads another object file that exports a record of functions. The type of the cart belongs to each object file, so the host holds it as Any.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | Only the counter of the host went on, and the new functions read the old cart. The counter that the object file itself starts at 0 started again. |
| `new-fields` | no | The cart made before still has one field, a new one has two. The test counts the fields and does not read the missing one. |
| `loop-moves-on` | partly | A loop that ends each round by looking itself up through the host runs the new body. A plain recursive loop still runs the old one. |
| `refuses-misfit` | no | An object file whose cart has a string as price was loaded. An object file without the symbol was refused and the old code stayed. |
| `way-back` | partly | There is no rollback command. Loading a kept copy of the old object file with swapSO ran the old code again, with the counter and the cart of the host. |

Differences from the documentation:

- A change of a type is not refused. Only a load error keeps the old code.

Not tried: rapid, foreign-store, GHCi :reload, ghcid, a current GHC, and whether the old object is really unloaded.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | host state stays; module values may not |
| Changed types get new fields | no | no migration; restart or rebuild |
| A running loop moves on | partly | only if each round re-reads the handle |
| Refuses what does not fit | no | load errors only; no type check |
| Way back | partly | no rollback; load the old object |
| Meant for production | partly | used at Meta; public library archived |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| ghc-hotswap | third party | replaces code, keeps state | Loads a new object file into a running host program and swaps a handle to its functions and data [^1][^2]. | Repository archived 2021-08-28; last Hackage release 0.1.0.0 on 2018-09-24 [^3][^4]. |
| rapid | third party | replaces code, keeps state | Keeps named values and threads alive across GHCi reloads so single components can be restarted with new code [^5]. | 0.1.5.3, 2024-01-22 [^6]. |
| foreign-store | third party | replaces code, keeps state | Low level store that keeps a value alive across GHCi reloads; its own docs call it unsafe [^7]. | 0.2.1, 2024-02-26 [^8]. |
| GHCi :reload | official tool | loads new code, new state | Recompiles changed modules; bindings made at the prompt are lost [^9]. | Documented in the GHC User's Guide 9.14.2 [^9]. |
| ghcid | third party | loads new code, new state | Runs :reload on every source change and can rerun a test or restart the GHCi session [^10]. | 1.0.0, August 2026 [^11]. |

## How it works

- In the hot swapping design used at Meta, a fixed host program loads an object file that exports one record of functions and data [^1][^2][^12].
- A caller takes a read lock on the current object, so running calls finish in old code while new requests use new code [^2][^13].
- The old object is unloaded after its readers leave, and the garbage collector frees it only when no heap data points into it [^12].
- For development, rapid restarts chosen threads after a GHCi reload and keeps named values between reloads [^5].
- GHCi and ghcid alone reload modules; they do not keep prompt bindings or replace code in a running service [^9][^10].

## Details

- **What is replaced**: ghc-hotswap: one object file; rapid: components restarted after a module reload [^1][^5].
- **State**: Host state stays. Values that still point into an old object keep it loaded. CAFs of the object are not retained. rapid keeps values made with createRef [^2][^5][^12].
- **Changed types**: No migration function is documented. With rapid, a changed type must be written again with writeRef and its threads restarted [^5]. Meta avoided changing code tied to persistent state [^13].
- **Calls and loops in progress**: ghc-hotswap: calls in progress finish in old code; a call that never returns keeps the old object loaded [^2]. rapid: a thread started with start keeps its old code [^5]. A loop that takes the current object again each round would reach new code; this follows from [^2].
- **Old and new code together**: Both exist at once. ghc-hotswap keeps the old object until readers and heap references are gone [^12].
- **Unsafe changes**: ghc-hotswap: a failed load or missing symbol raises an error and the old version stays [^2][^12]. No check of the symbol type is described. rapid docs warn that breaking its rules can easily crash GHCi [^5].
- **Way back**: unknown: no rollback feature is not documented in the sources below.
- **Production**: Meta reported production use of hot swapping in 2015 [^13]. rapid says not to use it in production [^5].
- **Platforms**: ghc-hotswap loads non-position-independent objects that must fit in low memory [^12]. A list of supported systems is not documented in the sources below.

## Where Haskell is ahead

- ghc-hotswap frees old code after the last reference to it is gone [^12].
- The host chooses the moment each request moves to new code [^2][^13].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: memory of old code that is used again once nothing leads to it.

## Where nimony is ahead

- nimony replaces procs anywhere in the program without a host and plugin split; ghc-hotswap needs a fixed host and a fixed API [^1][^12].
- nimony can add fields to a global object and keep its value; no such step is documented for these Haskell tools [^5][^13].

## Sources

[^1]: [ghc-hotswap README](https://raw.githubusercontent.com/fbsamples/ghc-hotswap/master/README.md), no date shown
[^2]: [GHC/Hotswap.hs](https://raw.githubusercontent.com/fbsamples/ghc-hotswap/master/ghc-hotswap/GHC/Hotswap.hs), no date shown
[^3]: [fbsamples/ghc-hotswap repository](https://github.com/fbsamples/ghc-hotswap), archived 2021-08-28
[^4]: [ghc-hotswap on Hackage](https://hackage.haskell.org/package/ghc-hotswap), 0.1.0.0, 2018-09-24
[^5]: [Rapid module documentation](https://hackage.haskell.org/package/rapid-0.1.5.3/docs/Rapid.html), 0.1.5.3
[^6]: [rapid on Hackage](https://hackage.haskell.org/package/rapid), 0.1.5.3, 2024-01-22
[^7]: [Foreign.Store documentation](https://hackage.haskell.org/package/foreign-store-0.2.1/docs/Foreign-Store.html), 0.2.1
[^8]: [foreign-store on Hackage](https://hackage.haskell.org/package/foreign-store), 0.2.1, 2024-02-26
[^9]: [GHC User's Guide: Using GHCi](https://downloads.haskell.org/ghc/latest/docs/users_guide/ghci.html), 9.14.2
[^10]: [ghcid README](https://github.com/ndmitchell/ghcid), no date shown
[^11]: [ghcid changelog](https://raw.githubusercontent.com/ndmitchell/ghcid/master/CHANGES.txt), 1.0.0, 2026-08-18
[^12]: [Hotswapping Haskell (Simon Marlow)](https://simonmar.github.io/posts/2017-10-17-hotswapping-haskell.html), 2017-10-17
[^13]: [Fighting spam with Haskell (Meta Engineering)](https://engineering.fb.com/2015/06/26/security/fighting-spam-with-haskell/), 2015-06-26

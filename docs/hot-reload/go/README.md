# Hot reload in Go

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with got-reload (commit 03e2925) and go 1.22.12. `got-reload run` runs the program, and the saved functions of one package are installed again through the Yaegi interpreter. Reproduce it with `docs/hot-reload/run.sh go`; the program and the script are in [this directory](./), the output in [`go/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new code ran; the counter of the reloaded package and one in `main` both went on, and the object kept its value. |
| `new-fields` | no | New code that reads an added field is refused with `undefined method: Discount`; the type keeps its old fields. |
| `loop-moves-on` | no | New calls ran the new code; the goroutine already inside the loop went on with the old body. |
| `refuses-misfit` | partly | The `int` became a `float64`. A new body that multiplies it by 1.5 was refused; one that only prints it with `%.2f` was accepted and printed `%!f(int=05)`. |
| `way-back` | partly | got-reload has no revert. Only loading the old source again: it ran the old code and the counter went on. |

Differences from the pages below:

- Refusing what does not fit is not documented; what was seen is the type check of the interpreter, against the types the program was built with.

Not tested: air (a restart), hotreload, gomonkey and monkey, which can restore an original function, and goloader.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | got-reload keeps package variables |
| Changed types get new fields | no | field changes not supported |
| A running loop moves on | no | never-returning functions cannot be redefined |
| Refuses what does not fit | partly | new code that fails to type-check against the old types |
| Way back | partly | only by loading the old source again |
| Meant for production | no | development use |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| plugin package | official tool | loads new code, new state | Loads code built as a plugin; a plugin cannot be closed, so it is not a reload tool [^1]. | Part of the standard library; page shows go1.27.5, 2026-12-08 [^1] |
| air | third party | restarts | Watches files, builds, and runs the new binary as a new process [^2]. | v1.68.0, 2026-12-18 [^3] |
| got-reload | third party | replaces code, keeps state | Rewrites functions so that an interpreter can install new bodies in the running program [^4]. | Beta; last commit 2024-08-01 [^4] |
| hotreload | third party | replaces code, keeps state | Loads new function bodies as plugins into a running program [^5]. | No releases; last commit in 2019 or 2020, the two reads disagreed [^5] |
| gomonkey | third party | replaces code, keeps state | Test tool that redirects functions to other code already compiled in; it loads no new source [^6]. | v2.14.5, 2026-11-27 [^7] |
| monkey (bou.ke/monkey) | third party | replaces code, keeps state | Test tool that patches a jump into a running function [^8]. | Archived 2020-06-17 [^8] |
| goloader | third party | loads new code, new state | Loads and unloads compiled object files in a running program; state policy is left to the host [^9]. | Last commit 2026-12-25 [^9] |

## How it works

- The common Go workflow is to rebuild and restart, for example with air [^2].
- got-reload rewrites a copy of the source so each function goes through a variable, and the Yaegi interpreter installs new versions [^4].
- hotreload generates plugins with the changed functions and loads them [^5].
- The standard plugin package loads new packages but never unloads them [^1][^11].
- The Delve debugger has no edit and continue; the request is still open [^10].

## Details

- **What is replaced**: The whole process for air [^2]; a function or method for got-reload and hotreload [^4][^5]; a plugin for the plugin package [^1].
- **State**: A restart starts with new memory [^2]. got-reload does not reset package variables [^4].
- **Changed types**: Not supported: got-reload cannot add, remove or change fields [^4].
- **Calls and loops in progress**: got-reload cannot redefine a function that never returns [^4]. gomonkey may panic if a goroutine is inside the patched function [^6].
- **Old and new code together**: Plugins stay loaded for the life of the process, so memory grows with repeated reloads [^1][^5].
- **Unsafe changes**: got-reload bugs can panic or behave wrongly without an error [^4]. Plugins built with a different toolchain or dependencies are likely to crash [^1]. Inlining defeats the patching libraries [^6][^8].
- **Way back**: gomonkey and monkey can restore the original functions [^6][^8]. For the reload tools: not documented in the sources below.
- **Production**: Development use: got-reload and hotreload advise against production, and air says it is not for deploying to production [^2][^4][^5].
- **Platforms**: plugin: Linux, FreeBSD, macOS [^1]. hotreload: Linux and macOS, not Windows [^5].

## Where Go is ahead

- air restarts the whole program, so any change of types is accepted [^2].
- The patching libraries can restore an original function on request [^6][^8].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: going back to the version before with `nifexec revert`, and starting the new version when a change does not fit.

## Where nimony is ahead

- nimony adds fields to a global object in the running program; got-reload cannot change fields [^4].
- nimony lets a loop go on in the new version under stated conditions; got-reload cannot redefine functions that never return [^4].
- nimony runs the new code natively; got-reload runs it in an interpreter [^4].

## Sources

[^1]: [Package plugin](https://pkg.go.dev/plugin), 2026-12-08
[^2]: [air repository](https://github.com/air-verse/air)
[^3]: [air releases](https://github.com/air-verse/air/releases), 2026-12-18
[^4]: [got-reload repository](https://github.com/got-reload/got-reload), 2024-08-01
[^5]: [hotreload repository](https://github.com/YuriyNasretdinov/hotreload), not confirmed
[^6]: [gomonkey repository](https://github.com/agiledragon/gomonkey)
[^7]: [gomonkey tags](https://github.com/agiledragon/gomonkey/tags), 2026-11-27
[^8]: [monkey repository](https://github.com/bouk/monkey), archived 2020-06-17
[^9]: [goloader repository](https://github.com/pkujhd/goloader), 2026-12-25
[^10]: [Delve issue 1554, Support Edit and Continue](https://github.com/go-delve/delve/issues/1554), opened 2019-05
[^11]: [Go issue 20461, plugin unloading](https://github.com/golang/go/issues/20461), opened 2017-05-22

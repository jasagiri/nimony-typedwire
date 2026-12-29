# Hot reload in Python

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Python 3.14.11 (the `python:3.14-slim` image) and jurigged 0.6.1. `docs/hot-reload/run.sh python` does it again, and the program and its versions are in [this directory](./). The new versions of the module are saved over the old file while one process runs.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | Both counters, the one that `shop.py` itself starts at 0 and the one elsewhere, went on from 1 to 5 under the new function, and the object made before kept `price` 5. |
| `new-fields` | no | A new object had the added attribute; reading it on the old object raised AttributeError. |
| `loop-moves-on` | no | The running loop went on with the old body. |
| `refuses-misfit` | no | A change of `price` from int to list was taken without a word; the old object still had the int. |
| `way-back` | partly | `Recoder.revert` took back a patch made with `Recoder.patch`, and the counter went on. It does not take back a change that came from a saved file. |

Where this differs from the text below: keeping state is "yes" here, not "partly", because jurigged replaced the functions without running the module again. The "partly" described `importlib.reload`.

Not tried: `importlib.reload`, IPython `%autoreload` and `sys.remote_exec`.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | jurigged patches functions, data stays |
| Changed types get new fields | no | old instances are not given new data |
| A running loop moves on | no | running functions keep old code |
| Refuses what does not fit | no | stale or broken objects are possible |
| Way back | partly | jurigged API can revert its patches |
| Meant for production | unknown | not stated as production use |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| importlib.reload | language | loads new code, new state | Runs one module again in the same module dictionary [^1]. | Part of the standard library, documented in the CPython main branch [^1]. |
| IPython %autoreload | third party | replaces code, keeps state | Reloads changed modules before typed code runs and patches old functions, classes and instances [^2]. | IPython 9.19.1 tagged 2026-11-23 [^3]. |
| jurigged | third party | replaces code, keeps state | Watches files and swaps the code objects of changed functions in a running program [^4]. | Tag v0.6.1 dated 2025-05-13 [^5]. |
| sys.remote_exec | language | replaces code, keeps state | Makes another CPython process run a script file; it is a way to inject code, not a patching tool [^6]. | Documented in the CPython main branch [^6]. |

## How it works

- importlib.reload compiles the module again and runs its module level code again. The module dictionary is kept, so names the new code does not define remain [^1].
- References held outside the module, including names bound with from ... import, still point to the old objects [^1].
- IPython autoreload builds on this. It also copies new code into old functions, updates old classes, and moves old instances to the new class [^2].
- jurigged does not run the whole module again. It finds changed definitions and replaces the code pointers of the functions that use the old code [^4].

## Details

- **What is replaced**: A module for reload and autoreload [^1][^2]. A function or method, plus changed module lines, for jurigged [^4].
- **State**: reload keeps the module dictionary, but assignments at module level run again [^1]. jurigged runs only changed lines, so other module variables are not reset [^4].
- **Changed types**: With reload, existing instances keep the old class [^1]. autoreload points them at the new class but the sources do not say that new attributes are added to them [^2]. jurigged does not run __init__ again, so old instances can have new methods and old data [^4].
- **Calls and loops in progress**: With jurigged, a running function keeps the old code, and so do running generators and async functions [^4]. The reload documentation does not discuss this [^1].
- **Old and new code together**: Yes. Old objects live until their reference count reaches zero [^1]. Running frames keep old code under jurigged [^4].
- **Unsafe changes**: Not refused. reload leaves old class instances in place [^1]. autoreload restores the old module dictionary if the reload raises, and some attribute kind changes can break old objects [^2]. jurigged says decorators and closures may not update and that it is not thread safe [^4].
- **Way back**: reload and autoreload: not documented in the sources below. jurigged has recoder.revert for patches made through its API [^4].
- **Production**: Not documented as meant for production. reload is described for trying an edited file without leaving the interpreter [^1].
- **Platforms**: reload: not thread safe [^1]. C extension modules cannot be autoreloaded [^2]. jurigged needs Python 3.8 or later [^4].

## Where Python is ahead

- Python needs no build step: a module can be edited and loaded again from inside the running interpreter [^1].
- A change can be large and dynamic, for example replacing a class of live instances under autoreload, with no type check that refuses it [^2].

## Where nimony is ahead

- nimony switches all old procs together while the program is stopped. jurigged says an update can happen in the middle of running code [^4].
- nimony gives new fields to a global object and keeps its value, and refuses layout changes it cannot do. Python reload leaves old instances on the old class [^1].

## Sources

[^1]: [importlib (CPython documentation source)](https://github.com/python/cpython/blob/main/Doc/library/importlib.rst), main branch
[^2]: [IPython autoreload extension source and docstring](https://github.com/ipython/ipython/blob/main/IPython/extensions/autoreload.py), main branch
[^3]: [IPython tags](https://github.com/ipython/ipython/tags), 2026-11-23
[^4]: [jurigged README](https://github.com/breuleux/jurigged), master branch
[^5]: [jurigged tags](https://github.com/breuleux/jurigged/tags), 2025-05-13
[^6]: [Remote debugging attachment protocol](https://github.com/python/cpython/blob/main/Doc/howto/remote_debugging.rst), main branch

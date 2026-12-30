# Hot reload in Clojure and ClojureScript

[All languages](../README.md) · Group: Image based: Lisp, Smalltalk, Forth

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Clojure 1.12.8 on Java 21. Each new version of the source was evaluated in the running program. `docs/hot-reload/run.sh clojure` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | the new function ran, the counter in an atom went on and the record made before kept its value |
| `new-fields` | no | the record made before does not have the field and is not an instance of the new class |
| `loop-moves-on` | no | the body of the running loop stayed; a function that the loop calls through its var ran the new code |
| `refuses-misfit` | no | a type hint changed from `long` to `String` was accepted; the old record still holds a `Long` |
| `way-back` | partly | evaluating the source of the version before runs the old code again with the state of now; there is no command for it |

Where this differs from the pages: the loop row counts the body of the running loop, which does not change; only what it calls through a var does. A change of a field type is accepted without a message.

Not tried: `tools.namespace`, `clj-reload`, `figwheel-main`, `shadow-cljs` and ClojureScript.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | redefining a var keeps other state |
| Changed types get new fields | no | old records do not fit new class |
| A running loop moves on | no | own body stays; calls through vars update |
| Refuses what does not fit | no | accepts a changed field type |
| Way back | partly | evaluate the old source again |
| Meant for production | unknown | not documented for plain REPL |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| REPL redefinition through vars | language | replaces code, keeps state | def rebinds the root value of a var in the running program [^1]. | Part of the language reference [^1]. |
| tools.namespace | official tool | loads new code, new state | Unloads and reloads changed namespaces in dependency order, which destroys defonce vars [^3]. | Version 1.5.1 [^3]. |
| clj-reload | third party | loads new code, new state | Reloads namespaces and keeps vars defined with defonce [^4]. | Version 1.0.0 [^4]. |
| figwheel-main (ClojureScript) | third party | replaces code, keeps state | Reloads changed code in a running ClojureScript program, with hooks around the load [^5]. | Version 0.2.20 [^5]. |
| shadow-cljs (ClojureScript) | third party | replaces code, keeps state | Reloads changed code in development, with before-load and after-load hooks [^6]. | User guide dated 2026-11-10 [^6]. |

## How it works

- The programmer evaluates new definitions in a REPL, and def gives the var a new root value [^1].
- Code that looks up the var sees the new function; code that holds the old function value does not [^2].
- For ClojureScript, figwheel-main and shadow-cljs load changed code into the running program and call hooks [^5][^6].

## Details

- **What is replaced**: A var [^1]; defrecord and deftype make a new class when evaluated [^7]; reload tools work on namespaces [^3][^4].
- **State**: A redefined var gets a new root value [^1]. tools.namespace destroys defonce vars of the namespaces it unloads, clj-reload keeps them [^3][^4].
- **Changed types**: After tools.namespace reloads, records and their old instances belong to a different class, and protocol calls on old instances fail; new instances must be made [^3]. clj-reload can keep chosen records [^4].
- **Calls and loops in progress**: A loop that was given the function value keeps the old function [^2]. A loop that calls through the var picks up the new definition at each iteration [^2].
- **Old and new code together**: Old and new function values exist at once as long as something holds the old one [^2]. Stored var references and aliases can still point to old namespaces after a reload [^3][^4].
- **Unsafe changes**: Compiled code that uses a const var does not see a redefinition [^1]. tools.namespace and clj-reload report a namespace that fails to load [^3][^4]. figwheel-main does not load code with compiler warnings by default [^5]. A general check against changes that do not fit running data is not documented in the sources below.
- **Way back**: unknown: not documented in the sources below; the tools describe fixing and reloading, or restarting [^3][^4].
- **Production**: tools.namespace, clj-reload and the ClojureScript tools are described for development [^3][^4][^5][^6]. A guide mentions connecting a REPL to a production system, without saying how redefinition is used there [^2].
- **Platforms**: Clojure REPL; ClojureScript through figwheel-main or shadow-cljs [^1][^5][^6].

## Where Clojure and ClojureScript is ahead

- A single definition can be changed from a REPL inside the running program [^1].
- Reload tools follow the dependencies between namespaces [^3].
- ClojureScript tools give hooks that let the program stop and start parts around a reload [^5][^6].

nimony has a part of this as a [planned change](../nimony/README.md#planned-changes) that is not in its pull request: a way for the program to learn that its code was replaced. The pull request lets it ask before a reload whether one waits, with `hotCodeReloadPending`.

## Where nimony is ahead

- nimony makes old function references go to the new code, while Clojure code holding a function value keeps the old one [^2].
- nimony can add fields to a global object and keep its value, while old Clojure record instances no longer fit a reloaded record class [^3].

## Sources

[^1]: [Clojure reference, Vars and the Global Environment](https://clojure.org/reference/vars), 2026-12-22
[^2]: [Clojure guide, Enhancing your REPL workflow](https://clojure.org/guides/repl/enhancing_your_repl_workflow), 2026-12-22
[^3]: [clojure/tools.namespace README](https://github.com/clojure/tools.namespace), 1.5.1
[^4]: [clj-reload README](https://github.com/tonsky/clj-reload), 1.0.0
[^5]: [figwheel-main repository](https://github.com/bhauman/figwheel-main), 0.2.20
[^6]: [Shadow CLJS User Guide](https://shadow-cljs.github.io/docs/UsersGuide.html), 2026-11-10
[^7]: [Clojure reference, Datatypes](https://clojure.org/reference/datatypes), 2026-12-22

# Hot reload in Scheme (Guile, Chez, CHICKEN)

[All languages](../README.md) · Group: Image based: Lisp, Smalltalk, Forth

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Guile 3.0.12 and Chez Scheme 10.4.1. In Guile each new version of the source was loaded into the running program; Chez was used for the change of a field type. `docs/hot-reload/run.sh scheme` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | the new procedure ran, the counter went on and the object made before kept its value |
| `new-fields` | partly | an instance of a class declared with `#:metaclass <redefinable-class>` had the added slot; an instance of an ordinary class did not |
| `loop-moves-on` | partly | a named `let` kept its body, while the procedure it calls ran the new code; a top level procedure that calls itself by its name ran the new body |
| `refuses-misfit` | partly | Guile accepted another type of value for a slot and the old instance kept the number; Chez refused a nongenerative record whose field changed from `integer-32` to `double-float` ("incompatible record type") and the old record stayed readable |
| `way-back` | partly | loading the source of the version before runs the old code again with the state of now; the added slot is dropped |

Where this differs from the pages: none in the answers that the page gave. In Guile a class is redefinable only when declared so.

Not tried: CHICKEN, the Guile REPL server, `,reload` of a declarative module and `define-once`.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | top level define assigns existing variable |
| Changed types get new fields | partly | only redefinable GOOPS classes migrate |
| A running loop moves on | partly | a loop calling itself by name moves on |
| Refuses what does not fit | partly | record uid mismatch is an error |
| Way back | partly | load the old source again |
| Meant for production | partly | Guile mentions long-lived systems |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Guile REPL servers | official tool | replaces code, keeps state | A running Guile program can offer a REPL over a socket, on its own thread or polled from its event loop [^1][^2]. | Guile 3.0.12, 2026-12-01 [^8] |
| Guile reload | official tool | replaces code, keeps state | ,reload loads a module again; variables made with define-once are not overwritten [^3][^4]. | Guile 3.0.12, 2026-12-01 [^8] |
| Chez Scheme REPL | official tool | replaces code, keeps state | A second define of a top level variable acts as set! [^9]. | 10.4.1, May 2026 [^11] |
| CHICKEN csi | official tool | replaces code, keeps state | The interpreter loads files into the session with ,l [^12]. | 6.1.0, 2026-11-05 [^13] |

## How it works

- In Guile you connect to a REPL server in the running program, or reload a module [^1][^3].
- define on an existing variable changes its value, and define-once keeps the old one [^5].
- Modules are compiled as declarative by default, so inlined callers may not see one redefined procedure; reloading the module is advised [^4].
- Guile GOOPS classes marked redefinable are updated in place and their instances are migrated lazily [^6][^7].

## Details

- **What is replaced**: One definition in the REPL, or a whole module with ,reload [^3][^4].
- **State**: Guile and Chez: a second top level define assigns the existing variable [^5][^9]. Guile define-once skips a bound variable [^5].
- **Changed types**: GOOPS redefinable classes: shared slot names keep values, new slots are initialised [^7]. Other classes are just rebound [^7]. R6RS records: a generative definition makes a new type each time it is evaluated [^10].
- **Calls and loops in progress**: Not documented in the sources below. Inlined calls in Guile declarative modules may keep the old procedure [^4].
- **Old and new code together**: In Guile an old redefinable class can be garbage collected after its instances and subclasses are updated [^7]. In Chez, import never reloads a library once defined [^9].
- **Unsafe changes**: R6RS: two nongenerative record definitions with the same uid that do not match are a syntax violation or raise an assertion [^10]. A stale inlined call in Guile is not reported [^4].
- **Way back**: Unknown: not documented in the sources below.
- **Production**: The Guile manual says class redefinition is of interest for long-lived systems [^6]. It makes no wider promise.
- **Platforms**: Guile -O1 or -Ono-letrectify turns off the declarative optimisation [^4]. CHICKEN block mode assumes globals are never modified outside the unit [^14].

## Where Scheme (Guile, Chez, CHICKEN) is ahead

- A Guile program can be changed one definition at a time through a REPL, without a new build [^1].
- Guile lets a program customise how instances move to a new class [^15].

## Where nimony is ahead

- nimony redirects all old procs; in Guile declarative modules an inlined caller may silently keep the old code [^4].
- nimony works with native code; CHICKEN block compiled code assumes globals are not redefined [^14].

## Sources

[^1]: [Guile manual, REPL Servers](https://www.gnu.org/software/guile/manual/html_node/REPL-Servers.html), 3.0.11
[^2]: [Guile manual, Cooperative REPL Servers](https://www.gnu.org/software/guile/manual/html_node/Cooperative-REPL-Servers.html), 3.0.11
[^3]: [Guile manual, Module Commands](https://www.gnu.org/software/guile/manual/html_node/Module-Commands.html), 3.0.11
[^4]: [Guile manual, Declarative Modules](https://www.gnu.org/software/guile/manual/html_node/Declarative-Modules.html), 3.0.11
[^5]: [Guile manual, Top Level Variable Definitions](https://www.gnu.org/software/guile/manual/html_node/Top-Level.html), 3.0.11
[^6]: [Guile manual, Redefinable Classes](https://www.gnu.org/software/guile/manual/html_node/Redefinable-Classes.html), 3.0.11
[^7]: [Guile manual, Default Class Redefinition Behavior](https://www.gnu.org/software/guile/manual/html_node/Default-Class-Redefinition-Behavior.html), 3.0.11
[^8]: [GNU FTP listing for Guile](https://ftp.gnu.org/gnu/guile/), 2026-12-01
[^9]: [Chez Scheme User's Guide, Using Chez Scheme](https://cisco.github.io/ChezScheme/csug10.0/use.html), 10.0
[^10]: [R6RS standard libraries, Records](https://www.r6rs.org/final/html/r6rs-lib/r6rs-lib-Z-H-7.html), R6RS
[^11]: [Chez Scheme releases](https://github.com/cisco/ChezScheme/releases), 2026-05
[^12]: [CHICKEN manual, Using the interpreter](https://wiki.call-cc.org/man/5/Using%20the%20interpreter), CHICKEN 5
[^13]: [CHICKEN source code and releases](https://code.call-cc.org/), 2026-11-05
[^14]: [CHICKEN manual, Declarations](https://wiki.call-cc.org/man/5/Declarations), CHICKEN 5
[^15]: [Guile manual, Customizing Class Redefinition](https://www.gnu.org/software/guile/manual/html_node/Customizing-Class-Redefinition.html), 3.0.11

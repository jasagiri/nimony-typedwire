# Hot reload in Groovy

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 a Groovy 6.0.2 program was run on Linux x86-64 on JetBrains Runtime 25.0.5.1 without class redefinition. The classes were compiled with `groovyc`, and the running program loaded scripts that replace methods through `ExpandoMetaClass`, enabled globally at its start. Run it again with `docs/hot-reload/run.sh groovy`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new method ran in the same process; a static counter of the class and one of the program went on, and the old object kept `price` 5. |
| `new-fields` | partly | The old object read the new property once a line added it to the metaclass. Without such a line there is no new property. |
| `loop-moves-on` | no | The running `while` loop went on with the old body. A loop written as a tail call of itself by name, with `trampoline()`, moved to the new body, but there the trampoline calls each round, which does not count. |
| `refuses-misfit` | no | A getter that turns the number `price` into a `String` was accepted. |
| `way-back` | yes | `removeMetaClass` ran the compiled methods again, and the counter went on. |

Not tried: GroovyScriptEngine, Spring Loaded and class redefinition of the JVM. The answers at a glance are those of the run.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | replaced methods; a reloaded script is new |
| Changed types get new fields | partly | only a property added to the metaclass |
| A running loop moves on | no | the running loop keeps the old body |
| Refuses what does not fit | no | a changed property type was accepted |
| Way back | yes | removeMetaClass restores compiled methods |
| Meant for production | unknown | not documented |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| GroovyScriptEngine | language | loads new code, new state | Reloads changed scripts and their dependencies on the next run, with a new script instance each time [^1]. | Described in the current Groovy documentation [^1]. |
| ExpandoMetaClass | language | replaces code, keeps state | Adds or changes methods of a class at run time from code in the program [^2]. | Described in the current Groovy documentation [^2]. |
| Spring Loaded | third party | replaces code, keeps state | A JVM agent that reloads changed class files, including added or removed methods and fields, but not the type hierarchy [^3]. | README names release 1.3.0; it says Spring moved to devtools [^3]. |

## How it works

- A host program runs scripts through GroovyScriptEngine, which picks up changed files at the next run [^1].
- Each run works with a new script instance, so state inside the script does not carry over [^1].
- A program can also change methods at run time through ExpandoMetaClass [^2].

## Details

- **What is replaced**: A script and the scripts it depends on [^1]; with ExpandoMetaClass, single methods and properties [^2]; with Spring Loaded, class files [^3].
- **State**: Each run of a reloaded script has a new instance [^1]. What happens to other state is not documented in the sources below.
- **Changed types**: For Spring Loaded fields can be added, changed or deleted and live instances see the new form of the class [^3]; what a new field holds in them is not documented in the sources below.
- **Calls and loops in progress**: In the documented example a loop calls engine.run each second and sees the new script at a later call [^1]. What a script that is already running does is not documented in the sources below.
- **Old and new code together**: GroovyClassLoader makes a new class for each parsed string and keeps references to the classes it created, so older classes stay referenced [^1]. How long they run is not documented in the sources below.
- **Unsafe changes**: Spring Loaded does not support changes to the class hierarchy [^3]; what it does then is not documented in the sources below.
- **Way back**: unknown: not documented in the sources below
- **Production**: unknown: not documented in the sources below
- **Platforms**: GroovyScriptEngine needs a plain JVM and source files [^1]. Spring Loaded is a Java agent that needs -noverify and does not reload classes from jar files [^3].

## Where Groovy is ahead

- A program can load new source code at run time and run it, without an external build step [^1].
- A program can change the methods of a class from its own code while it runs [^2].
- With Spring Loaded, live instances see the new form of their class [^3].

## Where nimony is ahead

- nimony replaces the code of the whole running program, while GroovyScriptEngine reloads only the scripts run through it [^1].
- nimony refuses a field that has another type, while ExpandoMetaClass accepted a getter of another type in the run above.

## Sources

[^1]: [Groovy documentation, Integrating Groovy into applications](https://groovy-lang.org/integrating.html)
[^2]: [Groovy documentation, Runtime and compile-time metaprogramming](https://groovy-lang.org/metaprogramming.html)
[^3]: [Spring Loaded README](https://github.com/spring-projects/spring-loaded)

# Hot reload in Scala

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 a Scala 3.10.1 program was run on Linux x86-64 on JetBrains Runtime 25.0.5.1 with `-XX:+AllowEnhancedClassRedefinition`; its classes were replaced with `Instrumentation.redefineClasses`. This is the redefinition of the JVM, not one of the tools in the table below. Run it again with `docs/hot-reload/run.sh scala`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new method ran in the same process; a `var` of the replaced object and a counter outside it went on, and the old instance kept `price` 5. |
| `new-fields` | yes | The instance made before had the new field. It held 0, not the 1 of the initializer, which a new instance had. |
| `loop-moves-on` | no | The running `while` loop went on with the old body. A loop written as a tail call of itself with `scala.util.control.TailCalls` moved to the new body, but there the trampoline calls each round, which does not count. |
| `refuses-misfit` | no | A field changed from `Int` to `String` was accepted: the old instance held null, a new one `"five"`. |
| `way-back` | partly | There is no rollback of its own. Redefining with the kept class files of the first version ran the old code, and the counter went on. |

Not tried: sbt-revolver, which restarts the process, and JRebel, which needs a license. The answers at a glance are those of the run.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | JetBrains Runtime; sbt-revolver restarts |
| Changed types get new fields | yes | JetBrains Runtime; the new value is zero |
| A running loop moves on | no | the running loop keeps the old body |
| Refuses what does not fit | no | a changed field type was accepted |
| Way back | partly | redefine with the old class files |
| Meant for production | unknown | not documented |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| sbt-revolver (reStart, ~reStart) | third party | restarts | Runs the application in a forked JVM, kills the old one and starts a new one, on every change with ~reStart [^1]. | Version 0.10.0 in the README [^1]. |
| JRebel with sbt-revolver | third party | replaces code, keeps state | After reStart, ~products recompiles and JRebel loads the classes into the running application [^1]. | sbt-revolver no longer actively supports this [^1]. |

## How it works

- The documented way found here is a fast restart: reStart runs the program in a forked JVM and stops the previous one [^1].
- With ~reStart this happens when sources change [^1].
- sbt-revolver also describes loading classes with JRebel, which it no longer actively supports [^1].
- No source read for this file says how JVM class redefinition behaves with Scala code; the run described above tried it.

## Details

- **What is replaced**: The whole process is restarted [^1].
- **State**: The old JVM is killed, so its globals and heap are gone [^1].
- **Changed types**: A restart keeps no data [^1]. With JRebel the effect on Scala objects is not documented in the sources below.
- **Calls and loops in progress**: Calls and loops end with the old process [^1].
- **Old and new code together**: The old process is killed before the new one runs [^1].
- **Unsafe changes**: A restart does not patch a running program [^1].
- **Way back**: unknown: not documented in the sources below
- **Production**: unknown: not documented in the sources below
- **Platforms**: sbt builds that run the application in a forked JVM [^1].

## Where Scala is ahead

- A restart accepts any kind of code change, since nothing of the old process remains [^1].

## Where nimony is ahead

- nimony keeps globals and heap while the code changes without a special virtual machine, while sbt-revolver kills the old JVM [^1].
- nimony refuses a field that has another type, while JetBrains Runtime accepted it in the run above.
- nimony can let a running loop go on in new code, while a restart ends it [^1].

## Sources

[^1]: [sbt-revolver README](https://github.com/spray/sbt-revolver), 0.10.0

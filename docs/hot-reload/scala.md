# Hot reload in Scala

[All languages](README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | process restarts, state is lost |
| Changed types get new fields | no | no data survives |
| A running loop moves on | no | loop ends with the process |
| Refuses what does not fit | yes | restart cannot corrupt old data |
| Way back | unknown | not documented |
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
- No source read for this file says how JVM class redefinition behaves with Scala code.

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

- nimony keeps globals and heap while the code changes, while sbt-revolver kills the old JVM [^1].
- nimony can let a running loop go on in new code, while a restart ends it [^1].

## Sources

[^1]: [sbt-revolver README](https://github.com/spray/sbt-revolver), 0.10.0

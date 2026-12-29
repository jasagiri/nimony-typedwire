# Hot reload in Crystal

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with Crystal 1.22.3 and watchexec 2.9.1, which rebuilds the program and starts it again when the source is saved. Reproduce it with `docs/hot-reload/run.sh crystal`; the program and the script are in [this directory](./), the output in [`crystal/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | no | A new process ran the new code; its counter started again at 1. |
| `new-fields` | no | The object made before was gone with its process; the new process made its own, with the field. |
| `loop-moves-on` | no | The loop ended with its process; the new process has a new loop. |
| `refuses-misfit` | yes | Nothing is refused, but the program is started again, so the new code never meets the old object. |
| `way-back` | no | Saving the older source started another process; the counter did not return to what it was. |

No difference from the pages below was seen.

Not tested: sentry, the interpreter and ic.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | restart loses memory |
| Changed types get new fields | no | data is rebuilt after restart |
| A running loop moves on | no | the process is restarted |
| Refuses what does not fit | yes | restart cannot mix old data with new code |
| Way back | no | none documented; rebuild older source |
| Meant for production | no | watch-and-restart is for development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| crystal run / crystal build | official tool | restarts | Compiles the program again and you start a new process; the compiler manual lists no watch or reload command [^9]. | Crystal 1.22.3, released 2026-11-13 [^10] |
| watchexec | third party | restarts | A general file watcher that runs a command when files change [^13], which Crystal users use to rebuild and restart [^17]. | CLI v2.9.1, 2026-12-12 [^14] |
| sentry (crystal-china fork) | third party | restarts | Watches files, rebuilds the Crystal application and restarts it, for development [^11]. | last commit seen 2026-02-18 [^12] |
| crystal i (interpreter) | official tool | restarts | An experimental REPL and script runner [^4] with no load or reload command [^5], so changed files need a new session [^3]. | off by default in the Makefile [^6]; the Homebrew formula turns it on [^7] |
| ic | third party | loads new code, new state | A REPL front end for the interpreter whose reset command clears all definitions and variables [^15]. | repository not archived, last push 2026-12-18 [^16] |

## How it works

- Crystal has no documented hot code replacement; forum answers say changes need a recompile [^1][^2].
- The usual practice is a file watcher that rebuilds the program and restarts it, such as watchexec or sentry [^17][^11].
- The new process runs the new build, so memory from the old process is not carried over by these tools [^11][^13].
- The interpreter REPL keeps variables and definitions between input lines [^5], but it cannot reload a file [^3].

## Details

- **What is replaced**: The whole program: watchers rebuild it and restart it [^11]. The REPL takes new input line by line but does not reload files [^5][^3].
- **State**: A restart does not keep globals or heap through these tools [^11][^13]. A REPL session keeps its variables until it ends [^5].
- **Changed types**: Restarted programs build their data again from nothing [^11]. In the REPL, a maintainer said in 2022 that reopening types after use did not work [^3].
- **Calls and loops in progress**: A restart ends the old process, so calls and loops in it do not move to new code [^11]. No way to switch a running loop is documented in the sources below.
- **Old and new code together**: Old and new code are not documented to exist together in one process; the watchers replace the running program by restarting it [^11].
- **Unsafe changes**: Hot replacement does not exist, so there is no check for it [^1][^2]. How sentry behaves when a build fails, beyond an optional sound on Linux, is not documented in the sources below [^11].
- **Way back**: Unknown for a dedicated command; not documented in the sources below. With a watcher you would restore the older source and let it rebuild [^11].
- **Production**: sentry describes itself as a development tool [^11]. The interpreter is experimental and its authors advised compiled mode for most production use [^4].
- **Platforms**: watchexec runs on Linux, macOS and Windows [^13]. The sentry fork was reported in 2024 as tested only on Linux [^17]. Official static Linux packages could not include the interpreter as of 2023 [^8].

## Where Crystal is ahead

- Crystal has an experimental interpreter with a REPL, a script mode and a built-in debugger [^4].

## Where nimony is ahead

- nimony's open, unmerged pull request replaces procs in a running native program while globals and heap stay; Crystal users are told to recompile and restart instead [^1][^2].
- It can give an object global new fields and keep its value, while Crystal's REPL did not support reopening types after use as of 2022 [^3].
- It lets a loop continue in new code under stated conditions; the Crystal tools restart the process [^11].

## Sources

[^1]: [Crystal Forum: Hot code reloading](https://forum.crystal-lang.org/t/hot-code-reloading/1789), 2020-03
[^2]: [Crystal Forum: Hot Code Replacement/Hot Code Reload in Debugging](https://forum.crystal-lang.org/t/hot-code-replacement-hot-code-reload-in-debugging/4711), 2022-06
[^3]: [Crystal Forum: Add GHCI :l feature to Crystal REPL](https://forum.crystal-lang.org/t/add-ghci-l-feature-to-crystal-repl/4885), 2022-08
[^4]: [Crystal blog: Crystal's interpreter](https://crystal-lang.org/2021/12/29/crystal-i/), 2021-12-29
[^5]: [Interpreter REPL source, repl.cr (master)](https://raw.githubusercontent.com/crystal-lang/crystal/master/src/compiler/crystal/interpreter/repl.cr), master, read 2026-12-27
[^6]: [Crystal Makefile (master)](https://raw.githubusercontent.com/crystal-lang/crystal/master/Makefile), master, read 2026-12-27
[^7]: [Homebrew crystal formula](https://raw.githubusercontent.com/Homebrew/homebrew-core/master/Formula/c/crystal.rb), master, read 2026-12-27
[^8]: [Crystal Forum: Shipping the interpreter](https://forum.crystal-lang.org/t/shipping-the-interpreter/4524), 2022-03 to 2023-05
[^9]: [Compiler manual: the crystal command](https://crystal-lang.org/reference/latest/man/crystal/), latest, read 2026-12-27
[^10]: [Crystal releases](https://github.com/crystal-lang/crystal/releases), 1.22.3, 2026-11-13
[^11]: [crystal-china/sentry README](https://github.com/crystal-china/sentry), read 2026-12-27
[^12]: [crystal-china/sentry recent commits](https://api.github.com/repos/crystal-china/sentry/commits?per_page=3), 2026-02-18
[^13]: [watchexec README](https://github.com/watchexec/watchexec), read 2026-12-27
[^14]: [watchexec releases](https://github.com/watchexec/watchexec/releases), CLI v2.9.1, 2026-12-12
[^15]: [I3oris/ic README](https://github.com/I3oris/ic), read 2026-12-27
[^16]: [I3oris/ic repository metadata](https://api.github.com/repos/I3oris/ic), pushed 2026-12-18
[^17]: [Crystal Forum: Auto-recompiling a crystal project as I work](https://forum.crystal-lang.org/t/auto-recompiling-a-crystal-project-as-i-work/6617), 2024-02

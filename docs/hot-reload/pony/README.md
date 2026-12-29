# Hot reload in Pony

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with ponyc 0.78.2. Pony has no way to replace code in a running program, so the script builds while the program runs and then starts it again. Reproduce it with `docs/hot-reload/run.sh pony`; the program and the script are in [this directory](./), the output in [`pony/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | no | Building the new program changed nothing in the running one; the new process counted from 1. |
| `new-fields` | no | The object made before was gone with its process. |
| `loop-moves-on` | no | The running loop kept its old body until its process was ended. |
| `refuses-misfit` | yes | Nothing is refused, but the program is started again, so the new code never meets the old object. |
| `way-back` | no | Building the older source and starting it counted from 1 again. |

Differences from the pages below:

- The page had refusing as unknown because nothing can be loaded. Code arrives only with a new process, which has no old object.

Not tested: loading code through the C FFI, which the Pony sources read do not offer as a way to reload.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | no code replacement |
| Changed types get new fields | no | no code replacement |
| A running loop moves on | no | no code replacement |
| Refuses what does not fit | yes | a restart leaves no old object |
| Way back | no | no code replacement |
| Meant for production | no | no hot reload feature |

## Tools

None was found.

## How it works

- No way to replace code in a running Pony program was found in the official tutorial, FAQ or repository pages searched [^1][^2].
- Hot code loading was requested in the ponyc repository in 2015 and moved to an RFC request in 2016; that request is still open [^3][^4].
- Pony is compiled ahead of time to native code, with no interpreter or virtual machine [^1].
- A code change therefore means building the program again and starting it anew; no documented alternative was found [^1].

## Details

- **What is replaced**: None; code replacement is not implemented as far as the sources show [^4].
- **State**: Not applicable. A new process starts with new state [^1].
- **Changed types**: Not applicable [^4].
- **Calls and loops in progress**: Not applicable [^4].
- **Old and new code together**: Not applicable. The open issue discusses how several loaded versions could coexist, as a design question [^3].
- **Unsafe changes**: Not applicable; no change can be loaded into a running program [^4].
- **Way back**: None. Not documented in the sources below.
- **Production**: Pony applications are used in production, and the language is still before 1.0 [^2]. There is no hot reload to use there.
- **Platforms**: Native builds for Linux, macOS and Windows, among others [^2].

## Where Pony is ahead

- Nothing related to live reload was found [^4].

## Where nimony is ahead

- nimony can replace procs in a running native program while globals and heap stay. Pony has an open request for this and no implementation in the sources [^4].

## Sources

[^1]: [Pony tutorial (full text)](https://tutorial.ponylang.io/llms-full.txt)
[^2]: [ponyc README](https://raw.githubusercontent.com/ponylang/ponyc/main/README.md), main branch; latest release 0.78.2, 2026-11-12
[^3]: [ponyc issue 139: Hot code loading](https://github.com/ponylang/ponyc/issues/139), 2015-04-08, closed 2016-10-22
[^4]: [Pony RFCs issue 58: Hot code loading](https://github.com/ponylang/rfcs/issues/58), opened 2016-10-22, open

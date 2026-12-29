# Hot reload in Unison

[All languages](../README.md) · Group: Functional and logic

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Unison (`ucm`) 2.0.2, without the network. A compiled program was left running while the codebase was changed with `update`. Unison Cloud, which needs an account, was not used. `docs/hot-reload/run.sh unison` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | no | the running program went on with the old code; only a program compiled and started afterwards had the new code, and it counted from 1 |
| `new-fields` | no | the object made before is in the running program, which keeps the old type |
| `loop-moves-on` | no | the running loop kept its body |
| `refuses-misfit` | yes | the new code runs only in programs started afterwards, so it never meets the object of the running one; `update` refused a changed field type alone, because code that uses the field no longer typechecked, and accepted it with that code changed too |
| `way-back` | no | `undo` took the codebase back, but a program started afterwards ran the old code from the beginning: the state is lost |

Where this differs from the pages: a running local program is never changed, so a changed type cannot reach its objects, and going back with `undo` does not keep its state. The loop was tried with a local program only, not with Unison Cloud daemons.

Not tried: Unison Cloud (services and daemons, which need an account), and loading serialized code into a running program with the `Value` and `Code` builtins, which the pages read for this comparison do not describe as a way of updating.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | new code starts; keep data in storage |
| Changed types get new fields | no | new type, new table, copy data |
| A running loop moves on | no | the running loop keeps its body |
| Refuses what does not fit | yes | new code never meets old objects |
| Way back | no | undo exists; the state is lost |
| Meant for production | yes | Unison Cloud |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| update | language | loads new code, new state | Replaces definitions in the codebase and their dependents; it is a source operation, not a change to a running process [^1][^2]. | ucm releases in 2026, trunk build 2026-12-22 [^3]. |
| Unison Cloud services | official tool | loads new code, new state | Each deployment is new immutable code and a stable service name can be assigned to it [^4][^5]. | Cloud library 27.3.1, 2026-07-27 [^6]. |
| Unison Cloud daemons | official tool | restarts | Assigning other code to a daemon replaces the running code [^7]. | Same library; daemons are offered for bring-your-own-cloud use [^8]. |

## How it works

- Definitions are identified by a hash of their content and never change; names point to hashes [^9].
- In Unison Cloud you deploy new code and get a new hash, then point the service name at it [^4][^5].
- Old deployments are not modified, so several versions of a service can exist side by side [^10].
- No page read describes replacing code inside a running local program.

## Details

- **What is replaced**: A definition in the codebase; a whole deployment or daemon hash in the cloud [^4][^9].
- **State**: unknown: keeping memory of a running program across a code change is not documented in the sources below. Data is kept in cloud storage [^11].
- **Changed types**: Old and new types are different types [^9]. Stored data is not converted: the advice is a new table and a copy of the data. The compiler does not stop a type change after data was written [^11].
- **Calls and loops in progress**: unknown: requests in progress when a name moves are not documented in the sources below. Daemons are long running and can be assigned new code [^7][^8].
- **Old and new code together**: Service versions coexist until removed [^10]. A daemon has one assigned hash at a time [^8].
- **Unsafe changes**: In the codebase, dependents that no longer typecheck are given back to you to fix [^1][^2]. Stored data of an older type is your task; the docs warn that mixing versions in one table is hard to repair [^11].
- **Way back**: The cloud site says you can roll back to an earlier version; the steps are not documented in the sources below [^12]. The codebase has undo [^3].
- **Production**: Unison Cloud is offered for production use [^13].
- **Platforms**: ucm builds for macOS, Linux and Windows [^3]. Cloud runs on the vendor service or your own containers [^13].

## Where Unison is ahead

- Old versions of code stay addressable by hash, so several service versions can run side by side [^9][^10].
- Code is sent to other machines together with the missing definitions [^9].

## Where nimony is ahead

- nimony changes code inside a running process and keeps its globals and heap; no page read describes this for Unison [^1][^7].

## Sources

[^1]: [The update command](https://www.unison-lang.org/docs/ucm-commands/update/), no date shown
[^2]: [Updating code](https://www.unison-lang.org/docs/usage-topics/workflow-how-tos/update-code/), no date shown
[^3]: [unisonweb/unison releases](https://github.com/unisonweb/unison/releases), 2026
[^4]: [Unison Cloud core concepts](https://www.unison.cloud/docs/core-concepts/), no date shown
[^5]: [ServiceName documentation](https://api.unison-lang.org/users/unison/projects/cloud/branches/main/definitions/by-name/ServiceName.doc), no date shown
[^6]: [@unison/cloud releases](https://api.unison-lang.org/users/unison/projects/cloud/releases), 27.3.1, 2026-07-27
[^7]: [Cloud.Daemon.deploy documentation](https://api.unison-lang.org/users/unison/projects/cloud/branches/main/definitions/by-name/Cloud.Daemon.deploy.doc), no date shown
[^8]: [Daemon documentation](https://api.unison-lang.org/users/unison/projects/cloud/branches/main/definitions/by-name/Daemon.doc), no date shown
[^9]: [The big idea](https://www.unison-lang.org/docs/the-big-idea/), no date shown
[^10]: [Unison services preview](https://www.unison-lang.org/blog/unison-services-preview/), 2023-04-14
[^11]: [Schema migration FAQs](https://www.unison.cloud/docs/storage-schema-management/), no date shown
[^12]: [Unison Cloud](https://www.unison.cloud/), 2025
[^13]: [Bring your own cloud announcement](https://www.unison-lang.org/blog/cloud-byoc/), 2025-10-01

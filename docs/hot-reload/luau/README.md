# Hot reload in Luau (Roblox)

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with the standalone Luau 0.751 of the official release, not in Roblox. `docs/hot-reload/run.sh luau` does it again, and the program and its versions are in [this directory](./). The standalone runtime cannot watch or read files, so each version is a module file of its own which the running program requires; that stands for the copy that Rewire makes of a ModuleScript.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | When the program put the new module in the place of the old one, the counter it holds went on from 1 to 2 and the object kept `price` 5. The counter kept inside the module started fresh, and a module cannot keep one in `_G`, which is read-only in this runtime. |
| `new-fields` | no | A new object had `discount` 1; the old one read nil. |
| `loop-moves-on` | no | The running loop went on with the old body. A loop that returns a call of the current loop reached the new body, but it is not a tail call here: it ended with a stack overflow after about 20000 rounds. |
| `refuses-misfit` | no | A change of `price` from a number to a table was taken without a word; the old object still had the number. |
| `way-back` | partly | `require` returned the first version again from its cache, with its own count as it was left. The program has to put it back itself. |

Where this differs from the text below: what was seen answers four questions that are "unknown" there, for the standalone runtime. Keeping state is "partly" rather than "no", because data that the program holds outside the module goes on.

Not tried: Roblox itself, so Rewire and restarting servers were not run. Studio needs an account and does not run on this system.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | new module fresh; caller data stays |
| Changed types get new fields | no | old objects get nothing |
| A running loop moves on | no | the running function keeps its old body |
| Refuses what does not fit | no | taken without a check |
| Way back | partly | require the old module again |
| Meant for production | no | reload tool is Studio only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| require and ModuleScript | language | loads new code, new state | A ModuleScript runs once and require returns the same value again, so editing it does not change what was already returned [^1][^2]. | Current Roblox Creator documentation [^1]. |
| Rewire | third party | loads new code, new state | In Studio play mode, clones an edited ModuleScript so require runs it again, and calls your cleanup and load callbacks [^2]. | Tag 0.3.0 dated 2022-06-28 [^3]. |
| Restart servers | official tool | restarts | Restarts outdated game servers after a new version is published [^4]. | Current Roblox Creator documentation [^4]. |

## How it works

- Roblox caches a module once it has run, so a plain require does not pick up an edit [^1][^2].
- Rewire works around this in Studio by cloning the changed ModuleScript and running your callbacks with the clone [^2].
- For published games, old servers keep running until they empty or until the developer restarts them [^4].

## Details

- **What is replaced**: One ModuleScript with Rewire [^2]. A whole server for published updates [^4].
- **State**: With Rewire the new module starts fresh. Your callbacks must clean up and move any state [^2]. A server restart loses the server memory [^4].
- **Changed types**: unknown: not documented in the sources below.
- **Calls and loops in progress**: unknown: not documented in the sources below.
- **Old and new code together**: Yes. Servers on old and new published versions can run for a long time [^4]. Code holding the earlier module value keeps it [^1].
- **Unsafe changes**: unknown: not documented in the sources below.
- **Way back**: unknown: not documented in the sources below.
- **Production**: Rewire reloads in Studio only. On live servers it calls the callback once and does nothing more [^2].
- **Platforms**: Roblox Studio for Rewire [^2].

## Where Luau (Roblox) is ahead

- Roblox can move players to a new version by restarting only outdated servers, with a delay to let them drain [^4].

## Where nimony is ahead

- nimony keeps globals and heap while it swaps code. The documented Roblox ways start a module or a server again [^2][^4].

## Sources

[^1]: [Reuse code (ModuleScripts)](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/module.md), main branch
[^2]: [Rewire README](https://github.com/sayhisam1/Rewire), 0.3.0
[^3]: [Rewire tags](https://github.com/sayhisam1/Rewire/tags), 2022-06-28
[^4]: [Release game updates](https://github.com/Roblox/creator-docs/blob/main/content/en-us/projects/update-games.md), main branch

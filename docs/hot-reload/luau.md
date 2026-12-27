# Hot reload in Luau (Roblox)

[All languages](README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | new module starts fresh |
| Changed types get new fields | unknown | not documented |
| A running loop moves on | unknown | not documented |
| Refuses what does not fit | unknown | not documented |
| Way back | unknown | not documented |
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

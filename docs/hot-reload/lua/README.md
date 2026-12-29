# Hot reload in Lua

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Lua 5.4.8 (conda-forge) and lume 2.3.0. `docs/hot-reload/run.sh lua` does it again, and the program and its versions are in [this directory](./). The changed module is saved over the old file and `lume.hotswap` is called, from inside the running loop.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | A counter outside the file and a global that the file sets with `x = x or 0` went on under the new function, and the object made before kept `price` 5. A `local` set at the top of the file started again, and a function held in a local still answered with the old code. |
| `new-fields` | no | A new object had `discount` 1; the old one read nil. |
| `loop-moves-on` | partly | A plain loop went on with the old body. A loop that ends each round with a tail call to `require("shop").loop_again` ran the new body, over 1000000 rounds. |
| `refuses-misfit` | no | A change of `price` from a number to a table was taken without a word; the old object still had the number. |
| `way-back` | partly | Loading the old file again ran the old function with the count of now. There is no command for it, and nothing keeps the version before. |

Where this differs from the text below: the "partly" for new fields was about the module table, which is merged. An object made before gets nothing. A running loop and a way back are not "unknown".

Not tried: lurker, which needs LOVE, and clearing `package.loaded` by hand.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | data stays; unguarded values start again |
| Changed types get new fields | no | module tables are merged, instances untouched |
| A running loop moves on | partly | only a loop written as a tail call |
| Refuses what does not fit | no | merges without any compatibility check |
| Way back | partly | load the old file again |
| Meant for production | unknown | not stated |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| package.loaded and require | language | loads new code, new state | require returns the cached value in package.loaded, so clearing the entry makes the next require load the module again [^1]. | Described in the reference manual in the Lua repository [^1]. |
| lume.hotswap | third party | replaces code, keeps state | Loads a module again and copies the new values into the old module table, so holders of that table see the new functions [^2]. | Tag 2.3.0 dated 2017-05-06 [^3]. |
| lurker | third party | replaces code, keeps state | Watches the files of a running LOVE game and calls lume.hotswap on changed ones [^4]. | Tag 1.0.1 dated 2014-03-10 [^5]. |

## How it works

- require looks in package.loaded first and returns the stored value [^1].
- lume.hotswap clears that entry, requires the module again, and merges the new table into the old one [^2].
- Functions are values, so only places that read a function from an updated table get the new one [^1][^2].
- lurker polls the project files and hotswaps them from the game update loop [^4].

## Details

- **What is replaced**: A module identified by its require name [^2].
- **State**: Tables keep their identity. New non table values overwrite old fields, and the module code runs again [^2].
- **Changed types**: Fields are merged into the old table. Fields that the new code no longer has stay, because only the new table is walked [^2].
- **Calls and loops in progress**: unknown: not documented in the sources below. The merge changes table slots, not a function that is already running [^2].
- **Old and new code together**: Yes. A local variable or closure that holds an old function still holds it, since only table slots are overwritten [^2].
- **Unsafe changes**: Not refused. On an error hotswap restores the top level global names and returns nil and the message. Table merges already made are not undone [^2].
- **Way back**: unknown: not documented in the sources below.
- **Production**: unknown: the sources below describe a development aid and do not state production use [^2][^4].
- **Platforms**: lume is pure Lua and needs a module loaded through require. lurker is for LOVE projects [^2][^4].

## Where Lua is ahead

- Lua can load new source at run time with load and require, with no build step and on any host that runs Lua [^1].
- lurker keeps the program running and shows an error screen until a syntax error is fixed [^4].

## Where nimony is ahead

- nimony redirects the start of every old proc, so a stored proc pointer reaches the new code. With lume.hotswap a function held in a local keeps the old code [^2].
- nimony refuses changes that would break existing data. lume.hotswap merges without checking [^2].

## Sources

[^1]: [Lua reference manual source (manual.of)](https://github.com/lua/lua/blob/master/manual/manual.of), master branch
[^2]: [lume.lua source (lume.hotswap)](https://github.com/rxi/lume/blob/master/lume.lua), version 2.3.0
[^3]: [lume tags](https://github.com/rxi/lume/tags), 2017-05-06
[^4]: [lurker README](https://github.com/rxi/lurker), master branch
[^5]: [lurker tags](https://github.com/rxi/lurker/tags), 2014-03-10

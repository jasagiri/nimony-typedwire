# Hot reload in Kotlin

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 a Kotlin 2.5.0 program on the desktop JVM was run on Linux x86-64 with Compose Hot Reload 1.3.0 on JetBrains Runtime 21.0.13.1, in explicit mode and without a window. The program has no user interface; its source file was changed and brought in with the `reload` task. Run it again with `docs/hot-reload/run.sh kotlin`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new function ran in the same process; the counter and a top-level value of the replaced file went on, and the old object kept `price` 5. |
| `new-fields` | yes | The object made before had the new property. It held 0, not the 1 of the initializer, which a new object had. |
| `loop-moves-on` | no | The running loop went on with the old body. |
| `refuses-misfit` | no | A property changed from `Int` to `String` was accepted: the old object held null, a new one `"five"`. |
| `way-back` | partly | There is no rollback of its own. Restoring the source and reloading ran the old code, and the counter went on. |

Not tried: a Compose user interface, automatic mode and Android.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | desktop; Android resets remembered values |
| Changed types get new fields | yes | desktop; the new value is zero, not the initializer |
| A running loop moves on | no | the running loop keeps the old body |
| Refuses what does not fit | no | desktop took a type change; Android rejects |
| Way back | partly | restore the source and reload |
| Meant for production | unknown | not documented |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Compose Hot Reload | official tool | replaces code, keeps state | Reloads changed code in a running Compose application on the desktop JVM, and method bodies on Android [^1][^2]. | v1.3.0 is the newest release that is not an alpha; 1.4.0-alpha01 adds experimental Android support (release page shows day and month only) [^3]. |

## How it works

- Compose Hot Reload runs the application on JetBrains Runtime and reloads code when it changes [^1].
- It invalidates the affected Compose code and renders the interface again [^2].
- On the desktop it takes structural changes [^1].
- On Android, which is experimental, only method bodies can change [^1][^3].

## Details

- **What is replaced**: Changed code; desktop takes structural changes, Android method bodies only [^1][^2].
- **State**: The affected Compose code is invalidated and the interface is drawn again [^2]. Global state other than statics is not invalidated, and changes to it can cause exceptions [^2]. ViewModels keep their state [^2]. On Android remembered values are reset and state outside composition survives [^1][^2].
- **Changed types**: On Android, adding or removing fields cannot be hot reloaded and needs a restart [^1][^2]. On desktop structural changes are accepted [^1], but what existing objects hold after a field change is not documented in the sources below.
- **Calls and loops in progress**: unknown: not documented in the sources below
- **Old and new code together**: unknown: not documented in the sources below
- **Unsafe changes**: On Android, added or removed methods or fields and changed signatures or hierarchies need a restart, and added classes are rejected with an error [^1][^2]. Changes to global state can cause exceptions [^2]. Refusal on desktop is not documented in the sources below.
- **Way back**: No way back is documented; reverting the edit is the advice for an Android new class error [^2].
- **Production**: unknown: not documented in the sources below
- **Platforms**: Desktop JVM with JetBrains Runtime; Android with method body changes only [^1][^2].

## Where Kotlin is ahead

- Compose Hot Reload is made for updating a running user interface written with Compose [^1].
- On the desktop it accepts structural changes to the code [^2].

## Where nimony is ahead

- nimony works on native code and needs no special virtual machine, while Compose Hot Reload needs JetBrains Runtime [^1].
- nimony refuses a field that has another type, while Compose Hot Reload accepted it in the run above and left null in the old object.

## Sources

[^1]: [Compose Hot Reload README](https://github.com/JetBrains/compose-hot-reload)
[^2]: [Compose Hot Reload, Known limitations](https://github.com/JetBrains/compose-hot-reload/blob/master/docs/Known_limitations.md)
[^3]: [Compose Hot Reload releases](https://github.com/JetBrains/compose-hot-reload/releases)

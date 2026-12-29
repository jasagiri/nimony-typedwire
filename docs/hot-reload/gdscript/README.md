# Hot reload in GDScript (Godot)

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 `Script.reload(true)` was run on Linux x86-64 in a headless Godot 4.8-stable, the official editor binary: the running program gave its script the source of another version and reloaded it. Script synchronisation from the editor was not run. Run it again with `docs/hot-reload/run.sh gdscript`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new function ran in the same process; a member of the existing object, a static variable of the replaced script and a counter outside it went on. |
| `new-fields` | yes | The object made before had the new member. It held 0, not the 1 of the initializer, which a new object had. |
| `loop-moves-on` | no | A loop that waits for each frame was cancelled with a warning and ran no more. With the loop in a thread instead, the reload ended the process with signal 11. |
| `refuses-misfit` | no | A member changed from `int` to `String` was accepted and held an empty string in the old object. A source that did not parse made `reload` return an error, and calling a function of the old object then failed. |
| `way-back` | partly | There is no command for it. Reloading the first source ran the old code and the counter went on, but `price` was 0 after its two changes of type. |

Not tried: the editor with a running project, and a remote device.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | members and statics kept by name |
| Changed types get new fields | yes | instances get new members, empty values |
| A running loop moves on | no | a waiting loop is cancelled; a thread crashed |
| Refuses what does not fit | no | types silently reset; a parse error breaks the script |
| Way back | partly | reload the old source; reset values stay |
| Meant for production | no | debug builds only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Synchronize Script Changes | official tool | replaces code, keeps state | Script changes saved in the editor are reloaded in the running project [^1]. | Godot 4.8-stable tagged 2026-12-10 [^2]. |
| Script.reload(keep_state) | language | replaces code, keeps state | Compiles the script class again and, with keep_state, carries instance and static values over [^3]. | Read in the Godot master branch [^3]. |

## How it works

- The editor sends changed scripts to the running game when script synchronisation is on [^1].
- The engine compiles the script again and keeps the old values of instance members and static variables [^3][^4].
- Instance members are matched by name. A value is kept if it still fits the new type, otherwise it becomes the empty value of that type [^3].

## Details

- **What is replaced**: A script class, including its inner classes [^3].
- **State**: Objects stay. Member values and static variables with the same name are carried over [^3].
- **Changed types**: Existing instances are resized to the new members. A new member gets an empty value for its type, not the initialiser [^3].
- **Calls and loops in progress**: unknown: not documented in the sources below.
- **Old and new code together**: Lambdas created earlier are redirected to the new function, or cleared if no replacement is found [^3].
- **Unsafe changes**: A parse or analysis error stops the reload and returns an error code. The script is marked invalid before parsing starts [^3]. Without keep_state, reload is refused while instances exist [^3].
- **Way back**: unknown: not documented in the sources below.
- **Production**: A development feature. The bulk reload code is compiled only into debug builds [^3].
- **Platforms**: Debug builds, started from the editor, also on remote devices [^1][^3].

## Where GDScript (Godot) is ahead

- Godot updates every live instance, adding and removing members, and does it from the editor as a file is saved [^1][^3].
- It also works on a remote device, such as a phone [^1].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: a reload when a source file is saved, and new fields for objects behind a `ref`, not with inheritance and not for elements of a `seq`.

## Where nimony is ahead

- nimony refuses a changed type that may have values on the heap. Godot keeps going and resets a member whose value no longer fits its type [^3].
- nimony works on native code. Godot bulk script reload exists only in debug builds [^3].

## Sources

[^1]: [Overview of debugging tools (godot-docs)](https://github.com/godotengine/godot-docs/blob/master/tutorials/scripting/debug/overview_of_debugging_tools.rst), master branch
[^2]: [Godot tags](https://github.com/godotengine/godot/tags), 2026-12-10
[^3]: [gdscript.cpp (reload, reload_members, reload_scripts)](https://github.com/godotengine/godot/blob/master/modules/gdscript/gdscript.cpp), master branch
[^4]: [gdscript_compiler.cpp](https://github.com/godotengine/godot/blob/master/modules/gdscript/gdscript_compiler.cpp), master branch

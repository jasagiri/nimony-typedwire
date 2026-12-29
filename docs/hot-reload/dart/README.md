# Hot reload in Dart

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with the Dart SDK 3.14.5. The test saves the source and calls `reloadSources` of the VM service, which is what hot reload is made of; Flutter itself was not installed. `docs/hot-reload/run.sh dart` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | in the same process the counter that shop.dart starts at 0 went on from 22 to 54 and the one of main.dart from 22 to 54, price 5 |
| `new-fields` | yes | the object made before has the field, with the value of its initializer (7) |
| `loop-moves-on` | no | a running while loop goes on with the old body; a loop that calls itself by name again after an await (again()) does get the new one, but the event loop starts that round, so it does not count |
| `refuses-misfit` | no | the reload is accepted, and then every call that reads the field throws: type 'int' is not a subtype of type 'String' of 'function result' |
| `way-back` | partly | no command: reloading the source of the version before runs the old code, the counter at 107 |

Where this differs from the pages read:

- Nothing in what was run contradicts them. The change of a field type is a case of "accepted but wrong": the reload succeeds, and the error comes when the field is read. The pages name other changes that are refused; the answer "no" in both tables is about the type of a field.

Not tried: Flutter (hot reload, hot restart and the web), and a loop without an await.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | fields and heap kept across reload |
| Changed types get new fields | yes | existing instances get the new fields |
| A running loop moves on | no | running frames keep the old function |
| Refuses what does not fit | no | a changed field type is accepted, then throws |
| Way back | partly | reload the source of the version before |
| Meant for production | no | Debug mode only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Flutter hot reload | official tool | replaces code, keeps state | Sends changed libraries to the running VM and rebuilds widgets while keeping state [^1]. | Flutter 3.50 docs, updated 2026-11-20 [^1] |
| Flutter hot restart | official tool | loads new code, new state | Reloads the code and restarts the app, losing state [^1]. | Flutter 3.50 docs [^1] |
| Dart VM service reloadSources | language | replaces code, keeps state | Reloads the isolates of one isolate group through the VM service protocol [^4]. | on the SDK main branch [^4] |
| Flutter web hot reload | official tool | replaces code, keeps state | Hot reload for web targets, on by default since Flutter 3.35 [^5]. | Flutter 3.50 docs [^5] |

## How it works

- Flutter recompiles the changed libraries, sends them to the VM, and then rebuilds the widget tree [^1].
- The VM does not reset instance, class or library fields, and main and initState do not run again [^1][^2].
- A changed method is a new object, and a frame or closure that already refers to the old one keeps using it [^2].
- A rejected reload is atomic and the program continues as before [^2].
- Hot restart is the fallback for changes that hot reload cannot apply [^1].

## Details

- **What is replaced**: Libraries are sent; methods are replaced [^1][^2].
- **State**: Fields and heap are kept. Global and static initializers do not run again, but a static field not yet accessed takes the new initializer [^1][^2].
- **Changed types**: The VM allocates new instances, matches fields by name, drops removed fields and initializes new ones lazily. A renamed field looks like a removal plus an addition [^2][^3].
- **Calls and loops in progress**: A running frame finishes with its old function, and closures keep the function captured at creation. Endless loops are not documented separately [^2].
- **Old and new code together**: Old and new methods coexist while a closure or frame refers to the old one [^2].
- **Unsafe changes**: Some changes are refused atomically, such as an enum to class conversion or a changed number of type parameters; compile errors reject the reload. The design notes list some cases that are accepted but behave wrongly [^1][^2].
- **Way back**: A failed reload restores the previous classes and libraries; no command to go back to an earlier version is documented [^2][^3].
- **Production**: Development only: hot reload works in debug mode [^6].
- **Platforms**: Flutter debug builds, including web since 3.35 [^5][^6].

## Where Dart is ahead

- Existing instances on the heap gain new fields, a change that nimony refuses for types that may have heap values [^2][^3].
- It is part of the official toolchain and works on mobile, desktop and web debug targets [^1][^5].
- Class changes need no special code in the program [^1].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: new fields for objects behind a `ref`, not with inheritance and not for elements of a `seq`.

## Where nimony is ahead

- nimony reloads native code with no VM in the program; Flutter hot reload is limited to debug mode [^6].
- nimony lets a loop go on in the new version at its next round; in Dart a running frame finishes with its old function [^2].

## Sources

[^1]: [Flutter: hot reload](https://docs.flutter.dev/tools/hot-reload), 3.50, 2026-11-20
[^2]: [Dart VM hot reload design notes](https://github.com/dart-lang/sdk/blob/main/runtime/docs/hot-reload.md)
[^3]: [Dart VM source: isolate_reload.cc](https://raw.githubusercontent.com/dart-lang/sdk/main/runtime/vm/isolate_reload.cc), main
[^4]: [Dart VM service protocol](https://raw.githubusercontent.com/dart-lang/sdk/main/runtime/vm/service/service.md), main
[^5]: [Flutter: building for web](https://docs.flutter.dev/platform-integration/web/building), 3.50, 2026-11-20
[^6]: [Flutter: build modes](https://docs.flutter.dev/testing/build-modes), 3.50, 2026-05-05

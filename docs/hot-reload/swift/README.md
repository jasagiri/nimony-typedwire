# Hot reload in Swift

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 the dynamic replacement of the language (`@_dynamicReplacement`) was run on Linux x86-64 with Swift 6.4.4: each new version was compiled to a library and loaded into the running program with `dlopen`. InjectionNext and InjectionIII need Apple platforms and were not run. Run it again with `docs/hot-reload/run.sh swift`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new function ran in the same process; a counter declared in the replaced file and one of the program went on, and the object kept its value. |
| `new-fields` | no | The patch did not compile: `extensions must not contain stored properties`. |
| `loop-moves-on` | no | The running loop went on with the old body. A loop written as a call of itself, compiled with `-O` and run on a 64 KB stack, ended the process with a stack overflow (exit code 139). |
| `refuses-misfit` | partly | A patch cannot change a stored property. A patch that declares `price` as a `String` compiled and loaded without a message, and the program went on with the old value. |
| `way-back` | partly | There is no command for it. A further replacement with the old body ran the old code, and the counter went on. |

The function and the loop are declared `dynamic`. Not tried: HotReloadKit and Xcode Previews.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | objects stay; injected statics depend on settings |
| Changed types get new fields | no | stored properties cannot change |
| A running loop moves on | no | the running loop keeps the old body |
| Refuses what does not fit | partly | replacement ignores it; injection may crash |
| Way back | partly | load a replacement with the old body |
| Meant for production | no | debug builds only |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| InjectionNext | third party | replaces code, keeps state | Recompiles an edited file into a library, loads it into the running app and redirects function bodies [^1]. | 2.0.1, 2026-06-08 [^6]; pre-releases later in 2026 |
| InjectionIII | third party | replaces code, keeps state | The older injection app; same approach, used with the Inject package for SwiftUI and UIKit [^2][^4]. | 5.2.1RC5, 2026-06-14 [^7] |
| Dynamic replacement (@_dynamicReplacement) | language | replaces code, keeps state | An underscored attribute that replaces a dynamic function when the program starts or a library loads [^5]. | Underscored, not a stable public feature [^5] |
| HotReloadKit | third party | replaces code, keeps state | Uses dynamic replacement for some method bodies and rebuilds and relaunches for other edits [^8]. | No release date shown [^8] |
| Xcode Previews | official tool | loads new code, new state | Recompiles what is needed and reruns the preview, not the running app [^9]; a 2023 analysis found it used dynamic replacement in a separate preview process [^12]. | Xcode 27 release notes list preview changes [^11] |

## How it works

- InjectionIII recompiles the edited file into a dynamic library and loads it into the app [^2].
- Calls are rebound by interposing and class vtables are updated [^2].
- Debug builds need the linker flag -interposable, otherwise only methods of non-final classes are injected [^1][^2].
- A SwiftUI view needs a hook so that it redraws after injection [^2].

## Details

- **What is replaced**: Function and method bodies of the edited file [^1][^2].
- **State**: Objects stay in the running app. An option of InjectionIII chooses whether static and top-level variables keep values; its default is not stated [^3].
- **Changed types**: Adding, removing, renaming or reordering stored properties is not supported [^1][^2]. An older README says it is likely to crash [^3].
- **Calls and loops in progress**: Changes show when the code runs again [^2]. Calls in progress and endless loops are not documented in the sources below.
- **Old and new code together**: Callers are redirected to the newest code [^2]. A third-party tool states that loaded images cannot be unloaded, so it rebuilds cleanly every 50 generations [^8].
- **Unsafe changes**: Stored property and vtable layout changes are unsupported [^1][^2]. A change of the concrete type of a SwiftUI body may crash [^2].
- **Way back**: unknown: not documented in the sources below.
- **Production**: Development only; the hooks do nothing in release builds [^2][^4].
- **Platforms**: iOS simulator, devices with extra setup, and macOS with sandbox and library validation turned off [^1][^2].

## Where Swift is ahead

- It works inside iOS apps on the simulator and on devices [^1][^2].
- Injection runs on save, and SwiftUI views can redraw themselves through a hook [^2].
- Xcode Previews shows a view while you edit, without running the whole app [^9].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: a reload when a source file is saved.

## Where nimony is ahead

- nimony can add fields to a global of an object type and keep its value. Injection does not support stored property changes [^1][^2].
- nimony refuses unfitting changes before applying them; the injection tools document unsupported edits and crash risks instead [^2][^3].
- A nimony loop can continue in new code at its next round. The injection tools document no such step [^2].
- nimony runs on Linux x86-64 and macOS arm64, while the injection tools target Apple platforms [^1][^2].
- nimony needs no `dynamic` marks and no library written for each change, as the dynamic replacement run above did.

## Sources

[^1]: [InjectionNext README](https://raw.githubusercontent.com/johnno1962/InjectionNext/main/README.md), no date shown
[^2]: [InjectionIII README](https://raw.githubusercontent.com/johnno1962/InjectionIII/main/README.md), 2026-05-25
[^3]: [InjectionIII older README (OLDME.md)](https://raw.githubusercontent.com/johnno1962/InjectionIII/main/OLDME.md), 2023-06-07
[^4]: [Inject package](https://github.com/krzysztofzablocki/Inject), no date shown
[^5]: [Swift: Underscored attributes](https://github.com/swiftlang/swift/blob/main/docs/ReferenceGuides/UnderscoredAttributes.md), main branch
[^6]: [InjectionNext latest release](https://github.com/johnno1962/InjectionNext/releases/latest), 2.0.1, 2026-06-08
[^7]: [InjectionIII releases](https://github.com/johnno1962/InjectionIII/releases), 5.2.1RC5, 2026-06-14
[^8]: [hot-reload-kit](https://github.com/kitlangton/hot-reload-kit), no date shown
[^9]: [WWDC23: Build programmatic UI with Xcode Previews](https://developer.apple.com/videos/play/wwdc2023/10252/), 2023
[^11]: [Xcode 27 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes), Xcode 27
[^12]: [How SwiftUI Preview Works](https://fatbobman.com/en/posts/how-swiftui-preview-works), 2023-05-23

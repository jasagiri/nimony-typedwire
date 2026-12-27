# Hot reload in Swift

[All languages](README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | objects stay; statics depend on settings |
| Changed types get new fields | no | stored properties cannot change |
| A running loop moves on | unknown | running functions not documented |
| Refuses what does not fit | no | bad layout edits may crash |
| Way back | unknown | no revert found |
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

## Where nimony is ahead

- nimony can add fields to a global of an object type and keep its value. Injection does not support stored property changes [^1][^2].
- nimony refuses unfitting changes before applying them; the injection tools document unsupported edits and crash risks instead [^2][^3].
- A nimony loop can continue in new code at its next round. The injection tools document no such step [^2].
- nimony runs on Linux x86-64 and macOS arm64, while the injection tools target Apple platforms [^1][^2].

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

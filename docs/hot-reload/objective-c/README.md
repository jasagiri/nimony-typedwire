# Hot reload in Objective-C

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 the method replacement of the runtime was run on Linux x86-64 with GCC 14.2.0 and its GNU libobjc, not with the Apple runtime that the sources below describe. Each new version was a library loaded with `dlopen`, and `class_replaceMethod` put its implementations into the running classes. Run it again with `docs/hot-reload/run.sh objective-c`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | The new method ran in the same process; a counter and a value in the existing objects stayed. A static variable of the replaced file started again, because each new library has its own. |
| `new-fields` | no | `class_addIvar` on the registered class returned NO. |
| `loop-moves-on` | partly | The running `for` loop went on with the old body. A loop written as a message to itself in tail position, compiled to a jump with `-O2`, moved to the new body and did not fill its stack. |
| `refuses-misfit` | no | A method whose return type changed from `int` to `char *` was accepted without an error, and read the old number 5 as a pointer. |
| `way-back` | partly | Setting the pointers that `class_replaceMethod` had returned ran the old code again; the program has to keep them. |

Not tried: the Apple runtime, InjectionIII, InjectionNext and NSBundle.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | objects stay; statics of a new library restart |
| Changed types get new fields | no | no new ivars on registered classes |
| A running loop moves on | partly | only as a tail message to itself |
| Refuses what does not fit | no | type mismatch is not checked |
| Way back | partly | old IMP returned; caller saves it |
| Meant for production | unknown | not stated for the runtime API |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Runtime method replacement | language | replaces code, keeps state | class_replaceMethod and method_setImplementation swap the implementation of a method in a running process [^1][^2]. | Current Apple reference, 2026 [^1] |
| InjectionIII / InjectionNext | third party | replaces code, keeps state | Recompile an edited file, load it, and redirect methods and functions [^6][^7]. | InjectionIII 5.2.1RC5, 2026-06-14; InjectionNext 2.0.1, 2026-06-08 [^9][^10] |
| NSBundle loading and unload | language | loads new code, new state | Loads code bundles; Apple pages conflict on whether Objective-C classes can be unloaded [^11][^12]. | Current reference and an archived 2013 guide [^11][^12] |

## How it works

- Each message is resolved when it is sent, from the class of the receiver [^4].
- Replacing a method implementation therefore changes what later messages run; the call returns the old implementation [^1][^2].
- Injection tools compile the edited file into a library, load it and swap implementations [^6].

## Details

- **What is replaced**: One method implementation [^1][^2]. Injection tools work on the functions and methods of an edited file [^6].
- **State**: Objects stay, since only the implementation changes [^1]. For injection tools, an option chooses whether static variables keep their values; its default is not stated [^8].
- **Changed types**: Instance variables cannot be added to a registered class [^3]. Categories cannot add them either [^13]. Injection tools do not support stored property changes [^6][^7].
- **Calls and loops in progress**: Later messages use the new implementation [^4]. A function pointer taken earlier bypasses message lookup [^4]. Calls in progress and endless loops are not documented in the sources below.
- **Old and new code together**: The old implementation pointer stays usable after replacement, since the runtime returns it [^1][^2]. Lifetime of injected libraries is not documented.
- **Unsafe changes**: class_replaceMethod ignores the new type string when the method exists, so a mismatch is not refused [^1]. Injection: an older README says property changes likely crash [^8].
- **Way back**: The old implementation is returned and can be set again. No documented revert procedure [^1][^2].
- **Production**: The runtime API page does not say. Injection tools are for debug builds [^6][^7].
- **Platforms**: Apple platforms; injection on iOS simulator, devices with setup, and macOS [^6][^7].

## Where Objective-C is ahead

- Replacing one method is a built-in runtime call that needs no rebuild tool, and it returns the old implementation [^1][^2].
- New classes and categories can be loaded at runtime [^5].

## Where nimony is ahead

- nimony can add fields to a global of an object type and keep its value. A registered Objective-C class cannot get new instance variables [^3].
- nimony refuses changes that do not fit. class_replaceMethod does not check the new type string [^1].
- nimony runs on Linux x86-64 and macOS arm64, while the injection tools target Apple platforms [^6][^7].

## Sources

[^1]: [class_replaceMethod](https://developer.apple.com/documentation/objectivec/class_replacemethod%28_:_:_:_:%29), read 2026-12-27
[^2]: [method_setImplementation](https://developer.apple.com/documentation/objectivec/method_setimplementation%28_:_:%29), read 2026-12-27
[^3]: [class_addIvar](https://developer.apple.com/documentation/objectivec/class_addivar%28_:_:_:_:_:%29), read 2026-12-27
[^4]: [Objective-C Runtime Guide: Messaging](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/ObjCRuntimeGuide/Articles/ocrtHowMessagingWorks.html), 2009-10-19, archived
[^5]: [Objective-C Runtime Guide: Dynamic Method Resolution](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/ObjCRuntimeGuide/Articles/ocrtDynamicResolution.html), 2009-10-19, archived
[^6]: [InjectionIII README](https://raw.githubusercontent.com/johnno1962/InjectionIII/main/README.md), 2026-05-25
[^7]: [InjectionNext README](https://raw.githubusercontent.com/johnno1962/InjectionNext/main/README.md), no date shown
[^8]: [InjectionIII older README (OLDME.md)](https://raw.githubusercontent.com/johnno1962/InjectionIII/main/OLDME.md), 2023-06-07
[^9]: [InjectionIII releases](https://github.com/johnno1962/InjectionIII/releases), 5.2.1RC5, 2026-06-14
[^10]: [InjectionNext latest release](https://github.com/johnno1962/InjectionNext/releases/latest), 2.0.1, 2026-06-08
[^11]: [Bundle.unload()](https://developer.apple.com/documentation/foundation/bundle/unload%28%29), read 2026-12-27
[^12]: [Code Loading Programming Topics: About loadable bundles](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/LoadingCode/Concepts/AboutLoadableBundles.html), 2013-12-16, archived
[^13]: [Customizing Existing Classes](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/ProgrammingWithObjectiveC/CustomizingExistingClasses/CustomizingExistingClasses.html), 2014-09-17, archived

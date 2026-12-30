# Hot reload: nimony and other languages

English | [日本語](README.ja.md)

What happens to a running program when its code is replaced, in nimony and in other languages. There is one directory for each language. Its page has its tools, how they work, where it is ahead of nimony and where it is not, and the sources.

nimony's live reload is [proposed](https://github.com/nim-lang/nimony/pull/3651) and not merged. It is part of the comparison because typedwire builds on it to [change the types of a running program](../../README.md#hand-the-state-of-a-running-program-to-its-next-version).

## How to read the tables

| Question | "yes" means |
|---|---|
| Keeps the state | variables and objects of the running program are still there afterwards |
| Changed types get new fields | values that exist when a type changes get the new fields without code written for it |
| A running loop moves on | a loop that never returns goes on in the new code |
| Refuses what does not fit | a change that would break existing data is refused before it does harm, or cannot meet such data at all |
| Way back | there is a command or call made for returning to the version before, and the state stays. "partly": only by loading the old source again |
| Meant for production | the makers describe it for programs in production |

- "unknown" means that the pages we read do not say, and that we did not test it. It does not mean "no".
- An answer is about the way that keeps the most state, where a language has several.
- Restarting is safe and simple, so a "no" in the first column is not always a drawback.
- The table for nimony has two lines: what the pull request does, and what it would do with the [planned changes](nimony/README.md#planned-changes), which are on branches.
- nimony is as of 2026-12-30, the other languages are as of 2026-12-27. We ran 62 of the 71 other languages: the page of each says under "Checked by running" what we saw, and its directory has the programs and the result. [TESTS.md](TESTS.md) says how to repeat it and where the line between the answers is.
- The other 9 are from documentation and source code only, and their pages say why: ABAP, APL, Beef, COBOL (CICS), IEC 61131-3, Jai, MATLAB, Mojo and PL/SQL.
- Where the documentation describes a way that we could not run, such as a debugger that needs an IDE, the table can differ from the result of the test. The page then says so. "Meant for production" is always from the documentation.
- If something is wrong, please open an issue.

<!-- made by summary.nim -->
## nimony

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [nimony](nimony/README.md) | **yes**: globals, heap and threads stay | partly: globals do; types with values on the heap are refused | partly: when the code before the loop stays the same | **yes**: with the reason; it cannot see addresses the program hides | partly: reload the source of the version before | no: a proposal that is not merged |
| [nimony with the planned changes](nimony/README.md) | **yes**: globals, heap and threads stay | partly: also behind a `ref` and in a `seq` of a global, with conditions | partly: when the code before the loop stays the same | **yes**: with the reason; it cannot see addresses the program hides | **yes**: `nifexec revert`; the state stays | no: a proposal that is not merged |

## The other 71 languages in numbers

| Question | yes | partly | no | unknown |
|---|---|---|---|---|
| Keeps the state | 48 | 16 | 7 | 0 |
| Changed types get new fields | 10 | 12 | 49 | 0 |
| A running loop moves on | 0 | 21 | 48 | 2 |
| Refuses what does not fit | 11 | 15 | 44 | 1 |
| Way back | 8 | 51 | 6 | 6 |
| Meant for production | 7 | 11 | 31 | 22 |

## What other languages have, and nimony's answer

What the pages of the languages name as their lead (as of 2026-12-27), and what nimony has for it as of 2026-12-30. "with a planned change" means that there is a branch for it; it is not published, and it is not decided which of these changes will come ([list](nimony/README.md#planned-changes)). A language whose tools are released is ahead of a proposal by that alone; the tables leave this out.

### There is a solution

| What it is | State | How | Languages |
|---|---|---|---|
| Choose when the new version is applied | in the pull request | The program calls `maybeHotCodeReload`, and `nifexec reload --at-call` waits for that | [C++](cpp/README.md), [Erlang](erlang/README.md), [Haskell](haskell/README.md), [Nim 2](nim-2/README.md) |
| Clean up before a new version comes | in the pull request | `hotCodeReloadPending` says whether one waits | [Ada](ada/README.md), [Clojure and ClojureScript](clojure/README.md), [Jai](jai/README.md), [JavaScript](javascript/README.md), [Nim 2](nim-2/README.md), [Rust](rust/README.md) |
| Add and remove overrides of methods, for existing objects too | in the pull request | An override is found through the tables of the classes, which are changed too | [Beef](beef/README.md), [C#](c-sharp/README.md), [Groovy](groovy/README.md), [Ruby](ruby/README.md), [Visual Basic](visual-basic/README.md) |
| Add types, procs, closures and suspended calls | in the pull request | The new code is loaded beside the old one | [C#](c-sharp/README.md), [Groovy](groovy/README.md), [Objective-C](objective-c/README.md), [Visual Basic](visual-basic/README.md) |
| Hand the state to the new version, or keep the values one chooses | in the pull request | Globals and the heap stay | [Elm](elm/README.md), [JavaScript](javascript/README.md), [Racket](racket/README.md), [TypeScript](typescript/README.md) |
| A change that fails leaves the program as it was | in the pull request | The reload is refused with the reason | [GLSL / HLSL shaders](glsl-hlsl/README.md), [Java](java/README.md), [Lua](lua/README.md), [OCaml](ocaml/README.md), [R](r/README.md) |
| Follow the dependencies and compile only what changed | in the pull request | The whole program is linked again | [Clojure and ClojureScript](clojure/README.md), [Common Lisp](common-lisp/README.md) |
| Replace optimized and inlined code | in the pull request | Every caller of the changed code is replaced with it | [C++](cpp/README.md), [Self](self/README.md) |
| A running loop and old closures get the new code | in the pull request | For a loop, if the code before it stays the same | [Haxe](haxe/README.md), [Rust](rust/README.md) |
| Remove definitions | in the pull request | New code cannot call what is gone from the source | [Emacs Lisp](emacs-lisp/README.md), [Julia](julia/README.md) |
| Reload with one command, also on another machine of the same system | in the pull request | `nifexec reload`, after the files of the build are copied | [GDScript](gdscript/README.md), [LFE](lfe/README.md), [Odin](odin/README.md), [Prolog](prolog/README.md), [Unison](unison/README.md) |
| Go back to the version before | with a planned change | `nifexec revert`, without the old source and without a build | [C](c/README.md), [C++](cpp/README.md), [Erlang](erlang/README.md), [Forth](forth/README.md), [Go](go/README.md), [Objective-C](objective-c/README.md), [PL/SQL](pl-sql/README.md) |
| A version that stays only when it is confirmed | with a planned change | `nifexec reload --provisional` | [Elixir](elixir/README.md) |
| Take a change that cannot be applied by a restart | with a planned change | `nifexec run --restart`; the state is lost then | [Delphi / Object Pascal](delphi-object-pascal/README.md), [Elm](elm/README.md), [Go](go/README.md), [Luau](luau/README.md), [Odin](odin/README.md), [PHP](php/README.md), [Scala](scala/README.md) |
| Reload when a file is saved | with a planned change | `nifexec run --watch` | [GDScript](gdscript/README.md), [Julia](julia/README.md), [MATLAB](matlab/README.md), [Prolog](prolog/README.md), [Ruby](ruby/README.md), [Swift](swift/README.md), [V](v/README.md) |
| New fields for objects on the heap | with a planned change | Objects behind a `ref` and the elements of a `seq` of a global; the new fields are zeroed, and there are conditions | [APL](apl/README.md), [C#](c-sharp/README.md), [Dart](dart/README.md), [GDScript](gdscript/README.md), [Groovy](groovy/README.md), [Haxe](haxe/README.md), [IEC 61131-3](iec-61131-3/README.md), [Java](java/README.md), [Kotlin](kotlin/README.md), [MATLAB](matlab/README.md), [Smalltalk](smalltalk/README.md), [Visual Basic](visual-basic/README.md) |
| Remove fields of a global | with a planned change | `nifexec reload --drop-fields`; what the field owned is not freed | [GDScript](gdscript/README.md), [IEC 61131-3](iec-61131-3/README.md), [MATLAB](matlab/README.md) |
| Tell the program that its code was replaced | with a planned change | `reloaded` of `std/livereload` | [Clojure and ClojureScript](clojure/README.md), [JavaScript](javascript/README.md), [Nim 2](nim-2/README.md), [Rust](rust/README.md), [Swift](swift/README.md) |
| Windows x86-64 | with a planned change | Its tests pass on Windows 11, without those that need libraries, signals or a C compiler | [Ada](ada/README.md), [C#](c-sharp/README.md), [C++](cpp/README.md), [Fortran](fortran/README.md), [Jai](jai/README.md), [Nim 2](nim-2/README.md), [Odin](odin/README.md), [V](v/README.md) |
| Linux arm64 | with a planned change | There is a branch; its tests are still to be confirmed | [Delphi / Object Pascal](delphi-object-pascal/README.md), [Nim 2](nim-2/README.md) |
| Convert existing values to any other shape | written in the program | The new type gets a name of its own, and code of the new version moves the values. typedwire does this between versions of a type | [APL](apl/README.md), [C++](cpp/README.md), [Common Lisp](common-lisp/README.md), [Elixir](elixir/README.md), [Erlang](erlang/README.md), [IEC 61131-3](iec-61131-3/README.md), [Julia](julia/README.md), [Scheme](scheme/README.md) |

### Not possible

| What it is | Why | Languages |
|---|---|---|
| Change one definition at a prompt, or load source without a build | This takes a compiler or an interpreter inside of the running program | [Bash](bash/README.md), [Clojure and ClojureScript](clojure/README.md), [Common Lisp](common-lisp/README.md), [Crystal](crystal/README.md), [Emacs Lisp](emacs-lisp/README.md), [F#](f-sharp/README.md), [Forth](forth/README.md), [Fortran](fortran/README.md), [Groovy](groovy/README.md), [Julia](julia/README.md), [LFE](lfe/README.md), [Lua](lua/README.md), [Mojo](mojo/README.md), [Objective-C](objective-c/README.md), [Perl](perl/README.md), [PowerShell](powershell/README.md), [Python](python/README.md), [R](r/README.md), [Scheme](scheme/README.md), [SuperCollider](supercollider/README.md), [Tcl](tcl/README.md) |
| Move a stopped call into new code, or run it again | The new machine code has no place that belongs to the middle of the old one, and what the call has done cannot be undone | [APL](apl/README.md), [C#](c-sharp/README.md), [Java](java/README.md), [Rust](rust/README.md), [Smalltalk](smalltalk/README.md), [Visual Basic](visual-basic/README.md) |
| Each user, session, process or query chooses its version | All callers of an old proc get the new one at once. Only calls in progress finish in the old code | [COBOL](cobol-cics/README.md), [Elixir](elixir/README.md), [Erlang](erlang/README.md), [Gleam](gleam/README.md), [Haskell](haskell/README.md), [LFE](lfe/README.md), [PL/SQL](pl-sql/README.md), [Prolog](prolog/README.md), [Unison](unison/README.md), [WebAssembly](webassembly/README.md) |
| Upgrade many machines or servers in order | This is the work of a deployment tool, `nifexec` handles one program | [ABAP](abap/README.md), [Erlang](erlang/README.md), [Luau](luau/README.md), [PHP](php/README.md), [Unison](unison/README.md), [WebAssembly](webassembly/README.md) |
| Use the memory of old code again | Decided against: an address of old code can be where no search finds it, such as in a pipe. When we tried it, another proc ran in its place. Without it a program reaches the limit and the reload is refused | [Emacs Lisp](emacs-lisp/README.md), [Forth](forth/README.md), [Haskell](haskell/README.md), [PL/SQL](pl-sql/README.md), [Zig](zig/README.md) |
| Go on in the version before after a crash | The thread that crashed is in the middle of a call and has nothing to go on with | [Zig](zig/README.md) |
| Accept any change of a type under the same name | Decided against: what cannot be shown to be safe is refused. The way is a new name, see above | [Common Lisp](common-lisp/README.md), [Dart](dart/README.md), [Kotlin](kotlin/README.md), [Python](python/README.md) |
| Keep the value of a field that is renamed | It looks the same as one field that is gone and another one that is new | [Haxe](haxe/README.md) |
| Change what a class inherits from, or the methods of a single object | An object points to the method table that its class had when it was made | [MATLAB](matlab/README.md), [Self](self/README.md), [Tcl](tcl/README.md) |
| Programs that write and compile their own code while they run | This is another feature than a reload | [D](d/README.md), [Groovy](groovy/README.md) |
| Redraw a user interface, preview it, or fade sounds | This belongs to the library for the interface or the sound. It can use what is above | [C++](cpp/README.md), [Delphi / Object Pascal](delphi-object-pascal/README.md), [F#](f-sharp/README.md), [JavaScript](javascript/README.md), [Kotlin](kotlin/README.md), [ReScript](rescript/README.md), [SuperCollider](supercollider/README.md), [Swift](swift/README.md), [TypeScript](typescript/README.md) |
| Versions of shared data, tables or the source | This belongs to the database, to the server or to version control | [ABAP](abap/README.md), [PL/SQL](pl-sql/README.md), [Smalltalk](smalltalk/README.md) |
| A sandbox, bytecode or a driver that compiles | Another way to run programs than native code | [GLSL / HLSL shaders](glsl-hlsl/README.md), [OCaml](ocaml/README.md), [WebAssembly](webassembly/README.md) |

### Not examined yet

| What it is | What we know | Languages |
|---|---|---|
| New methods for a class that exists | It seems possible with room left free in the method tables; that is a change of the compiler, and not tried | [Beef](beef/README.md), [C#](c-sharp/README.md), [Groovy](groovy/README.md), [Objective-C](objective-c/README.md), [Ruby](ruby/README.md), [Visual Basic](visual-basic/README.md) |
| Debug information for replaced code | Not examined closely. On Linux no debugger can be attached beside `nifexec` | [Beef](beef/README.md), [C#](c-sharp/README.md), [Smalltalk](smalltalk/README.md), [Visual Basic](visual-basic/README.md) |
| Patch a program that was started without `nifexec` | Perhaps on Linux; not tried | [C](c/README.md) |
| Change a type freely while no value of it exists | One has to show that there is none; not examined whether that can be done | [Beef](beef/README.md) |
| The default value of the type for a new field | Today it starts at the constant initial value of the variable, or zeroed; a change of the compiler, not tried | [Haxe](haxe/README.md) |
| Show the reason of a refusal inside of the program | Not tried; `nifexec reload` prints it | [Lua](lua/README.md) |
| Ask whether a certain module changed | Not tried | [Nim 2](nim-2/README.md) |
| Protect a proc from being replaced | Not tried | [Bash](bash/README.md) |
| A command that starts with fresh state | Not tried; today one starts `nifexec run` again | [Odin](odin/README.md) |
| Phones, browsers, game consoles and other systems | Not examined | [C#](c-sharp/README.md), [C++](cpp/README.md), [Dart](dart/README.md), [Delphi / Object Pascal](delphi-object-pascal/README.md), [GDScript](gdscript/README.md), [Java](java/README.md), [JavaScript](javascript/README.md), [Nim 2](nim-2/README.md), [PureScript](purescript/README.md), [Rust](rust/README.md), [Swift](swift/README.md) |

## Native

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [Ada](ada/README.md) | partly: host state stays; plug-in initializes again | no: old objects keep their layout | no: stays old; unloading it crashed the process | no: a changed field type was accepted | partly: load the first library again | unknown: plug-ins aim at availability; reload is example |
| [Beef](beef/README.md) | **yes**: process keeps running; code patched in place | no: layout change refused while old instances live | no: running method stays in old code | **yes**: unfit layout change is a compile error | unknown: no dedicated way documented | no: documented as an IDE development feature |
| [C](c/README.md) | **yes**: patches leave data in place | partly: author writes shadow data or conversion code | no: a function staying on a stack blocks | no: a changed type is applied; kpatch refuses some | **yes**: patches can be disabled or undone | **yes**: live patching is used for security fixes |
| [C++](cpp/README.md) | partly: part of a static struct starts again | partly: user migration hooks or engine reinstancing | no: a running function must be entered again | no: a changed type is applied; Visual Studio refuses | partly: old source again; RuntimeCompiledCPlusPlus has undo | no: development and debugging tools |
| [Crystal](crystal/README.md) | no: restart loses memory | no: data is rebuilt after restart | no: the process is restarted | **yes**: restart cannot mix old data with new code | no: none documented; rebuild older source | no: watch-and-restart is for development |
| [D](d/README.md) | partly: only data the host owns | no: struct changes need a restart | no: the library under the loop is unloaded, and it crashes | no: a changed type was loaded without a check | partly: only by putting the older library back | no: reloaders found are experimental |
| [Delphi / Object Pascal](delphi-object-pascal/README.md) | **yes**: hotfpc swaps keep them; restarts lose them | no: layout change forces a restart | no: running routine keeps old code until return | partly: detected cases restart; documented gaps remain | partly: save the old source again | no: documented as a development tool |
| [Fortran](fortran/README.md) | partly: host data stays, reloaded library globals reset | no: no data migration in library reload | no: new code needs a fresh symbol lookup | no: library interface is not checked | partly: only by loading an older build | unknown: no statement about live replacement |
| [Go](go/README.md) | **yes**: got-reload keeps package variables | no: field changes not supported | no: never-returning functions cannot be redefined | partly: new code that fails to type-check against the old types | partly: only by loading the old source again | no: development use |
| [Jai](jai/README.md) | partly: third-party example hands over heap pointer | no: example does not detect layout changes | no: example swaps between update calls only | no: example has no layout check | unknown: not documented | unknown: no official statement; example is debug only |
| [Mojo](mojo/README.md) | no: no documented hot replacement; restart instead | no: no data migration documented | no: no documented replacement | unknown: no replacement feature to check changes | no: no dedicated way found | no: no hot reload feature documented |
| [Nim 2](nim-2/README.md) | **yes**: globals and threadvars are kept | no: type changes are not migrated | no: reloaded procs must be off the stack | partly: checks global types; 2.4.4 stops program | partly: only by loading the old source again | no: deprecated, limited testing |
| [Objective-C](objective-c/README.md) | partly: objects stay; statics of a new library restart | no: no new ivars on registered classes | partly: only as a tail message to itself | no: type mismatch is not checked | partly: old IMP returned; caller saves it | unknown: not stated for the runtime API |
| [Odin](odin/README.md) | partly: game memory survives, library globals reset | no: size change restarts the state | no: swap happens only between update calls | partly: size check only | partly: only by putting the older library back | no: development only |
| [Pony](pony/README.md) | no: no code replacement | no: no code replacement | no: no code replacement | **yes**: a restart leaves no old object | no: no code replacement | no: no hot reload feature |
| [Rust](rust/README.md) | partly: heap stays; the patched crate's statics reset | no: struct changes can crash | no: keeps its old body, also inside subsecond::call | no: layout changes are not refused | partly: only by loading the old source again | no: development tools |
| [Swift](swift/README.md) | **yes**: objects stay; injected statics depend on settings | no: stored properties cannot change | no: the running loop keeps the old body | partly: replacement ignores it; injection may crash | partly: load a replacement with the old body | no: debug builds only |
| [V](v/README.md) | **yes**: docs: heap and globals are kept | no: type changes need a restart | no: only the live functions it calls are new | no: no layout check documented | partly: only by reloading older source | unknown: arm64 path is experimental |
| [Zig](zig/README.md) | partly: host heap survives, library globals reset | no: field changes need a restart | no: stays old; closing the old library under it crashes | no: layout changes can corrupt memory | partly: only by loading the older library | no: development practice |

## Virtual machine

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [C#](c-sharp/README.md) | **yes**: process and its objects stay | **yes**: added fields start at the default value | partly: debugger remap only; otherwise next call | **yes**: tools refuse rude edits; raw API weaker | partly: save the old code; added fields must stay | no: Debug configurations only |
| [Dart](dart/README.md) | **yes**: fields and heap kept across reload | **yes**: existing instances get the new fields | no: running frames keep the old function | no: a changed field type is accepted, then throws | partly: reload the source of the version before | no: Debug mode only |
| [Elixir](elixir/README.md) | **yes**: process state survives a switch | partly: by hand in code_change | partly: needs a fully qualified self call | no: no data shape check before loading | **yes**: through release downgrade | partly: possible, not supported by mix release |
| [Erlang](erlang/README.md) | **yes**: process state survives a switch | partly: by hand in code_change | partly: needs a fully qualified self call | no: no data shape check before loading | **yes**: release downgrade with down instructions | **yes**: release handling for running systems |
| [F#](f-sharp/README.md) | **yes**: FsiX patches the compiled program | no: a type declared again is another type | partly: only functions that call each other by name | **yes**: an old object is not of the new type | partly: evaluate the old definitions again | no: DEBUG builds only |
| [Gleam](gleam/README.md) | **yes**: process state survives a reload | partly: by hand; stock actor lacks change_code | partly: needs a fully qualified self call | no: Upgrades are not type checked | **yes**: release downgrade, written by hand | partly: reload tools are for development |
| [Groovy](groovy/README.md) | **yes**: replaced methods; a reloaded script is new | partly: only a property added to the metaclass | no: the running loop keeps the old body | no: a changed property type was accepted | **yes**: removeMetaClass restores compiled methods | unknown: not documented |
| [Haxe](haxe/README.md) | **yes**: global storage is reused | no: not in 1.16; unreleased master upgrades objects | no: the running loop keeps the old body | no: 1.16 logs the change and goes on | partly: reload the version before | no: experimental, meant for development |
| [Java](java/README.md) | **yes**: statics and instances stay | **yes**: JetBrains Runtime; value is zero; not HotSwap | no: active frames keep old bytecodes | no: JetBrains Runtime accepts it; HotSwap refuses | partly: redefine with the old class files | no: purpose is debugging in development |
| [Kotlin](kotlin/README.md) | **yes**: desktop; Android resets remembered values | **yes**: desktop; the new value is zero, not the initializer | no: the running loop keeps the old body | no: desktop took a type change; Android rejects | partly: restore the source and reload | unknown: not documented |
| [LFE (Lisp Flavoured Erlang)](lfe/README.md) | **yes**: process state survives a switch | partly: by hand, as in Erlang | partly: needs a fully qualified self call | no: no data shape check described | **yes**: release downgrade, as in Erlang | unknown: manual shows development use |
| [Scala](scala/README.md) | **yes**: JetBrains Runtime; sbt-revolver restarts | **yes**: JetBrains Runtime; the new value is zero | no: the running loop keeps the old body | no: a changed field type was accepted | partly: redefine with the old class files | unknown: not documented |
| [Visual Basic](visual-basic/README.md) | **yes**: process and its objects stay | partly: fields can be added, not retyped | partly: debugger remap only; otherwise next call | **yes**: unsupported edits are flagged | unknown: no revert found | no: Debug configurations only |

## Image based: Lisp, Smalltalk, Forth

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [Clojure and ClojureScript](clojure/README.md) | **yes**: redefining a var keeps other state | no: old records do not fit new class | no: own body stays; calls through vars update | no: accepts a changed field type | partly: evaluate the old source again | unknown: not documented for plain REPL |
| [Common Lisp](common-lisp/README.md) | **yes**: defvar keeps values in the running image | **yes**: CLOS instances; defstruct redefinition undefined | partly: a loop calling itself by name moves on | partly: some errors, some cases undefined | partly: load the old source again | partly: reported use on Deep Space 1 |
| [Emacs Lisp](emacs-lisp/README.md) | **yes**: defvar keeps values; eval-defun resets | no: old struct and EIEIO objects lack the slot | no: own body stays; calls by name update | no: defun redefines primitives silently | partly: unload-feature for libraries | unknown: not documented |
| [Forth](forth/README.md) | **yes**: variables keep values in the image | no: no room for it in the old object | no: own body stays; deferred words update | no: misuse is an ambiguous condition | partly: MARKER drops words, not deferred actions | unknown: not documented |
| [Racket](racket/README.md) | **yes**: declared persistent state survives | no: the old struct is of another type | partly: a loop calling itself by name moves on | no: accepts another type of value | partly: load the old source again | partly: a package targets web servers |
| [Scheme (Guile, Chez, CHICKEN)](scheme/README.md) | **yes**: top level define assigns existing variable | partly: only redefinable GOOPS classes migrate | partly: a loop calling itself by name moves on | partly: record uid mismatch is an error | partly: load the old source again | partly: Guile mentions long-lived systems |
| [Self](self/README.md) | **yes**: objects stay in the live world | partly: slots added per object; copy-down | no: running loop stays old; self-calls overflow | no: a changed slot value is accepted | partly: add the old method slots again | unknown: not documented |
| [Smalltalk (Pharo, Squeak)](smalltalk/README.md) | **yes**: objects stay in the image | **yes**: instances migrate; new variables are nil | partly: after the debugger restarts its frame | partly: default accepts; gDSU not tried | **yes**: revert logged changes (Epicea) | partly: gDSU research targets production |

## Functional and logic

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [Elm](elm/README.md) | **yes**: model kept while init is unchanged | no: field changes reload the page | no: a running task chain keeps old code | partly: many misfits reload; some slip through | partly: save the old file again | no: development tools only |
| [Haskell](haskell/README.md) | partly: host state stays; module values may not | no: no migration; restart or rebuild | partly: only if each round re-reads the handle | no: load errors only; no type check | partly: no rollback; load the old object | partly: used at Meta; public library archived |
| [Idris 2](idris/README.md) | no: restart the program | no: no live replacement | no: restart the program | **yes**: new code only runs in a new program | no: no live replacement | no: reload is a REPL feature |
| [OCaml](ocaml/README.md) | partly: host state stays if you design for it | no: changed interfaces are refused | partly: only if it looks up new code | **yes**: interface mismatch raises an error | partly: no rollback; load the old plugin | partly: plugins yes; hot reload not a goal |
| [Prolog (SWI-Prolog)](prolog/README.md) | **yes**: asserted clauses survive a reload | no: old terms keep their shape | partly: recursive loops do, repeat loops do not | no: a changed record loads silently | partly: no rollback; reload the old file | unknown: safe with threads; no policy |
| [PureScript](purescript/README.md) | **yes**: a value passed through hot.data stays | no: old records get nothing | no: the running loop keeps its old body | no: accepted without a check | partly: save the old file again | no: bundler HMR is for development |
| [ReScript](rescript/README.md) | **yes**: values handed over in hot.data stay | no: old values are left as they were | no: the running loop keeps the old body | no: a changed record is accepted silently | partly: save the old file again | no: development only |
| [Unison](unison/README.md) | no: new code starts; keep data in storage | no: new type, new table, copy data | no: the running loop keeps its body | **yes**: new code never meets old objects | no: undo exists; the state is lost | **yes**: Unison Cloud |

## Scripting

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [Bash](bash/README.md) | **yes**: same shell, variables stay | no: no record types to migrate | no: the running function keeps its old body | no: only syntax and readonly errors | partly: source the old file again | unknown: not stated |
| [GDScript (Godot)](gdscript/README.md) | **yes**: members and statics kept by name | **yes**: instances get new members, empty values | no: a waiting loop is cancelled; a thread crashed | no: types silently reset; a parse error breaks the script | partly: reload the old source; reset values stay | no: debug builds only |
| [Julia](julia/README.md) | **yes**: session data stays | no: old instances keep the old type | no: old body stays; calls need invokelatest | no: accepted; old instances keep old type | partly: save the old file again | no: development tool |
| [Lua](lua/README.md) | **yes**: data stays; unguarded values start again | no: module tables are merged, instances untouched | partly: only a loop written as a tail call | no: merges without any compatibility check | partly: load the old file again | unknown: not stated |
| [Luau (Roblox)](luau/README.md) | partly: new module fresh; caller data stays | no: old objects get nothing | no: the running function keeps its old body | no: taken without a check | partly: require the old module again | no: reload tool is Studio only |
| [MATLAB](matlab/README.md) | **yes**: existing objects are converted in place | **yes**: new properties get default values | unknown: not documented | partly: some changes raise errors on use | unknown: not documented | unknown: state on redeploy not documented |
| [Perl](perl/README.md) | partly: data stays; calls compiled earlier die | no: no object update step is documented | partly: only a loop written with `goto &sub` | no: no compatibility check is documented | partly: load the old file again | no: described for iterative development |
| [PHP](php/README.md) | no: new code starts with fresh state | no: no migration of live data | no: running code is not replaced | **yes**: old data never meets new layouts | no: redeploy the old files | **yes**: OPcache and worker restarts serve production |
| [PowerShell](powershell/README.md) | **yes**: session stays; -Force resets module variables | no: old objects keep the old class | no: only functions called by name are new | no: a changed class is accepted silently | partly: evaluate the old file again | unknown: not stated |
| [Python](python/README.md) | **yes**: jurigged patches functions, data stays | no: old instances are not given new data | no: running functions keep old code | no: stale or broken objects are possible | partly: jurigged API can revert its patches | unknown: not stated as production use |
| [R](r/README.md) | **yes**: source keeps other objects in the session | no: old objects get nothing | partly: only a loop written with `Tailcall` | no: data is not checked | partly: source the old file again | no: development use |
| [Ruby](ruby/README.md) | **yes**: load reopens the class, data stays | no: new field reads nil on old objects | no: the running method keeps its old body | no: stale objects are possible | partly: load the old file again | no: reloading is meant for development |
| [SuperCollider](supercollider/README.md) | **yes**: server, buses and proxy settings stay | no: class changes need a recompile | partly: Tdef and Pdef with waits only | **yes**: a class change drops the old objects | partly: evaluate the old definitions again | unknown: built for live performance use |
| [Tcl](tcl/README.md) | **yes**: variables survive, sourced file code reruns | no: new methods reach old objects, values do not | partly: only a loop written with `tailcall` | no: no compatibility check is documented | partly: source the old file again | unknown: not stated |

## Web

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [JavaScript](javascript/README.md) | **yes**: values handed over in hot.data stay | no: old objects keep the old class | no: the running loop keeps the old body | no: a changed class is accepted silently | partly: save the old file again | no: HMR is documented for development |
| [TypeScript](typescript/README.md) | **yes**: values handed over in hot.data stay | no: types erased; no migration documented | no: the running loop keeps the old body | no: reload path does not type check | partly: save the old file again | no: HMR is documented for development |
| [WebAssembly](webassembly/README.md) | partly: only memory that the host passes in | no: no migration documented | no: the running thread keeps the old body | no: imports are checked, data layout is not | partly: instantiate the old module again | partly: wasmCloud rolls out new instances |

## Industrial and database

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [ABAP](abap/README.md) | no: running sessions are not migrated | no: mismatch can end in a dump | unknown: not documented | partly: syntax errors refused; runtime mismatches dump | partly: restore source version, activate again | partly: transports into production; sessions may dump |
| [APL (Dyalog)](apl/README.md) | **yes**: workspace stays; class namespace emptied | partly: instances updated; new values undocumented | no: pendent function keeps old definition | partly: warnings and fix errors only | unknown: not documented | unknown: not documented |
| [COBOL (CICS)](cobol-cics/README.md) | **yes**: region data stays; working storage is per run | no: no conversion; mismatches can corrupt storage | no: a running task keeps the old copy | partly: in-use NEWCOPY refused; layouts not checked | partly: only with multi-versioned applications | **yes**: mainframe transaction servers |
| [IEC 61131-3 (CODESYS, TwinCAT)](iec-61131-3/README.md) | **yes**: variables keep values | **yes**: instances copied, new fields initialised | partly: cyclic programs yes; inner loops undocumented | partly: many refused; pointer risks remain | unknown: no revert command described | **yes**: used on plants, with warnings |
| [PL/SQL (Oracle)](pl-sql/README.md) | partly: tables stay; package variables are discarded | partly: table columns yes, via views and triggers | no: a running call keeps its code | partly: compile errors; some edition rules | **yes**: switch edition back, with editions | **yes**: designed for upgrades under load |

## Shaders

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [GLSL / HLSL shaders](glsl-hlsl/README.md) | partly: CPU state stays; GL uniforms reset | no: application must rebind data itself | no: only shaders change, not application loops | no: a changed member type is accepted | partly: relink the old shader; uniforms reset | partly: API allows it; tools are for development |
<!-- end -->

# Hot reload: nimony and other languages

English | [日本語](README.ja.md)

What happens to a running program when its code is replaced, in nimony and in other languages. There is one file for each language, with its tools, how they work, where it is ahead of nimony and where it is not, and the sources.

nimony's live reload is [proposed](https://github.com/nim-lang/nimony/pull/3651) and not merged. It is part of the comparison because typedwire builds on it to [change the types of a running program](../../README.md#hand-the-state-of-a-running-program-to-its-next-version).

## How to read the tables

| Question | "yes" means |
|---|---|
| Keeps the state | variables and objects of the running program are still there afterwards |
| Changed types get new fields | values that exist when a type changes get the new fields without code written for it |
| A running loop moves on | a loop that never returns goes on in the new code |
| Refuses what does not fit | a change that would break existing data is refused before it does harm, or cannot meet such data at all |
| Way back | there is a way made for returning to the version before |
| Meant for production | the makers describe it for programs in production |

- "unknown" means that the pages we read do not say. It does not mean "no".
- An answer is about the way that keeps the most state, where a language has several.
- Restarting is safe and simple, so a "no" in the first column is not always a drawback.
- As of 2026-12-27. We read documentation and source code, and did not run the tools of the other languages. If something is wrong, please open an issue.

<!-- made by summary.nim -->
## nimony

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [nimony](nimony.md) | **yes**: globals, heap and threads stay | partly: globals do; types with values on the heap are refused | partly: when the code before the loop stays the same | **yes**: with the reason; it cannot see addresses the program hides | partly: reload the source of the version before | no: a proposal that is not merged |

## The other 71 languages in numbers

| Question | yes | partly | no | unknown |
|---|---|---|---|---|
| Keeps the state | 36 | 25 | 10 | 0 |
| Changed types get new fields | 6 | 14 | 38 | 13 |
| A running loop moves on | 0 | 21 | 24 | 26 |
| Refuses what does not fit | 7 | 32 | 21 | 11 |
| Way back | 4 | 12 | 11 | 44 |
| Meant for production | 7 | 11 | 31 | 22 |

## Native

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [Ada](ada.md) | partly: host state stays; plug-in initializes again | unknown: no migration documented | unknown: running code at unload not covered | unknown: no check documented for plug-in reload | unknown: no dedicated command documented | unknown: plug-ins aim at availability; reload is example |
| [Beef](beef.md) | **yes**: process keeps running; code patched in place | no: layout change refused while old instances live | no: running method stays in old code | **yes**: unfit layout change is a compile error | unknown: no dedicated way documented | no: documented as an IDE development feature |
| [C](c.md) | **yes**: patches leave data in place | partly: author writes shadow data or conversion code | no: a function staying on a stack blocks | partly: some cases refused, not meaning changes | **yes**: patches can be disabled or undone | **yes**: live patching is used for security fixes |
| [C++](cpp.md) | **yes**: globals and heap stay | partly: user migration hooks or engine reinstancing | no: a running function must be entered again | partly: Visual Studio refuses, others may crash | partly: only RuntimeCompiledCPlusPlus documents undo | no: development and debugging tools |
| [Crystal](crystal.md) | no: restart loses memory | no: data is rebuilt after restart | no: the process is restarted | **yes**: restart cannot mix old data with new code | no: none documented; rebuild older source | no: watch-and-restart is for development |
| [D](d.md) | partly: only data the host owns | no: struct changes need a restart | unknown: not documented | unknown: no layout check documented | unknown: not documented | no: reloaders found are experimental |
| [Delphi / Object Pascal](delphi-object-pascal.md) | **yes**: hotfpc swaps keep them; restarts lose them | no: layout change forces a restart | no: running routine keeps old code until return | partly: detected cases restart; documented gaps remain | unknown: no dedicated command documented | no: documented as a development tool |
| [Fortran](fortran.md) | partly: host data stays, reloaded library globals reset | no: no data migration in library reload | no: new code needs a fresh symbol lookup | no: library interface is not checked | no: only by loading an older build | unknown: no statement about live replacement |
| [Go](go.md) | **yes**: got-reload keeps package variables | no: field changes not supported | no: never-returning functions cannot be redefined | unknown: not documented | partly: only test patching libraries restore originals | no: development use |
| [Jai](jai.md) | partly: third-party example hands over heap pointer | no: example does not detect layout changes | no: example swaps between update calls only | no: example has no layout check | unknown: not documented | unknown: no official statement; example is debug only |
| [Mojo](mojo.md) | no: no documented hot replacement; restart instead | no: no data migration documented | no: no documented replacement | unknown: no replacement feature to check changes | no: no dedicated way found | no: no hot reload feature documented |
| [Nim 2](nim-2.md) | **yes**: globals and threadvars are kept | no: type changes are not migrated | no: reloaded procs must be off the stack | partly: checks global types; 2.4.4 stops program | no: none documented | no: deprecated, limited testing |
| [Objective-C](objective-c.md) | **yes**: objects stay, implementations swap | no: no new ivars on registered classes | unknown: running methods not documented | no: type mismatch is not checked | partly: old IMP returned; caller saves it | unknown: not stated for the runtime API |
| [Odin](odin.md) | **yes**: game memory survives, library globals reset | no: size change restarts the state | no: swap happens only between update calls | partly: size check only | unknown: not documented | no: development only |
| [Pony](pony.md) | no: no code replacement | no: no code replacement | no: no code replacement | unknown: nothing can be loaded | no: no code replacement | no: no hot reload feature |
| [Rust](rust.md) | **yes**: process memory stays, some thread locals reset | no: struct changes can crash | partly: needs a subsecond::call boundary | no: layout changes are not refused | unknown: not documented | no: development tools |
| [Swift](swift.md) | partly: objects stay; statics depend on settings | no: stored properties cannot change | unknown: running functions not documented | no: bad layout edits may crash | unknown: no revert found | no: debug builds only |
| [V](v.md) | **yes**: docs: heap and globals are kept | no: type changes need a restart | partly: loop must call a live function | no: no layout check documented | no: only by reloading older source | unknown: arm64 path is experimental |
| [Zig](zig.md) | partly: host heap survives, library globals reset | no: field changes need a restart | unknown: not documented | no: layout changes can corrupt memory | partly: rl falls back after a crash | no: development practice |

## Virtual machine

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [C#](c-sharp.md) | **yes**: process and its objects stay | partly: fields can be added, not retyped | partly: debugger remap only; otherwise next call | **yes**: tools refuse rude edits; raw API weaker | unknown: no revert found | no: Debug configurations only |
| [Dart](dart.md) | **yes**: fields and heap kept across reload | **yes**: existing instances get the new fields | no: running frames keep the old function | partly: some refused; some accepted but wrong | no: only automatic rollback of failed reloads | no: Debug mode only |
| [Elixir](elixir.md) | **yes**: process state survives a switch | partly: by hand in code_change | partly: needs a fully qualified self call | no: no data shape check before loading | **yes**: through release downgrade | partly: possible, not supported by mix release |
| [Erlang](erlang.md) | **yes**: process state survives a switch | partly: by hand in code_change | partly: needs a fully qualified self call | no: no data shape check before loading | **yes**: release downgrade with down instructions | **yes**: release handling for running systems |
| [F#](f-sharp.md) | partly: Fable HMR keeps the Elmish model | unknown: changed model types not checked | unknown: not documented | no: HMR does not check model type | unknown: no revert found | no: DEBUG builds only |
| [Gleam](gleam.md) | **yes**: process state survives a reload | partly: by hand; stock actor lacks change_code | partly: needs a fully qualified self call | no: Upgrades are not type checked | partly: only through Erlang release handling | partly: reload tools are for development |
| [Groovy](groovy.md) | partly: host state stays, script instance is new | unknown: not documented | no: change applies at next run | unknown: not documented | unknown: not documented | unknown: not documented |
| [Haxe](haxe.md) | **yes**: global storage is reused | no: not in 1.16; unreleased master upgrades objects | no: inferred: only function entry is redirected | partly: wiki says fails; source only logs | unknown: not documented | no: experimental, meant for development |
| [Java](java.md) | **yes**: statics and instances stay | no: plain HotSwap cannot add fields | no: active frames keep old bytecodes | **yes**: exception, nothing redefined | unknown: no rollback documented; frames can be popped | no: purpose is debugging in development |
| [Kotlin](kotlin.md) | partly: Android resets remembered values | unknown: not documented | unknown: not documented | partly: Android rejects; desktop not documented | unknown: not documented | unknown: not documented |
| [LFE (Lisp Flavoured Erlang)](lfe.md) | **yes**: process state survives a switch | partly: by hand, as in Erlang | partly: needs a fully qualified self call | no: no data shape check described | unknown: not documented for LFE | unknown: manual shows development use |
| [Scala](scala.md) | no: process restarts, state is lost | no: no data survives | no: loop ends with the process | **yes**: restart cannot corrupt old data | unknown: not documented | unknown: not documented |
| [Visual Basic](visual-basic.md) | **yes**: process and its objects stay | partly: fields can be added, not retyped | partly: debugger remap only; otherwise next call | **yes**: unsupported edits are flagged | unknown: no revert found | no: Debug configurations only |

## Image based: Lisp, Smalltalk, Forth

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [Clojure and ClojureScript](clojure.md) | **yes**: redefining a var keeps other state | no: old records do not fit new class | partly: only calls through the var update | unknown: not documented | unknown: not documented | unknown: not documented for plain REPL |
| [Common Lisp](common-lisp.md) | **yes**: defvar keeps values in the running image | **yes**: CLOS instances; defstruct redefinition undefined | partly: inlined or block compiled calls stay old | partly: some errors, some cases undefined | unknown: not documented | partly: reported use on Deep Space 1 |
| [Emacs Lisp](emacs-lisp.md) | **yes**: defvar keeps values; eval-defun resets | unknown: old struct instances not documented | unknown: not documented | no: defun redefines primitives silently | partly: unload-feature for libraries | unknown: not documented |
| [Forth](forth.md) | **yes**: variables keep values in the image | unknown: not documented | partly: only through a deferred word | no: misuse is an ambiguous condition | partly: MARKER drops later words | unknown: not documented |
| [Racket](racket.md) | partly: only declared persistent state survives | unknown: new struct type; migration not documented | partly: must go through reloadable entry points | partly: constant redefinition raises an error | unknown: not documented | partly: a package targets web servers |
| [Scheme (Guile, Chez, CHICKEN)](scheme.md) | **yes**: top level define assigns existing variable | partly: only redefinable GOOPS classes migrate | partly: only calls that were not inlined | partly: record uid mismatch is an error | unknown: not documented | partly: Guile mentions long-lived systems |
| [Self](self.md) | **yes**: objects stay in the live world | partly: slots added per object; copy-down | partly: new calls new; running frame old | unknown: safe primitives; change checks undocumented | unknown: not documented | unknown: not documented |
| [Smalltalk (Pharo, Squeak)](smalltalk.md) | **yes**: objects stay in the image | **yes**: instances migrate; new variables are nil | partly: running activations keep old method | partly: gDSU validates; default not documented | partly: replay code from changes file | partly: gDSU research targets production |

## Functional and logic

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [Elm](elm.md) | partly: model kept if init is unchanged | no: field changes reload the page | unknown: not documented | partly: many misfits reload; some slip through | no: no code rollback documented | no: development tools only |
| [Haskell](haskell.md) | partly: host state stays; module values may not | no: no migration; restart or rebuild | partly: only if each round re-reads the handle | partly: load errors keep old code; no type check | unknown: no rollback described | partly: used at Meta; public library archived |
| [Idris 2](idris.md) | no: restart the program | no: no live replacement | no: restart the program | unknown: no live replacement to check | no: no live replacement | no: reload is a REPL feature |
| [OCaml](ocaml.md) | partly: host state stays if you design for it | no: changed interfaces are refused | partly: only if it looks up new code | partly: interface mismatch raises an error | unknown: no rollback described | partly: plugins yes; hot reload not a goal |
| [Prolog (SWI-Prolog)](prolog.md) | partly: reloaded predicates follow the file | unknown: no record layout case documented | partly: inferred: recursive loops do, others unclear | partly: some changes error or need restart | unknown: not documented | unknown: safe with threads; no policy |
| [PureScript](purescript.md) | partly: only with hand written save and restore | unknown: not documented | unknown: not documented | unknown: not documented | unknown: not documented | no: bundler HMR is for development |
| [ReScript](rescript.md) | partly: React Hook state, when safe | unknown: no migration documented | unknown: not documented | partly: unsuitable modules lose Fast Refresh | unknown: not documented | no: development only |
| [Unison](unison.md) | no: new code starts; keep data in storage | no: new type, new table, copy data | unknown: daemon code replaced; details undocumented | partly: code typechecks; stored data not checked | partly: rollback claimed; old deployments remain | **yes**: Unison Cloud |

## Scripting

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [Bash](bash.md) | **yes**: same shell, variables stay | no: no record types to migrate | unknown: not documented | no: only syntax and readonly errors | unknown: not documented | unknown: not stated |
| [GDScript (Godot)](gdscript.md) | **yes**: members and statics kept by name | **yes**: instances get new members, empty values | unknown: not documented | partly: compile errors rejected, types silently reset | unknown: not documented | no: debug builds only |
| [Julia](julia.md) | **yes**: session data stays | no: old instances keep the old type | partly: only through invokelatest, else old code | partly: old and new types stay distinct | unknown: no dedicated command documented | no: development tool |
| [Lua](lua.md) | partly: old tables kept, values are overwritten | partly: module tables are merged, instances untouched | unknown: not documented | no: merges without any compatibility check | unknown: not documented | unknown: not stated |
| [Luau (Roblox)](luau.md) | no: new module starts fresh | unknown: not documented | unknown: not documented | unknown: not documented | unknown: not documented | no: reload tool is Studio only |
| [MATLAB](matlab.md) | **yes**: existing objects are converted in place | **yes**: new properties get default values | unknown: not documented | partly: some changes raise errors on use | unknown: not documented | unknown: state on redeploy not documented |
| [Perl](perl.md) | partly: process data stays, file level code reruns | no: no object update step is documented | unknown: not documented | no: no compatibility check is documented | unknown: not documented | no: described for iterative development |
| [PHP](php.md) | no: new code starts with fresh state | no: no migration of live data | no: running code is not replaced | **yes**: old data never meets new layouts | no: redeploy the old files | **yes**: OPcache and worker restarts serve production |
| [PowerShell](powershell.md) | partly: session stays; module variables undocumented | no: classes need a new session | unknown: not documented | partly: types and assemblies cannot be changed | unknown: no revert found | unknown: not stated |
| [Python](python.md) | partly: module dictionary kept, module code runs again | no: old instances are not given new data | no: running functions keep old code | no: stale or broken objects are possible | partly: jurigged API can revert its patches | unknown: not stated as production use |
| [R](r.md) | **yes**: source keeps other objects in the session | unknown: not documented | unknown: not documented | partly: syntax errors run nothing, data unchecked | unknown: not documented | no: development use |
| [Ruby](ruby.md) | partly: process survives, reloaded constants start new | no: old instances keep the old class | unknown: not documented | no: stale objects are possible | unknown: not documented | no: reloading is meant for development |
| [SuperCollider](supercollider.md) | **yes**: server, buses and proxy settings stay | no: class changes need a recompile | partly: Tdef and Pdef with waits only | partly: some bad sources rejected, old kept | unknown: only re-evaluate or replay history | unknown: built for live performance use |
| [Tcl](tcl.md) | **yes**: variables survive, sourced file code reruns | partly: class changes reach existing instances | unknown: not documented | no: no compatibility check is documented | unknown: not documented | unknown: not stated |

## Web

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [JavaScript](javascript.md) | partly: only handed over data or untouched modules | unknown: not documented | unknown: not documented | partly: unaccepted updates abort or reload the page | unknown: no dedicated way documented | no: HMR is documented for development |
| [TypeScript](typescript.md) | partly: only handed over data or untouched modules | no: types erased; no migration documented | unknown: not documented | no: reload path does not type check | unknown: no dedicated way documented | no: HMR is documented for development |
| [WebAssembly](webassembly.md) | no: new instance, unless host shares memory | no: no migration documented | unknown: not documented | partly: only imports and element types checked | unknown: no rollback documented | partly: wasmCloud rolls out new instances |

## Industrial and database

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [ABAP](abap.md) | no: running sessions are not migrated | no: mismatch can end in a dump | unknown: not documented | partly: syntax errors refused; runtime mismatches dump | partly: restore source version, activate again | partly: transports into production; sessions may dump |
| [APL (Dyalog)](apl.md) | **yes**: workspace stays; class namespace emptied | partly: instances updated; new values undocumented | no: pendent function keeps old definition | partly: warnings and fix errors only | unknown: not documented | unknown: not documented |
| [COBOL (CICS)](cobol-cics.md) | **yes**: region data stays; working storage is per run | no: no conversion; mismatches can corrupt storage | no: a running task keeps the old copy | partly: in-use NEWCOPY refused; layouts not checked | partly: only with multi-versioned applications | **yes**: mainframe transaction servers |
| [IEC 61131-3 (CODESYS, TwinCAT)](iec-61131-3.md) | **yes**: variables keep values | **yes**: instances copied, new fields initialised | partly: cyclic programs yes; inner loops undocumented | partly: many refused; pointer risks remain | unknown: no revert command described | **yes**: used on plants, with warnings |
| [PL/SQL (Oracle)](pl-sql.md) | partly: tables stay; package variables are discarded | partly: table columns yes, via views and triggers | no: a running call keeps its code | partly: compile errors; some edition rules | **yes**: switch edition back, with editions | **yes**: designed for upgrades under load |

## Shaders

| Language | Keeps the state | Changed types get new fields | A running loop moves on | Refuses what does not fit | Way back | Meant for production |
|---|---|---|---|---|---|---|
| [GLSL / HLSL shaders](glsl-hlsl.md) | partly: CPU state stays; GL uniforms reset | no: application must rebind data itself | no: only shaders change, not application loops | partly: failed compile or link keeps old shader | no: keep the old object yourself | partly: API allows it; tools are for development |
<!-- end -->

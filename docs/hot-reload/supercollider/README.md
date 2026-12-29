# Hot reload in SuperCollider

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with SuperCollider 3.14.1 from the Arch Linux packages, and JACK with its dummy driver in place of a sound device. The test types code into `sclang` while it runs, with `Tdef` and `Ndef`. `docs/hot-reload/run.sh supercollider` does it again, on an Arch Linux of the same time.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | with ~keptCount = ~keptCount ? 0 in the replaced file: that counter went on from 39 to 53 and the one outside from 39 to 53 in the same interpreter, the object and the bus of the sound stay (bus 4); a plain ~plainCount = 0 starts again (39 to 14) |
| `loop-moves-on` | partly | only a loop started as a Tdef runs the new body, from its top (its local count of turns went from 63 to 11); a loop of a plain Routine goes on with the old body |
| `new-fields` | no | the class gets the field only by compiling the library again, which drops the interpreter's objects: ~cart is nil afterwards |
| `refuses-misfit` | yes | a changed class is compiled only with the objects dropped, so no new code meets the old object; a source of another rate or channel count given to a playing proxy is converted with a message |
| `way-back` | partly | no command: evaluating the old definitions again brings the old code back, the counter at 98 |

Where this differs from the pages read:

- Nothing in what was run contradicts them.

Not tried: `Pdef`, the IDE, a real sound device and what is heard, and `History`.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | server, buses and proxy settings stay |
| Changed types get new fields | no | class changes need a recompile |
| A running loop moves on | partly | Tdef and Pdef with waits only |
| Refuses what does not fit | yes | a class change drops the old objects |
| Way back | partly | evaluate the old definitions again |
| Meant for production | unknown | built for live performance use |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| JITLib NodeProxy and Ndef | language | replaces code, keeps state | Sound sources that can be redefined and combined while they play [^1][^2]. | Ships with SuperCollider; latest release 3.14.1, 2025-11-24 [^3]. |
| Tdef and Pdef | language | replaces code, keeps state | Named tasks and patterns whose source can be replaced while they play [^4][^5]. | Same release [^3]. |
| SynthDef add | language | loads new code, new state | Sends a synth definition again under the same name, overwriting the stored one [^6][^7]. | Same release [^3]. |
| Class library recompile | language | restarts | Needed after class changes; it restarts the interpreter side and quits servers set to quit [^8][^9]. | Same release [^3]. |

## How it works

- You keep the interpreter and audio server running and assign a new source to a proxy [^1][^2].
- NodeProxy starts a new synth and releases the old one, with a crossfade of fadeTime [^1][^10].
- Argument settings and mappings are kept by the proxy and applied to each new synth [^11].
- Pdef switches a playing stream to the new pattern, at once or at a quantised boundary [^12][^5].

## Details

- **What is replaced**: A proxy slot, a task or pattern by key, or a synth definition by name [^1][^4][^6].
- **State**: The proxy keeps its bus and argument settings [^11]. A class change needs a recompile, which ends the running session [^8][^9].
- **Changed types**: No live change of class fields: class changes require recompiling the library [^8]. A proxy keeps its rate and channel count unless reshaping is set [^1][^13].
- **Calls and loops in progress**: A playing Pdef stream checks for a new pattern as it is read [^12]. An endless loop without a wait hangs the interpreter [^14].
- **Old and new code together**: Old and new synths overlap during the crossfade [^1][^2]. Freeing a definition does not wait for synths that use it [^7].
- **Unsafe changes**: Wrong rate or channel count raises an error or is adapted [^13][^15]. A source that cannot be prepared is reported and the old object stays [^16].
- **Way back**: unknown: no undo of a source is described. History records evaluated lines and can replay them [^17].
- **Production**: unknown: the pages describe live coding and interactive programming [^18].
- **Platforms**: macOS, Windows, Linux and small boards [^19].

## Where SuperCollider is ahead

- New sound fades in over the old one, with a set time or on a musical boundary [^1][^5].
- Single definitions are changed by evaluating them, with no rebuild of a program [^1][^4].

## Where nimony is ahead

- nimony can add fields to a global object and keep its value; SuperCollider class changes need a recompile [^8].
- In nimony a loop can move to the new code without a proxy object, under the conditions of the tool; an endless loop without a wait hangs sclang [^14].

## Sources

[^1]: [NodeProxy](https://docs.supercollider.online/Classes/NodeProxy.html), 3.14.1 help
[^2]: [Ndef](https://docs.supercollider.online/Classes/Ndef.html), no date shown
[^3]: [Latest SuperCollider release](https://api.github.com/repos/supercollider/supercollider/releases/latest), 3.14.1, 2025-11-24
[^4]: [Tdef](https://docs.supercollider.online/Classes/Tdef.html), no date shown
[^5]: [Pdef](https://docs.supercollider.online/Classes/Pdef.html), 3.14.1 help
[^6]: [SynthDef](https://docs.supercollider.online/Classes/SynthDef.html), no date shown
[^7]: [Server command reference](https://docs.supercollider.online/Reference/Server-Command-Reference.html), no date shown
[^8]: [Writing classes](https://docs.supercollider.online/Guides/WritingClasses.html), no date shown
[^9]: [Main.sc](https://raw.githubusercontent.com/supercollider/supercollider/develop/SCClassLibrary/DefaultLibrary/Main.sc), develop branch
[^10]: [JITLib basic concepts 1](https://raw.githubusercontent.com/supercollider/supercollider/develop/HelpSource/Tutorials/JITLib/jitlib_basic_concepts_01.schelp), develop branch
[^11]: [JITLib basic concepts 3](https://raw.githubusercontent.com/supercollider/supercollider/develop/HelpSource/Tutorials/JITLib/jitlib_basic_concepts_03.schelp), develop branch
[^12]: [Pdef.sc](https://raw.githubusercontent.com/supercollider/supercollider/develop/SCClassLibrary/JITLib/Patterns/Pdef.sc), develop branch
[^13]: [The lazy proxy (tutorial)](https://raw.githubusercontent.com/supercollider/supercollider/develop/HelpSource/Tutorials/JITLib/the_lazy_proxy.schelp), develop branch
[^14]: [sclang clocks, precision and limits (forum)](https://scsynth.org/t/sclang-clocks-precision-and-limits/13598), no date shown
[^15]: [wrapForNodeProxy.sc](https://raw.githubusercontent.com/supercollider/supercollider/develop/SCClassLibrary/JITLib/ProxySpace/wrapForNodeProxy.sc), develop branch
[^16]: [NodeProxy.sc](https://raw.githubusercontent.com/supercollider/supercollider/develop/SCClassLibrary/JITLib/ProxySpace/NodeProxy.sc), develop branch
[^17]: [History](https://docs.supercollider.online/Classes/History.html), no date shown
[^18]: [JITLib overview](https://depts.washington.edu/dxscdoc/Help/Overviews/JITLib.html), 3.13.0 help
[^19]: [SuperCollider downloads](https://supercollider.github.io/downloads), no date shown

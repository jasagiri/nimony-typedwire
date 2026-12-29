# Hot reload in Smalltalk (Pharo, Squeak)

[All languages](../README.md) · Group: Image based: Lisp, Smalltalk, Forth

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with Pharo 14 (development image build 830, `869e4afb96`) headless with its stable VM. The source of each version was compiled into the running image. `docs/hot-reload/run.sh smalltalk` does it again.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | the new method ran; a counter in the object and a class variable that the replaced file declares both went on, and the object made before kept its value |
| `new-fields` | yes | the object made before has the added instance variable, holding `nil` |
| `loop-moves-on` | partly | the running activation went on with the old body while the method it sends was new; after its frame was restarted the way the debugger does it, it ran the new body |
| `refuses-misfit` | no | another type of value for an instance variable was accepted; the old object still holds a number |
| `way-back` | yes | reverting the changes that Epicea had logged while version 2 was loaded brought back the old methods and the old class, with the counter as it was |

Where this differs from the pages: the change log reverts a loaded change in the running image, which is more than replaying lost code from the `.changes` file. Reverting the class drops the added variable and its value. The loop restarts its method from the top, so temporaries of the frame are not kept.

Not tried: the debugger and browser windows (the same calls were made from a script), gDSU, which the page describes as validating updates, and Squeak.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | objects stay in the image |
| Changed types get new fields | yes | instances migrate; new variables are nil |
| A running loop moves on | partly | after the debugger restarts its frame |
| Refuses what does not fit | partly | default accepts; gDSU not tried |
| Way back | yes | revert logged changes (Epicea) |
| Meant for production | partly | gDSU research targets production |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Pharo browser and debugger | official tool | replaces code, keeps state | Methods are changed in the running image, also from inside the debugger, and execution proceeds [^1]. | Pharo 14, announced 2026-11-12 [^3] |
| Squeak ClassBuilder | official tool | replaces code, keeps state | Reshaping a class transforms its existing instances [^4][^5]. | Squeak 6.1, announced 2026-08-10 [^8] |
| gDSU | third party | replaces code, keeps state | A research update engine for Pharo with safe points and instance migration, for development and production [^9]. | paper in Journal of Object Technology, 2018 [^9] |

## How it works

- You accept a changed method or class in the live image; there is no separate build or restart [^1].
- When an instance variable is added, existing instances get it with the value nil [^5].
- The image file holds the live state of all objects, and the .changes file records code changes [^2].
- gDSU waits until no affected method is on a thread stack, then migrates instances and commits [^9].

## Details

- **What is replaced**: A method or a class definition [^1][^5].
- **State**: Objects stay in the running image; the image file can save them [^2].
- **Changed types**: Existing instances are migrated. A new variable holds nil [^5]. A pharo-dev post says the default loses the values of removed variables [^6].
- **Calls and loops in progress**: Activations of a redefined method keep the old version and can still be seen in the debugger [^7]. In the debugger you can change code and then proceed [^1].
- **Old and new code together**: Old and new versions exist together while old activations remain [^7].
- **Unsafe changes**: A 2002 report shows Squeak stopping with an error while reshaping a core class [^4]. gDSU can validate an update and times out when it finds no safe point [^9].
- **Way back**: The .changes file can be used to recover and replay lost code changes [^2]. This restores source, not old data.
- **Production**: gDSU is designed for production updates as well as live programming [^9]. It is not the plain default tool.
- **Platforms**: Runs on the Smalltalk virtual machine and its image [^2].

## Where Smalltalk (Pharo, Squeak) is ahead

- Existing instances get new variables even when they are on the heap [^5].
- A method can be fixed in the debugger while its program is stopped there, and execution continues [^1].
- Lost code changes can be recovered from the changes file [^2].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: new fields for objects behind a `ref`, not with inheritance and not for elements of a `seq`.

## Where nimony is ahead

- nimony refuses changes it cannot apply to heap values; Smalltalk drops the values of removed variables in the default migration [^6].

## Sources

[^1]: [Pharo by Example 9, A First Application](https://github.com/SquareBracketAssociates/PharoByExample9/blob/master/Chapters/FirstApplication/FirstApplication.md), 2024
[^2]: [Pharo by Example 8.0, A Quick Tour of Pharo](https://github.com/SquareBracketAssociates/PharoByExample80/blob/master/Chapters/PharoTour/PharoTour.pillar), 2021
[^3]: [Pharo news](https://pharo.org/news), 2026-11-12
[^4]: [squeak-dev: reshaping classes (2002)](https://lists.squeakfoundation.org/pipermail/squeak-dev/2002-February/034873.html), 2002-02
[^5]: [squeak-dev: Newbie Question, Instance Variables](https://lists.squeakfoundation.org/pipermail/squeak-dev/2004-February/073006.html), 2004-02-05
[^6]: [pharo-dev: class loading when instance variables changed](https://lists.pharo.org/hyperkitty/list/pharo-dev@lists.pharo.org/message/E3RY47RT76SWZFMIJNQ2XQWOL7T66FWA/)
[^7]: [squeak-dev: old activations after recompile](https://lists.squeakfoundation.org/pipermail/squeak-dev/2009-December/142026.html), 2009-12
[^8]: [The Weekly Squeak, Squeak 6.1 Released](https://news.squeak.org/2026/08/16/squeak-6-1-released/), 2026-08-16
[^9]: [Tesone et al., Dynamic Software Update from Development to Production](https://www.jot.fm/issues/issue_2018_01/article2.pdf), JOT vol. 17, 2018

# Hot reload in Ada

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 the plug-in pattern was run on Linux x86-64 with GNAT 14.2.0 and gprbuild 2025.0.0 of Debian: a host unloads a stand-alone library, which finalizes it, and loads the new one. Run it again with `docs/hot-reload/run.sh ada`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | The counter of the host and an object on the heap stayed; a counter inside the library started again. |
| `new-fields` | no | The object made before kept its 4 bytes while the new type has 8. Nothing converts it. |
| `loop-moves-on` | no | With the new library loaded beside the old one, the running loop stayed in the old code. Unloading the library while its loop ran ended the process with a segmentation fault (exit code 139). |
| `refuses-misfit` | no | A field changed from `Integer` to `Float` was accepted: the new code read the old value 5 as 7.00649E-45. |
| `way-back` | partly | There is no command for it. Loading the first library again ran the old code; the counter of the host went on, the one of the library started again. |

Not tried: the Ada Web Server hotplug modules and partition restart with PolyORB.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | host state stays; plug-in initializes again |
| Changed types get new fields | no | old objects keep their layout |
| A running loop moves on | no | stays old; unloading it crashed the process |
| Refuses what does not fit | no | a changed field type was accepted |
| Way back | partly | load the first library again |
| Meant for production | unknown | plug-ins aim at availability; reload is example |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| GNAT shared-library plug-ins with reload (AdaCore Gem pattern) | official tool | loads new code, new state | A vendor article shows a host program that polls a folder, unloads a changed plug-in library and loads the new one, while the host keeps running [^2]. | Example article dated 2011-09-21, not a packaged tool [^2] |
| GNAT stand-alone libraries with GPRbuild | official tool | loads new code, new state | Builds Ada libraries with their own initialization and finalization procedures, which can serve as run-time loaded plug-ins; the pages do not describe reload [^3][^4][^5]. | GPRbuild repository had a commit on 2026-10-22 [^11] |
| Ada Web Server hotplug modules | official tool | loads new code, new state | A separate web server registers URL patterns with a running main server, which then redirects matching requests to it; the page does not present this as a code update method [^6]. | Latest tag seen v26.0.0 of 2025-11-28; commit on 2026-12-21 [^7][^8] |
| Distributed Systems Annex partition restart (PolyORB) | official tool | restarts | One part (partition) of a distributed program can be launched again while other parts keep running [^13]. | Described in the PolyORB 22 guide [^13]. |

## How it works

- The sources opened here show no Ada or GNAT feature that patches the code of a running program while keeping its state; this is a limit of the search, not proof that none exists.
- The closest documented method is a plug-in in a shared library that the host unloads and loads again [^2].
- In the example, the host checks a folder once per second, skips files changed in the last 5 seconds, unloads the old copy, renames the new file and loads it [^2].
- Unloading runs the plug-in's finalization, which unregisters it, and loading runs its initialization, which registers it again [^2].
- Plug-in types derive from a tagged type known to the host, and calls reach the plug-in through dynamic dispatching [^2][^10].
- A plug-in has to initialize itself at load time, because it may be loaded several times and cannot rely on the program's one-time elaboration [^1].

## Details

- **What is replaced**: A whole shared library (plug-in). Single procedures or packages inside the main executable are not replaced by this method [^2].
- **State**: The host program keeps running and the new plug-in runs its initialization again [^1][^2]. What happens to the old plug-in's variables and heap objects is not documented in the sources below.
- **Changed types**: unknown; not documented in the sources below. No data migration step appears in the reload example [^2].
- **Calls and loops in progress**: unknown; not documented in the sources below. The reload example does not cover calls or tasks that are inside the library when it is unloaded [^2]. For a restarted partition, a reconnection policy decides what remote calls do: fail, or wait until the restart [^13].
- **Old and new code together**: The example unloads the old library before loading the new one, so it keeps one version of each plug-in [^2]. Holding two versions at once is not documented in the sources below.
- **Unsafe changes**: unknown for plug-in reload; the example does not cover safety [^2]. For distributed programs, the language standard makes mismatched unit versions between partitions a bounded error that can raise Program_Error at elaboration [^9].
- **Way back**: No dedicated way is documented in the sources below. The example reloads whatever file appears in the folder, so an older build would have to be put there again [^2].
- **Production**: The vendor paper on plug-ins names high-availability systems as a goal of adding code without stopping [^10]. The reload loop is shown as an example, and its production readiness is not stated [^2].
- **Platforms**: The reload example has Windows and GNU/Linux variants; Windows needs the file renamed because a library in use cannot be written [^2]. On Windows, an Ada DLL and the main program have separate GNAT run-times and cannot exchange run-time objects [^5]. The language standard permits, but does not require, an implementation to abort and reload a partition of a distributed program during execution [^12]; GNAT support for that is not documented in the sources below.

## Where Ada is ahead

- Ada has a published plug-in pattern with an explicit unload step that runs the old library's finalization, while nimony keeps old code in memory [^2].
- The same vendor pattern is shown for both Windows and GNU/Linux, while nimony's live reload covers Linux x86-64 and macOS arm64 [^2].

## Where nimony is ahead

- nimony replaces procedures throughout the whole program while globals and heap stay, without the program being split into plug-ins; the Ada method found here reloads only libraries designed as plug-ins [^2].
- nimony can add fields to a global object and keep its value, and refuses several unsafe type changes; the Ada reload example documents neither [^2].
- nimony lets a call in progress finish in old code and reports a loop that cannot move to the new version; the Ada reload example does not cover running code [^2].

## Sources

[^1]: [Gem #109: Ada Plug-ins and Shared Libraries, Part 1](https://www.adacore.com/blog/gem-109-ada-plug-ins-and-shared-libraries-part-1), 2011-09-05
[^2]: [Gem #110: Ada Plug-ins and Shared Libraries, Part 2](https://www.adacore.com/blog/gem-110-ada-plug-ins-and-shared-libraries-part-2), 2011-09-21
[^3]: [GNAT User's Guide for Native Platforms: The GNAT Compilation Model](https://docs.adacore.com/live/wave/gnat_ugn/html/gnat_ugn/gnat_ugn/the_gnat_compilation_model.html)
[^4]: [GPRbuild User's Guide: GNAT Project Manager](https://docs.adacore.com/live/wave/gprbuild/html/gprbuild_ug/gprbuild_ug/gnat_project_manager.html)
[^5]: [GNAT User's Guide: Platform-Specific Information](https://docs.adacore.com/live/wave/gnat_ugn/html/gnat_ugn/gnat_ugn/platform_specific_information.html)
[^6]: [AWS User's Guide: Using AWS (Hotplug module)](https://docs.adacore.com/live/wave/aws/html/aws_ug/using_aws.html)
[^7]: [AdaCore/aws tags](https://github.com/AdaCore/aws/tags), v26.0.0: 2025-11-28
[^8]: [AdaCore/aws commits](https://github.com/AdaCore/aws/commits/master), latest seen: 2026-12-21
[^9]: [Ada 2022 Reference Manual E.3: Consistency of a Distributed System](https://www.adaic.org/resources/add_content/standards/22rm/html/RM-E-3.html), Ada 2022
[^10]: [Dynamic Plug-in Loading with Ada (AdaCore paper page)](https://www.adacore.com/papers/dynamic-plug-in-loading-with-ada)
[^11]: [AdaCore/gprbuild commits](https://github.com/AdaCore/gprbuild/commits/master), latest seen: 2026-10-22
[^12]: [Ada 2022 Reference Manual E.1: Partitions](https://www.adaic.org/resources/add_content/standards/22rm/html/RM-E-1.html), Ada 2022
[^13]: [PolyORB User's Guide: Ada Distributed Systems Annex](https://docs.adacore.com/polyorb-docs/html/Ada_Distributed_Systems_Annex_%28DSA%29.html), PolyORB 22

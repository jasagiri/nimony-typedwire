# Hot reload in C

[All languages](../README.md) · Group: Native

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on Linux x86-64 with libpulp 0.3.17 (the openSUSE Leap 16.0 package) and gcc 15.3.0. The program calls into a shared library built with `-fpatchable-function-entry`, and `ulp trigger` patches it while one thread stays in a loop. Reproduce it with `docs/hot-reload/run.sh c`; the program and the script are in [this directory](./), the output in [`c/result.txt`](result.txt).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new code ran; the counter of the patched library and one in `main.c` both went on, and the object kept its value. |
| `new-fields` | no | A patch that declares one more field reads the variable that happens to lie behind the object (1234). |
| `loop-moves-on` | no | New calls ran the new code; the thread already inside the loop went on with the old body. |
| `refuses-misfit` | no | A patch that reads the `int` as a `float` was applied, and printed 7.00649e-45 for the value 5. |
| `way-back` | yes | `ulp trigger --revert-all` made the old code run again with the counter of now. |

At a glance, the partly for new fields is from the documents (shadow variables), not from this run.

Differences from the pages below:

- libpulp did not refuse the changed type. The refusals under Unsafe changes are those of kpatch, Ksplice and libcare.
- `ulp packer` writes the metadata into the patch `.so` itself; `ulp trigger` is given that file.

Not tested: the kernel tools (livepatch, kpatch, Ksplice), which need root on the machine that runs the kernel, shadow variables with them, and libcare.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | patches leave data in place |
| Changed types get new fields | partly | author writes shadow data or conversion code |
| A running loop moves on | no | a function staying on a stack blocks |
| Refuses what does not fit | no | a changed type is applied; kpatch refuses some |
| Way back | yes | patches can be disabled or undone |
| Meant for production | yes | live patching is used for security fixes |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| dlopen and dlclose | official tool | loads new code, new state | POSIX calls that load and unload a shared library; they are building blocks, not a reload tool [^1][^2]. | Current standard POSIX.1-2024; Linux man page dated 2026-05-16 [^1][^2] |
| Linux kernel livepatch | official tool | replaces code, keeps state | Redirects kernel functions to new versions while the kernel runs [^3]. | Part of the kernel documentation, version 7.4.0 shown; page date not shown [^3] |
| kpatch | third party | replaces code, keeps state | Builds a kernel livepatch module from the original and the patched source [^7][^8]. | v0.9.11, 2025-10-28; deprecated from Linux 6.19 in favour of klp-build [^7][^9] |
| Ksplice | third party | replaces code, keeps state | Patches a running kernel, and in Oracle's product also user space, without a reboot [^10][^11]. | Oracle documentation dated August 2026 [^11] |
| libpulp | third party | replaces code, keeps state | Replaces functions of shared libraries in running user processes [^13][^14]. | 0.3.16, 2025-09-29 [^15] |
| libcare | third party | replaces code, keeps state | Patches functions of a running user process from outside through ptrace [^16][^17]. | Newest commit 2020-10-13 [^19] |

## How it works

- C has no reload in the language. A program can load a shared library with dlopen and call it through function pointers [^1].
- For the kernel, livepatch redirects a function with an ftrace handler to the new version [^3].
- Each task switches when none of the changed functions is on its stack [^3].
- kpatch compares the original and the patched build and produces a module that uses livepatch [^7][^8].
- Ksplice compares object code and puts a jump at the start of each replaced function while the machine is stopped for a moment [^10].
- In user space, libpulp and libcare use ptrace to redirect function entry points in a running process [^13][^17].

## Details

- **What is replaced**: A function in livepatch, kpatch, Ksplice, libpulp and libcare [^3][^7][^10][^13][^17]. A whole shared object with dlopen [^1].
- **State**: Running patches replace code and leave data in place; kpatch states that it patches functions, not data [^8][^10]. A library that is really unloaded and loaded again starts with new globals, but unload is not guaranteed [^1][^2].
- **Changed types**: Not automatic. livepatch and kpatch offer shadow variables, which attach new fields to existing objects without changing them; the patch author writes the code [^4][^8]. Ksplice needs code written by a programmer that changes the data while the machine is stopped [^10].
- **Calls and loops in progress**: In livepatch a call in progress finishes in the old version, and a task that never leaves a changed function can keep the patch in transition without end [^3]. Ksplice retries and then gives up if a changed function stays on a stack [^10]. libcare waits until the process leaves the functions [^17].
- **Old and new code together**: livepatch runs old and new versions side by side during the transition, per task [^3]. Ksplice leaves the old code in memory behind a jump [^10].
- **Unsafe changes**: Some cases are refused: kpatch rejects changes to static data at build time [^7], Ksplice aborts if the running code does not match [^10], and libcare fails on unsupported symbol types [^17]. A change of meaning that the tools cannot see is left to the author; the kpatch README warns of crashes and data loss [^7][^8].
- **Way back**: Yes for the patching tools. A livepatch can be disabled or a transition reversed [^3], kpatch can unload a module [^7], Ksplice can undo an update [^10][^12], libpulp reactivates the previous version [^13], and libcare restores the saved code [^18]. Going back after a cumulative livepatch replaced others is not straightforward [^6]. System state changes need extra declarations [^5].
- **Production**: Meant for production: security and stability fixes without a reboot or restart [^3][^11][^14].
- **Platforms**: kpatch: x86-64, ppc64le, arm64, s390, loongarch64 [^7]. Oracle Ksplice: x86_64 and aarch64 [^11]. libcare: tested on old Ubuntu and CentOS releases only [^16].

## Where C is ahead

- Kernel live patching is documented for production systems and switches each task at a safe point [^3].
- The patching tools have a dedicated way to remove a patch and return to the previous code [^3][^13][^18].
- Ksplice and libcare patch a running target from outside, without a reload tool built in from the start [^10][^17].

nimony has a part of this as an [extension](../nimony/README.md#extensions-that-are-not-in-the-pull-request) that is not in its pull request: going back to the version before with `nifexec revert`.

## Where nimony is ahead

- nimony adds fields to a global object automatically; with kpatch the author has to create and handle shadow variables [^8].
- nimony lets a loop continue in the new version under stated conditions; in livepatch a task that stays in a changed function can stall the transition [^3].

## Sources

[^1]: [dlopen(3) Linux manual page](https://man7.org/linux/man-pages/man3/dlopen.3.html), 2026-05-16
[^2]: [dlclose, The Open Group Base Specifications](https://pubs.opengroup.org/onlinepubs/9799919799/functions/dlclose.html), POSIX.1-2024
[^3]: [Livepatch, Linux kernel documentation](https://docs.kernel.org/livepatch/livepatch.html), 7.4.0
[^4]: [Shadow Variables, Linux kernel documentation](https://docs.kernel.org/livepatch/shadow-vars.html)
[^5]: [System State Changes, Linux kernel documentation](https://docs.kernel.org/livepatch/system-state.html)
[^6]: [Atomic Replace and Cumulative Patches, Linux kernel documentation](https://docs.kernel.org/livepatch/cumulative-patches.html)
[^7]: [kpatch repository](https://github.com/dynup/kpatch)
[^8]: [kpatch patch author guide](https://github.com/dynup/kpatch/blob/master/doc/patch-author-guide.md)
[^9]: [kpatch releases](https://github.com/dynup/kpatch/releases), 2025-10-28
[^10]: [Ksplice: Automatic Rebootless Kernel Updates (paper)](https://pdos.csail.mit.edu/papers/ksplice:eurosys.pdf)
[^11]: [Oracle Linux Ksplice User's Guide](https://docs.oracle.com/en/operating-systems/oracle-linux/ksplice-user/), August 2026
[^12]: [Ksplice Uptrack guide (archival)](https://ksplice.oracle.com/uptrack/guide)
[^13]: [libpulp repository](https://github.com/SUSE/libpulp)
[^14]: [SUSE Linux Enterprise Server user space live patching](https://documentation.suse.com/sles/16.1/html/SLES-ulp/index.html), 2026-12-10
[^15]: [libpulp releases](https://github.com/SUSE/libpulp/releases), 2025-09-29
[^16]: [libcare README](https://github.com/cloudlinux/libcare)
[^17]: [libcare internals](https://github.com/cloudlinux/libcare/blob/master/docs/internals.rst)
[^18]: [libcare-ctl documentation](https://github.com/cloudlinux/libcare/blob/master/docs/libcare-ctl.rst)
[^19]: [libcare commits](https://github.com/cloudlinux/libcare/commits/master), 2020-10-13

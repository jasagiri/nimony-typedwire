# Hot reload in COBOL (CICS)

[All languages](../README.md) · Group: Industrial and database

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Not run: it needs z/OS with CICS.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | region data stays; working storage is per run |
| Changed types get new fields | no | no conversion; mismatches can corrupt storage |
| A running loop moves on | no | a running task keeps the old copy |
| Refuses what does not fit | partly | in-use NEWCOPY refused; layouts not checked |
| Way back | partly | only with multi-versioned applications |
| Meant for production | yes | mainframe transaction servers |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| SET PROGRAM PHASEIN | official tool | replaces code, keeps state | Loads a new copy of a program for new requests while running users keep the old copy [^1][^2]. | Part of CICS TS; 6.3 generally available 2025-09-05 [^3]. |
| SET PROGRAM NEWCOPY | official tool | replaces code, keeps state | Loads a new copy only when the program is not in use [^1]. | Same product [^3]. |
| Application multi-versioning on platforms | official tool | replaces code, keeps state | Keeps several versions of an application available at once [^4][^5]. | Documented for CICS TS 5.4 and 5.6 [^4][^5]. |

## How it works

- The new load module is put in the library and an operator or program issues NEWCOPY or PHASEIN [^1].
- With PHASEIN, new requests get the new copy and current users finish on the old one [^1][^2].
- Each run of a program has its own copy of working storage, which is released when the program returns [^6][^7].
- State that lasts between runs is outside the program, for example the COMMAREA or the common work area [^7][^8].

## Details

- **What is replaced**: One program load module, also map sets and partition sets; not Java or bundle installed programs [^1].
- **State**: The region keeps running. Working storage belongs to one run [^6][^7]. COMMAREA, common work area and temporary storage are outside the program [^7][^8].
- **Changed types**: No conversion of records is documented. If the called program expects a longer COMMAREA than the caller passes, it can read or overwrite other storage [^9].
- **Calls and loops in progress**: Running tasks stay on the old copy while they use it [^2][^10]. The switch can happen within one task between two uses of the program [^2].
- **Old and new code together**: Yes: old copy until its use count is zero [^2][^10]. Multi-versioned applications run several versions for as long as they are enabled [^4].
- **Unsafe changes**: NEWCOPY of a program in use is rejected [^1]. A changed record layout is not checked at load; a wrong COMMAREA length can cause a storage violation at run time [^9].
- **Way back**: Multi-versioned applications can route users back to an older version [^4]. For NEWCOPY and PHASEIN no rollback command is not documented in the sources below.
- **Production**: Used on running production regions; multi-versioning is described for upgrades without interrupting service [^5].
- **Platforms**: CICS Transaction Server for z/OS [^3].

## Where COBOL (CICS) is ahead

- Old and new copies of a program serve users side by side with PHASEIN [^1][^2].
- Multi-versioned applications can move users forward and back between versions [^4][^5].
- This is long established production practice on z/OS [^3].

## Where nimony is ahead

- nimony checks a changed global type and refuses unsafe cases; CICS documents no layout check at refresh [^1][^9].
- nimony can add fields to a global object and keep its value [^1].

## Sources

[^1]: [SET PROGRAM (CICS TS 5.5)](https://www.ibm.com/docs/SSGMCP_5.5.0/reference/commands-spi/dfha8_setprogram.html), no date shown
[^2]: [The SET PROGRAM command](https://ibm.com/support/knowledgecenter/en/SSGMCP_5.5.0/applications/deploying/dfhdploy_command_setprog.html), 5.5
[^3]: [CICS Transaction Server for z/OS 6.3 lifecycle](https://www.ibm.com/support/pages/cics-transaction-server-zos630), updated 2026-02-13
[^4]: [Multi-versioning applications: how it works](https://www.ibm.com/docs/en/cics-ts/5.6.0?topic=zos-how-it-works-multi-versioning-applications), 5.6
[^5]: [Multi-versioning applications deployed on platforms](https://www.ibm.com/docs/en/cics-ts/5.4.0?topic=applications-multi-versioning-deployed-platforms), 5.4
[^6]: [Quasi-reentrant task control block](https://www.ibm.com/docs/en/cics-ts/6.x?topic=path-quasi-reentrant-task-control-block-qr-tcb), 6.x
[^7]: [Sharing data in CICS applications](https://www.ibm.com/docs/en/cics-ts/6.x?topic=applications-sharing-data-in-cics), 6.x
[^8]: [Common work area](https://www.ibm.com/docs/en/cics-ts/6.x?topic=applications-common-work-area-cwa), 6.x
[^9]: [DFHSM0102 storage violation on COMMAREA length mismatch](https://www.ibm.com/support/pages/dfhsm0102-storage-violation-x030b-when-commarea-length-mismatch-occurs-cics-linkxctlreturn), 2026-07-21
[^10]: [CEMT SET PROGRAM](https://www.ibm.com/docs/en/cics-ts/6.x?topic=commands-cemt-set-program), 6.x

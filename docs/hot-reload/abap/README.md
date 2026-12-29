# Hot reload in ABAP

[All languages](../README.md) · Group: Industrial and database

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Not run: it needs an SAP system.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | running sessions are not migrated |
| Changed types get new fields | no | mismatch can end in a dump |
| A running loop moves on | unknown | not documented |
| Refuses what does not fit | partly | syntax errors refused; runtime mismatches dump |
| Way back | partly | restore source version, activate again |
| Meant for production | partly | transports into production; sessions may dump |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Activation | language | loads new code, new state | Checks the changed object, makes it the active version and generates a new load [^1][^2]. | Part of the SAP ABAP platform; a release date is not documented in the sources below. |
| Zero Downtime Option | official tool | restarts | Runs old and new release side by side during an upgrade and moves users over [^3]. | Guide for SUM 2.0 SP21, 2024-09-27 [^3]. |

## How it works

- A developer activates the change and the system builds a new load of the program [^1].
- A loaded program belongs to an internal session and lasts as long as that session [^4].
- Third party blogs report that a user who stays in a transaction keeps the old load until restarting it, or gets a dump if the old load was displaced [^5].
- No page read describes changing the code of a running session while keeping its data.

## Details

- **What is replaced**: A program or repository object [^1][^2].
- **State**: Data lives in the internal session and lasts as long as the session [^4]. Moving it to new code is not documented in the sources below.
- **Changed types**: Importing changed dictionary objects may terminate transactions, and a work area that no longer fits can end in a runtime error [^6]. Changed classes in shared memory raise CX_SHM_INCONSISTENT [^7].
- **Calls and loops in progress**: unknown: what a running loop does at activation is not documented in the sources below.
- **Old and new code together**: Old and new loads can exist for a while; a third party source says this can fail with LOAD_PROGRAM_LOST [^5][^8]. Shared memory areas can keep a previous version for readers [^9].
- **Unsafe changes**: A syntax error stops activation [^2]. A runtime mismatch ends in a short dump [^5][^6]. Zero downtime conversion stops if data cannot be converted [^3].
- **Way back**: Version management can restore an earlier source version, which is then an ordinary change [^10].
- **Production**: Changes reach other systems by transport [^10]. SAP advises importing when activity is low [^6].
- **Platforms**: SAP ABAP application server instances on one or more hosts [^11].

## Where ABAP is ahead

- The system can upgrade a whole installation while users move from the old release to the new one [^3].
- Shared memory objects have explicit versions for readers [^9].

## Where nimony is ahead

- nimony switches a running process to new code and keeps its globals and heap; for ABAP the sources describe a new load, not a change to a running session [^1][^4].

## Sources

[^1]: [Saving and activating a program](https://help.sap.com/saphelp_snc700_ehp01/helpdata/en/d1/801a6e454211d189710000e8322d00/content.htm), no date shown
[^2]: [Activation](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/4e/c196756e391014adc9fffe4e204223/content.htm), NetWeaver 7.5.5
[^3]: [Upgrade guide: Zero Downtime Option for SAP S/4HANA](https://help.sap.com/doc/b4e092bbef2a48db867e5b0095a6559a/zdosum20.21/en-US/zdo_sum20_s4hana.pdf), 2024-09-27
[^4]: [ABAP keyword documentation: internal session](https://help.sap.com/doc/abapdocu_752_index_htm/7.52/en-us/abeninternal_session.htm), 7.52
[^5]: [ST22 ABAP programming errors (third party blog)](http://vishalchaudharybasis.blogspot.com/2014/09/st22-abap-programming-errors.html), 2014-09-18
[^6]: [Synchronizing buffers](https://help.sap.com/saphelp_46c/helpdata/en/3d/ad5b8e4ebc11d182bf0000e829fbfe/content.htm), no date shown
[^7]: [ABAP keyword documentation: area classes](https://help.sap.com/doc/abapdocu_751_index_htm/7.51/en-us/abenshm_area_class.htm), 7.51
[^8]: [SAP knowledge base 2385919 (preview)](https://userapps.support.sap.com/sap/support/knowledge/en/2385919), no date shown
[^9]: [CL_SHM_AREA (mirror of ABAP documentation)](https://eduardocopat.github.io/abap-docs/7.54/abenshm_cl_shm_area), 7.54
[^10]: [SAP Learning: customer development](https://learning.sap.com/courses/technical-implementation-and-operation-ii-of-sap-s-4hana-and-sap-business-suite/customer-development-1), no date shown
[^11]: [ABAP keyword documentation: memory organization](https://help.sap.com/doc/abapdocu_753_index_htm/7.53/en-US/abenmemory_organization.htm), 7.53

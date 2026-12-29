# Hot reload in PL/SQL (Oracle)

[All languages](../README.md) · Group: Industrial and database

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Not run: it needs an Oracle database and its licence terms.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | tables stay; package variables are discarded |
| Changed types get new fields | partly | table columns yes, via views and triggers |
| A running loop moves on | no | a running call keeps its code |
| Refuses what does not fit | partly | compile errors; some edition rules |
| Way back | yes | switch edition back, with editions |
| Meant for production | yes | designed for upgrades under load |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Edition-based redefinition | official tool | replaces code, keeps state | Lets a changed version of PL/SQL objects and views exist beside the old one in a new edition [^1]. | Part of Oracle Database; documented in the development guides up to 19c as read [^1]. |
| CREATE OR REPLACE and ALTER PACKAGE COMPILE | language | loads new code, new state | Recompiles a package in place; sessions lose its package state [^2][^3]. | Current in the 26 reference [^4]. |
| RESETTABLE clause | language | loads new code, new state | Marks package state as safe to discard so a session does not get ORA-04068 [^5]. | Documented for release 26 [^5]. |

## How it works

- Without editions, you recompile the package; a session that used it loses its variables and gets ORA-04068 on the next call [^2].
- With editions, you compile the new code in a new edition while sessions in the old edition keep using the old code [^1][^6].
- New sessions use the default edition or choose an edition they may use [^1].
- Tables are not copied; editioning views and crossedition triggers let old and new code read and write the same data [^1].

## Details

- **What is replaced**: A package or other editionable object; tables are not editioned [^1][^3].
- **State**: Table data stays. Package variables are per session and are discarded when the body is recompiled, unless a session stays on an old edition [^2][^6].
- **Changed types**: Adding a table column invalidates only some dependents [^7]. In editions, crossedition triggers move data between old and new columns [^1]. Package variables are not converted [^2].
- **Calls and loops in progress**: A third party author reports that recompiling a busy package waits until current calls end [^8]. With editions the new code is compiled beside the old one [^6].
- **Old and new code together**: Yes with editions, for as long as the old edition is kept [^1]. Without editions only the new version remains.
- **Unsafe changes**: Compile errors leave the unit invalid [^3]. Sessions with state get ORA-04068 [^2]. Some dependencies across editions are not allowed [^9].
- **Way back**: With editions, switch sessions and the default back and drop the new edition [^1][^10]. Data already changed in tables stays.
- **Production**: Editions are made for upgrading an application while it runs [^1].
- **Platforms**: Oracle Database; licensing by edition is not documented in the sources below.

## Where PL/SQL (Oracle) is ahead

- Editions keep old and new code usable at the same time, chosen per session [^1].
- Crossedition triggers keep shared table data consistent between versions [^1].
- There is a documented way to retire or remove the new or old edition [^10].

## Where nimony is ahead

- nimony keeps the value of a global when its code is replaced; Oracle discards package variables on recompile in the same edition [^2].

## Sources

[^1]: [Database Development Guide: editions (19c)](https://docs.oracle.com/en/database/oracle/oracle-database/19/adfns/editions.html), 19c
[^2]: [PL/SQL Language Reference: package state (19c)](https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/package-state.html), 19c
[^3]: [ALTER PACKAGE statement](https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/ALTER-PACKAGE-statement.html), 19c
[^4]: [PL/SQL Language Reference: package state (26)](https://docs.oracle.com/en/database/oracle/oracle-database/26/lnpls/package-state.html), 26
[^5]: [RESETTABLE clause](https://docs.oracle.com/en/database/oracle/oracle-database/26/lnpls/RESETTABLE-clause.html), 26
[^6]: [Edition-based redefinition to avoid ORA-04068 (blog)](https://markhoxey.wordpress.com/2016/09/06/edition-based-redefinition-to-avoid-ora-04068/), 2016-09-06
[^7]: [Schema object dependency](https://docs.oracle.com/en/database/oracle/oracle-database/19/adfns/schema-object-dependency.html), 19c
[^8]: [Changing a package body: the problems (blog)](https://db-oriented.com/2017/12/05/ebr-part-2-changing-a-package-body-the-problems/), 2017-12-05
[^9]: [Development Guide: editions (18c)](https://docs.oracle.com/en/database/oracle/oracle-database/18/adfns/editions.html), 18c
[^10]: [DROP EDITION](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/DROP-EDITION.html), 19c

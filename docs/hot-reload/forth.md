# Hot reload in Forth

[All languages](README.md) · Group: Image based: Lisp, Smalltalk, Forth

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](nimony.md).

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | variables keep values in the image |
| Changed types get new fields | unknown | not documented |
| A running loop moves on | partly | only through a deferred word |
| Refuses what does not fit | no | misuse is an ambiguous condition |
| Way back | partly | MARKER drops later words |
| Meant for production | unknown | not documented |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| DEFER and IS | language | replaces code, keeps state | The action of a deferred word can be changed at any time, and compiled callers follow it [^1][^3][^4]. | Forth 2012 Core extension [^3] |
| MARKER | language | loads new code, new state | Removes a mark and every later definition so a source file can be loaded again [^2][^5]. | Forth 2012 Core extension [^5] |
| Gforth | third party | replaces code, keeps state | A free implementation of the standard with an interactive system [^1]. | 1.0.2, 2026-11-12 [^6] |

## How it works

- You type new definitions into the running system.
- A new definition with the same name does not change words already compiled; they call the old one [^1].
- To change behaviour for existing callers, define the word with DEFER and set it with IS [^1][^4].
- MARKER lets you drop the definitions of a file and load it again [^2].

## Details

- **What is replaced**: One word, or with MARKER all words from a point on [^2][^5].
- **State**: Data stays. Forgetting words does not undo stores to variables [^2].
- **Changed types**: Unknown: not documented in the sources below.
- **Calls and loops in progress**: Unknown: not documented in the sources below.
- **Old and new code together**: Old compiled words keep the old definition; both exist in the dictionary [^1].
- **Unsafe changes**: IS on a word not made by DEFER is an ambiguous condition [^4]. MARKER need not restore structures that still refer to deleted definitions [^5].
- **Way back**: MARKER removes newer definitions, so earlier ones are found again [^5]. Variable contents are not restored [^2].
- **Production**: Unknown: not documented in the sources below.
- **Platforms**: Any system that provides the optional Core extension words [^3][^4].

## Where Forth is ahead

- A word can be replaced on the running system by changing one pointer, with no build step [^1][^4].
- MARKER removes newer code and its dictionary space [^5].

## Where nimony is ahead

- nimony redirects old callers to the new proc; in Forth a redefined word leaves old callers on the old code [^1].
- nimony reaches every proc; Forth callers follow a change only for words declared with DEFER [^1].

## Sources

[^1]: [Gforth Manual, Deferred Words](https://www.complang.tuwien.ac.at/forth/gforth/Docs-html/Deferred-Words.html)
[^2]: [Gforth Manual, Forgetting words](https://www.complang.tuwien.ac.at/forth/gforth/Docs-html/Forgetting-words.html)
[^3]: [Forth 2012, DEFER](https://forth-standard.org/standard/core/DEFER), Forth 2012
[^4]: [Forth 2012, IS](https://forth-standard.org/standard/core/IS), Forth 2012
[^5]: [Forth 2012, MARKER](https://forth-standard.org/standard/core/MARKER), Forth 2012
[^6]: [Gforth tags](https://github.com/forthy42/gforth/tags), 2026-11-12

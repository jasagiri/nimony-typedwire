# Hot reload in MATLAB

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Not run: it needs a licence.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | existing objects are converted in place |
| Changed types get new fields | yes | new properties get default values |
| A running loop moves on | unknown | not documented |
| Refuses what does not fit | partly | some changes raise errors on use |
| Way back | unknown | not documented |
| Meant for production | unknown | state on redeploy not documented |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| Automatic class updates | language | replaces code, keeps state | When a loaded class definition changes, MATLAB reloads it and converts existing objects to the new definition [^1]. | Documented for R2026b [^1]. |
| clear | language | loads new code, new state | Removes functions, classes or variables from memory, which resets persistent variables of a cleared function [^2]. | Documented for R2026b [^2]. |
| MATLAB Production Server archive deployment | official tool |  | An archive can be added to a running server, which watches the auto_deploy folder [^3]. | Documented for R2026b [^3]. |

## How it works

- When a class file changes, MATLAB reloads the class after control returns to the command prompt [^1].
- Existing objects are updated to the latest definition when they are next used in a way that shows the change [^1].
- The pages read do not describe how an edited ordinary function is picked up.

## Details

- **What is replaced**: A class definition [^1]. A deployable archive on the server [^3].
- **State**: Objects stay and are converted. Clearing a function resets its persistent variables [^1][^2].
- **Changed types**: Added properties get their default or an empty value. Removed properties are removed. A changed default is not applied to existing objects [^1].
- **Calls and loops in progress**: unknown: not documented in the sources below. A running function is not cleared from memory by clear [^2].
- **Old and new code together**: MATLAB allows only one definition of a class at a time [^1].
- **Unsafe changes**: Some changes give an error when an object is used, for example making its class abstract. Other invalid definitions leave objects not updated until fixed [^1].
- **Way back**: unknown: not documented in the sources below.
- **Production**: Class updating is documented for developing classes [^1]. Production Server is for production applications, but the pages do not say whether state survives a new archive [^3][^4].
- **Platforms**: Updates can be delayed with an external editor or MATLAB Online [^1].

## Where MATLAB is ahead

- MATLAB updates every existing object of a changed class, including removed properties and superclass changes [^1].
- The update happens by itself when the class file changes, with no reload command [^1].

## Where nimony is ahead

- nimony applies new code to a program that is running and lets a loop go on in the new version. MATLAB applies a class change only after control returns to the prompt [^1].

## Sources

[^1]: [Automatic Updates for Modified Classes](https://www.mathworks.com/help/matlab/matlab_oop/modifying-and-reloading-classes.html), R2026b
[^2]: [clear](https://www.mathworks.com/help/matlab/ref/clear.html), R2026b
[^3]: [Deploy Archive to MATLAB Production Server](https://www.mathworks.com/help/mps/qs/share-a-ctf-archive-on-the-server-instance.html), R2026b
[^4]: [MATLAB Production Server documentation](https://www.mathworks.com/help/mps/), R2026b

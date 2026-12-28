# Can the state change its type while it stays in one place?

> Written for: someone who can read Nim and has seen the video, or only its title, but has not read the code of the live reload (assumed, not asked). Left out: how a reload works inside, which is in `doc/live_reload.md` of the pull request. Time: 3 minutes.

[日本語](README.ja.md) · [Video 15](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263) · [Source](https://github.com/jasagiri/nimony-typedwire/tree/main/examples/live/upgrade)

**Yes, if the state sits in a `Slot`. The new code brings a proc that converts it, and the conversion runs the first time the state is used.**

## On one page

![The steps from top to bottom, beside two lanes that never break: the code in use and the data](figures/story.en.svg)

The left lane is the code: the number is the step whose code new calls reach. The right lane is the data. Both belong to one process, which runs from top to bottom.

| What changes | What stays | Why it can stay |
|---|---|---|
| Accounts count in cents; `step` asks for the new type | The state in `place`: who has how much, and the day | `place` is a `Slot` before and after, so its own type does not change. The type of what is inside is compared by the library |

## Step by step

### 1. Accounts in euros

Accounts in a seq, in euros. The global variable holds only a Slot with the state in it.

### 2. New types, no conversion

New types, in cents. But nobody says how the old state becomes the new one.

<!-- output: diff2 -->
```diff
>   AccountV2 = object
>     name: string
>     cents: int64
>   BankV2 = object
>     day: int
>     accounts: seq[AccountV2]
...
<   let bank = current(place, BankV1)
>   let bank = current(place, BankV2)
...
<   for a in all: line.add ", " & a.name & " " & $a.euros & " euros"
>   for a in all: line.add ", " & a.name & " " & $a.cents & " cents"
```

The state does not fit, so it is not touched. The program runs on.

<!-- source: recorded.txt -->
```
 12.66 | day 19, Ada 12 euros, Bob 7 euros
 13.19 $ nifexec reload nimcache/n/baniocl1g1/baniocl1g1.asm.nif
         applied in 2150.0 ms (build 1585.9 ms, link 561.3 ms, program stopped 2.8 ms)
         changed: step.0.baniocl1g1
         exit code 0
 13.36 | cannot read the state: BadOperation
 14.07 | cannot read the state: BadOperation
```

### 3. Add the conversion

Add the conversion.

<!-- output: diff3 -->
```diff
> proc upgrade(old: BankV1): BankV2 =
>   result = BankV2(day: old.day, accounts: @[])
>   for a in old.accounts:
>     let cents = int64(a.euros) * 100
>     result.accounts.add AccountV2(name: a.name, cents: cents)
...
<   let bank = current(place, BankV2)
>   let bank = current(place, upgrade)
```

Converted once, inside the running program. The days go on where they stopped.

<!-- source: recorded.txt -->
```
 26.03 | cannot read the state: BadOperation
 26.28 $ nifexec reload nimcache/n/baniocl1g1/baniocl1g1.asm.nif
         applied in 1055.9 ms (build 701.0 ms, link 350.4 ms, program stopped 4.4 ms)
         changed: fit.9.I31l8is1
         changed: step.0.baniocl1g1
         exit code 0
 26.73 | day 20, Ada 1200 cents, Bob 700 cents
 27.43 | day 21, Ada 1200 cents, Bob 700 cents
```

## Why it goes on

`current(place, upgrade)` compares the type of the stored state with the one that `upgrade` returns. If they differ and `upgrade` accepts the stored one, it runs once and the result is stored. If nothing fits, an error is raised and the state stays as it was. That is what step 2 shows: the reload was applied, but the program could not read its state until step 3 came.

## Where it ends

- In step 2 the reload itself says `applied`. The program has to handle the error, here with `try` in `main`.
- The state has to be in a `Slot` from the start. This needs the library nimony-typedwire; the pull request does not contain it.
- The outputs are from the recording of the video (macOS arm64). The time at `$` is when the answer came, not when the command was given. Times and counts differ from run to run. Since then step 2 says more than `BadOperation`: `reason(place)` answers `accounts[].euros: the field is gone`.

Numbers such as 05 or 16 are other examples: [01 to 14](https://github.com/jasagiri/nimony/tree/live-examples/examples/live), [15 to 22](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263).

## Check yourself

1. Between step 2 and step 3 the days do not go on. Why not?
<details><summary>Answer</summary><code>step</code> raises before it reaches <code>inc bank.v.day</code>. So nothing is counted, and nothing is lost.</details>

2. `upgrade` stays in the source. Does it run again in every round?
<details><summary>Answer</summary>No. After the first time the stored state has the new type.</details>

3. How does this differ from 14?
<details><summary>Answer</summary>In 14 the program keeps two globals and decides itself when to move. Here there is one <code>Slot</code>, and the library sees when to convert. In both the old type can go with a later reload.</details>

## Run it

It needs a nimony with `nifexec`, which the pull request adds. Then, in a checkout of nimony-typedwire:

```
examples/live/demo.sh <bin directory> upgrade
```

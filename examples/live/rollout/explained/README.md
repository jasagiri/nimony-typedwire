# How do you replace several programs, and get back if the new version is wrong?

> Written for: someone who can read Nim and has seen the video, or only its title, but has not read the code of the live reload (assumed, not asked). Left out: how a reload works inside, which is in `doc/live_reload.md` of the pull request. Time: 3 minutes.

[日本語](README.ja.md) · [Video 17](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263) · [Source](https://github.com/jasagiri/nimony-typedwire/tree/main/examples/live/rollout)

**One after the other. Each answers test questions before it is the next one's turn, and a different answer brings the old version back.**

## On one page

![The steps from top to bottom, beside two lanes that never break: the code in use and the data](figures/story.en.svg)

The lanes are those of the first worker. The left one is its code, with the version as its number, the right one its data and its connections.

| What changes | What stays | Why it can stay |
|---|---|---|
| `tax` and the version name, in one worker at a time | The three connections of the client | Going back is a reload, too, just with the old source |

## Step by step

### 1. Three workers, version 1

Three workers compute a price with tax. A client asks all three, each time for the version and for 9.95 with tax.

### 2. Version 2 rounds differently

Version 2 rounds differently. Give it to one worker after the other.

<!-- output: diff2 -->
```diff
<   VersionAnswer(name: "1")
>   VersionAnswer(name: "2")
...
<   Total(cents: p.cents * 110 div 100)
>   Total(cents: p.cents + (p.cents + 5) div 10)
```

The first one answered 1095, not 1094. It got version 1 back, and the others were never touched.

<!-- source: recorded.txt -->
```
 13.09 | round 33:   v1 1094   v1 1094   v1 1094
 13.49 | round 34:   v2 1095   v1 1094   v1 1094
```

<!-- source: recorded.txt -->
```
 15.11 | round 38:   v2 1095   v1 1094   v1 1094
 15.24 $ ./roll 1 2 ./change.sh 127.0.0.1:7071 127.0.0.1:7072 127.0.0.1:7073
         127.0.0.1:7071 gets version 2
         995 cents: 1094 before, 1095 now
         127.0.0.1:7071 gets version 1
         127.0.0.1:7071: Old, version 1
         127.0.0.1:7072: Old, version 1
         127.0.0.1:7073: Old, version 1
         AllOld: 127.0.0.1:7071 answers differently: question 6 of 20
         exit code 2
 15.52 | round 39:   v1 1094   v1 1094   v1 1094
 15.93 | round 40:   v1 1094   v1 1094   v1 1094
```

### 3. Version 3 computes the same

Version 3 computes the same as version 1.

<!-- output: diff3 -->
```diff
<   VersionAnswer(name: "2")
>   VersionAnswer(name: "3")
...
<   Total(cents: p.cents + (p.cents + 5) div 10)
>   Total(cents: p.cents + p.cents div 10)
```

All three run version 3. The client kept its three connections all the time.

<!-- source: recorded.txt -->
```
 29.38 | round 73:   v1 1094   v1 1094   v1 1094
 29.79 | round 74:   v3 1094   v1 1094   v1 1094
```

<!-- source: recorded.txt -->
```
 34.30 | round 85:   v3 1094   v3 1094   v1 1094
 34.45 $ ./roll 1 3 ./change.sh 127.0.0.1:7071 127.0.0.1:7072 127.0.0.1:7073
         127.0.0.1:7071 gets version 3
         127.0.0.1:7072 gets version 3
         127.0.0.1:7073 gets version 3
         127.0.0.1:7071: Current, version 3
         127.0.0.1:7072: Current, version 3
         127.0.0.1:7073: Current, version 3
         AllNew
         exit code 0
 34.70 | round 86:   v3 1094   v3 1094   v3 1094
 35.10 | round 87:   v3 1094   v3 1094   v3 1094
```

## Why it goes on

Before it changes anything, `roll` asks a worker with the old version, here the first one itself, its 20 questions and keeps the answers. Then it gives the first worker the new version, asks for its version, and compares the new answers with the kept ones. Question 6 is 995 cents: 1094 before, 1095 now. So the first worker gets version 1 again, and the other two are never touched.

## Where it ends

- Until the worker has the old version back, its clients see the new answers: `v2 1095` is in the recording for five rounds.
- Only what is asked is compared. An error that none of the 20 questions shows gets through.
- Needs the library nimony-typedwire; the pull request does not contain it.
- The outputs are from the recording of the video (macOS arm64). The time at `$` is when the answer came, not when the command was given. Times and counts differ from run to run.

Numbers such as 05 or 16 are other examples: [01 to 14](https://github.com/jasagiri/nimony/tree/live-examples/examples/live), [15 to 22](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263).

## Check yourself

1. `roll` ends with `AllOld` and exit code 2. Which version do the three workers have?
<details><summary>Answer</summary>Version 1, all of them. It says that nothing is left half done.</details>

2. Why are the answers compared with those of the old version and not with a list of right answers?
<details><summary>Answer</summary>The question is whether the behavior changed. The version in use is the reference.</details>

3. You want the other rounding on purpose. Does this rollout let you have it?
<details><summary>Answer</summary>Not as it is: a different answer is exactly what it takes back.</details>

## Run it

It needs a nimony with `nifexec`, which the pull request adds. Then, in a checkout of nimony-typedwire:

```
examples/live/demo.sh <bin directory> rollout
```

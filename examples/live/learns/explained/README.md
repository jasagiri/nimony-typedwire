# Can a client that is already connected use a function that is new?

> Written for: someone who can read Nim and has seen the video, or only its title, but has not read the code of the live reload (assumed, not asked). Left out: how a reload works inside, which is in `doc/live_reload.md` of the pull request. Time: 3 minutes.

[日本語](README.ja.md) · [Video 16](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263) · [Source](https://github.com/jasagiri/nimony-typedwire/tree/main/examples/live/learns)

**Yes, with its next request. The server looks up each call in a proc, and that proc has been replaced.**

## On one page

![The steps from top to bottom, beside two lanes that never break: the code in use and the data](figures/story.en.svg)

The left lane is the code of the server: the number is the step whose code new calls reach. The right lane is its data and its connection. The lines of output come from the client, a second process that is not reloaded.

| What changes | What stays | Why it can stay |
|---|---|---|
| `offer` of the server, and the new proc `square` | The client, and its one connection | `offer` is an ordinary proc, called for every request. A table filled at the start would have stayed as it was |

## Step by step

### 1. The server has no `square`

Two programs, one connection. The client also asks for a computation the server does not have.

### 2. Add `square` to the server

Add the computation to the server.

<!-- output: diff2 -->
```diff
> proc square(x: Num): Num {.nimcall, raises.} = Num(n: x.n * x.n)
...
>   of "square": c.answer(1, square)
```

The next request gets its answer. The connection was never closed.

<!-- source: recorded.txt -->
```
 11.28 | 17: twice 12 is 24, nothing is called `square`
 11.51 $ nifexec reload nimcache/n/serz854ct1/serz854ct1.asm.nif
         applied in 982.8 ms (build 599.2 ms, link 372.0 ms, program stopped 11.6 ms)
         changed: offer.0.serz854ct1
         exit code 0
 11.99 | 18: twice 12 is 24, square 12 is 144
 12.69 | 19: twice 12 is 24, square 12 is 144
```

## Why it goes on

`serve` waits for the next request in its old version, as in 09. But for each request it calls `offer`, and that call lands in the new one. The client was not changed at all: it has been asking for `square` from the start and got the reason why not.

## Where it ends

- The types are compared with every call. The side that reads may have more fields than it is sent, but not fewer: a new field in the question is fine for this client, a new one in the answer is refused. For such a change offer the function under another number.
- Needs the library nimony-typedwire; the pull request does not contain it.
- The outputs are from the recording of the video (macOS arm64). The time at `$` is when the answer came, not when the command was given. Times and counts differ from run to run.

Numbers such as 05 or 16 are other examples: [01 to 14](https://github.com/jasagiri/nimony/tree/live-examples/examples/live), [15 to 22](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263).

## Check yourself

1. Which of the two programs was reloaded?
<details><summary>Answer</summary>Only the server. The client runs in the code it was started with.</details>

2. The client gets no answer for `square`. Why does it not stop?
<details><summary>Answer</summary>It gets a reason instead, <code>nothing is called ...</code>, and goes on. Other errors end it.</details>

3. The names are kept in a global table that is filled in `main`. What happens then?
<details><summary>Answer</summary>The reload would not change the table, so <code>square</code> would stay unknown.</details>

## Run it

It needs a nimony with `nifexec`, which the pull request adds. Then, in a checkout of nimony-typedwire:

```
examples/live/demo.sh <bin directory> learns
```

# 状態を置いた場所のまま、型を変えられるか

> 想定読者: Nim を読めて、動画か題名だけを見た人。live reload のコードは読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 差し替えの内部のしくみ (PR の `doc/live_reload.md` にある)。目安: 3 分。

[English](README.md) · [動画 15](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263) · [ソース](https://github.com/jasagiri/nimony-typedwire/tree/main/examples/live/upgrade)

**変えられる。状態を `Slot` に入れておき、新しいコードに変換の手続きを添える。変換は、状態を最初に使うときに走る。**

## 一枚で

![上から下へ順に並べた手順と、途切れない 2 本の帯 (使っているコードと、データ)](figures/story.ja.svg)

左の帯はコードで、数字は「これから呼ぶと、どの段のコードに届くか」。右の帯はデータ。どちらも、上から下まで動き続ける 1 つのプロセスのもの。

| 変わるもの | 残るもの | なぜ残せるか |
|---|---|---|
| 口座の単位がセントになり、`step` は新しい型を求める | `place` の中の状態。誰がいくら持つかと、日数 | `place` の型は前も後も `Slot` のまま。中身の型は、ライブラリが比べる |

## 順に見る

### 1. 単位はユーロ

seq の中の口座。単位はユーロ。大域変数には Slot だけを置き、状態はその中にある。

### 2. 型だけ替え、移し方が無い

セントで持つ新しい型を足す。ただし、古い状態の移し方は書き忘れた。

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

型が合わないので、状態には触らない。プログラムは動き続ける。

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

### 3. 移し方を足す

移し方を書く。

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

動いたまま一度だけ変換された。日数も止まった所から続く。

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

## なぜ続けられるか

`current(place, upgrade)` は、入っている状態の型と、`upgrade` が返す型を比べる。違っていて、`upgrade` が今の型を受け取れるなら、1 回だけ走らせて結果を入れ直す。合うものが無ければエラーになり、状態は元のまま残る。step 2 がその場面で、差し替えは済んだのに、step 3 が来るまで状態を読めなかった。

## どこまでできるか

- step 2 でも、差し替えの返事は `applied` になる。エラーはプログラムが受け止める。ここでは `main` の `try` がそれをしている。
- 状態は最初から `Slot` に入れておく。ライブラリ nimony-typedwire が要り、PR には入っていない。
- 出力は動画の収録そのもの (macOS arm64)。`$` の行の時刻は、打った時でなく、答えが出た時。時間や回数は、動かすたびに変わる。step 2 は収録の後、`BadOperation` だけでなく理由も言うようになった。`reason(place)` の答えは `accounts[].euros: the field is gone`。

05 や 16 のような番号は、ほかの例を指す: [01〜14](https://github.com/jasagiri/nimony/tree/live-examples/examples/live)、[15〜22](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263)。

## 理解度チェック

1. step 2 から step 3 の間、日数が進まないのはなぜか。
<details><summary>答え</summary><code>inc bank.v.day</code> の前でエラーになるから。数えられもしないが、失われもしない。</details>

2. `upgrade` はソースに残る。毎周走るのか。
<details><summary>答え</summary>走らない。1 回目のあとは、入っている状態がもう新しい型だから。</details>

3. 14 とはどこが違うか。
<details><summary>答え</summary>14 は大域変数を 2 つ持ち、いつ移すかもプログラムが決める。ここでは <code>Slot</code> が 1 つで、いつ変換するかはライブラリが見分ける。古い型を外すには、どちらも後の差し替えが要る。</details>

## 動かしてみる

PR で加わる `nifexec` を含む nimony が要る。そのうえで、nimony-typedwire の中で:

```
examples/live/demo.sh <bin directory> upgrade
```

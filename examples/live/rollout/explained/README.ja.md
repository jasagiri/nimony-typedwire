# いくつものプログラムを替え、まちがいなら戻すには

> 想定読者: Nim を読めて、動画か題名だけを見た人。live reload のコードは読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 差し替えの内部のしくみ (PR の `doc/live_reload.md` にある)。目安: 3 分。

[English](README.md) · [動画 17](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263) · [ソース](https://github.com/jasagiri/nimony-typedwire/tree/main/examples/live/rollout)

**1 つずつ替える。次へ進む前に試しの質問をして、答えが違えば古い版に戻す。**

## 一枚で

![上から下へ順に並べた手順と、途切れない 2 本の帯 (使っているコードと、データ)](figures/story.ja.svg)

帯は 1 つ目のワーカーのもの。左がコードで数字は版、右がデータと接続。

| 変わるもの | 残るもの | なぜ残せるか |
|---|---|---|
| `tax` と版の名前。1 度に 1 つのワーカーだけ | クライアントの 3 本の接続 | 戻すのも差し替えの 1 つ。古いソースを入れるだけ |

## 順に見る

### 1. 3 つとも版 1

同じプログラムが 3 つ、税を足している。クライアントは 3 つに、版と「9.95 の税込み」を尋ね続ける。

### 2. 版 2 は端数が違う

版 2 は端数の扱いが違う。1 つずつ配ってみる。

<!-- output: diff2 -->
```diff
<   VersionAnswer(name: "1")
>   VersionAnswer(name: "2")
...
<   Total(cents: p.cents * 110 div 100)
>   Total(cents: p.cents + (p.cents + 5) div 10)
```

1 つ目の答えが 1094 でなく 1095。版 1 に戻され、残りの 2 つには触れていない。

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

### 3. 版 3 は同じ答えになる

版 3 は、版 1 と同じ答えになる。

<!-- output: diff3 -->
```diff
<   VersionAnswer(name: "2")
>   VersionAnswer(name: "3")
...
<   Total(cents: p.cents + (p.cents + 5) div 10)
>   Total(cents: p.cents + p.cents div 10)
```

3 つとも版 3 になった。クライアントの 3 本の接続は、ずっとつながったまま。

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

## なぜ続けられるか

`roll` は、替える前に、古い版のワーカー (ここでは 1 つ目自身) に 20 問を尋ねて、答えを取っておく。それから 1 つ目に新しい版を渡し、版の名前を確かめ、新しい答えを取っておいた答えと比べる。6 つ目の質問は 995 セントで、前は 1094、今度は 1095。そこで 1 つ目は版 1 に戻され、残りの 2 つには触れない。

## どこまでできるか

- 古い版に戻し終わるまでは、そのワーカーのクライアントに新しい答えが見える。収録でも `v2 1095` が 5 周続いている。
- 比べるのは、質問したことだけ。20 問に表れないまちがいは通ってしまう。
- ライブラリ nimony-typedwire が要り、PR には入っていない。
- 出力は動画の収録そのもの (macOS arm64)。`$` の行の時刻は、打った時でなく、答えが出た時。時間や回数は、動かすたびに変わる。

05 や 16 のような番号は、ほかの例を指す: [01〜14](https://github.com/jasagiri/nimony/tree/live-examples/examples/live)、[15〜22](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263)。

## 理解度チェック

1. `roll` が `AllOld`、終了コード 2 で終わった。3 つのワーカーの版は。
<details><summary>答え</summary>3 つとも版 1。途中のまま残ったものは無い、という意味になる。</details>

2. 正解の一覧でなく、古い版の答えと比べるのはなぜか。
<details><summary>答え</summary>知りたいのは「振る舞いが変わったか」なので、今使っている版が基準になる。</details>

3. 端数の扱いを、わざと変えたいときは。
<details><summary>答え</summary>このままでは入らない。答えが違うものを戻す仕組みだから。</details>

## 動かしてみる

PR で加わる `nifexec` を含む nimony が要る。そのうえで、nimony-typedwire の中で:

```
examples/live/demo.sh <bin directory> rollout
```

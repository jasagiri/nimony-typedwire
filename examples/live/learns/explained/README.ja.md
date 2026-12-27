# つながったままのクライアントが、新しい関数を使えるか

> 想定読者: Nim を読めて、動画か題名だけを見た人。live reload のコードは読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 差し替えの内部のしくみ (PR の `doc/live_reload.md` にある)。目安: 3 分。

[English](README.md) · [動画 16](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263) · [ソース](https://github.com/jasagiri/nimony-typedwire/tree/main/examples/live/learns)

**使える。次の問い合わせから使える。サーバーは呼び出しのたびに手続きの中を探し、その手続きが替わっているから。**

## 一枚で

![上から下へ順に並べた手順と、途切れない 2 本の帯 (使っているコードと、データ)](figures/story.ja.svg)

左の帯はサーバーのコードで、数字は「これから呼ぶと、どの段のコードに届くか」。右の帯はサーバーのデータと接続。出力の行は、差し替えない別のプロセス、クライアントのもの。

| 変わるもの | 残るもの | なぜ残せるか |
|---|---|---|
| サーバーの `offer` と、新しい手続き `square` | クライアントと、その 1 本の接続 | `offer` は普通の手続きで、問い合わせのたびに呼ばれる。起動時に作った表なら、古いままだった |

## 順に見る

### 1. `square` が無い

2 つのプログラムが 1 本の接続で話す。クライアントは、サーバーに無い計算も頼んでいる。

### 2. `square` を足す

サーバーにその計算を足す。

<!-- output: diff2 -->
```diff
> proc square(x: Num): Num {.nimcall, raises.} = Num(n: x.n * x.n)
...
>   of "square": c.answer(1, square)
```

次の問い合わせから答えが返る。接続は一度も切れていない。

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

## なぜ続けられるか

09 と同じく、`serve` は古い版のまま次の問い合わせを待つ。ただし、1 件ごとに `offer` を呼び、その呼び出しは新しい版に届く。クライアントは何も変えていない。最初から `square` を頼み続け、そのたびに「無い」という理由を受け取っていた。

## どこまでできるか

- 型は呼び出しのたびに比べる。読む側の欄が、送られてくるより多いのはよいが、少ないと断られる。だから、サーバーが問いの型に欄を足しても、このクライアントの呼び出しは通るが、答えの型に足すと断られる。そういう変更は別の番号で出す。
- ライブラリ nimony-typedwire が要り、PR には入っていない。
- 出力は動画の収録そのもの (macOS arm64)。`$` の行の時刻は、打った時でなく、答えが出た時。時間や回数は、動かすたびに変わる。

05 や 16 のような番号は、ほかの例を指す: [01〜14](https://github.com/jasagiri/nimony/tree/live-examples/examples/live)、[15〜22](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263)。

## 理解度チェック

1. 差し替えたのは、2 つのプログラムのどちらか。
<details><summary>答え</summary>サーバーだけ。クライアントは起動したときのコードのまま。</details>

2. `square` の答えが無くても、クライアントが止まらないのはなぜか。
<details><summary>答え</summary>代わりに「そういう名前は無い」という理由が返り、それを受けて続けるから。ほかのエラーなら終わる。</details>

3. 名前の一覧を `main` で大域変数の表に入れていたら。
<details><summary>答え</summary>差し替えても表は変わらず、<code>square</code> は知らないままになる。</details>

## 動かしてみる

PR で加わる `nifexec` を含む nimony が要る。そのうえで、nimony-typedwire の中で:

```
examples/live/demo.sh <bin directory> learns
```

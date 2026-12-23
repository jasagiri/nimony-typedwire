# nimony-typedwire

nimony のプログラムどうし、または同じプログラムの新旧の版どうしで、型の付いた値を渡すライブラリ。

つないだ直後に互いの型の構造を見せ合い、合わなければ、値を 1 つも送らずに両方が理由を知る。

| 相手の型 | どうなるか |
|---|---|
| 同じ | そのまま読む (`Same`) |
| 受け取る側に欄や enum の値が増えた、順番が変わった | 名前で読む。無い欄は型の既定値 (`Grown`) |
| 欄が消えた、型が変わった | 断る (`Differs`)。`migrate` を渡してあれば、それを通す |

`std/channels` もストリーム越しに値を送れるが、メモリの中身をそのまま送るので、型の照合をせず、`string` や `seq` を含む型は扱わない。

## 試す

```sh
./test.sh <nimony>        # 試験と、版の違う 2 つのプログラムの通信 7 通り
./test.sh <nimony> n      # ネイティブ生成 (Linux x86-64)
```

手で動かすとき (`<nimony>` は nimony の実行ファイル):

```sh
<nimony> c -o:/tmp/server examples/server.nim
<nimony> c -o:/tmp/client examples/client.nim
/tmp/server 3 7070                  # 版 3 のサーバ。3only にすると古い版を断る
/tmp/client 1 127.0.0.1:7070        # 別の端末で、版 1 のクライアント
```

別の機械とつなぐときは、クライアントのアドレスを変えるか、`ssh -L 7070:127.0.0.1:7070 <機械>` で転送する。**暗号化も認証も無く、例のサーバは全部のネットワークで待ち受ける。** 信頼できない網では ssh の転送か TLS のストリームを使う。

## 使い方

```nim
import typedwire          # nimony に --path:<このリポジトリ>/src を渡す

func upgrade(old: JobV2): JobV3 = ...

var k = openLink[Answer, JobV3, JobV2](r, w, upgrade)   # 送る型, 受け取る型, 古い型
if k.refusal.len > 0: echo k.refusal
var j = default(JobV3)
while recv(k, j): send k, Answer(...)
```

`r`・`w` は `std/streamio` の `connect`・`openStreams`・`pipe` が返すもの。`upgrade` の引数と戻り値の型はコンパイラが確かめる。古い型より前の版も、古い型として読めれば通る (版 1 → 版 2 → `upgrade` → 版 3)。

通信を使わず、`shapeOf`・`compare`・`toBytes`・`fromBytes` だけでも使える (状態をファイルに残す、新しいプロセスに引き継ぐ)。

## 動いているプログラムの状態を、次の版へ渡す

`nifexec` (nimony の HCR) は、同じ名前の型が変わった差し替えを断る。古い型の値がどこに残っているか分からないため。そこで状態の型は版ごとに名前を分け、大域変数には `Slot` だけを置く。

```nim
import typedwire/slots

type State = StateV2                          # 前の版では StateV1
proc upgrade(old: StateV1): StateV2 = ...
var place = Slot()

proc step() =
  let s = current(place, upgrade)             # 最初の 1 回だけ変換する
  inc s.v.ticks
```

- 欄が増えただけなら `upgrade` は要らない (`current(place, State)`)。古い型の宣言も消してよい。
- 合わない版に差し替えると `BadOperation` が上がり、状態は元のまま残る。合う版に差し替えれば続きから動く。
- 状態の中で使う型も、変えるなら名前を変える (`Item` → `Thing`)。
- `current` が返す箱は毎回取り直す。変換の後に古い箱へ書いても、状態には届かない。
- `Slot` に錠は無い。ほかの大域変数と同じように守る。
- `save`・`restore` で、新しいプロセスやファイルへ渡せる (差し替えでは変わらない、戻らないループを変えるとき)。

## 構成

- `src/typedwire/shape.nim`: 型の構造を文字にする、2 つの構造を比べる、指紋
- `src/typedwire/wire.nim`: 値とバイト列。どの機械でも little endian、詰め物なし
- `src/typedwire/link.nim`: 接続と照合
- `src/typedwire/slots.nim`: 型の変わる状態の置き場
- `src/typedwire/identity.nim`: 実行時の型の見分け (内部)

## 制限

- 扱う型は bool・char・整数・小数・string・穴の無い enum・seq・array・object・tuple。`ref`・`ptr`・手続き・`set` はコンパイルが通らない。
- 構造だけを比べる。名前と型が同じまま意味を変えた欄 (秒からミリ秒など) は見分けられない。名前を変える。
- 数の幅の違い (int32 と int64) は断る。
- 渡せる `migrate` は 1 つ。
- 切れた接続のやり直し・再送・生死の確認は無い。
- 差し替えの試験 (`tests/live.sh`) は、手元の nimony の枝 (`hcr-execute-1223`) の `nifexec` が要る。本家にはまだ無い。Linux x86-64 だけ。

## 確かめた環境 (2026-12-23)

- Linux x86-64: `nimony c` と `nimony n`
- macOS arm64: `nimony c`
- macOS arm64 と Linux x86-64 の間 (両方向、`ssh` の転送)

壊れた入力の試験 (`tests/tversions.nim`) は、値の全部の長さでの切断、1 バイトずつの 4 通りの置き換え、終わらない入れ子、不正な構造の文字列を通す。

## ライセンス

Apache License 2.0。

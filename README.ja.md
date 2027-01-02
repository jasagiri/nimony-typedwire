# nimony-typedwire

[English](README.md) | 日本語

nimony のプログラムどうし、または同じプログラムの新旧の版どうしで、型の付いた値を渡すライブラリ。

差し替え (live reload) と組み合わせると、**動いているプログラム**の型を変えられる。欄を消す・型を変える・別の object に移すことが、`seq` の中の値でもでき、プログラムは状態を保ったまま続く。[下の節](#動いているプログラムの状態を次の版へ渡す)を参照。

つないだ直後に互いの型の構造を見せ合い、合わなければ、値を 1 つも送らずに両方が理由を知る。

| 相手の型 | どうなるか |
|---|---|
| 同じ | そのまま読む (`Same`) |
| 受け取る側に欄や enum の値が増えた、順番が変わった | 名前で読む。無い欄は型の既定値 (`Grown`) |
| `case` の枝が増えた | そのまま読める。古い値は古い枝のまま (`Grown`) |
| 欄か枝が消えた、型が変わった | 断る (`Differs`)。`migrate` を渡してあれば、それを通す |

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
{.feature: "assumeSync".}                    # 大域変数を使うのは 1 つのスレッドだけ

type State = StateV2                          # 前の版では StateV1
proc upgrade(old: StateV1): StateV2 = ...
var place = Slot()

proc step() {.raises.} =
  let s = current(place, upgrade)             # 最初の 1 回だけ変換する
  inc s.v.ticks
```

- 欄が増えただけなら `upgrade` は要らない (`current(place, State)`)。古い型の宣言も消してよい。増えた欄には既定値が入る。変換の書き忘れに気づけるように、最初の 1 つを `unconverted(place)` が答える。
- 合わない版に差し替えると `BadOperation` が上がり、状態は元のまま残る。どの欄が合わないかは `reason(place)` が答える (`accounts[].euros: the field is gone`)。合う版に差し替えれば続きから動く。
- 状態の中で使う型も、変えるなら名前を変える (`Item` → `Thing`)。
- `upgrade` が受ける型そのものの値は、新しい型として読める場合でも必ず `upgrade` を通る。
- `current` が返す箱は毎回取り直す。古い箱を誰かが持っている間は変換せず `BadOperation` を上げる。そこへ書いた値が失われるため。箱は、取り出した手続きが終わると離れる。
- `case` を持つ object も同じように変換できる。枝が増えただけなら `upgrade` は要らない。枝が消えたか分かれたときは要り、中の `case` に `else` を書かなければ、コンパイラが古い枝の書き忘れを止める。2 つの型はどちらも閉じたままで、外から枝を足すことはしない。
- `Slot` に錠は無い。ほかの大域変数と同じように守る。
- `save`・`restore` で、新しいプロセスやファイルへ渡せる (差し替えでは変わらない、戻らないループを変えるとき)。

[`examples/live`](examples/live) に、差し替えて試せるプログラムが 3 つと、それを順に行う台本がある。1 つは状態を変換する。

## 計算を頼む

名前・版・型で、別のプログラムに計算を頼む。

```nim
import typedwire/calls

proc offer(c: var Call) {.passive.} =          # 頼まれる側
  case c.name
  of "move":
    c.answer(1, moveHere)                      # proc (x: Scene): Moved {.nimcall, raises.}
    c.answer(2, moveOnGpu)
  else: discard
serveCalls(r, w, offer)

var k = openCalls(r, w)                        # 頼む側
call(k, "move", 2, scene, moved)
```

- 引数と答えの型は、計算を動かす前に照合する。読む側の欄は、送られてくるものより多くてよいが、少ないのはいけない。たとえば、答えに足された欄を知らない呼び手は断られる。理由は `reason(k)` で読める。
- 版は意味の版。型が同じまま計算の中身を変えたときに、書く人が上げる。
- `offer` が表でなく手続きなのは、差し替え (HCR) で新しい計算をその場で足せるようにするため。つないだままの相手も、次の `call` から頼める (`tests/live.sh`)。`.passive` なのは、その呼び出しが新しい版への境目になるため。普通の手続きの差し替えは、どの仕組みでもできるとは限らない。
- 切れたときに自動でやり直さない。動いたかどうかは、頼む側には分からない。

## 複数の機械に、新しい版を 1 台ずつ入れる

順に替えている間は、新旧の機械が話し合う。どちらの側を先に替えるかを、`growth` が型から答える。どの機械にも触らないうちに分かる。

```nim
import typedwire/growth

let g = growth(Ask1, Answer1, Ask2, Answer2)   # 問いと答え、古い型と新しい型
echo g.order, ": ", g.why
```

| 変更 | `order` |
|---|---|
| 問いに欄を足す | `ServersFirst` (答える側が先) |
| 答えに欄を足す | `ClientsFirst` (頼む側が先) |
| 両方に足す、欄の型を変える | `SideBySide`: 両方の版を並べて出し、頼む側を移してから、古い版を消す |
| 欄の順だけ | `AnyOrder` |

`rollout` は 1 台を替え、どの版で動いているかを尋ね、何も替えないうちに古い版の機械に答えさせておいた問いを、もう一度出す。答えが合ったときだけ次の機械へ進む。違えば、替えた機械をすべて古い版へ戻す。

```nim
import typedwire/rollout

proc change(address, version: string): Change {.nimcall.} =      # その版を機械へ届ける
  changedBy("./change " & address & " " & version, brief = @["versionHere", "tax", "offer"])
proc same(ask: Price; old, new: Total): bool {.nimcall.} = old.cents == new.cents

var r = newRollout(@["a:7072", "b:7072"], old = "1", new = "2")
roll r, "tax", 1, prices, same, change
echo r.outcome, ": ", r.why                                     # AllNew、AllOld、Stopped
```

- `change` は使い手のコマンド (たとえば ssh 越し) で、最後に `nifexec reload` を呼ぶ。どの機械も、接続からコードを受け取らない。
- 働き手は `of VersionCall: c.answer(1, versionHere)` で自分の版を答える。だから途中で切れても、もう一度始めれば続きから進む。
- 分からないこと (答えが無い、古いコードの一部が動き続ける、戻すのを断られた) があれば止まり、残りの機械には触らず、どの機械がどの版かを知らせる。
- `brief` には、すぐ終わる手続きを書く。`nifexec` は、まだ動いている手続きと、スタックに残った番地とを見分けられない。ここに無い手続きが古いまま動いているかもしれないときは止まる。戻らないループのある手続きを書いてはいけない。
- 2027-01-01 から `nifexec` が差し替えるのは、プログラムが `std/livereload` の `maybeHotCodeReload` を呼んだときだけで、2 秒のうちに呼ばないプログラムは断る。働き手は、これを呼ぶだけの仕事を別に持つ。そうしないと、誰も尋ねない間は新しい版を断ってしまう ([roll_worker.nim](examples/roll_worker.nim))。計算がそれより長く全部のスレッドを使っていると、この仕事に番が回らない。
- 全体変数に欄を足した後は、**戻れないことがある**。欄を消す差し替えを `nifexec` が断るため。そのときは、欄を残して計算だけ元に直した版を出す。
- **最初の 1 台には、本物の仕事をしていない機械を置く。** 新しい版が入ってから答えを比べ終わるまで (違ったときは古い版に戻るまで) の間、その機械を呼んだ人には、正しくても誤っていても新しい版の答えが返る。動いている計算で試すと、`rollout` が気づいて戻したのに、合計は誤っていた。
- 問いはどの版にも出すので、2 回動いてよい計算に限る。問いに現れない違いには気づかない。`examples/roll.nim` でも、丸め方の違いが出るのは末尾の数字の半分だけ。

全体は `examples/roll.nim` と `examples/roll_worker.nim`。`tests/roll.sh` は、クライアントが 3 つの働き手につないだまま、良い版と悪い版を合わせて 10 通り入れる。

## 時刻の合わない相手とは組まない

一緒に働く前と、働いている間に、相手の時計との差を確かめる。合わなければ理由を付けて断る。時計は直さない。直すのは時刻同期のサービスの仕事。

```nim
var clocks = Clocks(limit: 250 * Millisecond)   # 許す差
checkClock k, clocks                            # 合わなければ BadOperation、理由は reason(k)
```

| 断るとき | 理由の例 |
|---|---|
| 差が `limit` を越える | `the clock of the peer is 601 ms ahead, more than the 250 ms allowed` |
| 前に確かめた後で、どちらかの時計が動かされた | `the clock of the peer jumped by -1401 ms` |
| 往復が遅くて、合っていると言い切れない | `cannot tell whether the clocks agree up to 250 ms: the answer took 600 ms` |
| 相手が時刻を答えない (古い版) | `nothing is called `typedwire.clock`` |

- 時計は途中でも動くので、**仕事の区切りごとに呼び直す**。`examples/spread.nim` は 1 区間ごとに確かめ、合わなければその答えを使わず、ほかの機械に回す。
- 頼む側が相手を選ぶ。頼まれる側からは断らない。
- どちらの時計が正しいかは分からない。全部の相手に断られたら、手元の時計を疑う。
- `serveCalls` は、書かなくても `typedwire.clock` に答える。この名前は使わない。
- 実機 (2026-12-23): 時計が進んでは戻る WSL2 に 60 回つなぎ、57 回は入口で断り、3 回は組んだ後に外した。

## GPU へ渡す

```nim
import typedwire/device                        # nimony c だけ

var d = openDevice()
let k = prepare[Body, Vec](d, """
  void each(global const In *x, global Out *y) { ... }""")
let moved = run(d, k, bodies)                  # seq[Body] -> seq[Vec]
```

`In` と `Out` の C の宣言は Nim の型から作り、大きさが違えばカーネルのコンパイルが止まる。渡せるのは整数・小数・配列とその object。`bool`・`string`・`seq` は理由を付けて断る。

OpenCL を使うので、NVIDIA・Apple・Intel の GPU で同じコードが動く。GPU の試験 (`tests/tdevice.nim`) は次で通る。

| GPU | 環境 | 小数の割り算と平方根 |
|---|---|---|
| NVIDIA RTX 2000 Ada (ドライバー 620.85.02) | Linux x86-64 | CPU と同じ丸め |
| Apple M2 | macOS arm64 | CPU と同じ丸め |
| Intel Iris Xe (intel-compute-runtime 26.44) | Linux x86-64 | 約束されない。小数で使う核は断る |

Linux では `libOpenCL` と GPU のドライバーが要る。AMD の GPU では試していない。

例 `examples/compute_server.nim` を `-d:gpu` で組むと、別の機械から頼まれた計算を GPU で行う。

## 違う機械で分け合う

`examples/spread.nim` は、1 つの探索を何台かに分ける。終わった機械が次を取りに来るので、速い機械が多く受け持つ。消えた機械の分は、ほかが引き継ぐ。

```sh
<nimony> c -d:release -d:gpu -o:worker examples/spread_worker.nim   # GPU の無い機械では -d:gpu を外す
<nimony> c -d:release -o:spread examples/spread.nim
ssh -L 7072:127.0.0.1:7072 <機械> ./worker 7072 &                   # 127.0.0.1 だけで待つ
./spread 1000 127.0.0.1:7072 127.0.0.1:7073                         # 10 億まで
```

NVIDIA RTX 2000 Ada・Apple M2・Intel Iris Xe の GPU と、macOS・WSL2 の CPU で、100 億までを 16.7 秒で分け合った (2026-12-23)。答えが機械によらないのは、整数だけの計算だから。小数では機械ごとに丸めが違いうる。

引き継いでよいのは、2 回動いても害の無い計算だけ。切れた相手がその分を終えていたかは、頼む側には分からない。

## 速さと限界 (2026-12-23)

8 スレッドの Linux x86-64 (第 11 世代 Core、Iris Xe)、同じ機械の中の TCP、`nimony c -d:release`。`bench/scale.sh` で 1 点 2 秒ずつ測った。

| 頼み方 | 結果 |
|---|---|
| 16 バイト、接続 1 本 | 毎秒 6.5 万回、中央値 14 µs、99% 点 19 µs |
| 16 バイト、頼む側 16 プロセス・頼まれる側 1 プロセス | 毎秒 19 万回 (これ以上は増えない) |
| 1 MB / 16 MB の往復 | 0.9 ms / 19 ms |
| 2.8 ms の計算、1・2・4・8 組のプロセス | 毎秒 353・707・1411・2684 回 (呼ばずに手元で 8 プロセス並べると 2790) |
| 型が違い、読み替えて受ける | 中央値 28 µs (往復が 2 回になる) |

- **重い計算は、頼まれる側のプロセスを増やして並べる。** 1 プロセスに 8 本同時に頼むと、毎秒 360〜1640 回の間でぶれた。プールのスレッドが、溜まった仕事をまとめて取り、順に動かすため。
- object の `seq` は 340〜480 MB/s。数だけの `seq` と `string` は 10 GB/s 以上なので、大きいデータは `seq[float32]` のように並べる。
- 1 回に送れる長さは既定で 16 MB (`maxFrame`)。

## ほかの言語の差し替え

[docs/hot-reload](docs/hot-reload/README.ja.md) は、nimony の差し替えと、ほかの 71 言語の同じ機能を比べた文書。全部を 1 枚で比べる表と、言語ごとに出典を付けた 1 枚ずつ (英語) がある。62 言語は実際に動かして確かめ、そのプログラムも置いた。

## 構成

- `src/typedwire/shape.nim`: 型の構造を文字にする、2 つの構造を比べる、指紋
- `src/typedwire/variants.nim`: `case` を持つ object の枝
- `src/typedwire/wire.nim`: 値とバイト列。どの機械でも little endian、詰め物なし
- `src/typedwire/link.nim`: 接続と照合
- `src/typedwire/calls.nim`: 計算を頼む・引き受ける
- `src/typedwire/clocks.nim`: 時計が合っているかの判定
- `src/typedwire/clstruct.nim`・`device.nim`: 型から OpenCL C の宣言を作る、GPU で動かす。小数は CPU と同じ意味にする (融合しない。正しい丸めを約束しない GPU は、小数の割り算を含む核を断る)
- `src/typedwire/frames.nim`: 長さ付きの電文 (内部)
- `src/typedwire/growth.nim`: どちらの側の型を先に替えるか
- `src/typedwire/rollout.nim`: 新しい版を 1 台ずつ入れる
- `src/typedwire/slots.nim`: 型の変わる状態の置き場
- `src/typedwire/identity.nim`: 実行時の型の見分け (内部)

## 制限

- 扱う型は bool・char・整数・小数・string・穴の無い enum・seq・array・object・tuple。object は `case` を持てる (入れ子も、選択子に名前が無いものも)。ただし選択子が range か整数のもの、継承元の object にある `case`、名前の無い `case` が 2 つ以上のもの、枝の組み合わせが 1024 を超えるものは、コンパイルが通らない。`ref`・`ptr`・手続き・`set` はコンパイルが通らない。
- 2027-01-01 より前の typedwire は `case` を知らないので、構造を読めずに断る。`case` の無い型は、構造もバイト列も前と同じ。
- 構造だけを比べる。名前と型が同じまま意味を変えた欄 (秒からミリ秒など) は見分けられない。名前を変える。
- 数の幅の違い (int32 と int64) は断る。
- 渡せる `migrate` は 1 つ。
- 計算の型の照合は指紋 (FNV-1a、64 ビット) の一致から始める。悪意のある相手を防ぐものではない。
- big endian の機械では試していない。使う GPU は 1 台だけで、GPU のある最初の OpenCL プラットフォームの 1 台目。
- 切れた接続のやり直し・再送・生死の確認は無い。
- `serveCalls` は、60 秒 (`idleMs`) のあいだに答えを受け取って次の依頼を送り終えない接続を `TimeoutError` で切る。黙った接続がファイル記述子を使い切り、ほかの相手に答えられなくなるため。計算の時間は数えない。つないだままにしたい側は、ときどき `checkClock` を呼ぶ。`openLink` には期限が無いので、使う側が `renew` で付ける。
- 差し替えの試験 (`tests/live.sh`、`tests/roll.sh`) と `rollout` は、`nifexec` (差し替え) のある nimony が要る。本家には[提案の段階](https://github.com/nim-lang/nimony/pull/3651)で、まだ入っていない。Linux x86-64 と macOS arm64。

## 確かめた環境 (2026-12-23)

- Linux x86-64: `nimony c` と `nimony n`
- macOS arm64: `nimony c`。試験は `nimony n` でも通る (2027-01-01)
- GPU: 「GPU へ渡す」の表 (NVIDIA は 2026-12-24)
- Linux から頼み、Mac の CPU と GPU が答える (`ssh` の転送)
- macOS arm64 と Linux x86-64 の間 (両方向、`ssh` の転送)
- 差し替え (`tests/live.sh`。`examples/live/demo.sh`: 2026-12-27、`tests/roll.sh` は 2026-12-26、働き手はすべて 1 台の中): Linux x86-64 と macOS arm64
- WSL2 (Ubuntu 24.04) では、Linux で組んだ `examples/spread_worker.nim` だけを動かした

ファジング (`tests/fuzz.sh`、macOS): 型の構造の文字列は 5 文字までの総当たり (27 文字種)、そのほか 5 つの対象に 200 万件ずつ流し、最後の版の発見は 0 (2027-01-01)。変異検査は、`case` に対応する前の版で 549 件で検出 451・生存 63・コンパイル不能 35 (Linux、`slots.nim` を除く)。

壊れた入力の試験 (`tests/tversions.nim`) は、値の全部の長さでの切断、1 バイトずつの 4 通りの置き換え、終わらない入れ子、不正な構造の文字列を通す。

## nimony-fleet と商用サポート

typedwire は 2 つのプログラムをつなぐ。**nimony-fleet** は、その上に作った、同じ作者のプロプライエタリのライブラリで、たくさんの仕事を種類の違う機械と演算装置に分ける。

- CPU、GPU、Android の電話のアクセラレータが、同じ仕事を分け合う。macOS・Linux・Android で動かした。GPU は、NVIDIA (RTX 2000 Ada)・Apple (M2)・Intel (Iris Xe) を OpenCL と Vulkan で、電話 2 台 (Mali-G78・PowerVR) を Vulkan で動かした。
- 消えた機械の仕事は、ほかが引き継ぐ。2 回動いては困る仕事は、動いたかもしれないときには渡し直さない。
- 整数の仕事と、CPU と GPU について決めた規則の中の小数の仕事は、どの機械でも同じ答えになる。

まだ公開していない。種類の違う機械で計算するこの領域について、商用サポートを検討しており、そのための資金の提供を受け付けたい。まだ何も提供していない。助成は歓迎する。共同開発は、権利の取り決めに多くの時間を割けないので、受けられる場合は少ない。受託開発はしていない。使いたい方、資金面で協力できる方は、何をどの機械で動かしたいかを、このリポジトリの issue で知らせてほしい。issue は公開なので、秘密の内容は書かないこと。

typedwire を使うのに nimony-fleet は要らない。

## 支援

このライブラリを含むオープンソースの活動は、[GitHub Sponsors](https://github.com/sponsors/jasagiri) から支援できる。

## ライセンス

MIT License。

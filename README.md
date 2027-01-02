# nimony-typedwire

English | [日本語](README.ja.md)

A library that passes typed values between nimony programs, or between the old and the new version of one program.

With live reload it lets the types of a **running** program change: fields may go, change their type or move into another object, also inside a `seq`, and the program goes on with its state. See [below](#hand-the-state-of-a-running-program-to-its-next-version).

Right after connecting, both ends show each other the structure of their types. If the types do not fit, not a single value is sent and both ends know why.

| The peer's type | What happens |
|---|---|
| the same | read as it is (`Same`) |
| the reader has more fields or enum values, or another order | read by name; a missing field gets the default of its type (`Grown`) |
| its `case` got a new branch | read as it is; old values have the old branches (`Grown`) |
| a field or a branch is gone, or has another type | refused (`Differs`), unless a `migrate` was given: then the value goes through it |

`std/channels` can send values over a stream too, but it sends the memory as it is: it does not compare the types, and it does not take types that contain a `string` or a `seq`.

## Try it

```sh
./test.sh <nimony>        # the tests, and 7 conversations between programs of different versions
./test.sh <nimony> n      # native code generation (Linux x86-64)
```

By hand (`<nimony>` is the nimony executable):

```sh
<nimony> c -o:/tmp/server examples/server.nim
<nimony> c -o:/tmp/client examples/client.nim
/tmp/server 3 7070                  # a server of version 3; 3only refuses older versions
/tmp/client 1 127.0.0.1:7070        # in another terminal: a client of version 1
```

To reach another machine, change the address the client gets, or forward the port with `ssh -L 7070:127.0.0.1:7070 <machine>`. **There is no encryption and no authentication, and the example server listens on all networks.** On a network you do not trust, use an ssh tunnel or a TLS stream.

## Usage

```nim
import typedwire          # pass --path:<this repository>/src to nimony

func upgrade(old: JobV2): JobV3 = ...

var k = openLink[Answer, JobV3, JobV2](r, w, upgrade)   # type to send, type to receive, older type
if k.refusal.len > 0: echo k.refusal
var j = default(JobV3)
while recv(k, j): send k, Answer(...)
```

`r` and `w` are what `connect`, `openStreams` and `pipe` of `std/streamio` return. The compiler checks the parameter and the result type of `upgrade`. A version older than the older type works too if it can be read as that type (version 1 → version 2 → `upgrade` → version 3).

`shapeOf`, `compare`, `toBytes` and `fromBytes` are usable without a connection, for example to keep state in a file or to hand it to a new process.

## Hand the state of a running program to its next version

`nifexec` (live reload for nimony) refuses a reload in which a type of the same name changed, because it cannot know where values of the old type are left. So give the type of the state a name per version, and keep only a `Slot` in the global variable.

```nim
import typedwire/slots
{.feature: "assumeSync".}                    # the global is used by one thread

type State = StateV2                          # StateV1 in the version before
proc upgrade(old: StateV1): StateV2 = ...
var place = Slot()

proc step() {.raises.} =
  let s = current(place, upgrade)             # converts once, the first time
  inc s.v.ticks
```

- If there are only new fields, no `upgrade` is needed (`current(place, State)`), and the declaration of the old type can go. The new fields get their defaults; `unconverted(place)` names the first, so that a forgotten conversion can be noticed.
- After a reload with a version that does not fit, `BadOperation` is raised and the state stays as it was. `reason(place)` names the field: `accounts[].euros: the field is gone`. Reload a version that fits and the program goes on from there.
- A type used inside the state needs a new name as well when it changes (`Item` → `Thing`).
- A value of the very type that `upgrade` takes always goes through `upgrade`, also when it could be read as the new type.
- Take the box that `current` returns anew every time. While anybody still has the old one, `current` does not convert but raises `BadOperation`, as what is written to it would be lost. A box is let go when the proc that took it returns.
- An object with a `case` converts like any other. A new branch needs no `upgrade`; one that is gone or split does, and a `case` without `else` in it makes the compiler ask for every old branch. The two types stay two closed types: nothing is added to either from outside.
- A `Slot` has no lock. Guard it like any other global variable.
- `save` and `restore` pass it to a new process or a file (for changes a reload cannot make, such as a loop that never returns).

[`examples/live`](examples/live) has three programs to reload, among them one that converts its state, and a script that does it.

## Ask for a computation

Ask another program for a computation by name, version and types.

```nim
import typedwire/calls

proc offer(c: var Call) {.passive.} =          # the side that is asked
  case c.name
  of "move":
    c.answer(1, moveHere)                      # proc (x: Scene): Moved {.nimcall, raises.}
    c.answer(2, moveOnGpu)
  else: discard
serveCalls(r, w, offer)

var k = openCalls(r, w)                        # the side that asks
call(k, "move", 2, scene, moved)
```

- The types of the argument and the answer are compared before the computation runs. The side that reads may have more fields than it is sent, but not fewer: a caller that does not know a new field of the answer is refused, with a reason (`reason(k)`).
- The version is the version of the meaning. Its author raises it when the computation changes while the types stay the same.
- `offer` is a proc and not a table so that a live reload can add a computation on the spot. A peer that is already connected can ask for it with its next `call` (`tests/live.sh`). It is `.passive` because a call of such a proc is where a new version takes over; that an ordinary proc is replaced too is not something every way of reloading promises.
- Nothing is retried when the connection breaks. The asking side cannot know whether the computation ran.

## Give several machines a new version, one after the other

While machines are replaced in turn, old and new ones talk to each other. `growth` tells from the types which side has to go first, before anything is touched:

```nim
import typedwire/growth

let g = growth(Ask1, Answer1, Ask2, Answer2)   # question and answer, old and new
echo g.order, ": ", g.why
```

| The change | `order` |
|---|---|
| the question gets a field | `ServersFirst` |
| the answer gets a field | `ClientsFirst` |
| both get one, or a field gets another type | `SideBySide`: offer both versions of the call, move the callers, then drop the old one |
| only the order of the fields | `AnyOrder` |

`rollout` replaces one machine, asks it which version it runs, and asks it the questions that a machine with the old version answered before anything was changed. Only when the answers agree does the next one get its turn. When they differ, every machine that was replaced gets the old version back.

```nim
import typedwire/rollout

proc change(address, version: string): Change {.nimcall.} =      # what brings the version there
  changedBy("./change " & address & " " & version, brief = @["versionHere", "tax", "offer"])
proc same(ask: Price; old, new: Total): bool {.nimcall.} = old.cents == new.cents

var r = newRollout(@["a:7072", "b:7072"], old = "1", new = "2")
roll r, "tax", 1, prices, same, change
echo r.outcome, ": ", r.why                                     # AllNew, AllOld or Stopped
```

- `change` is a command of yours, over ssh for example, that ends in `nifexec reload`. No machine takes code from a connection.
- A worker tells its version with `of VersionCall: c.answer(1, versionHere)`. So a rollout that was interrupted is continued by starting it again.
- When something is not known (no answer, some of the old code goes on, the way back is refused), it stops, leaves the rest alone and tells which machine runs what.
- `brief` names procs that return soon. `nifexec` cannot tell a proc that still runs from the address it left on a stack. Whatever is not named here and may still run its old code stops the rollout. Do not name a proc with a loop that never returns.
- Since 2027-01-01 `nifexec` replaces code only while the program calls `maybeHotCodeReload` of `std/livereload`, and refuses a program that does not do so within two seconds. A worker calls it in a task of its own, or it would refuse a new version as long as nobody asks it ([roll_worker.nim](examples/roll_worker.nim)). If computations occupy all threads for longer than that, the task does not get its turn.
- **There may be no way back** once a global variable got a field: `nifexec` refuses to drop it. What helps then is a version that keeps the field and computes as before.
- **Put a machine first that does no real work.** From the moment a machine has the new version until its answers were compared, and when they differ until it has the old version back, whoever calls it gets the answers of the new version, right or wrong. In a trial with a search that was going on, this made the sum wrong although the rollout noticed and went back.
- The questions are asked with every version, so the computation must not mind running more than once. A difference that no question shows goes unnoticed: in `examples/roll.nim` only half of the last digits show that rounding changed.

`examples/roll.nim` and `examples/roll_worker.nim` are a whole program; `tests/roll.sh` gives three running workers ten versions, good and bad, while a client keeps one connection to each.

## No work with a peer whose clock is off

Before and during the work, the difference to the peer's clock is checked. If it is too large, the peer is refused with a reason. The clock is not corrected: that is the job of the time synchronisation service.

```nim
var clocks = Clocks(limit: 250 * Millisecond)   # the difference allowed
checkClock k, clocks                            # BadOperation if they disagree; reason(k) says why
```

| Refused when | Example of the reason |
|---|---|
| the difference exceeds `limit` | `the clock of the peer is 601 ms ahead, more than the 250 ms allowed` |
| one of the clocks was set since the last check | `the clock of the peer jumped by -1401 ms` |
| the round trip is too slow to be sure that they agree | `cannot tell whether the clocks agree up to 250 ms: the answer took 600 ms` |
| the peer does not tell its time (an older version) | ``nothing is called `typedwire.clock` `` |

- Clocks move while the program runs, so **call it again for every piece of work**. `examples/spread.nim` checks every interval; if the clocks disagree, it drops the answer and gives the interval to another machine.
- The asking side chooses its peers. The side that is asked does not refuse.
- Nobody can tell which of the two clocks is right. If every peer is refused, suspect your own.
- `serveCalls` answers `typedwire.clock` by itself. Do not use that name.
- On real machines (2026-12-23): of 60 connections to a WSL2 whose clock runs ahead and jumps back, 57 were refused at the start and 3 were dropped after they had been accepted.

## To the GPU

```nim
import typedwire/device                        # nimony c only

var d = openDevice()
let k = prepare[Body, Vec](d, """
  void each(global const In *x, global Out *y) { ... }""")
let moved = run(d, k, bodies)                  # seq[Body] -> seq[Vec]
```

The C declarations of `In` and `Out` are made from the Nim types; if the sizes differ, the kernel does not compile. Integers, floats, arrays and objects of these can be passed. `bool`, `string` and `seq` are refused with a reason.

It uses OpenCL, so NVIDIA, Apple and Intel GPUs run the same code. The GPU test (`tests/tdevice.nim`) passes on:

| GPU | System | Division and square root of floats |
|---|---|---|
| NVIDIA RTX 2000 Ada (driver 620.85.02) | Linux x86-64 | rounded as on the CPU |
| Apple M2 | macOS arm64 | rounded as on the CPU |
| Intel Iris Xe (intel-compute-runtime 26.44) | Linux x86-64 | not promised; a kernel that uses them on floats is refused |

On Linux it needs `libOpenCL` and the driver of the GPU. AMD GPUs were not tried.

Built with `-d:gpu`, `examples/compute_server.nim` runs the computations that another machine asks for on the GPU.

## Share work between different machines

`examples/spread.nim` splits one search over several machines. A machine that is done fetches the next part, so the fast ones do more. The others take over the part of a machine that disappeared.

```sh
<nimony> c -d:release -d:gpu -o:worker examples/spread_worker.nim   # without -d:gpu on a machine that has none
<nimony> c -d:release -o:spread examples/spread.nim
ssh -L 7072:127.0.0.1:7072 <machine> ./worker 7072 &                # listens on 127.0.0.1 only
./spread 1000 127.0.0.1:7072 127.0.0.1:7073                         # up to 1 billion
```

The GPUs of an NVIDIA RTX 2000 Ada, an Apple M2 and an Intel Iris Xe and the CPUs of macOS and WSL2 shared a search up to 10 billion in 16.7 seconds (2026-12-23). The answer does not depend on the machine because the computation uses integers only. With floats, machines may round differently.

Only a computation that may run twice without harm can be taken over. The asking side cannot know whether a peer that went away had finished its part.

## Speed and limits (2026-12-23)

Linux x86-64 with 8 threads (11th generation Core, Iris Xe), TCP within the machine, `nimony c -d:release`. Measured with `bench/scale.sh`, 2 seconds per value.

| How it is asked | Result |
|---|---|
| 16 bytes, one connection | 65,000 per second, median 14 µs, 99th percentile 19 µs |
| 16 bytes, 16 asking processes, 1 answering process | 190,000 per second (it does not get higher) |
| 1 MB / 16 MB there and back | 0.9 ms / 19 ms |
| a computation of 2.8 ms, 1, 2, 4 and 8 pairs of processes | 353, 707, 1411 and 2684 per second (2790 with 8 local processes and no calls) |
| the types differ and the value is converted on arrival | median 28 µs (two round trips) |

- **For heavy computations, run more answering processes.** One process that was asked by 8 connections at once varied between 360 and 1640 per second, because a thread of the pool takes the work that has piled up and runs it one after the other.
- A `seq` of objects moves at 340 to 480 MB/s. A `seq` of plain numbers and a `string` exceed 10 GB/s, so lay out large data like `seq[float32]`.
- One message can be 16 MB long by default (`maxFrame`).

## Hot reload in other languages

[docs/hot-reload](docs/hot-reload/README.md) compares nimony's live reload with that of 71 other languages: one table for all, and a page with the sources for each. We ran 62 of them, and the programs are there to repeat it.

## Structure

- `src/typedwire/shape.nim`: the structure of a type as text, comparing two of them, the fingerprint
- `src/typedwire/variants.nim`: the branches of an object with a `case`
- `src/typedwire/wire.nim`: values and bytes; little endian on every machine, no padding
- `src/typedwire/link.nim`: the connection and the comparison
- `src/typedwire/calls.nim`: asking for computations and taking them on
- `src/typedwire/clocks.nim`: deciding whether two clocks agree
- `src/typedwire/clstruct.nim`, `device.nim`: OpenCL C declarations from types, and running on the GPU. Floats mean what they mean on the CPU (no fusing; a kernel that divides floats is refused on a GPU that does not promise correct rounding)
- `src/typedwire/frames.nim`: messages with a length (internal)
- `src/typedwire/growth.nim`: which side has to get its new types first
- `src/typedwire/rollout.nim`: a new version for one machine after the other
- `src/typedwire/slots.nim`: a place for state whose type changes
- `src/typedwire/identity.nim`: telling types apart at run time (internal)

## Limitations

- Supported types: bool, char, integers, floats, string, enums without holes, seq, array, object and tuple. An object may have a `case`, also nested or without a name for its selector; not over a range or an integer, not in the object it inherits from, not two without a name, and with at most 1024 combinations of branches. Anything else does not compile. `ref`, `ptr`, procs and `set` do not compile.
- A version of typedwire from before 2027-01-01 does not know `case`: it cannot read the structure and refuses. Types without a `case` have the same structure and bytes as before.
- Only the structure is compared. A field that kept its name and type but changed its meaning (seconds to milliseconds, say) goes unnoticed. Rename it.
- Numbers of different width (int32 and int64) are refused.
- Only one `migrate` can be given.
- Comparing the types of a computation starts with equal fingerprints (FNV-1a, 64 bits). It is no defence against a hostile peer.
- Not tried on a big endian machine. Only one GPU is used: the first one of the first OpenCL platform that has any.
- No reconnecting, no resending, no liveness check.
- `serveCalls` closes a connection with a `TimeoutError` when it takes more than 60 seconds (`idleMs`) to receive an answer and send the next request. Otherwise silent connections would use up the file descriptors and nobody else would get an answer. The time of the computation does not count. A side that wants to stay connected calls `checkClock` now and then. `openLink` has no deadline; its user sets one with `renew`.
- The live reload tests (`tests/live.sh`, `tests/roll.sh`) and `rollout` need a nimony with `nifexec` (live reload), which is [proposed to nimony](https://github.com/nim-lang/nimony/pull/3651) and not merged yet. Linux x86-64 and macOS arm64.

## Where it was tested (2026-12-23)

- Linux x86-64: `nimony c` and `nimony n`
- macOS arm64: `nimony c`; the tests also with `nimony n` (2027-01-01)
- GPUs: see [To the GPU](#to-the-gpu) (NVIDIA: 2026-12-24)
- Asked from Linux, answered by the CPU and the GPU of a Mac (over `ssh`)
- Between macOS arm64 and Linux x86-64, in both directions (over `ssh`)
- Live reload (`tests/live.sh`; `examples/live/demo.sh`: 2026-12-27; `tests/roll.sh`: 2026-12-26, all workers on one machine): Linux x86-64 and macOS arm64
- On WSL2 (Ubuntu 24.04) only `examples/spread_worker.nim`, built on Linux, was run

Fuzzing (`tests/fuzz.sh`, macOS): every text of up to 5 characters (of 27 kinds) as the structure of a type, and 2 million inputs for each of 5 other targets; the last version has no findings (2027-01-01). Mutation testing, before objects with a `case` were supported: of 549 mutants 451 were caught, 63 survived and 35 did not compile (Linux, without `slots.nim`).

The test for damaged input (`tests/tversions.nim`) cuts values at every length, replaces every byte in 4 ways, and tries endless nesting and malformed structures.

## nimony-fleet and commercial support

typedwire connects two programs. **nimony-fleet**, a proprietary library of ours that builds on it, spreads many jobs over machines and accelerators of different make:

- CPUs, GPUs and the accelerators of Android phones work on the same jobs. It was run on macOS, Linux and Android, with GPUs from NVIDIA (RTX 2000 Ada), Apple (M2) and Intel (Iris Xe) through OpenCL and Vulkan, and with the GPUs of two phones (Mali-G78, PowerVR) through Vulkan.
- A machine that goes away gives its job back, and a job that must not run twice is not given out again when it may have run.
- Integer jobs, and floats within the rules it sets for CPUs and GPUs, get the same answer on every machine.

It is not published yet. For this area, computing on mixed hardware, we are considering commercial support and are open to funding for it. Nothing is on offer yet. Grants are welcome. Joint development is possible in a few cases only, because we have little time to negotiate rights. We do not do contract work. If you would use it or help to fund it, please open an issue here and say what you want to run on which machines. Issues are public, so leave out what is confidential.

typedwire does not need nimony-fleet.

## Support

The open source work, this library included, can be supported through [GitHub Sponsors](https://github.com/sponsors/jasagiri).

## License

MIT License.

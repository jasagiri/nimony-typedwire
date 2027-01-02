{.feature: "untyped".}
{.feature: "assumeSync".}   # one thread
import std/[syncio, os, livereload]
import typedwire/slots

type
  AccountV1 = object
    name: string
    euros: int
  BankV1 = object
    day: int
    accounts: seq[AccountV1]
  AccountV2 = object
    name: string
    cents: int64
  BankV2 = object
    day: int
    accounts: seq[AccountV2]

proc upgrade(old: BankV1): BankV2 =
  result = BankV2(day: old.day, accounts: @[])
  for a in old.accounts:
    let cents = int64(a.euros) * 100
    result.accounts.add AccountV2(name: a.name, cents: cents)

var place = Slot()

proc step() {.passive, raises.} =
  let bank = current(place, upgrade)
  inc bank.v.day
  var line = "day " & $bank.v.day
  let all = bank.v.accounts
  for a in all: line.add ", " & a.name & " " & $a.cents & " cents"
  echo line

proc open() =
  put place, BankV1(day: 0, accounts: @[
    AccountV1(name: "Ada", euros: 12), AccountV1(name: "Bob", euros: 7)])

proc main() {.passive.} =
  open()
  while true:
    try: step()
    except ErrorCode: echo "cannot read the state: ", reason(place)
    flushFile stdout
    maybeHotCodeReload()   # a new version takes over here, and nowhere else
    sleep 700

main()

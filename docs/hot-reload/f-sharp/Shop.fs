// The compiled program. FsiX loads it and patches its functions; the file itself never changes.
module Shop

open System
open System.IO
open System.Threading

type Cart = { price: int }

let cart = { price = 5 }
let mutable count = 0
let mutable loopWord = "-"
let mutable againWord = "-"

let word () = "old"

// Never returns, and is not told of a change.
let loop () : unit =
    while true do
        loopWord <- "old"
        Thread.Sleep 20

// Never returns either, but goes round by two functions that call each other by name.
let rec again () : unit =
    againWord <- "old"
    Thread.Sleep 20
    next ()

and next () : unit = again ()

// The same shape without the wait: it returns only if a turn takes no room on the stack.
let rec down (n: int) : string = if n = 0 then "no stack overflow" else up (n - 1)
and up (n: int) : string = down n

let tick () =
    count <- count + 1
    Outside.count <- Outside.count + 1
    let line = sprintf "T pid=%d word=%s count=%d outside=%d loop=%s again=%s price=%d" Environment.ProcessId (word ()) count Outside.count loopWord againWord cart.price
    File.AppendAllText(Environment.GetEnvironmentVariable "SEEN", line + "\n")

let start () =
    Thread(ThreadStart loop, IsBackground = true).Start()
    Thread(ThreadStart again, IsBackground = true).Start()
    Thread(ThreadStart(fun () -> while true do tick (); Thread.Sleep 100), IsBackground = true).Start()

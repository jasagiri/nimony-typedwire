open System.Threading
let word () = "old"
let loop () : unit =
    while true do
        Shop.loopWord <- "old"
        Thread.Sleep 20
let again () : unit =
    Shop.againWord <- "old"
    Thread.Sleep 20
    Shop.next ()

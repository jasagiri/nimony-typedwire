open System.Threading
let word () = "new"
let loop () : unit =
    while true do
        Shop.loopWord <- "new"
        Thread.Sleep 20
let again () : unit =
    Shop.againWord <- "new"
    Thread.Sleep 20
    Shop.next ()

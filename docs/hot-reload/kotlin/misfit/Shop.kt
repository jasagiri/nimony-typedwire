class Cart {
    var price = "five"
    var discount = 1
}

/** A top-level value of the file that is replaced. It counts the calls of step(). */
var total = 0

fun step(state: State): String {
    state.count++
    total++
    return "misfit"
}

fun loop(state: State) {
    while (true) {
        state.loopWord = "misfit"
        Thread.sleep(10)
    }
}

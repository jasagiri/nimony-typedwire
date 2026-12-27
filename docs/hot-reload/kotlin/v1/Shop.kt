class Cart {
    var price = 5
}

/** A top-level value of the file that is replaced. It counts the calls of step(). */
var total = 0

fun step(state: State): String {
    state.count++
    total++
    return "old"
}

fun loop(state: State) {
    while (true) {
        state.loopWord = "old"
        Thread.sleep(10)
    }
}

import java.io.File

/** Never replaced. It holds the state and calls step(), which is. */
class State {
    @Volatile var count = 0
    @Volatile var loopWord = ""
}

fun fields(o: Any): String =
    o.javaClass.declaredFields
        .filterNot { java.lang.reflect.Modifier.isStatic(it.modifiers) }
        .map { it.isAccessible = true; "${it.name}=${it.get(o)}" }
        .sorted()
        .joinToString(",")

fun main() {
    val state = State()
    val cart = Cart()
    kotlin.concurrent.thread(isDaemon = true) { loop(state) }
    val log = File("app.log")
    val pid = ProcessHandle.current().pid()
    while (!File("stop").exists()) {
        // one line for each call: pid, word, counter, top-level value, old object, new object, loop
        log.appendText("$pid;${step(state)};${state.count};$total;${fields(cart)};${fields(Cart())};${state.loopWord}\n")
        Thread.sleep(200)
    }
}

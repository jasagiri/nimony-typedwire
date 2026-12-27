class Cart {
    int price = 5
}

class Shop {
    /* A counter that the file of this class starts at 0. */
    static int calls = 0

    static String step(Map state) {
        state.count++
        Shop.calls++
        'old'
    }

    // The loop as a tail call of itself, with the trampoline of the language: stack-safe.
    static Object tail(Map state, List seen) {
        if (state.stop) return null
        seen << 'old'
        Thread.sleep(10)
        return { Shop.tail(state, seen) }.trampoline()
    }

    static void loop(Map state, List seen) {
        while (!state.stop) {
            seen << 'old'
            Thread.sleep(10)
        }
    }
}

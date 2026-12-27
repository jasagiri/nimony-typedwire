// Version 2 as additions to the metaclasses of the running classes.
Cart.metaClass.discount = 1
Shop.metaClass.static.step = { Map state ->
    state.count++
    Shop.calls++
    'new'
}
Shop.metaClass.static.tail = { Map state, List seen ->
    if (state.stop) return null
    seen << 'new'
    Thread.sleep(10)
    return { Shop.tail(state, seen) }.trampoline()
}
Shop.metaClass.static.loop = { Map state, List seen ->
    while (!state.stop) {
        seen << 'new'
        Thread.sleep(10)
    }
}

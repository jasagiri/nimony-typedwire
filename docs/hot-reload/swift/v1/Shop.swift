import Glibc

public final class Cart {
    public dynamic var price = 5
    public init() {}
}

nonisolated(unsafe) public var total = 0
nonisolated(unsafe) public var loopWord = ""

public dynamic func step() -> String {
    total += 1
    return "old"
}

// The loop as a call of itself in tail position.
nonisolated(unsafe) public var tailMark = 0

public dynamic func tailLoop() {
    tailMark = 1
    usleep(10)
    tailLoop()
}

public dynamic func loop() {
    while true {
        loopWord = "old"
        usleep(10_000)
    }
}

import Glibc
import Shop

@_dynamicReplacement(for: step())
public func step_v2() -> String {
    total += 1
    return "new"
}

@_dynamicReplacement(for: tailLoop())
public func tailLoop_v2() {
    tailMark = 2
    usleep(10)
    tailLoop()
}

@_dynamicReplacement(for: loop())
public func loop_v2() {
    while true {
        loopWord = "new"
        usleep(10_000)
    }
}

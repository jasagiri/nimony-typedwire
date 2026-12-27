import Glibc
import Shop

@_dynamicReplacement(for: step())
public func step_back() -> String {
    total += 1
    return "old"
}

@_dynamicReplacement(for: loop())
public func loop_back() {
    while true {
        loopWord = "old"
        usleep(10_000)
    }
}

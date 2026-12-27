// Never replaced. It loads the library that the file "load" names, then calls step().
import Foundation
import Glibc
import Shop

let cart = Cart()
var ticks = 0
// "host tail": the loop that calls itself, on a stack of 64 KB. If the call is a jump, it
// goes on for ever; if not, the process ends with a stack overflow.
if CommandLine.arguments.count > 1 {
    let tail = Thread { tailLoop() }
    tail.stackSize = 64 * 1024
    tail.start()
    sleep(2)
    if dlopen("./libv2.so", RTLD_NOW) == nil { exit(1) }
    sleep(2)
    print(tailMark)
    exit(0)
}
Thread.detachNewThread { loop() }

while !FileManager.default.fileExists(atPath: "stop") {
    if let path = try? String(contentsOfFile: "load", encoding: .utf8) {
        if dlopen(path.trimmingCharacters(in: .newlines), RTLD_NOW) == nil {
            print("dlopen:", String(cString: dlerror()))
        }
        try FileManager.default.removeItem(atPath: "load")
    }
    // one line for each call: pid;word;counter of the replaced file;price of the old object;loop;
    // counter of this file
    let word = step()
    ticks += 1
    print("\(getpid());\(word);\(total);\(cart.price);\(loopWord);\(ticks)")
    fflush(stdout)
    usleep(100_000)
}

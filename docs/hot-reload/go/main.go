// Calls into the reloadable package when asked on stdin; one goroutine stays in shop.Loop.
package main

import (
	"bufio"
	"fmt"
	"os"
	"time"

	"app/shop"
)

func main() {
	go shop.Loop()
	asked := 0 // a counter outside the replaced package: calls of Step, as main sees them
	time.Sleep(100 * time.Millisecond)
	fmt.Println("ready")
	for in := bufio.NewScanner(os.Stdin); in.Scan(); {
		switch in.Text() {
		case "step":
			fmt.Println(shop.Step())
			asked++
		case "elsewhere":
			fmt.Println(asked)
		case "loop":
			time.Sleep(200 * time.Millisecond)
			fmt.Println(shop.LoopWord)
		}
	}
}

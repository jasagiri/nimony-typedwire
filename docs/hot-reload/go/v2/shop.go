// v2 changes the functions only.
package shop

import (
	"fmt"
	"time"
)

type CartT struct {
	Price int
}

// Cart is the object of the first version.
var Cart = &CartT{Price: 5}
var Count int
var LoopWord string

func Step() string {
	Count++
	return fmt.Sprintf("%d new price=%d", Count, Cart.Price)
}

func Loop() {
	for {
		LoopWord = "new"
		time.Sleep(10 * time.Millisecond)
	}
}

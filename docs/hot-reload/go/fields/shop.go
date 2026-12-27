// Adds a field and reads it.
package shop

import (
	"fmt"
	"time"
)

type CartT struct {
	Price int
	Discount int
}

// Cart is the object of the first version.
var Cart = &CartT{Price: 5}
var Count int
var LoopWord string

func Step() string {
	Count++
	return fmt.Sprintf("%d fields price=%d discount=%d", Count, Cart.Price, Cart.Discount)
}

func Loop() {
	for {
		LoopWord = "new"
		time.Sleep(10 * time.Millisecond)
	}
}

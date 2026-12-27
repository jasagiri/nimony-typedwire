// Price was an int; here it is a float64, and is only printed.
package shop

import (
	"fmt"
	"time"
)

type CartT struct {
	Price float64
}

// Cart is the object of the first version.
var Cart = &CartT{Price: 5}
var Count int
var LoopWord string

func Step() string {
	Count++
	return fmt.Sprintf("%d misfit-print price=%.2f", Count, Cart.Price)
}

func Loop() {
	for {
		LoopWord = "misfit"
		time.Sleep(10 * time.Millisecond)
	}
}

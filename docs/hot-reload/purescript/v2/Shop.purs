-- The module that is replaced.
module Shop where

import Host (Cell, Unit, bump, later, newCell, setLoop)

-- Shop.js, the foreign module of this module.
foreign import keep :: Cell -> Cell

type Cart = { price :: Int, discount :: Int }

newCart :: Unit -> Cart
newCart _ = { price: 5, discount: 1 }

word :: Unit -> String
word _ = "new"

-- A counter that this module starts at 0.
calls :: Cell
calls = newCell 0

own :: Unit -> Int
own _ = bump calls

-- The same, but handed to the next version of this module through import.meta.hot.data.
saved :: Cell
saved = keep (newCell 0)

kept :: Unit -> Int
kept _ = bump saved

-- Never returns: each round asks for the next one.
loop :: Unit -> Unit
loop _ = later (\_ -> loop (setLoop "new"))

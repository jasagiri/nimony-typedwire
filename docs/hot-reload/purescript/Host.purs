-- The part of the program that is never replaced. No package is used, only foreign functions.
module Host where

foreign import data Unit :: Type
foreign import data Cell :: Type

foreign import unit :: Unit
foreign import newCell :: Int -> Cell
foreign import bump :: Cell -> Int
foreign import later :: (Unit -> Unit) -> Unit
foreign import setLoop :: String -> Unit

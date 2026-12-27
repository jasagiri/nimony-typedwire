module Main

import Data.IORef
import System
import System.File

record Cart where
  constructor MkCart
  price : Int
  discount : Int

word : String
word = "new"

shown : Cart -> String
shown cart = "price=" ++ show cart.price ++ " discount=" ++ show cart.discount

-- Never returns unless ROUNDS says so. The counter is the one that this file starts at 0.
loop : IORef Nat -> Cart -> Nat -> IO ()
loop ref cart left = do
  modifyIORef ref S
  n <- readIORef ref
  putStrLn (word ++ " count=" ++ show n ++ " " ++ shown cart)
  fflush stdout
  usleep 100000
  case left of
    Z => pure ()
    S k => loop ref cart k

main : IO ()
main = do
  rounds <- getEnv "ROUNDS"
  ref <- newIORef 0
  loop ref (MkCart 5 1) (maybe 1000000000 (cast {to = Nat}) rounds)

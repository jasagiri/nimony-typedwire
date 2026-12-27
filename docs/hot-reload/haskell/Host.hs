{-# LANGUAGE MagicHash, ScopedTypeVariables, UnboxedTuples #-}
-- | One process for all questions. ghc-hotswap loads another object file and
-- swaps the record of functions. With NOSWAP=1 nothing is swapped: the test has
-- to fail then.
module Main (main) where

import Control.Concurrent
import Control.Exception
import Control.Monad
import Data.IORef
import Data.List (nub, sort)
import GHC.Exts
import GHC.Hotswap
import System.Environment (lookupEnv)
import System.Exit
import System.IO
import System.Posix.Process (getProcessID)
import Types

say :: String -> String -> String -> IO ()
say key answer saw = putStrLn (key ++ "\t" ++ answer ++ "\t" ++ saw) >> hFlush stdout

-- | The number of pointer fields of an evaluated constructor.
fields :: Any -> IO Int
fields x = do
  y <- evaluate x
  case unpackClosure# y of
    (# _, pointers, _ #) -> return (I# (sizeofArray# pointers))

main :: IO ()
main = do
  noswap <- (== Just "1") <$> lookupEnv "NOSWAP"
  process <- getProcessID
  so <- registerHotswap "hs_api" "build/v1/Plugin.o" :: IO (UpdatableSO Api)
  count <- newIORef (0 :: Int)
  inObject <- newIORef []
  inAgain <- newIORef []

  let current = withSO so (return . version)
      run = withSO so (\api -> step api count)
      swap name expected = do
        unless noswap $ swapSO so ("build/" ++ name ++ "/Plugin.o")
        now <- current
        unless (now == expected) $
          die ("the new code did not arrive: " ++ name ++ ", running " ++ now)
      -- What a loop wrote in the last 0.3 s.
      recent seen = do
        writeIORef seen []
        threadDelay 300000
        tags <- nub . sort <$> readIORef seen
        when (null tags) $ die "a loop stopped"
        return tags

  objectLoop <- withSO so (return . loop)
  _ <- forkIO (objectLoop inObject)
  -- The loop that looks itself up through the host at the end of each round.
  let again seen = do
        body <- withSO so (return . loopAgain)
        body again seen
  _ <- forkIO (again inAgain)
  cart <- withSO so (evaluate . newCart)
  cartFields <- fields cart
  _ <- run
  ownBefore <- run

  before <- readIORef count
  swap "v2" "new"
  ownAfter <- run
  after <- readIORef count
  cartPrice <- withSO so (\api -> evaluate (priceOf api cart))
  same <- (== process) <$> getProcessID
  say "keeps-state"
    (if not (same && after == before + 1 && cartPrice == "5") then "no"
      else if ownAfter == ownBefore + 1 then "yes" else "partly") $
    "only the counter of the host goes on, from " ++ show before ++ " to " ++ show after
      ++ "; the counter that the object file starts at 0 went from " ++ show ownBefore ++ " to "
      ++ show ownAfter ++ "; the cart has price " ++ cartPrice

  fromObject <- recent inObject
  fromAgain <- recent inAgain
  say "loop-moves-on"
    (if fromObject == ["new"] then "yes" else if fromAgain == ["new"] then "partly" else "no")
    ("only a loop that ends each round by looking itself up through the host: that one runs "
      ++ show fromAgain ++ ", a plain recursive loop still runs " ++ show fromObject)

  swap "fields" "fields"
  newFields <- fields =<< withSO so (evaluate . newCart)
  oldFields <- fields cart
  unless (newFields == cartFields + 1) $ die "the new type did not arrive"
  say "new-fields" (if oldFields == newFields then "yes" else "no") $
    "a new cart has " ++ show newFields ++ " fields, the cart made before has " ++ show oldFields

  -- v1 again, from a second copy of its object file.
  unless noswap $ swapSO so "build/v1-again/Plugin.o"
  back <- current
  ownBack <- run
  atEnd <- readIORef count
  backPrice <- withSO so (\api -> evaluate (priceOf api cart))
  unless (back == "old" && atEnd == after + 1 && backPrice == "5") $
    die "the old object file did not run again"
  say "way-back" "partly" $
    "no rollback command: swapSO of a kept copy of the old object file ran the old code again, with "
      ++ "the host's counter at " ++ show atEnd ++ " and price " ++ backPrice
      ++ "; the object's own counter is at " ++ show ownBack

  broken <- try (swapSO so "build/nosymbol/Plugin.o")
  kept <- current
  case broken of
    Left (e :: SomeException) | kept == back -> hPutStrLn stderr ("refused: " ++ show e)
    _ -> die "an object without the symbol was not refused"
  result <- try (unless noswap $ swapSO so "build/misfit/Plugin.o")
  case result of
    Left (e :: SomeException) -> say "refuses-misfit" "yes" ("refused: " ++ show e)
    Right () -> do
      now <- current
      unless (now == "misfit") $ die "the misfit did not arrive"
      fresh <- withSO so (\api -> evaluate (priceOf api (newCart api)))
      say "refuses-misfit" "no" $
        "loaded without any check of the types: price was 5 in the old object and is " ++ fresh
          ++ " in a new one; only a load error, such as an object without the symbol, keeps the old code"

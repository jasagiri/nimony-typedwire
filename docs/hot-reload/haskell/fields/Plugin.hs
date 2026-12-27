{-# LANGUAGE ForeignFunctionInterface #-}
module Plugin (api) where

import Control.Concurrent (threadDelay)
import Data.IORef
import Foreign (StablePtr, newStablePtr)
import Types
import System.IO.Unsafe (unsafePerformIO)
import Unsafe.Coerce (unsafeCoerce)

data Cart = Cart { price :: Int, discount :: Int }

body :: IORef [String] -> IO ()
body seen = do
  atomicModifyIORef' seen (\tags -> ("fields" : tags, ()))
  threadDelay 10000
  body seen

bodyAgain :: (IORef [String] -> IO ()) -> IORef [String] -> IO ()
bodyAgain again seen = do
  atomicModifyIORef' seen (\tags -> ("fields" : tags, ()))
  threadDelay 10000
  again seen

-- | A counter that this object starts at 0.
own :: IORef Int
own = unsafePerformIO (newIORef 0)
{-# NOINLINE own #-}

api :: IO (StablePtr Api)
api = newStablePtr Api
  { version = "fields"
  , step = \count -> do
      modifyIORef' count (+ 1)
      atomicModifyIORef' own (\n -> (n + 1, n + 1))
  , newCart = unsafeCoerce (Cart 5 1)
  , priceOf = \cart -> show (price (unsafeCoerce cart))
  , loop = body
  , loopAgain = bodyAgain
  }

foreign export ccall "hs_api" api :: IO (StablePtr Api)

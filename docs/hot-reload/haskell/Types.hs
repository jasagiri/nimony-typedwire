-- | What the host and the loaded objects share. The host cannot change it while
-- it runs, so the type of the cart is private to each version of the plugin and
-- the host holds a cart as Any.
module Types (Api (..)) where

import Control.DeepSeq (NFData (..))
import Data.IORef (IORef)
import GHC.Exts (Any)

data Api = Api
  { version :: String
  -- | Counts in the host's counter and in the object's own one, which it returns.
  , step :: IORef Int -> IO Int
  , newCart :: Any
  , priceOf :: Any -> String
  -- | A loop that never returns, inside the loaded object.
  , loop :: IORef [String] -> IO ()
  -- | The same loop written to move on: it ends each round with a call that the
  -- host gives it, which looks up the current object.
  , loopAgain :: (IORef [String] -> IO ()) -> IORef [String] -> IO ()
  }

instance NFData Api where
  rnf api = api `seq` ()

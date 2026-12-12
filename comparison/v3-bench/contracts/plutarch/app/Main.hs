-- | Compile each Plutarch validator to a Script and write CBOR-wrapped
-- flat hex. build.sh converts it to textual UPLC with the pinned pluc.
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE TypeOperators #-}

module Main (main) where

import Auction qualified
import Data.ByteString qualified as BS
import Data.ByteString.Short qualified as Short
import Data.Char (intToDigit)
import Escrow qualified
import Minting qualified
import Plutarch.Internal.Term (Term, compile)
import Plutarch.LedgerApi.V3 (PScriptContext)
import Plutarch.Prelude (PAsData, PUnit, (:-->))
import Plutarch.Script (serialiseScript)
import System.Directory (createDirectoryIfMissing)
import System.Environment (getArgs)
import Text.Printf (printf)
import Vesting qualified

writeScript :: FilePath -> (forall s. Term s (PAsData PScriptContext :--> PUnit)) -> IO ()
writeScript dir term = case compile mempty term of
  Left e -> error (printf "compile failed: %s" (show e))
  Right script -> BS.writeFile dir (hex (BS.pack (Short.unpack (serialiseScript script))))

main :: IO ()
main = do
  args <- getArgs
  let dir = case args of
        [d] -> d
        _   -> "out"
  createDirectoryIfMissing True dir
  writeScript (dir <> "/auction.cbor.hex") Auction.validator
  writeScript (dir <> "/vesting.cbor.hex") Vesting.validator
  writeScript (dir <> "/escrow.cbor.hex") Escrow.validator
  writeScript (dir <> "/minting.cbor.hex") Minting.validator

hex :: BS.ByteString -> BS.ByteString
hex = BS.concatMap (\w -> BS.pack (map (fromIntegral . fromEnum . intToDigit . fromIntegral) [w `div` 16, w `mod` 16]))

-- | UNVERIFIED writer (never compiled; see BUILD_STATUS.txt): compile each
-- Plutarch validator to a Script and write CBOR-wrapped flat hex.
-- Intended build.sh step: `aiken uplc decode --cbor --hex` per workload.
module Main (main) where

import Auction qualified
import Data.ByteString qualified as BS
import Data.Char (intToDigit)
import Data.ByteString.Short qualified as Short
import Escrow qualified
import Minting qualified
import Plutarch (compile)
import Plutarch.Script (Script (..), serialiseScript)
import System.Directory (createDirectoryIfMissing)
import System.Environment (getArgs)
import Text.Printf (printf)
import Vesting qualified

main :: IO ()
main = do
  args <- getArgs
  let dir = case args of
        [d] -> d
        _   -> "out"
  createDirectoryIfMissing True dir
  mapM_
    (\(name, term) -> case compile mempty term of
       Left e -> error (printf "compile %s failed: %s" name (show e))
       Right script ->
         BS.writeFile (dir <> "/" <> name <> ".cbor.hex")
           (hex (BS.fromStrict (Short.fromShort (serialiseScript script)))))
    [ ("auction", Auction.validator)
    , ("vesting", Vesting.validator)
    , ("escrow", Escrow.validator)
    , ("minting", Minting.validator)
    ]

hex :: BS.ByteString -> BS.ByteString
hex = BS.concatMap (\w -> BS.pack (map (fromIntegral . fromEnum . intToDigit . fromIntegral) [w `div` 16, w `mod` 16]))

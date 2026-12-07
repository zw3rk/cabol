-- | Write each workload's compiled Plinth script as CBOR-wrapped flat hex
-- (the on-chain serialisation). contracts/plinth/build.sh converts it to
-- textual UPLC with `aiken uplc decode --cbor --hex`.
module Main (main) where

import Auction qualified
import Data.ByteString qualified as BS
import Data.Char (intToDigit)
import Data.ByteString.Short qualified as Short
import Escrow qualified
import Minting qualified
import PlutusLedgerApi.Common (serialiseCompiledCode)
import System.Directory (createDirectoryIfMissing)
import System.Environment (getArgs)
import Vesting qualified

main :: IO ()
main = do
  args <- getArgs
  let dir = case args of
        [d] -> d
        _   -> "out"
  createDirectoryIfMissing True dir
  mapM_
    (\(name, code) ->
        BS.writeFile (dir <> "/" <> name <> ".cbor.hex")
          (hex (Short.fromShort (serialiseCompiledCode code))))
    [ ("auction", Auction.compiledValidator)
    , ("vesting", Vesting.compiledValidator)
    , ("escrow", Escrow.compiledValidator)
    , ("minting", Minting.compiledValidator)
    ]

-- | Lowercase hex encoding.
hex :: BS.ByteString -> BS.ByteString
hex = BS.concatMap (\w -> BS.pack (map (fromIntegral . fromEnum . intToDigit . fromIntegral) [w `div` 16, w `mod` 16]))

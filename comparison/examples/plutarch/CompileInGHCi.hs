{-# LANGUAGE OverloadedStrings #-}
import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2
import Plutarch.Evaluate (evalScript)
import PlutusLedgerApi.V2 (serialiseUPLC)
import Data.ByteString qualified as BS
import Data.ByteString.Base16 qualified as Base16

alwaysSucceeds = plam $ \_ _ _ -> pconstant ()
validator = phoistAcyclic $ plam $ \d r c -> alwaysSucceeds # d # r # c

main = case evalScript (compile validator) of
  Left err -> error "Compilation failed"
  Right script -> BS.writeFile "../../output/uplc/plutarch/AlwaysSucceeds.uplc" (Base16.encode $ serialiseUPLC script)

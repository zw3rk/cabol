{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE QualifiedDo #-}

module PubKeyValidator where

import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2
import qualified Plutarch.Monadic as P

-- | A validator that checks if a transaction is signed by a specific public key
pubKeyValidator :: Term s (PPubKeyHash :--> PData :--> PData :--> PScriptContext :--> PUnit)
pubKeyValidator = phoistAcyclic $ plam $ \pkh _datum _redeemer ctx -> P.do
  ctxF <- plet $ pfromData $ pfield @"txInfo" # ctx
  signatories <- plet $ pfromData $ pfield @"signatories" # ctxF
  
  pif (pelem # pkh # signatories)
      (pconstant ())
      perror

-- | Example public key hash
examplePubKeyHash :: Term s PPubKeyHash
examplePubKeyHash = pconstant "abcdef0123456789abcdef0123456789abcdef0123456789abcdef01"

-- | Compiled validator for export
validator :: Term s PValidator
validator = phoistAcyclic $ plam $ \datum redeemer ctx ->
  pubKeyValidator # examplePubKeyHash # datum # redeemer # ctx
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}

module AlwaysSucceeds where

import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2

-- | A simple validator that always succeeds
alwaysSucceeds :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
alwaysSucceeds = plam $ \_ _ _ -> pconstant ()

-- | Compiled validator for export
validator :: Term s PValidator
validator = phoistAcyclic $ plam $ \datum redeemer ctx ->
  alwaysSucceeds # datum # redeemer # ctx
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}

module AlwaysFails where

import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2

-- | A simple validator that always fails
alwaysFails :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
alwaysFails = plam $ \_ _ _ -> perror

-- | Compiled validator for export
validator :: Term s PValidator
validator = phoistAcyclic $ plam $ \datum redeemer ctx ->
  alwaysFails # datum # redeemer # ctx
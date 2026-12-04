{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}

module CheckDatum where

import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2
import Plutarch.Builtin (pasInt)

-- | A validator that checks if the datum equals a specific integer
checkDatum :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
checkDatum = plam $ \datum _ _ ->
  plet (pasInt # datum) $ \datumInt ->
    pif (datumInt #== 42)
        (pconstant ())
        perror

-- | Compiled validator for export
validator :: Term s PValidator
validator = phoistAcyclic $ plam $ \datum redeemer ctx ->
  checkDatum # datum # redeemer # ctx
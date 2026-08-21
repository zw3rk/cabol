{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell #-}
{-# OPTIONS_GHC -fplugin PlutusTx.Plugin #-}
{-# OPTIONS_GHC -fplugin-opt PlutusTx.Plugin:target-version=1.0.0 #-}

module CheckDatum where

import PlutusTx
import PlutusTx.Prelude
import PlutusLedgerApi.V2

-- | A validator that checks if the datum equals 42
{-# INLINABLE checkDatum #-}
checkDatum :: BuiltinData -> BuiltinData -> BuiltinData -> ()
checkDatum datum _ _ = 
    let n = unsafeFromBuiltinData datum :: Integer
    in check (n == 42)

-- | Compiled validator
validator :: CompiledCode (BuiltinData -> BuiltinData -> BuiltinData -> ())
validator = $$(compile [|| checkDatum ||])
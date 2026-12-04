{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell #-}
{-# OPTIONS_GHC -fplugin PlutusTx.Plugin #-}
{-# OPTIONS_GHC -fplugin-opt PlutusTx.Plugin:target-version=1.0.0 #-}

module AlwaysFails where

import PlutusTx
import PlutusTx.Prelude
import PlutusLedgerApi.V2

-- | A validator that always fails
{-# INLINABLE alwaysFails #-}
alwaysFails :: BuiltinData -> BuiltinData -> BuiltinData -> ()
alwaysFails _ _ _ = error ()

-- | Compiled validator
validator :: CompiledCode (BuiltinData -> BuiltinData -> BuiltinData -> ())
validator = $$(compile [|| alwaysFails ||])
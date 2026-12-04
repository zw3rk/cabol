{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell #-}
{-# OPTIONS_GHC -fplugin PlutusTx.Plugin #-}
{-# OPTIONS_GHC -fplugin-opt PlutusTx.Plugin:target-version=1.0.0 #-}

module AlwaysSucceeds where

import PlutusTx
import PlutusTx.Prelude
import PlutusLedgerApi.V2

-- | A validator that always succeeds
{-# INLINABLE alwaysSucceeds #-}
alwaysSucceeds :: BuiltinData -> BuiltinData -> BuiltinData -> ()
alwaysSucceeds _ _ _ = ()

-- | Compiled validator
validator :: CompiledCode (BuiltinData -> BuiltinData -> BuiltinData -> ())
validator = $$(compile [|| alwaysSucceeds ||])
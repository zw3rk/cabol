{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell #-}
{-# LANGUAGE TypeApplications #-}
{-# OPTIONS_GHC -fplugin PlutusTx.Plugin #-}
{-# OPTIONS_GHC -fplugin-opt PlutusTx.Plugin:target-version=1.0.0 #-}

module PubKeyValidator where

import PlutusTx
import PlutusTx.Prelude
import PlutusLedgerApi.V2

-- | Check if a transaction is signed by a specific public key
{-# INLINABLE pubKeyValidator #-}
pubKeyValidator :: PubKeyHash -> BuiltinData -> BuiltinData -> BuiltinData -> ()
pubKeyValidator pkh _ _ context =
    let ctx = unsafeFromBuiltinData context :: ScriptContext
        txInfo = scriptContextTxInfo ctx
        signatories = txInfoSignatories txInfo
    in check (pkh `elem` signatories)

-- | Example public key hash (normally this would be a parameter)
examplePubKeyHash :: PubKeyHash
examplePubKeyHash = "abcdef0123456789abcdef0123456789abcdef0123456789abcdef01"

-- | Partially applied validator with the public key hash
{-# INLINABLE appliedValidator #-}
appliedValidator :: BuiltinData -> BuiltinData -> BuiltinData -> ()
appliedValidator = pubKeyValidator examplePubKeyHash

-- | Compiled validator
validator :: CompiledCode (BuiltinData -> BuiltinData -> BuiltinData -> ())
validator = $$(compile [|| appliedValidator ||])
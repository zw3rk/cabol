{-# LANGUAGE NoImplicitPrelude #-}

-- | Minting policy: the owner key must sign and the own policy must mint exactly {"TKN": 1}.
module Minting (compiledValidator) where

import PlutusLedgerApi.V3
  ( PubKeyHash (..), ScriptContext (..), TokenName (..), TxInfo (..), mintValueToMap )
import PlutusLedgerApi.V3.Contexts (ownCurrencySymbol, txSignedBy)
import PlutusTx (BuiltinData, CompiledCode, compile, unsafeFromBuiltinData)
import PlutusTx.AssocMap qualified as Map
import PlutusTx.Prelude

-- | OWNER = 28 bytes of 0x0a (written as Haskell escapes; the plugin lowers
-- the literal to those exact bytes).
ownerKey :: PubKeyHash
ownerKey = PubKeyHash "\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a"
{-# INLINEABLE ownerKey #-}

mintingTyped :: ScriptContext -> Bool
mintingTyped ctx =
  txSignedBy info ownerKey
    && case Map.lookup (ownCurrencySymbol ctx) (mintValueToMap (txInfoMint info)) of
      Just tokens -> case Map.toList tokens of
        [(name, qty)] -> name == TokenName "TKN" && qty == 1
        _             -> False
      Nothing -> False
  where
    info = scriptContextTxInfo ctx
{-# INLINEABLE mintingTyped #-}

mintingUntyped :: BuiltinData -> BuiltinUnit
mintingUntyped ctx = check (mintingTyped (unsafeFromBuiltinData ctx))
{-# INLINEABLE mintingUntyped #-}

compiledValidator :: CompiledCode (BuiltinData -> BuiltinUnit)
compiledValidator = $$(compile [||mintingUntyped||])

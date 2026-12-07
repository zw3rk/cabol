{-# LANGUAGE NoImplicitPrelude #-}

-- | Escrow: the buyer releases to the seller, or the seller refunds the buyer.
module Escrow (compiledValidator) where

import Common (lovelacePaidTo)
import PlutusLedgerApi.V3
  ( Datum (..), PubKeyHash, Redeemer (..), ScriptContext (..), ScriptInfo (..), TxInfo (..) )
import PlutusLedgerApi.V3.Contexts (txSignedBy)
import PlutusTx
  ( BuiltinData, CompiledCode, FromData, ToData, UnsafeFromData, compile, unsafeFromBuiltinData )
import PlutusTx.AsData (asData)
import PlutusTx.Prelude

-- Datum    = Constr 0 [buyer, seller, price]
-- Redeemer = Constr 0 [] (Release) | Constr 1 [] (Refund)
asData
  [d|
    data EscrowDatum = EscrowDatum
      { edBuyer  :: PubKeyHash
      , edSeller :: PubKeyHash
      , edPrice  :: Integer
      }
      deriving newtype (Eq, ToData, FromData, UnsafeFromData)

    data EscrowRedeemer = Release | Refund
      deriving newtype (Eq, ToData, FromData, UnsafeFromData)
    |]

escrowTyped :: ScriptContext -> Bool
escrowTyped ctx = case scriptContextScriptInfo ctx of
  SpendingScript _ (Just (Datum d)) ->
    let datum = unsafeFromBuiltinData d :: EscrowDatum
        redeemer = unsafeFromBuiltinData (getRedeemer (scriptContextRedeemer ctx)) :: EscrowRedeemer
        info = scriptContextTxInfo ctx
        outs = txInfoOutputs info
     in case redeemer of
          Release ->
            txSignedBy info (edBuyer datum)
              && lovelacePaidTo outs (edSeller datum) >= edPrice datum
          Refund ->
            txSignedBy info (edSeller datum)
              && lovelacePaidTo outs (edBuyer datum) >= edPrice datum
  _ -> traceError "Escrow: expected a spending script with an inline datum"
{-# INLINEABLE escrowTyped #-}

escrowUntyped :: BuiltinData -> BuiltinUnit
escrowUntyped ctx = check (escrowTyped (unsafeFromBuiltinData ctx))
{-# INLINEABLE escrowUntyped #-}

compiledValidator :: CompiledCode (BuiltinData -> BuiltinUnit)
compiledValidator = $$(compile [||escrowUntyped||])

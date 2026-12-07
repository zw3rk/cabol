{-# LANGUAGE NoImplicitPrelude #-}

-- | Vesting: the beneficiary may spend once the validity range starts after the deadline.
module Vesting (compiledValidator) where

import PlutusLedgerApi.V1.Interval (contains, from)
import PlutusLedgerApi.V3
  ( Datum (..), POSIXTime (..), PubKeyHash, ScriptContext (..), ScriptInfo (..), TxInfo (..) )
import PlutusLedgerApi.V3.Contexts (txSignedBy)
import PlutusTx
  ( BuiltinData, CompiledCode, FromData, ToData, UnsafeFromData, compile, unsafeFromBuiltinData )
import PlutusTx.AsData (asData)
import PlutusTx.Prelude

-- Datum = Constr 0 [beneficiary, deadline] (raw Data fields).
asData
  [d|
    data VestingDatum = VestingDatum
      { vdBeneficiary :: PubKeyHash
      , vdDeadline    :: POSIXTime
      }
      deriving newtype (Eq, ToData, FromData, UnsafeFromData)
    |]

vestingTyped :: ScriptContext -> Bool
vestingTyped ctx = case scriptContextScriptInfo ctx of
  SpendingScript _ (Just (Datum d)) ->
    let datum = unsafeFromBuiltinData d :: VestingDatum
        info  = scriptContextTxInfo ctx
     in txSignedBy info (vdBeneficiary datum)
          -- deadline < lower bound  <=>  [deadline + 1, +inf) contains the validity range
          && from (POSIXTime (getPOSIXTime (vdDeadline datum) + 1)) `contains` txInfoValidRange info
  _ -> traceError "Vesting: expected a spending script with an inline datum"
{-# INLINEABLE vestingTyped #-}

vestingUntyped :: BuiltinData -> BuiltinUnit
vestingUntyped ctx = check (vestingTyped (unsafeFromBuiltinData ctx))
{-# INLINEABLE vestingUntyped #-}

compiledValidator :: CompiledCode (BuiltinData -> BuiltinUnit)
compiledValidator = $$(compile [||vestingUntyped||])

{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE DataKinds #-}

-- Source: https://github.com/Anastasia-Labs/design-patterns
-- Multi-validator pattern combining spending and minting

module MultiValidator where

import Plutarch
import Plutarch.Api.V2
import Plutarch.Prelude
import Plutarch.DataRepr

-- Redeemer type for multi-endpoint validator
data PMultiRedeemer (s :: S)
  = PSpendRedeemer (Term s (PDataRecord '[]))
  | PMintRedeemer (Term s (PDataRecord '["amount" ':= PInteger]))
  deriving stock (Generic)
  deriving anyclass (PlutusType, PIsData)

instance DerivePlutusType PMultiRedeemer where
  type DPTStrat _ = PlutusTypeData

-- Multi-purpose validator
multiValidator :: Term s (PData :--> PMultiRedeemer :--> PScriptContext :--> PUnit)
multiValidator = phoistAcyclic $ plam $ \_datum redeemer ctx -> unTermCont $ do
  -- Get script purpose
  ctxF <- pletFieldsC @'["purpose"] ctx
  
  -- Match on redeemer to determine validation logic
  pure $ pmatch redeemer $ \case
    PSpendRedeemer _ ->
      -- Validate as spending script
      pmatch ctxF.purpose $ \case
        PSpending _ -> pconstant ()
        _ -> ptraceError "wrong purpose for spend"
    
    PMintRedeemer r -> do
      -- Validate as minting policy
      pmatch ctxF.purpose $ \case
        PMinting _ -> 
          pletFields @'["amount"] r $ \amountF ->
            pif (0 #< amountF.amount)
              (pconstant ())
              (ptraceError "negative mint")
        _ -> ptraceError "wrong purpose for mint"
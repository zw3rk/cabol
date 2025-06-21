{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE DataKinds #-}

-- Source: Plutarch examples
-- Time-locked vesting contract

module Vesting where

import Plutarch
import Plutarch.Api.V2
import Plutarch.Prelude
import Plutarch.DataRepr

-- Vesting datum
newtype PVestingDatum (s :: S) = PVestingDatum
  ( Term s
      ( PDataRecord
          '[ "beneficiary" ':= PPubKeyHash
           , "deadline" ':= PPOSIXTime
           ]
      )
  )
  deriving stock (Generic)
  deriving anyclass (PlutusType, PIsData, PDataFields)

instance DerivePlutusType PVestingDatum where
  type DPTStrat _ = PlutusTypeData

-- Vesting validator
vestingValidator :: Term s (PVestingDatum :--> PUnit :--> PScriptContext :--> PUnit)
vestingValidator = phoistAcyclic $ plam $ \datum _redeemer ctx -> unTermCont $ do
  -- Get fields from context
  ctxF <- pletFieldsC @'["txInfo", "purpose"] ctx
  PSpending _ <- pmatchC ctxF.purpose
  
  -- Get transaction info fields
  infoF <- pletFieldsC @'["signatories", "validRange"] ctxF.txInfo
  
  -- Get datum fields
  datumF <- pletFieldsC @'["beneficiary", "deadline"] datum
  
  -- Check beneficiary signed
  let beneficiarySigned = pelem # datumF.beneficiary # infoF.signatories
  
  -- Check deadline reached
  PInterval lb _ <- pmatchC infoF.validRange
  PLowerBound bound _ <- pmatchC lb
  PFinite time <- pmatchC bound
  let deadlineReached = datumF.deadline #<= time
  
  -- Both conditions must be true
  pure $
    pif (beneficiarySigned #&& deadlineReached)
      (pconstant ())
      (ptraceError "vesting conditions not met")
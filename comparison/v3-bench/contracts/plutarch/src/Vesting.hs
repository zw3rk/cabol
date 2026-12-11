{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | UNVERIFIED: never type-checked (see BUILD_STATUS.txt).
-- Vesting: beneficiary signed and deadline < finite validity lower bound.
-- Datum = Constr 0 [beneficiary, deadline] (../../vectors.py).
module Vesting (validator) where

import Common (signedBy)
import Plutarch.Prelude
import Plutarch.LedgerApi.V1.Time (IntervalBoundType (..), PInterval (..))
import Plutarch.LedgerApi.V3
  ( PDatumHash, PPubKeyHash, PScriptContext (..), PScriptInfo (..), PTxInfo (..) )

newtype PVestingDatum (s :: S)
  = PVestingDatum (Term s (PDataRecord '["beneficiary" ':= PPubKeyHash, "deadline" ':= PInteger]))
  deriving anyclass (PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PVestingDatum)

validator :: Term s (PAsData PScriptContext :--> PUnit)
validator = plam $ \ctx' -> unTermCont $ do
  ctx <- pmatchC ctx'
  PSpendingScript _optRef (PSome datum) <- pmatchC $ pscriptContext'scriptInfo ctx
  PVestingDatum fields <- pmatchC $ pfromData datum
  tx <- pmatchC $ pscriptContext'txInfo ctx
  pure $
    pif
      ( signedBy (pfield @"beneficiary" fields) (pdata tx)
          .&& pmatch (tx.validRange.from.boundType) (\case
                Finite lower -> pfromData (pfield @"deadline" fields) #< lower
                _ -> pconstant False)
      )
      (pconstant ())
      perror

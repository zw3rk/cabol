{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | Vesting: beneficiary signed and deadline < finite validity lower bound.
-- Datum = Constr 0 [beneficiary, deadline] (../../vectors.py).
module Vesting (validator) where

import GHC.Generics (Generic)
import Generics.SOP qualified as SOP
import Common (signedBy)
import Plutarch.Prelude
import Plutarch.LedgerApi.Interval qualified as Interval
import Plutarch.LedgerApi.Utils (PMaybeData (..))
import Plutarch.LedgerApi.V1 (pposixTime)
import Plutarch.LedgerApi.V3 (PDatum, PPubKeyHash, PScriptContext (..), PScriptInfo (..), PTxInfo (..))
import Plutarch.Unsafe (punsafeCoerce)

data PVestingDatum (s :: S) = PVestingDatum
  { pVestingDatum'beneficiary :: Term s (PAsData PPubKeyHash)
  , pVestingDatum'deadline :: Term s (PAsData PInteger)
  }
  deriving stock (Generic)
  deriving anyclass (SOP.Generic, PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PVestingDatum)

vestingDatumOf :: Term s (PAsData PDatum) -> Term s PVestingDatum
vestingDatumOf = pfromData . punsafeCoerce

validator :: Term s (PAsData PScriptContext :--> PUnit)
validator = plam $ \ctx' -> unTermCont $ do
  ctx <- pmatchC $ pfromData ctx'
  PSpendingScript _ md <- pmatchC $ pscriptContext'scriptInfo ctx
  PDJust datumD <- pmatchC md
  fields <- pmatchC $ vestingDatumOf datumD
  tx <- pmatchC $ pscriptContext'txInfo ctx
  pure $
    pif
      ( signedBy (pVestingDatum'beneficiary fields) tx
          #&& Interval.pcontains
            # (Interval.pfrom # pdata (pposixTime (pfromData (pVestingDatum'deadline fields) + 1)))
            # ptxInfo'validRange tx
      )
      (pconstant ())
      perror

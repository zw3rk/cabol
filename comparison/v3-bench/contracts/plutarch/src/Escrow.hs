{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | Escrow: Release = buyer signed + seller paid >= price;
--         Refund  = seller signed + buyer paid >= price.
-- Datum = Constr 0 [buyer, seller, price] (../../vectors.py).
module Escrow (validator) where

import GHC.Generics (Generic)
import Generics.SOP qualified as SOP
import Common (lovelacePaidTo, signedBy)
import Plutarch.Prelude
import Plutarch.LedgerApi.Utils (PMaybeData (..))
import Plutarch.LedgerApi.V3 (PDatum, PRedeemer, PPubKeyHash, PScriptContext (..), PScriptInfo (..))
import Plutarch.Unsafe (punsafeCoerce)

data PEscrowDatum (s :: S) = PEscrowDatum
  { pEscrowDatum'buyer :: Term s (PAsData PPubKeyHash)
  , pEscrowDatum'seller :: Term s (PAsData PPubKeyHash)
  , pEscrowDatum'price :: Term s (PAsData PInteger)
  }
  deriving stock (Generic)
  deriving anyclass (SOP.Generic, PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PEscrowDatum)

data PEscrowRedeemer (s :: S)
  = PRelease
  | PRefund
  deriving stock (Generic)
  deriving anyclass (SOP.Generic, PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PEscrowRedeemer)

-- | Reinterpret a ledger datum as an escrow datum (both are 'Data'-backed;
-- 'pfromData' validates the shape).
escrowDatumOf :: Term s (PAsData PDatum) -> Term s PEscrowDatum
escrowDatumOf = pfromData . punsafeCoerce

escrowRedeemerOf :: Term s PRedeemer -> Term s PEscrowRedeemer
escrowRedeemerOf = pfromData . punsafeCoerce . pdata

validator :: Term s (PAsData PScriptContext :--> PUnit)
validator = plam $ \ctx' -> unTermCont $ do
  ctx <- pmatchC $ pfromData ctx'
  PSpendingScript _ md <- pmatchC $ pscriptContext'scriptInfo ctx
  PDJust datumD <- pmatchC md
  df <- pmatchC $ escrowDatumOf datumD
  tx <- pmatchC $ pscriptContext'txInfo ctx
  let buyer = pEscrowDatum'buyer df
      seller = pEscrowDatum'seller df
      price = pfromData $ pEscrowDatum'price df
  pure $ pmatch (escrowRedeemerOf (pscriptContext'redeemer ctx)) $ \case
    PRelease ->
      pif (signedBy buyer tx #&& price #<= lovelacePaidTo seller tx) (pconstant ()) perror
    PRefund ->
      pif (signedBy seller tx #&& price #<= lovelacePaidTo buyer tx) (pconstant ()) perror

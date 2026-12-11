{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | UNVERIFIED: never type-checked (see BUILD_STATUS.txt).
-- Escrow: Release = buyer signed + seller paid >= price;
--         Refund  = seller signed + buyer paid >= price.
-- Datum = Constr 0 [buyer, seller, price] (../../vectors.py).
module Escrow (validator) where

import Common (lovelacePaidTo, signedBy)
import Plutarch.Prelude
import Plutarch.LedgerApi.V3 (PPubKeyHash, PScriptContext (..), PScriptInfo (..))

newtype PEscrowDatum (s :: S)
  = PEscrowDatum (Term s (PDataRecord '["buyer" ':= PPubKeyHash, "seller" ':= PPubKeyHash, "price" ':= PInteger]))
  deriving anyclass (PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PEscrowDatum)

data PEscrowRedeemer (s :: S)
  = PRelease
  | PRefund
  deriving stock (Generic)
  deriving anyclass (PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PEscrowRedeemer)

validator :: Term s (PAsData PScriptContext :--> PUnit)
validator = plam $ \ctx' -> unTermCont $ do
  ctx <- pmatchC ctx'
  PSpendingScript _ (PSome datum) <- pmatchC $ pscriptContext'scriptInfo ctx
  PEscrowDatum df <- pmatchC $ pfromData datum
  tx <- pmatchC $ pscriptContext'txInfo ctx
  let buyer = pfield @"buyer" df
      seller = pfield @"seller" df
      price = pfromData $ pfield @"price" df
      txd = pdata tx
  redeemer <- pmatchC $ pfromData (pscriptContext'redeemer ctx)
  pure $ pmatch redeemer $ \case
    PRelease ->
      pif (signedBy buyer txd .&& price #<= lovelacePaidTo seller txd) (pconstant ()) perror
    PRefund ->
      pif (signedBy seller txd .&& price #<= lovelacePaidTo buyer txd) (pconstant ()) perror

{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | Shared helpers for the Plutarch benchmark validators, against
-- plutarch-plutus @ 84f02d5 (plutarch 1.15.0, plutarch-ledger-api 3.8.0,
-- plutus-core 1.71.0.0, GHC 9.8.4). ABI and verdicts: ../../vectors.py.
module Common (signedBy, lovelacePaidTo, tokenPaidTo, lovelaceOf, tokenOf) where

import Plutarch.Prelude
import Plutarch.LedgerApi.AssocMap qualified as AssocMap
import Plutarch.LedgerApi.Value (PCurrencySymbol, PLedgerValue, PTokenName, padaSymbol, padaToken)
import Plutarch.LedgerApi.V3 (PPubKeyHash, PTxInfo)
import Plutarch.LedgerApi.V3.Contexts (ptxSignedBy, pvaluePaidTo)
import Plutarch.Unsafe (punsafeCoerce)

-- | Is the key among the transaction signatories?
signedBy :: Term s (PAsData PPubKeyHash) -> PTxInfo s -> Term s PBool
signedBy pkh tx = ptxSignedBy # pcon tx # pfromData pkh

-- | The underlying sorted map of a ledger value ('PLedgerValue' and
-- 'PSortedValue' are transparent newtypes over it).
ledgerMap ::
  Term s PLedgerValue ->
  Term s (AssocMap.PSortedMap PCurrencySymbol (AssocMap.PSortedMap PTokenName PInteger))
ledgerMap v = punsafeCoerce v

-- | Quantity of one asset in a ledger value, looked up directly in the
-- underlying sorted map. (A checked conversion to a builtin value would
-- reject entries with a zero quantity, e.g. an output carrying only the
-- auction token and no lovelace.)
amountOf ::
  Term s PCurrencySymbol ->
  Term s PTokenName ->
  Term s PLedgerValue ->
  Term s PInteger
amountOf cs tn v =
  pmatch (AssocMap.plookup # cs # ledgerMap v) $ \case
        PJust inner ->
          pmatch (AssocMap.plookup # tn # inner) $ \case
            PJust q -> q
            PNothing -> pconstant 0
        PNothing -> pconstant 0

-- | Total lovelace paid to the key over all outputs. Payments are summed
-- by 'pvaluePaidTo'; identical outputs are never collapsed.
lovelacePaidTo :: Term s (PAsData PPubKeyHash) -> PTxInfo s -> Term s PInteger
lovelacePaidTo target tx =
  amountOf padaSymbol padaToken (pvaluePaidTo # pcon tx # pfromData target)

-- | Total quantity of one asset held by outputs paid to the key.
tokenPaidTo ::
  Term s (PAsData PCurrencySymbol) ->
  Term s (PAsData PTokenName) ->
  Term s (PAsData PPubKeyHash) ->
  PTxInfo s ->
  Term s PInteger
tokenPaidTo cs tn target tx =
  amountOf (pfromData cs) (pfromData tn) (pvaluePaidTo # pcon tx # pfromData target)

-- | Lovelace quantity of a ledger value.
lovelaceOf :: Term s (PAsData PLedgerValue) -> Term s PInteger
lovelaceOf v = amountOf padaSymbol padaToken (pfromData v)

-- | Quantity of one asset in a ledger value.
tokenOf ::
  Term s (PAsData PCurrencySymbol) ->
  Term s (PAsData PTokenName) ->
  Term s (PAsData PLedgerValue) ->
  Term s PInteger
tokenOf cs tn v = amountOf (pfromData cs) (pfromData tn) (pfromData v)

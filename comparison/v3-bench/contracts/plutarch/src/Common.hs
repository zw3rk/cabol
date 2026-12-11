{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | UNVERIFIED: never type-checked in this environment (see
-- BUILD_STATUS.txt). Shared helpers in the TermCont idiom of
-- plutarch-docs' validator example; names checked against
-- plutarch-ledger-api @ 84f02d5f, not against a compiler.
module Common (signedBy, lovelacePaidTo, tokenPaidTo) where

import Plutarch.Prelude
import Plutarch.LedgerApi.V1.Address (PAddress (..))
import Plutarch.LedgerApi.V1.Credential (PCredential (..))
import Plutarch.LedgerApi.V2 (PTxOut (..))
import Plutarch.LedgerApi.V3 (PPubKeyHash, PTxInfo (..))
import Plutarch.LedgerApi.V3.Value (PCurrencySymbol, PTokenName, plovelaceValueOf, pvalueOf)
import qualified Plutarch.LedgerApi.V3.Value as Value

-- | Is the key among the transaction signatories?
signedBy :: Term s (PAsData PPubKeyHash) -> Term s (PAsData PTxInfo) -> Term s PBool
signedBy pkh tx = pelem # pdata pkh # pfromData (ptxInfo'signatories tx)

-- | Sum a measure over every output paid to the public key (no collapsing
-- of identical outputs).
paidTo ::
  (Term s (PAsData PTxOut) -> Term s PInteger) ->
  Term s (PAsData PPubKeyHash) ->
  Term s (PBuiltinList (PAsData PTxOut)) ->
  Term s PInteger
paidTo measure target outs =
  pfoldl # step # pconstant 0 # outs
  where
    step = plam $ \acc out -> pif (isPaymentTo target out) (measure out + acc) acc
    isPaymentTo t o = pmatch (pfromData $ ptxOut'address o) $ \case
      PAddress payment _ -> pmatch payment $ \case
        PPubKeyCredential h -> pfromData h #== pfromData t
        PScriptCredential _ -> pconstant False

lovelacePaidTo :: Term s (PAsData PPubKeyHash) -> Term s (PAsData PTxInfo) -> Term s PInteger
lovelacePaidTo target tx =
  paidTo (\o -> plovelaceValueOf # pfromData (ptxOut'value o)) target (pfromData (ptxInfo'outputs tx))

tokenPaidTo ::
  Term s (PAsData PCurrencySymbol) ->
  Term s (PAsData PTokenName) ->
  Term s (PAsData PPubKeyHash) ->
  Term s (PAsData PTxInfo) ->
  Term s PInteger
tokenPaidTo cs tn target tx =
  paidTo (\o -> pvalueOf # pdata cs # pdata tn # pfromData (ptxOut'value o)) target (pfromData (ptxInfo'outputs tx))

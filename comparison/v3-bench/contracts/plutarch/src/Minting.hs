{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | Minting: OWNER (28 x 0x0a) signed and own policy mints exactly {"TKN": 1}:
-- quantity 1 under the own policy and exactly one token name there.
-- (../../vectors.py)
module Minting (validator) where

import Common (signedBy)
import Plutarch.Prelude
import Plutarch.LedgerApi.AssocMap qualified as AssocMap
import Plutarch.LedgerApi.Value (PCurrencySymbol, PTokenName)
import Plutarch.LedgerApi.V3 (PMintValue, PPubKeyHash, PScriptContext (..), PScriptInfo (..), PTxInfo (..))
import Plutarch.LedgerApi.V3.Value (pfromMintValue, pvalueOf)
import Plutarch.Unsafe (punsafeCoerce)
import PlutusLedgerApi.V1.Crypto (PubKeyHash (..))
import PlutusLedgerApi.V1.Value (TokenName (..))

owner :: Term s (PAsData PPubKeyHash)
owner = pdata $ pconstant (PubKeyHash "\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a")

tokenName :: Term s (PAsData PTokenName)
tokenName = pdata $ pconstant (TokenName "TKN")

-- | Number of token names minted under the given policy.
mintTokenNames ::
  Term s (PAsData PCurrencySymbol) -> PTxInfo s -> Term s PInteger
mintMap ::
  Term s PMintValue ->
  Term s (AssocMap.PSortedMap PCurrencySymbol (AssocMap.PSortedMap PTokenName PInteger))
mintMap v = punsafeCoerce v

mintTokenNames policy tx =
  pmatch (AssocMap.plookup # pfromData policy # mintMap (pfromData (ptxInfo'mint tx))) $ \case
    PJust inner -> plength # (AssocMap.pkeys @PBuiltinList @AssocMap.PSortedMap # inner)
    PNothing -> pconstant 0

validator :: Term s (PAsData PScriptContext :--> PUnit)
validator = plam $ \ctx' -> unTermCont $ do
  ctx <- pmatchC $ pfromData ctx'
  PMintingScript policy <- pmatchC $ pscriptContext'scriptInfo ctx
  tx <- pmatchC $ pscriptContext'txInfo ctx
  pure $
    pif
      ( signedBy owner tx
          #&& pvalueOf # pfromData policy # pfromData tokenName # (pfromMintValue (ptxInfo'mint tx)) #== 1
          #&& mintTokenNames policy tx #== 1
      )
      (pconstant ())
      perror

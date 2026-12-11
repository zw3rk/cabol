{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | UNVERIFIED: never type-checked (see BUILD_STATUS.txt).
-- Minting: OWNER (28 x 0x0a) signed and own policy mints exactly {"TKN": 1}:
-- quantity 1 under the own policy and exactly one token name there.
module Minting (validator) where

import Common (signedBy)
import Plutarch.Prelude
import Plutarch.LedgerApi.V1 (PPubKeyHash)
import Plutarch.LedgerApi.V3 (PScriptContext (..), PScriptInfo (..), PTxInfo (..))
import Plutarch.LedgerApi.V3.Value (PTokenName, pvalueOf)
import PlutusLedgerApi.V1.Crypto (PubKeyHash (..))
import PlutusLedgerApi.V1.Value (TokenName (..))

owner :: Term s (PAsData PPubKeyHash)
owner = pconstant (PubKeyHash "\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a")

tokenName :: Term s (PAsData PTokenName)
tokenName = pconstant (TokenName "TKN")

validator :: Term s (PAsData PScriptContext :--> PUnit)
validator = plam $ \ctx' -> unTermCont $ do
  ctx <- pmatchC ctx'
  PMintingScript policy <- pmatchC $ pscriptContext'scriptInfo ctx
  tx <- pmatchC $ pscriptContext'txInfo ctx
  pure $
    pif
      ( signedBy owner (pdata tx)
          .&& pvalueOf # pdata policy # pdata tokenName # pfromData (ptxInfo'mint tx) #== 1
          .&& mintTokenNames policy tx #== 1
      )
      (pconstant ())
      perror
  where
    -- Number of token names minted under the own policy (unverified API use).
    mintTokenNames pol tx' =
      pfoldl # step # pconstant 0 # pfromData (ptxInfo'mint tx')
      where
        step = plam $ \acc entry -> pif (entryPolicy entry #== pdata pol) (acc + 1) acc
        entryPolicy e = pmatch (pfromData e) $ \(PPair k _) -> k

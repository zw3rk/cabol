{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE DataKinds #-}

-- Source: Plutarch examples
-- NFT minting policy ensuring uniqueness

module NFTMinting where

import Plutarch
import Plutarch.Api.V2
import Plutarch.Prelude

-- | NFT minting policy using UTXO uniqueness
nftMintingPolicy :: Term s (PTxOutRef :--> PScriptContext :--> PUnit)
nftMintingPolicy = phoistAcyclic $ plam $ \utxoRef ctx -> unTermCont $ do
  -- Extract context fields
  ctxF <- pletFieldsC @'["txInfo", "purpose"] ctx
  PMinting policy <- pmatchC ctxF.purpose
  
  -- Get transaction fields
  infoF <- pletFieldsC @'["inputs", "mint"] ctxF.txInfo
  
  -- Check UTXO is being spent
  let utxoSpent = pany # plam (\input -> 
        pfield @"outRef" # input #== utxoRef
      ) # infoF.inputs
  
  -- Check exactly one token minted
  mintedValue <- pletC $ pnormalize # infoF.mint
  PValue mintMap <- pmatchC mintedValue
  
  -- Get tokens for this policy
  let ownTokens = ptryLookupValue # policy # mintMap
  
  -- Sum all minted amounts (simplified)
  let totalMinted = pfoldl # plam (\acc pair -> 
        acc + (psndBuiltin # pair)
      ) # 0 # ownTokens
  
  pure $
    pif (utxoSpent #&& (totalMinted #== 1))
      (pconstant ())
      (ptraceError "invalid NFT mint")
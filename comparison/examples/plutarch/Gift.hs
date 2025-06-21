{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}

-- Source: https://github.com/Plutonomicon/pluton
-- Gift validator allowing NFT owner to gift assets

module Gift where

import Plutarch
import Plutarch.Api.V2
import Plutarch.Prelude

-- | Gift validator that checks beneficiary is signatory
giftValidator :: Term s (PByteString :--> PByteString :--> PScriptContext :--> PUnit)
giftValidator = plam $ \datum _redeemer ctxT ->
  pmatch ctxT $ \(PScriptContext ctx) ->
    plet (pfield @"txInfo" # ctx) $ \txInfo ->
      plet (pfield @"signatories" # txInfo) $ \signatories ->
        plet (pelem # punsafeCoerce datum # signatories) $ \isBeneficiary ->
          pif isBeneficiary
            (pconstant ())
            (ptraceError "not-beneficiary")
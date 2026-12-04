{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}

-- Source: https://github.com/Anastasia-Labs/design-patterns
-- Stake validator using "withdraw zero" trick

module StakeValidator where

import Plutarch
import Plutarch.Api.V2
import Plutarch.Prelude

-- | Stake validator for transaction-level validation
stakeValidator :: Term s (PData :--> PScriptContext :--> PUnit)
stakeValidator = phoistAcyclic $ plam $ \_redeemer ctx -> unTermCont $ do
  -- Extract context fields
  ctxF <- pletFieldsC @'["txInfo", "purpose"] ctx
  PRewarding _ <- pmatchC ctxF.purpose
  
  -- Get transaction inputs
  infoF <- pletFieldsC @'["inputs"] ctxF.txInfo
  
  -- Check some condition on inputs (simplified)
  let hasValidInput = pnot #$ pnull # infoF.inputs
  
  pure $
    pif hasValidInput
      (pconstant ())
      (ptraceError "invalid stake validation")
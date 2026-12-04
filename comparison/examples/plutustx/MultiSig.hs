{-# LANGUAGE DataKinds         #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell   #-}
{-# LANGUAGE TypeApplications  #-}
{-# LANGUAGE TypeFamilies      #-}

-- Source: https://github.com/IntersectMBO/plutus-apps/tree/main/examples
-- Multi-signature escrow contract (2-of-3)
-- Requires 2 out of 3 signatures to release funds

module MultiSig where

import           Plutus.V2.Ledger.Api
import qualified PlutusTx
import           PlutusTx.Prelude

data MultiSigDatum = MultiSigDatum
    { signatories      :: [PaymentPubKeyHash]
    , requiredSigs     :: Integer
    } deriving Show

PlutusTx.unstableMakeIsData ''MultiSigDatum

{-# INLINABLE mkValidator #-}
mkValidator :: MultiSigDatum -> () -> ScriptContext -> Bool
mkValidator dat () ctx = traceIfFalse "insufficient signatures" sufficientSigs
  where
    info :: TxInfo
    info = scriptContextTxInfo ctx

    signedBy :: PaymentPubKeyHash -> Bool
    signedBy pkh = txSignedBy info $ unPaymentPubKeyHash pkh

    numSigs :: Integer
    numSigs = length $ filter signedBy $ signatories dat

    sufficientSigs :: Bool
    sufficientSigs = numSigs >= requiredSigs dat

typedValidator :: TypedValidator MultiSigDatum
typedValidator = mkTypedValidator @MultiSigDatum
    $$(PlutusTx.compile [|| mkValidator ||])

validator :: Validator
validator = validatorScript typedValidator

script :: Script
script = unValidatorScript validator
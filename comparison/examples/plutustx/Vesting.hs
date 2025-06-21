{-# LANGUAGE DataKinds         #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell   #-}
{-# LANGUAGE TypeApplications  #-}
{-# LANGUAGE TypeFamilies      #-}

-- Source: https://github.com/IntersectMBO/plutus-pioneer-program/blob/main/code/Week03/src/Week03/Vesting.hs
-- Updated vesting contract from Plutus Pioneer Program
-- Demonstrates time-locked fund release

module Vesting where

import           Plutus.V2.Ledger.Api
import qualified PlutusTx
import           PlutusTx.Prelude

data VestingDatum = VestingDatum
    { beneficiary :: PaymentPubKeyHash
    , deadline    :: POSIXTime
    } deriving Show

PlutusTx.unstableMakeIsData ''VestingDatum

{-# INLINABLE mkValidator #-}
mkValidator :: VestingDatum -> () -> ScriptContext -> Bool
mkValidator dat () ctx = traceIfFalse "beneficiary's signature missing" signedByBeneficiary &&
                         traceIfFalse "deadline not reached" deadlineReached
  where
    info :: TxInfo
    info = scriptContextTxInfo ctx

    signedByBeneficiary :: Bool
    signedByBeneficiary = txSignedBy info $ unPaymentPubKeyHash $ beneficiary dat

    deadlineReached :: Bool
    deadlineReached = contains (from $ deadline dat) $ txInfoValidRange info

typedValidator :: TypedValidator VestingDatum
typedValidator = mkTypedValidator @VestingDatum
    $$(PlutusTx.compile [|| mkValidator ||])

validator :: Validator
validator = validatorScript typedValidator

script :: Script
script = unValidatorScript validator
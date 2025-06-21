{-# LANGUAGE DataKinds         #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell   #-}
{-# LANGUAGE TypeApplications  #-}
{-# LANGUAGE TypeFamilies      #-}

-- Source: https://github.com/IntersectMBO/plutus-pioneer-program/blob/main/code/Week05
-- Token minting policy example
-- Controls minting and burning of custom tokens

module TokenMinting where

import           Plutus.V2.Ledger.Api
import qualified PlutusTx
import           PlutusTx.Prelude

data MintRedeemer = MintTokens | BurnTokens
    deriving Show

PlutusTx.unstableMakeIsData ''MintRedeemer

{-# INLINABLE mkPolicy #-}
mkPolicy :: PaymentPubKeyHash -> MintRedeemer -> ScriptContext -> Bool
mkPolicy pkh redeemer ctx = case redeemer of
    MintTokens -> traceIfFalse "not signed by owner" checkSig &&
                  traceIfFalse "negative mint amount" checkMintPositive
    BurnTokens -> traceIfFalse "not signed by owner" checkSig &&
                  traceIfFalse "positive burn amount" checkBurnNegative
  where
    info :: TxInfo
    info = scriptContextTxInfo ctx

    checkSig :: Bool
    checkSig = txSignedBy info $ unPaymentPubKeyHash pkh

    mintedAmount :: Integer
    mintedAmount = case flattenValue (txInfoMint info) of
        [(_, _, amt)] -> amt
        _             -> 0

    checkMintPositive :: Bool
    checkMintPositive = mintedAmount > 0

    checkBurnNegative :: Bool
    checkBurnNegative = mintedAmount < 0

policy :: PaymentPubKeyHash -> MintingPolicy
policy pkh = mkMintingPolicyScript $
    $$(PlutusTx.compile [|| mkPolicy ||])
    `PlutusTx.applyCode`
    PlutusTx.liftCode pkh

curSymbol :: PaymentPubKeyHash -> CurrencySymbol
curSymbol = scriptCurrencySymbol . policy
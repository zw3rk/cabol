{-# LANGUAGE DataKinds         #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell   #-}
{-# LANGUAGE TypeApplications  #-}
{-# LANGUAGE TypeFamilies      #-}

-- Source: https://github.com/IntersectMBO/plutus-pioneer-program/blob/main/code/Week01
-- English auction contract
-- Highest bidder wins after deadline

module Auction where

import           Plutus.V2.Ledger.Api
import qualified PlutusTx
import           PlutusTx.Prelude

data AuctionDatum = AuctionDatum
    { seller      :: PaymentPubKeyHash
    , deadline    :: POSIXTime
    , minBid      :: Integer
    , highBidder  :: Maybe PaymentPubKeyHash
    , highBid     :: Integer
    } deriving Show

data AuctionRedeemer = Bid Integer | Close
    deriving Show

PlutusTx.unstableMakeIsData ''AuctionDatum
PlutusTx.unstableMakeIsData ''AuctionRedeemer

{-# INLINABLE mkValidator #-}
mkValidator :: AuctionDatum -> AuctionRedeemer -> ScriptContext -> Bool
mkValidator dat redeemer ctx = case redeemer of
    Bid amt -> traceIfFalse "bid too low" (amt > highBid dat) &&
               traceIfFalse "deadline passed" (to (deadline dat) `contains` txInfoValidRange info) &&
               traceIfFalse "wrong output datum" correctOutputDatum
    Close   -> traceIfFalse "deadline not reached" (from (deadline dat) `contains` txInfoValidRange info) &&
               traceIfFalse "not signed by seller" (txSignedBy info $ unPaymentPubKeyHash $ seller dat)
  where
    info :: TxInfo
    info = scriptContextTxInfo ctx

    correctOutputDatum :: Bool
    correctOutputDatum = case getContinuingOutputs ctx of
        [o] -> case txOutDatum o of
            OutputDatum (Datum d) -> case fromBuiltinData d of
                Just dat' -> dat' == dat { highBidder = Just (seller dat), highBid = highBid dat }
                Nothing   -> False
            _ -> False
        _ -> False

typedValidator :: TypedValidator AuctionDatum
typedValidator = mkTypedValidator @AuctionDatum
    $$(PlutusTx.compile [|| mkValidator ||])

validator :: Validator
validator = validatorScript typedValidator
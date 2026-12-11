{-# LANGUAGE NoImplicitPrelude #-}

-- | English auction (CU-005): PlaceBid / Close against an inline-datum state UTxO.
module Auction (compiledValidator) where

import Common (lovelacePaidTo, tokenPaidTo)
import PlutusLedgerApi.V1.Interval (contains, from, to)
import PlutusLedgerApi.V1.Value (CurrencySymbol, TokenName, getLovelace, lovelaceValueOf, valueOf)
import PlutusLedgerApi.V3
  ( Datum (..), OutputDatum (..), POSIXTime (..), PubKeyHash, Redeemer (..), ScriptContext (..)
  , ScriptInfo (..), TxInfo (..), TxOut (..) )
import PlutusLedgerApi.V3.Contexts (getContinuingOutputs, txSignedBy)
import PlutusTx
  ( BuiltinData, CompiledCode, FromData, ToData, UnsafeFromData, compile, unsafeFromBuiltinData )
import PlutusTx.AsData (asData)
import PlutusTx.Prelude

-- Wire ABI (all fields are raw Data, constructors are plain Constr):
--   AuctionDatum = Constr 0 [seller, policy, token, minBid, deadline, topBid]
--   TopBid       = Constr 0 [Bid] (SomeBid) | Constr 1 [] (NoBid)
--   Bid          = Constr 0 [bidder, amount]
--   Redeemer     = Constr 0 [bidder, amount] (PlaceBid) | Constr 1 [] (Close)
asData
  [d|
    data Bid = Bid
      { bidBidder :: PubKeyHash
      , bidAmount :: Integer
      }
      deriving newtype (Eq, ToData, FromData, UnsafeFromData)

    data TopBid = SomeBid Bid | NoBid
      deriving newtype (Eq, ToData, FromData, UnsafeFromData)

    data AuctionDatum = AuctionDatum
      { adSeller   :: PubKeyHash
      , adPolicy   :: CurrencySymbol
      , adToken    :: TokenName
      , adMinBid   :: Integer
      , adDeadline :: POSIXTime
      , adTopBid   :: TopBid
      }
      deriving newtype (Eq, ToData, FromData, UnsafeFromData)

    data AuctionRedeemer = PlaceBid PubKeyHash Integer | Close
      deriving newtype (Eq, ToData, FromData, UnsafeFromData)
    |]

-- | The bid must strictly beat the top bid (or reach the minimum for the first bid).
sufficientBid :: AuctionDatum -> Integer -> Bool
sufficientBid datum amount = case adTopBid datum of
  NoBid                 -> amount >= adMinBid datum
  SomeBid (Bid _ prev)  -> amount > prev
{-# INLINEABLE sufficientBid #-}

-- | The previous top bidder is paid back at least its bid (summed over all outputs).
refundsPrevious :: TxInfo -> AuctionDatum -> Bool
refundsPrevious info datum = case adTopBid datum of
  NoBid                    -> True
  SomeBid (Bid prevBidder prev) -> lovelacePaidTo (txInfoOutputs info) prevBidder >= prev
{-# INLINEABLE refundsPrevious #-}

-- | Exactly one continuing output: amount lovelace, >= 1 auction token, and the
-- input datum with topBid replaced by SomeBid(bidder, amount).
correctContinuation :: ScriptContext -> AuctionDatum -> PubKeyHash -> Integer -> Bool
correctContinuation ctx datum bidder amount = case getContinuingOutputs ctx of
  [o] ->
    getLovelace (lovelaceValueOf (txOutValue o)) == amount
      && valueOf (txOutValue o) (adPolicy datum) (adToken datum) >= 1
      && case txOutDatum o of
           OutputDatum (Datum newDatum) ->
             unsafeFromBuiltinData newDatum
               == AuctionDatum
                 (adSeller datum) (adPolicy datum) (adToken datum)
                 (adMinBid datum) (adDeadline datum)
                 (SomeBid (Bid bidder amount))
           _ -> False
  _ -> False
{-# INLINEABLE correctContinuation #-}

placeBid :: ScriptContext -> AuctionDatum -> PubKeyHash -> Integer -> Bool
placeBid ctx datum bidder amount =
  txSignedBy info bidder
    -- upper bound finite and < deadline
    && to (POSIXTime (getPOSIXTime (adDeadline datum) - 1)) `contains` txInfoValidRange info
    && sufficientBid datum amount
    && refundsPrevious info datum
    && correctContinuation ctx datum bidder amount
  where
    info = scriptContextTxInfo ctx
{-# INLINEABLE placeBid #-}

close :: ScriptContext -> AuctionDatum -> Bool
close ctx datum =
  -- lower bound finite and >= deadline
  from (adDeadline datum) `contains` txInfoValidRange info
    && case adTopBid datum of
      NoBid ->
        txSignedBy info seller && tokenPaidTo policy token outs seller >= 1
      SomeBid (Bid winner amount) ->
        (txSignedBy info seller || txSignedBy info winner)
          && lovelacePaidTo outs seller >= amount
          && tokenPaidTo policy token outs winner >= 1
  where
    info   = scriptContextTxInfo ctx
    outs   = txInfoOutputs info
    seller = adSeller datum
    policy = adPolicy datum
    token  = adToken datum
{-# INLINEABLE close #-}

auctionTyped :: ScriptContext -> Bool
auctionTyped ctx = case scriptContextScriptInfo ctx of
  SpendingScript _ (Just (Datum d)) ->
    let datum = unsafeFromBuiltinData d :: AuctionDatum
     in case unsafeFromBuiltinData (getRedeemer (scriptContextRedeemer ctx)) of
          PlaceBid bidder amount -> placeBid ctx datum bidder amount
          Close                  -> close ctx datum
  _ -> traceError "Auction: expected a spending script with an inline datum"
{-# INLINEABLE auctionTyped #-}

auctionUntyped :: BuiltinData -> BuiltinUnit
auctionUntyped ctx = check (auctionTyped (unsafeFromBuiltinData ctx))
{-# INLINEABLE auctionUntyped #-}

compiledValidator :: CompiledCode (BuiltinData -> BuiltinUnit)
compiledValidator = $$(compile [||auctionUntyped||])

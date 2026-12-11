{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | English auction (CU-005) on the ../../vectors.py wire ABI:
--   Datum    Constr 0 [seller, policy, token, minBid, deadline, topBid]
--   Redeemer PlaceBid { bidder, amount } (Constr 0) | Close (Constr 1)
-- PlaceBid: bidder signed; upper bound finite < deadline; bid beats
--   minBid/previous (previous bidder refunded); exactly one continuing
--   output at the own address with >= amount ADA, >= 1 token, datum updated.
-- Close: lower bound finite >= deadline; SomeBid: seller-or-winner signed,
--   seller paid >= amount, winner holds >= 1 token; NoBid: seller signed
--   and holds >= 1 token.
module Auction (validator) where

import GHC.Generics (Generic)
import Generics.SOP qualified as SOP
import Common (lovelaceOf, lovelacePaidTo, signedBy, tokenOf, tokenPaidTo)
import Plutarch.Prelude
import Plutarch.LedgerApi.Interval qualified as Interval
import Plutarch.LedgerApi.Utils (PMaybeData (..))
import Plutarch.LedgerApi.V1 (pposixTime)
import Plutarch.LedgerApi.V2 (PTxOut (..), POutputDatum (..))
import Plutarch.LedgerApi.V3 (PDatum, PRedeemer, PPubKeyHash, PScriptContext (..), PScriptInfo (..), PTxInfo (..))
import Plutarch.LedgerApi.V3.Contexts (pgetContinuingOutputs)
import Plutarch.LedgerApi.Value (PCurrencySymbol, PTokenName)
import Plutarch.Unsafe (punsafeCoerce)

data PBid (s :: S) = PBid
  { pBid'bidder :: Term s (PAsData PPubKeyHash)
  , pBid'amount :: Term s (PAsData PInteger)
  }
  deriving stock (Generic)
  deriving anyclass (SOP.Generic, PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PBid)

data PTopBid (s :: S)
  = PSomeBid (Term s (PAsData PBid))
  | PNoBid
  deriving stock (Generic)
  deriving anyclass (SOP.Generic, PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PTopBid)

data PAuctionDatum (s :: S) = PAuctionDatum
  { pAuctionDatum'seller :: Term s (PAsData PPubKeyHash)
  , pAuctionDatum'policy :: Term s (PAsData PCurrencySymbol)
  , pAuctionDatum'token :: Term s (PAsData PTokenName)
  , pAuctionDatum'minBid :: Term s (PAsData PInteger)
  , pAuctionDatum'deadline :: Term s (PAsData PInteger)
  , pAuctionDatum'topBid :: Term s (PAsData PTopBid)
  }
  deriving stock (Generic)
  deriving anyclass (SOP.Generic, PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PAuctionDatum)

data PAuctionRedeemer (s :: S)
  = PPlaceBid (Term s (PAsData PPubKeyHash)) (Term s (PAsData PInteger))
  | PClose
  deriving stock (Generic)
  deriving anyclass (SOP.Generic, PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PAuctionRedeemer)

auctionDatumOf :: Term s PDatum -> Term s PAuctionDatum
auctionDatumOf = pfromData . punsafeCoerce . pdata

auctionRedeemerOf :: Term s PRedeemer -> Term s PAuctionRedeemer
auctionRedeemerOf = pfromData . punsafeCoerce . pdata

-- | Continuing datum equals the input datum with topBid = SomeBid(bidder, amount).
datumUpdated ::
  PAuctionDatum s ->
  Term s (PAsData PPubKeyHash) ->
  Term s PInteger ->
  Term s (PAsData PTxOut) ->
  Term s PBool
datumUpdated df bidder amount cont =
  pmatch (pfromData cont) $ \out ->
    pmatch (ptxOut'datum out) $ \case
      POutputDatum inline ->
        pmatch (auctionDatumOf inline) $ \nf ->
          pAuctionDatum'seller nf #== pAuctionDatum'seller df
            #&& pAuctionDatum'policy nf #== pAuctionDatum'policy df
            #&& pAuctionDatum'token nf #== pAuctionDatum'token df
            #&& pfromData (pAuctionDatum'minBid nf) #== pfromData (pAuctionDatum'minBid df)
            #&& pfromData (pAuctionDatum'deadline nf) #== pfromData (pAuctionDatum'deadline df)
            #&& pmatch (pfromData $ pAuctionDatum'topBid nf) (unPBidCase)
      _ -> pconstant False
  where
    unPBidCase = \case
      PSomeBid nb ->
        pmatch (pfromData nb) $ \br ->
          pBid'bidder br #== bidder
            #&& pfromData (pBid'amount br) #== amount
      PNoBid -> pconstant False

validator :: Term s (PAsData PScriptContext :--> PUnit)
validator = plam $ \ctx' -> unTermCont $ do
  ctx <- pmatchC $ pfromData ctx'
  PSpendingScript _ md <- pmatchC $ pscriptContext'scriptInfo ctx
  PDJust datumD <- pmatchC md
  df <- pmatchC $ auctionDatumOf (pfromData datumD)
  tx <- pmatchC $ pscriptContext'txInfo ctx
  let seller = pAuctionDatum'seller df
      policy = pAuctionDatum'policy df
      token = pAuctionDatum'token df
      minBid = pfromData $ pAuctionDatum'minBid df
      deadline = pfromData $ pAuctionDatum'deadline df
  conts <- pletC $ pgetContinuingOutputs # pcon ctx
  pure $ pmatch (auctionRedeemerOf (pscriptContext'redeemer ctx)) $ \case
    PPlaceBid bidder amount' ->
      let amount = pfromData amount'
          cont = phead # conts
          outv = pmatch (pfromData cont) $ \out -> ptxOut'value out
          upperOk =
            Interval.pcontains
              # (Interval.pto # pdata (pposixTime (deadline - 1)))
              # ptxInfo'validRange tx
          bidOk = pmatch (pfromData $ pAuctionDatum'topBid df) $ \case
            PNoBid -> minBid #<= amount
            PSomeBid prev ->
              pmatch (pfromData prev) $ \br ->
                let prevBidder = pBid'bidder br
                    prevAmount = pfromData $ pBid'amount br
                in prevAmount #< amount
                     #&& prevAmount #<= lovelacePaidTo prevBidder tx
      in pif
           ( plength # conts #== 1
               #&& signedBy bidder tx
               #&& upperOk
               #&& bidOk
               #&& amount #<= lovelaceOf outv
               #&& 1 #<= tokenOf policy token outv
               #&& datumUpdated df bidder amount cont
           )
           (pconstant ()) perror
    PClose ->
      let lowerOk =
            Interval.pcontains
              # (Interval.pfrom # pdata (pposixTime deadline))
              # ptxInfo'validRange tx
          closeOk = pmatch (pfromData $ pAuctionDatum'topBid df) $ \case
            PSomeBid win ->
              pmatch (pfromData win) $ \br ->
                let winner = pBid'bidder br
                    winAmt = pfromData $ pBid'amount br
                in (signedBy seller tx #|| signedBy winner tx)
                     #&& winAmt #<= lovelacePaidTo seller tx
                     #&& 1 #<= tokenPaidTo policy token winner tx
            PNoBid ->
              signedBy seller tx
                #&& 1 #<= tokenPaidTo policy token seller tx
      in pif (lowerOk #&& closeOk) (pconstant ()) perror

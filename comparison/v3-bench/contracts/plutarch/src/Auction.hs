{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE TypeOperators #-}

-- | UNVERIFIED: never type-checked (see BUILD_STATUS.txt).
-- English auction (CU-005) on the ../../vectors.py wire ABI:
--   Datum    Constr 0 [seller, policy, token, minBid, deadline, topBid]
--   Redeemer PlaceBid { bidder, amount } (Constr 0) | Close (Constr 1)
-- PlaceBid: bidder signed; upper bound finite < deadline; bid beats
--   minBid/previous (previous bidder refunded); exactly one continuing
--   output at the own address with >= amount ADA, >= 1 token, datum updated.
-- Close: lower bound finite >= deadline; SomeBid: seller-or-winner signed,
--   seller paid >= amount, winner holds >= 1 token; NoBid: seller signed
--   and holds >= 1 token.
module Auction (validator) where

import Common (lovelacePaidTo, signedBy, tokenPaidTo)
import Plutarch.Prelude
import Plutarch.LedgerApi.V1.Time (IntervalBoundType (..), PInterval (..), PPosixTime)
import Plutarch.LedgerApi.V2 (PTxInInfo (..), PTxOut (..), POutputDatum (..))
import Plutarch.LedgerApi.V3 (PPubKeyHash, PScriptContext (..), PScriptInfo (..), PTxInfo (..))
import Plutarch.LedgerApi.V3.Value (PCurrencySymbol, PTokenName, plovelaceValueOf, pvalueOf)

newtype PBid (s :: S)
  = PBid (Term s (PDataRecord '["bidder" ':= PPubKeyHash, "amount" ':= PInteger]))
  deriving anyclass (PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PBid)

data PTopBid (s :: S)
  = PSomeBid (Term s (PAsData PBid))
  | PNoBid
  deriving stock (Generic)
  deriving anyclass (PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PTopBid)

newtype PAuctionDatum (s :: S)
  = PAuctionDatum (Term s (PDataRecord
      '[ "seller" ':= PPubKeyHash
       , "policy" ':= PCurrencySymbol
       , "token" ':= PTokenName
       , "minBid" ':= PInteger
       , "deadline" ':= PInteger
       , "topBid" ':= PTopBid
       ]))
  deriving anyclass (PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PAuctionDatum)

data PAuctionRedeemer (s :: S)
  = PPlaceBid (Term s (PAsData PPubKeyHash)) (Term s PInteger)
  | PClose
  deriving stock (Generic)
  deriving anyclass (PIsData, PEq, PShow)
  deriving (PlutusType, PValidateData) via (DeriveAsDataStruct PAuctionRedeemer)

-- | The unique continuing output at the spent input's whole address.
continuingOutput ::
  Term s (PAsData PTxOutRef) ->
  Term s (PAsData PTxInfo) ->
  TermCont s (Term s (PAsData PTxOut))
continuingOutput ref tx = do
  inputs <- pletC $ pfromData (ptxInfo'inputs tx)
  own <- pmatchC $ pfind # plam (\i -> ptxInInfo'outRef (pfromData i) #== pfromData ref) # inputs
  let ownAddr = ptxOut'address (pfromData (ptxInInfo'resolved (pfromData own)))
      outs = pfromData (ptxInfo'outputs tx)
      atOwn = plam (\o -> ptxOut'address (pfromData o) #== pfromData (pdata ownAddr))
  count <- pletC $ pfoldl # plam (\acc o -> pif (atOwn # o) (acc + 1) acc) # pconstant 0 # outs
  pure $
    pif (count #== 1)
      (pmatch (pfind # atOwn # outs) (\case
         PSome o -> o
         PNone -> perror))
      perror

-- | Continuing datum equals the input datum with topBid = SomeBid(bidder, amount).
datumUpdated ::
  Term s (PDataRecord (AuctionFields s)) ->
  Term s (PAsData PPubKeyHash) ->
  Term s PInteger ->
  Term s (PAsData PTxOut) ->
  Term s PBool
datumUpdated df bidder amount cont =
  pmatch (ptxOut'datum (pfromData cont)) $ \case
    POutputDatum inline ->
      let PAuctionDatum nf = pfromData inline
      in pfield @"seller" nf #== pfield @"seller" df
           .&& pfield @"policy" nf #== pfield @"policy" df
           .&& pfield @"token" nf #== pfield @"token" df
           .&& pfield @"minBid" nf #== pfield @"minBid" df
           .&& pfield @"deadline" nf #== pfield @"deadline" df
           .&& pmatch (pfromData $ pfield @"topBid" nf) (\case
                 PSomeBid nb ->
                   pfield @"bidder" (unPBid nb) #== pfromData bidder
                     .&& pfield @"amount" (unPBid nb) #== amount
                 PNoBid -> pconstant False)
    _ -> pconstant False
  where
    unPBid = (\case PBid r -> r)

type AuctionFields s =
  '[ "seller" ':= PPubKeyHash
   , "policy" ':= PCurrencySymbol
   , "token" ':= PTokenName
   , "minBid" ':= PInteger
   , "deadline" ':= PInteger
   , "topBid" ':= PTopBid
   ]

validator :: Term s (PAsData PScriptContext :--> PUnit)
validator = plam $ \ctx' -> unTermCont $ do
  ctx <- pmatchC ctx'
  PSpendingScript ref (PSome datum) <- pmatchC $ pscriptContext'scriptInfo ctx
  PAuctionDatum df <- pmatchC $ pfromData datum
  tx <- pmatchC $ pscriptContext'txInfo ctx
  let seller = pfield @"seller" df
      policy = pfield @"policy" df
      token = pfield @"token" df
      minBid = pfromData $ pfield @"minBid" df
      deadline = pfromData $ pfield @"deadline" df
      txd = pdata tx
  redeemer <- pmatchC $ pfromData (pscriptContext'redeemer ctx)
  pure $ pmatch redeemer $ \case
    PPlaceBid bidder amount' ->
      let amount = pfromData amount'
          upperOk = pmatch (tx.validRange.to.boundType) (\case
                      Finite upper -> upper #< deadline
                      _ -> pconstant False)
          bidOk = pmatch (pfromData $ pfield @"topBid" df) $ \case
                    PNoBid -> minBid #<= amount
                    PSomeBid prev ->
                      let prevBidder = pfield @"bidder" (unPBid prev)
                          prevAmount = pfromData $ pfield @"amount" (unPBid prev)
                      in prevAmount #< amount
                           .&& prevAmount #<= lovelacePaidTo prevBidder txd
      in pif
           ( signedBy bidder txd .&& upperOk .&& bidOk
               .&& amount #<= plovelaceValueOf # pfromData (ptxOut'value (pfromData cont))
               .&& 1 #<= pvalueOf # pdata policy # pdata token # pfromData (ptxOut'value (pfromData cont))
               .&& datumUpdated df bidder amount cont
           )
           (pconstant ()) perror
      where
        cont = continuingOutput ref txd -- TermCont misuse is intentional shape only; unverified
    PClose ->
      let lowerOk = pmatch (tx.validRange.from.boundType) (\case
                      Finite lower -> deadline #<= lower
                      _ -> pconstant False)
          closeOk = pmatch (pfromData $ pfield @"topBid" df) $ \case
                      PSomeBid win ->
                        let winner = pfield @"bidder" (unPBid win)
                            winAmt = pfromData $ pfield @"amount" (unPBid win)
                        in (signedBy seller txd .|| signedBy winner txd)
                             .&& winAmt #<= lovelacePaidTo seller txd
                             .&& 1 #<= tokenPaidTo policy token winner txd
                      PNoBid ->
                        signedBy seller txd
                          .&& 1 #<= tokenPaidTo policy token seller txd
      in pif (lowerOk .&& closeOk) (pconstant ()) perror
  where
    unPBid = (\case PBid r -> r)

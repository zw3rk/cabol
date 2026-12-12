import Contracts.Common

noncomputable section

namespace V3Bench

open Moist.Onchain Moist.Onchain.Prelude Moist.Cardano.V3

@[plutus_data] structure Bid where
  bidder : PubKeyHash
  amount : Int

@[plutus_data] inductive TopBid where
  | someBid : Bid → TopBid
  | noBid : TopBid

@[plutus_data] structure AuctionDatum where
  seller : PubKeyHash
  policy : CurrencySymbol
  token : TokenName
  minBid : Int
  deadline : POSIXTime
  topBid : TopBid

@[plutus_data] inductive AuctionRedeemer where
  | placeBid : PubKeyHash → Int → AuctionRedeemer
  | close : AuctionRedeemer

@[onchain] def sameAuctionDatum (expected : AuctionDatum) (next : AuctionDatum)
    (bidder : PubKeyHash) (amount : Int) : Bool :=
  equalsByteString next.seller expected.seller &&
    equalsByteString next.policy expected.policy &&
    equalsByteString next.token expected.token &&
    equalsInteger next.minBid expected.minBid &&
    equalsInteger next.deadline expected.deadline &&
    (match next.topBid with
     | .someBid nb =>
       equalsByteString nb.bidder bidder && equalsInteger nb.amount amount
     | .noBid => false)

@[onchain] def auctionValidator (context : ScriptContext) : Unit :=
  match context.scriptInfo with
  | .spendingScript reference (.justData rawDatum) =>
    let datum : AuctionDatum := PlutusData.unsafeFromData rawDatum
    let redeemer : AuctionRedeemer := PlutusData.unsafeFromData context.redeemer
    let info := context.txInfo
    match redeemer with
    | .placeBid bidder amount =>
      match info.validRange.upperBound.bound with
      | .finite upper =>
        let bidOk : Bool :=
          match datum.topBid with
          | .noBid => lessThanEqInteger datum.minBid amount
          | .someBid prev =>
            lessThanInteger prev.amount amount &&
              lessThanEqInteger prev.amount
                (paidLovelaceTo prev.bidder 0 info.outputs)
        let ownAddress := (ownInput reference info.inputs).address
        (match outputsAt ownAddress info.outputs with
         | [cont] =>
           let next : AuctionDatum :=
             PlutusData.unsafeFromData (inlineDatum cont)
           if signedBy bidder info &&
                lessThanInteger upper datum.deadline &&
                bidOk &&
                lessThanEqInteger amount (lovelaceOf cont.value) &&
                lessThanEqInteger 1 (valueOf cont.value datum.policy datum.token) &&
                sameAuctionDatum datum next bidder amount
             then () else pError
         | _ => pError)
      | _ => pError
    | .close =>
      match info.validRange.lowerBound.bound with
      | .finite lower =>
        let closeOk : Bool :=
          match datum.topBid with
          | .someBid win =>
            (signedBy datum.seller info || signedBy win.bidder info) &&
              lessThanEqInteger win.amount
                (paidLovelaceTo datum.seller 0 info.outputs) &&
              lessThanEqInteger 1
                (paidTokensTo win.bidder datum.policy datum.token 0 info.outputs)
          | .noBid =>
            signedBy datum.seller info &&
              lessThanEqInteger 1
                (paidTokensTo datum.seller datum.policy datum.token 0 info.outputs)
        if lessThanEqInteger datum.deadline lower && closeOk then () else pError
      | _ => pError
  | _ => pError

end V3Bench

package v3bench

import scalus.cardano.onchain.plutus.v3.*
import scalus.cardano.onchain.plutus.prelude.*
import scalus.compiler.Compile
import scalus.uplc.builtin.Data.toData

case class Bid(bidder: PubKeyHash, amount: Lovelace) derives FromData, ToData

enum TopBid derives FromData, ToData:
    case SomeBid(bid: Bid)
    case NoBid

// Datum: Constr 0 [seller, policy, token, minBid, deadline, topBid].
case class AuctionDatum(
    seller: PubKeyHash,
    policy: PolicyId,
    token: TokenName,
    minBid: Lovelace,
    deadline: PosixTime,
    topBid: TopBid
) derives FromData,
      ToData

// Redeemer: PlaceBid { bidder, amount } (Constr 0) | Close (Constr 1).
enum AuctionRedeemer derives FromData, ToData:
    case PlaceBid(bidder: PubKeyHash, amount: Lovelace)
    case Close

@Compile
object AuctionValidator extends Validator {
    inline override def spend(
        datum: Option[Data],
        redeemer: Data,
        txInfo: TxInfo,
        txOutRef: TxOutRef
    ): Unit = {
        val d = datum.getOrFail("Datum not found").to[AuctionDatum]

        def paidLovelaceTo(pkh: PubKeyHash): Lovelace =
            txInfo
                .findOutputsByCredential(Credential.PubKeyCredential(pkh))
                .foldLeft(Value.zero)(_ + _.value)
                .getLovelace

        def paidTokensTo(pkh: PubKeyHash): BigInt =
            txInfo
                .findOutputsByCredential(Credential.PubKeyCredential(pkh))
                .foldLeft(Value.zero)(_ + _.value)
                .quantityOf(d.policy, d.token)

        redeemer.to[AuctionRedeemer] match
            case AuctionRedeemer.PlaceBid(bidder, amount) =>
                require(txInfo.isSignedBy(bidder), "bidder must sign")
                // Upper bound finite and strictly before the deadline.
                require(
                  txInfo.validToOrFail("no finite upper bound") < d.deadline,
                  "bid at or after deadline"
                )
                d.topBid match
                    case TopBid.NoBid =>
                        require(amount >= d.minBid, "bid below minimum")
                    case TopBid.SomeBid(prev) =>
                        require(amount > prev.amount, "bid must outbid")
                        require(
                          paidLovelaceTo(prev.bidder) >= prev.amount,
                          "previous bidder not refunded"
                        )

                val ownInput = txInfo.findInputOrFail(txOutRef)
                // Exactly one continuing output at the whole own address.
                val cont = txInfo.findContinuingOutputOrFail(
                  ownInput,
                  "exactly one continuing output required"
                )
                require(
                  cont.value.getLovelace >= amount,
                  "continuing output underpaid"
                )
                require(
                  cont.value.quantityOf(d.policy, d.token) >= BigInt(1),
                  "continuing output missing auction token"
                )
                val expected = AuctionDatum(
                  d.seller,
                  d.policy,
                  d.token,
                  d.minBid,
                  d.deadline,
                  TopBid.SomeBid(Bid(bidder, amount))
                )
                val next = cont.datum.inlineOrFail[AuctionDatum](
                  "continuing output must carry inline datum"
                )
                require(next.toData === expected.toData, "continuing datum mismatch")

            case AuctionRedeemer.Close =>
                // Lower bound finite and at or after the deadline.
                require(
                  txInfo.validFromOrFail("no finite lower bound") >= d.deadline,
                  "close before deadline"
                )
                d.topBid match
                    case TopBid.SomeBid(win) =>
                        require(
                          txInfo.isSignedBy(d.seller) || txInfo.isSignedBy(win.bidder),
                          "seller or winner must sign close"
                        )
                        require(
                          paidLovelaceTo(d.seller) >= win.amount,
                          "seller underpaid at close"
                        )
                        require(
                          paidTokensTo(win.bidder) >= BigInt(1),
                          "winner missing auction token"
                        )
                    case TopBid.NoBid =>
                        require(txInfo.isSignedBy(d.seller), "seller must sign")
                        require(
                          paidTokensTo(d.seller) >= BigInt(1),
                          "seller missing auction token"
                        )
    }
}

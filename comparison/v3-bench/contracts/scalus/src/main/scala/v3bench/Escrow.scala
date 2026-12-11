package v3bench

import scalus.cardano.onchain.plutus.v3.*
import scalus.cardano.onchain.plutus.prelude.*
import scalus.compiler.Compile

// Datum: Constr 0 [buyer, seller, price]; Redeemer: Release | Refund.
case class EscrowDatum(buyer: PubKeyHash, seller: PubKeyHash, price: Lovelace)
    derives FromData,
      ToData

enum EscrowRedeemer derives FromData, ToData:
    case Release
    case Refund

@Compile
object EscrowValidator extends Validator {
    inline override def spend(
        datum: Option[Data],
        redeemer: Data,
        txInfo: TxInfo,
        txOutRef: TxOutRef
    ): Unit = {
        val d = datum.getOrFail("Datum not found").to[EscrowDatum]

        def paidLovelaceTo(pkh: PubKeyHash): Lovelace =
            txInfo
                .findOutputsByCredential(Credential.PubKeyCredential(pkh))
                .foldLeft(Value.zero)(_ + _.value)
                .getLovelace

        redeemer.to[EscrowRedeemer] match
            case EscrowRedeemer.Release =>
                require(txInfo.isSignedBy(d.buyer), "buyer must sign release")
                require(paidLovelaceTo(d.seller) >= d.price, "seller underpaid")
            case EscrowRedeemer.Refund =>
                require(txInfo.isSignedBy(d.seller), "seller must sign refund")
                require(paidLovelaceTo(d.buyer) >= d.price, "buyer underpaid")
    }
}

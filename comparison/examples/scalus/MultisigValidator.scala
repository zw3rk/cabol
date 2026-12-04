package scalus.examples

import scalus.*
import scalus.builtin.Data
import scalus.ledger.api.v3.{PubKeyHash, TxInfo, TxOutRef}
import scalus.prelude.*
import scalus.prelude.Option.Some
import scalus.prelude.Prelude.*

/** A multi-signature validator requiring M of N signatures
  */
@Compile
object MultisigValidator extends Validator {
    case class MultisigDatum(signatories: List[PubKeyHash], threshold: Int)
    
    override def spend(datum: Option[Data], redeemer: Data, tx: TxInfo, ownRef: TxOutRef): Unit = {
        val Some(datumData) = datum: @unchecked
        val multisigDatum = datumData.to[MultisigDatum]
        
        // Count valid signatures
        var validSignatures = 0
        multisigDatum.signatories.foreach { signatory =>
            if (tx.signatories.contains(signatory)) {
                validSignatures += 1
            }
        }
        
        require(validSignatures >= multisigDatum.threshold, s"Need ${multisigDatum.threshold} signatures, got $validSignatures")
    }
}
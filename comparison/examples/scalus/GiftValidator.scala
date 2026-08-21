package scalus.examples

import scalus.*
import scalus.builtin.Data
import scalus.ledger.api.v3.{PubKeyHash, TxInfo, TxOutRef}
import scalus.prelude.*
import scalus.prelude.Option.Some
import scalus.prelude.Prelude.*

/** A simple gift validator that allows only the beneficiary to claim funds
  */
@Compile
object GiftValidator extends Validator {
    override def spend(datum: Option[Data], redeemer: Data, tx: TxInfo, ownRef: TxOutRef): Unit = {
        val Some(beneficiaryData) = datum: @unchecked
        val beneficiary = beneficiaryData.to[PubKeyHash]
        val signed = tx.signatories.contains(beneficiary)
        require(signed, "Beneficiary must sign")
    }
}
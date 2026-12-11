package v3bench

import scalus.cardano.onchain.plutus.v3.*
import scalus.cardano.onchain.plutus.prelude.*
import scalus.compiler.Compile

// Datum: Constr 0 [beneficiary, deadline] (comparison/v3-bench/vectors.py).
case class VestingDatum(beneficiary: PubKeyHash, deadline: PosixTime)
    derives FromData,
      ToData

@Compile
object VestingValidator extends Validator {
    inline override def spend(
        datum: Option[Data],
        redeemer: Data,
        txInfo: TxInfo,
        txOutRef: TxOutRef
    ): Unit = {
        val d = datum.getOrFail("Datum not found").to[VestingDatum]
        require(txInfo.isSignedBy(d.beneficiary), "beneficiary must sign")
        // validFromOrFail fails on an open (-inf) lower bound.
        require(
          txInfo.validFromOrFail("no finite lower bound") > d.deadline,
          "deadline not passed"
        )
    }
}

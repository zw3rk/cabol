// Source: Scalus examples (adapted from Plutus)
// Time-locked vesting contract

package scalus.examples

import scalus.*
import scalus.builtin.*
import scalus.ledger.api.v2.*
import scalus.macros.Compile

case class VestingDatum(
    beneficiary: PubKeyHash,
    deadline: BigInt
)

@Compile
object VestingValidator {
  def vestingValidator(
      datum: Data,
      redeemer: Data,
      context: Data
  ): Unit = {
    val vestingDatum = datum.to[VestingDatum]
    val ctx = context.to[ScriptContext]
    val txInfo = ctx.txInfo
    
    // Check beneficiary has signed
    if (!txInfo.signatories.exists(_ == vestingDatum.beneficiary)) {
      throw new RuntimeException("Beneficiary signature missing")
    }
    
    // Check deadline has passed
    val validRange = txInfo.validRange
    validRange.lowerBound match {
      case LowerBound(Finite(time), _) =>
        if (time < vestingDatum.deadline) {
          throw new RuntimeException("Deadline not reached")
        }
      case _ =>
        throw new RuntimeException("Invalid time range")
    }
  }
}
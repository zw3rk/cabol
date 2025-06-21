// Source: https://github.com/nau/adastream
// Hashed Timelock Contract for atomic swaps

package scalus.examples

import scalus.*
import scalus.builtin.*
import scalus.ledger.api.v2.*
import scalus.macros.Compile

case class HTLCDatum(
    seller: PubKeyHash,
    buyer: PubKeyHash,
    hashlock: ByteString,
    deadline: BigInt
)

sealed trait HTLCRedeemer
case class Claim(preimage: ByteString) extends HTLCRedeemer
case object Refund extends HTLCRedeemer

@Compile
object HTLCContract {
  def htlcValidator(
      datum: Data,
      redeemer: Data,
      context: Data
  ): Unit = {
    val htlc = datum.to[HTLCDatum]
    val action = redeemer.to[HTLCRedeemer]
    val ctx = context.to[ScriptContext]
    val txInfo = ctx.txInfo
    
    action match {
      case Claim(preimage) =>
        // Verify preimage
        if (sha2_256(preimage) != htlc.hashlock) {
          throw new RuntimeException("Invalid preimage")
        }
        // Check buyer signed
        if (!txInfo.signatories.exists(_ == htlc.buyer)) {
          throw new RuntimeException("Buyer signature required")
        }
        
      case Refund =>
        // Check deadline passed
        val currentTime = txInfo.validRange.lowerBound match {
          case LowerBound(Finite(time), _) => time
          case _ => throw new RuntimeException("Invalid time")
        }
        if (currentTime < htlc.deadline) {
          throw new RuntimeException("Deadline not reached")
        }
        // Check seller signed
        if (!txInfo.signatories.exists(_ == htlc.seller)) {
          throw new RuntimeException("Seller signature required")
        }
    }
  }
}
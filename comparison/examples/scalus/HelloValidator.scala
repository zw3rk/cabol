// Source: https://github.com/nau-io/scalus
// Basic validator that checks redeemer message and signature

package scalus.examples

import scalus.*
import scalus.builtin.Data
import scalus.builtin.ByteString
import scalus.ledger.api.v2.*

@Compile
object HelloValidator {
  def helloValidator(
      datum: Data,
      redeemer: Data,
      context: Data
  ): Unit = {
    val ctx = context.to[ScriptContext]
    val owner = datum.to[PubKeyHash]
    val msg = redeemer.to[ByteString]
    
    // Check message is "Hello, Cardano!"
    if (msg != ByteString.fromString("Hello, Cardano!")) {
      throw new RuntimeException("Wrong message")
    }
    
    // Check transaction is signed by owner
    val signatories = ctx.txInfo.signatories
    if (!signatories.exists(_ == owner)) {
      throw new RuntimeException("Not signed by owner")
    }
  }
}
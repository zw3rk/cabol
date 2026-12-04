// Source: https://github.com/nau-io/scalus/blob/master/shared/src/main/scala/scalus/examples/PreimageValidator.scala
// Validates that a provided preimage hashes to a specific value

package scalus.examples

import scalus.*
import scalus.builtin.*
import scalus.builtin.Data.toData
import scalus.ledger.api.v3.*
import scalus.ledger.api.v3.FromDataInstances.given
import scalus.macros.Compile
import scalus.prelude.List

@Compile
object PreimageValidator {
  def preimageValidator(datum: Data, redeemer: Data, ctxData: Data): Unit = {
    val hash = datum.to[ByteString]
    val preimage = redeemer.to[ByteString]
    val ctx = ctxData.to[ScriptContext]
    
    // Verify the preimage hashes to the expected hash
    val computedHash = sha2_256(preimage)
    if (computedHash != hash) {
      throw new RuntimeException("Wrong preimage")
    }
    
    // Additionally check for a specific signature
    ctx.txInfo.signatories match {
      case List.Cons(pkh, List.Nil) =>
        // Valid - exactly one signatory
      case _ =>
        throw new RuntimeException("Requires exactly one signature")
    }
  }
}
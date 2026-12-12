package v3bench

import scalus.cardano.onchain.plutus.v3.*
import scalus.cardano.onchain.plutus.prelude.*
import scalus.compiler.Compile
import scalus.uplc.builtin.ByteString.*

// Owner-gated minting policy: OWNER (28 x 0x0a) signed and own policy mints
// exactly {"TKN": 1}; foreign policies unconstrained.
@Compile
object MintingValidator extends Validator {
    inline override def mint(
        redeemer: Data,
        policyId: PolicyId,
        txInfo: TxInfo
    ): Unit = {
        val owner = PubKeyHash(hex"0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a")
        require(txInfo.isSignedBy(owner), "owner must sign")
        require(
          txInfo.mint.hasOnly(policyId, hex"544b4e", BigInt(1)),
          "must mint exactly 1 TKN under own policy"
        )
    }
}

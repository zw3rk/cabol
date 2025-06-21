// Source: Scalus examples
// Token minting/burning policy

package scalus.examples

import scalus.*
import scalus.builtin.*
import scalus.ledger.api.v2.*
import scalus.macros.Compile

sealed trait MintAction
case object Mint extends MintAction
case object Burn extends MintAction

@Compile
object TokenMinting {
  def mintingPolicy(
      redeemer: Data,
      context: Data
  ): Unit = {
    val action = redeemer.to[MintAction]
    val ctx = context.to[ScriptContext]
    
    ctx.purpose match {
      case Minting(policyId) =>
        val minted = Value.valueOf(ctx.txInfo.mint, policyId)
        
        action match {
          case Mint =>
            // Check minting positive amount
            if (minted <= 0) {
              throw new RuntimeException("Must mint positive amount")
            }
            // Check authorized minter
            checkAuthorized(ctx.txInfo)
            
          case Burn =>
            // Check burning negative amount
            if (minted >= 0) {
              throw new RuntimeException("Must burn negative amount")
            }
            // Anyone can burn their tokens
        }
        
      case _ =>
        throw new RuntimeException("Wrong script purpose")
    }
  }
  
  def checkAuthorized(txInfo: TxInfo): Unit = {
    // Check for specific minter signature
    val authorizedMinter = PubKeyHash(hex"deadbeef")
    if (!txInfo.signatories.exists(_ == authorizedMinter)) {
      throw new RuntimeException("Not authorized to mint")
    }
  }
}
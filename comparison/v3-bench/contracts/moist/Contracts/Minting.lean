import Contracts.Common

noncomputable section

namespace V3Bench

open Moist.Plutus (AssocMap)
open Moist.Onchain Moist.Onchain.Prelude Moist.Cardano.V3

/-- Exactly one token name under `policy` in the mint, with quantity 1. -/
@[onchain] def mintsExactlyOne (policy : CurrencySymbol) (token : TokenName)
    (mint : MintValue) : Bool :=
  match Moist.Onchain.AssocMap.lookup policy mint with
  | none => false
  | some tokens =>
    if Moist.Onchain.AssocMap.hasMultiple tokens then false
    else match Moist.Onchain.AssocMap.lookup token tokens with
      | none => false
      | some amount => equalsInteger amount 1

@[onchain] def mintingValidator (context : ScriptContext) : Unit :=
  match context.scriptInfo with
  | .mintingScript policy =>
    let owner : PubKeyHash := ByteArray.mk
      #[0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a,
        0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a,
        0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a]
    let token : TokenName := ByteArray.mk #[0x54, 0x4b, 0x4e]
    if signedBy owner context.txInfo &&
          mintsExactlyOne policy token context.txInfo.mint
      then () else pError
  | _ => pError

end V3Bench

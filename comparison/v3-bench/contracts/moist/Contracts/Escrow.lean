import Contracts.Common

noncomputable section

namespace V3Bench

open Moist.Onchain Moist.Onchain.Prelude Moist.Cardano.V3

@[plutus_data] structure EscrowDatum where
  buyer : PubKeyHash
  seller : PubKeyHash
  price : Int

@[plutus_data] inductive EscrowRedeemer where
  | release
  | refund

@[onchain] def escrowValidator (context : ScriptContext) : Unit :=
  match context.scriptInfo with
  | .spendingScript _ (.justData rawDatum) =>
    let datum : EscrowDatum := PlutusData.unsafeFromData rawDatum
    let redeemer : EscrowRedeemer := PlutusData.unsafeFromData context.redeemer
    match redeemer with
    | .release =>
      if signedBy datum.buyer context.txInfo &&
            lessThanEqInteger datum.price
              (paidLovelaceTo datum.seller 0 context.txInfo.outputs)
        then () else pError
    | .refund =>
      if signedBy datum.seller context.txInfo &&
            lessThanEqInteger datum.price
              (paidLovelaceTo datum.buyer 0 context.txInfo.outputs)
        then () else pError
  | _ => pError

end V3Bench

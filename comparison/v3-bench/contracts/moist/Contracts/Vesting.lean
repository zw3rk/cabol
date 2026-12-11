import Contracts.Common

noncomputable section

namespace V3Bench

open Moist.Onchain Moist.Onchain.Prelude Moist.Cardano.V3

@[plutus_data] structure VestingDatum where
  beneficiary : PubKeyHash
  deadline : POSIXTime

@[onchain] def vestingValidator (context : ScriptContext) : Unit :=
  match context.scriptInfo with
  | .spendingScript _ (.justData rawDatum) =>
    let datum : VestingDatum := PlutusData.unsafeFromData rawDatum
    match context.txInfo.validRange.lowerBound.bound with
    | .finite lower =>
      if signedBy datum.beneficiary context.txInfo &&
            lessThanInteger datum.deadline lower
        then () else pError
    | _ => pError
  | _ => pError

end V3Bench

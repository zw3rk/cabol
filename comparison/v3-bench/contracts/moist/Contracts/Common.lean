import Moist.Onchain
import Moist.Onchain.Prelude
import Moist.Cardano.V3
import Moist.Onchain.AssocMap

noncomputable section

namespace V3Bench

open Moist.Plutus (Data AssocMap)
open Moist.Onchain Moist.Onchain.Prelude Moist.Cardano.V3

@[onchain] def containsSignature (value : PubKeyHash) : List PubKeyHash → Bool
  | [] => false
  | entry :: rest => equalsByteString value entry || containsSignature value rest

@[onchain] def signedBy (signer : PubKeyHash) (info : TxInfo) : Bool :=
  containsSignature signer info.signatories

@[onchain] def inlineDatum (output : TxOut) : Datum :=
  match output.datum with
  | .outputDatum datum => datum
  | _ => pError

@[onchain] def ownInput (reference : TxOutRef) : List TxInInfo → TxOut
  | [] => pError
  | input :: rest =>
    if dataBeq input.outRef reference then input.resolved else ownInput reference rest

@[onchain] def outputsAt (address : Address) : List TxOut → List TxOut
  | [] => []
  | output :: rest =>
    if dataBeq output.address address then output :: outputsAt address rest
    else outputsAt address rest

@[onchain] def valueOf (value : Value) (currency : CurrencySymbol) (token : TokenName) : Int :=
  match Moist.Onchain.AssocMap.lookup currency value with
  | none => 0
  | some tokens => match Moist.Onchain.AssocMap.lookup token tokens with
    | none => 0
    | some amount => amount

@[onchain] def lovelaceOf (value : Value) : Int :=
  valueOf value (ByteArray.mk #[]) (ByteArray.mk #[])

@[onchain] def addressIsPkh (address : Address) (beneficiary : PubKeyHash) : Bool :=
  match address.credential with
  | .pubKeyCredential key => equalsByteString key beneficiary
  | _ => false

@[onchain] def paidLovelaceTo (target : PubKeyHash) (accumulator : Int) : List TxOut → Int
  | [] => accumulator
  | output :: rest =>
    let amount := if addressIsPkh output.address target then lovelaceOf output.value else 0
    paidLovelaceTo target (addInteger accumulator amount) rest

@[onchain] def paidTokensTo (target : PubKeyHash) (policy : CurrencySymbol)
    (token : TokenName) (accumulator : Int) : List TxOut → Int
  | [] => accumulator
  | output :: rest =>
    let amount := if addressIsPkh output.address target then valueOf output.value policy token else 0
    paidTokensTo target policy token (addInteger accumulator amount) rest

end V3Bench

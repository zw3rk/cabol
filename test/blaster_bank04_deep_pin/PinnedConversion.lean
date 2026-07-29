import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CardanoLedgerApi.V3.Tx
import CardanoLedgerApi.V2.Tx
import CardanoLedgerApi.V1.Address
import CardanoLedgerApi.V1.Credential
import CardanoLedgerApi.V1.Scripts
import CardanoLedgerApi.V1.Value
import CardanoLedgerApi.IsData.Class
import PlutusCore.UPLC.Term
import PlutusCore.Data
import PlutusCore.Integer
import CabolBlaster.Spec

/-!
Opus B deep pin for bank-04.

Helpers are `@[reducible]` so prep `whnf` unfolds structures through toData and
can reduce UnConstr/EqualsData against product script-hash constants.
-/

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V2.Tx
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.V1.Scripts
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.IsData.Class
open PlutusCore.UPLC.Term
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

@[reducible] def bank04MkScriptOut (sh : ScriptHash) (lovelace : Integer) (datum : Data) : TxOut :=
  { txOutAddress :=
      { addressCredential := Credential.ScriptCredential sh
        addressStakingCredential := none }
    txOutValue := lovelaceValue lovelace
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }

@[reducible] def bank04MkScriptIn
    (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (lovelace : Integer) (datum : Data) :
    TxInInfo :=
  { txInInfoOutRef := ref
    txInInfoResolved := bank04MkScriptOut sh lovelace datum }

/-- Shallow list pin (list spines only). -/
def bank04PinnedSpendingInputs
    (bankIn acctIn : TxInInfo)
    (out0 out1 out2 : TxOut)
    (base : ScriptContext) : List Term :=
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo :=
    { info with
      txInfoInputs := [bankIn, acctIn]
      txInfoOutputs := [out0, out1, out2] }
  [toTerm { base with scriptContextTxInfo := pinnedInfo }]

-- Deep pin: concrete bank datum; attacker is PubKeyCredential (≠ script Constr 1).
-- Leaves: bankBefore/After, forgedBal, withdrawn, attackerPk, bankInRef, acctInRef, base.
@[reducible] def bank04DeepPinnedSpendingInputs
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (attackerPk : PubKeyHash)
    (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (base : ScriptContext) : List Term :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankIn :=
    bank04MkScriptIn bankInRef cabolScriptHash_bank_script bankBefore bankInDatum
  let acctInDatum := Data.Constr 0 [Data.I forgedBal]
  let acctIn :=
    bank04MkScriptIn acctInRef cabolScriptHash_account_script forgedBal acctInDatum
  let out0 :=
    bank04MkScriptOut cabolScriptHash_bank_script bankAfter (Data.Constr 0 [])
  let out1 :=
    bank04MkScriptOut cabolScriptHash_account_script (0 : Integer) (Data.Constr 0 [Data.I 0])
  let attacker : Address :=
    { addressCredential := Credential.PubKeyCredential attackerPk
      addressStakingCredential := none }
  let out2 : TxOut :=
    { txOutAddress := attacker
      txOutValue := lovelaceValue withdrawn
      txOutDatum := OutputDatum.NoOutputDatum
      txOutReferenceScript := none }
  let redeemer : Data :=
    Data.Constr 0
      [IsData.toData attacker, Data.I forgedBal, Data.I bankAfter, Data.I bankBefore,
       Data.I withdrawn]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo :=
    { info with
      txInfoInputs := [bankIn, acctIn]
      txInfoOutputs := [out0, out1, out2] }
  let pinnedCtx : ScriptContext :=
    { scriptContextTxInfo := pinnedInfo
      scriptContextRedeemer := redeemer
      scriptContextScriptInfo := ScriptInfo.SpendingScript bankInRef (some bankInDatum) }
  [toTerm pinnedCtx]

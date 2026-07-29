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
import PlutusCore.ByteString
import CabolBlaster.Spec

/-!
Deep pin for bank-07 (leaf-minimal residual path).

PROCEDURE accepts with ≥1 account in/out; pin one account pair so prep
residual stays tractable. Free leaves: balBefore, balAfter, bankBefore,
bankAfter. Model: balAfter = balBefore + (bankAfter - bankBefore) ∧ balAfter ≥ 0.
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
open PlutusCore.ByteString (ByteString)

def bank07PolicyAscii : ByteString :=
  { data := "57575757575757575757575757575757575757575757575757575757" }

def bank07TokenA : ByteString := { data := "A" }

def bank07AttackerPk : PubKeyHash :=
  { data := "\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA" }

def bank07BankInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 0 }

def bank07AcctInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 0 }

abbrev bank07AcctValue (lovelace qty : Integer) : Value :=
  [ (Data.B bank07PolicyAscii, Data.Map [(Data.B bank07TokenA, Data.I qty)]),
    (Data.B adaSymbol, Data.Map [(Data.B adaToken, Data.I lovelace)]) ]

abbrev bank07MkScriptOut (sh : ScriptHash) (value : Value) (datum : Data) : TxOut :=
  { txOutAddress :=
      { addressCredential := Credential.ScriptCredential sh
        addressStakingCredential := none }
    txOutValue := value
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }

abbrev bank07MkScriptIn
    (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (value : Value) (datum : Data) :
    TxInInfo :=
  { txInInfoOutRef := ref
    txInInfoResolved := bank07MkScriptOut sh value datum }

abbrev bank07DeepPinnedSpendingInputs
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext) : List Term :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankIn :=
    bank07MkScriptIn bank07BankInRef cabolScriptHash_bank_script
      (lovelaceValue bankBefore) bankInDatum
  let acctIn :=
    bank07MkScriptIn bank07AcctInRef cabolScriptHash_account_script
      (bank07AcctValue balBefore 1) (Data.Constr 0 [Data.I balBefore])
  let out0 :=
    bank07MkScriptOut cabolScriptHash_bank_script
      (lovelaceValue bankAfter) (Data.Constr 0 [])
  let out1 :=
    bank07MkScriptOut cabolScriptHash_account_script
      (bank07AcctValue balAfter 1) (Data.Constr 0 [Data.I balAfter])
  let attacker : Address :=
    { addressCredential := Credential.PubKeyCredential bank07AttackerPk
      addressStakingCredential := none }
  let redeemer : Data :=
    Data.Constr 0
      [Data.I balBefore, Data.I balAfter, IsData.toData attacker,
       Data.I bankAfter, Data.I bankBefore]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo :=
    { info with
      txInfoInputs := [bankIn, acctIn]
      txInfoOutputs := [out0, out1]
      txInfoReferenceInputs := []
      txInfoFee := (1 : Integer) }
  let pinnedCtx : ScriptContext :=
    { scriptContextTxInfo := pinnedInfo
      scriptContextRedeemer := redeemer
      scriptContextScriptInfo := ScriptInfo.SpendingScript bank07BankInRef (some bankInDatum) }
  [toTerm pinnedCtx]

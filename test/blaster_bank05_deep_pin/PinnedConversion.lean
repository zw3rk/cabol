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
import PlutusCore.UPLC.Utils
import PlutusCore.Data
import PlutusCore.Integer
import PlutusCore.ByteString
import CabolBlaster.Spec

/-! Deep pin for bank-05 fake-config drain. Leaves: fakeBal, bankBefore, bankAfter, withdrawn. -/

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V2.Tx
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.V1.Scripts
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.IsData.Class
open PlutusCore.UPLC.Term
open PlutusCore.UPLC.Utils
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

def bank05AttackerPk : PubKeyHash :=
  { data := "\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA" }

def bank05BankInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 0 }

def bank05AcctInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 0 }

abbrev bank05MkScriptOut (sh : ScriptHash) (lovelace : Integer) (datum : Data) : TxOut :=
  { txOutAddress :=
      { addressCredential := Credential.ScriptCredential sh
        addressStakingCredential := none }
    txOutValue := lovelaceValue lovelace
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }

abbrev bank05MkScriptIn
    (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (lovelace : Integer) (datum : Data) :
    TxInInfo :=
  { txInInfoOutRef := ref
    txInInfoResolved := bank05MkScriptOut sh lovelace datum }

def bank05DeepPinnedCtx
    (fakeBal bankBefore bankAfter withdrawn : Integer)
    (base : ScriptContext) : ScriptContext :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankIn :=
    bank05MkScriptIn bank05BankInRef cabolScriptHash_bank_script bankBefore bankInDatum
  let acctIn :=
    bank05MkScriptIn bank05AcctInRef cabolScriptHash_fake_account_script fakeBal
      (Data.Constr 0 [Data.I fakeBal])
  let out0 :=
    bank05MkScriptOut cabolScriptHash_bank_script bankAfter (Data.Constr 0 [])
  let out1 :=
    bank05MkScriptOut cabolScriptHash_fake_account_script (0 : Integer)
      (Data.Constr 0 [Data.I (0 : Integer)])
  let attacker : Address :=
    { addressCredential := Credential.PubKeyCredential bank05AttackerPk
      addressStakingCredential := none }
  -- Only the two script outputs fit the declared table. The address
  -- remains a redeemer field, as in the original program.
  let redeemer : Data :=
    Data.Constr 0
      [IsData.toData attacker, Data.I fakeBal, Data.I bankAfter, Data.I bankBefore, Data.I withdrawn]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo :=
    { info with
      txInfoInputs := [bankIn, acctIn]
      txInfoOutputs := [out0, out1]
      txInfoReferenceInputs := [bank05MkScriptIn cabolUtxoRef_fake_config_utxo
        cabolScriptHash_bank_script 1 (Data.Constr 0 [])]
      txInfoFee := (1 : Integer) }
  { scriptContextTxInfo := pinnedInfo
    scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank05BankInRef (some bankInDatum) }

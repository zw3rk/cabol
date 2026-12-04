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
import CabolBlaster.Spec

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

def bank07AttackerPk : PubKeyHash :=
  { data := "\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA" }
def bank07BankInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 0 }
def bank07AcctInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 0 }
abbrev bank07MkScriptOut (sh : ScriptHash) (lovelace : Integer) (datum : Data) : TxOut :=
  { txOutAddress := { addressCredential := Credential.ScriptCredential sh, addressStakingCredential := none }
    txOutValue := lovelaceValue lovelace
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }
abbrev bank07MkScriptIn (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (lovelace : Integer) (datum : Data) : TxInInfo :=
  { txInInfoOutRef := ref, txInInfoResolved := bank07MkScriptOut sh lovelace datum }

def bank07DeepPinnedCtx (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext) : ScriptContext :=
  let bankIn := bank07MkScriptIn bank07BankInRef cabolScriptHash_bank_script bankBefore (Data.Constr 0 [])
  let acctIn := bank07MkScriptIn bank07AcctInRef cabolScriptHash_account_script balBefore (Data.Constr 0 [Data.I balBefore])
  let out0 := bank07MkScriptOut cabolScriptHash_bank_script bankAfter (Data.Constr 0 [])
  let out1 := bank07MkScriptOut cabolScriptHash_account_script balAfter (Data.Constr 0 [Data.I balAfter])
  let attacker : Address := { addressCredential := Credential.PubKeyCredential bank07AttackerPk, addressStakingCredential := none }
  let out2 : TxOut := { txOutAddress := attacker, txOutValue := lovelaceValue (0 : Integer), txOutDatum := OutputDatum.NoOutputDatum, txOutReferenceScript := none }
  -- Redeemer: BEFORE, AFTER, ATTACKER, BANK-AFTER, BANK-BEFORE
  let redeemer := Data.Constr 0 [Data.I balBefore, Data.I balAfter, IsData.toData attacker, Data.I bankAfter, Data.I bankBefore]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo := { info with txInfoInputs := [bankIn, acctIn], txInfoOutputs := [out0, out1, out2], txInfoReferenceInputs := [], txInfoFee := (1 : Integer) }
  { scriptContextTxInfo := pinnedInfo, scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank07BankInRef (some (Data.Constr 0 [])) }

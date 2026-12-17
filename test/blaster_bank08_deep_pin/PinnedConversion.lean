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

def bank08AttackerPk : PubKeyHash :=
  { data := "\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA" }
def bank08BankInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 0 }
def bank08AcctInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 0 }
def bank08AcctInRef1 : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 1 }
abbrev bank08MkScriptOut (sh : ScriptHash) (lovelace : Integer) (datum : Data) : TxOut :=
  { txOutAddress := { addressCredential := Credential.ScriptCredential sh, addressStakingCredential := none }
    txOutValue := lovelaceValue lovelace
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }
abbrev bank08MkScriptIn (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (lovelace : Integer) (datum : Data) : TxInInfo :=
  { txInInfoOutRef := ref, txInInfoResolved := bank08MkScriptOut sh lovelace datum }

def bank08DeepPinnedCtx (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext) : ScriptContext :=
  let bankIn := bank08MkScriptIn bank08BankInRef cabolScriptHash_bank_script bankBefore (Data.Constr 0 [])
  let acctIn0 := bank08MkScriptIn bank08AcctInRef cabolScriptHash_account_script balBefore (Data.Constr 0 [Data.I balBefore])
  let acctIn1 := bank08MkScriptIn bank08AcctInRef1 cabolScriptHash_account_script balBefore (Data.Constr 0 [Data.I balBefore])
  let out0 := bank08MkScriptOut cabolScriptHash_bank_script bankAfter (Data.Constr 0 [])
  let out1 := bank08MkScriptOut cabolScriptHash_account_script balAfter (Data.Constr 0 [Data.I balAfter])
  let attacker : Address := { addressCredential := Credential.PubKeyCredential bank08AttackerPk, addressStakingCredential := none }
  -- Three inputs (bank + two account, second with distinct ref) and
  -- only the two script outputs, like bank-07. The attacker address
  -- remains a redeemer field, as in the original program.
  -- Redeemer: BEFORE, AFTER, ATTACKER, BANK-AFTER, BANK-BEFORE
  let redeemer := Data.Constr 0 [Data.I balBefore, Data.I balAfter, IsData.toData attacker, Data.I bankAfter, Data.I bankBefore]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo := { info with txInfoInputs := [bankIn, acctIn0, acctIn1], txInfoOutputs := [out0, out1], txInfoReferenceInputs := [], txInfoFee := (1 : Integer) }
  { scriptContextTxInfo := pinnedInfo, scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank08BankInRef (some (Data.Constr 0 [])) }

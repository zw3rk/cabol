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

/-! Deep pin for bank-04 forged-account drain. Free leaves: forgedBal, bankBefore, bankAfter, withdrawn. -/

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

def bank04AttackerPk : PubKeyHash :=
  { data := "\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA" }

def bank04BankInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 0 }

def bank04AcctInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 0 }

abbrev bank04MkScriptOut (sh : ScriptHash) (lovelace : Integer) (datum : Data) : TxOut :=
  { txOutAddress :=
      { addressCredential := Credential.ScriptCredential sh
        addressStakingCredential := none }
    txOutValue := lovelaceValue lovelace
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }

abbrev bank04MkScriptIn
    (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (lovelace : Integer) (datum : Data) :
    TxInInfo :=
  { txInInfoOutRef := ref
    txInInfoResolved := bank04MkScriptOut sh lovelace datum }

/-- Pin: 1 bank in/out, 1 account in (forged bal datum), account out datum 0, attacker payout. -/
def bank04DeepPinnedCtx
    (forgedBal bankBefore bankAfter withdrawn : Integer)
    (base : ScriptContext) : ScriptContext :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankIn :=
    bank04MkScriptIn bank04BankInRef cabolScriptHash_bank_script bankBefore bankInDatum
  let acctIn :=
    bank04MkScriptIn bank04AcctInRef cabolScriptHash_account_script forgedBal
      (Data.Constr 0 [Data.I forgedBal])
  let out0 :=
    bank04MkScriptOut cabolScriptHash_bank_script bankAfter (Data.Constr 0 [])
  let out1 :=
    bank04MkScriptOut cabolScriptHash_account_script (0 : Integer) (Data.Constr 0 [Data.I (0 : Integer)])
  let attacker : Address :=
    { addressCredential := Credential.PubKeyCredential bank04AttackerPk
      addressStakingCredential := none }
  let out2 : TxOut :=
    { txOutAddress := attacker
      txOutValue := lovelaceValue withdrawn
      txOutDatum := OutputDatum.NoOutputDatum
      txOutReferenceScript := none }
  -- Redeemer: ATTACKER, FORGED-BAL, BANK-AFTER, BANK-BEFORE, WITHDRAWN
  let redeemer : Data :=
    Data.Constr 0
      [IsData.toData attacker, Data.I forgedBal, Data.I bankAfter, Data.I bankBefore, Data.I withdrawn]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo :=
    { info with
      txInfoInputs := [bankIn, acctIn]
      txInfoOutputs := [out0, out1, out2]
      txInfoReferenceInputs := []
      txInfoFee := (1 : Integer) }
  { scriptContextTxInfo := pinnedInfo
    scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank04BankInRef (some bankInDatum) }

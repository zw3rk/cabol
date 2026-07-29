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
Opus C deep pin for bank-05 — leaf-minimal.

Only Integer leaves free (bankBefore/After, fakeBal, withdrawn) so early
EqualsData on credentials/refs reduces during prep. Refs and attacker are
concrete constants. Config reference input dropped (PROCEDURE ignores it).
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

/-- Asset policy is 56-byte *ASCII hex digits* (UPLC `#31323132…` = chars '1','2',…).
    Distinct from the 28-byte binary script hash used in ScriptCredential. -/
def bank05PolicyAscii : ByteString :=
  { data := "12121212121212121212121212121212121212121212121212121255" }

def bank05TokenA : ByteString := { data := "A" }

def bank05AttackerPk : PubKeyHash :=
  { data := "\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA" }

def bank05BankInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 0 }

def bank05AcctInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 0 }

abbrev bank05AcctValue (lovelace qty : Integer) : Value :=
  [ (Data.B bank05PolicyAscii, Data.Map [(Data.B bank05TokenA, Data.I qty)]),
    (Data.B adaSymbol, Data.Map [(Data.B adaToken, Data.I lovelace)]) ]

abbrev bank05MkScriptOut (sh : ScriptHash) (value : Value) (datum : Data) : TxOut :=
  { txOutAddress :=
      { addressCredential := Credential.ScriptCredential sh
        addressStakingCredential := none }
    txOutValue := value
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }

abbrev bank05MkScriptIn
    (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (value : Value) (datum : Data) :
    TxInInfo :=
  { txInInfoOutRef := ref
    txInInfoResolved := bank05MkScriptOut sh value datum }

/-- Deep pin leaves: only four Integers. `base` supplies unused TxInfo fields. -/
abbrev bank05DeepPinnedSpendingInputs
    (bankBefore bankAfter fakeBal withdrawn : Integer)
    (base : ScriptContext) : List Term :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankIn :=
    bank05MkScriptIn bank05BankInRef cabolScriptHash_bank_script
      (lovelaceValue bankBefore) bankInDatum
  let acctInDatum := Data.Constr 0 [Data.I fakeBal]
  let acctIn :=
    bank05MkScriptIn bank05AcctInRef cabolScriptHash_fake_account_script
      (bank05AcctValue fakeBal 1) acctInDatum
  let out0 :=
    bank05MkScriptOut cabolScriptHash_bank_script (lovelaceValue bankAfter) (Data.Constr 0 [])
  let out1 :=
    bank05MkScriptOut cabolScriptHash_fake_account_script
      (bank05AcctValue 0 1) (Data.Constr 0 [Data.I 0])
  let attacker : Address :=
    { addressCredential := Credential.PubKeyCredential bank05AttackerPk
      addressStakingCredential := none }
  let out2 : TxOut :=
    { txOutAddress := attacker
      txOutValue := lovelaceValue withdrawn
      txOutDatum := OutputDatum.NoOutputDatum
      txOutReferenceScript := none }
  let redeemer : Data :=
    Data.Constr 0
      [IsData.toData attacker, Data.I fakeBal, Data.I bankAfter, Data.I bankBefore,
       Data.I withdrawn]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo :=
    { info with
      txInfoInputs := [bankIn, acctIn]
      txInfoOutputs := [out0, out1, out2]
      txInfoReferenceInputs := []
      txInfoFee := (1 : Integer) }
  let pinnedCtx : ScriptContext :=
    { scriptContextTxInfo := pinnedInfo
      scriptContextRedeemer := redeemer
      scriptContextScriptInfo := ScriptInfo.SpendingScript bank05BankInRef (some bankInDatum) }
  [toTerm pinnedCtx]

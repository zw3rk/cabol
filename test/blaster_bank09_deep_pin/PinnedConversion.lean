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
Deep pin for bank-09 twin-bank double satisfaction.

Structure-concrete: two bank inputs (exploit shape), one bank continuation,
one account in/out with ASCII policy asset "A", attacker payout.
Free Integer leaves: balBefore, balAfter, withdrawn.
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

/-- Asset policy is 56-byte *ASCII hex digits* of the account script hash
    (UPLC `#35393539…` = chars '5','9',…). Distinct from the 28-byte binary
    account ScriptCredential hash. -/
def bank09PolicyAscii : ByteString :=
  { data := "59595959595959595959595959595959595959595959595959595959" }

def bank09TokenA : ByteString := { data := "A" }

def bank09AttackerPk : PubKeyHash :=
  { data := "\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA" }

def bank09BankInRef0 : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 0 }

def bank09BankInRef1 : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 1 }

def bank09AcctInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 0 }

abbrev bank09AcctValue (lovelace qty : Integer) : Value :=
  [ (Data.B bank09PolicyAscii, Data.Map [(Data.B bank09TokenA, Data.I qty)]),
    (Data.B adaSymbol, Data.Map [(Data.B adaToken, Data.I lovelace)]) ]

abbrev bank09MkScriptOut (sh : ScriptHash) (value : Value) (datum : Data) : TxOut :=
  { txOutAddress :=
      { addressCredential := Credential.ScriptCredential sh
        addressStakingCredential := none }
    txOutValue := value
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }

abbrev bank09MkScriptIn
    (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (value : Value) (datum : Data) :
    TxInInfo :=
  { txInInfoOutRef := ref
    txInInfoResolved := bank09MkScriptOut sh value datum }

/-- Twin-bank pin ScriptContext. Leaves: balBefore / balAfter / withdrawn only.

    Shared by deep-pin List Term conversion and single-prep composition
    (`product.prop (bank09DeepPinnedCtx …)`). -/
abbrev bank09DeepPinnedCtx
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext) : ScriptContext :=
  let bankInDatum : Data := Data.Constr 0 []
  -- Twin bank inputs (same script, distinct refs) — the exploit shape.
  let bankIn0 :=
    bank09MkScriptIn bank09BankInRef0 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankInDatum
  let bankIn1 :=
    bank09MkScriptIn bank09BankInRef1 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankInDatum
  let acctInDatum := Data.Constr 0 [Data.I balBefore]
  let acctIn :=
    bank09MkScriptIn bank09AcctInRef cabolScriptHash_account_script
      (bank09AcctValue balBefore 1) acctInDatum
  -- Single bank continuation (double-satisfaction: one out for two ins).
  let out0 :=
    bank09MkScriptOut cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) (Data.Constr 0 [])
  let out1 :=
    bank09MkScriptOut cabolScriptHash_account_script
      (bank09AcctValue balAfter 1) (Data.Constr 0 [Data.I balAfter])
  let attacker : Address :=
    { addressCredential := Credential.PubKeyCredential bank09AttackerPk
      addressStakingCredential := none }
  let out2 : TxOut :=
    { txOutAddress := attacker
      txOutValue := lovelaceValue withdrawn
      txOutDatum := OutputDatum.NoOutputDatum
      txOutReferenceScript := none }
  -- Redeemer layout: BEFORE, AFTER, ATTACKER-ADDRESS, WITHDRAWN.
  let redeemer : Data :=
    Data.Constr 0
      [Data.I balBefore, Data.I balAfter, IsData.toData attacker, Data.I withdrawn]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo :=
    { info with
      txInfoInputs := [bankIn0, bankIn1, acctIn]
      txInfoOutputs := [out0, out1, out2]
      txInfoReferenceInputs := []
      txInfoFee := (1 : Integer) }
  { scriptContextTxInfo := pinnedInfo
    scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank09BankInRef0 (some bankInDatum) }

/-- Twin-bank deep pin Term list = `spendingInputs` of the pin ctx (definitional). -/
abbrev bank09DeepPinnedSpendingInputs
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext) : List Term :=
  spendingInputs (bank09DeepPinnedCtx balBefore balAfter withdrawn base)

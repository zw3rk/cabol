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

/-! Deep pin for bank-01 deposit owner takeover. Free: balBefore/After, bankBefore/After. -/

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
open PlutusCore.ByteString (ByteString)

def bank01AttackerPk : PubKeyHash :=
  { data := "\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA" }

def bank01BankInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 0 }

def bank01AcctInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 0 }

abbrev bank01MkScriptOut (sh : ScriptHash) (lovelace : Integer) (datum : Data) : TxOut :=
  { txOutAddress :=
      { addressCredential := Credential.ScriptCredential sh
        addressStakingCredential := none }
    txOutValue := lovelaceValue lovelace
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }

abbrev bank01MkScriptIn
    (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (lovelace : Integer) (datum : Data) :
    TxInInfo :=
  { txInInfoOutRef := ref
    txInInfoResolved := bank01MkScriptOut sh lovelace datum }

/-- Structure-concrete pin context (free balance leaves). Product residual at this
    ctx is the pin-side of a real `pinned_to_original` transport (A4/Codex). -/
def bank01DeepPinnedCtx
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext) : ScriptContext :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankIn :=
    bank01MkScriptIn bank01BankInRef cabolScriptHash_bank_script bankBefore bankInDatum
  let acctIn :=
    bank01MkScriptIn bank01AcctInRef cabolScriptHash_account_script balBefore
      (Data.Constr 0 [Data.I balBefore])
  let out0 :=
    bank01MkScriptOut cabolScriptHash_bank_script bankAfter (Data.Constr 0 [])
  let out1 :=
    bank01MkScriptOut cabolScriptHash_account_script balAfter
      (Data.Constr 0 [Data.I balAfter])
  let attacker : Address :=
    { addressCredential := Credential.PubKeyCredential bank01AttackerPk
      addressStakingCredential := none }
  -- Redeemer field order matches CABOL BANK-REDEEMER:
  -- VICTIM, ATTACKER, UPDATED-BAL, BANK-AFTER, ACCOUNT-BEFORE, BANK-BEFORE
  let redeemer : Data :=
    Data.Constr 0
      [IsData.toData attacker, IsData.toData attacker, Data.I balAfter, Data.I bankAfter,
       Data.I balBefore, Data.I bankBefore]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo :=
    { info with
      txInfoInputs := [bankIn, acctIn]
      txInfoOutputs := [out0, out1]
      txInfoReferenceInputs := []
      txInfoFee := (1 : Integer) }
  { scriptContextTxInfo := pinnedInfo
    scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank01BankInRef (some bankInDatum) }

abbrev bank01DeepPinnedSpendingInputs
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext) : List Term :=
  [toTerm (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)]

/-- O5.2-style: pin Term list = spendingInputs of pin ctx (definitional). -/
theorem bank01_deep_pin_eq_spendingInputs
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext) :
    bank01DeepPinnedSpendingInputs balBefore balAfter bankBefore bankAfter base =
      spendingInputs (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base) := by
  rfl

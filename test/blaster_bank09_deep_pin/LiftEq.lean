import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CardanoLedgerApi.V2.Tx
import CardanoLedgerApi.V1.Address
import CardanoLedgerApi.V1.Credential
import CardanoLedgerApi.IsData.Class
import PlutusCore.Integer
import PlutusCore.Data
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec

/-!
# Approach 3 O5.2 — pin Term list = spendingInputs (definitional)

Pure Lean (`rfl`). Shows deep-pin input construction is the same
`[toTerm pinnedCtx]` that product residual uses via `spendingInputs`.

This is **not** product residual Halt transfer (prep specializations differ:
deep leaves free Integers in residual; product residual keeps symbolic ctx).
O5.1 free-leaf product blaster hung; this lemma only pins the Term equality
half of a future prep-correctness bridge.
-/

set_option maxHeartbeats 400000

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V2.Tx
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.IsData.Class
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)

/-- Reconstruct the deep-pin ScriptContext (same body as bank09DeepPinnedSpendingInputs). -/
def bank09DeepPinnedCtx
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext) : ScriptContext :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankIn0 :=
    bank09MkScriptIn bank09BankInRef0 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankInDatum
  let bankIn1 :=
    bank09MkScriptIn bank09BankInRef1 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankInDatum
  let acctIn :=
    bank09MkScriptIn bank09AcctInRef cabolScriptHash_account_script
      (bank09AcctValue balBefore 1) (Data.Constr 0 [Data.I balBefore])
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

/-- O5.2: deep pin Term list is definitionally `spendingInputs` of the pin ctx. -/
theorem bank09_deep_pin_eq_spendingInputs
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext) :
    bank09DeepPinnedSpendingInputs balBefore balAfter withdrawn base =
      spendingInputs (bank09DeepPinnedCtx balBefore balAfter withdrawn base) := by
  rfl

import Blaster
import PlutusCore.Data
import PlutusCore.Data.Lemmas
import PlutusCore.Integer
import PlutusCore.Integer.Lemmas
import PlutusCore.UPLC.Utils
import PlutusCore.UPLC.CekMachine
import PlutusCore.UPLC.CekValue
import PlutusCore.Bool
import PlutusCore.ByteString
import CardanoLedgerApi.V3
import CardanoLedgerApi.V1.Address
import CardanoLedgerApi.V1.Value
import CardanoLedgerApi.V1.Credential
import CardanoLedgerApi.V1.Scripts
import CardanoLedgerApi.IsData.Class
import CabolBlaster.PreparedDeep
import CabolBlaster.Spec
import CabolBlaster.PinnedConversion

set_option maxHeartbeats 0
set_option maxRecDepth 1000000

open CardanoLedgerApi.V3
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.V1.Scripts
open CardanoLedgerApi.IsData.Class
open PlutusCore.UPLC.Utils
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.CekValue
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)
open PlutusCore.ByteString (ByteString)

noncomputable def bank09_deep_residual
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext) : Prop :=
  isSuccessful (applied_bank_09_deep.prop balBefore balAfter withdrawn base)

/-- Residual success model after structure pin: account balance non-negative. -/
def bank09_deep_model
    (balBefore balAfter withdrawn : Integer)
    (_base : ScriptContext) : Prop :=
  0 ≤ balAfter

theorem bank09_deep_model_smoke
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext)
    (h : bank09_deep_model balBefore balAfter withdrawn base) :
    bank09_deep_model balBefore balAfter withdrawn base := by
  blaster (timeout: 10)

-- Residual pretty-prints bank/account hashes as concrete ByteString literals.
def bank09LitBank : ByteString :=
  { data :=
      "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x59" }

def bank09LitAcct : ByteString :=
  { data :=
      "\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59\x59" }

theorem bank09_lit_bank_eq : bank09LitBank = cabolScriptHash_bank_script := by native_decide
theorem bank09_lit_acct_eq : bank09LitAcct = cabolScriptHash_account_script := by native_decide

-- Closed ≠ spines (Data form) used by structure collapse.
theorem bank09_lit_acct_ne_bank_eq :
    Data.Constr 1 [Data.B bank09LitAcct] ≠ Data.Constr 1 [Data.B bank09LitBank] := by native_decide
theorem bank09_lit_bank_ne_acct_eq :
    Data.Constr 1 [Data.B bank09LitBank] ≠ Data.Constr 1 [Data.B bank09LitAcct] := by native_decide
theorem bank09_lit_attacker_ne_bank_eq :
    Data.Constr 0 [Data.B bank09AttackerPk] ≠ Data.Constr 1 [Data.B bank09LitBank] := by native_decide
theorem bank09_lit_attacker_ne_acct_eq :
    Data.Constr 0 [Data.B bank09AttackerPk] ≠ Data.Constr 1 [Data.B bank09LitAcct] := by native_decide
theorem bank09_acct_ne_bank_eq :
    Data.Constr 1 [Data.B cabolScriptHash_account_script] ≠
      Data.Constr 1 [Data.B cabolScriptHash_bank_script] := by native_decide
theorem bank09_bank_ne_acct_eq :
    Data.Constr 1 [Data.B cabolScriptHash_bank_script] ≠
      Data.Constr 1 [Data.B cabolScriptHash_account_script] := by native_decide
theorem bank09_attacker_ne_bank_eq :
    Data.Constr 0 [Data.B bank09AttackerPk] ≠
      Data.Constr 1 [Data.B cabolScriptHash_bank_script] := by native_decide
theorem bank09_attacker_ne_acct_eq :
    Data.Constr 0 [Data.B bank09AttackerPk] ≠
      Data.Constr 1 [Data.B cabolScriptHash_account_script] := by native_decide
theorem bank09_empty_ne_policy_eq :
    Data.B adaSymbol ≠ Data.B bank09PolicyAscii := by native_decide
theorem bank09_empty_ne_tokenA_eq :
    Data.B adaToken ≠ Data.B bank09TokenA := by native_decide
theorem bank09_policy_ne_empty_eq :
    Data.B bank09PolicyAscii ≠ Data.B adaSymbol := by native_decide
theorem bank09_tokenA_ne_empty_eq :
    Data.B bank09TokenA ≠ Data.B adaToken := by native_decide

-- BEq=false forms (simp sometimes needs these rather than ≠).
theorem bank09_nf_acct_bank :
    (Data.Constr 1 [Data.B cabolScriptHash_account_script] ==
      Data.Constr 1 [Data.B cabolScriptHash_bank_script]) = false := by native_decide
theorem bank09_nf_bank_acct :
    (Data.Constr 1 [Data.B cabolScriptHash_bank_script] ==
      Data.Constr 1 [Data.B cabolScriptHash_account_script]) = false := by native_decide
theorem bank09_nf_att_bank :
    (Data.Constr 0 [Data.B bank09AttackerPk] ==
      Data.Constr 1 [Data.B cabolScriptHash_bank_script]) = false := by native_decide
theorem bank09_nf_att_acct :
    (Data.Constr 0 [Data.B bank09AttackerPk] ==
      Data.Constr 1 [Data.B cabolScriptHash_account_script]) = false := by native_decide
theorem bank09_nf_ada_pol :
    (Data.B adaSymbol == Data.B bank09PolicyAscii) = false := by native_decide
theorem bank09_nf_ada_tok :
    (Data.B adaToken == Data.B bank09TokenA) = false := by native_decide
theorem bank09_nf_lit_acct_bank :
    (Data.Constr 1 [Data.B bank09LitAcct] ==
      Data.Constr 1 [Data.B bank09LitBank]) = false := by native_decide
theorem bank09_nf_lit_bank_acct :
    (Data.Constr 1 [Data.B bank09LitBank] ==
      Data.Constr 1 [Data.B bank09LitAcct]) = false := by native_decide
theorem bank09_nf_lit_att_bank :
    (Data.Constr 0 [Data.B bank09AttackerPk] ==
      Data.Constr 1 [Data.B bank09LitBank]) = false := by native_decide
theorem bank09_nf_lit_att_acct :
    (Data.Constr 0 [Data.B bank09AttackerPk] ==
      Data.Constr 1 [Data.B bank09LitAcct]) = false := by native_decide

-- Post-collapse: toData ScriptCredential lit ≠ toData PubKeyCredential attacker.
theorem bank09_toData_bank_ne_attacker :
    IsData.toData (Credential.ScriptCredential bank09LitBank) ≠
      IsData.toData (Credential.PubKeyCredential bank09AttackerPk) := by
  native_decide

theorem bank09_toData_acct_ne_attacker :
    IsData.toData (Credential.ScriptCredential bank09LitAcct) ≠
      IsData.toData (Credential.PubKeyCredential bank09AttackerPk) := by
  native_decide

theorem eqData_eq_beq (a b : Data) : PlutusCore.Data.eqData a b = (a == b) := by
  rfl

/-- Shared structure-collapse simp set for residual ↔ model. -/
macro "bank09_collapse_structure" : tactic => `(tactic|
  (have n1 := bank09_lit_acct_ne_bank_eq
   have n2 := bank09_lit_bank_ne_acct_eq
   have n3 := bank09_lit_attacker_ne_bank_eq
   have n4 := bank09_lit_attacker_ne_acct_eq
   have n5 := bank09_acct_ne_bank_eq
   have n6 := bank09_bank_ne_acct_eq
   have n7 := bank09_attacker_ne_bank_eq
   have n8 := bank09_attacker_ne_acct_eq
   have n9 := bank09_empty_ne_policy_eq
   have n10 := bank09_empty_ne_tokenA_eq
   have n11 := bank09_policy_ne_empty_eq
   have n12 := bank09_tokenA_ne_empty_eq
   have nf1 := bank09_nf_acct_bank
   have nf2 := bank09_nf_bank_acct
   have nf3 := bank09_nf_att_bank
   have nf4 := bank09_nf_att_acct
   have nf5 := bank09_nf_ada_pol
   have nf6 := bank09_nf_ada_tok
   have nf7 := bank09_nf_lit_acct_bank
   have nf8 := bank09_nf_lit_bank_acct
   have nf9 := bank09_nf_lit_att_bank
   have nf10 := bank09_nf_lit_att_acct
   simp (config := { maxSteps := 8000000, decide := true })
     [n1, n2, n3, n4, n5, n6, n7, n8, n9, n10, n11, n12,
      nf1, nf2, nf3, nf4, nf5, nf6, nf7, nf8, nf9, nf10,
      bank09LitBank, bank09LitAcct, bank09PolicyAscii, bank09TokenA, bank09AttackerPk,
      cabolScriptHash_bank_script, cabolScriptHash_account_script,
      ↓reduceIte, if_neg, if_pos, beq_self_eq_true] at *))

theorem bank09_deep_residual_of_model
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext)
    (h : bank09_deep_model balBefore balAfter withdrawn base) :
    bank09_deep_residual balBefore balAfter withdrawn base := by
  unfold bank09_deep_residual bank09_deep_model at *
  dsimp only [applied_bank_09_deep.prop]
  simp only [isSuccessful, isHaltState, PlutusCore.Bool.ifThenElse, eqData_eq_beq,
    PlutusCore.Data.equalsData, PlutusCore.Data.Data.beq_iff_eq] at *
  bank09_collapse_structure
  -- Measured residual after structure collapse (propspec-diag3):
  -- balBefore=balBefore ∧ balAfter=balAfter always;
  -- balAfter < 0 → Error; else every credential branch ends in Halt.
  have hNotLt : ¬ balAfter < 0 := Int.not_lt.mpr h
  have hBoolLt :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.decLt balAfter 0) : Bool) = false := by
    have : decide (balAfter < 0) = false := decide_eq_false hNotLt
    exact this
  have hEqB :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.instDecidableEq balBefore balBefore) : Bool) = true := by
    have : decide (balBefore = balBefore) = true := decide_eq_true rfl
    exact this
  have hEqA :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.instDecidableEq balAfter balAfter) : Bool) = true := by
    have : decide (balAfter = balAfter) = true := decide_eq_true rfl
    exact this
  have hLeWW :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.decLe withdrawn withdrawn) : Bool) = true := by
    have : decide (withdrawn ≤ withdrawn) = true := decide_eq_true (Int.le_refl _)
    exact this
  simp only [hBoolLt, hEqB, hEqA, hLeWW, ↓reduceIte]
  -- Remaining credential/threshold if-tree: every leaf is Halt → collapse via ite_self.
  simp only [ite_self]
  -- Now: match (if false = true then Error else Halt) …
  rw [if_neg (show ¬ (false = true) from Bool.false_ne_true)]
  trivial

theorem bank09_deep_model_of_residual
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext)
    (hRes : bank09_deep_residual balBefore balAfter withdrawn base) :
    bank09_deep_model balBefore balAfter withdrawn base := by
  unfold bank09_deep_residual bank09_deep_model at *
  dsimp only [applied_bank_09_deep.prop] at hRes
  simp only [isSuccessful, isHaltState, PlutusCore.Bool.ifThenElse, eqData_eq_beq,
    PlutusCore.Data.equalsData, PlutusCore.Data.Data.beq_iff_eq] at hRes
  bank09_collapse_structure
  have hEqB :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.instDecidableEq balBefore balBefore) : Bool) = true := by
    have : decide (balBefore = balBefore) = true := decide_eq_true rfl
    exact this
  have hEqA :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.instDecidableEq balAfter balAfter) : Bool) = true := by
    have : decide (balAfter = balAfter) = true := decide_eq_true rfl
    exact this
  have hLeWW :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.decLe withdrawn withdrawn) : Bool) = true := by
    have : decide (withdrawn ≤ withdrawn) = true := decide_eq_true (Int.le_refl _)
    exact this
  simp only [hEqB, hEqA, hLeWW, ↓reduceIte, ite_self] at hRes
  -- Residual success ⇒ ¬ (balAfter < 0) ⇒ 0 ≤ balAfter.
  have hNotLt : ¬ balAfter < 0 := by
    intro hLt
    have hBoolLt :
        (Decidable.rec (fun _ => false) (fun _ => true)
          (Int.decLt balAfter 0) : Bool) = true := by
      have : decide (balAfter < 0) = true := decide_eq_true hLt
      exact this
    -- After hBoolLt the residual is Error ⇒ hRes : False; closes goal.
    simp only [hBoolLt, ↓reduceIte] at hRes ⊢
  exact Int.not_lt.mp hNotLt

theorem bank09_deep_prop_spec
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext) :
    bank09_deep_residual balBefore balAfter withdrawn base ↔
    bank09_deep_model balBefore balAfter withdrawn base := by
  constructor
  · intro h; exact bank09_deep_model_of_residual _ _ _ _ h
  · intro h; exact bank09_deep_residual_of_model _ _ _ _ h

theorem bank09_deep_goal
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext)
    (h : bank09_deep_model balBefore balAfter withdrawn base) :
    bank09_deep_residual balBefore balAfter withdrawn base := by
  rw [bank09_deep_prop_spec]
  blaster (timeout: 10)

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

noncomputable def bank07_deep_residual
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext) : Prop :=
  isSuccessful (applied_bank_07_deep.prop balBefore balAfter bankBefore bankAfter base)

/-- Conservation + non-negative account balance. -/
def bank07_deep_model
    (balBefore balAfter bankBefore bankAfter : Integer)
    (_base : ScriptContext) : Prop :=
  balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter ∧ bankBefore ≤ bankAfter

theorem bank07_deep_model_smoke
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (h : bank07_deep_model balBefore balAfter bankBefore bankAfter base) :
    bank07_deep_model balBefore balAfter bankBefore bankAfter base := by
  blaster (timeout: 10)

def bank07LitBank : ByteString :=
  { data :=
      "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x57" }
def bank07LitAcct : ByteString :=
  { data :=
      "\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x58\x57" }

theorem bank07_nf_acct_bank :
    (Data.Constr 1 [Data.B cabolScriptHash_account_script] ==
      Data.Constr 1 [Data.B cabolScriptHash_bank_script]) = false := by native_decide
theorem bank07_nf_bank_acct :
    (Data.Constr 1 [Data.B cabolScriptHash_bank_script] ==
      Data.Constr 1 [Data.B cabolScriptHash_account_script]) = false := by native_decide
theorem bank07_nf_att_bank :
    (Data.Constr 0 [Data.B bank07AttackerPk] ==
      Data.Constr 1 [Data.B cabolScriptHash_bank_script]) = false := by native_decide
theorem bank07_nf_att_acct :
    (Data.Constr 0 [Data.B bank07AttackerPk] ==
      Data.Constr 1 [Data.B cabolScriptHash_account_script]) = false := by native_decide
theorem bank07_nf_ada_pol :
    (Data.B adaSymbol == Data.B bank07PolicyAscii) = false := by native_decide
theorem bank07_nf_ada_tok :
    (Data.B adaToken == Data.B bank07TokenA) = false := by native_decide
theorem bank07_nf_lit_acct_bank :
    (Data.Constr 1 [Data.B bank07LitAcct] ==
      Data.Constr 1 [Data.B bank07LitBank]) = false := by native_decide
theorem bank07_nf_lit_bank_acct :
    (Data.Constr 1 [Data.B bank07LitBank] ==
      Data.Constr 1 [Data.B bank07LitAcct]) = false := by native_decide
theorem bank07_ne_lit_acct_bank :
    Data.Constr 1 [Data.B bank07LitAcct] ≠ Data.Constr 1 [Data.B bank07LitBank] := by native_decide
theorem bank07_ne_lit_bank_acct :
    Data.Constr 1 [Data.B bank07LitBank] ≠ Data.Constr 1 [Data.B bank07LitAcct] := by native_decide
theorem bank07_ne_att_bank :
    Data.Constr 0 [Data.B bank07AttackerPk] ≠ Data.Constr 1 [Data.B bank07LitBank] := by native_decide
theorem bank07_ne_att_acct :
    Data.Constr 0 [Data.B bank07AttackerPk] ≠ Data.Constr 1 [Data.B bank07LitAcct] := by native_decide
theorem bank07_ne_ada_pol :
    Data.B adaSymbol ≠ Data.B bank07PolicyAscii := by native_decide
theorem bank07_ne_ada_tok :
    Data.B adaToken ≠ Data.B bank07TokenA := by native_decide

theorem eqData_eq_beq (a b : Data) : PlutusCore.Data.eqData a b = (a == b) := by rfl

macro "bank07_collapse_structure" : tactic => `(tactic|
  (have nf1 := bank07_nf_acct_bank
   have nf2 := bank07_nf_bank_acct
   have nf3 := bank07_nf_att_bank
   have nf4 := bank07_nf_att_acct
   have nf5 := bank07_nf_ada_pol
   have nf6 := bank07_nf_ada_tok
   have nf7 := bank07_nf_lit_acct_bank
   have nf8 := bank07_nf_lit_bank_acct
   have n1 := bank07_ne_lit_acct_bank
   have n2 := bank07_ne_lit_bank_acct
   have n3 := bank07_ne_att_bank
   have n4 := bank07_ne_att_acct
   have n5 := bank07_ne_ada_pol
   have n6 := bank07_ne_ada_tok
   simp (config := { maxSteps := 8000000, decide := true })
     [nf1, nf2, nf3, nf4, nf5, nf6, nf7, nf8, n1, n2, n3, n4, n5, n6,
      bank07LitBank, bank07LitAcct, bank07PolicyAscii, bank07TokenA, bank07AttackerPk,
      cabolScriptHash_bank_script, cabolScriptHash_account_script,
      ↓reduceIte, if_neg, if_pos, beq_self_eq_true] at *))

theorem bank07_deep_residual_of_model
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (h : bank07_deep_model balBefore balAfter bankBefore bankAfter base) :
    bank07_deep_residual balBefore balAfter bankBefore bankAfter base := by
  unfold bank07_deep_residual bank07_deep_model at *
  dsimp only [applied_bank_07_deep.prop]
  simp only [isSuccessful, isHaltState, PlutusCore.Bool.ifThenElse, eqData_eq_beq,
    PlutusCore.Data.equalsData, PlutusCore.Data.Data.beq_iff_eq] at *
  bank07_collapse_structure
  obtain ⟨hEq, hGe, hDep⟩ := h
  have hZeroA : 0 + bankAfter + 0 = bankAfter := by rw [Int.zero_add, Int.add_zero]
  have hZeroB : 0 + bankBefore + 0 = bankBefore := by rw [Int.zero_add, Int.add_zero]
  have hExpr : balAfter = balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0) := by
    calc
      balAfter = balBefore + (bankAfter - bankBefore) := hEq
      _ = balBefore + Int.sub bankAfter bankBefore := rfl
      _ = balBefore + Int.sub (0 + bankAfter + 0) (0 + bankBefore + 0) := by rw [hZeroA, hZeroB]
      _ = balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0) := rfl
  have hBoolEq :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.instDecidableEq balAfter
          (balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0))) : Bool) = true := by
    have : decide (balAfter = balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0)) = true :=
      decide_eq_true hExpr
    exact this
  have hNotLt : ¬ balAfter < 0 := Int.not_lt.mpr hGe
  have hBoolLt :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.decLt balAfter 0) : Bool) = false := by
    have : decide (balAfter < 0) = false := decide_eq_false hNotLt
    exact this
  -- Deposit flow: fundDiff = bankAfter - bankBefore ≥ 0  (hDep : bankBefore ≤ bankAfter)
  have hNotDep : ¬ ((0 + bankAfter + 0).sub (0 + bankBefore + 0) < 0) := by
    have hFD : (0 + bankAfter + 0).sub (0 + bankBefore + 0) = bankAfter - bankBefore := by
      rw [hZeroA, hZeroB]; rfl
    have : 0 ≤ bankAfter - bankBefore := Int.sub_nonneg_of_le hDep
    rw [hFD]; exact Int.not_lt.mpr this
  have hBoolDep :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (((0 + bankAfter + 0).sub (0 + bankBefore + 0)).decLt 0) : Bool) = false := by
    have : decide ((0 + bankAfter + 0).sub (0 + bankBefore + 0) < 0) = false :=
      decide_eq_false hNotDep
    exact this
  simp only [hBoolEq, hBoolLt, hBoolDep, ↓reduceIte]
  rw [if_neg (show ¬ (false = true) from Bool.false_ne_true)]
  trivial

theorem bank07_deep_model_of_residual
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (hRes : bank07_deep_residual balBefore balAfter bankBefore bankAfter base) :
    bank07_deep_model balBefore balAfter bankBefore bankAfter base := by
  unfold bank07_deep_residual bank07_deep_model at *
  dsimp only [applied_bank_07_deep.prop] at hRes
  simp only [isSuccessful, isHaltState, PlutusCore.Bool.ifThenElse, eqData_eq_beq,
    PlutusCore.Data.equalsData, PlutusCore.Data.Data.beq_iff_eq] at hRes
  bank07_collapse_structure
  have hZeroA : 0 + bankAfter + 0 = bankAfter := by rw [Int.zero_add, Int.add_zero]
  have hZeroB : 0 + bankBefore + 0 = bankBefore := by rw [Int.zero_add, Int.add_zero]
  by_cases hEq : balAfter = balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0)
  · have hBoolEq :
        (Decidable.rec (fun _ => false) (fun _ => true)
          (Int.instDecidableEq balAfter
            (balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0))) : Bool) = true := by
      have : decide (balAfter = balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0)) = true :=
        decide_eq_true hEq
      exact this
    simp only [hBoolEq, ↓reduceIte] at hRes
    -- fundDiff ≥ 0 from residual success
    have hNotDep : ¬ ((0 + bankAfter + 0).sub (0 + bankBefore + 0) < 0) := by
      intro hLt
      have hBoolDep :
          (Decidable.rec (fun _ => false) (fun _ => true)
            (((0 + bankAfter + 0).sub (0 + bankBefore + 0)).decLt 0) : Bool) = true := by
        have : decide ((0 + bankAfter + 0).sub (0 + bankBefore + 0) < 0) = true :=
          decide_eq_true hLt
        exact this
      simp only [hBoolDep, ↓reduceIte] at hRes ⊢
    have hDep : bankBefore ≤ bankAfter := by
      have : 0 ≤ (0 + bankAfter + 0).sub (0 + bankBefore + 0) := Int.not_lt.mp hNotDep
      have hFD : (0 + bankAfter + 0).sub (0 + bankBefore + 0) = bankAfter - bankBefore := by
        rw [hZeroA, hZeroB]; rfl
      have : 0 ≤ bankAfter - bankBefore := by rwa [hFD] at this
      exact Int.le_of_sub_nonneg this
    have hBoolDep :
        (Decidable.rec (fun _ => false) (fun _ => true)
          (((0 + bankAfter + 0).sub (0 + bankBefore + 0)).decLt 0) : Bool) = false := by
      have : decide ((0 + bankAfter + 0).sub (0 + bankBefore + 0) < 0) = false :=
        decide_eq_false hNotDep
      exact this
    simp only [hBoolDep, ↓reduceIte] at hRes
    have hNotLt : ¬ balAfter < 0 := by
      intro hLt
      have hBoolLt :
          (Decidable.rec (fun _ => false) (fun _ => true)
            (Int.decLt balAfter 0) : Bool) = true := by
        have : decide (balAfter < 0) = true := decide_eq_true hLt
        exact this
      simp only [hBoolLt, ↓reduceIte] at hRes
      have hFT : (false = true) = false := by decide
      simp only [hFT, ↓reduceIte, ite_self] at hRes ⊢
    refine ⟨?eq, Int.not_lt.mp hNotLt, hDep⟩
    calc
      balAfter = balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0) := hEq
      _ = balBefore + Int.sub (0 + bankAfter + 0) (0 + bankBefore + 0) := rfl
      _ = balBefore + Int.sub bankAfter bankBefore := by rw [hZeroA, hZeroB]
      _ = balBefore + (bankAfter - bankBefore) := rfl
  · have hBoolEq :
        (Decidable.rec (fun _ => false) (fun _ => true)
          (Int.instDecidableEq balAfter
            (balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0))) : Bool) = false := by
      have : decide (balAfter = balBefore + (0 + bankAfter + 0).sub (0 + bankBefore + 0)) = false :=
        decide_eq_false hEq
      exact this
    simp only [hBoolEq, ↓reduceIte] at hRes
    -- residual Error under ¬hEq (fundDiff branches both Error)
    by_cases hDepLt : (0 + bankAfter + 0).sub (0 + bankBefore + 0) < 0
    · have hBoolDep :
          (Decidable.rec (fun _ => false) (fun _ => true)
            (((0 + bankAfter + 0).sub (0 + bankBefore + 0)).decLt 0) : Bool) = true := by
        have : decide ((0 + bankAfter + 0).sub (0 + bankBefore + 0) < 0) = true :=
          decide_eq_true hDepLt
        exact this
      simp only [hBoolDep, ↓reduceIte] at hRes ⊢
    · have hBoolDep :
          (Decidable.rec (fun _ => false) (fun _ => true)
            (((0 + bankAfter + 0).sub (0 + bankBefore + 0)).decLt 0) : Bool) = false := by
        have : decide ((0 + bankAfter + 0).sub (0 + bankBefore + 0) < 0) = false :=
          decide_eq_false hDepLt
        exact this
      simp only [hBoolDep, ↓reduceIte] at hRes
      -- Residual: if false=true then Error else (if false=true then … else Error) → Error
      have hFT : ¬ (false = true) := Bool.false_ne_true
      rw [if_neg hFT, if_neg hFT] at hRes
      exact False.elim hRes

theorem bank07_deep_prop_spec
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext) :
    bank07_deep_residual balBefore balAfter bankBefore bankAfter base ↔
    bank07_deep_model balBefore balAfter bankBefore bankAfter base := by
  constructor
  · intro h; exact bank07_deep_model_of_residual _ _ _ _ _ h
  · intro h; exact bank07_deep_residual_of_model _ _ _ _ _ h

theorem bank07_deep_goal
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (h : bank07_deep_model balBefore balAfter bankBefore bankAfter base) :
    bank07_deep_residual balBefore balAfter bankBefore bankAfter base := by
  rw [bank07_deep_prop_spec]
  blaster (timeout: 10)

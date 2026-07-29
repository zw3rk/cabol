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

noncomputable def bank05_deep_residual
    (bankBefore bankAfter fakeBal withdrawn : Integer)
    (base : ScriptContext) : Prop :=
  isSuccessful (applied_bank_05_deep.prop bankBefore bankAfter fakeBal withdrawn base)

/-- Arith model: account out 0 = fakeBal + (bankAfter - bankBefore). -/
def bank05_deep_model
    (bankBefore bankAfter fakeBal withdrawn : Integer)
    (_base : ScriptContext) : Prop :=
  (0 == Int.add fakeBal (Int.sub bankAfter bankBefore)) = true

theorem bank05_deep_model_smoke
    (bankBefore bankAfter fakeBal withdrawn : Integer)
    (base : ScriptContext)
    (h : bank05_deep_model bankBefore bankAfter fakeBal withdrawn base) :
    bank05_deep_model bankBefore bankAfter fakeBal withdrawn base := by
  blaster (timeout: 10)

theorem bank05_fake_bs_ne_bank_bs :
    (cabolScriptHash_fake_account_script == cabolScriptHash_bank_script) = false := by
  native_decide

theorem bank05_bank_bs_ne_fake_bs :
    (cabolScriptHash_bank_script == cabolScriptHash_fake_account_script) = false := by
  native_decide

/-- Prop equality form (after simp beq_iff_eq turns == into =). -/
theorem bank05_fake_constr_ne_bank_eq :
    Data.Constr 1 [Data.B cabolScriptHash_fake_account_script] ≠
      Data.Constr 1 [Data.B cabolScriptHash_bank_script] := by
  native_decide

theorem bank05_bank_constr_ne_fake_eq :
    Data.Constr 1 [Data.B cabolScriptHash_bank_script] ≠
      Data.Constr 1 [Data.B cabolScriptHash_fake_account_script] := by
  native_decide

theorem bank05_attacker_ne_bank_eq :
    Data.Constr 0 [Data.B bank05AttackerPk] ≠
      Data.Constr 1 [Data.B cabolScriptHash_bank_script] := by
  native_decide

theorem bank05_fake_constr_ne_bank_constr :
    (Data.Constr 1 [Data.B cabolScriptHash_fake_account_script] ==
      Data.Constr 1 [Data.B cabolScriptHash_bank_script]) = false := by
  native_decide

theorem bank05_bank_constr_ne_fake_constr :
    (Data.Constr 1 [Data.B cabolScriptHash_bank_script] ==
      Data.Constr 1 [Data.B cabolScriptHash_fake_account_script]) = false := by
  native_decide

theorem bank05_attacker_constr0_ne_bank :
    (Data.Constr 0 [Data.B bank05AttackerPk] ==
      Data.Constr 1 [Data.B cabolScriptHash_bank_script]) = false := by
  native_decide

theorem bank05_empty_ne_policy :
    (Data.B (adaSymbol) == Data.B bank05PolicyAscii) = false := by
  native_decide

theorem bank05_empty_ne_tokenA :
    (Data.B (adaToken) == Data.B bank05TokenA) = false := by
  native_decide

theorem bank05_empty_ne_policy_eq :
    Data.B adaSymbol ≠ Data.B bank05PolicyAscii := by
  native_decide

theorem bank05_empty_ne_tokenA_eq :
    Data.B adaToken ≠ Data.B bank05TokenA := by
  native_decide

theorem eqData_eq_beq (a b : Data) : PlutusCore.Data.eqData a b = (a == b) := by
  rfl

theorem toData_scriptCredential (sh : ScriptHash) :
    IsData.toData (Credential.ScriptCredential sh) = Data.Constr 1 [Data.B sh] := by
  simp [IsData.toData, mkDataConstr]

theorem toData_pubKeyCredential (pk : PubKeyHash) :
    IsData.toData (Credential.PubKeyCredential pk) = Data.Constr 0 [Data.B pk] := by
  simp [IsData.toData, mkDataConstr]

theorem constr0_ne_constr1 (xs ys : List Data) :
    (Data.Constr 0 xs == Data.Constr 1 ys) = false := by
  simp [PlutusCore.Data.Data.beq_iff_eq]

-- Literal spines as residual pretty-prints them (match prep unfold).
def bank05LitFake : ByteString :=
  { data :=
      "\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x55" }
def bank05LitBank : ByteString :=
  { data :=
      "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x55" }

theorem bank05_lit_fake_eq : bank05LitFake = cabolScriptHash_fake_account_script := by
  native_decide
theorem bank05_lit_bank_eq : bank05LitBank = cabolScriptHash_bank_script := by
  native_decide

theorem bank05_lit_fake_ne_bank_eq :
    Data.Constr 1 [Data.B bank05LitFake] ≠ Data.Constr 1 [Data.B bank05LitBank] := by
  native_decide
theorem bank05_lit_bank_ne_fake_eq :
    Data.Constr 1 [Data.B bank05LitBank] ≠ Data.Constr 1 [Data.B bank05LitFake] := by
  native_decide
theorem bank05_lit_attacker_ne_bank_eq :
    Data.Constr 0 [Data.B bank05AttackerPk] ≠ Data.Constr 1 [Data.B bank05LitBank] := by
  native_decide
theorem bank05_lit_ada_ne_policy_eq :
    Data.B adaSymbol ≠ Data.B bank05PolicyAscii := by
  native_decide
theorem bank05_lit_ada_ne_token_eq :
    Data.B adaToken ≠ Data.B bank05TokenA := by
  native_decide

theorem bank05_deep_residual_of_model
    (bankBefore bankAfter fakeBal withdrawn : Integer)
    (base : ScriptContext)
    (h : bank05_deep_model bankBefore bankAfter fakeBal withdrawn base) :
    bank05_deep_residual bankBefore bankAfter fakeBal withdrawn base := by
  unfold bank05_deep_residual bank05_deep_model at *
  dsimp only [applied_bank_05_deep.prop]
  simp only [isSuccessful, isHaltState, PlutusCore.Bool.ifThenElse, eqData_eq_beq,
    PlutusCore.Data.equalsData, PlutusCore.Data.Data.beq_iff_eq] at *
  -- Collapse closed Data ≠ via local facts + if_neg.
  have n1 := bank05_lit_fake_ne_bank_eq
  have n2 := bank05_lit_bank_ne_fake_eq
  have n3 := bank05_lit_attacker_ne_bank_eq
  have n4 := bank05_lit_ada_ne_policy_eq
  have n5 := bank05_lit_ada_ne_token_eq
  have n6 := bank05_fake_constr_ne_bank_eq
  have n7 := bank05_bank_constr_ne_fake_eq
  have n8 := bank05_attacker_ne_bank_eq
  have n9 := bank05_empty_ne_policy_eq
  have n10 := bank05_empty_ne_tokenA_eq
  simp (config := { maxSteps := 4000000, decide := true })
    [n1, n2, n3, n4, n5, n6, n7, n8, n9, n10,
     bank05LitFake, bank05LitBank, bank05PolicyAscii, bank05TokenA, bank05AttackerPk,
     cabolScriptHash_bank_script, cabolScriptHash_fake_account_script,
     ↓reduceIte, if_neg, if_pos, beq_self_eq_true] at *
  -- Residual after structure collapse (measured):
  -- if Decidable.rec … (0 = fakeBal + (0+after+0+0).sub (0+before+0)) = true
  -- then Halt else Error
  have hZeroA : 0 + bankAfter + 0 + 0 = bankAfter := by
    rw [Int.zero_add, Int.add_zero, Int.add_zero]
  have hZeroB : 0 + bankBefore + 0 = bankBefore := by
    rw [Int.zero_add, Int.add_zero]
  have hExpr : 0 = fakeBal + (0 + bankAfter + 0 + 0).sub (0 + bankBefore + 0) := by
    have hm : 0 = fakeBal + Int.sub bankAfter bankBefore := by
      first
      | exact h
      | simpa [beq_iff_eq, decide_eq_true_eq] using h
    calc
      0 = fakeBal + Int.sub bankAfter bankBefore := hm
      _ = fakeBal + Int.sub (0 + bankAfter + 0 + 0) (0 + bankBefore + 0) := by
            rw [hZeroA, hZeroB]
      _ = fakeBal + (0 + bankAfter + 0 + 0).sub (0 + bankBefore + 0) := rfl
  have hBool :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.instDecidableEq 0
          (fakeBal + (0 + bankAfter + 0 + 0).sub (0 + bankBefore + 0))) : Bool) = true := by
    have : decide (0 = fakeBal + (0 + bankAfter + 0 + 0).sub (0 + bankBefore + 0)) = true :=
      decide_eq_true hExpr
    exact this
  simp only [hBool, ↓reduceIte]

theorem bank05_deep_model_of_residual
    (bankBefore bankAfter fakeBal withdrawn : Integer)
    (base : ScriptContext)
    (hRes : bank05_deep_residual bankBefore bankAfter fakeBal withdrawn base) :
    bank05_deep_model bankBefore bankAfter fakeBal withdrawn base := by
  unfold bank05_deep_residual bank05_deep_model at *
  dsimp only [applied_bank_05_deep.prop] at hRes
  simp only [isSuccessful, isHaltState, PlutusCore.Bool.ifThenElse, eqData_eq_beq,
    PlutusCore.Data.equalsData, PlutusCore.Data.Data.beq_iff_eq] at hRes
  have n1 := bank05_lit_fake_ne_bank_eq
  have n2 := bank05_lit_bank_ne_fake_eq
  have n3 := bank05_lit_attacker_ne_bank_eq
  have n4 := bank05_lit_ada_ne_policy_eq
  have n5 := bank05_lit_ada_ne_token_eq
  have n6 := bank05_fake_constr_ne_bank_eq
  have n7 := bank05_bank_constr_ne_fake_eq
  have n8 := bank05_attacker_ne_bank_eq
  have n9 := bank05_empty_ne_policy_eq
  have n10 := bank05_empty_ne_tokenA_eq
  simp (config := { maxSteps := 4000000, decide := true })
    [n1, n2, n3, n4, n5, n6, n7, n8, n9, n10,
     bank05LitFake, bank05LitBank, bank05PolicyAscii, bank05TokenA, bank05AttackerPk,
     cabolScriptHash_bank_script, cabolScriptHash_fake_account_script,
     ↓reduceIte, if_neg, if_pos, beq_self_eq_true] at hRes
  have hZeroA : 0 + bankAfter + 0 + 0 = bankAfter := by
    rw [Int.zero_add, Int.add_zero, Int.add_zero]
  have hZeroB : 0 + bankBefore + 0 = bankBefore := by
    rw [Int.zero_add, Int.add_zero]
  -- Inverse: residual success ⇒ arith equality ⇒ model.
  by_cases hEq : 0 = fakeBal + (0 + bankAfter + 0 + 0).sub (0 + bankBefore + 0)
  · have : 0 = fakeBal + Int.sub bankAfter bankBefore := by
      calc
        0 = fakeBal + (0 + bankAfter + 0 + 0).sub (0 + bankBefore + 0) := hEq
        _ = fakeBal + Int.sub (0 + bankAfter + 0 + 0) (0 + bankBefore + 0) := rfl
        _ = fakeBal + Int.sub bankAfter bankBefore := by rw [hZeroA, hZeroB]
    exact decide_eq_true this
  · -- residual Error under ¬hEq ⇒ hRes is False
    have hBool :
        (Decidable.rec (fun _ => false) (fun _ => true)
          (Int.instDecidableEq 0
            (fakeBal + (0 + bankAfter + 0 + 0).sub (0 + bankBefore + 0))) : Bool) = false := by
      have : decide (0 = fakeBal + (0 + bankAfter + 0 + 0).sub (0 + bankBefore + 0)) = false :=
        decide_eq_false hEq
      exact this
    simp only [hBool, ↓reduceIte] at hRes
    -- hRes : match Error with | Halt => True | _ => False  ≡ False
    exact False.elim hRes

theorem bank05_deep_prop_spec
    (bankBefore bankAfter fakeBal withdrawn : Integer)
    (base : ScriptContext) :
    bank05_deep_residual bankBefore bankAfter fakeBal withdrawn base ↔
    bank05_deep_model bankBefore bankAfter fakeBal withdrawn base := by
  constructor
  · intro h; exact bank05_deep_model_of_residual _ _ _ _ _ h
  · intro h; exact bank05_deep_residual_of_model _ _ _ _ _ h

theorem bank05_deep_goal
    (bankBefore bankAfter fakeBal withdrawn : Integer)
    (base : ScriptContext)
    (h : bank05_deep_model bankBefore bankAfter fakeBal withdrawn base) :
    bank05_deep_residual bankBefore bankAfter fakeBal withdrawn base := by
  rw [bank05_deep_prop_spec]
  blaster (timeout: 10)

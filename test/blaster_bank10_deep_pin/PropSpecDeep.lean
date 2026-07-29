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

noncomputable def bank10_deep_residual
    (negativeBal bankLovelace : Integer)
    (base : ScriptContext) : Prop :=
  isSuccessful (applied_bank_10_deep.prop negativeBal bankLovelace base)

/-- After structure pin, bank conservation is bankLovelace = 0+bankLovelace+0+0 (always).
    PROCEDURE does not constrain negativeBal; residual succeeds for all free leaves. -/
def bank10_deep_model
    (negativeBal bankLovelace : Integer)
    (_base : ScriptContext) : Prop :=
  True

theorem bank10_deep_model_smoke
    (negativeBal bankLovelace : Integer)
    (base : ScriptContext)
    (h : bank10_deep_model negativeBal bankLovelace base) :
    bank10_deep_model negativeBal bankLovelace base := by
  blaster (timeout: 10)

def bank10LitBank : ByteString :=
  { data :=
      "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x60" }
def bank10LitAcct : ByteString :=
  { data :=
      "\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60\x60" }

theorem bank10_nf_acct_bank :
    (Data.Constr 1 [Data.B cabolScriptHash_account_script] ==
      Data.Constr 1 [Data.B cabolScriptHash_bank_script]) = false := by native_decide
theorem bank10_nf_bank_acct :
    (Data.Constr 1 [Data.B cabolScriptHash_bank_script] ==
      Data.Constr 1 [Data.B cabolScriptHash_account_script]) = false := by native_decide
theorem bank10_nf_att_bank :
    (Data.Constr 0 [Data.B bank10AttackerPk] ==
      Data.Constr 1 [Data.B cabolScriptHash_bank_script]) = false := by native_decide
theorem bank10_nf_att_acct :
    (Data.Constr 0 [Data.B bank10AttackerPk] ==
      Data.Constr 1 [Data.B cabolScriptHash_account_script]) = false := by native_decide
theorem bank10_nf_ada_pol :
    (Data.B adaSymbol == Data.B bank10PolicyAscii) = false := by native_decide
theorem bank10_nf_ada_tok :
    (Data.B adaToken == Data.B bank10TokenA) = false := by native_decide
theorem bank10_nf_lit_acct_bank :
    (Data.Constr 1 [Data.B bank10LitAcct] ==
      Data.Constr 1 [Data.B bank10LitBank]) = false := by native_decide
theorem bank10_nf_lit_bank_acct :
    (Data.Constr 1 [Data.B bank10LitBank] ==
      Data.Constr 1 [Data.B bank10LitAcct]) = false := by native_decide
theorem bank10_ne_lit_acct_bank :
    Data.Constr 1 [Data.B bank10LitAcct] ≠ Data.Constr 1 [Data.B bank10LitBank] := by native_decide
theorem bank10_ne_lit_bank_acct :
    Data.Constr 1 [Data.B bank10LitBank] ≠ Data.Constr 1 [Data.B bank10LitAcct] := by native_decide
theorem bank10_ne_att_bank :
    Data.Constr 0 [Data.B bank10AttackerPk] ≠ Data.Constr 1 [Data.B bank10LitBank] := by native_decide
theorem bank10_ne_att_acct :
    Data.Constr 0 [Data.B bank10AttackerPk] ≠ Data.Constr 1 [Data.B bank10LitAcct] := by native_decide
theorem bank10_ne_ada_pol :
    Data.B adaSymbol ≠ Data.B bank10PolicyAscii := by native_decide
theorem bank10_ne_ada_tok :
    Data.B adaToken ≠ Data.B bank10TokenA := by native_decide

theorem eqData_eq_beq (a b : Data) : PlutusCore.Data.eqData a b = (a == b) := by rfl

macro "bank10_collapse_structure" : tactic => `(tactic|
  (have nf1 := bank10_nf_acct_bank
   have nf2 := bank10_nf_bank_acct
   have nf3 := bank10_nf_att_bank
   have nf4 := bank10_nf_att_acct
   have nf5 := bank10_nf_ada_pol
   have nf6 := bank10_nf_ada_tok
   have nf7 := bank10_nf_lit_acct_bank
   have nf8 := bank10_nf_lit_bank_acct
   have n1 := bank10_ne_lit_acct_bank
   have n2 := bank10_ne_lit_bank_acct
   have n3 := bank10_ne_att_bank
   have n4 := bank10_ne_att_acct
   have n5 := bank10_ne_ada_pol
   have n6 := bank10_ne_ada_tok
   simp (config := { maxSteps := 8000000, decide := true })
     [nf1, nf2, nf3, nf4, nf5, nf6, nf7, nf8, n1, n2, n3, n4, n5, n6,
      bank10LitBank, bank10LitAcct, bank10PolicyAscii, bank10TokenA, bank10AttackerPk,
      cabolScriptHash_bank_script, cabolScriptHash_account_script,
      ↓reduceIte, if_neg, if_pos, beq_self_eq_true] at *))

theorem bank10_deep_residual_of_model
    (negativeBal bankLovelace : Integer)
    (base : ScriptContext)
    (_h : bank10_deep_model negativeBal bankLovelace base) :
    bank10_deep_residual negativeBal bankLovelace base := by
  unfold bank10_deep_residual bank10_deep_model at *
  dsimp only [applied_bank_10_deep.prop]
  simp only [isSuccessful, isHaltState, PlutusCore.Bool.ifThenElse, eqData_eq_beq,
    PlutusCore.Data.equalsData, PlutusCore.Data.Data.beq_iff_eq] at *
  bank10_collapse_structure
  -- Measured residual: if bankLovelace = 0+bankLovelace+0+0 then Halt else Error
  have hZero : 0 + bankLovelace + 0 + 0 = bankLovelace := by
    rw [Int.zero_add, Int.add_zero, Int.add_zero]
  have hEq :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.instDecidableEq bankLovelace (0 + bankLovelace + 0 + 0)) : Bool) = true := by
    have : decide (bankLovelace = 0 + bankLovelace + 0 + 0) = true :=
      decide_eq_true (by rw [hZero])
    exact this
  simp only [hEq, ↓reduceIte]

theorem bank10_deep_model_of_residual
    (negativeBal bankLovelace : Integer)
    (base : ScriptContext)
    (_hRes : bank10_deep_residual negativeBal bankLovelace base) :
    bank10_deep_model negativeBal bankLovelace base := by
  trivial

theorem bank10_deep_prop_spec
    (negativeBal bankLovelace : Integer)
    (base : ScriptContext) :
    bank10_deep_residual negativeBal bankLovelace base ↔
    bank10_deep_model negativeBal bankLovelace base := by
  constructor
  · intro h; exact bank10_deep_model_of_residual _ _ _ h
  · intro h; exact bank10_deep_residual_of_model _ _ _ h

theorem bank10_deep_goal
    (negativeBal bankLovelace : Integer)
    (base : ScriptContext)
    (h : bank10_deep_model negativeBal bankLovelace base) :
    bank10_deep_residual negativeBal bankLovelace base := by
  rw [bank10_deep_prop_spec]
  blaster (timeout: 10)

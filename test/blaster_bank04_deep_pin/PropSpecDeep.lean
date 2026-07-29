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

noncomputable def bank04_deep_residual
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (attackerPk : PubKeyHash)
    (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (base : ScriptContext) : Prop :=
  isSuccessful
    (applied_bank_04_deep.prop bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base)

/-- Arith model: 0 = forgedBal + (bankAfter - bankBefore). -/
def bank04_deep_model
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (_attackerPk : PubKeyHash)
    (_bankInRef _acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (_base : ScriptContext) : Prop :=
  (0 == Int.add forgedBal (Int.sub bankAfter bankBefore)) = true

theorem bank04_deep_model_smoke
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (attackerPk : PubKeyHash)
    (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (base : ScriptContext)
    (h : bank04_deep_model bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base) :
    bank04_deep_model bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base := by
  blaster (timeout: 10)

-- Closed Data spines (product script-hash constants).
theorem bank04_acct_ne_bank_eq :
    Data.Constr 1 [Data.B cabolScriptHash_account_script] ≠
      Data.Constr 1 [Data.B cabolScriptHash_bank_script] := by
  native_decide

theorem bank04_bank_ne_acct_eq :
    Data.Constr 1 [Data.B cabolScriptHash_bank_script] ≠
      Data.Constr 1 [Data.B cabolScriptHash_account_script] := by
  native_decide

-- Residual pretty-prints hashes as concrete ByteString literals.
def bank04LitAcct : ByteString :=
  { data :=
      "\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x54" }
def bank04LitBank : ByteString :=
  { data :=
      "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x54" }

theorem bank04_lit_acct_eq : bank04LitAcct = cabolScriptHash_account_script := by
  native_decide
theorem bank04_lit_bank_eq : bank04LitBank = cabolScriptHash_bank_script := by
  native_decide

theorem bank04_lit_acct_ne_bank_eq :
    Data.Constr 1 [Data.B bank04LitAcct] ≠ Data.Constr 1 [Data.B bank04LitBank] := by
  native_decide
theorem bank04_lit_bank_ne_acct_eq :
    Data.Constr 1 [Data.B bank04LitBank] ≠ Data.Constr 1 [Data.B bank04LitAcct] := by
  native_decide

theorem bank04_lit_acct_bs_ne_bank_bs :
    Data.B bank04LitAcct ≠ Data.B bank04LitBank := by
  native_decide
theorem bank04_lit_bank_bs_ne_acct_bs :
    Data.B bank04LitBank ≠ Data.B bank04LitAcct := by
  native_decide

theorem eqData_eq_beq (a b : Data) : PlutusCore.Data.eqData a b = (a == b) := by
  rfl

theorem toData_scriptCredential (sh : ScriptHash) :
    IsData.toData (Credential.ScriptCredential sh) = Data.Constr 1 [Data.B sh] := by
  simp [IsData.toData, mkDataConstr]

theorem toData_pubKeyCredential (pk : PubKeyHash) :
    IsData.toData (Credential.PubKeyCredential pk) = Data.Constr 0 [Data.B pk] := by
  simp [IsData.toData, mkDataConstr]

/-- Free attacker PubKey (Constr 0) ≠ Script (Constr 1). -/
theorem constr0_ne_constr1 (xs ys : List Data) :
    Data.Constr 0 xs ≠ Data.Constr 1 ys := by
  intro h; cases h

theorem constr0_beq_constr1_false (xs ys : List Data) :
    (Data.Constr 0 xs == Data.Constr 1 ys) = false := by
  simp [PlutusCore.Data.Data.beq_iff_eq]

theorem bank04_deep_residual_of_model
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (attackerPk : PubKeyHash)
    (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (base : ScriptContext)
    (h : bank04_deep_model bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base) :
    bank04_deep_residual bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base := by
  unfold bank04_deep_residual bank04_deep_model at *
  dsimp only [applied_bank_04_deep.prop]
  simp only [isSuccessful, isHaltState, PlutusCore.Bool.ifThenElse, eqData_eq_beq,
    PlutusCore.Data.equalsData, PlutusCore.Data.Data.beq_iff_eq] at *
  -- Collapse closed Data ≠ via local facts + if_neg.
  have n1 := bank04_lit_acct_ne_bank_eq
  have n2 := bank04_lit_bank_ne_acct_eq
  have n3 := bank04_acct_ne_bank_eq
  have n4 := bank04_bank_ne_acct_eq
  have n5 := bank04_lit_acct_bs_ne_bank_bs
  have n6 := bank04_lit_bank_bs_ne_acct_bs
  have n7 := constr0_ne_constr1
  have n8 := constr0_beq_constr1_false
  simp (config := { maxSteps := 4000000, decide := true })
    [n1, n2, n3, n4, n5, n6, n7, n8,
     bank04LitAcct, bank04LitBank,
     cabolScriptHash_bank_script, cabolScriptHash_account_script,
     toData_scriptCredential, toData_pubKeyCredential,
     ↓reduceIte, if_neg, if_pos, beq_self_eq_true] at *
  -- Residual after structure collapse (measured via PropSpecDiag):
  -- if Decidable.rec … (0 = forgedBal + (bankAfter+0+0).sub (bankBefore+0)) = true
  -- then Halt else Error
  have hZeroA : bankAfter + 0 + 0 = bankAfter := by
    rw [Int.add_zero, Int.add_zero]
  have hZeroB : bankBefore + 0 = bankBefore := by
    rw [Int.add_zero]
  have hExpr : 0 = forgedBal + (bankAfter + 0 + 0).sub (bankBefore + 0) := by
    have hm : 0 = forgedBal + Int.sub bankAfter bankBefore := by
      first
      | exact h
      | simpa [beq_iff_eq, decide_eq_true_eq] using h
    calc
      0 = forgedBal + Int.sub bankAfter bankBefore := hm
      _ = forgedBal + Int.sub (bankAfter + 0 + 0) (bankBefore + 0) := by
            rw [hZeroA, hZeroB]
      _ = forgedBal + (bankAfter + 0 + 0).sub (bankBefore + 0) := rfl
  have hBool :
      (Decidable.rec (fun _ => false) (fun _ => true)
        (Int.instDecidableEq 0
          (forgedBal + (bankAfter + 0 + 0).sub (bankBefore + 0))) : Bool) = true := by
    have : decide (0 = forgedBal + (bankAfter + 0 + 0).sub (bankBefore + 0)) = true :=
      decide_eq_true hExpr
    exact this
  simp only [hBool, ↓reduceIte]

theorem bank04_deep_model_of_residual
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (attackerPk : PubKeyHash)
    (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (base : ScriptContext)
    (hRes : bank04_deep_residual bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base) :
    bank04_deep_model bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base := by
  unfold bank04_deep_residual bank04_deep_model at *
  dsimp only [applied_bank_04_deep.prop] at hRes
  simp only [isSuccessful, isHaltState, PlutusCore.Bool.ifThenElse, eqData_eq_beq,
    PlutusCore.Data.equalsData, PlutusCore.Data.Data.beq_iff_eq] at hRes
  have n1 := bank04_lit_acct_ne_bank_eq
  have n2 := bank04_lit_bank_ne_acct_eq
  have n3 := bank04_acct_ne_bank_eq
  have n4 := bank04_bank_ne_acct_eq
  have n5 := bank04_lit_acct_bs_ne_bank_bs
  have n6 := bank04_lit_bank_bs_ne_acct_bs
  have n7 := constr0_ne_constr1
  have n8 := constr0_beq_constr1_false
  simp (config := { maxSteps := 4000000, decide := true })
    [n1, n2, n3, n4, n5, n6, n7, n8,
     bank04LitAcct, bank04LitBank,
     cabolScriptHash_bank_script, cabolScriptHash_account_script,
     toData_scriptCredential, toData_pubKeyCredential,
     ↓reduceIte, if_neg, if_pos, beq_self_eq_true] at hRes
  have hZeroA : bankAfter + 0 + 0 = bankAfter := by
    rw [Int.add_zero, Int.add_zero]
  have hZeroB : bankBefore + 0 = bankBefore := by
    rw [Int.add_zero]
  by_cases hEq : 0 = forgedBal + (bankAfter + 0 + 0).sub (bankBefore + 0)
  · have : 0 = forgedBal + Int.sub bankAfter bankBefore := by
      calc
        0 = forgedBal + (bankAfter + 0 + 0).sub (bankBefore + 0) := hEq
        _ = forgedBal + Int.sub (bankAfter + 0 + 0) (bankBefore + 0) := rfl
        _ = forgedBal + Int.sub bankAfter bankBefore := by rw [hZeroA, hZeroB]
    exact decide_eq_true this
  · have hBool :
        (Decidable.rec (fun _ => false) (fun _ => true)
          (Int.instDecidableEq 0
            (forgedBal + (bankAfter + 0 + 0).sub (bankBefore + 0))) : Bool) = false := by
      have : decide (0 = forgedBal + (bankAfter + 0 + 0).sub (bankBefore + 0)) = false :=
        decide_eq_false hEq
      exact this
    simp only [hBool, ↓reduceIte] at hRes
    exact False.elim hRes

theorem bank04_deep_prop_spec
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (attackerPk : PubKeyHash)
    (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (base : ScriptContext) :
    bank04_deep_residual bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base ↔
    bank04_deep_model bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base := by
  constructor
  · intro h; exact bank04_deep_model_of_residual _ _ _ _ _ _ _ _ h
  · intro h; exact bank04_deep_residual_of_model _ _ _ _ _ _ _ _ h

theorem bank04_deep_goal
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (attackerPk : PubKeyHash)
    (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (base : ScriptContext)
    (h : bank04_deep_model bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base) :
    bank04_deep_residual bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base := by
  rw [bank04_deep_prop_spec]
  blaster (timeout: 10)

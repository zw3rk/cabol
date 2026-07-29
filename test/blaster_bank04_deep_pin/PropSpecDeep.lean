import Blaster
import PlutusCore.Data
import PlutusCore.Data.Lemmas
import PlutusCore.Integer
import PlutusCore.Integer.Lemmas
import PlutusCore.UPLC.Utils
import PlutusCore.UPLC.CekMachine
import PlutusCore.UPLC.CekValue
import PlutusCore.Bool
import CardanoLedgerApi.V3
import CardanoLedgerApi.V1.Address
import CardanoLedgerApi.V1.Value
import CardanoLedgerApi.V1.Credential
import CardanoLedgerApi.V1.Scripts
import CardanoLedgerApi.IsData.Class
import CabolBlaster.PreparedDeep
import CabolBlaster.Spec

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

noncomputable def bank04_deep_residual
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (attackerPk : PubKeyHash)
    (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (base : ScriptContext) : Prop :=
  isSuccessful
    (applied_bank_04_deep.prop bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base)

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

/-- Concrete hash inequality (matches residual after hash unfold). -/
theorem bank04_acct_bs_ne_bank_bs :
    (({ data :=
        "\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x54" } :
        ScriptHash) ==
      ({ data :=
        "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x54" } :
        ScriptHash)) = false := by
  native_decide

theorem bank04_acct_constr_ne_bank_constr :
    (Data.Constr 1
        [Data.B
            { data :=
              "\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x54" }] ==
      Data.Constr 1
        [Data.B
            { data :=
              "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x54" }]) =
      false := by
  native_decide

theorem bank04_bank_constr_ne_acct_constr :
    (Data.Constr 1
        [Data.B
            { data :=
              "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x54" }] ==
      Data.Constr 1
        [Data.B
            { data :=
              "\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x54" }]) =
      false := by
  native_decide

theorem bank04_bank_bs_ne_acct_bs :
    (Data.B
          { data :=
            "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x54" } ==
      Data.B
          { data :=
            "\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x54" }) =
      false := by
  native_decide

theorem bank04_acct_bs_ne_bank_bs_data :
    (Data.B
          { data :=
            "\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x54" } ==
      Data.B
          { data :=
            "\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x54" }) =
      false := by
  native_decide

theorem toData_scriptCredential (sh : ScriptHash) :
    IsData.toData (Credential.ScriptCredential sh) = Data.Constr 1 [Data.B sh] := by
  simp [IsData.toData, mkDataConstr]

theorem toData_pubKeyCredential (pk : PubKeyHash) :
    IsData.toData (Credential.PubKeyCredential pk) = Data.Constr 0 [Data.B pk] := by
  simp [IsData.toData, mkDataConstr]

/-- PubKey Constr 0 ≠ Script Constr 1. -/
theorem constr0_ne_constr1 (xs ys : List Data) :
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
  simp (config := { maxSteps := 2000000, decide := true }) only
    [PlutusCore.Bool.ifThenElse, isSuccessful, isHaltState,
     PlutusCore.Integer.equalsInteger, PlutusCore.Integer.equalsInteger_rfl,
     PlutusCore.Integer.addInteger, PlutusCore.Integer.subtractInteger,
     PlutusCore.Integer.lessThanInteger,
     PlutusCore.Data.equalsData, PlutusCore.Data.equalsData_refl,
     PlutusCore.Data.equalsData_rfl, PlutusCore.Data.Data.beq_iff_eq,
     toData_scriptCredential, toData_pubKeyCredential,
     cabolScriptHash_bank_script, cabolScriptHash_account_script,
     bank04_acct_constr_ne_bank_constr, bank04_bank_constr_ne_acct_constr,
     bank04_bank_bs_ne_acct_bs, bank04_acct_bs_ne_bank_bs_data,
     bank04_acct_bs_ne_bank_bs, constr0_ne_constr1,
     adaSymbol, adaToken, ↓reduceIte, beq_self_eq_true, decide_eq_true_eq] at *
  first
  | (rw [h]; simp [↓reduceIte, isSuccessful, isHaltState]; trivial)
  | (simpa [h] using trivial)
  | (blaster (timeout: 20); done)
  | (trace "STALL_DEEP_OF_MODEL"; trace_state)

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
  simp (config := { maxSteps := 2000000, decide := true }) only
    [PlutusCore.Bool.ifThenElse, isSuccessful, isHaltState,
     PlutusCore.Integer.equalsInteger, PlutusCore.Integer.equalsInteger_rfl,
     PlutusCore.Integer.addInteger, PlutusCore.Integer.subtractInteger,
     PlutusCore.Integer.lessThanInteger,
     PlutusCore.Data.equalsData, PlutusCore.Data.equalsData_refl,
     PlutusCore.Data.equalsData_rfl, PlutusCore.Data.Data.beq_iff_eq,
     toData_scriptCredential, toData_pubKeyCredential,
     cabolScriptHash_bank_script, cabolScriptHash_account_script,
     bank04_acct_constr_ne_bank_constr, bank04_bank_constr_ne_acct_constr,
     bank04_bank_bs_ne_acct_bs, bank04_acct_bs_ne_bank_bs_data,
     bank04_acct_bs_ne_bank_bs, constr0_ne_constr1,
     adaSymbol, adaToken, ↓reduceIte, beq_self_eq_true, decide_eq_true_eq] at hRes
  first
  | (exact hRes)
  | (simpa using hRes)
  | (blaster (timeout: 20); done)
  | (trace "STALL_DEEP_OF_RESIDUAL"; trace_state)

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

import Blaster
import PlutusCore.Data
import PlutusCore.Data.Lemmas
import PlutusCore.UPLC.Utils
import PlutusCore.UPLC.CekMachine
import PlutusCore.Cbor
import CardanoLedgerApi.V3

set_option maxHeartbeats 80000000
set_option maxRecDepth 12000

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V2.Tx
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.IsData.Class
open PlutusCore.Data (Data)
open PlutusCore.ByteString (ByteString)
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term

namespace CabolBlasterSafety.Common

/-- A concrete transaction-output reference (32-byte id, given index). -/
@[reducible] def refN (n : Integer) : CardanoLedgerApi.V3.TxOutRef :=
  ⟨⟨"01234567890123456789012345678901"⟩, n⟩

/-- An output locked at a script hash carrying an inline datum. -/
@[reducible] def outScript (sh : ScriptHash) (v : Value) (d : Data) : TxOut :=
  ⟨⟨.ScriptCredential sh, none⟩, v, .OutputDatum d, none⟩

/-- An output locked at a public-key credential with no datum. -/
@[reducible] def outPub (pkh : PubKeyHash) (v : Value) : TxOut :=
  ⟨⟨.PubKeyCredential pkh, none⟩, v, .NoOutputDatum, none⟩

/-- Finite validity range `[lo, hi]` in Plutus V3 POSIX interval encoding. -/
@[reducible] def rangeData (lo hi : Integer) : Data :=
  .Constr 0 [.Constr 0 [.Constr 1 [.I lo], .Constr 1 []],
             .Constr 0 [.Constr 1 [.I hi], .Constr 1 []]]

/-- Build a canonical Plutus V3 spending `ScriptContext` spending the
given own input (the first input at `refN 0` unless overridden by the
caller adjusting `scriptContextScriptInfo` afterwards). -/
@[reducible] def spendCtx (range : Data) (signers : List PubKeyHash)
    (refs : List TxInInfo) (inputs : List TxInInfo) (outputs : List TxOut)
    (datum redeemer : Data) : ScriptContext :=
  let script := ScriptInfo.SpendingScript (refN 0) (some datum)
  { scriptContextTxInfo :=
      { txInfoInputs := inputs, txInfoReferenceInputs := refs, txInfoOutputs := outputs
        txInfoFee := 1, txInfoMint := [], txInfoTxCerts := [], txInfoWdrl := []
        txInfoValidRange := range, txInfoSignatories := signers
        txInfoRedeemers := [(script.toScriptPurpose, redeemer)], txInfoData := []
        txInfoId := ⟨"01234567890123456789012345678901"⟩, txInfoVotes := [], txInfoProposalProcedures := []
        txInfoCurrentTreasuryAmount := Data.Constr 1 [], txInfoTreasuryDonation := Data.Constr 1 [] }
    scriptContextRedeemer := redeemer, scriptContextScriptInfo := script }

/-- Build a canonical Plutus V3 minting `ScriptContext` for `policy`. -/
@[reducible] def mintCtx (policy : ByteString) (mint : Value) (signers : List PubKeyHash)
    (inputs : List TxInInfo) (outputs : List TxOut) (redeemer : Data) : ScriptContext :=
  let script := ScriptInfo.MintingScript policy
  { scriptContextTxInfo :=
      { txInfoInputs := inputs, txInfoReferenceInputs := [], txInfoOutputs := outputs
        txInfoFee := 1, txInfoMint := mint, txInfoTxCerts := [], txInfoWdrl := []
        txInfoValidRange := rangeData 0 1000000, txInfoSignatories := signers
        txInfoRedeemers := [(script.toScriptPurpose, redeemer)], txInfoData := []
        txInfoId := ⟨"01234567890123456789012345678901"⟩, txInfoVotes := [], txInfoProposalProcedures := []
        txInfoCurrentTreasuryAmount := Data.Constr 1 [], txInfoTreasuryDonation := Data.Constr 1 [] }
    scriptContextRedeemer := redeemer, scriptContextScriptInfo := script }

/-- Genuine transaction-structure well-formedness for a spending context:
nonempty inputs with pairwise-distinct refs, the script's own input is
present among the inputs, and the redeemer map resolves the current
purpose to the current redeemer. -/
def CanonicalSpending (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoInputs ≠ [] ∧
  (ctx.scriptContextTxInfo.txInfoInputs.map TxInInfo.txInInfoOutRef).Nodup ∧
  findOwnInput ctx ≠ none ∧
  findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
      ctx.scriptContextTxInfo.txInfoRedeemers = some ctx.scriptContextRedeemer

/-- Genuine transaction-structure well-formedness for a minting context:
nonempty mint, the running policy is the minting script's own symbol,
and the redeemer map resolves the current purpose to the redeemer. -/
def CanonicalMinting (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoMint ≠ [] ∧
  ownCurrencySymbol ctx ≠ none ∧
  findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
      ctx.scriptContextTxInfo.txInfoRedeemers = some ctx.scriptContextRedeemer

/-- The Lean CEK model accepts `ctx` applied to validator `body`
(within 10000 steps, the same fuel envelope used by the Blaster
witness guards in `test/blaster_witness/`). -/
@[reducible] def acceptsBody (body : Term) (inputs : List Term) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (runSteps default (initialState (applyParams body inputs)) 10000)).isSome = true

@[reducible] def AcceptsSpending (body : Term) (ctx : ScriptContext) : Prop :=
  acceptsBody body (spendingInputs ctx)

@[reducible] def AcceptsMinting (body : Term) (ctx : ScriptContext) : Prop :=
  acceptsBody body (mintingInputs ctx)

/-- One CEK step, absorbing terminal states (unlike `step`, which sends
`Halt`/`Error` to `Error` via its wildcard arm). -/
def stepC : PlutusCore.UPLC.CekMachine.State → PlutusCore.UPLC.CekMachine.State
  | .Halt v => .Halt v
  | .Error => .Error
  | .Eval s ρ t => step default (.Eval s ρ t)
  | .Return s v => step default (.Return s v)

theorem stepC_halt (v : PlutusCore.UPLC.CekValue.CekValue) :
    stepC (.Halt v) = .Halt v := rfl

theorem stepC_error : stepC .Error = .Error := rfl

theorem stepC_eval (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (t : Term) :
    stepC (.Eval s ρ t) = step default (.Eval s ρ t) := rfl

theorem stepC_return (s : Stack) (v : PlutusCore.UPLC.CekValue.CekValue) :
    stepC (.Return s v) = step default (.Return s v) := rfl

/-- Bounded iteration of `stepC`. -/
def stepN : Nat → PlutusCore.UPLC.CekMachine.State → PlutusCore.UPLC.CekMachine.State
  | 0, S => S
  | n + 1, S => stepN n (stepC S)

theorem runSteps_succ_stepC (S : PlutusCore.UPLC.CekMachine.State) (n : Nat) :
    runSteps default S (n + 1) = runSteps default (stepC S) n := by
  cases S with
  | Halt v => simp [stepC]
  | Error => simp [stepC]
  | Eval s ρ t => rfl
  | Return s v => rfl

theorem runSteps_stepN_add (a b : Nat) (S : PlutusCore.UPLC.CekMachine.State) :
    runSteps default S (a + b) = runSteps default (stepN a S) b := by
  induction a generalizing S with
  | zero => simp [stepN]
  | succ a ih =>
    rw [show a + 1 + b = (a + b) + 1 by omega, runSteps_succ_stepC, ih]
    rfl

theorem stepC_stepN (n : Nat) (S : PlutusCore.UPLC.CekMachine.State) :
    stepC (stepN n S) = stepN n (stepC S) := by
  induction n generalizing S with
  | zero => rfl
  | succ n ih => exact ih (stepC S)

theorem stepN_add (a b : Nat) (S : PlutusCore.UPLC.CekMachine.State) :
    stepN a (stepN b S) = stepN (b + a) S := by
  induction a generalizing S with
  | zero => rfl
  | succ a ih =>
    show stepN a (stepC (stepN b S)) = stepN (b + a) (stepC S)
    rw [stepC_stepN, ih]

/-- Missing `step` shape lemmas (same proof style as the vendor
`cabol_step_*` bridges) so concrete CEK execution can be replayed by
`simp` without unfolding `step` itself. -/
theorem step_eval_case (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (N : Term) (Ms : List Term) :
    step default (State.Eval s ρ (Term.Case N Ms)) =
      State.Eval (Frame.CaseScrutinee Ms ρ :: s) ρ N := by
  simp only [step]

theorem step_eval_constr_cons (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment) (i : Nat)
    (M : Term) (Ms : List Term) :
    step default (State.Eval s ρ (Term.Constr i (M :: Ms))) =
      State.Eval (Frame.ConstructorArgument i [] Ms ρ :: s) ρ M := by
  simp only [step]

theorem step_eval_constr_nil (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment) (i : Nat) :
    step default (State.Eval s ρ (Term.Constr i [])) =
      State.Return s (PlutusCore.UPLC.CekValue.CekValue.VConstr i []) := by
  simp only [step]

theorem step_return_constructor_arg_cons (s : Stack)
    (ρ : PlutusCore.UPLC.CekValue.Environment) (i : Nat)
    (Vs : List PlutusCore.UPLC.CekValue.CekValue) (M : Term) (Ms : List Term)
    (V : PlutusCore.UPLC.CekValue.CekValue) :
    step default
        (State.Return (Frame.ConstructorArgument i Vs (M :: Ms) ρ :: s) V) =
      State.Eval (Frame.ConstructorArgument i (V :: Vs) Ms ρ :: s) ρ M := by
  simp only [step]

theorem step_return_constructor_arg_nil (s : Stack)
    (ρ : PlutusCore.UPLC.CekValue.Environment) (i : Nat)
    (Vs : List PlutusCore.UPLC.CekValue.CekValue)
    (V : PlutusCore.UPLC.CekValue.CekValue) :
    step default
        (State.Return (Frame.ConstructorArgument i Vs [] ρ :: s) V) =
      State.Return s
        (PlutusCore.UPLC.CekValue.CekValue.VConstr i (List.reverse (V :: Vs))) := by
  simp only [step]

theorem step_eval_error_term (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment) :
    step default (State.Eval s ρ Term.Error) = State.Error := by
  simp only [step]

theorem step_return_left_value_builtin_argv_more
    (s : Stack) (b : PlutusCore.UPLC.Term.BuiltinFun) (Vs : List PlutusCore.UPLC.CekValue.CekValue)
    (η : PlutusCore.UPLC.Builtins.ExpectedBuiltinArgs) (ι : PlutusCore.UPLC.Builtins.ExpectedBuiltinArg) (V : PlutusCore.UPLC.CekValue.CekValue) :
    step default
      (State.Return
        (Frame.LeftApplicationToValue V :: s) (PlutusCore.UPLC.CekValue.CekValue.VBuiltin b Vs (PlutusCore.UPLC.Builtins.ExpectedBuiltinArgs.More ι η))) =
      ifArgVOtherwiseError (State.Return s (PlutusCore.UPLC.CekValue.CekValue.VBuiltin b (V :: Vs) η)) ι := by
  cases ι <;> simp only [step, ifArgVOtherwiseError]

theorem step_return_left_value_builtin_one_argv
    (s : Stack) (b : PlutusCore.UPLC.Term.BuiltinFun) (Vs : List PlutusCore.UPLC.CekValue.CekValue)
    (ι : PlutusCore.UPLC.Builtins.ExpectedBuiltinArg) (V : PlutusCore.UPLC.CekValue.CekValue) :
    step default
      (State.Return
        (Frame.LeftApplicationToValue V :: s) (PlutusCore.UPLC.CekValue.CekValue.VBuiltin b Vs (PlutusCore.UPLC.Builtins.ExpectedBuiltinArgs.One ι))) =
      ifArgVOtherwiseError (evalBuiltin default s b (V :: Vs)) ι := by
  cases ι <;> simp only [step, ifArgVOtherwiseError]

theorem step_return_case_vconstr (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) (i : Nat) (Vs : List PlutusCore.UPLC.CekValue.CekValue) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s) (PlutusCore.UPLC.CekValue.CekValue.VConstr i Vs)) =
      match Ms[i]? with
      | some mi => State.Eval (PlutusCore.UPLC.CekMachine.step.folding Vs s) ρ mi
      | none => State.Error := rfl

theorem step_return_case_integer (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) (n : Integer) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s) (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer n))) =
      if 0 ≤ n && n.toNat < Ms.length then
        match Ms[n.toNat]? with
        | some mi => State.Eval s ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_bool_false (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s) (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Bool false))) =
      if Ms.length == 1 || Ms.length == 2 then
        match Ms[0]? with
        | some mi => State.Eval s ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_bool_true (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s) (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Bool true))) =
      if Ms.length == 2 then
        match Ms[1]? with
        | some mi => State.Eval s ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_unit (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s) (PlutusCore.UPLC.CekValue.CekValue.VCon PlutusCore.UPLC.Term.Const.Unit)) =
      if Ms.length == 1 then
        match Ms[0]? with
        | some mi => State.Eval s ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_pair (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) (p : PlutusCore.UPLC.Term.Const × PlutusCore.UPLC.Term.Const) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s) (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Pair p))) =
      if Ms.length == 1 then
        match Ms[0]? with
        | some mi => State.Eval
            (PlutusCore.UPLC.CekMachine.step.folding [PlutusCore.UPLC.CekValue.CekValue.VCon p.1, PlutusCore.UPLC.CekValue.CekValue.VCon p.2] s) ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_pairData (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) (p : Data × Data) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s) (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.PairData p))) =
      if Ms.length == 1 then
        match Ms[0]? with
        | some mi => State.Eval
            (PlutusCore.UPLC.CekMachine.step.folding
              [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Data p.1), PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Data p.2)] s) ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_constList_cons (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) (c : PlutusCore.UPLC.Term.Const) (cs : List PlutusCore.UPLC.Term.Const) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s) (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstList (c :: cs)))) =
      if Ms.length == 1 || Ms.length == 2 then
        match Ms[0]? with
        | some mi => State.Eval
            (PlutusCore.UPLC.CekMachine.step.folding
              [PlutusCore.UPLC.CekValue.CekValue.VCon c, PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstList cs)] s) ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_constList_nil (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s) (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstList []))) =
      if Ms.length == 2 then
        match Ms[1]? with
        | some mi => State.Eval s ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_constDataList_cons (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) (c : Data) (cs : List Data) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s)
          (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstDataList (c :: cs)))) =
      if Ms.length == 1 || Ms.length == 2 then
        match Ms[0]? with
        | some mi => State.Eval
            (PlutusCore.UPLC.CekMachine.step.folding
              [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Data c), PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstDataList cs)] s) ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_constDataList_nil (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s)
          (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstDataList []))) =
      if Ms.length == 2 then
        match Ms[1]? with
        | some mi => State.Eval s ρ mi
        | none => State.Error
      else State.Error := rfl

theorem step_return_case_constPairDataList_cons (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) (c : Data × Data) (cs : List (Data × Data)) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s)
          (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstPairDataList (c :: cs)))) =
      if Ms.length == 1 || Ms.length == 2 then
        match Ms[0]? with
        | some mi => State.Eval
            (PlutusCore.UPLC.CekMachine.step.folding
              [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.PairData c),
               PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstPairDataList cs)] s) ρ mi
        | none => State.Error
      else State.Error := rfl

theorem evalBuiltin_dropList_constList (s : Stack) (xs : List PlutusCore.UPLC.Term.Const)
    (n : Integer) :
    evalBuiltin default s BuiltinFun.DropList
        [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstList xs),
         PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer n)] =
      State.Return s
        (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstList (xs.drop n.toNat))) := by
  simp only [evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.List.dropList]

theorem evalBuiltin_dropList_constDataList (s : Stack) (xs : List Data)
    (n : Integer) :
    evalBuiltin default s BuiltinFun.DropList
        [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstDataList xs),
         PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer n)] =
      State.Return s
        (PlutusCore.UPLC.CekValue.CekValue.VCon
          (PlutusCore.UPLC.Term.Const.ConstDataList (xs.drop n.toNat))) := by
  simp only [evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.List.dropList]

theorem evalBuiltin_dropList_constPairDataList (s : Stack)
    (xs : List (Data × Data)) (n : Integer) :
    evalBuiltin default s BuiltinFun.DropList
        [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstPairDataList xs),
         PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer n)] =
      State.Return s
        (PlutusCore.UPLC.CekValue.CekValue.VCon
          (PlutusCore.UPLC.Term.Const.ConstPairDataList (xs.drop n.toNat))) := by
  simp only [evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.List.dropList]

theorem evalBuiltin_subtractInteger (s : Stack) (a b : Integer) :
    evalBuiltin default s BuiltinFun.SubtractInteger
      [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer b),
       PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer a)] =
    State.Return s
      (PlutusCore.UPLC.CekValue.CekValue.VCon
        (PlutusCore.UPLC.Term.Const.Integer (PlutusCore.Integer.subtractInteger a b))) := by
  simp only [evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.Integer.subtractInteger,
    PlutusCore.Integer.subtractInteger]

theorem evalBuiltin_multiplyInteger (s : Stack) (a b : Integer) :
    evalBuiltin default s BuiltinFun.MultiplyInteger
      [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer b),
       PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer a)] =
    State.Return s
      (PlutusCore.UPLC.CekValue.CekValue.VCon
        (PlutusCore.UPLC.Term.Const.Integer (PlutusCore.Integer.multiplyInteger a b))) := by
  simp only [evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.Integer.multiplyInteger,
    PlutusCore.Integer.multiplyInteger]

theorem evalBuiltin_divideInteger (s : Stack) (a b : Integer) :
    evalBuiltin default s BuiltinFun.DivideInteger
      [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer b),
       PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer a)] =
    match PlutusCore.Integer.divideInteger a b with
    | .ok r => State.Return s
        (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer r))
    | .error _ => State.Error := by
  cases h : PlutusCore.Integer.divideInteger a b <;> simp only [h, evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.Integer.divideInteger,
    PlutusCore.UPLC.BuiltinFunctions.Utils.tryCatchSome, Function.comp_apply]

theorem evalBuiltin_modInteger (s : Stack) (a b : Integer) :
    evalBuiltin default s BuiltinFun.ModInteger
      [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer b),
       PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer a)] =
    match PlutusCore.Integer.modInteger a b with
    | .ok r => State.Return s
        (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer r))
    | .error _ => State.Error := by
  cases h : PlutusCore.Integer.modInteger a b <;> simp only [h, evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.Integer.modInteger,
    PlutusCore.UPLC.BuiltinFunctions.Utils.tryCatchSome, Function.comp_apply]

theorem evalBuiltin_quotientInteger (s : Stack) (a b : Integer) :
    evalBuiltin default s BuiltinFun.QuotientInteger
      [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer b),
       PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer a)] =
    match PlutusCore.Integer.quotientInteger a b with
    | .ok r => State.Return s
        (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer r))
    | .error _ => State.Error := by
  cases h : PlutusCore.Integer.quotientInteger a b <;> simp only [h, evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.Integer.quotientInteger,
    PlutusCore.UPLC.BuiltinFunctions.Utils.tryCatchSome, Function.comp_apply]

theorem evalBuiltin_remainderInteger (s : Stack) (a b : Integer) :
    evalBuiltin default s BuiltinFun.RemainderInteger
      [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer b),
       PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer a)] =
    match PlutusCore.Integer.remainderInteger a b with
    | .ok r => State.Return s
        (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer r))
    | .error _ => State.Error := by
  cases h : PlutusCore.Integer.remainderInteger a b <;> simp only [h, evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.Integer.remainderInteger,
    PlutusCore.UPLC.BuiltinFunctions.Utils.tryCatchSome, Function.comp_apply]

theorem evalBuiltin_expModInteger (s : Stack) (b e m : Integer) :
    evalBuiltin default s BuiltinFun.ExpModInteger
      [PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer m),
       PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer e),
       PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer b)] =
    match PlutusCore.Crypto.ExpMod.expModInteger b e m with
    | .ok r => State.Return s
        (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.Integer r))
    | .error _ => State.Error := by
  cases h : PlutusCore.Crypto.ExpMod.expModInteger b e m <;> simp only [h, evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
    PlutusCore.UPLC.BuiltinFunctions.Integer.expModInteger,
    PlutusCore.UPLC.BuiltinFunctions.Utils.tryCatchSome, Function.comp_apply]

theorem step_return_case_constPairDataList_nil (s : Stack) (ρ : PlutusCore.UPLC.CekValue.Environment)
    (Ms : List Term) :
    step default
        (State.Return (Frame.CaseScrutinee Ms ρ :: s)
          (PlutusCore.UPLC.CekValue.CekValue.VCon (PlutusCore.UPLC.Term.Const.ConstPairDataList []))) =
      if Ms.length == 2 then
        match Ms[1]? with
        | some mi => State.Eval s ρ mi
        | none => State.Error
      else State.Error := rfl

/-- Look up a token anywhere in a policy's token map. -/
@[simp] def tokenQty : List (Data × Data) → ByteString → Integer
  | [], _ => 0
  | (Data.B tn, Data.I q) :: xs, name =>
      if tn == name then q else tokenQty xs name
  | _ :: xs, name => tokenQty xs name

/-- Quantity of asset `(pol, name)` in a value (first matching policy
entry, mirroring `CardanoLedgerApi.V1.Value.valueOf` on well-formed
sorted-unique values, with plain structural recursion so concrete
goals reduce by `simp`/`rfl`). -/
def assetQty : Value → ByteString → ByteString → Integer
  | [], _, _ => 0
  | (Data.B cs, Data.Map tokens) :: xs, pol, name =>
      if cs == pol then tokenQty tokens name
      else assetQty xs pol name
  | _ :: xs, pol, name => assetQty xs pol name

/-- Lovelace quantity of a value. -/
def lovelaceOf (v : Value) : Integer := assetQty v adaSymbol adaToken

/-- Is `out` locked at script hash `sh`? -/
def atScript (out : TxOut) (sh : ScriptHash) : Bool :=
  out.txOutAddress == ⟨.ScriptCredential sh, none⟩

/-- The spending datum of a spending context, if any. -/
def spendingDatum (ctx : ScriptContext) : Option Data :=
  match ctx.scriptContextScriptInfo with
  | .SpendingScript _ (some d) => some d
  | _ => none

/-- Fields of a `Constr` datum/redeemer. -/
def constrFields : Data → List Data
  | .Constr _ fs => fs
  | _ => []

/-- The `i`-th field of a `Constr` datum/redeemer. -/
def fieldInt : Data → Nat → Option Integer
  | .Constr _ fs, i => match fs[i]? with | some (.I n) => some n | _ => none
  | _, _ => none

/-- ADA quantity of a singleton lovelace value (product simp lemma). -/
theorem assetQty_lovelace (n : Integer) :
    assetQty (lovelaceValue n) adaSymbol adaToken = n := by
  unfold assetQty lovelaceValue CardanoLedgerApi.V1.Value.singleton
  rfl

-- `ctxCborHex` is defined after the fast CBOR encoder below, whose
-- empty-bytestring case matches Haskell `serialiseData` (0x40).

/- Kernel-reducible fast CEK (Lane H2 pattern, spliced verbatim from
the Bank lane's `bank/Context.lean`): a copy of `CekMachine.step` over
the same compiled terms, with only the kernel-stuck builtin
evaluations (`EqualsData`/`SerializeData`/`Blake2b_224`/Ed25519)
replaced by structurally-recursive equivalents. Each CTF module keeps
a `#guard` on the real `runSteps` CEK over the same compiled UPLC, and
`scripts/verify_blaster_safety.py` replays the same counterexample on
the real Haskell `pluc` evaluator and `cabol.exe eval`. -/
open PlutusCore.UPLC.Utils
open PlutusCore.UPLC.Builtins ExpectedBuiltinArgs BuiltinNotations
open PlutusCore.UPLC.CekValue PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.Term

def u64mod (n : Nat) : Nat := n % 18446744073709551616

def rotr64f (x n : Nat) : Nat :=
  u64mod (Nat.shiftRight x n ||| Nat.shiftLeft x (64 - n))

def getI (l : List Nat) (i : Nat) : Nat := l.getD i 0

def wordOf8 (bs : List Nat) : Nat :=
  getI bs 0 + getI bs 1 * 256 + getI bs 2 * 65536 + getI bs 3 * 16777216
  + getI bs 4 * 4294967296 + getI bs 5 * 1099511627776 + getI bs 6 * 281474976710656
  + getI bs 7 * 72057594037927936

def wordsLEFuel : Nat -> List Nat -> List Nat
  | _, [] => []
  | 0, _ => []
  | k + 1, bs => wordOf8 (bs.take 8) :: wordsLEFuel k (bs.drop 8)

def wordsBEFuel : Nat -> List Nat -> List Nat
  | _, [] => []
  | 0, _ => []
  | k + 1, bs => wordOf8 (bs.take 8).reverse :: wordsBEFuel k (bs.drop 8)

def wordToBytesLE (w : Nat) : List Nat :=
  (List.range 8).map (fun i => (w / 256 ^ i) % 256)

def wordToBytesBE (w : Nat) : List Nat :=
  (List.range 8).map (fun i => (w / 256 ^ (7 - i)) % 256)

def chunkBytes : Nat -> Nat -> List Nat -> List (List Nat)
  | _, _, [] => []
  | 0, _, bs => [bs]
  | k + 1, size, bs =>
      match bs.drop size with
      | [] => [bs.take size]
      | rest => bs.take size :: chunkBytes k size rest

def padTo (size : Nat) (bs : List Nat) : List Nat :=
  bs ++ List.replicate (size - bs.length % size) 0

/- Blake2b-224. -/

def b2IV : List Nat :=
  [0x6a09e667f3bcc908, 0xbb67ae8584caa73b, 0x3c6ef372fe94f82b, 0xa54ff53a5f1d36f1,
   0x510e527fade682d1, 0x9b05688c2b3e6c1f, 0x1f83d9abfb41bd6b, 0x5be0cd19137e2179]

def b2Sigma : List (List Nat) :=
  [[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
   [14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3],
   [11, 8, 12, 0, 5, 2, 15, 13, 10, 14, 3, 6, 7, 1, 9, 4],
   [7, 9, 3, 1, 13, 12, 11, 14, 2, 6, 5, 10, 4, 0, 15, 8],
   [9, 0, 5, 7, 2, 4, 10, 15, 14, 1, 11, 12, 6, 8, 3, 13],
   [2, 12, 6, 10, 0, 11, 8, 3, 4, 13, 7, 5, 15, 14, 1, 9],
   [12, 5, 1, 15, 14, 13, 4, 10, 0, 7, 6, 3, 9, 2, 8, 11],
   [13, 11, 7, 14, 12, 1, 3, 9, 5, 0, 15, 4, 8, 6, 2, 10],
   [6, 15, 14, 9, 11, 3, 0, 8, 12, 2, 13, 7, 1, 4, 10, 5],
   [10, 2, 8, 4, 7, 6, 1, 5, 15, 11, 9, 14, 3, 12, 13, 0],
   [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
   [14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3]]

def b2G (v : List Nat) (a b c d x y : Nat) : List Nat :=
  let va := u64mod (getI v a + getI v b + x)
  let vd := rotr64f (Nat.xor (getI v d) va) 32
  let vc := u64mod (getI v c + vd)
  let vb := rotr64f (Nat.xor (getI v b) vc) 24
  let va := u64mod (va + vb + y)
  let vd := rotr64f (Nat.xor vd va) 16
  let vc := u64mod (vc + vd)
  let vb := rotr64f (Nat.xor vb vc) 63
  (((v.set a va).set b vb).set c vc).set d vd

def b2Round (v : List Nat) (r : Nat) (m : List Nat) : List Nat :=
  let s := b2Sigma.getD r []
  let v := b2G v 0 4 8 12 (getI m (getI s 0)) (getI m (getI s 1))
  let v := b2G v 1 5 9 13 (getI m (getI s 2)) (getI m (getI s 3))
  let v := b2G v 2 6 10 14 (getI m (getI s 4)) (getI m (getI s 5))
  let v := b2G v 3 7 11 15 (getI m (getI s 6)) (getI m (getI s 7))
  let v := b2G v 0 5 10 15 (getI m (getI s 8)) (getI m (getI s 9))
  let v := b2G v 1 6 11 12 (getI m (getI s 10)) (getI m (getI s 11))
  let v := b2G v 2 7 8 13 (getI m (getI s 12)) (getI m (getI s 13))
  b2G v 3 4 9 14 (getI m (getI s 14)) (getI m (getI s 15))

def b2Compress (h : List Nat) (block : List Nat) (t : Nat) (last : Bool) : List Nat :=
  let m := wordsLEFuel 16 (padTo 128 block)
  let v := h ++ b2IV
  let v := v.set 12 (Nat.xor (getI v 12) (t % 18446744073709551616))
  let v := v.set 13 (Nat.xor (getI v 13) (Nat.shiftRight t 64))
  let v := if last then v.set 14 (Nat.xor (getI v 14) 18446744073709551615) else v
  let v := (List.range 12).foldl (fun v r => b2Round v r m) v
  (List.range 8).map (fun i =>
    Nat.xor (Nat.xor (getI h i) (getI v i)) (getI v (i + 8)))

def b2Process : Nat -> List Nat -> List (List Nat) -> Nat -> List Nat
  | _, h, [], _ => h
  | _, h, [blk], t => b2Compress h blk (t + blk.length) true
  | 0, h, blk :: _, t => b2Compress h blk (t + blk.length) true
  | f + 1, h, blk :: rest, t =>
      b2Process f (b2Compress h blk (t + 128) false) rest (t + 128)

def fastBlake2b224 (input : List Nat) : List Nat :=
  let h0 := b2IV.set 0 (Nat.xor (getI b2IV 0) (0x01010000 + 28))
  let blocks := match chunkBytes input.length 128 input with
    | [] => [[]]
    | bs => bs
  let h := b2Process blocks.length h0 blocks 0
  ((h.flatMap wordToBytesLE).take 28)

/- SHA-512. -/

def shaIV : List Nat :=
  [0x6a09e667f3bcc908, 0xbb67ae8584caa73b, 0x3c6ef372fe94f82b, 0xa54ff53a5f1d36f1,
   0x510e527fade682d1, 0x9b05688c2b3e6c1f, 0x1f83d9abfb41bd6b, 0x5be0cd19137e2179]

def shaK : List Nat :=
  [0x428a2f98d728ae22, 0x7137449123ef65cd, 0xb5c0fbcfec4d3b2f, 0xe9b5dba58189dbbc,
   0x3956c25bf348b538, 0x59f111f1b605d019, 0x923f82a4af194f9b, 0xab1c5ed5da6d8118,
   0xd807aa98a3030242, 0x12835b0145706fbe, 0x243185be4ee4b28c, 0x550c7dc3d5ffb4e2,
   0x72be5d74f27b896f, 0x80deb1fe3b1696b1, 0x9bdc06a725c71235, 0xc19bf174cf692694,
   0xe49b69c19ef14ad2, 0xefbe4786384f25e3, 0x0fc19dc68b8cd5b5, 0x240ca1cc77ac9c65,
   0x2de92c6f592b0275, 0x4a7484aa6ea6e483, 0x5cb0a9dcbd41fbd4, 0x76f988da831153b5,
   0x983e5152ee66dfab, 0xa831c66d2db43210, 0xb00327c898fb213f, 0xbf597fc7beef0ee4,
   0xc6e00bf33da88fc2, 0xd5a79147930aa725, 0x06ca6351e003826f, 0x142929670a0e6e70,
   0x27b70a8546d22ffc, 0x2e1b21385c26c926, 0x4d2c6dfc5ac42aed, 0x53380d139d95b3df,
   0x650a73548baf63de, 0x766a0abb3c77b2a8, 0x81c2c92e47edaee6, 0x92722c851482353b,
   0xa2bfe8a14cf10364, 0xa81a664bbc423001, 0xc24b8b70d0f89791, 0xc76c51a30654be30,
   0xd192e819d6ef5218, 0xd69906245565a910, 0xf40e35855771202a, 0x106aa07032bbd1b8,
   0x19a4c116b8d2d0c8, 0x1e376c085141ab53, 0x2748774cdf8eeb99, 0x34b0bcb5e19b48a8,
   0x391c0cb3c5c95a63, 0x4ed8aa4ae3418acb, 0x5b9cca4f7763e373, 0x682e6ff3d6b2b8a3,
   0x748f82ee5defb2fc, 0x78a5636f43172f60, 0x84c87814a1f0ab72, 0x8cc702081a6439ec,
   0x90befffa23631e28, 0xa4506cebde82bde9, 0xbef9a3f7b2c67915, 0xc67178f2e372532b,
   0xca273eceea26619c, 0xd186b8c721c0c207, 0xeada7dd6cde0eb1e, 0xf57d4f7fee6ed178,
   0x06f067aa72176fba, 0x0a637dc5a2c898a6, 0x113f9804bef90dae, 0x1b710b35131c471b,
   0x28db77f523047d84, 0x32caab7b40c72493, 0x3c9ebe0a15c9bebc, 0x431d67c49c100d4c,
   0x4cc5d4becb3e42b6, 0x597f299cfc657e2a, 0x5fcb6fab3ad6faec, 0x6c44198c4a475817]

def shrK (x n : Nat) : Nat := Nat.shiftRight x n

def sha512Compress (h : List Nat) (block : List Nat) : List Nat :=
  let w0 := wordsBEFuel 16 block
  let w := (List.range 64).foldl (fun w _ =>
    let i := w.length
    let x := getI w (i - 15)
    let s0 := Nat.xor (Nat.xor (rotr64f x 1) (rotr64f x 8)) (Nat.shiftRight x 7)
    let y := getI w (i - 2)
    let s1 := Nat.xor (Nat.xor (rotr64f y 19) (rotr64f y 61)) (Nat.shiftRight y 6)
    w ++ [u64mod (s1 + getI w (i - 7) + s0 + getI w (i - 16))]) w0
  let st := (List.range 80).foldl (fun st i =>
    let a := getI st 0; let b := getI st 1; let c := getI st 2; let d := getI st 3
    let e := getI st 4; let f := getI st 5; let g := getI st 6; let hh := getI st 7
    let bigS1 := Nat.xor (Nat.xor (rotr64f e 14) (rotr64f e 18)) (rotr64f e 41)
    let ch := Nat.xor ((e &&& f)) (((Nat.xor e 18446744073709551615) &&& g))
    let t1 := u64mod (hh + bigS1 + ch + getI shaK i + getI w i)
    let bigS0 := Nat.xor (Nat.xor (rotr64f a 28) (rotr64f a 34)) (rotr64f a 39)
    let maj := Nat.xor (Nat.xor ((a &&& b)) ((a &&& c))) ((b &&& c))
    let t2 := u64mod (bigS0 + maj)
    [u64mod (t1 + t2), a, b, c, u64mod (d + t1), e, f, g]) h
  (List.range 8).map (fun i => u64mod (getI h i + getI st i))

def shaPadZeros (len : Nat) : Nat :=
  if (len + 1 + 16) % 128 == 0 then 0
  else 128 - ((len + 1 + 16) % 128)

def fastSha512 (msg : List Nat) : List Nat :=
  let bitLen := msg.length * 8
  let lenBytes := (List.range 8).map (fun i => (bitLen / 256 ^ (7 - i)) % 256)
  let padded := msg ++ [128] ++ List.replicate (shaPadZeros msg.length) 0
    ++ List.replicate 8 0 ++ lenBytes
  let blocks := match chunkBytes padded.length 128 padded with
    | [] => [[]]
    | bs => bs
  let h := blocks.foldl (fun h blk => sha512Compress h blk) shaIV
  h.flatMap wordToBytesBE

/- Ed25519 verify (cofactored, RFC 8032). -/

def feP : Nat := 57896044618658097711785492504343953926634992332820282019728792003956564819949

def feL : Nat := 0x1000000000000000000000000000000014def9dea2f79cd65812631a5cf5d3ed

def feD : Nat := 37095705934669439343138083508754565189542113879843219016388785533085940283555

def feMod (a : Nat) : Nat := a % feP

def feSub (a b : Nat) : Nat := (feMod a + feP - feMod b) % feP

def natToBitsFuel : Nat -> Nat -> List Nat
  | 0, _ => []
  | f + 1, n => (n % 2) :: natToBitsFuel f (n / 2)

def powModF (base exp : Nat) : Nat :=
  let r := (natToBitsFuel 300 exp).foldl (fun (acc : Nat × Nat) bit =>
    ((if bit == 1 then feMod (acc.1 * acc.2) else acc.1), feMod (acc.2 * acc.2))) (1, feMod base)
  r.1

def leIntFuel : Nat -> List Nat -> Nat
  | _, [] => 0
  | 0, _ => 0
  | f + 1, b :: bs => b + 256 * leIntFuel f bs

def intToLE32Fuel : Nat -> Nat -> List Nat
  | 0, _ => []
  | f + 1, n => (n % 256) :: intToLE32Fuel f (n / 256)

def feInv (a : Nat) : Nat := powModF a (feP - 2)

-- Extended twisted Edwards point [X, Y, Z, T], a = -1.
def feAdd (pt qt2 : List Nat) : List Nat :=
  let x1 := getI pt 0; let y1 := getI pt 1; let z1 := getI pt 2; let t1 := getI pt 3
  let x2 := getI qt2 0; let y2 := getI qt2 1; let z2 := getI qt2 2; let t2 := getI qt2 3
  let a := feMod (feSub y1 x1 * feSub y2 x2)
  let b := feMod (feMod (y1 + x1) * feMod (y2 + x2))
  let c := feMod (2 * feD * feMod (t1 * t2))
  let d := feMod (2 * feMod (z1 * z2))
  let e := feSub b a
  let f := feSub d c
  let g := feMod (d + c)
  let hh := feMod (b + a)
  [feMod (e * f), feMod (g * hh), feMod (f * g), feMod (e * hh)]

def feDouble (pt : List Nat) : List Nat :=
  let x1 := getI pt 0; let y1 := getI pt 1; let z1 := getI pt 2
  let a := feMod (x1 * x1)
  let b := feMod (y1 * y1)
  let c := feMod (2 * feMod (z1 * z1))
  let d := feSub 0 a
  let e := feSub (feSub (feMod (feMod (x1 + y1) * feMod (x1 + y1))) a) b
  let g := feMod (d + b)
  let f := feSub g c
  let hh := feSub d b
  [feMod (e * f), feMod (g * hh), feMod (f * g), feMod (e * hh)]

def feDecode (bytes : List Nat) : List Nat :=
  let yWithSign := leIntFuel 32 bytes
  let sign := yWithSign / (2 ^ 255)
  let y := yWithSign % (2 ^ 255)
  let u := feMod (feSub (feMod (y * y)) 1 * feInv (feMod (feD * feMod (y * y) + 1)))
  let x0 := powModF u ((feP + 3) / 8)
  let x2 := feMod (x0 * x0)
  let iConst := powModF 2 ((feP - 1) / 4)
  let x := if x2 == u then x0 else feMod (x0 * iConst)
  let x := if x % 2 == sign then x else feMod (feP - x)
  [x, y, 1, feMod (x * y)]

def feBase : List Nat := feDecode (88 :: List.replicate 31 102)

def feScalarMulBits (pt : List Nat) (bitsMsb : List Nat) : List Nat :=
  bitsMsb.foldl (fun q bit =>
    let q := feDouble q
    if bit == 1 then feAdd q pt else q) [0, 1, 1, 0]

def feScalarMul (pt : List Nat) (n : Nat) : List Nat :=
  feScalarMulBits pt (natToBitsFuel 300 n).reverse

def feTimes8 (pt : List Nat) : List Nat := feDouble (feDouble (feDouble pt))

def fePointsEqual (pt qt2 : List Nat) : Bool :=
  (feMod (getI pt 0 * getI qt2 2) == feMod (getI qt2 0 * getI pt 2))
  && (feMod (getI pt 1 * getI qt2 2) == feMod (getI qt2 1 * getI pt 2))

def fastEd25519Verify (pk msg sig : List Nat) : Bool :=
  if pk.length != 32 then false
  else if sig.length != 64 then false
  else
    let rBytes := sig.take 32
    let s := leIntFuel 32 (sig.drop 32)
    if feL <= s then false
    else
      let aPt := feDecode pk
      let rPt := feDecode rBytes
      let h := leIntFuel 64 (fastSha512 (rBytes ++ pk ++ msg)) % feL
      let left := feTimes8 (feScalarMul feBase s)
      let right := feTimes8 (feAdd rPt (feScalarMul aPt h))
      fePointsEqual left right

/- Fast CBOR encoder (fuel recursion), mirroring PlutusCore.Cbor.encodeData. -/

def encHeadF (m n : Nat) : Option (List Nat) :=
  if m > 7 then none
  else if n <= 23 then some [32 * m + n]
  else if n <= 255 then some [32 * m + 24, n % 256]
  else if n <= 65535 then some [32 * m + 25, (n / 256) % 256, n % 256]
  else if n <= 4294967295 then
    some [32 * m + 26, (n / 16777216) % 256, (n / 65536) % 256, (n / 256) % 256, n % 256]
  else if n <= 18446744073709551615 then
    some ([32 * m + 27] ++ (List.range 8).map (fun i => (n / 256 ^ (7 - i)) % 256))
  else none

def intBytesBEFuel : Nat -> Nat -> List Nat
  | 0, _ => []
  | _ + 1, 0 => []
  | f + 1, n => intBytesBEFuel f (n / 256) ++ [n % 256]

def encBytestringF (bs : List Nat) : Option (List Nat) :=
  -- Empty bytestring encodes as the single CBOR byte 0x40, matching
  -- Haskell `serialiseData` (probed on `pluc`); the vendor
  -- `PlutusCore.Cbor.encodeBytestring` drops it, which makes its
  -- output ambiguous (unparseable) on values containing `B ""`.
  if bs.length == 0 then some [64]
  else if bs.length <= 64 then do
    let h <- encHeadF 2 bs.length
    some (h ++ bs)
  else do
    let chunks <- encChunksFuel bs.length bs
    some (95 :: (chunks ++ [255]))
where
  encChunksFuel : Nat -> List Nat -> Option (List Nat)
    | _, [] => some []
    | 0, _ => none
    | f + 1, bs => do
        let h <- encHeadF 2 (bs.take 64).length
        let rest <- encChunksFuel f (bs.drop 64)
        some (h ++ bs.take 64 ++ rest)

def encIntF (n : Int) : Option (List Nat) :=
  if 0 <= n && n <= 18446744073709551615 then encHeadF 0 (Int.toNat n)
  else if 18446744073709551616 <= n then do
    let h <- encHeadF 6 2
    let b <- encBytestringF (intBytesBEFuel 32 (Int.toNat n))
    some (h ++ b)
  else if -18446744073709551616 <= n && n <= -1 then encHeadF 1 (Int.toNat (-n - 1))
  else if n <= -18446744073709551617 then do
    let h <- encHeadF 6 3
    let b <- encBytestringF (intBytesBEFuel 32 (Int.toNat (-n - 1)))
    some (h ++ b)
  else none

def encCtagF (i : Int) : Option (List Nat) :=
  if 0 <= i && i <= 6 then encHeadF 6 (121 + Int.toNat i)
  else if 7 <= i && i <= 127 then encHeadF 6 (1280 + Int.toNat i - 7)
  else do
    let h <- encHeadF 6 102
    let h2 <- encHeadF 4 2
    let b <- encIntF i
    some (h ++ h2 ++ b)

def bytesOfBS (b : PlutusCore.ByteString.ByteString) : List Nat :=
  b.data.data.map (fun c => (Char.toUInt8 c).toNat)

def encDataFuel : Nat -> Data -> Option (List Nat)
  | 0, _ => none
  | f + 1, Data.Constr idx fields => do
      let h <- encCtagF idx
      let body <- encListFuel f fields
      some (h ++ [159] ++ body ++ [255])
  | f + 1, Data.Map pairs => do
      let h <- encHeadF 5 pairs.length
      let body <- encPairsFuel f pairs
      some (h ++ body)
  | f + 1, Data.List xs => do
      let body <- encListFuel f xs
      some ([159] ++ body ++ [255])
  | _, Data.I i => encIntF i
  | _, Data.B bs => encBytestringF (bytesOfBS bs)
where
  encListFuel : Nat -> List Data -> Option (List Nat)
    | _, [] => some []
    | 0, _ => none
    | f + 1, d :: ds => do
        let b <- encDataFuel f d
        let bs <- encListFuel f ds
        some (b ++ bs)
  encPairsFuel : Nat -> List (Data × Data) -> Option (List Nat)
    | _, [] => some []
    | 0, _ => none
    | f + 1, (k, v) :: ps => do
        let kb <- encDataFuel f k
        let vb <- encDataFuel f v
        let rest <- encPairsFuel f ps
        some (kb ++ vb ++ rest)

def fastEncodeData (d : Data) : Option (List Nat) := encDataFuel 10000 d

def bsOfBytes (bs : List Nat) : PlutusCore.ByteString.ByteString :=
  ⟨⟨(bs.map Char.ofNat)⟩⟩

def fastEqDataFuel : Nat -> Data -> Data -> Bool
  | 0, _, _ => true
  | f + 1, Data.Constr i xs, Data.Constr j ys => (i == j) && fastEqListFuel f xs ys
  | f + 1, Data.Map xs, Data.Map ys => fastEqPairsFuel f xs ys
  | f + 1, Data.List xs, Data.List ys => fastEqListFuel f xs ys
  | _ + 1, Data.I i, Data.I j => (i == j)
  | _ + 1, Data.B x, Data.B y => (x == y)
  | _, _, _ => false
where
  fastEqListFuel : Nat -> List Data -> List Data -> Bool
    | _, [], [] => true
    | f + 1, x :: xs, y :: ys => fastEqDataFuel f x y && fastEqListFuel f xs ys
    | _, _, _ => false
  fastEqPairsFuel : Nat -> List (Data × Data) -> List (Data × Data) -> Bool
    | _, [], [] => true
    | f + 1, (x1, x2) :: xs, (y1, y2) :: ys =>
        fastEqDataFuel f x1 y1 && fastEqDataFuel f x2 y2 && fastEqPairsFuel f xs ys
    | _, _, _ => false

def fastEqData (d1 d2 : Data) : Bool := fastEqDataFuel 100000 d1 d2

def fevalBuiltin (s : Stack) (b : BuiltinFun) (Vs : List CekValue) : State :=
  match b, Vs with
  | BuiltinFun.EqualsData,
      [CekValue.VCon (Const.Data d2), CekValue.VCon (Const.Data d1)] =>
      State.Return s (CekValue.VCon (Const.Bool (fastEqData d1 d2)))
  | BuiltinFun.SerializeData, [CekValue.VCon (Const.Data d)] =>
      (match fastEncodeData d with
       | some bs => State.Return s (CekValue.VCon (Const.ByteString (bsOfBytes bs)))
       | none => State.Error)
  | BuiltinFun.Blake2b_224, [CekValue.VCon (Const.ByteString b)] =>
      State.Return s (CekValue.VCon (Const.ByteString
        (bsOfBytes (fastBlake2b224 (bytesOfBS b)))))
  | BuiltinFun.VerifyEd25519Signature,
      [CekValue.VCon (Const.ByteString sig), CekValue.VCon (Const.ByteString msg),
       CekValue.VCon (Const.ByteString pk)] =>
      if (bytesOfBS pk).length != 32 || (bytesOfBS sig).length != 64 then State.Error
      else State.Return s (CekValue.VCon (Const.Bool
        (fastEd25519Verify (bytesOfBS pk) (bytesOfBS msg) (bytesOfBS sig))))
  | _, _ => evalBuiltin default s b Vs

def fstep (Sigma : State) : State :=
  match Sigma with
  | State.Eval s ρ (Term.Var x) =>
      ifBoundOtherwiseError s ρ x
  | State.Eval s ρ (PlutusCore.UPLC.Term.Term.Const c) =>
      State.Return s (CekValue.VCon c)
  | State.Eval s ρ (Term.Lam x M) =>
      State.Return s (CekValue.VLam x M ρ)
  | State.Eval s ρ (Term.Delay M) =>
      State.Return s (CekValue.VDelay M ρ)
  | State.Eval s ρ (Term.Force M) =>
      State.Eval (Frame.ForceFrame :: s) ρ M
  | State.Eval s ρ (Term.Apply M N) =>
      State.Eval (Frame.LeftApplicationToTerm N ρ :: s) ρ M
  | State.Eval s ρ (Term.Constr i (M :: Ms)) =>
      State.Eval (Frame.ConstructorArgument i [] Ms ρ :: s) ρ M
  | State.Eval s ρ (Term.Constr i []) =>
      State.Return s (CekValue.VConstr i [])
  | State.Eval s ρ (Term.Case N Ms) =>
      State.Eval (Frame.CaseScrutinee Ms ρ :: s) ρ N
  | State.Eval s ρ (Term.Builtin b) =>
      State.Return s (CekValue.VBuiltin b [] (α(b)))
  | State.Eval s ρ Term.Error =>
      State.Error
  | State.Return [] V =>
      State.Halt V
  | State.Return (Frame.LeftApplicationToTerm M ρ :: s) V =>
      State.Eval (Frame.RightApplicationOfValue V :: s) ρ M
  | State.Return (Frame.RightApplicationOfValue (CekValue.VLam x M ρ) :: s) V =>
      State.Eval s (.NonEmptyEnvironment ρ x V) M
  | State.Return (Frame.LeftApplicationToValue V :: s) (CekValue.VLam x M ρ) =>
      State.Eval s (.NonEmptyEnvironment ρ x V) M
  | State.Return (Frame.RightApplicationOfValue (CekValue.VBuiltin b Vs (ι ⊙ η)) :: s) V =>
      ifArgVOtherwiseError (State.Return s (CekValue.VBuiltin b (V :: Vs) η)) ι
  | State.Return (Frame.LeftApplicationToValue V :: s) (CekValue.VBuiltin b Vs (ι ⊙ η)) =>
      ifArgVOtherwiseError (State.Return s (CekValue.VBuiltin b (V :: Vs) η)) ι
  | State.Return (Frame.RightApplicationOfValue (CekValue.VBuiltin b Vs (a[ι])) :: s) V =>
      ifArgVOtherwiseError (fevalBuiltin s b (V :: Vs)) ι -- considering args reversal when calling builtin
  | State.Return (Frame.LeftApplicationToValue V :: s) (CekValue.VBuiltin b Vs (a[ι])) =>
      ifArgVOtherwiseError (fevalBuiltin s b (V :: Vs)) ι -- considering args reversal when calling builtin
  | State.Return (Frame.ForceFrame :: s) (CekValue.VDelay M ρ) =>
      State.Eval s ρ M
  | State.Return (Frame.ForceFrame :: s) (CekValue.VBuiltin b Vs (ι ⊙ η)) =>
      ifArgQOtherwiseError (State.Return s (CekValue.VBuiltin b Vs η)) ι
  | State.Return (Frame.ForceFrame :: s) (CekValue.VBuiltin b Vs (a[ι])) =>
      ifArgQOtherwiseError (fevalBuiltin s b Vs) ι
  | State.Return (Frame.ConstructorArgument i Vs (M :: Ms) ρ :: s) V =>
      State.Eval (Frame.ConstructorArgument i (V :: Vs) Ms ρ :: s) ρ M
  | State.Return (Frame.ConstructorArgument i Vs [] ρ :: s) V =>
      State.Return s (CekValue.VConstr i (List.reverse (V :: Vs)))
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VConstr i Vs) =>
        match Ms[i]? with
        | some mi => State.Eval (folding Vs s) ρ mi
        | none => State.Error
  -- case on built-in constant types
  -- Ref: CaseBuiltin DefaultUni in plutus-core/src/PlutusCore/Default/Universe.hs
  -- The Haskell CEK dispatches via `caseBuiltin` which returns HeadOnly (no spine args)
  -- or HeadSpine (branch + args to apply). We inline that dispatch here.

  -- DefaultUniInteger: selects branch at index n (0-indexed), no spine args.
  --   | 0 <= x && x < toInteger len -> HeadOnly $ branches Vector.! fromInteger x
  --   | otherwise -> HeadError
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.Integer n)) =>
        if 0 ≤ n && n.toNat < Ms.length then
          match Ms[n.toNat]? with
          | some mi => State.Eval s ρ mi
          | none => State.Error
        else State.Error

  -- DefaultUniBool:
  --   False | len == 1 || len == 2 -> HeadOnly (branches ! 0)
  --   True  | len == 2             -> HeadOnly (branches ! 1)
  --   _ -> HeadError (wrong number of branches)
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.Bool false)) =>
        if Ms.length == 1 || Ms.length == 2 then
          match Ms[0]? with
          | some mi => State.Eval s ρ mi
          | none => State.Error
        else State.Error
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.Bool true)) =>
        if Ms.length == 2 then
          match Ms[1]? with
          | some mi => State.Eval s ρ mi
          | none => State.Error
        else State.Error

  -- DefaultUniUnit: exactly 1 branch; HeadOnly (branches ! 0), no spine args
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon Const.Unit) =>
        if Ms.length == 1 then
          match Ms[0]? with
          | some mi => State.Eval s ρ mi
          | none => State.Error
        else State.Error

  -- DefaultUniPair: exactly 1 branch; HeadSpine (branches ! 0) [fst, snd]
  --   branch is applied to fst and snd as separate arguments
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.Pair p)) =>
        if Ms.length == 1 then
          let Vs := [CekValue.VCon p.1, CekValue.VCon p.2]
          match Ms[0]? with
          | some mi => State.Eval (folding Vs s) ρ mi
          | none => State.Error
        else State.Error
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.PairData p)) =>
        if Ms.length == 1 then
          let Vs := [CekValue.VCon (Const.Data p.1), CekValue.VCon (Const.Data p.2)]
          match Ms[0]? with
          | some mi => State.Eval (folding Vs s) ρ mi
          | none => State.Error
        else State.Error

  -- DefaultUniList (len == 2):
  --   non-empty: HeadSpine (branches ! 0) [head, tail]
  --   empty:     HeadOnly  (branches ! 1), no spine args
  -- DefaultUniList (len == 1): only non-empty valid; empty → HeadError
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.ConstList (c :: cs))) =>
        if Ms.length == 1 || Ms.length == 2 then
          let Vs := [CekValue.VCon c, CekValue.VCon (Const.ConstList cs)]
          match Ms[0]? with
          | some mi => State.Eval (folding Vs s) ρ mi
          | none => State.Error
        else State.Error
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.ConstList [])) =>
        if Ms.length == 2 then
          match Ms[1]? with
          | some mi => State.Eval s ρ mi
          | none => State.Error
        else State.Error
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.ConstDataList (c :: cs))) =>
        if Ms.length == 1 || Ms.length == 2 then
          let Vs := [CekValue.VCon (.Data c), CekValue.VCon (Const.ConstDataList cs)]
          match Ms[0]? with
          | some mi => State.Eval (folding Vs s) ρ mi
          | none => State.Error
        else State.Error
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.ConstDataList [])) =>
        if Ms.length == 2 then
          match Ms[1]? with
          | some mi => State.Eval s ρ mi
          | none => State.Error
        else State.Error
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.ConstPairDataList (c :: cs))) =>
        if Ms.length == 1 || Ms.length == 2 then
          let Vs := [CekValue.VCon (.PairData c), CekValue.VCon (Const.ConstPairDataList cs)]
          match Ms[0]? with
          | some mi => State.Eval (folding Vs s) ρ mi
          | none => State.Error
        else State.Error
  | State.Return (Frame.CaseScrutinee Ms ρ :: s) (CekValue.VCon (Const.ConstPairDataList [])) =>
        if Ms.length == 2 then
          match Ms[1]? with
          | some mi => State.Eval s ρ mi
          | none => State.Error
        else State.Error

  | _ => State.Error

  where
    folding (xs : List CekValue) (init : Stack) : Stack :=
      match xs with
      | [] => init
      | x :: xs' => Frame.LeftApplicationToValue x :: (folding xs' init)


def ftraceEnd : Nat -> State -> State
  | 0, s => s
  | _ + 1, .Error => .Error
  | _ + 1, .Halt v => .Halt v
  | n + 1, s => ftraceEnd n (fstep s)

def fastAccepts (start : State) : Prop :=
  (fromHaltState (ftraceEnd 10000 start)).isSome = true

def ctxHexDigit (n : Nat) : Char := "0123456789abcdef".toList.getD n '0'

def ctxHex2 (n : Nat) : String :=
  ("".push (ctxHexDigit (n / 16))).push (ctxHexDigit (n % 16))

/-- Exact Plutus Data CBOR hex (lowercase) of a context, via the fast
CBOR encoder above over `IsData.toData` (standard encoding: empty
bytestring is the single byte `0x40`, as in Haskell `serialiseData`). -/
@[reducible] def ctxCborHex (ctx : ScriptContext) : Option String :=
  (fastEncodeData (IsData.toData ctx)).map
    (fun bs => bs.foldl (fun acc b => acc ++ ctxHex2 b) "")

end CabolBlasterSafety.Common

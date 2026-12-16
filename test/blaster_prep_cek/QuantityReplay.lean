import CabolBlaster.Prepared
import CabolBlaster.Obligations
open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term
set_option maxRecDepth 12000
set_option maxHeartbeats 10000000
-- Check in the generated nft-sale project after Prepared and Obligations.
-- Only the opaque singleton input needed a concrete completion. The other
-- fields below are the printed model, including both output policies.
namespace CabolBlaster.QuantityReplay

def adaOnly (n : Int) : List (Data × Data) := [(.B "", .Map [(.B "", .I n)])]
def reportedValue := adaOnly 170141183460469231731687303715884105728 ++
  [(.B "unValueData: inner tokens not a Map", .Map [(.B "u", .I 16819)])]
-- Independent witness with a representable quantity and a 33-byte key.
def longKeyValue := adaOnly 26666 ++ [(.B "012345678901234567890123456789012", .Map [(.B "u", .I 1)])]
def datum : Data := .Constr 0 [.Constr 0 [.Constr 1 [.B ""], .Constr 1 []], .I 26666]
def ref : TxOutRef := ⟨"", 4⟩
def addr : CardanoLedgerApi.V1.Address.Address := ⟨.ScriptCredential "", none⟩
-- The solver only prints an opaque symbol for the singleton input.
def own : TxInInfo := ⟨ref, ⟨addr, adaOnly 1, .OutputDatum datum, none⟩⟩
def rangeData : Data := .Constr 0 [.Constr 0 [.Constr 0 [], .Constr 1 []],
    .Constr 0 [.Constr 1 [.I 15537], .Constr 1 []]]
def ctx (v : List (Data × Data)) : ScriptContext :=
  ⟨⟨[own], [], [⟨addr, v, .NoOutputDatum, none⟩], 31675, [], [], [], rangeData,
    [], [(.Spending ref, .Constr 0 [])], [], "", [], [], .I 17015, .I 24847⟩,
   .Constr 0 [], .SpendingScript ref (some datum)⟩

def reference (c : ScriptContext) : State :=
  match ctf_01_sell_nft_shared_payment_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

open CardanoLedgerApi.V2 (validTxOutValue)
open PlutusCore.Value (unValueData)

private def tokens (a b : Int) :=
  adaOnly 1 ++ [(.B "p", .Map [(.B "a", .I a), (.B "b", .I b)])]

private def hi : Int := 170141183460469231731687303715884105727
private def over : Int := 170141183460469231731687303715884105728

-- The PV11 quantity interval is signed. TxOut quantities must also be positive.
example : PlutusCore.Value.Internal.validQuantity (-over) = true := by rfl
example : PlutusCore.Value.Internal.validQuantity (-170141183460469231731687303715884105729) = false := by rfl
example : validTxOutValue (adaOnly (-over)) = false := by rfl
example : validTxOutValue (adaOnly 0) = false := by rfl
example : validTxOutValue (adaOnly hi) = true := by rfl
example : validTxOutValue (adaOnly over) = false := by rfl
example : validTxOutValue (tokens hi hi) = true := by rfl
example : validTxOutValue (tokens over 1) = false := by rfl
example : validTxOutValue (tokens 1 over) = false := by rfl
example : unValueData (.Map reportedValue) = .error "unValueData: quantity out of bounds" := by rfl

-- Both key positions use the same byte bound, including tail tokens.
open PlutusCore.ByteString (ByteString)
private def k32 : ByteString := "01234567890123456789012345678901"
private def k33 : ByteString := "012345678901234567890123456789012"
private def output (policy token : ByteString) :=
  adaOnly 26666 ++ [(.B policy, .Map [(.B token, .I 1)])]
private def tailToken (token : ByteString) :=
  adaOnly 26666 ++ [(.B "p", .Map [(.B "", .I 1), (.B token, .I 2)])]
example : validTxOutValue (output k32 k32) = true := by rfl
example : (unValueData (.Map (output k32 k32))).isOk = true := by rfl
example : validTxOutValue longKeyValue = false := by rfl
example : unValueData (.Map longKeyValue) = .error "unValueData: invalid key" := by rfl
example : validTxOutValue (output k32 k33) = false := by rfl
example : unValueData (.Map (output k32 k33)) = .error "unValueData: invalid key" := by rfl
example : validTxOutValue (tailToken k32) = true := by rfl
example : (unValueData (.Map (tailToken k32))).isOk = true := by rfl
example : validTxOutValue (tailToken k33) = false := by rfl
example : unValueData (.Map (tailToken k33)) = .error "unValueData: invalid key" := by rfl

theorem excluded :
    (¬ cabolBlasterDiagnostic_one_payment_can_witness_sale_hypotheses (ctx reportedValue)) ∧
    (¬ cabolBlasterDiagnostic_one_payment_can_witness_sale_hypotheses (ctx longKeyValue)) := by
  constructor
  all_goals
    intro h
    exact cabolBlasterDiagnostic_one_payment_can_witness_sale_valid_context_hypothesis_7 _ h.1

-- Adjacent valid quantity and keys still admit the context and source facts.
theorem source :
    cabolBlasterDiagnostic_one_payment_can_witness_sale_hypotheses (ctx (adaOnly hi)) ∧
    cabolBlasterDiagnostic_one_payment_can_witness_sale_hypotheses (ctx (output k32 k32)) := by
  constructor
  all_goals
    repeat' first | exact True.intro | rfl | apply And.intro
    · change cabolBoolHolds ((.Constr 0 [] : Data) == .Constr 0 [])
      simp [cabolBoolHolds]
    · change cabolBoolHolds (datum == datum)
      simp [cabolBoolHolds]
    · change cabolBoolHolds (((.Constr 0 [] : Data) == .Constr 0 []) && (datum == datum))
      simp [cabolBoolHolds]
#print axioms source

open Lean Meta Elab Tactic
open PlutusCore.Data (equalsData equalsData_refl)
-- Expose the actual state immediately before the address branch.
elab "exposeReturn" : tactic => do
  let g ← getMainGoal
  let t ← instantiateMVars (← g.getType)
  let some (_,lhs,rhs) := t.eq? | throwError "expected equality"
  let r ← withTransparency .all <| whnf lhs
  let sigma ← withTransparency .all <| whnf r.getAppArgs[1]!
  let ret ← withTransparency .all <| whnf sigma.getAppArgs[1]!
  let val ← withTransparency .all <| whnf ret.getAppArgs[1]!
  let con ← withTransparency .all <| whnf val.appArg!
  let a := con.appArg!.appArg!
  let con := mkApp con.getAppFn (mkApp2 (mkConst ``equalsData) a a)
  let ret' := mkApp2 ret.getAppFn ret.getAppArgs[0]! (mkApp val.getAppFn con)
  let some fuel := r.getAppArgs[2]!.rawNatLit? | throwError "expected residual fuel"
  let rr := mkApp3 r.getAppFn r.getAppArgs[0]! ret' (mkNatLit (fuel + 1))
  replaceMainGoal [← g.change (← mkEq rr rhs)]

theorem rejected : reference (ctx reportedValue) = .Error ∧
    reference (ctx longKeyValue) = .Error := by
  constructor <;> exposeReturn <;> rw [equalsData_refl] <;> rfl

theorem agrees :
    applied_ctf_01_sell_nft_shared_payment_defect.prop (ctx reportedValue) =
      reference (ctx reportedValue) ∧
    applied_ctf_01_sell_nft_shared_payment_defect.prop (ctx longKeyValue) =
      reference (ctx longKeyValue) := by
  rw [rejected.1, rejected.2]
  constructor
  all_goals
    run_tac
      let g ← getMainGoal
      let some (_,lhs,rhs) := (← instantiateMVars (← g.getType)).eq? | throwError "expected equality"
      let r ← withTransparency .all <| whnf lhs
      let #[cond, _, _, _, inst] := r.getAppArgs | throwError "expected branch"
      let a := cond.appFn!.appArg!.appArg!
      let h := mkApp (mkConst ``equalsData_refl) a
      let yes := mkApp2 (mkConst ``Decidable.isTrue) cond h
      let eq ← mkAppM ``Subsingleton.elim #[inst, yes]
      g.assign (← mkCongrArg r.appFn! eq)
      replaceMainGoal []

#print axioms excluded
#print axioms rejected
#print axioms agrees
end CabolBlaster.QuantityReplay

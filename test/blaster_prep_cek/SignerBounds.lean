import CabolBlaster.Prepared
import CabolBlaster.Obligations
open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term
set_option maxRecDepth 12000
set_option maxHeartbeats 10000000
-- Run in the generated vesting project with Prepared and Obligations built.
-- This file has no role in constructing or discharging the product theorem.
namespace CabolBlaster.SignerBounds

def adaOnly (n : Int) : List (Data × Data) := [(.B "", .Map [(.B "", .I n)])]
-- An explicit list avoids depending on native string conversion in the proof.
-- Decimal suffixes have equal width, so lexical order agrees with index order.
macro "sortedWitnessKeys" : term => do
  let xs ← (List.range 300).toArray.mapM fun i => do
    let str := "000000000000000000000000" ++ toString (1000 + i)
    `(($(Lean.quote str) : PubKeyHash))
  `([$xs,*])

def keys : List PubKeyHash := sortedWitnessKeys
def datum : Data := .Constr 0 [.I 10, .B "0000000000000000000000001000"]
def ref : TxOutRef := ⟨"", 4⟩
def addr : CardanoLedgerApi.V1.Address.Address := ⟨.ScriptCredential "", none⟩
def own : TxInInfo := ⟨ref, ⟨addr, adaOnly 1, .OutputDatum datum, none⟩⟩
def rangeData : Data := .Constr 0 [.Constr 0 [.Constr 1 [.I 1], .Constr 1 []],
    .Constr 0 [.Constr 1 [.I 12], .Constr 1 []]]
def ctx (signers : List PubKeyHash) : ScriptContext :=
  ⟨⟨[own], [], [], 31675, [], [], [], rangeData,
    signers, [(.Spending ref, .Constr 0 [])], [], "", [], [], .I 17015, .I 24847⟩,
   .Constr 0 [], .SpendingScript ref (some datum)⟩

def start (n : Nat) : State :=
  let .Program _ body := ctf_02_vesting_defectObligationValidator.script
  initialState (applyParams body (spendingInputs (ctx (keys.take n))))

-- The signer in position one must not make an overlong table acceptable.
def reference (n : Nat) : State := runSteps default (start n) 10000
def accepted (n : Nat) : Bool :=
  match reference n with
  | .Halt _ => true
  | _ => false
def rejected (n : Nat) : Bool :=
  match reference n with
  | .Error => true
  | _ => false

#guard rejected 0
#guard accepted 1
#guard accepted 10
#guard rejected 11
#guard rejected 300

theorem overLimit :
    ¬ cabolBlasterDiagnostic_early_window_can_unlock_hypotheses (ctx (keys.take 11)) ∧
    ¬ cabolBlasterDiagnostic_early_window_can_unlock_hypotheses (ctx keys) := by
  constructor
  all_goals
    intro h
    exact cabolBlasterDiagnostic_early_window_can_unlock_valid_context_hypothesis_10 _ h.1

theorem holds : cabolBlasterDiagnostic_early_window_can_unlock_hypotheses (ctx (keys.take 10)) := by
  repeat' first | exact True.intro | rfl | apply And.intro
  · change cabolBoolHolds ((.Constr 0 [] : Data) == .Constr 0 [])
    simp [cabolBoolHolds]
  · change cabolBoolHolds (datum == datum)
    simp [cabolBoolHolds]
  · change cabolBoolHolds (((.Constr 0 [] : Data) == .Constr 0 []) && (datum == datum))
    simp [cabolBoolHolds]
  all_goals try simp [cabolTxSignedByBounded, cabolBoolHolds, cabolDataListContainsBounded,
    ctx, keys, datum, cabolPubKeyHash_beneficiary_pkh, cabolDatumBytesPathField, cabolDatumPathField,
    cabolDataPathField, cabolSpendingDatum, CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData]


#print axioms holds
#print axioms overLimit
end CabolBlaster.SignerBounds

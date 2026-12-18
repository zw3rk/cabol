import CabolBlasterSafety.Common
import CabolBlasterSafety.VestingSpec

open CabolBlasterSafety.Common
open CabolBlasterSafety.VestingSpec
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Data (Data)

namespace CabolBlasterSafety.Fixed.Ctf02VestingFixed

/-- Specification-level mirror of the fixed vesting validator's
checks. This is NOT a compiled-UPLC CEK statement: `AcceptsFixed`
mirrors the fixed CABOL checks (at least one signatory, beneficiary
signature validated, raw lower validity endpoint at or after the
datum lock timestamp) over the transaction fields, using the
`VestingSpec` decoders. Runtime binding to the compiled fixed
contract is via `pluc` and `Eval_reference` in
`scripts/verify_blaster_fixed_safety.py` (and the pre-existing
`scripts/check_blaster_fixed_vesting.py` boundary cases). -/
def beneficiarySigned (ctx : ScriptContext) (datum : Data) : Prop :=
  match datum with
  | .Constr _ (_ :: .B beneficiary :: _) =>
      ctx.scriptContextTxInfo.txInfoSignatories.any
        (fun s => s == beneficiary) = true
  | _ => False

def AcceptsFixed (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoSignatories.length ≥ 1 ∧
  match spendingDatum ctx with
  | some datum => match fieldInt datum 0,
                        rangeLo ctx.scriptContextTxInfo.txInfoValidRange with
    | some lock, some lo => lo ≥ lock ∧ beneficiarySigned ctx datum
    | _, _ => False
  | none => False

theorem safety_holds : ∀ ctx : ScriptContext,
    CanonicalSpending ctx → AcceptsFixed ctx → Safe ctx := by
  intro ctx _ h
  have h2 := h.2
  unfold Safe AcceptsFixed at *
  cases hd : spendingDatum ctx with
  | none => simp only [hd] at h2
  | some datum =>
      cases hl : fieldInt datum 0 with
      | none => simp only [hd, hl] at h2
      | some lock =>
          cases hr : rangeLo ctx.scriptContextTxInfo.txInfoValidRange with
          | none => simp only [hd, hl, hr] at h2
          | some lo =>
              simp only [hd, hl, hr] at h2 ⊢
              exact h2.1

#print axioms safety_holds

end CabolBlasterSafety.Fixed.Ctf02VestingFixed

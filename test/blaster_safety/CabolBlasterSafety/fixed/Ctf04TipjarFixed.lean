import CabolBlasterSafety.Common

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Data (Data)

namespace CabolBlasterSafety.Fixed.Ctf04TipjarFixed

/-- Specification-level mirror of the fixed validator's guarded
tail walk over `UPDATED-MESSAGES`. This is NOT a compiled-UPLC CEK
statement: `AcceptsFixed` mirrors the fixed CABOL bound (six guarded
`TAIL-LIST` steps; reject when the count exceeds five) by counting
the first six updated messages (`List.take 6`). Runtime binding to
the compiled fixed contract is via `pluc` and `Eval_reference` in
`scripts/verify_blaster_fixed_safety.py`. -/
def tailCount (msgs : List Data) : Nat := (msgs.take 6).length

def updatedMessages (ctx : ScriptContext) : Option (List Data) :=
  match ctx.scriptContextRedeemer with
  | .Constr _ (.List msgs :: _) => some msgs
  | _ => none

/-- Intended invariant: every accepted tipjar update keeps the
updated message list bounded by five entries. -/
def Safe (ctx : ScriptContext) : Prop :=
  match updatedMessages ctx with
  | some msgs => msgs.length ≤ 5
  | none => False

def AcceptsFixed (ctx : ScriptContext) : Prop :=
  match updatedMessages ctx with
  | some msgs => tailCount msgs ≤ 5
  | none => False

theorem safety_holds : ∀ ctx : ScriptContext,
    CanonicalSpending ctx → AcceptsFixed ctx → Safe ctx := by
  intro ctx _ h
  unfold Safe AcceptsFixed tailCount at *
  cases hm : updatedMessages ctx with
  | none => simp only [hm] at h
  | some msgs =>
      simp only [hm] at h ⊢
      rw [List.length_take] at h
      omega

#print axioms safety_holds

end CabolBlasterSafety.Fixed.Ctf04TipjarFixed

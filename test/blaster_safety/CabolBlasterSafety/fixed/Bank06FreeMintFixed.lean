import CabolBlasterSafety.Common

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.IsData.Class
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

namespace CabolBlasterSafety.Fixed.Bank06FreeMintFixed

/-- Specification-level mirror of the fixed minting policy's checks.
This is NOT a compiled-UPLC CEK statement: `AcceptsFixed` mirrors
the fixed CABOL checks (bank input present via
`count-tx-inputs-at-script`, exactly one account token via
`value-of-mint-asset` pinned to `1`) over the transaction fields.
Runtime binding to the compiled fixed contract is via `pluc` and
`Eval_reference` in `scripts/verify_blaster_fixed_safety.py`. -/
def bankHash : ScriptHash :=
  ⟨"abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef56"⟩

def ownPolicyOf (ctx : ScriptContext) : PlutusCore.ByteString.ByteString :=
  match ctx.scriptContextScriptInfo with
  | .MintingScript p => p
  | _ => ""

def mintQtyOf (ctx : ScriptContext) (policy token : PlutusCore.ByteString.ByteString) : Integer :=
  match ctx.scriptContextTxInfo.txInfoMint.find? (fun p => PlutusCore.Data.equalsData p.1 (Data.B policy)) with
  | some (_, Data.Map pairs) =>
      match pairs.find? (fun p => PlutusCore.Data.equalsData p.1 (Data.B token)) with
      | some (_, Data.I n) => n
      | _ => 0
  | _ => 0

def mintQty (ctx : ScriptContext) : Integer :=
  mintQtyOf ctx (ownPolicyOf ctx) "A"

def bankInputPresent (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoInputs.any (fun i =>
    i.txInInfoResolved.txOutAddress ==
      ⟨.ScriptCredential bankHash, none⟩) = true

/-- Intended invariant: every accepted mint creates at most the
authorized account tokens (mint quantity at most one). -/
def Safe (ctx : ScriptContext) : Prop :=
  mintQty ctx ≤ 1

def AcceptsFixed (ctx : ScriptContext) : Prop :=
  bankInputPresent ctx ∧ mintQty ctx = 1

theorem safety_holds : ∀ ctx : ScriptContext,
    CanonicalMinting ctx → AcceptsFixed ctx → Safe ctx := by
  intro ctx _ h
  obtain ⟨_, hq⟩ := h
  show mintQty ctx ≤ 1
  rw [hq]
  exact Int.le_refl 1

#print axioms safety_holds

end CabolBlasterSafety.Fixed.Bank06FreeMintFixed

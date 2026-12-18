import CabolBlasterSafety.Common

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

namespace CabolBlasterSafety.VestingSpec

/-- Decode the finite endpoint inside the ledger's lower-bound wrapper.
This extracts a lower endpoint; it is not a full interval validator. -/
@[simp] def rangeLo : Data → Option Integer
  | .Constr 0 [.Constr 0 [.Constr 1 [.I lo], _], _] => some lo
  | _ => none

theorem rangeLo_rangeData (lo hi : Integer) :
    rangeLo (rangeData lo hi) = some lo := rfl

/-- A finite unlock window starts at or after the datum's lock time.
Keep this specification independent of compiled validators so its decoder
and boundary behavior can be checked without evaluating a contract. -/
@[simp] def Safe (ctx : ScriptContext) : Prop :=
  match spendingDatum ctx with
  | some datum => match fieldInt datum 0,
                        rangeLo ctx.scriptContextTxInfo.txInfoValidRange with
    | some lock, some lo => lo ≥ lock
    | _, _ => False
  | none => False

end CabolBlasterSafety.VestingSpec

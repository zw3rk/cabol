import CabolBlasterSafety.VestingSpec

open CabolBlasterSafety.Common
open CabolBlasterSafety.VestingSpec
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

namespace CabolBlasterSafety.DecoderChecks

-- Quantified specification check: no compiled contract or counterexample
-- import is needed to establish which finite windows satisfy the invariant.
theorem finite_window_safe_iff (lock lo hi : Integer) :
    Safe (spendCtx (rangeData lo hi) [] [] [] []
      (.Constr 0 [.I lock]) (.Constr 0 [])) ↔ lo ≥ lock := Iff.rfl

theorem boundary_window_safe (lock hi : Integer) :
    Safe (spendCtx (rangeData lock hi) [] [] [] []
      (.Constr 0 [.I lock]) (.Constr 0 [])) := by
  exact Int.le_refl lock

theorem later_window_safe (lock hi : Integer) :
    Safe (spendCtx (rangeData (lock + 1) hi) [] [] [] []
      (.Constr 0 [.I lock]) (.Constr 0 [])) := by
  exact Int.le_add_of_nonneg_right (by decide)

theorem earlier_window_unsafe (lock hi : Integer) :
    ¬ Safe (spendCtx (rangeData (lock - 1) hi) [] [] [] []
      (.Constr 0 [.I lock]) (.Constr 0 [])) := by
  exact Int.not_le_of_gt (Int.sub_lt_self lock (by decide))

theorem malformed_datum_unsafe (lo hi : Integer) :
    ¬ Safe (spendCtx (rangeData lo hi) [] [] [] []
      (.Constr 0 [.List []]) (.Constr 0 [])) := by
  exact id

theorem unwrapped_endpoint_rejected (lo : Integer) :
    rangeLo (.Constr 0 [.Constr 0 [.I lo], .Constr 0 []]) = none := rfl

theorem wrong_bound_tag_rejected (lo : Integer) :
    rangeLo (.Constr 0 [.Constr 1 [.Constr 1 [.I lo], .Constr 1 []],
      .Constr 0 []]) = none := rfl

theorem infinite_lower_bound_rejected :
    rangeLo (.Constr 0 [.Constr 0 [.Constr 0 [], .Constr 1 []],
      .Constr 0 []]) = none := rfl

theorem second_token_found :
    assetQty [(.B "policy", .Map [(.B "A", .I 3), (.B "B", .I 7)])]
      "policy" "B" = 7 := by decide +kernel

theorem later_policy_and_token_found :
    assetQty [(.B "other", .Map [(.B "B", .I 2)]),
      (.B "policy", .Map [(.B "A", .I 3), (.B "B", .I 7)])]
      "policy" "B" = 7 := by decide +kernel

theorem absent_token_zero :
    assetQty [(.B "policy", .Map [(.B "A", .I 3), (.B "B", .I 7)])]
      "policy" "C" = 0 := by decide +kernel

theorem absent_policy_zero :
    assetQty [(.B "policy", .Map [(.B "A", .I 3), (.B "B", .I 7)])]
      "missing" "B" = 0 := by decide +kernel

#print axioms finite_window_safe_iff
#print axioms boundary_window_safe
#print axioms later_window_safe
#print axioms earlier_window_unsafe
#print axioms malformed_datum_unsafe
#print axioms unwrapped_endpoint_rejected
#print axioms wrong_bound_tag_rejected
#print axioms infinite_lower_bound_rejected
#print axioms second_token_found
#print axioms later_policy_and_token_found
#print axioms absent_token_zero
#print axioms absent_policy_zero

end CabolBlasterSafety.DecoderChecks

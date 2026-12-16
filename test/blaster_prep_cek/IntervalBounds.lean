import CabolBlaster.Spec

/- Run in a generated Blaster project after building CabolBlaster.Spec. -/
namespace CabolBlaster.IntervalBounds

open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

private def bound (t flag : Integer) : Data :=
  .Constr 0 [.Constr 1 [.I t], .Constr flag []]

private def interval (a b : Data) : Data := .Constr 0 [a, b]

example (lo hi : Integer) :
    cabolFiniteLowerBoundStartFromData (interval (bound lo 0) (bound hi 1)) = some (lo + 1) ∧
    cabolFiniteUpperBoundEndFromData (interval (bound lo 0) (bound hi 1)) = some hi :=
  ⟨rfl, rfl⟩

example (lo hi : Integer) :
    cabolFiniteLowerBoundStartFromData (interval (bound lo 1) (bound hi 0)) = some lo ∧
    cabolFiniteUpperBoundEndFromData (interval (bound lo 1) (bound hi 0)) = some (hi - 1) :=
  ⟨rfl, rfl⟩

-- Both endpoints land exactly on 10. A strict comparison must fail.
example :
    cabolFiniteLowerBoundStartFromData (interval (bound 9 0) (bound 11 0)) = some 10 ∧
    cabolFiniteUpperBoundEndFromData (interval (bound 9 0) (bound 11 0)) = some 10 :=
  ⟨rfl, rfl⟩

private def absent (x : Data) : Prop :=
  cabolFiniteLowerBoundStartFromData x = none ∧ cabolFiniteUpperBoundEndFromData x = none

example : absent (interval (bound 9 2) (bound 11 (-1))) := ⟨rfl, rfl⟩
example : absent (.Constr 0 [bound 9 1, bound 11 1, .I 0]) := ⟨rfl, rfl⟩
example : absent (interval (.Constr 0 [.Constr 0 [], .Constr 1 []])
    (.Constr 0 [.Constr 2 [], .Constr 0 []])) := ⟨rfl, rfl⟩
example : absent (interval (.Constr 0 [.Constr 1 [.I 9]])
    (.Constr 0 [.Constr 1 [.I 11], .Constr 0 [.I 0]])) := ⟨rfl, rfl⟩

end CabolBlaster.IntervalBounds

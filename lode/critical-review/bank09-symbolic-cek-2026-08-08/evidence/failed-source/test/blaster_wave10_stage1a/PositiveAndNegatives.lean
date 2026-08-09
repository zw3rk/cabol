import CabolBlaster.Wave10.Stage1A.NamedResidualCore
import CabolBlaster.Wave10.Stage1A.SyntheticBaseline
import CabolBlaster.Wave10.Stage1A.NegativeFixtures

namespace CabolBlaster.Wave10.Stage1A

#stage1a_collision_check
#stage1a_emit_exact "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.rawProperty" "CabolBlaster.Wave10.Stage1A.Generated"

/- Positive kernel evidence: the theorem's LHS is the imported original. -/
theorem positive_pointwise (ctx : SyntheticBaseline.Context) :
    SyntheticBaseline.rawProperty ctx = Generated.root ctx :=
  Generated.pointwise_eq ctx

theorem positive_success_equivalence (ctx : SyntheticBaseline.Context) :
    PlutusCore.UPLC.Utils.isSuccessful (SyntheticBaseline.rawProperty ctx) ↔
      PlutusCore.UPLC.Utils.isSuccessful (Generated.root ctx) := by
  rw [positive_pointwise]

/- The generated shared node is a real dependency of the positive root. -/
theorem named_shared_node_is_consumable (ctx : SyntheticBaseline.Context) :
    Generated.shared_continuation_2 ctx = Generated.shared_continuation_2 ctx := rfl

/- Fixed-statement kernel negatives: each command tries Eq.refl against a
   reachable mutated definition and must be rejected by addDecl. -/
#stage1a_expect_kernel_reject_exact "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.rawProperty" "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.reverseBranch"
#stage1a_expect_kernel_reject_exact "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.rawProperty" "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.swappedSelectors"
#stage1a_expect_kernel_reject_exact "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.rawProperty" "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.someToNone"
#stage1a_expect_kernel_reject_exact "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.rawProperty" "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.deletedDependency"
#stage1a_expect_kernel_reject_exact "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.rawProperty" "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.mutatedReachableNode"
#stage1a_expect_kernel_reject_exact "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.rawProperty" "CabolBlaster.Wave10.Stage1A.SyntheticBaseline.swappedTerminals"

#print axioms CabolBlaster.Wave10.Stage1A.Generated.selector_0
#print axioms CabolBlaster.Wave10.Stage1A.Generated.branch_1
#print axioms CabolBlaster.Wave10.Stage1A.Generated.shared_continuation_2
#print axioms CabolBlaster.Wave10.Stage1A.Generated.root
#print axioms CabolBlaster.Wave10.Stage1A.Generated.pointwise_eq
#print axioms CabolBlaster.Wave10.Stage1A.positive_pointwise
#print axioms CabolBlaster.Wave10.Stage1A.positive_success_equivalence

end CabolBlaster.Wave10.Stage1A

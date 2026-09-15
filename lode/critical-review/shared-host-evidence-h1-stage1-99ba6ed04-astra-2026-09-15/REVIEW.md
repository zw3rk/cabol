**Reject Stage 1 candidate `99ba6ed046324f3e598c5e3307323bbd62fb510c`.** Two correctness defects block the registered Dune contract. Five additional requirements remain unmet.

I reviewed the exact range `9b62e014758005b16a6bd4fc1dc8c59af9ac1e54..99ba6ed046324f3e598c5e3307323bbd62fb510c`, the active goal, frozen H1 design, and prior audit. All line references below refer to **99ba6ed04**, including where the owning worktree is now receiving corrections. I did not inspect those mutable corrections.

1. **P1 — The registered Dune negative fails structural validation before reaching the oracle.**

   [identities.py:26](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/identities.py:26) defines unit identity from `build_context_id`, `owning_stanza`, `compilation_group`, and `source_unit_name`. Both constructed units share the build context, `"library"` group, and `"A"` source-unit name; see [stage1.py:103](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/stage1.py:103) and `dune_oracle.py:59–62`.

   [mutations.py:49](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/mutations.py:49) changes A’s owning stanza to B’s. The recomputed A identity therefore equals the existing B identity. Both unit rows remain present. Their `DuneUnit` contexts also converge on the same identity. `strict_contract` rejects duplicate IDs at `schema.py:199–200`.

   This is an unavoidable identity collision, independent of the actual output bytes. A lightweight evaluation of the frozen identity implementation confirmed it. [test_support.py:50](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/test_support.py:50) constructs this negative during `session()` setup, so the full contract classes cannot reach their assertions.

   Correct the fixture/mutation representation while preserving the frozen identity semantics, selected physical subject, real alternate owner, and one-fact constraint. Add a regression proving both certificates decode before asserting the exact semantic rejection. Do not solve this by weakening duplicate-ID checks or allowing additional semantic changes.

2. **P1 — The Dune oracle accepts a compiled CMI as the implementation artifact.**

   [dune_oracle.py:89](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/dune_oracle.py:89) identifies a unit’s physical source solely through:

   ```python
   artifacts[unit["implementation_artifact"]]["origin"]["source_id"]
   ```

   Both `Physical` and `Compiled` artifacts contain `source_id`. Consequently, changing A’s `implementation_artifact` to A’s `output_artifact` still selects the same observed A source. The remaining oracle checks validate the output, stanza, names, and visibility, but never authenticate the implementation-artifact link.

   [authority_inventory.py:30](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/authority_inventory.py:30) only checks that the correct physical artifact exists. It does not require the unit to reference it. `implementation_artifact` is outside the unit identity recipe, so this substitution needs no ID changes and passes the schema.

   By inspection, this forged candidate reaches `Accepted`: it names the `.cmi` as its implementation artifact while leaving the real source artifact detached.

   Authenticate the implementation link against the independently expected physical source artifact, including its origin, root, mapped path, bytes, mode, and digest. Add the correct-link positive and the CMI-substitution negative.

3. **P2 — The selected reference’s environment is not compiler-observed.**

   [compiler_probe.ml:39](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/compiler_probe.ml:39) observes the selected Typedtree identifier’s name, target, token span, and declaration span. It does not inspect the expression environment.

   The certificate’s environment is constructed as the first two events at `stage1.py:58–59`; the frozen inventory records ordinals `[0, 1]` at `source_facts.json:886–900`. [source_oracle.py:223](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/source_oracle.py:223) separately compares parse and typed output against their frozen sections, but neither output authenticates that environment or the reviewed lookup trace.

   The target observation is useful and independent. It does not satisfy the frozen requirement to validate the selected environment. The controller confirmed there is no waiver.

   Extend the bounded probe to observe the relevant bindings at this exact occurrence, including their source origins and the absence of the current nonrecursive binding. Validate the reviewed environment and lookup event against that observation.

4. **P2 — The adapter receives mutation IDs and the expected diagnostic registry.**

   [checker_contract.py:58](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/checker_contract.py:58) passes the complete `Authority` to each checker. `Authority.config()` returns the complete manifest at `source_oracle.py:69–70`.

   That manifest includes `subjects[].mutation_id` and the entire mutation registry with semantic paths, dependent closures, and expected codes; see [fixtures.json:120](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/fixtures.json:120) and `fixtures.json:159–177`.

   The `Case.expected` object is no longer passed directly, which fixes the earlier direct answer leak. However, the frozen contract also explicitly forbids exposing mutation IDs and harness expectation metadata.

   Separate the harness registry from the checker-visible authority. Preserve the source/build facts and registered subject identity needed for verification, while keeping mutation registration and per-case expected results private to the harness. Add a boundary test for the checker-visible object.

5. **P2 — `"authority"` is an unauthorized rejection phase.**

   The frozen protocol permits `schema | selection | semantic`. [source_oracle.py:254](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/source_oracle.py:254), `source_oracle.py:260`, and [dune_oracle.py:75](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/dune_oracle.py:75) return `Rejected("authority", ...)`. The tampering tests explicitly require that fourth phase at `test_dune_contract.py:52,75`.

   This is a contract change, not merely a new diagnostic code. The controller confirmed it was not authorized.

   Keep preparation failures outside the checker protocol where appropriate, and classify candidate-time integrity failures within the approved phase vocabulary. Enforce the closed phase set and preserve exact code, subject, and fact checks.

6. **P2 — The internal aggregate timeout does not stop the suite.**

   [run.py:25](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/run.py:25) raises `TimeoutError` from a one-shot alarm while `unittest.TextTestRunner` runs. When that signal arrives during a test or fixture setup, `unittest` records the exception and continues with later tests. The alarm has already fired and is not rearmed.

   Thus the claimed internal 180-second aggregate bound can expire and still permit further compiler or Dune controls. The documented outer `timeout` remains useful, but does not make the internal claim true.

   Supervise the aggregate outside the test runner’s exception handling and terminate its remaining work on expiry. Add a lightweight timeout regression proving a later sentinel test cannot run after the aggregate deadline.

7. **P2 — Successful control commands and raw observations are not retained for review.**

   [source_oracle.py:199](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/source_oracle.py:199) captures command arguments, output, and status in memory. It prints them only indirectly on a control failure. The Dune rule and environment logs are written inside the temporary control workspace.

   [test_support.py:40](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/test_support.py:40) schedules that workspace for deletion at exit. `run.py:32–35` prints counts and suite status, without emitting the successful control invocations or preserving their raw evidence.

   The frozen driver requires exact commands/results and external logs. Add a controller-selected evidence destination and retain the command records and relevant raw observations there. Normal runs must still never rewrite expectations.

The candidate makes substantial progress over the prior scaffold. It has explicit active schema variants, typed foreign keys, recomputed IDs, pinned Git source identities, an independent compiler-libs probe, actual bounded Dune control commands, exact result equality, candidate-byte checks, and transport/adversarial tests. Its README also states the Stage 1 boundary clearly. I am **not** rejecting it for leaving the full source matrix, remaining Dune matrix, product-gap projection, or R3/R4 replacement to their documented later stages.

One smaller test-quality issue remains: `test_schema.py:30–31` does not isolate its named span checks. The “reversed span” uses a negative integer, and the out-of-bounds mutation retains a stale node ID. Earlier validation can reject both without exercising the intended span predicates. Recompute IDs where needed and assert the intended structural diagnostic.

Verification performed:

- `git diff --check 9b62e014758005b16a6bd4fc1dc8c59af9ac1e54..99ba6ed046324f3e598c5e3307323bbd62fb510c` — passed.
- Parsed all **17 changed Python files** with `ast.parse` and all **3 changed JSON files** from frozen Git objects — passed.
- Evaluated the frozen unit identity recipe with the shared ownership-key fields — confirmed the mutated A/B identity collision.
- No compiler, Dune, product, or full test gate ran. No repository files were changed.

After corrections, freeze a new SHA, run the bounded Stage 1 contract gate under the controller lease, retain its control evidence, and obtain focused independent re-review. This review grants no acceptance of mutable corrections, H1 completion, H2, or H3.

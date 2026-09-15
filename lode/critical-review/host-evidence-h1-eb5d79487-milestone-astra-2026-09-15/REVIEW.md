**REJECT — two P2 corrections are needed before accepting this milestone.**

Reviewed immutable range: `091d283b548eb2c42a6a796276246c7f6a7cbc6d..eb5d7948773c16b75d1ce53b7d28bd905e0c683a`, exactly **49 commits**.

1. **P2: The schema rejects a real source address introduced by this range.**
   [schema.py:136](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/schema.py:136) omits `univar` from the `Element` enum. [stage2_probe.ml:190](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/stage2_probe.ml:190) emits that edge for `locally_abstract_univars`.

   A bounded probe against checked-in `binding_constraints.ml` observed:

   ```text
   owner: structure/4/binding/0
   field: constraint/univar/0/name
   namespace: type
   name: a
   span: [140,141,false]
   ```

   Passing this field through `edges(source_edges(field))` raises `INVALID_ENUM`. An honest certificate therefore cannot represent this existing source occurrence. Add the exact edge and paired tests that preserve its actual owner and reject an invented owner. The existing coercion test checks only the preceding bindings.

2. **P2: The origin control accepts a compiler copy relabelled as another source entry.**
   [compiler_environments.py:40](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/compiler_environments.py:40) permits repeated `Source` associations. The final comparison checks only their projected compiler observations, which discard the origin kind.

   With fresh observations of `pattern_additions.ml`, this single change passed:

   ```python
   facts["environments"]["local_annotation"][7] = {
       "kind": "Source",
       "binding": "existential_a",
   }
   ```

   Observed result:

   ```text
   honest positions 6..7: ['Source', 'CompilerCopy']
   relabelled positions 6..7 accepted: ['Source', 'Source']
   ```

   Require repeated appearances of the same source occurrence to retain an explicit copy association, with positive and negative controls. **This is a witness-validation gap, not a demonstrated candidate-controlled bypass.** The currently pinned witness correctly says `CompilerCopy`.

The reviewed implementation otherwise maintains important boundaries: source/module and compiled-unit identities remain separate; CMI locations are not fabricated from installed `.mli` offsets; repeated typed observations require complete equality; compiler associations use `Ident.same`; and the candidate checker is independent of certificate construction. The 59 registered decisions remain explicitly partial. Remaining patterns, views, applications, absence certificates, and product integration are not qualified by this review.

Verification from `test/family/host_evidence/h1_contract`:

- `python3 -B -m unittest -v test_typed_associations test_compiler_environments test_source_schema test_stage2_authority` — **16 passed**, 4.673 seconds; executed through `subprocess.run(..., timeout=45)`.
- `python3 -B -m unittest -v test_source_semantics` — **7 passed**, 4.306 seconds; same 45-second outer bound.
- Both focused probes above used temporary directories and existing compiler helpers with 10-second subprocess limits.
- `git diff --check 091d283b548eb2c42a6a796276246c7f6a7cbc6d..eb5d7948773c16b75d1ce53b7d28bd905e0c683a -- test/family/host_evidence/h1_contract` — exit **0**.
- Final `git status --short` — empty.
- Final `git rev-parse HEAD` — `eb5d7948773c16b75d1ce53b7d28bd905e0c683a`.

No repository edits, commits, Dune/full/heavy gates, or Stage 2 advancement. After correction, rerun the focused affected tests and obtain focused re-review.

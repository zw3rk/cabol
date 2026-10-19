verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Author: muse. Reviewed **08b8589b277fac80470f2b057a117c9ea257eb56**, base **7570a55c1**. Review date: 2026-10-19. Scope: release-quality semantics review of the shared PV11 Case/DropList change, including default output from all five compilers. The author's later integration work is outside this verdict.

The production corpus and added malformed-input probes preserve behavior. Two reproducible defects remain in the new optimizer guards and Boolean case evaluation. Neither appeared in the fresh corpus runs; both violate the requested semantics at the reviewed shared interfaces.

**F1 — P2, required: builtin-force guards permit failure-to-success rewrites.**

Locations: `src/uplc/optimize.ml:1006`, `src/uplc/optimize.ml:990`, `src/uplc/optimize.ml:1090`.

`is_safe_case_branch` accepts `Force (Builtin _)` without checking whether that builtin is polymorphic. Forcing `addInteger` fails in pluc. Strict `ifThenElse` evaluates that branch argument even when it is unchosen; the new case skips it and succeeds. This also reproduces through the complete `optimize_at_level O3` pipeline, with a nonconstant condition:

```text
(program 1.1.0
  (lam n
    [(force (builtin ifThenElse))
      [(builtin equalsInteger) n (con integer 1)]
      (force (builtin addInteger))
      (con unit ())]))
```

Apply `(con integer 0)`. Before: exit 6, `Type mismatch: Cannot force non-polymorphic builtin`. After O3: exit 0, unit, CPU 212433 / memory 1101.

Separately, both head recognizers accept a bare, unforced polymorphic builtin. A bare `ifThenElse` rejects for its missing type instantiation; rewriting it produces a successful case. Three bare `tailList` calls reject for missing instantiation; rewriting inserts correctly forced `dropList` and `tailList`, and succeeds on a four-element list. These are actual before/after pluc evaluations of ASTs emitted by the reviewed exported passes, not reconstructed expected outputs.

Required change: accept a forced-builtin branch only when the force can legally instantiate it (for a single force, builtin force count at least one); require the correctly once-forced heads for `ifThenElse` and `tailList`; preserve wrapper handling. Add pluc-backed negative regressions for the monomorphic force, missing forces, and mixed valid/invalid tail heads, including a full O3 check. Keep the existing unsafe Error/application/force-of-delay exclusions. The existing reference evaluator treats forces permissively (`src/backend/eval_reference.ml:1080`), so reference-only tests will miss the monomorphic-force counterexample.

Impact boundary: generated frontend shapes inspected here use correctly instantiated builtins. I found no public source program that emits these malformed instantiations. This finding concerns the unconditional soundness claimed by the new exported rewrite helpers and their guards, not an observed transaction-verdict flip in the five-language corpus.

Evidence: [optimizer-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes/optimizer-probes.json), [optimizer_probes.ml](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes/optimizer_probes.ml), [eval_optimizer.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes/eval_optimizer.py).

**F2 — P2, required: the Boolean Case evaluator rejects a valid one-branch False case.**

Location: `src/backend/eval_reference.ml:1095` (also affects `eval_cost.ml`, which uses the same observed evaluator).

The exact-two-branches match differs from the designated pluc. This program succeeds in pluc:

```text
(program 1.1.0
  (lam ignored (case (con bool False) (con integer 10))))
```

With argument `(con data (I 0))`, pluc returns integer 10, CPU 96100 / memory 700. The reference/cost tracer instead reports `check:case: Bool scrutinee needs exactly 2 branches, got 1`, with only CPU 80100 / memory 600 worth of steps. Both tools reject True with one branch, either Bool with zero branches, and either Bool with three branches.

Required change: match pluc's Boolean cardinality/index rules: False accepts one or two branches and chooses index 0; True needs two and chooses index 1; zero or more than two fail. Add value-level and cost cross-check regressions for both Bool values at branch counts 0, 1, 2, and 3. Generated O3 cases always have two branches, so the matrix pass does not cover this defect.

Evidence: [primitives.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes/primitives.json), [primitive-cost-comparison.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes/primitive-cost-comparison.json), [primitive_probes.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes/primitive_probes.py).

**F3 — P3, optional documentation corrections.**

`src/backend/eval_reference.ml:544` says a non-positive drop count yields `[]`; the implementation and pluc correctly return the unchanged list. `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md:630` still lists evaluator acceptance of Case/DropList as unchecked, despite the new decision and evidence. Correct these statements. The PV11 requirement itself is recorded correctly at `USAGE.md:85` and `PLAN.md:616`; these nits do not drive REVISE.

The required change list is F1 and F2, including their regressions. F3 is optional prose cleanup. No golden movement is requested to conceal these counterexamples.

**Probe tables**

Evidence root: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes`. All external-oracle evaluation used **`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`**, version 0.2.0. [provenance.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes/provenance.json) records compiler/tracer/evaluator hashes. The controller's eight installed binaries and cost tracer were present before execution. I ran no dune, lake, build, commit, push, or deployment.

Baseline built tree: `baseline-r4-wt`, HEAD `587fdcaeb51afdd9d73022945aa548d89d0fb5fb`. `git diff --stat 7570a55c1 587fdcaeb -- src` is empty. Baseline output also independently matched the base pins in the sampled re-pin checks.

| Independent check | Coverage | Result | Evidence under probe root |
|---|---:|---|---|
| Fresh measure.py vs baseline-r4 | 201 rows | 0 status/verdict/rejection-kind/error differences | measure.json, measure-compare.json |
| Fresh measure.py vs author's final-r1 | 201 rows | Same metrics, sizes, UPLC hashes and outcomes | measure-compare.json |
| Fresh guard.py matrix vs baseline and final-r1 | 71 cases, 8,963 cells | 0 verdict or rejection-kind differences; same coverage and context hashes | matrix.json, matrix-compare.json |
| Five locked FC01 matrices | 118 cells per language | All equal to CABOL, including rejection kinds | matrix-locked-equal.json |
| Additional malformed-input probes | 13 changed programs, 924 inputs | 0 differences; no experiment errors | negative-summary.json, negative-*.json |
| Tracer vs fresh pluc | 84 accepting manifest rows | 84/84 exact CPU and memory, unit outcome | traces.json |
| Successful supported primitive traces | 19 | 19/19 exact CPU and memory | primitive-cost-comparison.json |
| Direct reference values | 9 drop counts + 2 Bool cases | 11/11 correct values | reference-values.json, reference-case-values.json |
| O0/O1/O2 compatibility | 5 languages × 3 levels | 15/15 UPLC and map pairs equal to baseline; no Case/DropList | levels.json |
| Focused Python cost-model suite | 31 tests | PASS | costmodel-tests.log |
| Re-pin samples | 10 pin-bearing files | Base/current pins reproduced; disabling both rewrites restores base | repin-cli/results.json, vault-pins-check.json |

The 201 measure rows comprise 84 accepts, 112 rejects, and five recorded exclusions. Exclusions remain exclusions; they are not proof of acceptance or rejection. The 8,963 guard cells cover 66 executable cases plus five excluded cases.

| Language | Guard cases (including exclusions) | Cells | Differences from baseline |
|---|---:|---:|---:|
| AdaBasic | 15 | 1,712 | 0 |
| CABOL | 10 | 1,304 | 0 |
| CardaLog | 17 | 1,988 | 0 |
| Karda | 15 | 2,033 | 0 |
| PasCard | 14 | 1,926 | 0 |

Fresh aggregate metrics below sum available row metrics. Rejected rows without reported cost contribute no CPU/memory/fee. Fee is the harness's pinned model score, in lovelace, not a measured submitted-transaction fee.

| Language | CPU before → after | Memory before → after | Fee score before → after |
|---|---:|---:|---:|
| adabasic | 349,970,361 → 279,037,831 | 1,114,099 → 927,651 | 644,664.38 → 572,340.09 |
| cabol | 366,236,581 → 282,126,126 | 1,185,607 → 952,539 | 572,699.18 → 494,754.79 |
| cardalog | 351,907,080 → 276,828,803 | 1,138,527 → 935,715 | 631,913.51 → 557,730.11 |
| karda | 399,215,747 → 301,087,683 | 1,246,501 → 993,523 | 755,602.56 → 638,230.70 |
| pascard | 312,509,898 → 245,893,238 | 1,000,513 → 821,686 | 578,693.56 → 510,904.18 |

Added variants include malformed outer context shape, datum tag/arity/kind and field kinds, redeemer kind/unknown tag, malformed TxInfo, combined datum+TxInfo and datum+redeemer faults, and early rejection combined with malformed signer/range/output fields. Some fields are unused by some contracts, so an unchanged acceptance is a valid equality result; no blanket rejection expectation was invented.

| Changed program | Additional inputs | Differences |
|---|---:|---:|
| fc01-adabasic-port | 88 | 0 |
| fc01-cabol-ref | 48 | 0 |
| fc01-cardalog-port | 88 | 0 |
| fc01-karda-port | 88 | 0 |
| fc01-pascard-port | 88 | 0 |
| fc05-adabasic-port | 108 | 0 |
| fc05-cabol-ref | 88 | 0 |
| fc05-karda-port | 108 | 0 |
| locked-fc01-adabasic | 44 | 0 |
| locked-fc01-cabol | 44 | 0 |
| locked-fc01-cardalog | 44 | 0 |
| locked-fc01-karda | 44 | 0 |
| locked-fc01-pascard | 44 | 0 |

Primitive cases use a lambda plus one ignored Data argument so the same artifact runs through the tracer CLI and pluc. Reported CPU/memory include that wrapper; the raw Case-only totals in the author's unit vectors exclude it.

| Primitive probe | pluc | Reference/tracer | Outcome |
|---|---|---|---|
| False / True, two branches 10 / 20 | 10 / 20; 96100 / 700 | Same values by branch selection; exact costs | PASS |
| Unchosen error branch | Chosen value; 96100 / 700 | Same success; exact costs | PASS |
| Outer force of chosen delay | 10; 128100 / 900 | Same success; exact costs | PASS |
| False, one branch | 10; 96100 / 700 | Failure; 80100 / 600 traced | **F2** |
| True, one branch; either Bool with 0 or 3 branches | Failure | Failure | PASS |
| Non-Bool scrutinee | Data/unit and out-of-range integer fail; integer 0 can select index 0 in pluc | Explicit non-Bool failure | Intentional Bool-only reference scope |
| dropList counts −10^12, −3, 0 | Input list unchanged | Same values; exact successful costs | PASS |
| dropList counts 1, 2, 3, 4, 5, 10^12 on length 4 | Appropriate suffix, then [] | Same values; exact successful costs | PASS |
| dropList wrong count/list types | Type failure | Explicit failure | PASS; pluc emits no success cost to compare |
| Four correctly forced tails vs tail(dropList 3), lengths 0–3 | Both fail on empty tail | Both fail | PASS |
| Same pair, lengths 4–6 | Same suffix values | Both succeed; each artifact's trace matches its own pluc cost | PASS |
| Same pair on Integer/Data arguments | Both type-fail | Both fail explicitly | PASS |
| Forced monomorphic branch, direct rewrite and full O3 | Failure → unit success | See F1 | **F1** |
| Unforced ifThenElse, direct rewrite and full O3 | Failure → unit success | See F1 | **F1** |
| Three unforced tails, direct rewrite | Failure → list success | See F1 | **F1** |
| Error, divergent application, force(delay error), partial/overapplied Bool builtin, unknown condition | Not rewritten by direct case pass | Byte-identical controls | PASS (divergent control was inspected, not run unbounded) |

The deliberate non-Bool reference limitation is allowed by the implementation order; it is not reported as a request to implement integer/data Case. The integer-0 probe also demonstrates why the known-Bool rewrite guard is necessary. Across all 21 successful pluc primitive probes, the two non-exact traces are F2 and this deliberately unsupported integer case; the other 19 are exact.

The dropList cost probe isolates `116711 + 1957 * abs(n)` after subtracting CEK and unListData costs. At ±10^12, the wrapped probe totals CPU **1957000000318744**, memory **1236**, exactly in both tools. Cost scales with integer value, not limb size or list length. Negative counts preserve the list despite being charged by magnitude.

**Re-pin sample details**

The nine CLI artifacts below were freshly compiled with baseline, candidate, and candidate with `CABOL_DEBUG_UPLC_DISABLE=pv11case,pv11drop`: 18 serialized CLI invocations, 66 checks, zero failures. Baseline/current UPLC matched their corresponding git pins byte-for-byte. Maps matched after normalizing only their output `file` field; published file fields were separately checked. Disabling both rewrites restored baseline UPLC/maps. Sources were unchanged from base.

| Pin-bearing file(s) | Category | Result |
|---|---|---|
| examples/aiken/hello_world.uplc and .uplc.map | Published example + map (2) | PASS |
| examples/complex/amm_pool.uplc and .uplc.map | Published example + map (2) | PASS |
| examples/plutarch/stake_validator.uplc and .uplc.map | Published example + map (2) | PASS |
| test/golden/array_assign_dynamic_test.uplc | Corpus UPLC (1) | PASS |
| test/golden/builtin_extras_test.uplc | Corpus UPLC (1) | PASS |
| test/golden/bls_pairing_smoke.uplc | Corpus UPLC (1) | PASS |
| test/pascard/test_recovery_vault_v2.ml | Fingerprint, sizes, Flat/hash, Claim/Cancel cost pins (tenth file) | PASS |

For the tenth file I invoked the authentic `Canonical_v2.compile_source` API using the built libraries in the OCaml interpreter, with the test's exact source, source filename and output filename. This loads existing artifacts; it does not build them. The baseline/current observations matched each corresponding test pin, and disabling both rewrites restored every baseline field and the full pretty/compact/map bytes. Generated maps validated through `Source_map_v3.validate_generated_text`.

| Vault pin | Base | Candidate | Candidate with rewrites disabled |
|---|---|---|---|
| Fingerprint | 53b17934b37f1f26cacfdf8707532795 | 5ea02c2777d6238a815e11fe1ce7454b | Same as base |
| Pretty / compact / map bytes | 62372 / 47108 / 17767 | 56931 / 46261 / 17132 | Same as base |
| Flat bytes | 1241 | 1127 | 1241 |
| Flat SHA-256 | 716a1f8eb1410391677e73e8a337472feac74d1ef998383e47ba67cb12d371b1 | 7d820fc751f6833d240d26034a79afb0e1692f26e3ef46ac03773466823d0118 | Same as base |
| Claim CPU / memory | 26364937 / 88709 | 20984025 / 73933 | Same as base |
| Cancel CPU / memory | 9624015 / 30752 | 7324181 / 24798 | Same as base |

No sampled pin hides another behavior change. This is a ten-file sample, not an independent regeneration of all 698 changed files.

**What I checked**

- Read the author's order/report and the complete `git diff 7570a55c1 08b8589b2 -- src scripts`, plus changed test expectations relevant to pins and source maps. Performed the review against the frozen commit, not the moving integration branch.
- For branch safety: Delay and Lambda suspend their bodies; Constant/Builtin are values; Var is safe in the compiler's closed, call-by-value binding discipline. Applications, Error and force-of-delay are correctly excluded. The forced-builtin exception needs F1. Case branch order is False then True, and an enclosing force remains around the selected result.
- Checked all 16 Bool-returning builtin names: the three Integer comparisons; three ByteString comparisons; equalsString; equalsData; nullList; readBit (`TestBitByteString`); three signature verifiers; G1/G2 equality; BLS finalVerify. Their successful results are Bool. Signature verifier arity is 3, nullList is 1, the rest 2. Exact application-spine length excludes partial and overapplication. TLocated is stripped at spine/head inspection while argument wrappers remain. Unknown variables/non-Bool constants are not accepted as known-Bool conditions.
- For correctly forced tail chains, the algebra holds for every length: if length m ≥ k, drop(k−1) followed by tail returns suffix k; if m < k, the final tail sees [] and fails. The input is evaluated once; non-list values remain failures. k < 3 is not shaped. The direct head recognition still needs F1.
- Confirmed both passes run only in O3 after the fixpoint and before CSE/dead-binding cleanup/forced-builtin sharing (`src/uplc/optimize.ml:1179`). Eta, float, beta, and force/delay simplification run before these rewrites, not later. CSE's new Case spine traverses only the scrutinee (`src/uplc/cse.ml:238`); branch bodies are not treated as unconditionally evaluated. Dead-binding/name/free-variable walks and forced-builtin collection/replacement recurse through Case. I found no additional generated-path eager-branch defect in these passes. This does not claim a new proof of the pre-existing totality analysis on arbitrary ill-typed ASTs.
- Enumerated all production UPLC consumers under src. Case recurses through alpha freshening, substitution/application of params, qualified source maps, optimizer analyses/transforms, validators, CSE free variables/normalization/weight/replacement, and evaluation. CSE structural comparison includes scrutinee, branch order and branch count (`src/uplc/cse.ml:83`). list_helpers constructs terms and has no missing term traversal. DropList is registered in printers/parser, arity 2, force count 1, and builtin-domain table.
- Source-map printing has a dedicated Case span and emits/tracks every delimiter, separator and child (`src/uplc/span_final_complete.ml:449`). New nodes retain enclosing TLocated provenance; structural spans inherit descendant/ancestor locations through the existing propagation policy (`:513`). A bare structural Case is not required to carry its own TLocated wrapper to have a valid emitted map. Fresh sampled maps and their base-restoration checks found no position mismatch; the three vault maps also passed the production V3 decoder.
- Checked the new reference Case dispatch and dropList loop, the observer's case step, `eval_cost` step inventory, textual parsing, `cekCase` mapping, and integer-value dropList pricing. Successful supported trace totals match the designated evaluator; F2 is the remaining Boolean dispatch discrepancy. Direct list-value assertions cover negative, zero, huge and overlong drops.
- USAGE records PV11, default O3, rewrite placement, branch order, preserved outer force, retained failing tail and unchanged lower levels. PLAN records the user's 2026-10-19 target ruling. Fork activation history is taken from the supplied user decision; this local evaluator review did not independently audit chain activation.

The read-only AST inventory and nine CLI re-pin checks were assisted by an inherited-model sub-agent. I inspected its evidence and performed the optimizer, evaluator, full measure/matrix, malformed-input, lower-level compatibility, reference-value, and vault-pin checks in the primary review. No separately requested reviewer identity was substituted.

Relevant executed commands (paths are factored below for readability; JSON evidence preserves compiler argv):

```sh
ROOT=/Users/angerman/Projects/zw3rk/cabol-pv11-review
PROBES=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes
BASE=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/cost-run/baseline-r4
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc

direnv exec "$ROOT" python3 -B scripts/cost/measure.py \
  --bindir "$ROOT/_build/install/default/bin" --pluc "$PLUC" \
  --out "$PROBES/measure.json" --work "$PROBES/measure.work" \
  --parameters "$BASE/parameters.json"
# exit 0; 201 rows; measure.log

direnv exec "$ROOT" python3 -B scripts/cost/guard.py matrix \
  --bindir "$ROOT/_build/install/default/bin" --pluc "$PLUC" \
  --out "$PROBES/matrix.json" --work "$PROBES/matrix.work" \
  --parameters "$BASE/parameters.json"
# exit 0; 71 cases / 8963 cells; matrix.log

direnv exec "$ROOT" python3 -B "$PROBES/review_values.py" compare
direnv exec "$ROOT" python3 -B "$PROBES/review_values.py" negative
direnv exec "$ROOT" python3 -B "$PROBES/review_values.py" traces
direnv exec "$ROOT" python3 -B "$PROBES/primitive_probes.py"
direnv exec "$ROOT" python3 -B "$PROBES/run_ocaml.py" "$ROOT" "$PROBES/optimizer_probes.ml"
direnv exec "$ROOT" python3 -B "$PROBES/eval_optimizer.py"
direnv exec "$ROOT" python3 -B "$PROBES/run_ocaml.py" "$ROOT" "$PROBES/reference_values.ml"
direnv exec "$ROOT" python3 -B "$PROBES/levels.py"
direnv exec "$ROOT" python3 -B -m unittest discover -s scripts/test/cost -p test_costmodel.py
# all completed with exit 0; F1/F2 outcomes are recorded observations, not hidden by exit status
```

The initial probe setup failures (wrong Data spelling, old list-constant printer/parser dialect, findlib search paths, and selection of manifest cases without the assumed datum shape) were corrected in the probe harness. Final evidence files come from successful reruns; setup failures were not counted as semantic results. The divergent negative control was never run without a bound. Failing pluc evaluations do not print complete cost lines, so no cost-equality claim is made for failure paths.

I did not independently rerun the author's full OCaml suites or build/re-pin the entire tree: builds were prohibited, and this controller build supplied installed compilers/tracer rather than test executables. The reported broad author suites remain supporting author evidence. Only this dossier and the requested probe files were intentionally written; no source fixes or commits were made.

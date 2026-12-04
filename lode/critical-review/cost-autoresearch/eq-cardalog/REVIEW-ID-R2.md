verdict: REVISE
# CardaLog identical-matrix lane — narrow second review
reviewer: gpt-6.1-sol (codex CLI; second round, narrow); author: grok-4.7

## scope

Findings 1 and 2 are closed. The measured fixture sharing and the reported cost reproduce, but finding 3 remains open: `share_record_alternatives` changes a well-typed program's verdict and refuses a previously valid literal-output call. The corrected register describes the compiler's boundary laws; its historical matrix and evaluator statements need the provenance qualifications below when the pin moves. The known fixed-evaluator closure difference is **not a finding**.

Reviewed exactly `git diff ec6035dd0..HEAD` on `family/eq-cardalog`, HEAD `ccf0deb2eca54ce6211017b6eb0b6300866f0623`: `7a0953482`, `7cb87c023`, and `ccf0deb2e`. Read the first dossier, the author's report, the rewritten register proposal, and the affected lowering/checking code. The diff changes two CardaLog lowerer files, adds boundary fixtures, and adds seven fixture tests. It changes no library text, locked fixture, other frontend, or shared backend. No accepted semantic point was reopened. Outside the 118 fixture rows, ruling 9 governs CardaLog's own registered law.

Paths used in the commands and evidence references below:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-eq-cardalog
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/cardalog-id2-probes"
N="$R/_build/install/default/bin/cardalog"
O="$T/eq/cardalog/id2/bin-id1/cardalog"
B="$T/eq/cardalog/id/bin/cardalog"
E="$T/pluc-probe/pluc-head/bin/pluc"
EP=/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc
```

`O` is the reviewed-state compiler, not the earlier lane round-1 compiler `B`. PasCard is `T/bin3/pascard`. Both evaluators print `pluc version 0.2.0`, so version alone does not identify the implementation. SHA256s, independently measured in `P/provenance.json`:

| Artifact | SHA256 |
|---|---|
| Final CardaLog `N` | `609f348638cc1595efe12e6585706a78f3362b130b517babc309249adba033a4` |
| Reviewed CardaLog `O` | `06f6f139e2ce8c8dc05a3875b11daa4a0a38914fb3b4afbad1b2ad26c578f16a` |
| Lane round-1 CardaLog `B` | `125639062169317d0c8fc538f29e5e2f5b9ca2f3f347a5dc8efd0663340d9699` |
| Fixed evaluator `E` | `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8` |
| Historical pinned evaluator `EP` | `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f` |

All authoritative constructor-tag-2 and tag-7-or-higher value results below use **fixed `E`**. Requested historical pinned comparisons are identified separately. Probes and logs are in `P`; this dossier is the only worktree modification. No build, Dune, Lake, commit, push, or compiler edit was performed. No other reviewer was substituted or delegated.

## finding 1 — closed

Ran `python3 -u "$P/replay.py"`, using the final public compile route and fixed `E`; output is `P/replay.log`, raw compile/evaluation evidence is `P/replay-results.json`.

Replayed all six full ownership programs: one foreign integer scalar named `tx_info`, `tx_out_ref`, or `validity_range`, before and after the standard imports. Each compiles and accepts both the fixture positive and a positive with a 32-byte reference and finite half-open validity range. Each still rejects an integer spent reference, an integer transaction, and the early bound with **reject/check**.

The first-round named-unused controls and the six new repository controls for unused context, transaction, and reference all accept their well-formed positive. Matched `spending_script` still rejects an integer reference. A transaction left bound stays opaque, and a whole context left bound accepts even `I 9`, as the registered exception requires; these are not malformed-boundary test failures.

`borrowed_field_before.clog` and `borrowed_field_after.clog` still refuse a scalar borrowed from exactly two schemas, with located `CLOG-E3103` naming `review_datum`, `payment_key_hash`, `scalar_collision`, and `cardano_plutus_v3`. The repository's three-provider `unresolved_scalar.clog` also refuses with its located ownership diagnostic.

Tried three new ownership variants, all accepting with fixed `E`: a foreign `interval_bound` scalar while the nested range binds its lower/upper records, a foreign `vesting_datum` scalar while an owning wrapper binds its datum record, and a foreign `maybe` scalar while the spending head binds its Maybe datum. Sources and schema files are in `P/ownership-new`. No fourth variant or transitive re-export capability was assumed; `locked_schema.ml:877` loads the importing program's direct schema list.

The repair preserves an explicit structural resolution through `field_boundary` and `lower_pattern`, and `scalar_from_type` respects a record declaration before a foreign scalar. The global scalar fallback no longer undoes the owner record.

## finding 2 — closed

The first-round `fixed_short_literal` and `integer_string_literal` programs compile with `O` and refuse with `N`. The final diagnostics are located `CLOG-E3103`:

```text
fixed_short_literal.clog:6:61-6:64: cannot lower: this literal is 1 bytes and the field scalar is bytes(5)
integer_string_literal.clog:6:64-6:69: cannot lower: this literal is bytes and the field scalar is integer
```

`fixed_valid_literal` and `fixed_named` compile with both compilers, accept `short`, and reject a one-byte payload or a bytes value at the integer field. `fixed_both_literal` accepts `("short", 0)` and rejects the wrong integer or its wrong Data kind. With fixed `E`, the 56-hex string key convention and `pkh('…')` both accept the matching 28-byte key and reject a different or short key. The incompatible `"short"` payment-key-hash literal retains its existing located refusal. Evidence: `P/replay-results.json`, `P/literal-key`.

Compiled **every one of the 188 `.clog` sources under `examples/` and `test/family/`** with `O` and `N` via `compile FILE -o OUTPUT`. All exit codes agree: 78 succeed, 110 refuse on both. This is compile compatibility, not a claim that all 188 programs are executable. Exactly three successful outputs change their UPLC text:

- `test/family/locked_fc01/family_vesting_claim.clog`
- `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.clog`
- `examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.clog`

Command: `python3 -u "$P/compile_sweep.py"`; exit 0, evidence `P/compile-sweep.log` and `P/compile-sweep/summary.json`. Its compile loop invokes the supplied built binaries directly, without a build. The additional valid call that newly refuses is described under finding 3; it is not an intended incompatible-scalar refusal.

## finding 3 — counts and cost reproduced; soundness remains open

Ran `python3 -u "$P/trace_preserve.py"`. Trace instrumentation wraps builtin sites in **scratch UPLC only**; costs below use uninstrumented products. All six trace runs return unit under fixed `E`.

| Compiler / path | Executed `unConstrData` | `unListData` | `headList` / `tailList` |
|---|---:|---:|---:|
| Reviewed, closed, one signer | 15 | 1 | 53 / 53 |
| Reviewed, opened, one signer | 11 | 1 | 48 / 48 |
| Final, closed, one signer | 10 | 1 | 32 / 32 |
| Final, opened, one signer | 10 | 1 | 32 / 32 |
| Final, closed, three signers | 10 | 1 | 34 / 34 |

The reviewed opened path was **11**, not 15. Final has ten static constructor unwrap sites and executes each once on both closure paths. In particular, the repeated transaction unwrap and the repeated closed interval/bound/finite prefix are gone. With three signers, the list element byte/width sites execute three times; constructor sites still execute once. Evidence: `P/profiles.json`, `P/profile-*.log`, and uninstrumented `cost-*-work/*.uplc`.

Ran `python3 -u "$P/matrix_cost.py"`, which records exact `guard.py`/`measure.py` argv, exit codes, and diagnostics in `P/*-run.json`. The measure calls use `--case locked-fc01-cardalog`, adding `--case locked-fc01-pascard` for reference runs, with separate `--work` and `--out` paths and explicit `--pluc`. Each exits 0. Protocol parameters SHA256: `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

| Compiler / evaluator / accepting fixture | CPU | Memory | Witness bytes | Fee, lovelace |
|---|---:|---:|---:|---:|
| Reviewed CardaLog / pinned `EP` | 83,057,678 | 328,285 | 2,968 | 155,522.5030838 |
| Final CardaLog / pinned `EP` | 55,834,878 | 222,620 | 2,041 | 106,674.8687038 |
| PasCard / pinned `EP` | 55,800,042 | 222,339 | 2,033 | 106,304.1433282 |
| Final CardaLog / fixed `E` | 55,834,283 | 222,620 | 2,041 | 106,674.8258043 |
| PasCard / fixed `E` | 55,799,447 | 222,339 | 2,033 | 106,304.1004287 |

The author's pinned cost is reproduced exactly. Under the same pinned evaluator, final saves 27,222,800 CPU, 105,665 memory, 927 witness bytes, and 48,847.63438 lovelace against the reviewed compiler. Fixed-evaluator costs are separately labeled, not mixed into that comparison.

### Six adversarial programs

Ran `python3 -u "$P/adversarial.py"`; sources are the six files in `P/adversarial`, results are `P/adversarial-results.json` and `P/adversarial.log`. All value results in this table use fixed `E`, including tags 2 and 7. Setup type/parser errors were corrected before the final runs and are not runtime evidence.

| Program | Probe | Reviewed versus final |
|---|---|---|
| `literal_endpoint` | `tx_validity_start(Tx, 1000)`; closed/open threshold, malformed bound, unknown tag | Reviewed compiles and gives the expected six verdicts; final refuses to compile. |
| `bindings` | Equal-looking prefixes with different repeated-variable/output substitutions | Both compile; two well-typed opened positives change **accept → reject/check**. Other 11 rows agree. |
| `prefix_failure` | Repeated head formal gives a false equality prefix in one alternative only | All 13 verdict/kind pairs agree, including malformed inputs. |
| `shadow_values` | Same local source names in separate calls over two different records; opposite/equal results and malformed first/second record | All 16 pairs agree. |
| `different_shapes` | Same incoming variable matched first as a one-field tag-0 record, then a two-field tag-1 record | All 15 pairs agree; incompatible shape conjunction rejects/check. |
| `backtracking` | Shared endpoint alternatives inside relational signer search; three candidates, failed continuation, empty/short/malformed list | All 18 pairs agree. |

Thus five programs supply 75 paired contexts: **two changed verdicts, 73 equal verdict/kind pairs**, and the sixth supplies a compile regression. Neither regression is an ownership or incompatible-literal exception. A second run with a finite upper bound checks the applicable rows under both pinned `EP` and fixed `E`: the same two `bindings` rows differ under both. Evidence: `P/adversarial-both-results.json`. No result relies on the pinned evaluator's constructor classification defect.

The variable decomposition cache itself uses the generated CPS variable, index, and arity (`locked_lower_common.ml:570`), only in Bool mode, within the success continuation, with `Fun.protect` removing it before siblings. Freshened generated variables distinguish the same source spelling. No wrong-value or wrong-shape reuse was observed in those controls. The demonstrated defect is **alternative prefix sharing**, not the cache key.

First reproducer, with the standard library only:

```prolog
:- module(literal_endpoint, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(Tx, _, spending_script(_, _))) :-
    tx_validity_start(Tx, 1000).
```

`O` compiles exit 0; under fixed `E` it accepts closed lower 1000 and opened lower 999, and rejects closed 999, opened 1000, an integer bound, and closure tag 7. `N` refuses exit 1:

```text
CLOG-E3103: cardano_plutus_v3.clog (embedded):297:5-297:21: cannot lower: `_llh_207` is not bound before this goal
```

Second reproducer's decisive clauses (full imports/declarations in `P/adversarial/bindings.clog` and `attack_schema.clog`):

```prolog
% Schema: attack_datum(attack_box), box(integer, integer, closure).
% pick/2: attack_box in, integer out, semidet.
pick(box(X, X, closed), X).
pick(box(_A, B, opened), B).
go(script_context(_, _, spending_script(_, just(attack_datum(Box))))) :-
    pick(Box, 5).
```

Start with `vesting_context()` and replace its inline datum by:

```text
Constr 0 [Constr 0 [I 1, I 5, Constr 0 []]]
```

This is `attack_datum(box(1, 5, opened))`, with valid integer fields and the declared opened closure. Both compilers compile exit 0. Reviewed accepts unit; final rejects with the explicit error term. Replacing `I 1` with `I 4` gives the second identical regression. Exact complete applied contexts and raw evaluator outcomes are retained in the JSON, not reconstructed from source matches.

**Cause:** `walk_shape` treats all pairs of variable patterns as equal at `locked_lower.ml:235`. `shared_fork` examines the original clauses before `inline_prefix` substitutions. The lowerer then rewrites each pattern at `:484`, but never revalidates their common constraints. It builds the shared pattern solely from `first_pattern` at `:499` and `:527`. In `bindings`, output actual `5` changes both occurrences of the closed clause's `X` into literal 5; the opened clause's `_A` remains a variable. The shared pattern applies the closed clause's first-field literal 5 to the opened alternative. In `literal_endpoint`, the first pattern's finite value becomes literal 1000, so its variable-site collection omits the opened clause's variable needed by `int_add`.

## results preserved under both evaluators

Fresh `guard.py matrix` runs, via `matrix_cost.py`, reproduce the requested fixture comparison. Both matrices have identical names and context digests:

| Evaluator | CardaLog | PasCard | Differing rows |
|---|---|---|---:|
| Historical pinned `EP` | 48 accept / 70 reject/check | 48 accept / 70 reject/check | **0 / 118** |
| Fixed `E` | 48 accept / 70 reject/check | 49 accept / 69 reject/check | **1 / 118** |

The sole fixed-evaluator difference is exactly `mutate.vesting_claim.root.0.7.0.1:wrong_tag`: closure **tag 2**. Fixed `E` gives PasCard **accept** and CardaLog **reject/check**. This is the user's known open ruling point, not a finding or authorization to change CardaLog's closure law. Evidence: `P/matrix-pinned.json`, `P/matrix-fixed.json`, `P/matrix-comparisons.json`.

Fresh never-looser matrices use the lane's earlier `B` and final `N`, with pinned `EP`, across all 16 CardaLog manifest cases and **1,897 runtime rows**. Exactly the original **27** fixture rows change: 26 reject/evaluator → reject/check, and one accept → reject/check (extra signatory-list field). No reject → accept; no other case changes. The changed names equal the first dossier's saved set. Existing excluded compile gaps remain excluded, not runtime rejections.

For each of the three changed UPLC sources, freshly compiled `O` and `N` were evaluated on **128 contexts**: the fixture's 118 generated contexts and ten added open-bound, finite/opaque-upper-bound, multi-signer, malformed-tail, reference, infinity, and unknown-closure cases. **Zero verdict or rejection-kind differences** for each source under pinned `EP` and fixed `E`; added closure tags 7 and 126 are checked only with fixed `E`. Evidence: `P/three-preservation.json`. CU-111's deployment relations remain clause-less, so its checked contexts all reject/check; preservation here is not an accepting deployment proof.

Ran the exact requested public route sweep:

```sh
python3 scripts/test/family/route_sweep.py --langs cardalog --out "$P/sweep-id2.jsonl"
```

Exit 0: **155 HOLD, 0 IMPROVE, 0 REGRESS**. The installed compiler exists, so no Dune fallback was used. Evidence: `P/sweep-id2.log`, `P/sweep-id2.jsonl`.

## register text

Read `T/eq/cardalog/register-proposal-id.md`. Its ownership and literal laws now match the fixes and the successful focused probes. The named-unused scalar versus `_` rule, opaque whole context/transaction, lower versus upper endpoint distinction, declared closure tags, and spending-reference checks are truthful descriptions of the final compiler. Its exceptions correctly name both raw constructor primitives, folds/aggregates, maps, non-width list short-circuiting, canonical/narrowing surfaces, and unmatched records. These paths were inspected in the affected lowerer and preserved code; they were not extended or requalified as total decoders.

Replayed every named CardaLog/PasCard difference with fresh compilation and fixed `E` (`python3 -u "$P/register_compare.py"`, `P/register-comparison.json`). The `deadline_named`, `datum_named_only`, and `auth_new` unused-scalar differences reproduce. So do unvisited transaction differences for `datum_named_only`, `datum_ignored_only`, `bound_context`, and `bound_info`, and `bound_context`'s whole-context difference. Their valid controls accept in both languages. `redeemer_tag` accepts a constructor redeemer and gives reject/evaluator on integer and list redeemers, confirming the registered raw-tag exception; constructor tag 7 is also evaluated with fixed `E`.

The register DO/DON'T runner was imported with `PLUC=E` and invoked on `N` and `P/register-fixed` by `replay.py`. All seven runtime DO examples accept; all eleven **parseable** runtime DON'T examples reject/check; the two incompatible literal examples refuse with located `CLOG-E3103`. The additional import-order DO examples are covered by the ownership replay, and the five-byte literal DO by the literal replay. There is one evaluator-input qualification: the fixed evaluator refuses `Constr -1` while parsing the argument (`Parse error: Constr tag must be non-negative`), before executing UPLC. The historical pinned evaluator does execute that register example and gives reject/check. The fixed parse failure is an operational/input result, not a fabricated script verdict or a new compiler finding. The fixed register runner consequently prints `failed 1`; its only mismatch is this negative-tag input, recorded in `P/replay.log` and `P/register-comparison.json`.

The well-formed rewarding head compiles and **accepts unit with fixed `E`**. The same context gives reject/check with historical pinned `EP`. Both full results are in `P/replay-results.json`. This closes the reported evaluator question without weakening a boundary check.

For registration after the pin move, carry these evaluator qualifications into the proposal: its unqualified “equals PasCard on all 118” sentence is a historical **pinned `EP`** fact, not the fixed-evaluator result; record the known fixed tag-2 row above alongside the already stated generic closure difference. Identify the defective historical executable, rather than `pluc 0.2.0` alone, because fixed `E` prints the same version. Label the negative-tag example as historical pinned input, or state the fixed parser refusal. These are truthful evidence labels for the supplied evaluator ruling, not a reopening of the accepted closure semantics or a separate compiler finding.

## findings and exact remaining changes

**HIGH — finding 3 remains open: shared alternative prefixes do not preserve substitution and binding constraints.** This alone requires REVISE.

Repair `share_record_alternatives` so it shares only decomposition/checks that are actually common **after actual substitution**, while preserving each clause's own literals, repeated-variable equalities, bindings/aliases, prefix failures, body, suffix, and search order. Do not impose the first rewritten clause's constraints on the others or omit variables they still need. If this equivalence cannot be established for a call, return `None` and use the existing clause-by-clause lowering; an optimization mismatch must not introduce a compile refusal. Keep the proven fixture decomposition sharing and the final boundary law.

Add focused regressions for both complete reproducers above. `tx_validity_start(Tx, 1000)` must compile and retain the reviewed threshold verdicts; `attack_datum(box(1, 5, opened))` and `(4, 5, opened)` must accept. Rerun the six soundness programs, ownership/literal controls, fixture counts/cost/matrices, and source compile comparison on the repaired integrated candidate. Preserve verdict **and rejection kind**, not only successful compilation. No additional compiler, cost ceiling, language equalization, or whole-tree acceptance criterion is requested.

Findings 1 and 2 are closed. Finding 4's compiler-law corrections are verified; carry forward the evaluator-specific reporting qualifications above. There is no additional semantic finding from the known fixed closure row, negative-tag parser limit, or retained exceptions.

## what you did not check

No rebuild, built unit-test rerun, whole-tree audit, Lake/Lean proof, source-map qualification, cryptographic qualification, live-chain submission, or release-readiness claim. The requested CLI probes, matrices, measurements, and sweep use the existing builds. No transitive re-export test was added, and no unsupported schema route was inferred. Fold/map/non-width-list and older-surface semantics were inspected for register scope and covered where present in existing matrices; they were not comprehensively audited. Six adversarial programs and finite mutation sets cannot prove universal search equivalence. The independently reproduced value and compile regressions establish the remaining required repair without expanding the review.

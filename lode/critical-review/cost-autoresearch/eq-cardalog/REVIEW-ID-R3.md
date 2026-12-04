verdict: REVISE
# CardaLog identical-matrix lane — narrow third review
reviewer: gpt-6.1-sol (codex CLI; third round, narrow); author: grok-4.7

## scope

One finding remains: sharing now validates substituted patterns, but drops the aliases/bindings produced by head unification in each clause's `inline_prefix.bound`. A well-typed program that compiles and accepts with `bin-id1` still refuses to compile with the final compiler. The two reported regressions are repaired; the six earlier adversarial programs, fixture saving, source sweep, and register qualifications pass their bounded checks.

Reviewed exactly `git diff 30c50d97c..HEAD` on `family/eq-cardalog`, HEAD `2a3c11d9f9ac36e94c232173a37e5336f7f327e2` (one commit, “share a record only after substitution agrees”). The diff changes `src/cardalog/locked_lower.ml`, adds three boundary source/schema files, and adds two fixture tests. Read R2, the end of the author's `cardalog-id3-run.log`, the affected lowering code, and the register proposal. Accepted ownership, literal, and boundary-law points were not reopened. Ruling 9 applies beyond the fixture; the separately requested strict closure change in all five languages is outside this round.

Command/evidence paths:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-eq-cardalog
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/cardalog-id3-probes"
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
N="$R/_build/install/default/bin/cardalog"
O="$T/eq/cardalog/id2/bin-id1/cardalog"
E=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
EP=/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc
```

Every fresh value check in this review uses **fixed `E`, pluc-private d35af1cc**, including all tag-2, tag-7, and tag-126 inputs. `EP` denotes the defective historical PATH pin; its results below are explicitly retained historical evidence, not fresh value checks. The register's scratch-path fixed evaluator has the same SHA256 as `E`.

Independently measured SHA256s (`P/provenance.json`):

| Artifact | SHA256 |
|---|---|
| Final CardaLog `N` | `33e5c012920123706d31140bc3db671fbbbda652fe6d2c46f2deaa8c70cc4b14` |
| Before-sharing CardaLog `O` | `06f6f139e2ce8c8dc05a3875b11daa4a0a38914fb3b4afbad1b2ad26c578f16a` |
| Fixed evaluator `E` | `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8` |
| Historical evaluator `EP` | `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f` |
| PasCard `T/bin3/pascard` | `81192f3ac0da5f070adc98b5005241ae799bf4c4b7ad24897c12169d1810b867` |

No build, Dune, Lake, compiler edit, commit, push, or delegation. This dossier is the only worktree modification; probe sources and evidence are in the supplied scratch directory.

## the sharing rule

`src/cardalog/locked_lower.ml:346–393` first selects an original-head candidate: one constructor formal per clause at the same argument position, with the same spine and exactly one differing zero-field constructor tag. This is only a prefilter.

The final decision now follows per-clause `inline_prefix` substitution (`:492–509`). All rewritten patterns must match the same variable scrutinee (`:513–521`). `agreed_fork` is rerun on those rewritten patterns at **`:526`**. Its comparison (`:237–288`, `:361–371`) admits same-typed variables, identical integer/string/key literals, matching ignores, and the same constructor spine with one zero-field tag fork. Variable/literal disagreement is rejected. Collected variable sites must line up, and alternative tags must be distinct (`:529–551`).

Detected candidate, rewritten-shape, scrutinee, tag, or variable-site disagreements return `None` (`:490`, `:527`, `:551`, `:609`), selecting the existing clause-by-clause lowering at `:613–643`. The old optimization-specific refusals for those disagreements are gone. The substituted first pattern supplies only the checks this comparison establishes as common.

The shared path binds each variable site separately, then uses each clause's rewritten names and `unify_var` (`:572–600`), so repeated names still impose that clause's equalities. It retains each renamed body, prefix tests, suffix, and continuation (`:575–582`). Alternative tags are paired with clauses in source order; distinct tags allow at most one selected branch (`:402–421`). Duplicate tags or a third nonmatching alternative fall back. Negation and folds use `Locked_fold`'s clause-by-clause path, not this boolean sharing function.

**The missing part is the clause binding environment.** The shared decode starts with the incoming `bound` at `:558`, and each branch starts from that shared `bound'` at `:597`. Neither incorporates `clause_prefix.bound`. In contrast, ordinary `inline_clause` explicitly starts from `prefix.bound` at `:642`. The post-substitution shape comparison does not establish equivalence of these maps. Consequently the required “preserve aliases/bindings, otherwise fall back without a new compile refusal” condition is still unmet.

## regressions

Ran `python3 -u "$P/adversarial.py"`, with the six R2 programs and before-sharing `O` versus final `N`. Raw compile argv, complete contexts, evaluator path, costs, and outcomes are in `P/adversarial-results.json`.

`tx_validity_start(Tx, 1000)` compiles exit 0 with both compilers. All six verdict/kind pairs match under **fixed `E`**:

| Context | Both compilers |
|---|---|
| Closed 1000 | accept/unit |
| Closed 999 | reject/check |
| Opened 999 | accept/unit |
| Opened 1000 | reject/check |
| Unknown closure tag 7 | reject/check |
| Integer lower bound | reject/check |

Both `attack_datum(box(1, 5, opened))` and `attack_datum(box(4, 5, opened))` now accept/unit under **fixed `E`**, matching `O`. The other eleven `bindings` rows also match.

## adversarial probes

The six earlier programs all compile exit 0 with both compilers and match on **81 verdict/kind pairs**, with no operational errors, under **fixed `E`**:

| Program | Contexts |
|---|---:|
| `literal_endpoint` | 6 |
| `bindings` | 13 |
| `prefix_failure` | 13 |
| `shadow_values` | 16 |
| `different_shapes` | 15 |
| `backtracking` | 18 |

Added exactly five programs in `P/new`, run by `python3 -u "$P/new_probes.py"`. Each has 29 contexts: five integer-field combinations across closure tags 0, 1, 2, 7, and 126, plus malformed record/field controls. All runtime results use **fixed `E`**. Evidence: `P/new-probes-results.json`.

| Program | Discriminator | Result |
|---|---|---|
| `second_literal` | Output substitution introduces a literal only in the second clause | Both compile; all 29 verdict/kind pairs match. |
| `cross_alias` | Repeated variable across the record and two output formals | `O` compiles; `N` refuses. Sole remaining finding. |
| `three_alternatives` | Two original spines share; the third has its own literal | Both compile; all 29 pairs match. |
| `body_outputs` | Closed body returns first field + 1; opened body returns second field + 2 | Both compile; all 29 pairs match. |
| `negated_prefix` | Record alternatives under ground `not(...)` | Both compile; all 29 pairs match. This uses fold/count lowering, outside boolean sharing. |

There are 116 matching pairs for the four successful new comparisons. `cross_alias` has 29 valid reference runtime outcomes but **no final runtime comparison** because final compilation fails. A compile failure is not a script rejection or an equal pair.

Complete reproducer (`P/new/cross_alias.clog`, importing `attack_schema.clog` from that directory):

```prolog
:- module(cross_alias, [go/1]).
:- use_module(cardano_plutus_v3).
:- use_module(attack_schema).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(pick/3).
:- argument(pick/3, 1, attack_box, in).
:- argument(pick/3, 2, integer, out).
:- argument(pick/3, 3, integer, out).
:- determinism(pick/3, semidet).
pick(box(X, Y, closed), X, X).
pick(box(X, Y, opened), X, X).
go(script_context(_, _, spending_script(_, just(attack_datum(Box))))) :- pick(Box, N, M), N <= M.
```

The relevant imported schema is:

```prolog
:- constructor(attack_box, 0, box(integer, integer, closure)).
:- constructor(attack_datum, 0, attack_datum(attack_box)).
```

`"$N" check "$P/new/cross_alias.clog"` exits **0** (`P/cross-alias-check.json`). `"$O" compile ... -o ...` exits **0**. `"$N" compile ... -o ...` exits **1**:

```text
CLOG-E3103: .../new/cross_alias.clog:13:91-13:97: cannot lower: `M` is not bound before this goal
```

With `vesting_context()` and inline datum `Constr 0 [Constr 0 [I 1, I 5, Constr 0 []]]`, `O` accepts/unit under **fixed `E`**. The corresponding closed datum also accepts. All ten well-formed tag-0/tag-1 reference rows accept; the other nineteen reference rows reject/check.

Cause: for `pick(Box, N, M)`, the two occurrences of the scalar formal `X` cause `inline_prefix` to unify the unbound actuals `N` and `M` (`locked_lower_common.ml:1341–1350`). `unify_entities` creates `Alias N` for `M` (`:1284–1289`); the returned `inline_prefix.bound` contains it (`:1431–1437`). Both substituted record patterns still agree and enter sharing. Sharing binds `N` from the first field but discards that map, leaving `M` unbound when compiling the continuation. Ordinary lowering retains the alias and resolves `M` through `N`.

## the fixture saving

Ran `python3 -u "$P/fixture_checks.py"`; its subprocesses use explicit `--pluc "$E"`, the built compiler paths, separate scratch `--work`/`--out`, and 300-second outer timeouts. `guard.py matrix` and `measure.py` each exit 0; exact argv/stdout/stderr are in `P/matrix-fixed-run.json` and `P/cost-fixed-run.json`. Trace instrumentation wraps builtin sites in scratch UPLC only; cost measurements use uninstrumented products.

Both closed and opened accepting paths return unit and execute **10 `unConstrData`** under **fixed `E`**. All ten constructor sites execute once on each path. Evidence: `P/profiles.json`, `P/trace-closed.log`, `P/trace-opened.log`.

The fresh fixture product is byte-identical to the author's historical cost/matrix inputs and fixture product: SHA256 `210442f04de3280ba078e12cdb6232eae6bf93ef0043de7bf8208e6b229ff633` (`P/historical-artifact-identity.json`). The author's cost evidence identifies the same final compiler hash. This preserves the R2 saving; it does not cure the alias finding.

| Final fixture / evaluator / evidence | CPU | Memory | Witness bytes | Fee, lovelace |
|---|---:|---:|---:|---:|
| Historical `EP`, author's saved measurement on the identical product | 55,834,878 | 222,620 | 2,041 | 106,674.8687038 |
| Fixed `E`, fresh measurement | 55,834,283 | 222,620 | 2,041 | 106,674.8258043 |

Both fees round to **106,675**. The requested 55,834,878 CPU is the historical `EP` figure; the current fixed-pin measurement is 595 CPU lower. These are separately identified evaluator results. Protocol-parameter SHA256 is `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

Verified name-wise verdict/kind parity and matching context/parameter hashes for the historical `EP` 118-row evidence: author's `id3/matrix-final-pinned.json` against R2's `cardalog-id2-probes/matrix-pinned.json` PasCard case. **0 differences / 118**; both have 48 accepts and 70 reject/checks. PasCard's historical and fresh UPLC hashes also agree. Historical tag-sensitive evaluations were not rerun with defective `EP`.

Fresh **fixed `E`** matrices have **1 difference / 118**: CardaLog 48 accepts/70 reject/checks; PasCard 49 accepts/69 reject/checks. The sole row is `mutate.vesting_claim.root.0.7.0.1:wrong_tag`, tag 2: CardaLog reject/check, PasCard accept. This is the explicitly excluded closure row pending the separate strict-closure step, **not a finding**. All other 117 pairs match. Evidence and provenance checks: `P/matrix-fixed.json`, `P/summary.json`.

Ran `python3 -u "$P/compile_sweep.py"`, invoking the supplied `id2/uplc_diff.py` with `O`, `N`, and `P/compile-sweep`. Every one of **188 `.clog` sources under `examples/` and `test/family/`** has equal exit codes (78 success, 110 refusal); exactly three UPLC products change:

- `test/family/locked_fc01/family_vesting_claim.clog`
- `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.clog`
- `examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.clog`

For each, freshly compiled `O` and `N` match on **128 verdict/kind pairs under fixed `E`**, with zero operational errors: the 118 fixture-generated contexts plus ten added opened-bound, multi-signer, closure-7/126, infinity, 32-byte-reference, malformed-signer-tail, and finite/opaque-upper-bound contexts. Evidence: `P/compile-sweep.log`, `P/compile-sweep/summary.json`, `P/three-preservation.json`. CU-111's deployment relations remain clause-less; its contexts all reject/check. This verifies preservation, not an accepting deployment.

## register text

Read `T/eq/cardalog/register-proposal-id.md`. It carries the R2 wording qualifications: 118-row parity names historical `EP` by path/hash; the fixed tag-2 difference names fixed `E`; negative tags distinguish historical execution from the fixed parser refusal; rewarding-script acceptance names fixed `E`, while the historical rejection is attributed to defective `EP`. Its fixed evaluator's hash matches the prescribed `E` used here. Version strings alone are not used to distinguish them.

The proposal's PasCard nonstrict closure statements describe the supplied historical compiler, before the separately authorized strict-closure step. They are not a request to reopen or change that ruling. No register finding is added, and accepted boundary laws were not requalified beyond this scope.

## findings and exact remaining change

**HIGH — R2 finding 3 remains open: `share_record_alternatives` drops per-clause head-unification aliases/bindings.** This alone requires REVISE.

Preserve every clause's `inline_prefix.bound` effects in its branch, body, suffix, and continuation. If equivalence with the shared environment cannot be established, return `None` and use ordinary clause-by-clause lowering before an optimization-induced compile refusal occurs. A conservative fallback for nontrivial prefix aliases/bindings is sufficient; keep the proven fixture sharing and repaired literal-output behavior.

Add the complete `cross_alias` regression above. It must pass `check` and `compile`, and retain `O`'s verdict/kind outcomes, including accepting opened and closed datums. Rerun the six prior programs and these five bounded new programs, plus affected fixture/source checks, on the repaired candidate. No second finding, language-law change, new cost ceiling, or whole-tree acceptance criterion is requested.

## what you did not check

No rebuild, Dune/Lake invocation, built unit-test rerun, route campaign, whole-tree audit, source-map/proof/cryptographic qualification, live-chain run, or release-readiness claim. Historical defective-evaluator cost/parity results were checked through saved evidence and artifact identity, not rerun as authoritative value checks. No sixth new adversarial program was added. Fold/negation behavior was checked only by the stated probe and path inspection; arbitrary folds, maps, or universal search equivalence were not proved. These limits do not weaken the complete compile regression establishing the sole remaining repair.

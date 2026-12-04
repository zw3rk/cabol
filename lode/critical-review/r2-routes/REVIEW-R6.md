Reviewer: codex gpt-6.1-sol, lane 77 review r6 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

## Verdict: ACCEPT

No BLOCKING findings. The fix restores PRE's rejection of a non-Constr ScriptInfo in a distinct datum-derived context and confines proof reuse to the checked value and its established aliases. All requested PRE/HEAD verdict and rejection-kind comparisons agree. CU-125 retains main's floors and byte-identical artifacts.

Reviewed `git diff 21b95e9cb 02545800b` on `family/r2-routes-20261112`, HEAD `02545800bace1e2b3767730cb2279ad0ce889682`. Read REVIEW-R5.md, REVIEW-R4.md and their probe drivers, the r6 order, author's report and affected r6 evidence. PRE is `ce729eb1e`; BASE/main is `af229f683`. No code fixes or tracked-worktree writes. Evidence paths below are relative to this review directory.

## 1. Requested replay and the r5 blocker

Freshly compiled and evaluated all three revisions with the pinned pluc. Default, `-O1`, and `-O0` are included throughout; the r4 driver was extended to include `-O0` rather than leaving it as a spot check.

| Probe set | Completed evaluations per revision | PRE versus HEAD verdict/kind differences |
|---|---:|---:|
| review-r5 adversarial.py | 306 | 0 |
| review-r5 probe.py, five helper-only routes | 90 | 0 |
| review-r4 probe.py, 29 sources at three levels | 432 | 0 |
| Additional alias-specific probes | 576 | 0 |

There are no evaluator setup errors in these results. Static refusals remain separate: 39 configurations in the original adversarial set and 15 in the expanded r4 set, with matching compile statuses across revisions. Unsupported disjunction/findall/reconstruction syntax and refused recursion are not counted as runtime rejection evidence.

The adversarial replay retains `--unchecked=purpose`, `--unchecked=purpose-tag`, and `--unchecked=ledger-context` for every gate probe. The r5 `gate-datum` counterexample now has these results on both PRE and HEAD:

| Inner ScriptInfo | Checked / no-purpose / no-purpose-tag, default | Same policies, -O1 / -O0 | no-ledger, all three levels |
|---|---|---|---|
| Valid spending SI | accept | accept | accept |
| Integer, Bytes, List, Map | reject, builtin fault | reject, error term | accept |
| Arbitrary `Constr 99 [I 7, B #78, List []]` | accept | accept | accept |

Thus all **36** checked/purpose/purpose-tag reject-to-accept regressions from r5 are repaired. The outer context stays valid and only the inner SI changes. The ledger-context-off acceptance matches PRE's disabled-check policy. BASE's weaker acceptance remains visible in the retained comparisons; BASE acceptance does not substitute for the required PRE contract.

Evidence: `adversarial-{PRE,HEAD,BASE}/results.json`, `{PRE,HEAD,BASE}/results.json`, `r4-{PRE,HEAD,BASE}/results.json`, `comparison.json`, source programs, complete `.inputs.json`/`.contexts.json` arguments, and their generated UPLC artifacts.

## 2. Same-value proof, alias lifetime, and policies

The changed rule is sound within the reviewed lowering paths:

- `src/cardalog/locked_lower.ml:1176` pre-marks only `context_var`, whose CPS name is `ctx` (`locked_lower_common.ml:1342`), exactly when `backend_purpose` returns `Some`. The same decision emits the enclosing gate at `locked_lower.ml:1251`; the gate runs before entry dispatch.
- `locked_lower_common.ml:292` propagates a proof only if `value` is a CPS variable (possibly location-wrapped) already in `si_proven`. It marks a newly generated CPS name and emits exactly `let x = value` at :298. The fact concerns the same immutable Data value, independent of its source-level variable spelling.
- This is the **unbound** branch of `resolve_binding`. Repeated-variable unification, :299-306, does not overwrite the binding or transfer another value's proof: it retains the old bound map and guards its continuation with equality. `unify_entities`, :1764, likewise aliases unbound source slots or adds equality tests for bound terms. A source slot alias preserves the underlying term identity.
- `fresh` / `fresh_src` at :166-172 share a monotonically increasing scope counter. Inline head/body renaming at :1816 onward substitutes formals and freshens other names for each expansion. Names from another clause or call cannot reuse the newly marked CPS binder. The entry name `ctx` is distinct from generated `ll_...` names.
- `with_si_proven`, :264-273, still uses `Fun.protect` to remove each newly introduced mark after its continuation is generated, including on errors. An already present outer mark remains intact. The entry mark lasts for this program scope because the gate dominates its dispatch; separate compilations create a new table.
- Count/Fold/negation cannot manufacture a proof by merely filtering a malformed value: `lower_si`, :1150-1170, adds check-derived marks only in Bool mode. An alias inside those modes can inherit an already established outer/gate proof, which remains valid for that same value. A local alias cannot prove the distinct datum value used afterwards.

The gate establishes the entry SI kind under every questioned policy. `purpose_shape_gate.ml:482` unconditionally calls `with_pair script_info` before entering its body. At :269-277 this either checks kind then applies `PUnConstrData`, or applies `PUnConstrData` directly; both reject non-Constr. Disabling `purpose` or `purpose-tag` does not remove that unwrap. Disabling `ledger-context` removes the explicit kind guard, but retains the unwrap and its fault. The original `gate-context` replay confirms non-Constr **entry** SI rejection under these policies and levels. This does not impose a check on the separate inner SI when ledger-context is disabled.

For additional discrimination, `alias.py` exercises eight supported programs under all four policies and three levels: copying an unproven datum context through a repeated-formal output; unifying that context with an already bound entry alias; `context(C)` when C is already the distinct datum context; same local names in successive inlined helpers; a failing entry-alias clause followed by a datum-alias clause reusing the local name; and context-derived aliases inside count, sum, and not followed by a Bool match of the distinct value. All **576** cells per revision compile and evaluate, with zero PRE/HEAD differences or experiment errors. The two intentional equality-mismatch programs reject even their nominal valid-inner control on both revisions; the other six accept valid/Constr-99 controls and reject non-Constr inner SI with checks enabled. Evidence: `alias-{PRE,HEAD,BASE}/results.json`, `alias-comparison.json`, generated programs and inputs.

I found no rebinding, freshening, sibling-alternative, or continuation-lifetime counterexample to the new mark propagation.

## 3. Four R2 body artifact changes

Fresh artifact comparison confirms exactly **4 differing cells out of 48** versus r5: `R2-body-redeemer` and `R2-body-datum`, each at default and `-O1`. The other **44** text/Flat artifact records agree, including R1, R2-var/R2-tx, named-purpose routes and the five helper-only routes. R2-var/R2-tx retain Flat sizes 225/645 and 350/891 bytes at default/-O1.

Both changed programs have an R2 constructor entry head with raw SI, so `backend_purpose` is `None`: the proof comes from the **entry head check**, not a purpose gate. `lower_entry_clause`, `locked_lower.ml:828`, always supplies `head_si_check:true`. The check in `locked_lower_common.ml:1157` therefore runs even if a proof already exists, then scopes `ctx`'s proof over the successful continuation. `lower_current_context`, :1425-1430, binds the library's context result from exactly `ctx`; the new alias rule carries that fact to its re-match. The default text loses one `unConstrData`; -O1 loses one `unConstrData` plus its named kind guard. The entry check remains on every path reaching the body.

The expanded r4 replay verifies both programs at default/-O1/-O0: all four non-Constr SI kinds reject exactly as PRE (builtin fault at default, error term at -O1/-O0), while valid and arbitrary Constr-99 inputs accept. R1 remains accept-any with unchanged artifacts. Evidence: `artifact-comparison.json`, `artifacts/results.json`, `r4-{PRE,HEAD,BASE}/results.json`.

## 4. CU-125 floors and maintained real-input cells

`test/cardalog/test_guard_blueprint.ml` is byte-unchanged from main (`git diff --exit-code af229f683 02545800b -- test/cardalog/test_guard_blueprint.ml`, exit 0). Fresh measurements establish:

| CU-125 level | Unchanged floor / measured maximum | Flat bytes BASE = HEAD |
|---|---:|---:|
| default | 327 | 1850 |
| -O0 | 11 | 4852 |
| -O1 | 19 | 4816 |
| -O2 | 171 | 4108 |

Each maximum Flat-encodes; maximum + 1 exits 2 with `Term nesting too deep in flat encode`. CU-125, the locked fixture and owner_wins are text- and Flat-byte-identical BASE/HEAD at all four levels: **12/12 pairs**. `test_guard_blueprint` passes **4/4**, including all floor and blueprint/Flat coherence checks. Evidence: `measure-results.json`, `measure.py.log`, `guard-blueprint.log`.

The alias covering CU-125 is the freshened `context/1` output in the inlined `tx_redeemer_constr` library path: `lower_current_context` binds it from `ctx`, and the subsequent `context_redeemer` head matches that same alias. The gate has already unwrapped entry SI. This uses the same-value rule above; no program-global suppression remains.

The gate-datum test at `test/cardalog/test_locked_purpose.ml:253-322` compiles the actual program and sibling constructor schema, constructs a distinct inner context at :265-267, and passes each Data input through `check` to `Eval.evaluate_validator_with_data` (:68-81). Valid and Constr-99 controls accept; Integer/Bytes/List/Map mutations reject at default and -O1. These are real inputs, not reconstructed verdicts. I independently reproduced the exact maintained Data shapes, including `I 0` redeemers and the empty-byte mutation, using only pinned pluc: **12/12 expected gate-datum verdicts**. Also replayed the old helper-cell inputs: **24/24** expected verdicts. Evidence: `maintained-gate-cells.{inputs,results}.json`, `maintained-cells.{inputs,results}.json`. I did not run the reference evaluator, per the user's evaluation restriction.

The fresh 60-column survey matches r5's entire JSON, including verdicts, bytes/hashes and recorded costs: **360/360 runtime cells**. Evidence: `survey/results-r6.json`, `survey.py.log`.

## Nonblocking notes

1. The author's report says 396 survey cells. The supplied driver/results and this rerun contain 360 runtime cells: two programs × three configurations × (26 envelope + 28 payload + 6 valid-purpose inputs). This is a counting correction, not a behavior difference.
2. `locked_lower_common.ml:108` says Fold/Count marks are never added. More precisely, filter-derived proof marks are never added; the new `unify_var` can safely add an alias mark in those modes when its source already has an outer proof. The implementation is sound; that comment is broader than its current behavior.

## Commands, provenance, and limits

- `DUNE_CACHE=disabled timeout 900 direnv exec . dune build -j 1 @install` — exit 0, `build.log`.
- `DUNE_CACHE=disabled timeout 180 direnv exec . dune build -j 1 test/cardalog/test_guard_blueprint.exe` — exit 0, `focused-build.log`.
- Scratch cwd, pinned pluc first on PATH, scratch TMPDIR and sequential OUnit runner: `timeout 240 <worktree>/_build/default/test/cardalog/test_guard_blueprint.exe` (equivalent Python subprocess timeout 230 inside outer timeout 240) — exit 0, 4 tests OK.
- Sequential `PYTHONDONTWRITEBYTECODE=1 python3 <review-dir>/{adversarial.py,probe.py,probe_r4.py} <PRE|HEAD|BASE>` under an outer 1800-second timeout and 500-second per-driver timeout — all nine exits 0. Each compiler invocation has a 120-second timeout; evaluations 30 seconds; Flat encoding 60 seconds.
- Alias replay under outer timeout 600 and per-driver timeout 190 — all three exits 0. `measure.py`, `artifacts.py`, `survey.py` under outer timeout 600 and per-driver timeout 480 — all exits 0. Exact maintained-cell reproductions under timeout 180 — exit 0. Survey compilers are individually bounded at 180 seconds; its evaluations at 120 seconds.
- Reused the r4 PRE/BASE executables. Their SHA-256 digests match the prior review provenance, and independently compared all 258 files under src/cardalog, src/common, src/backend, src/cps and src/uplc in each archive against its stated Git revision. HEAD compiler SHA-256 is `492350eeeedce6095724bdc2e079b62adcdc7132be3c306cc049f235c3ca7eb4`; full provenance is in `comparison.json`.
- `git diff --check 21b95e9cb 02545800b` — exit 0. Final worktree status remains clean.

All evaluations and Flat encoding use only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. No full dune test, reference evaluation, source edits, commits, pushes, stash operations or environment-variable dumps. All review scratch and this verdict are confined to this review directory. The author's broader suites were inspected as retained evidence, not independently rerun or claimed here. This ACCEPT is for the requested fix and compiler-correctness/security scope, not family-wide release qualification.

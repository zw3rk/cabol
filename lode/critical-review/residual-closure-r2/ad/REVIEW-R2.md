verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r2 AD round-2 focused re-review, fresh context)

Focused round-2 re-review of the two fix commits beyond the round-1
REVISE (`lode/critical-review/residual-closure-r2/ad/REVIEW.md`, at
`facfd5c8d`): `9b60f9910` (F2/F3 in code) and `5a20e714b` (F1 report
corrections + proposal addendum). Worktree
`/Users/angerman/Projects/zw3rk/cabol-ad-res01`, branch
`family/ad-res01`, diff `fc599bb93..HEAD` now 6 commits. Every claim
below was executed by this reviewer in the worktree this session; the
A/B claim was verified with a real scratch build of the pre-fix tree.

## Verdict in one paragraph

Both round-1 required fixes landed exactly as directed and every claim
about them is TRUE under my own runs. F1: the corrections section is
honestly additive — the three false "CU-133 compiles end-to-end"
sentences still stand as history (AD-REPORT.md:20, :252, :414) and are
corrected in place by a Corrections section per the L2A precedent; the
relabeled claims are accurate (I re-ran the grounding: check exit 0
`ok:`; compile/contract-compile/contract-check all exit 1 with
`ABAS-CTX-CORE` at 61:1; my own WITH-DATUM twin of CU-133's un-owned
REJECT-only shape refuses identically, and the boundary code is
untouched by the lane diff). F2: `same_shape` compares spellings only
(never spans) with a fail-closed structural fallback, and I verified
the A/B claim with a scratch build of `9b60f9910^` + the new test file:
both new tests FAIL pre-fix (test 8 with exactly the F2 defect message)
and PASS at HEAD; the round-1 probe now checks clean. F3's dead arm
enumerates all remaining `declaration_node` constructors; F4's DON'T
landed in the addendum; F5 stays disclosed. All gates re-run green:
build -j 1 exit 0; DIM suite 10/10; QR suite 11/11; forced full suite
`-j 1 --force` = EXACTLY the 17 base signatures (diff vs the fix-round
log: identical sets), 0 NEW, 0 missing, no flakes (no rerun needed);
sweep 154 HOLD / 0 REGRESS exit 0; five fixture pins byte-identical;
five protected routes exit 0; no trailers; no push. ACCEPT.

## 1. The corrections commit (5a20e714b) — history preserved, claims accurate

- Additive only: 161 insertions, 1 deletion. The one deleted line is
  the value-level-evidence header "8 cases, all run in this session",
  amended to "8 cases at round 1 — 10 after the fix round's two
  merge-law cases" — a factual count annotation, not the alteration of
  any false claim. All three original false CU-133 claims remain in
  place verbatim, annotated by the Corrections section which names them
  FALSE and quotes their locations. This is the L2A precedent honored
  in substance (no false claim deleted or silently edited).
- Fix-round addendum corrects Proposal 1's DO to the true claim
  (residual-owned policy compiles end-to-end — 67,115 bytes + map;
  CU-133 checks clean and refuses at the pre-existing ABAS-CTX-CORE
  boundary) while the original DO line stands as history. Proposal 2's
  DO ("route-verified `check` exit 0", AD-REPORT.md:449) is accurate as
  written and correctly left standing. ABA-30's DON'T is restated
  precisely in the addendum (same-shape merge; case-colliding refuses
  E2213) plus the F4 shadowing line ("never rebind the DIM name").
- The CTX-CORE boundary is recorded as uncertainty 7, scoped exactly as
  round 1 required.

## 2. F1 grounding re-run (all exits observed directly)

```
$ adabasic_main.exe check CU-133-plutus-cardano-samples.abas
ok: examples/.../CU-133-plutus-cardano-samples.abas
CHECK_EXIT=0
$ adabasic_main.exe compile CU-133...abas
...abas:61:1: error: [ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT validator
  body must be WITH … SCRIPT, WITH DATUM, MATCH REDEEMER
COMPILE_EXIT=1
```

- `contract compile --validator Solution -o …` → exit 1, identical
  CTX-CORE at 61:1; `contract check --validator Solution` → exit 1,
  identical. All three compile routes refuse, exactly as relabeled.
- AD-independence (my own twin, not a reused probe):
  `/tmp/ad-r2-with-twin.abas` = source-declared
  `TYPE MathBountyDatum AS RECORD MTarget AS Integer END TYPE` +
  `WITH DATUM AS MathBountyDatum` + the same REJECT-only body →
  `check` exit 0 `ok:`, `compile` exit 1 with the identical
  `[ABAS-CTX-CORE]` diagnostic. The pre-existing spelling of the same
  un-owned shape refuses identically — the boundary is not this lane's.
- Boundary code untouched: `git diff fc599bb93..HEAD --name-only` over
  `src/adabasic/` = exactly `basic_check.ml`, `basic_datum_module.ml`,
  `dune`; `basic_context_residual.ml` (the `| _ ->` fallthrough
  emitting CTX-CORE) has zero diff.
- `check_source` cite accurate: `adabasic_canonical_cli.ml:1176-1180`
  is `parse` + `Basic_check.check` only, never lowers.
- The standing positive re-verified: fence probe `compile` →
  `uplc_text length: 67115 mode=residual stamp=[RESIDUAL-SC] ok`,
  exit 0; `contract compile` →
  `pretty=67115 compact=18673 map=15280` with `/tmp/ad-r2-fence2.uplc.map`
  (15,280 bytes) written. What the corrections say STANDS stands.

## 3. F2 fix (9b60f9910) — code verified, A/B verified with a real build

Source-level verification of `same_shape`
(`src/adabasic/basic_datum_module.ml:492-507`):

- Compares `name_a.spelling` (case-SENSITIVE `String.equal`) and the
  ordered `(field spelling, field type spelling)` pairs — no span
  field is read anywhere in the function. The span leak is real: mined
  fields are synthesized with `span = declared.span`
  (`basic_datum_module.ml:120-122`), per-validator, which is exactly why
  the old structural `existing = declaration` always refused.
- Fail-closed: non-record pairs keep exact structural equality
  (`a = b`); `List.for_all2` is length-guarded by the preceding
  `List.length` equality so it cannot raise.
- Reachability of the refusal law: resolution is first-hit
  (`List.find_map` over USES, one case-folded key → one module +
  constructor), and `datatype_is_source_declared` compares case-FOLDED
  (`basic_datum_module.ml:73`), so a synthesized injection can never
  case-fold-collide with a source declaration — injection-vs-injection
  is the only merge collision, and the same spelling always yields
  identical fields. The only reachable refusal is therefore the
  case-colliding spelling pair, which is exactly the law the sharpened
  E2213 message now states. The claim is structural, not aspirational.
- F3 verified: `declaration_node` has exactly `Dim | Dim_init | Let |
  Const | Typed_const` (`syntax_ast.mli:82-90`); the rewritten arm
  `| Some { node = Dim _ | Let _ | Const _ | Typed_const _; _ }` plus
  the `Dim_init` binding above is exhaustive, so a future constructor
  fails the build instead of passing through a wildcard.

Runs at HEAD:

```
$ test_ad_datum_module_dim.exe
Ran: 10 tests in: 0.17 seconds. OK
$ test_ad_datum_module_dim.exe -only-test "...:8"  → SSSSSSSSS. OK: Cases: 10 Skip: 9
$ test_ad_datum_module_dim.exe -only-test "...:9"  → SSSSSSSSS. OK: Cases: 10 Skip: 9
```

Both new tests pass individually with the other nine skipped.

A/B (real build, not diff-inspection): scratch worktree at
`9b60f9910^` (= `facfd5c8d`), overlaid with ONLY the new test file,
built `-j 1`:

```
$ test_ad_datum_module_dim.exe   (pre-fix code + new tests)
.......FF.
Error: ...:9:merge: case-colliding spelling refuses E2213
E2213: message names the collision law: duplicate or case-folded type
  name "VESTINGDATUM" (two validators declare this datum-module DIM
  with different mined shapes; one spelling carries one shape)
Error: ...:8:merge: same-shape same-spelling second DIM accepted
same-shape second DIM refused: ad_dim.abas:11:21: [ABAS-E2213]
  duplicate or case-folded type name "VestingDatum" (two validators
  declare this datum-module DIM with different mined shapes; one
  spelling carries one shape)
Ran: 10 tests in: 0.16 seconds.
FAILED: Cases: 10 Tried: 10 Errors: 0 Failures: 2 Skip: 0
```

Test 8's pre-fix failure reproduces the F2 defect verbatim (the false
"different mined shapes" message on identical shapes, at 11:21 — the
same position the new test asserts, so the pre-fix failure of test 9 is
purely the message content). The A/B claim ("both new tests fail
against the pre-fix pass, pass with it") is TRUE.

Round-1 F2 probe re-run at HEAD: `/tmp/ad-probe-two-dims.abas`
(two validators, same `VestingDatum` spelling, identical shapes —
refused E2213 at round 1) → `ok:` exit 0. The over-refusal is gone in
the CLI, not just in the test suite.

## 4. Gates (all re-run this session)

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- DIM suite → `Ran: 10 tests in: 0.17 seconds. OK`.
- QR suite (`test_qr_route_landing.exe`) → `Ran: 11 tests in: 0.22
  seconds. OK`.
- Failure-set gate (one serialized run):
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` →
  `FULLTEST_EXIT=1`, log `/tmp/ad-r2-fulltest.log`. Distinct failing
  `suite:index:case` signatures = EXACTLY 17:
  `constant provenance:{6,7}` + `CPS producer seams:{0,1,10,11,12,13}`
  + `adabasic-installed-api:{0,1,8}` + `threshold-v2:15` +
  `flagship-envelope:5` + `a4g-fc05-residual:12` +
  `test_blaster_theorem_keywords:2` + `lsp_compile_helper:5` +
  `pascard-pc03-installed-api:0`. `diff` of my signature set against
  the fix-round log's (`/tmp/ad-fix-fulltest.log`) → identical
  (SIGNATURE_SETS_IDENTICAL, 17 = 17). NEW: none. Missing: none.
  Assertion-failure lines: 0. No extra signatures appeared, so the
  rerun-discriminate step had nothing to discriminate (no flakes
  observed). The seeded
  `GENERATED-PROPERTY-FAILED ... seed=51888` line appears exactly once
  in my log, exactly once in both round-1 logs and the fix-round log —
  a tolerated constant as claimed (its line sits inside captured
  output of a passing test; the stray `Error: Unexpected token or
  missing punctuation` line likewise is captured CLI output of a
  passing invalid-source assertion, not a failure signature).
- Sweep: `python3 scripts/test/family/route_sweep.py --langs adabasic
  --out /tmp/ad-r2-sweep.jsonl` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`, exit 0.
- Fixture pins: `shasum -a 256` on the five locked
  `family_vesting_claim.{cabol,pascard,abas,karda,clog}` → all five
  byte-identical to the report's pins (AD-REPORT.md:316-320; e.g.
  `964b9604…f649d9 family_vesting_claim.abas`).
- Five protected routes on the locked fixture: cabol parse 0, pascard
  parse 0, adabasic parse 0, karda check 0, cardalog check 0. The
  locked fixture's adabasic `check` still refuses (exit 1,
  `10:43: [ABAS-E2218] unknown ScriptContext field "Signers"`) — the
  diagnostic moved, never the refusal.
- Hygiene: `git log --format='%B' fc599bb93..HEAD` → no attribution
  trailers; `git status -sb` → `## family/ad-res01`, no upstream (no
  push); `lanes/AD-dispositions.json` = `[]` (WO names no corpus rows).

## Notes (non-blocking)

- The E2213 message text changed (sharpened to the collision law). No
  other test pinned the old message — the failure set is identical and
  both lane suites are green — and round 1 explicitly offered
  code-fix-or-text; the code fix is the stronger choice and is the one
  whose rationale (the pass's own intent + the drafted ABA-30 law)
  the report records.
- The corrected Proposal 1 DO, the restated ABA-30 DON'T and the
  F4 shadowing line live in the fix-round addendum with "the
  controller applies THESE versions where they differ" — the right
  mechanism for amended register text without rewriting history.

## Checks run (commands → tails)

1. `git log --oneline -8`; `git show 5a20e714b` / `9b60f9910`
   (full diffs read; corrections additive, A/B claim structure
   inspected before running it).
2. `dune build -j 1` → exit 0.
3. CU-133: `check` → `ok:` exit 0; `compile` → exit 1 CTX-CORE 61:1;
   `contract compile -o` → exit 1 identical; `contract check` →
   exit 1 identical.
4. `/tmp/ad-r2-with-twin.abas` (my WITH-DATUM twin) → check `ok:`
   exit 0, compile exit 1 CTX-CORE.
5. Fence probe: `compile` → `uplc_text length: 67115 mode=residual
   stamp=[RESIDUAL-SC] ok`; `contract compile` → `pretty=67115 …
   map=15280` + `.uplc.map` written.
6. `test_ad_datum_module_dim.exe` → 10/10 OK; `-only-test` indices 8
   and 9 → each `OK: Cases: 10 Skip: 9`.
7. A/B scratch worktree at `facfd5c8d` + new test file, `dune build
   -j 1` → exit 0; suite → `Failures: 2` (both new tests fail with
   the F2 defect / old message); worktree removed after.
8. `/tmp/ad-probe-two-dims.abas` at HEAD → `ok:` exit 0.
9. `test_qr_route_landing.exe` → 11/11 OK.
10. `dune test -j 1 --force` → exit 1; 17 distinct base signatures,
    set-identical to the fix-round log; 0 NEW / 0 missing; seeded
    GENERATED-PROPERTY-FAILED line once (tolerated constant).
11. `route_sweep.py --langs adabasic` → 154 HOLD / 0 IMPROVE /
    0 REGRESS, exit 0.
12. `shasum -a 256` five locked fixtures → identical to report pins;
    five protected route exits 0; locked-fixture check exit 1
    (E2218 at 10:43).
13. Trailer grep clean; no upstream; dispositions `[]`.

Round-1 F1 and F2 are resolved as required; F3/F4 recorded as
directed; F5 disclosed. No new findings at any severity. ACCEPT.

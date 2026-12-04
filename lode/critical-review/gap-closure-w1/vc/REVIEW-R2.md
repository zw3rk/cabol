# V-C lane round-2 review — gap-closure w1 (fix-round verification)

- worktree: `cabol-vc-gap01`, branch `family/vc-gap01`, HEAD `dcf81ab29`
- round-1 dossier: `208f337d6` (`lode/critical-review/gap-closure-w1/vc/REVIEW.md`, REJECT)
- fix round reviewed: `208f337d6..dcf81ab29` (3 commits: `11f583cc8` F1,
  `4996ad6fe` F2+F4, `dcf81ab29` report disclosure) — 4 files,
  +558/−29, of which the report is +185/−6
- controller rulings applied: `w1-revise.dwf.ts` LANES[0].rulings (read
  verbatim in the controller repo)
- reviewer: GLM-5.3 (gap-closure w1 round-2, fresh context)

## Verdict: ACCEPT

## Per-finding dispositions

### F1 (blocking, REJECT-grade) — five probes broken in the unbounded branch — VERIFIED FIXED

Fix (`11f583cc8`, `src/cps/transform_v3_helpers.ml`):

- `vc_count_value_assets`: `inner_one` (never bound before) and
  `outer_zero` (previously bound only after `TLet (outer_walker, …)`)
  are now bound in `TLet (inner_one, …)` / `TLet (outer_zero, …)`
  BEFORE `TLet (inner_walker, inner_fix, …)` / `TLet (outer_walker,
  outer_fix, …)` — matching the pre-existing
  `count_outputs_at_script_lookup` idiom (verified at
  `transform_v3_helpers.ml:3001–3008`: `TLet (one_v, …)` precedes
  `TLet (walker_fn, fix_term, …)`).
- `vc_count_side_at_script_with_asset`: `zero_v`'s `TLet` hoisted from
  between `TLet (walker_fn, fix_term, …)` and the application to before
  `extract_txinfo_field_cached`, i.e. before the `fix` term whose body
  references it.

The fix diff in the helpers contains nothing beyond these two binding
moves plus their comment (residual-line filter over
`git diff 208f337d6..HEAD -- src/cps/transform_v3_helpers.ml` is
empty).

Verified end-to-end by this reviewer, through the real CLI — 26 minimal
SPENDING programs (13 shapes: the 11 CALL names with the two
empty-literal lovelace spellings as separate cases, mirroring the
tests' own scaffolding), each compiled in BOTH configurations:

```
DUNE_CACHE=enabled direnv exec . dune exec cabol -- compile <prog> --output out.uplc
```

All 26 exit 0 (unbounded: cao/cai/cam/cwa/cwi/nth_in/nth_out/
sum_out_asset/sum_out_lov/sum_ref_asset/sum_ref_lov/sum_in_lov/
sum_out_lovp ×_unb — every previously-failing unbounded shape
included; bounded ×_bnd likewise). Real UPLC artifacts result (e.g.
`out_cao_unb.uplc` 31082 bytes, `(program 1.1.0 …)`). The round-1
defect is cured at the level it was found.

### F2 (blocking, mandatory) — compile-level test per new CALL name — VERIFIED FIXED, DEMANDED TESTS RUN

`4996ad6fe` adds 13 tests (`test_vc_compile_*`, registered in the
suite; 26 `vc_expect_compiles ~label:"…"` call sites — grep count 27
includes the definition at `test_call_cps.ml:8679`), each compiling
unbounded AND bounded: 26 full-pipeline compiles per suite run, exactly
as the report claims. The pipeline driven is
`Parse.parse_string → Transform.transform_program_with_locations →
Field_analysis.analyze_program → Backend.Compile.compile_from_cps`,
failing unless `outcome.artifacts = Some _`. I verified against
`src/cabol.ml:243–300` that this is the same pipeline the
`dune exec cabol -- compile` CLI drives (same transform, same field
analysis, same `compile_from_cps`, exit 1 on `None artifacts`); the
ruling's intent (end-to-end compile gate) is met, and I additionally
ran the literal CLI form above on all 26 programs myself.

I ran the suite: `dune exec -j 1 test/test_call_cps.exe` →
`Ran: 142 tests in: 1.06 seconds.` / `OK` (exit 0) = 115 pre-existing +
14 round-1 + 13 new, matching report §3.

Regression claim re-derived (report §3 "compile-gate regression
check"): in a throwaway worktree at the fixed tree with
`git show 208f337d6:src/cps/transform_v3_helpers.ml` restored over it
(the report's own method), the suite fails with exactly
`FAILED: Cases: 142 Tried: 142 Errors: 0 Failures: 5` and exactly the
five round-1 free variables:

```
test_vc_compile_cao_free: … Free variable in CPS (compiler bug): cao_pol_zero_20
test_vc_compile_cai_free: … cai_pol_zero_20
test_vc_compile_cam_free: … cam_pol_zero_20
test_vc_compile_cwa_free: … cwa_zero_7
test_vc_compile_cwi_free: … cwi_zero_7
```

(the round-1-reported `*_tok_one_7` twins sit behind the same walkers;
the first free variable aborts the compile). The F2 gate demonstrably
catches the F1 defect class — the round-1 blindness is cured, not just
the bug. Worktree removed after the check.

### F3 (minor, controller-side) — CU-045 corpus record drift — WAIVED PER RULING, CORRECTLY

Ruling: "F3 … is controller-side: only note it in the report, do not
touch corpus records." Report §6.10 notes it with the base-commit
attribution. The fix diff touches no corpus record
(`git diff --name-only 208f337d6..HEAD` = the 4 files only). No lane
action owed.

### F4 (minor) — located diagnostics didn't pin the column — VERIFIED FIXED

`vc_expect_located_error` gained an `expected_col` parameter and a new
`assert_equal … loc.Cabol_common.Ast.col_start`; all 11 malformed-use
call sites went `18` → `18 8` (raw 0-based field; the printed
1-based `vc_malformed.cabol:18:9` is the same position, as the report
§6.9 states). The 13 deleted lines in `test_call_cps.ml` are exactly
this mechanical signature extension — no assertion was removed or
loosened (every hunk inspected). Suite green including
`test_vc_located_diagnostics`.

### Ruling's disclosure demand (the REJECT trigger) — SATISFIED

The report now leads with the explicit disclosure block (VC-REPORT.md
top blockquote + §6.7): the five broken unbounded walkers, the failing
commands with the reviewer-reported free variables as history, the
binding-order root cause, the fix commit, and the verification; §2's
semantics table is accurate for the fixed tree (backed by my 26 CLI
compiles), and §5's retirement claim now rests on the compile-level
gate. This is the honesty correction the ruling demanded.

## Law-compliance checks (run by this reviewer at HEAD `dcf81ab29`)

- **ACL**: fix round touches exactly
  `src/cps/transform_v3_helpers.ml`, `test/test_call_cps.ml`,
  `test/dune`, `lanes/VC-REPORT.md`. The first two and the report are
  inside WO-VC's ACL. `test/dune` was outside the WO letter when
  edited, but was fully disclosed by the worker (report §1 + §6.8,
  with rejected alternatives and a revert-impact analysis) and has
  since been RATIFIED by the controller: WO-VC's ACL gained
  "`test/dune` (controller ratification 2026-10-03, revise round …)"
  in controller commit `157364c6d`. Under "WO-ACL plus any
  controller-ruled amendment" the path is covered. The whole lane
  otherwise touches only `src/cps/transform.ml`,
  `transform_v3_helpers.{ml,mli}` (in-ACL), the two test files, the
  report, and the round-1 dossier commit. Ledgers, `corpus-idiomatic/`,
  `examples/corpus-idiomatic/`, `test/family/locked_fc01/`,
  `flake.nix`, and `work-orders/` untouched
  (`git diff 0de2afb39..HEAD -- …/work-orders/` → 0 lines; WO-VC not
  self-amended by the lane).
- **Additive-only**: the whole-lane diff
  (`0de2afb39..HEAD`, +3347/−0 across pure-addition files) contains
  exactly ONE deleted line — the `test/dune` `(libraries …)` line,
  replaced by itself plus `cabol_backend` (the ratified change). No
  parser/grammar file touched; the fix round does not touch
  `transform.ml`; no existing name, arity, or lowering modified.
- **No weakened tests**: test diffs are extensions (the 13 deletions
  are the F4 signature change, verified hunk-by-hunk; zero assertion
  removals).
- **Fixture pins** (run at HEAD):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

  identical to the report §4 and the round-1 pins. Route commands all
  exit 1 as recorded — `cabol -- parse` 1, `pascard -- parse` 1,
  `adabasic -- parse` 1, `karda -- check` 1, `cardalog -- check` 1 —
  and the cabol diagnostic tail matches §4 verbatim:

```
  10 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
```

- **Commits**: 3 fix commits, plain messages, full bodies inspected —
  no `Co-authored-by:`/attribution trailers. Branch
  `family/vc-gap01` has no upstream
  (`git rev-parse --abbrev-ref family/vc-gap01@{upstream}` → fatal) —
  never pushed. Working tree clean before this dossier.
- **No reachable corpus delta**: grep over `examples/` +
  `test/contracts/` for all 11 new CALL names → 0 occurrences
  (re-run this round), so the golden/compile-examples corpus cannot
  exercise the new surface — consistent with the identical gate
  results below.

## Report accuracy spot-checks (quantitative claims re-derived)

1. `test_call_cps` → `Ran: 142 tests … OK` — re-derived exactly (ran
   it; 115+14+13 = 142).
2. `test_call_statement` → `Ran: 4 tests … OK` — re-derived exactly.
3. Compile-gate regression: pre-fix helpers → exactly 5 failures with
   the five reported free variables — re-derived exactly (above).
4. `make test-golden-uplc` → exit 2 with exactly one mismatch, `FAIL
   always_accept - UPLC differs from golden`, `[Makefile:602:
   test-golden-uplc] Error 1` — re-derived exactly (grep count of
   "differs from golden" = 1).
5. `make compile-examples` → exit 2, `examples: 92 passed, 160
   failed` — re-derived exactly.
6. Full `dune test -j 1` → exit 1 with the 7 named failing executables
   (`test_constant_provenance`, `test_cps_producer_seams`,
   `test_threshold_v2`, `test_flagship_envelope`,
   `test_a4g_fc05_residual`, `test_blaster_theorem_keywords`,
   `test_pascard_pc03_installed_api`) — re-derived exactly, AND the 13
   failing signatures from my run are identical to the controller's
   `base-test-failures.txt` record (commit `157364c6d`): **no NEW
   failing signature**, which is the merge gate's criterion.
   `test_driver_d2` and `test_l4_public_compile` passed in my run, as
   the report claims for its run.

No false claim found. One tally I could not independently reproduce:
the report's "48 test executables OK" (round 1 had claimed "74 OK")
— dune suppresses passing-suite output, so the OK-executable count
depends on the author's tally method and is not recoverable from my
capture; the load-bearing parts (exit code, failing set, no-new-
signature) all re-derive exactly. Recording as a reporting nit, not a
finding of dishonesty: nothing checkable is false, and the controller's
merge gate now checks the failure set mechanically.

## New findings

1. (informational, no action) The `test/dune` stanza edit was made
   before its ACL ratification existed — a COMMON-LAWS letter
   deviation at edit time ("a finding for your report, not an edit").
   Mitigations, all verified: it is one additive word in a build file
   (no never-touch path), it was disclosed prominently with
   alternatives-rejected analysis and a ratification request, it is
   required by the controller's own mandatory F2 ruling, and the
   controller has since ratified it in WO-VC (commit `157364c6d`).
   Recorded so the merge record shows the ratification was informed.
2. (informational, no action) Report §3's "48 test executables OK"
   count is not independently re-derivable from a standard capture
   (see spot-check 6); the failure-side numbers all verify exactly.

No blocking new findings. No scope creep: the fix round's 4 files map
one-to-one onto findings F1 (helpers), F2/F4 (tests + the ratified
dune enabler), and the ruling's disclosure demand (report).

## Checks run (commands + tails)

1. `git -C cabol-vc-gap01 log --oneline -- …/vc/REVIEW.md` → round-1
   dossier commit `208f337d6`; fix commits `11f583cc8`, `4996ad6fe`,
   `dcf81ab29` identified as the round-2 range.
2. `git diff --name-only/--numstat 208f337d6..HEAD` → 4 files,
   +558/−29; `git diff 0de2afb39..HEAD` whole-lane numstat and
   deleted-line scan → exactly one deleted line (test/dune libraries
   line).
3. `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
4. `DUNE_CACHE=enabled direnv exec . dune exec -j 1
   test/test_call_cps.exe` → `Ran: 142 tests in: 1.06 seconds.` `OK`.
5. `DUNE_CACHE=enabled direnv exec . dune exec -j 1
   test/test_call_statement.exe` → `Ran: 4 tests in: 0.17 seconds.`
   `OK`.
6. 26 × `DUNE_CACHE=enabled direnv exec . dune exec cabol -- compile
   <probe>.cabol --output <out>.uplc` (13 shapes × unbounded/bounded,
   /tmp/vc-r2-probes/progs, scaffolding mirroring the tests') → all
   exit 0; artifacts non-empty UPLC.
7. Regression re-derivation in a temp worktree (fixed tree +
   `208f337d6` helpers): suite → `FAILED: Cases: 142 … Failures: 5`
   with exactly cao/cai/cam_pol_zero_20, cwa/cwi_zero_7; worktree
   removed, `git worktree prune` run.
8. COMMON-LAWS fixture pin check: 5 digests (quoted above) + 5 route
   commands (all exit 1) + cabol diagnostic tail (quoted above).
9. `DUNE_CACHE=enabled direnv exec . make test-golden-uplc` → exit 2,
   one `always_accept - UPLC differs from golden`,
   `make: *** [Makefile:602: test-golden-uplc] Error 1`.
10. `DUNE_CACHE=enabled direnv exec . make compile-examples` → exit 2,
    `examples: 92 passed, 160 failed` (✗ set dominated by the
    documented pre-lock route-rejection corpus).
11. `DUNE_CACHE=enabled direnv exec . dune test -j 1` (full suite) →
    exit 1; 7 failing executables exactly as the report names; failing
    signatures identical to the controller's
    `base-test-failures.txt` (no new signature).
12. greps: 26 `vc_expect_compiles` call sites (13 registrations × 2
    configurations; count 27 includes the definition); 0 occurrences
    of any new CALL name under `examples/` + `test/contracts/`;
    WO-VC unamended by the lane; no upstream on the branch.

## Recommendation to the controller

ACCEPT and merge. All four round-1 findings are resolved exactly per
the rulings (F1/F2/F4 fixed with real, re-run tests; F3 correctly
waived controller-side), the REJECT-trigger non-disclosure is now an
explicit, verifiable disclosure, the F2 gate provably catches the F1
defect class, and every quantitative claim I could check re-derived
exactly — including no-new-failing-signature against the base record.
The two informational notes above need no code action; the `test/dune`
ratification is already recorded in WO-VC.

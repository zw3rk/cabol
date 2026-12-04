verdict: ACCEPT

# L2A round-2 focused re-review — residual-closure R1, cardalog

Scope: the two fix commits beyond the round-1 dossier (`48e2e23e8`,
`9dbb8d67c`) against the three REVISE findings in
`lode/critical-review/residual-closure-r1/l2a/REVIEW.md` (commit
`381f66143`), plus an independent rerun of the lane's gates. Reviewed at
`family/l2a-res01` HEAD `9dbb8d67cfa1e017b5cc669b42bdc40989c41176`,
worktree `/Users/angerman/Projects/zw3rk/cabol-l2a-res01`. I am not the
author and not the round-1 reviewer; every check below was run by me,
serialized (`-j 1`, one dune invocation at a time), this session.

## Finding 1 (blocking) — digest re-pin: FIXED

- **Diff is minimal and non-weakening.** `git show 48e2e23e8` touches
  only `test/cardalog/test_ox_h11_installed_client.ml` (+10/−2): the two
  removed lines are the old comment tail + the old pin
  `("locked_surface.mli", "a9425f99…")`; the ten added lines are nine
  provenance-comment lines + the new pin
  `("locked_surface.mli", "9674a8389e494d5047a56653ebe00b05")`. The
  comparison itself is untouched: still
  `assert_equal ~msg:(filename ^ " baseline interface digest") expected_digest
  (Digest.to_hex (Digest.string baseline_text))`
  (test/cardalog/test_ox_h11_installed_client.ml:570-571), and
  `locked_surface.mli` still flows through the unstripped `else text`
  branch — an exact full-file digest pin, not an approved-addition
  pattern. Same strength as before, exactly the `7df9a6c5d` re-pin
  precedent.
- **Digest independently derived.** `md5 -q src/cardalog/locked_surface.mli`
  at HEAD → `9674a8389e494d5047a56653ebe00b05` = the pin. Through the
  test's own pipeline: `rm -rf _build/install/default/lib/cabol/cardalog`
  then `DUNE_CACHE=enabled direnv exec . dune build @install -j 1` (exit 0),
  `md5 -q _build/install/default/lib/cabol/cardalog/locked_surface.mli`
  → `9674a8389e494d5047a56653ebe00b05`. Source = installed = pin.
- **Test green under force.**
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog`
  → exit 0 (log `/tmp/rev2-l2a-cardalog-forced.log`); direct
  `dune exec --force test/cardalog/test_ox_h11_installed_client.exe` →
  `Ran: 2 tests … OK`. `ox-h11-installed-client:1` is ABSENT from my
  full-tree forced failure set (below). The round-1 NEW signature is gone.

## Finding 2 (minor) — dispositions positions: FIXED

`L2A-dispositions.json` now cites CU-032 count at 80:5, CU-040
count+sum at 146:5+148:5, CU-144 count at 108:5 (CU-214 233:5 was already
correct). I ran `dune exec cardalog -- check` on all four artifacts
myself — exit 0 ×4, and the manifests record exactly:
`"aggregates":[{"goal":"count","relation":"owner_signed/2","line":80,"column":5}]` (CU-032);
`count tx_output/2 146:5` + `sum tx_output/2 148:5` (CU-040);
`count multisig_present/2 108:5` (CU-144);
`count tx_output/2 233:5` (CU-214). Positions match the artifact state
being accepted.

## Finding 3 (minor) — register proposal: FIXED

`L2A-REPORT.md` §register proposal now states the exemption is
**single-produce** ("each declared Out head variable may be the result of
at most one aggregate goal in the clause; a second aggregate producing
into the same head variable is NOT sanctioned by this law"), records the
checker's unconditional `head_out_vars` exemption
(`src/cardalog/locked_surface.ml:1360`, the `twice(N) :- count, count`
shape) as current laxity routed to the lowering stage, and adds the
`twofold` DON'T counter-example. I read the checker: line 1360
(`StringSet.mem name env.bound && not (StringSet.mem name head_out_vars)`)
does exempt head Out vars unconditionally — the laxity record is
accurate, and the proposal no longer blesses double-produce. Text-only;
no src change (consistent with the R1 disposition: non-executing,
checker tightening routed forward).

## Honesty correction — mechanism named: FIXED

Both corrected sections in `L2A-REPORT.md` (the "no FAILED/Error lines"
claim and the "EXACTLY the 17 … 17 = 17" claim) name the actual
mechanism — a NON-forced `dune test` replaying cached green results so
the run "could not witness a failure" — and are replaced by forced-rerun
evidence. My own first-round predecessor's observation (a non-forced run
exiting 0 all-cached) matches this mechanism. Not just new numbers: the
cause is recorded.

## Full-tree failure-set gate (my own forced run)

`DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (serialized,
background, log `/tmp/rev2-l2a-fulltree.log`) → exit 1. Normalized
`suite:case` signature set (from the OUnit `Error:` lines):

- **All 17 base signatures reproduce** (a4g-fc05-residual:12,
  adabasic-installed-api:{0,1,8}, constant provenance:{6,7}, CPS producer
  seams:{0,1,10,11,12,13}, flagship-envelope:5, lsp_compile_helper:5,
  pascard-pc03-installed-api:0, test_blaster_theorem_keywords:2,
  threshold-v2:15).
- **`ox-h11-installed-client:1` absent** — finding 1 confirmed fixed at
  tree scale.
- Two extras beyond base, both discriminated as flakes by standalone
  rerun per the campaign law (one rerun discriminates; both reran clean):
  - `driver-d2:29` "child signal is evidence error" — mechanism shown in
    log: `route-timeout: r000: route exceeded 1.000 seconds` (a 1s
    wall-clock timeout). Standalone `dune test -j 1 --force
    test/family_driver`: one rerun failed a DIFFERENT case (`driver-d2:2`,
    same route-timeout), then two consecutive clean reruns (58/50/27
    cases, no FAILED). Timing flake; the campaign scheduling law
    explicitly classes contended timing runs as inconclusive pending
    rerun.
  - `reg-c07-lexer-columns:16` "FIX3: preprocessed PARSE-004 …" — the
    known collision-sensitive controller-tree suite. Observed across six
    runs this session: full-tree :16 line (expected 9 got 0); standalone:
    col 34 vs 11, clean, clean, :16 line 9 vs 0. Varying case/assertion
    per run = non-deterministic; two clean standalone reruns discriminate
    it. No concurrent dune process and no leftover
    `/tmp/reg-c07-fix3.cabol` during my reruns, so the flake fires even
    isolated — worth a controller look, but it is outside this lane's
    diff surface (see below) and predates/postdates the lane
    independently of it (the fix worker's run-1 extras were Equivalence
    Tests:3 + reg-c07-lexer-columns:15; mine were driver-d2:29 +
    reg-c07:16 — run-varying, not lane-caused).
- Observation for the controller (not a failing signature, no action for
  this lane): `test/property`'s stdout printed
  `GENERATED-PROPERTY-FAILED property=generated-model-invalid-renderers
  … Failure("officialIrSourceJsonCandidateCircuits expected [], got
  [lookup_balance]")` while the suite itself finished `Ran: 2 tests … OK`
  in dune's accounting.
- **Lane diff surface check:** `git diff --name-only c28eeb4ee..HEAD`
  touches only `src/cardalog/`, `test/cardalog/`, the four owned artifact
  units (`CU-032/040/144/214` `.clog`+VERIFICATION+LIMITATIONS), and
  `lode/` — neither flaky suite (`test/family_driver`,
  `test/reg_C07_lexer_columns.ml`) nor `test/property` is in the lane
  diff. Both fix commits carry no attribution trailers.

## Other gates re-verified (unchanged from R1's passing set)

- **Locked fixture pins:** all five sha256 in
  `test/family/locked_fc01/manifest.json` match byte-identically
  (programmatic check, ALL PINS BYTE-IDENTICAL); `git status` on the
  fixture dir clean.
- **Five locked routes:** `cabol parse` 0, `pascard parse` 0,
  `adabasic parse` 0, `karda check` 0, `cardalog check` 0 on
  `test/family/locked_fc01/family_vesting_claim.*`.
- **Route sweep:** `python3 scripts/test/family/route_sweep.py --langs
  cardalog` → `sweep: 154 rows HOLD 150 IMPROVE 4 REGRESS 0`; per-row
  JSON (`--out`) confirms the 4 IMPROVE rows are exactly this lane's
  units (CU-032, CU-040, CU-144, CU-214 .clog, all exit 0).

## Verdict reasoning

The blocking finding is fixed exactly per the established re-pin
procedure, verified by my own digest derivation through the test's own
pipeline and by forced tree/cardalog runs in which the round-1 NEW
signature is gone while all 17 base signatures reproduce; the two extras
in my forced run are outside the lane diff and discriminate as flakes on
rerun (timing timeout; known collision-sensitive suite). Both minor
findings are fixed and re-verified against live route output and the
actual checker code. The report's false claims are corrected with the
causal mechanism, not just replaced numbers. Nothing blocks ACCEPT.

reviewer: GLM-5.3 (residual-closure r1 L2A round-2 focused re-review, fresh context)

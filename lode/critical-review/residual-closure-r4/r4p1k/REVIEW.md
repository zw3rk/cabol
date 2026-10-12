verdict: ACCEPT

# R4P1K lane review — karda parameter spelling (KRD-29)

reviewer: GLM-5.3 (residual-closure r4 P1 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-r4p1k-res01`, branch
`family/r4p1k-res01`, range `0412c7034..HEAD` (051951ea8). Report claim:
**shipped** — KRD-29 exists with applied-instance value semantics. Every
executable claim below was re-run by me in this session unless marked
"not run". Nothing was edited in the implementation.

## Findings

1. **[ACCEPT-blocking: none — claim verified true] The shipped outcome is
   real.** The spelling `params:`name` exists end-to-end with
   applied-instance value semantics: parse (`src/karda/syntax.ml:953`
   `parse_params_line`; dispatch guard `starts_with_params_block`
   `src/karda/syntax.ml:1043`), typing (`Checked_param` typed Scalar
   Integer, `src/karda/typed.ml:103`; the KARD-E2007 name law
   `src/karda/typed.ml:1234-1330`), lowering (`AParam` →
   `PUnIData` on the leading binder, `src/karda/value_view.ml:1528-1536`),
   seam wiring (`?params_sidecar` through `compile_auto` → `compile_body` →
   `compile_without_header{_impl,_located}` → `compile_located_common`,
   `src/karda/surface.ml:2317,3045-3135,3194-3330`; `Value_view.compile`
   threads `Backend_config.script_params` and
   `Apply_params.parse_and_bind`, `src/karda/value_view.ml:1744-1860`),
   and the CLI (`--params SIDECAR` on the legacy grammar
   `src/karda/karda_main.ml:1120-1123`; honesty gates on eval/cost
   `src/karda/karda_main.ml:870-880,938-947` and the public profile
   `src/karda/karda_main.ml:605-612`). My own CLI runs: `compile --params`
   exits 0 and publishes `(lam ctx_1 … (con data (i 100)) … unIData)`
   (applied constant, only ctx remains); no sidecar exits 0 with the
   curried `(lam minimum_0 (lam ctx_1 …` audit form plus the
   `BE-PARAM-AUDIT` not-deployable warning on stderr; `eval` and `cost`
   exit 3 naming the law; a wrong-name sidecar exits 1 with
   `BE-PARAM-NAME] sidecar parameter 0 names unknown parameter wrong; the
   artifact declares: minimum` carrying `wrong.sidecar.json:1`;
   `--params` with `--flagship fc05` exits 1 with the explicit refusal.
   The lane's suite `test/karda/test_params_spelling.ml` (21 tests) — the
   sidecar value flips the verdict through `Eval_reference` on concrete
   ScriptContexts (minimum=100 accepts a 150-lovelace output, minimum=200
   rejects), two parameters apply left-to-right (each entry flips exactly
   its own leg), non-integer Data (`4101`) rejects fail-closed at unIData,
   same sidecar byte-identical / different value re-hashes both the
   instance fingerprint and the params digest, applied instance keeps only
   `ctx`, audit form keeps the curried binder with `params_mode = audit`.
2. **SUB-PARAM-1 end-to-end verified.** Binder-order law:
   `Cps_builder.program ~params:(declared_params @ ["ctx"])`
   (`src/karda/value_view.ml:1760-1762`) — parameters are LEADING binders
   and application removes them (SUB-PARAM-1 at
   `lode/language-family/corpus-translation-2026-09-17/STYLE-GUIDE.md:2129`);
   the two-param test proves left-to-right application. Hash-after-apply:
   the applied artifact's `build_fingerprint`/`params_digest` differ per
   sidecar value while same-sidecar compiles are byte-identical (determinism
   test, green in my run). DATA-only channel: the sidecar is raw Plutus
   Data parsed by the P0 substrate (`src/backend/apply_params.mli`,
   untouched by this lane — diff range is 100% under `src/karda/`,
   `test/karda/`, plus the report). FAM-2 untouched: a declared parameter
   is typed Integer and consumed only through `unIData` at comparisons;
   no identity-derivation path exists on the route, and the substrate's
   FAM-2 wall (`apply_params.mli` header) is unchanged.
3. **Additive-only proven at artifact level, not just asserted.** I built
   the fork base `0412c7034` in a throwaway worktree (shared DUNE_CACHE)
   and compared: (a) `params: [1; 2]` produces the IDENTICAL diagnostic
   (`KARD-E2213 line 1, column 1-line 1, column 18`) and exit at base and
   HEAD; (b) the new block spelling `params:`minimum` was a PARSE ERROR
   at base (`karda syntax line 2, column 9: expected an expression`) —
   no previously-parsing program changes parse shape; (c) two param-free
   programs (a value-view source and the locked
   `family_vesting_claim.karda`) compile BYTE-IDENTICAL at base vs HEAD
   (sha256 `6e70e13c…` / `d39ff48d…` equal on both sides). The karda
   sweep over the 154 locked rows: `HOLD 154 IMPROVE 0 REGRESS 0`.
4. **Route-ownership law prevents the silently-dropped-parameters defect
   class.** A params block claims the value-view route before any
   classifier (`src/karda/surface.ml:2221-2232,2245-2248`), the family
   recogniser declines it (`src/karda/surface.ml:2544-2552`), and the
   Expected-flagship arms refuse it with route-miss
   (`src/karda/surface.ml:2958-2982,2989-2996`). The host IR evaluator
   refuses `Param` with KARD-E2213 (`src/karda/array_ir.ml:784-786`) and
   the teaching evaluator refuses a declared-params program
   (`src/karda/reference.ml:1129-1138`) — no silent fallback anywhere.
5. **Exact-position diagnostics verified by re-run.** Duplicate parameter
   name: `KARD-E2007 line 2, column 17-line 2, column 24: duplicate
   parameter name 'ceiling'` — the SECOND occurrence's own span (test
   comment at `test/karda/test_params_spelling.ml:380` says column 17;
   confirmed). Empty block: `karda syntax line 2, column 8: expected a
   parameter name after `` ` `` — located, though code-less (see finding
   9). Sidecar refusals carry the sidecar filename and line through the
   CLI (`wrong.sidecar.json:1`, my run).
6. **Pinned-test changes are exactly the sanctioned additive-convention
   capability flips, disclosed with before/after.** The fl-w2
   installed-client pins re-pin `Surface.compile_auto` /
   `compile_without_header` to the extended type by ADDING the optional
   `?params_sidecar:string * string` label
   (`test/karda/clients/ox_fl_w2_api_compat_client.ml:45-56,79-90`,
   `test/karda/clients/ox_fl_w2_compile_located_client.ml:14-25`) — every
   existing labeled arg and the exception contract kept; this is the
   flip class the review brief itself names as sanctioned.
   `test/karda/installed_api_baseline.json` refreshes the md5 digests of
   the five extended `.mli`s (all five verified equal to the actual files
   by me: `494307f2…`,`25e95bf9…`,`5be1d7a9…`,`81e6f5a3…`,`160a9fd4…`)
   and adds `source_declares_params` to `allowed_additive_vals`
   (additive; no vals removed). Disclosed in report §7 with commits
   `bcc694b74` + `a8f912bdd`; the incident story (run-1
   `fl-w2-installed-client:{0,1,8}`) matches the committed tree, and my
   full run at final HEAD has ZERO fl-w2 hits. No refusal pin was
   touched; no behavioral assertion was weakened anywhere in the diff
   (sibling test files gained only exhaustiveness match arms:
   `test_fc03_residual.ml:112`, `test_fc05_residual.ml:85`,
   `test_k1a_serializer_core.ml:44,101`,
   `test_k1b_semantic_specialization.ml:210,250,260,272`,
   `test_karda.ml:439,6872`, `test_ox_single_route_internal.ml:413`).
7. **Failure-set gate PASS (my run).** `DUNE_CACHE=enabled direnv exec .
   dune test -j 1` (full suite, run 1): normalized failing-signature set
   = EXACTLY the 17 signatures of
   `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`
   (0 NEW, 0 MISSING, 0 driver-d2/d3 flakes in my run — cleaner than the
   worker's contention-shaped runs; no rerun needed to discriminate
   flakes since none appeared).
8. **`test_generated_properties` line: pre-existence independently
   proven, with one wording error in the report.** The printed
   `GENERATED-PROPERTY-FAILED property=generated-model-invalid-renderers
   seed=51888 … expected [], got [lookup_balance]` appeared in my full
   run; I re-ran `test/property/test_generated_properties.exe` at the
   dispatch base `0412c7034` (throwaway worktree) and it reproduces the
   IDENTICAL line and seed — pre-existing, not a lane signature (it is
   invisible to the campaign's `^Error:` signature instrument either
   way). **Inaccuracy:** report §7 says the suite "records NO failing
   OUnit case and exits 0" — the "no failing OUnit case" part is true,
   but the executable exits **1** (uncaught
   `Failure("officialIrSourceJsonCandidateCircuits …")`), at base and at
   HEAD alike. Severity: minor (report accuracy); classification
   unchanged — a base-record gap for the controller, not a lane defect.
9. **Minor report blemish — semantics table code for the empty block.**
   Report §3's table says "empty block KARD-E2000 (parser)"; the actual
   refusal is a code-less parse error ("karda syntax …: expected a
   parameter name after `` ` ``", my run), as §4's own bullet correctly
   states. Severity: cosmetic; no KARD-E2000 is emitted. Related
   cosmetics: a long whitespace run inside the
   `src/karda/reference.ml:1135` message string, and the odd re-indent
   of `audit_lowerable` (`src/karda/array_ir.ml:220-238`).
10. **`declared_params_exn` has no caller** (`src/karda/syntax.ml:1488`;
    exported in `syntax.mli:169`, referenced nowhere else in src or
    tests). It is a documented defensive belt for routes that skip the
    checker; as shipped it is unused public surface inside the disclosed
    digest refresh. Severity: info.
11. **Register proposal correct.** REGISTER PROPOSAL present (report
    §"REGISTER PROPOSAL"), numbered KRD-29; verified free at the fork
    (`sections/karda.md` tail is KRD-28) and at controller HEAD
    `affc708fe` (0 occurrences of KRD-29 in `sections/karda.md` and
    `STYLE-GUIDE.md`); other-language tails at the fork match the wave's
    stated tails (CBL-40, PAS-25, ABA-34, CLG-27). The proposal cites
    SUB-PARAM-1 and ships a DO/DON'T pair consistent with the code.
    Note: the WO's register path is `sections/karda.md`, not the
    `karda.md.md` spelling in my brief.
12. **ACL excursions ruled (all four named): NOT PRESENT in this lane's
    range — N/A for R4P1K.** Verified per path with
    `git diff --name-only 0412c7034..HEAD -- <path>` = 0 changed files
    for `src/common/ast.ml{,i}`, `src/batch_compile.ml`, `src/cabol.ml`,
    `src/cli_args.ml{,i}`, `src/cli_support.ml`,
    `examples/pascard/ox_e10_parse_api_client.ml`, and the root
    `Makefile`; `test/golden/params/cardalog_min_total_25.{uplc,sidecar.json}`
    exist at neither base nor HEAD here (R4P1L's own worktree). The whole
    R4P1K diff contains ZERO files outside `src/karda/`, `test/karda/`,
    and `lanes/R4P1K-REPORT.md` (non-ACL count 0). Ruling: accept as
    in-ACL-by-construction for this lane; each named excursion is part
    of its own sibling lane's diff (sanctioned for R4P1C by the fork
    commit's own WO-ACL extension, which I read at
    `work-orders/WO-R4P1K.md`'s controller context) and must be ruled by
    that lane's reviewer against its own WO — nothing here for R4P1K to
    accept or reject, and no undisclosed excursion exists in this range.
13. **Law compliance (COMMON-LAWS).** Fixture pins byte-identical at HEAD
    (`shasum -a 256` = the report's five recorded values, e.g.
    `ad279f33… family_vesting_claim.karda`); the five locked-fixture
    routes all exit 0 at HEAD (`cabol/pascard/adabasic parse`,
    `karda/cardalog check`, via the installed binary names — my first
    attempt used a wrong executable path and failed for
    invocation reasons only). Corpus ledgers untouched (diff has no
    corpus files; R4-P1 owns no rows — dispositions N/A per the WO).
    Commits: plain author "Moritz Angermann", no Co-authored-by or other
    trailers (inspected `git log --format='%h|%an|%ae|%b'` for the whole
    range); branch has no upstream (never pushed).

## Checks I ran (commands + output tails)

- `git diff --stat 0412c7034..HEAD` — 39 files, all under `src/karda/`,
  `test/karda/`, `lanes/R4P1K-REPORT.md`; non-ACL file count 0.
- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune exec -j 1 --
  test/karda/test_params_spelling.exe` → `Ran: 21 tests in: 0.41
  seconds. OK`.
- `DUNE_CACHE=enabled direnv exec . dune runtest -j 1 --force test/karda`
  → exit 0, 80 `Ran:`/`OK` pairs (whole karda package incl. the fl-w2
  installed-client suites).
- Full gate: `DUNE_CACHE=enabled direnv exec . dune test -j 1` →
  normalized failing set 17/17 == base (`run1 signatures: 17 ; base: 17`,
  NEW empty, MISSING empty, driver failures 0). No rerun required — zero
  flakes in run 1.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` → the
  five report-recorded values.
- Five locked-fixture routes via installed binaries → `exit=0` ×5.
- `python3 scripts/test/family/route_sweep.py --langs karda` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`.
- Base worktree at `0412c7034` (since removed): `params:`minimum`
  parse error at base; `params: [1; 2]` identical KARD-E2213 at
  base/HEAD; param-free compiles byte-identical (cmp + sha256);
  `test_generated_properties.exe` reproduces the seed-51888 failure line
  at base (exit 1).
- CLI (real `karda_main.exe`, my spawns): applied exit 0 + `(con data
  (i 100))` + `(lam ctx_1`; audit exit 0 + `BE-PARAM-AUDIT` warning +
  `(lam minimum_0`; eval exit 3; cost exit 3; wrong-name sidecar exit 1
  + `BE-PARAM-NAME` + `wrong.sidecar.json:1`; fc05+`--params` exit 1.
- `ps -axo pid,etime,command | grep -E '[t]est_driver'` → one live
  `test_driver_d2.exe` (pid 95251) whose cwd is
  `/Users/angerman/Projects/zw3rk/cabol-r4p1l-res01/_build/...` — the
  R4P1L sibling lane's concurrent run, NOT this lane; no orphaned
  process from R4P1K's scratch runs exists.
- Register: fork and controller-HEAD greps as in finding 11.

## Verdict rationale

The claimed outcome (shipped, with the SUB-PARAM-1 posture: applied
instance is the only deployable artifact, audit form warns and is never
silent, values only from the sidecar, DATA-only, FAM-2 untouched) is
true at the value level and I re-proved every leg of it myself. The
failure-set gate passes 17/17 with 0 NEW. The only findings are minor
report-accuracy blemishes (findings 8, 9) and informational notes (10,
12) — none hides a limitation, weakens an assertion, or misrepresents
the artifact; the one factual misstatement ("exits 0") concerns a
pre-existing, non-lane suite whose pre-existence the report proved and I
re-proved. ACCEPT.

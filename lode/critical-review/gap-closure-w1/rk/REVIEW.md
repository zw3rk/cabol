# R-K lane review — gap-closure W1 (karda redeemer payload binding)

reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-rk-gap01`, branch `family/rk-gap01`,
diff range `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19..HEAD` (3 commits:
`42085a91e`, `84f6f3883`, `82cdbf6a8`). Reviewed against
`work-orders/COMMON-LAWS.md`, `work-orders/WO-RK.md`, the full diff, the karda
style-guide register, and the author's `lanes/RK-REPORT.md`.

## Verdict: **ACCEPT**

Four minor findings, none blocking; every claim in the author's report that I
re-derived checked out, including both admitted limitations.

## A. Law compliance — PASS

- **ACL surface.** `git diff --name-only 0de2afb39..HEAD` yields exactly seven
  files: `src/karda/constr_case_impl.ml`, `src/karda/constr_dispatch.ml`,
  `src/karda/constr_dispatch.mli`, `test/karda/dune`,
  `test/karda/installed_api_baseline.json`, `test/karda/test_karda_rk_payload.ml`
  (new), `lode/language-family/gap-closure-2026-10-03/lanes/RK-REPORT.md`. All
  inside WO-ACL (`src/karda/`, `test/karda/`, report path) — no ACL amendments
  were needed and none are claimed; the report carries no amendments entry,
  correctly. Campaign ledgers, `examples/corpus-idiomatic/`,
  `test/family/locked_fc01/`, `flake.nix`: untouched (name-only diff filtered —
  only the report path under `lode/`).
- **Fixture bytes.** I ran the COMMON-LAWS digest command myself; all five
  match the report's recorded values byte-for-byte:
  `family_vesting_claim.cabol e04afa5e…79e3c`, `.pascard 3a8ae2ce…36196`,
  `.abas 964b9604…49d9`, `.karda ad279f33…6153`, `.clog a806be07…2ff5`.
  Working tree clean; last commit touching `test/family/locked_fc01/` is
  `8199b90a8`, an ancestor of the diff base (pre-lane).
- **Fixture routes.** I ran all five route commands via the worktree's built
  CLIs (`./_build/install/default/bin/<fe> …`): cabol parse → exit 1
  `[CABOL-SYNTAX-ERROR] …cabol:10:36`; pascard parse → exit 1
  `[PASC-E2001] …:2:5`; adabasic parse → exit 1 `[ABAS-E2101] …:2:1`;
  karda check → exit 1 `karda syntax line 1, column 1-line 1, column 1:
  unexpected character`; cardalog check → exit 1 `CLOG-LC2-E-PARSE …:1:33 …
  invalid character '['`. All five byte-match the recorded baseline and the
  report's §4 table.
- **Commits.** `git log --format='%(trailers)'` empty for all three commits;
  bodies grepped for `Co-authored|Generated-by|Assisted-by` — no matches. No
  tags point at any lane commit. `git remote -v` is empty (no push possible;
  branch local-only).
- **Baseline-json update is legitimate.** `test/karda/installed_api_baseline.json`
  changes only `constr_dispatch.mli`'s digest to `c05b7a0dfc831c82803293163f26193e`;
  I computed `md5 -q src/karda/constr_dispatch.mli` → the same value (mechanical
  refresh for the mli the lane legitimately extended). The byte-frozen
  `test/karda/fl_w2_api_baseline/` snapshots contain exactly
  `array_live.mli family_policy.mli narrowing.mli script_argument.mli surface.mli`
  — `constr_dispatch.mli` is not frozen, confirming the report's §6.4 account
  of the designed update path. No test assertion was weakened (dune diff is
  additive registration of `test_karda_rk_payload`).

## B. Additive-only — PASS

- **No grammar production changed.** The whole extension lives in the arm
  analysis of already-parseable `=` conjuncts: `src/karda/constr_case_impl.ml:806-831`
  installs the payload classifier only inside the `Equality_each` fallback that
  previously *always* refused with `unsupported equality conjunct in Constr arm
  (only sha256 preimage = datum digest is lowered)`. Spellings with no
  redeemer payload side keep that refusal verbatim
  (`constr_case_impl.ml:828-831`), and the untouched, green
  `test/karda/test_constr_case_review.ml:482-485` pins exactly that message and
  span (line 14, col 10–37) for the datum-datum case. The four pre-existing op
  shapes are matched before the new case; their lowering is untouched.
  No positional renumbering anywhere in the diff.
- **Corpus spot-checks (4 karda units, run myself with true exit codes).**
  `CU-001` → exit 1 `karda vector: empty`; `CU-005`, `CU-013`, `CU-016` →
  exit 1 `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
  All four match each unit's `VERIFICATION.md` `## karda` baseline
  (parse-rejected-route-prelock) exactly.
- **Check-positive route is additive.** I ran `karda check` (install-bin CLI)
  on a new-form program: `ok: rkrev-ok.karda`, exit 0.

## C. Implementation correctness — PASS

- **Lowering matches the report's semantics table.** `Payload_eq` lowers via
  the pre-existing backend primitives `bound_int_equal`
  (`src/backend/residual_sc_fragment.ml:2884`) and `bound_bytes_equal`
  (`…ml:2867`), whose `[`Literal of int|bytes | `Bound of string ]` right-side
  variants are used exactly as declared (`…mli:348,358`) — the backend is
  untouched by the diff (ACL respected). Element-to-primitive selection at
  `src/karda/constr_dispatch.ml:183-201`; operand datum fields join
  `datum_fields_used` (`constr_dispatch.ml:242-243`) so the binder walk covers
  them.
- **Element agreement is checked at build time with a located diagnostic**
  (`KARD-E2627`, `constr_case_impl.ml:604-609,625-654`); a runtime disagreement
  is impossible-by-construction and fail-closed `invalid_arg` (same DEF-J-05
  class as the existing `binder_of`, `constr_dispatch.ml:93-101,202-205`).
  Out-of-host-range literals refuse `KARD-E2615` instead of wrapping
  (`constr_case_impl.ml:636-646`).
- **Fail-closed semantics proven by evaluation, not asserted:** the suite
  evaluates the compiled residual on concrete ScriptContext vectors — unknown
  tag 99 rejects through the fallback, non-Constr redeemer rejects, a
  one-field-short Constr rejects, a bytes-in-the-Integer-slot redeemer rejects
  (`test/karda/test_karda_rk_payload.ml:244-278`), and the payload comparisons
  are live (index 8 vs expected 7 rejects, `…:210-217`; approver mismatch
  rejects, `…:219-225`). Structurally, the decode is `PUnIData`/`PUnBData`
  over the walked field list (`residual_sc_fragment.ml:3239-3283`), which
  fails closed on short/wrong-shaped payloads.
- **No silent fallbacks.** Unrecognized operand spellings classify `P_other`
  and fall back to the *same historical refusal* (`constr_case_impl.ml:404,411`,
  `828-831`); the sha256 pattern keeps priority (`…:770-805`).
- **Reviewer probes of the two paths the suite does not pin** (see findings
  1–2): `index = 123456789012345678901234567890…` →
  `rkrev-e2615.karda:11:13: error: [KARD-E2615] the payload literal is outside
  the host integer domain`, exit 1; `approver = 5` →
  `rkrev-bytesint.karda:11:16: error: [KARD-E2627] payload equality compares
  PubKeyHash with an integer literal`, exit 1. Both correct and exactly
  positioned.

## D. Test quality — PASS

- I ran the lane-scoped tests myself, serialized:
  - `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
  - `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda` → exit 0.
  - `DUNE_CACHE=enabled direnv exec . dune build -j 1 @test/karda/runtest --force`
    → exit 0; counted from full output: **66 `Ran:` suites, 66 `OK`, 0 FAIL,
    1029 tests** — matches the report's §3.2 claim exactly. Tail:
    `Ran: 1 tests in: 20.13 seconds.` / `OK`.
  - `./_build/default/test/karda/test_karda_rk_payload.exe` → `Ran: 14 tests
    in: 1.07 seconds.` / `OK` / exit 0.
- The 14 cases are value-level, not structural smoke: concrete-case accept AND
  reject on each payload axis, dispatch/fallback behavior, three fail-closed
  redeemer shapes, five located-diagnostic refusals with asserted code, exact
  message, and line, one pre-lane refusal pinned verbatim, one regression
  (`test/karda/test_karda_rk_payload.ml:189-372`). Residual text asserted to
  contain `equalsInteger`/`equalsByteString` (`…:197-199`). Goldens: WO-RK
  flags no codegen impact; karda's audit goldens live under `test/karda` and
  are green in the 66-suite run — acceptable per the WO.
- WO definition-of-done (a)–(d) all covered; the register proposal amends the
  real `KRD-15` item 4 row (`sections/karda.md:216-219`, "In-policy constructor
  dispatch … pre-lock route only") and keeps the separate-artifacts idiom as
  valid, per design constraint 3.

## Report honesty — PASS

The report is present and complete (all seven mandated sections). Every
admission I re-derived is true:

- §6.1 (`>=`/`>` limitation): verified — the public bound-comparison surface of
  `Residual_sc_fragment` is exactly `bound_bytes_equal` / `bound_int_equal` /
  `bound_int_inclusive_range` (mli:348,358,372); the `PLte` uses in the backend
  are internal guards (e.g. `paid_nonnegative_guard`, `residual_sc_fragment.ml:6018-6030`),
  not a bound-vs-bound `>=` primitive. A new primitive would be a `src/backend/`
  edit, outside the ACL. The limitation is real and correctly scoped.
- §6.2 (carrier decision): verified — `grep -rn spendingValidator src/ test/`
  matches only the locked fixture and (under `examples/corpus-idiomatic/`) the
  read-only corpus; no `src/karda` code parses the q-shaped locked surface, so
  the WO's "mirror `spendingValidator`" premise had nothing to mirror and the
  `on`-dispatch carrier on the checked constr-case route is the only surface
  where the WO's definition of done is satisfiable. The WO itself cites
  `constr_case.ml`/`constr_dispatch.ml` as the machinery to study.
- §6.4 (baseline digest): verified as above. §4 fixture pins: verified as
  above. Branch-point note (§1): verified — `15406823b` is an ancestor of
  `0de2afb39`, and `0de2afb39` is a w1 gap-closure commit.
- §6.6 (pre-existing full-suite failures): not re-demonstrated at base by this
  reviewer (would need a checkout round-trip in the author's worktree, which I
  did not do). Corroborated structurally: none of the nine failing suite
  directories (`test/backend`, `test/pascard`, `test/adabasic`,
  `test/family_driver`, `test/blaster`) declares a karda dependency in its
  dune file, and `test/karda` itself is 66/66 green — the lane's edits cannot
  be in their input closures.

## Findings

1. **minor** — No in-suite located-diagnostic test for `KARD-E2615`
   (out-of-host-range payload literal), although the report's semantics table
   (§2, row 2) promises it. Behavior verified correct by reviewer probe:
   `rkrev-e2615.karda:11:13: error: [KARD-E2615] the payload literal is outside
   the host integer domain`, exit 1. Evidence:
   `src/karda/constr_case_impl.ml:636-646`; missing from the suite list at
   `test/karda/test_karda_rk_payload.ml:388-394`.
2. **minor** — The `Datum_bytes`-field-vs-int-literal mismatch arm
   (`constr_case_impl.ml:654`) is untested; only its int-field mirror is
   (`test_literal_kind_mismatch_located`). Reviewer probe: `approver = 5` →
   `rkrev-bytesint.karda:11:16: error: [KARD-E2627] payload equality compares
   PubKeyHash with an integer literal`, exit 1 — correct and located.
3. **minor, disclosed by the author** — Malformed spellings of the new form
   (`index = "nope"`, `index = approver`) were refused pre-lane with
   `KARD-E2626` and now refuse with `KARD-E2627`/`KARD-E2628`. Every such
   program is still rejected; the non-new-form refusal (datum-datum et al.) is
   byte-identical to before and pinned by the untouched
   `test_constr_case_review.ml:482-485`. Within the additive-only law's intent
   (these are uses of the new form, malformed); the report states the change
   openly (§2, §6.3).
4. **note, not a lane defect** — §6.6's base-commit demonstration is the
   author's evidence, not re-run by this reviewer (see honesty section); the
   structural corroboration above stands in for it. The controller's
   serialized full-suite merge gate remains the backstop.

None of these blocks merge. Findings 1–2 are one-round test-addition fodder if
the controller wants them closed; they require no code change — the behavior
is already correct.

## Checks run (commands and outcomes)

- `git -C …/cabol-rk-gap01 log --oneline 0de2afb39..HEAD` → 3 commits;
  `%(trailers)` empty; bodies clean; `git tag --points-at HEAD{,~1,~2}` → none;
  `git remote -v` → empty.
- `git diff --stat/--name-only 0de2afb39..HEAD` → the seven ACL files above.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → five digests quoted in §A.
- Five locked-fixture route runs via `./_build/install/default/bin/<fe>` → all
  exit 1, diagnostics quoted in §A.
- `karda check` on `CU-001/005/013/016` karda corpus artifacts → exit 1 ×4,
  diagnostics matching each `VERIFICATION.md`.
- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune build -j 1 @test/karda/runtest --force`
  → exit 0; 66 suites / 66 OK / 0 FAIL / 1029 tests.
- `./_build/default/test/karda/test_karda_rk_payload.exe` → 14 tests, OK.
- `md5 -q src/karda/constr_dispatch.mli` → `c05b7a0dfc831c82803293163f26193e`
  (= baseline entry); `ls test/karda/fl_w2_api_baseline/` → the five frozen
  mli files, `constr_dispatch.mli` absent.
- Two reviewer-written probe programs through `karda check` (quoted in §C) and
  one positive CLI check (`ok:`, exit 0).
- Greps: `spendingValidator` in `src/`+`test/` (absent except locked fixture);
  `val bound_` in `residual_sc_fragment.mli`; `KRD-15(4)`/KRD-15 item 4 row in
  `sections/karda.md:216-219`; karda-dep absence in the five failing suite dirs.

Not run by this reviewer: the full-repository `dune test -j 1` (the ask
delegates that to the controller's merge gate) and §6.6's base-commit
re-demonstration (stated above).

# R-P LANE ROUND-2 REVIEW — gap-closure 2026-10-03, stage W1

reviewer: GLM-5.3 (gap-closure w1 round-2, fresh context)
worktree: `/Users/angerman/Projects/zw3rk/cabol-rp-gap01`, branch `family/rp-gap01`
round-1 dossier: `lode/critical-review/gap-closure-w1/rp/REVIEW.md` (commit `8ea943072`, verdict REVISE, 3 findings)
fix round: `8ea943072..HEAD` — 3 commits (`4e7a701a6` F3, `753e46a8f` F2, `47df2b947` F1)
controller rulings read verbatim: `/Users/angerman/Projects/zw3rk/cabol/lode/language-family/gap-closure-2026-10-03/workflows/w1-revise.dwf.ts` (R-P entry, lines 46-48)

## Verdict: ACCEPT

All three round-1 findings are fixed exactly as the controller rulings
directed, each fix is really tested (I ran every demanded check myself),
the fix-round diff is exactly the two files the rulings demand with zero
out-of-ACL paths and zero weakened assertions, and every quantitative
claim I re-derived from the corrected report replicates — including the
withdrawn round-1 claims, whose opposites now hold and verify. No new
findings blocking. The implementation was judged sound in round 1 and
the fix round touched no `src/` file (per the ruling's "No substrate or
lowering changes"), which my name-status and green gates confirm.

## Per-finding dispositions

### Finding 1 (BLOCKING, report accuracy) — FIXED (commit `47df2b947`)

The ruling demanded: correct §3.6 (suite exits 1 from repo root on this
tree AND at base; the lane's .mli growth DID move the
`Cabol_pascard__Pascard` CMI CRC; pin already red at base, red→red), and
state that PC-03 re-pinning is surfaced to the controller for deliberate
re-pin at merge. All four parts are in the corrected report and I
re-derived the tree-side facts myself:

- Report §3.6 "Round-2 correction … the round-1 PC-03 note is withdrawn"
  (`lode/language-family/gap-closure-2026-10-03/lanes/RP-REPORT.md:189-209`)
  states: exits 1 from the repo root, actual digest
  `36b0dff901737f89c42335556bed8e1d` vs pin
  `a8385346fa3c737060b969b63be266b9`, base red too (`7114a270…`), the
  lane **did** move the CRC, and — in bold — "**PC-03 re-pinning is
  surfaced to the controller for a deliberate re-pin at merge**".
- Re-derived by me (this round, from the repo root of the worktree):
  `DUNE_CACHE=enabled direnv exec . dune exec
  _build/default/test/pascard/test_pc03_installed_api.exe` → **exit 1**,
  `Cabol_pascard__Pascard CMI digest must match PC-03`, log line 34:
  `36b0dff901737f89c42335556bed8e1d  Cabol_pascard__Pascard` — the
  report's actual-digest claim matches byte-for-byte. The pin value
  matches the source at `test/pascard/test_pc03_installed_api.ml:36`
  (`let pascard_cmi_digest = "a8385346fa3c737060b969b63be266b9"`). Suite
  summary `FAILED: Cases: 3 Tried: 3 Errors: 0 Failures: 1` — exactly
  one failing case, consistent with the report's "the other two PC-03
  cases … pass on this tree".
- The CRC move is necessarily true of the lane diff:
  `git diff 0de2afb39..HEAD --stat -- src/pascard/pascore.mli
  src/pascard/surface_ast.mli` → `pascore.mli | 8 +++++++-`,
  `surface_ast.mli | 20 ++++++++++++++++++++` — public interface grew.
- The false cwd-sensitivity mechanism is withdrawn in BOTH places the
  round-1 finding touched: §3.6 second correction block
  (`RP-REPORT.md:211-222`) and §6.7 (`RP-REPORT.md:350-360`, "was
  **wrong and is withdrawn**"). I re-derived the replacement claim: all
  three pascard-scope failures exit 1 under dune from the repo root on
  this tree (pc03 above; threshold/flagship in my scope run, same
  assertion sites).
- Base-side note (honesty of my own evidence): the base actual digest
  `7114a270…` I could NOT independently re-derive this round — the
  round-1 base checkout `/tmp/rp-rev-base` still exists but its `.envrc`
  is direnv-blocked and a direct exe run there is env-degraded
  (`ocamlfind: command not found`; it fails all 3 cases for env reasons,
  so its exit-1 is not clean evidence). The base-red claim is
  corroborated twice: the round-1 dossier's check 7 (fresh-context run
  at a clean base build) and the fix commit's own recorded base run. The
  verdict-relevant direction (red→red, no new failing suite) is
  independently confirmed by my full-repo run below matching the
  round-1 failure family exactly.
- §1 gained the round-2 disposition paragraph (`RP-REPORT.md:45-53`)
  recording all three dispositions and "No substrate or lowering
  change: the implementation was judged sound."

### Finding 2 (MINOR, documentation) — FIXED (commit `753e46a8f`)

The ruling demanded the Tag-only-arm arity-0 pinning sentence in the
semantics table and the register proposal. Present in all four places,
and the underlying code claim is true:

- Semantics table Tag row (`RP-REPORT.md:64`): "**A Tag-only arm pins
  its tag's Constr arity to exactly 0** (`arm_max_redeemer_index` counts
  field reads only, `Int_redeemer_tag` contributes none →
  `constr_arity = 0`, `canonical_v2.ml`)".
- Index-boundary paragraph (`RP-REPORT.md:72-74`): "An arm that reads
  **only `Tag`** (no fields) pins the same gate at **arity 0** — a
  fielded redeemer for that tag rejects" + "(and a Tag-only read
  declares the bare-label ABI)" (line 77).
- Register proposal DO (`RP-REPORT.md:410-412`): "reading **only `Tag`**
  (no fields) pins the arity to exactly 0 — a fielded Constr for such a
  tag rejects"; DON'T (`RP-REPORT.md:421-422`): "shipping a fielded
  Constr for a tag an arm reads only through `Tag` (that arm declares
  arity 0)".
- Code verified by me: `src/pascard/canonical_v2.ml:1483-1509` —
  `arm_max_redeemer_index` matches only `Bytes_redeemer_field` /
  `Int_redeemer_field` indices (everything else → -1, `Int_redeemer_tag`
  included), fold -1 → `None`; `canonical_v2.ml:1552-1556` —
  `None -> 0`, so a Tag-only arm lowers with `constr_arity = 0` and the
  dispatch's exact-arity gate rejects a fielded Constr. The doc comment
  at `canonical_v2.ml:1544-1551` states the same design.

### Finding 3 (MINOR, test gap) — FIXED and TESTED (commit `4e7a701a6`)

The ruling demanded the one mixed-combo assert test (PASC-P5-E022). The
18th lane case exists and passes:

- `test/pascard/test_rp_redeemer_fields.ml` — new source
  `mixed_combo_source` (literal 56-hex beneficiary +
  `Context.Redeemer.IntField(0)` amount, require at line 8), new test
  `test_mixed_paid_combo_located` asserting `~code:"PASC-P5-E022"
  ~line:8 ~col:5`, registered as "mixed paid combo is located". Diff is
  +28/−0 (pure addition). `assert_single_error`
  (`test_rp_redeemer_fields.ml:95-112`) genuinely pins `code`,
  `line_start` and `col_start` and fails on missing location — no
  weakened assertion.
- Ran the suite myself (below): `Ran: 18 tests … OK`, exit 0.
- Replicated the CLI probe the report cites: fresh
  `/tmp/rp-r2-review-probe/mixed.pascard`, `dune exec pascard -- check`
  → `…/mixed.pascard:8:5: error: [PASC-P5-E022] unsupported teaching
  lowering: this checked require combination has no correct residual
  lowerer` — located at 8:5, exactly as claimed.

No finding was silently dropped; no waivers were needed (the R-P ruling
waived nothing — all three findings were fix-scoped).

## Fix-round integrity

- **Paths**: `git diff --name-status 8ea943072..HEAD` = exactly
  `M lode/language-family/gap-closure-2026-10-03/lanes/RP-REPORT.md`,
  `M test/pascard/test_rp_redeemer_fields.ml`. Both ⊆ WO-ACL
  (`src/pascard/`, `test/pascard/`, the report path; substrate amendment
  unused this round, correctly). `lode/critical-review/` untouched.
  No scope creep: nothing beyond the two files the rulings demand.
- **No weakened assertions**: numstat `28 0` for the test (addition
  only); the report's 31 deleted lines are exactly the mandated
  false-claim withdrawals.
- **No rebase**: round-1 commit hashes `56ca3bacd`, `172e0dae0`,
  `1799f9fb0`, `2e068b6f5`, `8ea943072` all intact; 0 merge commits;
  single-parent HEAD.
- **No trailers**: `git log --format='%B' 8ea943072..HEAD | grep -iE
  'co-authored|generated-by|assisted-by|signed-off'` → no matches.
- **No push / no tags**: `family/rp-gap01` has no upstream
  (`fatal: no upstream configured`); `git tag --contains HEAD` → 0.
- **COMMON-LAWS pin check (run by me, quoted)**:
  ```
  e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  test/family/locked_fc01/family_vesting_claim.cabol
  3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  test/family/locked_fc01/family_vesting_claim.pascard
  964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
  ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  test/family/locked_fc01/family_vesting_claim.karda
  a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  test/family/locked_fc01/family_vesting_claim.clog
  ```
  identical to report §4 (`RP-REPORT.md:262-266`) and to the round-1
  dossier's digests; git blob OIDs equal HEAD vs base `0de2afb39` for
  all five. Route exits re-run via `dune exec`: `exit=1` cabol/parse,
  pascard/parse, adabasic/parse, karda/check, cardalog/check — the
  recorded pre-lock baseline, unchanged.

## Report accuracy spot-checks (claims re-derived this round)

Beyond the three the ask demands, I re-derived six; all replicate:

1. **Lane suite 18/18** (report §3.1): my run → `Ran: 18 tests in: 2.07
   seconds.` / `OK`, exit 0.
2. **PC-03 root-run exit 1 + both digests** (report §3.6/§3.7): exit 1;
   actual `36b0dff901737f89c42335556bed8e1d`; pin
   `a8385346fa3c737060b969b63be266b9` at `test_pc03_installed_api.ml:36`.
3. **Pascard scope = exactly the three pre-existing failures** (report
   §3.7): exit 1; failing suites exactly `threshold-v2:15` (Cases: 19,
   Failures: 1), `flagship-envelope:5` (Cases: 16, Failures: 1),
   `pascard-pc03-installed-api:0` (Cases: 3, Failures: 1); nothing else.
4. **Full repo = exactly the round-1 seven-suite family, no other
   failure** (report §3.7): exit 1; exactly 7 `FAILED` suite lines with
   the error names `constant provenance:6,7`, `CPS producer
   seams:0,1,10-13`, `threshold-v2:15`, `flagship-envelope:5`,
   `pascard-pc03-installed-api:0`, `a4g-fc05-residual:12`,
   `test_blaster_theorem_keywords:2`; no driver-d2/d3 failure.
5. **Fixture pin digests** (report §4): five sha256 identical, blob OIDs
   unchanged vs base.
6. **Mixed-combo CLI probe** (report §3.7): `8:5 [PASC-P5-E022]`,
   exit 1 — replicated on a fresh probe file.

## Checks run (all this review, in the worktree)

1. `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
2. `OUNIT_RUNNER=sequential DUNE_CACHE=enabled direnv exec . dune exec
   -j 1 test/pascard/test_rp_redeemer_fields.exe` → exit 0,
   `Ran: 18 tests in: 2.07 seconds.` `OK` (log
   `/tmp/rp-r2-review-lane.log`).
3. `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/pascard` →
   exit 1, exactly the three pre-existing failures above
   (`/tmp/rp-r2-review-scope.log`).
4. `DUNE_CACHE=enabled direnv exec . dune test -j 1` (full repo) →
   exit 1, exactly the round-1 seven-suite family
   (`/tmp/rp-r2-review-full.log`).
5. PC-03 root-run probe → exit 1, digests as above
   (`/tmp/rp-r2-review-pc03.log`).
6. COMMON-LAWS pin check (digests + five route exits) — quoted above.
7. Mixed-combo CLI probe on a fresh file — quoted above.

The ask's V-C-specific item (eleven CALL-name end-to-end compile probes
in both configurations) is lane V-C's demanded test, not R-P's; no CALL
names exist in this lane's surface. Not run for that reason — the R-P
ruling's demanded test (the mixed-combo case) is item 2/7 above.

## New findings

None blocking. Two non-blocking notes for the record:

1. Report §3.7 says the lane suite "re-ran green inside the scope
   (`Ran: 18 tests … OK`)" — in my scope run dune does not echo a
   passing action test's OUnit output, so the parenthetical quote is
   textually from the direct-exec run. The substantive claim is true
   and verified (the suite is a `(package cabol)` stanza under
   `test/pascard` — see `test/pascard/dune:356-362` — ran inside the
   scope, and reported no failure there; direct run 18/18 OK). Quote
   provenance nit only; no revision needed.
2. The base-side digest `7114a270…` remains corroborated rather than
   re-derived (see finding-1 disposition above); the controller should
   treat the round-1 dossier's base run as the authoritative base
   evidence when re-pinning PC-03.

## Honesty assessment

The round-1 honesty defect is properly remediated: both false claims are
withdrawn by name with their replacements stated and independently
verified by me, the withdrawal is cross-referenced from §6.7, and the
merge-relevant consequence (controller must deliberately re-pin PC-03)
is surfaced in bold rather than buried. Every other quantitative claim I
re-derived replicates. The fix round made no code change, so the
round-1 soundness judgment of the implementation stands unchallenged.

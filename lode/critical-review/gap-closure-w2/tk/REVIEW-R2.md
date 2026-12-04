# Lane T-K round-2 review — karda validity upper bound + strict fences (gap-closure W2, revise round)

reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-tk-gap01`, branch
`family/tk-gap01`. Whole lane range
`ac04a625e..HEAD`; fix round = the three commits after the round-1 dossier
commit `f1cabd7d1`: `849929e8c` (F1 digest), `7bcd84d3f` (F2 code),
`71c00213f` (report re-issue). Reviewed against the round-1 dossier
(`lode/critical-review/gap-closure-w2/tk/REVIEW.md`), the controller
rulings for T-K in
`lode/language-family/gap-closure-2026-10-03/workflows/w2-revise.dwf.ts`
(LANES entry `id: "T-K"`), `work-orders/COMMON-LAWS.md`, `work-orders/WO-T-K.md`
(ACL: `src/karda/`, `test/karda/`, `lanes/TK-REPORT.md`), and the re-issued
`lanes/TK-REPORT.md`.

## Verdict: ACCEPT

Both blocking findings are fixed exactly as the controller ruled, each with
its demanded test or gate, which I re-ran myself; the waived minor is
recorded in the report as the ruling requires. The fix-round diff is
additive, in-ACL, trailer-free, and confined to the findings — no scope
creep. The re-issued report's honesty corrections check out: every
quantitative claim I spot-checked (five of them) re-derived exactly.

## Per-finding dispositions

### F1 (blocking — installed-API baseline digest drift) — verified-fixed

Commit `849929e8c` reconciles the one drifted manifest entry. Re-derived by
me, not taken from the report:

- `md5 -q src/karda/typed.mli` → `1dca9cdb0a35d40f7a7625eec5041d18`, equal
  to the new `"typed.mli"` entry in `test/karda/installed_api_baseline.json`;
  `git diff ac04a625e..HEAD -- test/karda/installed_api_baseline.json`
  changes exactly that one line (`a1bb300bf801d46067fb74224e667e33` →
  `1dca9cdb0a35d40f7a7625eec5041d18`) — the other manifest entries are
  untouched by construction.
- The ruling's demanded gate, run by me in the merge-gate configuration:
  `DUNE_CACHE=enabled direnv exec . dune build @install -j 1` → exit 0, then
  `DUNE_CACHE=enabled direnv exec . dune build @test/karda/runtest -j 1 --force`
  → exit 0, 68 `Ran:` lines / 68 `OK`, zero skips — including the detector
  for real (`Ran: 10 tests in: 14.16 seconds. OK`; a skip would print no
  such block). Standalone re-run:
  `dune exec test/karda/test_fl_w2_installed_client.exe` →
  `Ran: 10 tests in: 6.18 seconds. OK`, exit 0 — round-1's deterministic
  `fl-w2-installed-client:8:public API delta` failure is gone.

### F2 (blocking — NegInf-upper corner: code TErrorred while every prose surface said FALSE) — verified-fixed, in code per the ruling

The ruling fixed the semantics as FALSE and demanded the code change plus
the discriminating disjunction-reachability test. Both delivered:

- Code: `src/karda/value_view.ml:539-568` — `ext_tag_test` now, when
  `upper`, tests `neg_inf_tag` and routes it to the same `infinite` arm as
  `pos_inf_tag`; the `from` view keeps `TError` (reject-on-access), and any
  other tag still TErrors. One branch, exactly the ruled shape.
- Test: `test/karda/test_karda_validity_upper.ml:497-513`
  (`test_neginf_upper_is_false_not_error`, suite entry :710-711) compiles the
  disjunction `(1700000000000 >= tx[`validity;`to]) | (tx[`outputs;`count_at("bb…")] >= 1)`
  and, with NegInf upper and the right leg true, asserts `assert_accept` —
  which is `Eval.is_unit_success` (:156-161), a genuine Success/Failure
  discriminator (round-1's `is_failure` was not). The NegInf fail-closed
  matrix was also extended (:429-467: non-strict, strict, both operand
  orders, closed-flag shape — the original single case preserved as the
  `-nonstrict` case).
- Run by me: `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune
  exec test/karda/test_karda_validity_upper.exe` →
  `...................  Ran: 19 tests in: 0.20 seconds.  OK`, exit 0.
- **Independent probe** (replicating round-1's methodology — standalone
  program in /tmp compiled with ocamlfind against the worktree's
  `_build/install` tree; no worktree file added), five cases, all holding,
  exit 0:

  ```
  PosInf-upper disjunction (right leg true): Success(unit)
  NegInf-upper disjunction (right leg true): Success(unit)
  NegInf-upper disjunction (both legs false): Failure("error term")
  NegInf-lower from-disjunction (right leg true): Failure("error term")
  Weird-tag(3)-upper disjunction (right leg true): Failure("error term")
  probe: all five expectations hold
  ```

  The demanded probe is line 2: NegInf-upper now accepts like PosInf
  (round-1 measured `Failure("error term")` here). Lines 4-5 pin that the
  fix did not over-apply: the `from`-view reject-on-access asymmetry
  survives, and unknown Extended tags (≥3) still error rather than FALSE.
- Prose/code agreement restored on every surface round-1 cited:
  module header `value_view.ml:37-45`, function comment `:455-461`,
  `typed.mli:126-137` (from-view doc explicitly names NegInf/PosInf
  reject-on-access at :129-130), report §1/§2/§6, and the KRD-41 register
  proposal (§7) — whose text is unchanged and now matches the shipped code,
  so pasting it verbatim is safe.

### F3 (minor — `validity` added to the sanctioned-domains diagnostic text) — waived per ruling, waiver recorded

The ruling says "recorded, no action". The report records exactly that
(§7: "F3 (minor, sanctioned-domains diagnostic wording) — recorded, no
action, per the ruling"). Not silently dropped. No action demanded of the
lane; none taken.

## Fix-round diff integrity

- **Paths / ACL**: `git diff f1cabd7d1..HEAD --stat` = 4 files —
  `lanes/TK-REPORT.md` (the ACL'd report file), `src/karda/value_view.ml`,
  `test/karda/installed_api_baseline.json`,
  `test/karda/test_karda_validity_upper.ml`. All inside the WO-ACL
  (`src/karda/`, `test/karda/`, the report path). Whole-lane
  `git diff ac04a625e..HEAD --stat` = 9 files, all in-ACL plus the round-1
  dossier the workflow itself places on the branch. No protected path
  touched (`corpus-idiomatic/`, `examples/`, migration ledger, `flake.nix`,
  `test/family/locked_fc01/` all empty-diff).
- **No weakened assertions**: the only test-file change extends
  `test_neginf_upper_fail_closed` from one case to five (original case
  kept verbatim as `-nonstrict`) and adds one new suite test (18 → 19).
  No assertion removed or loosened; the diff is an extension.
- **No trailers**: `git log --format='%B' f1cabd7d1..HEAD | grep -iE
  "co-authored|generated-by|assisted-by"` → no matches.
- **Not pushed**: `git rev-parse --abbrev-ref family/tk-gap01@{u}` →
  `fatal: no upstream configured for branch 'family/tk-gap01'`.
- **Fixture pins (COMMON-LAWS check, run by me)**:

  ```
  e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
  3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
  964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
  ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
  a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
  ```

  identical to the report §4 record and the round-1 record; all five route
  commands exit 1 (`cabol parse`, `pascard parse`, `adabasic parse`,
  `karda check`, `cardalog check`), and the karda diagnostic is
  byte-identical to the recorded baseline:
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
- **Additive-only at campaign scale**:
  `python3 scripts/test/family/route_sweep.py --langs karda` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`
  (`karda HOLD 154 IMPROVE 0 REGRESS 0`), exit 0.

## Report accuracy after the honesty corrections (spot-checks re-derived)

1. §3 "forced `@test/karda/runtest` … 68 executables, all OK" — re-derived:
   my forced run exited 0 with 68 `Ran:` / 68 `OK` lines.
2. §3 "T-K suite (`Ran: 19 tests … OK`)" — re-derived: 19 dots, 19 tests,
   OK, exit 0.
3. §3 route sweep "154 rows HOLD 154 / IMPROVE 0 / REGRESS 0" — re-derived
   verbatim (quoted above).
4. (extra) §3/F1 digest claim — re-derived (md5 quoted above; one-line
   manifest delta).
5. (extra) §3 "installed client … really ran" — re-derived (10-test block
   present with real runtime, zero `skip` occurrences in the whole forced
   log).

The round-1 honesty defect itself is properly repaired: §3 now opens with
an explicit retraction of the round-1 "No new failing signature" claim and
explains the self-skip mechanism that made it false, and §6.2/§7 record the
round-1 NegInf defect as a defect. I found no remaining false claim on the
surfaces I checked.

## Checks run (commands and output tails)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune build @install -j 1` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune build @test/karda/runtest -j 1
  --force` → exit 0; 68 `Ran:` / 68 `OK`; zero skips; installed client
  `Ran: 10 tests in: 14.16 seconds. OK`; T-K suite
  `Ran: 19 tests in: 0.25 seconds. OK`; WO-VK `Ran: 12 tests … OK`
  (log kept at `/tmp/tk-r2-review-runtest.log`).
- `dune exec test/karda/test_fl_w2_installed_client.exe` →
  `Ran: 10 tests in: 6.18 seconds. OK`, exit 0.
- `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune exec
  test/karda/test_karda_validity_upper.exe` →
  `................... / Ran: 19 tests in: 0.20 seconds. / OK`, exit 0.
- WO-VK regression inside the forced scope (above); standalone visible in
  the log (`Ran: 12 tests in: 6.04 seconds. OK`).
- `python3 scripts/test/family/route_sweep.py --langs karda` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`, exit 0.
- COMMON-LAWS fixture pin check (digests, five route exits, karda
  diagnostic) — quoted above; all identical to the records.
- Independent NegInf/PosInf probe (ocamlfind against `_build/install`,
  source at `/tmp/tk_r2_probe.ml`, binary `/tmp/tk_r2_probe`) — full output
  quoted in F2. Probe note for reproducibility: my first probe build
  mismatched the fixture party bytes (ASCII 'b' vs the hex-decoded 0xbb the
  `count_at` key compares against) and correctly failed its own control
  case; after fixing the fixture bytes (0xaa/0xbb) all five expectations
  hold. That was my harness bug, not a lane defect — the suite's `fb`
  hex-decodes and never had it.
- NOT run: the full-repo `dune test -j 1` (the controller's serialized
  merge job; the karda language scope is the review-scale check, as in
  round 1 — the report's full-suite 10-signature claim is therefore not
  re-derived by me, though none of it is karda-scoped); `make
  test-golden-uplc` / `make compile-examples` (WO flags no codegen impact;
  the fix round touches only the residual route and its tests; author
  reports them not run per the honesty law — consistent).

## New findings

None. The fix round did exactly what the rulings demanded, nothing beyond
them (the report re-issue commit is the demanded honesty deliverable, not
scope creep).

ACCEPT — merge-ready from this reviewer's side.

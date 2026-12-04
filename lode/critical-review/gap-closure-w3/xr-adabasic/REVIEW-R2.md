# XR-adabasic lane review (gap-closure w3) — round 2 (focused re-review)

reviewer: GLM-5.3 (gap-closure w3 round-2 focused, fresh context)

Range re-reviewed: `a20462dde..e429d60d0` (the fix round: `de6d2b679` code —
F1/F4/F5; `e429d60d0` report corrections — F2/F3). Round-1 dossier:
`lode/critical-review/gap-closure-w3/xr-adabasic/REVIEW.md` (REJECT, five
findings). Laws: `work-orders/COMMON-LAWS.md`; WO read from the controller
checkout. Every check below was run by me, serialized, `DUNE_CACHE=enabled`,
in the lane worktree at HEAD `e429d60d0` unless stated otherwise.

## Verdict: ACCEPT

All five round-1 findings are verified fixed, by re-derivation rather than by
trusting the report: the tree builds and both named suites run green with the
report's exact tails; the report withdraws its false round-1 §3/§6.8 claims
explicitly by quotation and every quantitative claim I spot-checked (six of
them) reproduces exactly; the F3 route-claim correction states the pre-lane
reachability honestly and the HEAD-side probe still rejects located; the F4
tag check is now an exact {0,1} membership whose new test I proved
load-bearing by failing it against the round-1 code; the F5 message names the
actual condition and the check-passes/lowering-refuses split reproduces. Fix
hygiene is clean: four-file diff inside the ACL, test diffs extension-only,
no attribution trailers, five fixture pins byte-identical. No new findings.

## F1 (blocking — suite did not build) — VERIFIED FIXED

- Plain full-repo build, the exact round-1 command:
  `DUNE_CACHE=enabled direnv exec . dune build -j 1` (no target) → **exit 0**,
  no diagnostics. Round 1 had exit 1 with `Error (warning 8 [partial-match])`.
- Main suite: `dune exec test/adabasic/test_adabasic.exe` →
  `Ran: 270 tests in: 1.05 seconds. / OK`, exit 0 — the report §3's tail
  (270 OK) confirmed; the FC00–FC07-carrying suite runs again.
- XR suite: `dune exec test/adabasic/test_xr_rewarding.exe` →
  `Ran: 14 tests in: 0.18 seconds. / OK`, exit 0 — the report's 14-OK tail
  confirmed.
- Scope run: `dune test -j 1 test/adabasic/` → exit 1 with exactly the
  recorded rows and nothing else: `adabasic-installed-api:{0,1,8}` (34-case
  suite, 3 failures) and `a4g-fc05-residual:12` (20-case suite, 1 failure) —
  matching the report's claim for this command line for line.
- The four arms (`test/adabasic/test_adabasic.ml:7109-7111`): inside the
  existing `"LIVE"` group, idiom-consistent (`| Basic_core.X _` carriers,
  `Reward_withdrawn_present` correctly without a wildcard — nullary
  constructor), **no `assert false`**, and in **declaration order**: the
  constructors are declared `basic_core.ml:245,248,252,255`, between
  `Output_paid_any_asset_own_script` (:236) and `Transaction_outputs` (:258),
  and the match arms sit at exactly that position in that order, with a
  comment naming the lane and the LIVE rationale.

## F2 (false gate claims) — VERIFIED FIXED

- **Withdrawal by quotation, as demanded.** §3 opens with a "Round-1
  withdrawal" block that quotes all three false claims verbatim ("`dune build
  -j 1` → green (full repo)", "`dune test -j 1 test/adabasic/` → all adabasic
  suites OK except…", "New vs base attributable to this lane: NONE."), states
  each was false and why (the `warning 8` breakage, the vanished
  `test_adabasic` row in `head-signatures.txt`), and names the round-1
  evidence lines. §6.8 likewise withdraws "no existing test file needed
  modification" as false. Not a silent rewrite.
- **Quantitative spot-check 1 — full-suite signature set.** I ran
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (full repo) →
  exit 1; normalizing my own capture (`/tmp/r2-fulltest.log`) yields **16
  unique signatures**: all **13 base rows** of
  `gap-closure-2026-10-03/base-test-failures.txt` reproduce (`a4g-fc05-residual:12`,
  `constant provenance:{6,7}`, `CPS producer seams:{0,1,10,11,12,13}`,
  `flagship-envelope:5`, `pascard-pc03-installed-api:0`,
  `test_blaster_theorem_keywords:2`, `threshold-v2:15`), and the only
  observed rows outside the base record are `adabasic-installed-api:{0,1,8}`
  — the §6.1 pre-existing rows (syntax_ast.mli pin drift, demonstrated at the
  untouched base in round 1 by the reviewer; the fix range does not touch
  `syntax_ast.mli` or that test). No `test_adabasic` or `test_xr_rewarding`
  signature anywhere; `driver-d2:33` did not recur. This is exactly the
  report's §3 claim, re-derived independently (my 16-line normalization
  matches `/tmp/xr-fix/fix-signatures.txt` entry for entry; the stray
  "Unexpected token" line in the capture is expected-output text of a
  negative-parse test, not a failure).
- **Quantitative spot-check 2 — sweep.** From the worktree root (its own
  `scripts/test/family/route_sweep.py`, which resolves binaries from the
  worktree's `_build/install/default/bin`, i.e. the lane HEAD build):
  `python3 scripts/test/family/route_sweep.py --langs adabasic --out
  /tmp/r2-sweep.jsonl` → `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`,
  exit 0; my row-by-row comparison against
  `sweep-qr-final-reverification.jsonl`: **154/154 identical `current_exit`,
  0 differing, 0 missing, 0 extra**. Matches §5 exactly.
- **Quantitative spot-check 3 — the §7 DO example.** `adabasic compile` on
  `/tmp/xr-fix/probe-do-example.abas` → exit 0, last line
  `uplc_text length: 84872 mode=residual stamp=[RESIDUAL-SC] ok`, and the
  artifact contains `rew_cred_negative` (2 occurrences) — the F4 gate is
  visibly in the real output, and the 84872 figure is exact.
- **No second false claim found.** Also re-derived: build exit 0, 270/14
  suite tails, scope failure rows (above), five fixture sha256 pins, five
  fixture route exits+outputs (all exit 0: `Contract: FAMILY-VESTING-CLAIM`;
  `params: [ctx]`; `validator 1: Claim (purpose: SPENDING, body items: 4)`;
  karda `ok:`; cardalog fingerprint `c6834bf0e9904d344236eb5c6aea11d1`) —
  every one matches the corrected report.

## F3 (route-claim novelty) — VERIFIED FIXED

- §2 now carries a "Correction (review F3)" paragraph that quotes the
  round-1 sentence ("a surface no pre-lane program can have"), calls it
  wrong, states the actual pre-lane reachability (the purpose *line* was
  ABAS-E2280, but the claim *pair* was reachable via the validator-line
  `REWARDING` purpose word + a body `CONTEXT … AS SCRIPTCONTEXT` prefix),
  and records the diagnostic-code shift (ABAS-E2402 → ABAS-XR-CORE at the
  same span) as fact rather than claiming it away.
- Code references check out: `purpose_of_token`
  (`src/adabasic/syntax_parser.ml:1196-1208`) accepts `"REWARDING"` →
  `Syntax_ast.Rewarding` (:1202); `parse_context_prefix` at `:1256`;
  `finish_canonical_validator` at `:1359` — all as the corrected §2 cites.
- HEAD side reproduced by me: `adabasic compile
  /tmp/xr-fix/probe-rewarding-context.abas` → exit 1,
  `3:1: error: [ABAS-LOWER] [ABAS-XR-CORE] a REWARDING CONTEXT validator
  decodes its policy payload with WITH PAYLOAD AS <record> and states
  REWARD_* REQUIRE legs before ACCEPT` — located, still rejected, byte-for-
  byte the report's §2 HEAD transcript. (The base-side E2402 transcript is
  the fix worker's `/tmp/xr-fix/f3-base.out`, corroborated by round 1's
  independent base-worktree probe; I did not rebuild the base myself this
  round.)

## F4 (negative tags) — VERIFIED FIXED

- `decode_reward_credential` is now an exact {0,1} membership test:
  `basic_rewarding_residual.ml:347-351` binds `negative = PLt [raw_tag; 0]`
  and errors (`reject`) on it *before* the surviving `PLte [raw_tag; 1]`
  bound — no bare `PLte` remains as the sole check; the code comment
  (:306-311) now states the exact-membership design and cites the review.
  Fresh names `rew-cred_negative{,_k}` (:324) follow the file's supply idiom.
- The negative-tag test (`test/adabasic/test_xr_rewarding.ml:329-331`,
  `Constr (-1)` at an equal payload must reject) runs green in the 14-OK
  suite at HEAD.
- **Load-bearing proof (run by me):** in a scratch worktree at the round-1
  code (`a20462dde`, bare `PLte` at its `basic_rewarding_residual.ml:343`) I
  built the *current* test file and ran it: `Ran: 14 tests … FAILED: …
  Failures: 1` with `eq negative reward credential tag: expected reject, got
  success` — i.e. under round-1 code the malformed negative-tag credential
  at an equal payload was accepted, and the fix flips it to reject. The new
  assertion pins the fix; it is not vacuous. Scratch worktree removed
  afterwards; the lane worktree was not modified.

## F5 (bound message) — VERIFIED FIXED

- `resolve_bound`'s new arm (`basic_rewarding_residual.ml:721-731`): a
  non-negative literal that fails `Z.fits_int` now errors located with
  "…bound literal %s is beyond the host integer range; use an Integer payload
  field read as the bound" (:728) — it names the actual condition instead of
  mislabeling the literal as not-a-literal. Arm order is sound:
  fits_int∧non-negative → OK; non-negative → the new located refusal;
  negative literals keep the generic final arm.
- Probe reproduced by me at 2^70 (= 1180591620717411303424): `adabasic check
  /tmp/xr-fix/probe-bound-2p70.abas` → `ok:`, exit 0 (the check side
  accepts — confirming the report's check-side claim), and
  `adabasic compile` → exit 1,
  `9:43: error: [ABAS-LOWER] [ABAS-XR-CORE] REWARD_WITHDRAWN_AT_LEAST bound
  literal 1180591620717411303424 is beyond the host integer range; use an
  Integer payload field read as the bound` — located, fail-closed, exactly
  the report's §6.10 transcript. The check/lowering split stands as recorded.

## Fix-delta hygiene — CLEAN

- `git diff --name-only a20462dde..HEAD` → exactly
  `src/adabasic/basic_rewarding_residual.ml`,
  `test/adabasic/test_adabasic.ml`, `test/adabasic/test_xr_rewarding.ml`,
  `lanes/XRadabasic-REPORT.md` — all inside the WO ACL; nothing else.
- Test diffs are extensions only: numstat `6 0` (test_adabasic.ml) and
  `10 0` (test_xr_rewarding.ml) — additions, zero deletions; no assertion
  weakened.
- Commit bodies (`git log --format=full a20462dde..HEAD`, both commits):
  plain author/committer identity, no `Co-authored-by:`/`Generated-by:` or
  any attribution trailer.
- COMMON-LAWS pin check (run by me): `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → `e04afa5e…`, `3a8ae2ce…`, `964b9604…49d9`, `ad279f33…`, `a806be07…` —
  all five identical to the report §4 and to round 1's recorded pins; five
  routes re-run exit 0 with the banked-QR outputs (F2 above).

## New findings

None.

## Checks run (tails)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0 (no output).
- `dune exec test/adabasic/test_adabasic.exe` → `Ran: 270 tests in: 1.05
  seconds.` / `OK` (exit 0).
- `dune exec test/adabasic/test_xr_rewarding.exe` → `Ran: 14 tests in: 0.18
  seconds.` / `OK` (exit 0).
- `dune test -j 1 test/adabasic/` → exit 1; `FAILED: Cases: 34 … Failures: 3`
  (installed-api {0,1,8}) and `FAILED: Cases: 20 … Failures: 1`
  (a4g-fc05-residual:12) — exactly the recorded rows.
- `dune test -j 1 --force` (full repo) → exit 1; my normalization: 16
  signatures, 13/13 base rows, only installed-api {0,1,8} outside base.
- `python3 scripts/test/family/route_sweep.py --langs adabasic --out
  /tmp/r2-sweep.jsonl` → `sweep: 154 rows  HOLD 154  IMPROVE 0 REGRESS 0`
  (exit 0); vs bank: 154/154 identical, 0 differing/missing/extra.
- Scratch at `a20462dde` + current test file:
  `FAILED: Cases: 14 Tried: 14 Errors: 0 Failures: 1` —
  `eq negative reward credential tag: expected reject, got success`.
- `adabasic compile probe-rewarding-context.abas` → exit 1 at 3:1
  ABAS-XR-CORE; `adabasic compile probe-bound-2p70.abas` → `ok:` at check,
  exit 1 at 9:43 ABAS-XR-CORE at compile; `adabasic compile
  probe-do-example.abas` → exit 0, `uplc_text length: 84872 mode=residual
  stamp=[RESIDUAL-SC] ok` with `rew_cred_negative` present.
- `shasum -a 256` five locked fixtures → identical to report §4 pins; five
  routes exit 0 with banked outputs.

reviewer: GLM-5.3 (gap-closure w3 round-2 focused, fresh context)

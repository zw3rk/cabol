verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r4 P2 lane review, fresh context)

Lane: R4P2A (adabasic parameterization re-expression), worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p2a-res01`, branch
`family/r4p2a-res01`, diff `483e2800d..HEAD` (2 commits: `c709467e1`
CU-019 sharpening + provenance; `fe18032b2` report + dispositions).
Reviewed 2026-10-13. Binding docs read first: `work-orders/COMMON-LAWS.md`,
`work-orders/WO-R4P2A.md`, `R4-parameterization-design/DESIGN-REVIEW.md`
(§1 SS1 method, §4 R4-P2 mandate), then the lane report, then
`sections/adabasic.md`.

## Outcome verified

The claimed outcome — for a zero-recorded-gap language, shipped = the
completed WO item-3 sharpening — is TRUE, and every load-bearing number
reproduces under my own runs:

- **Ledger reality** (my count over `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`):
  adabasic 154 accepted / 0 recorded-gap; corpus total 770 = 717 accepted +
  53 recorded-gap. Matches report §0 exactly. WO item 2 (re-expression) has
  no admissible subjects; WO item 3 (sharpening) IS the lane.
- **SS1 derivation re-derived.** The worker's extract script
  (`/tmp/r4p2a-ss1-extract.py`, read and re-run against BASE-state bullets
  via `git show 483e2800d:<LIMITATIONS.md>`) yields exactly **107 gated
  bullets / 89 units**; CU-019:9 is the only gated CU-019 bullet at base.
  The appendix (report lines 374–488) carries exactly 107 rows and the
  class counts reconcile with §1's table (27 A-DATUM + 1 A-INST +
  64 A-RECORD + 2 A-REDEEMER + 11 C + 2 NOISE = 107). My own independent
  sweep (a broader instantiation/placeholder/parametric regex over every
  `## adabasic` section corpus-wide, 21 hits, each read individually)
  confirms CU-019:9 ("translated as monomorphic VALIDATOR Factory") is the
  ONLY artifact-embodied one-instance rendering of a parameterized source
  in adabasic; the dossier's two parametric/instantiation exemplars live
  in other languages' sections (verified: CU-227 karda `LIMITATIONS.md:29`
  "rendered as one instantiation"; CU-148 cardalog `:30` "each deployment
  instantiates a distinct program"), and adabasic has no placeholder home
  (every "placeholder" hit records the absence — ABA-16, no placeholder
  alternative, per DESIGN-REVIEW §0.5).
- **Derived-row spot-checks (14 rows read against the actual bullet
  texts):** CU-019:9 (A-INST), CU-152:11, CU-124:52, CU-227:42, CU-020:49,
  CU-157:47 (A-RECORD judgment calls — all correctly source-posture /
  recorded-absence, and honestly disclosed as the size-changing judgment
  call in report §7.1), CU-021:10, CU-029:9, CU-057:44, CU-135-family,
  CU-104:41/CU-108:41 (A-REDEEMER), CU-111:9/CU-113:46 (C),
  CU-148:9 (A-DATUM — "the key hash travels in the datum field Owner"),
  CU-213:51 (A-RECORD), CU-083:44/51 (near-miss exclusions:
  documentation-only home / (b)-unit posture). Classifications match the
  texts. The `[^.]`-regex disclosure for CU-208:13 (datum-home, excluded)
  is technically coherent — "validator.js" contains periods blocking the
  parameter+{...} family — and CU-208 was classified by the completeness
  sweep as the report states.
- **Sharpened bullets vs the artifact's real shape** (the
  zero-recorded-gap verification the ask names). `CU-019…abas` spells
  `VALIDATOR Factory / SPENDING CONTEXT Ctx` (`:36–37`), parameters only
  in the header comment (`:15–16` "parameters owner and
  factory_marker_policy"), no signer REQUIRE anywhere (both arms REJECT,
  `:60/:63`). Bullet 1's claims check against the register:
  `sections/adabasic.md:1300–1320` — ABA-35 landed R4-P1 ("applied as
  drafted", `:1300`), leading `PARAMETER <Name> AS <Type>` section,
  `--params` sidecar, SUB-PARAM-1, and the declared type set is exactly
  the six decode-surface scalars (Integer, ByteString, PaymentKeyHash,
  PosixTime, Lovelace, TxId, `:1315–1316`) — so the named residual
  (PolicyId outside the set) is real. Bullet 2's "would spell
  `REQUIRE TRANSACTION_SIGNED_BY(Owner)`" matches ABA-35's DO form
  (`:1330`) and is value-proven by R4P1A's 19 value-level tests
  (`lanes/R4P1A-REPORT.md:56`).

## Checks I ran (with output tails)

1. **Fixture pins** — `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`:
   `e04afa5e…, 3a8ae2ce…, 964b9604…, ad279f33…, a806be07…` — identical to
   the report §5 values; `git diff 483e2800d..HEAD --stat -- test/family/locked_fc01/` → 0 lines.
2. **Five locked-fixture routes** (HARNESS.md table, run individually in
   the worktree): `exit 0 : cabol parse / pascard parse / adabasic parse /
   karda check / cardalog check`. (My first loop attempt recorded all-exit-1
   — a word-splitting artifact passing the whole command string as one
   program name, the same artifact class the worker disclosed and
   invalidated in report §5; diagnosed from stderr `Program '…' not found!`
   and superseded by the explicit per-command runs.)
3. **CU-019 route** — `dune exec adabasic -- parse <CU-019…abas>` → exit 0,
   `contract: FamilyProductFactory / target: PlutusV3 / validators: 1 /
   validator 1: Factory (purpose: SPENDING, body items: 2)`.
4. **Artifact byte-freeze** — HEAD sha256 of the `.abas` =
   `80c839bb5b1329da0bef630a9b5b62825e68d3746e137fbc526525f2b8d86f76` =
   `git show 483e2800d:<.abas> | shasum -a 256`. File history: last
   touched by `f691684c1` (T-22 wave), as the report claims.
5. **adabasic sweep** — `python3 scripts/test/family/route_sweep.py --langs
   adabasic --out /tmp/r4p2a-rev-sweep.jsonl` → `sweep: 154 rows  HOLD 154
   IMPROVE 0 REGRESS 0`, exit 0.
6. **Full-suite failure-set gate (FORCED)** —
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (in the lane
   worktree, ~24 min under five concurrent sibling-reviewer suites):
   **17/17 base signatures reproduce, 0 NEW** (base-only diff empty,
   my-run-only diff empty; 9 FAILED suite summaries = the 9 suites carrying
   the 17 signatures). No driver-d2/d3 flakes fired in my run. The worker's
   two persisted captures (`/tmp/r4p2a-fulltest-run1.log`, `-run2.log`)
   verify: run1 = 17/17 + driver-d2 (28 cases, route-timeouts); run2 =
   17/17 + driver-d2 28 + driver-d3 21 — the recorded load-sensitive flake
   class (ask-acknowledged; R4P2L 24→20→10 disjoint identities), which the
   worker discriminated correctly: d2 isolation 18/50 at HEAD vs **19/50 at
   base** (fails at base at the same rate); d3 1/27 at HEAD vs **27/27 PASS
   at base** (pure load flake); contaminated first base attempt (ENOENT
   d2_helper.exe, helpers unbuilt) disclosed and superseded — logs match
   every number.
7. **Dispositions contract** — `R4P2A-dispositions.json`: one entry with
   all five fields; artifact spelling matches the ledger row byte-for-byte;
   terminal disposition; sharpened note (no bare honest-residual marker);
   no duplicates. Dry-run `python3 …/apply-dispositions.py
   R4P2A-dispositions.json --wave R4P2A` → exit 2, `ERROR: … .abas is not
   a flippable row (recorded-gap state required)`; `cmp` confirms the
   ledger byte-identical after the run. This is exactly the by-design
   reality the ask states (controller F7 gate-fix, commit `30e47423f`:
   "cabol/adabasic 0 — LIMITATIONS-sharpening IS the whole lane") and the
   report says exactly that (§2 script-contract note; §7.2). No ledger file
   in the diff (`git diff 483e2800d..HEAD --stat -- corpus-idiomatic/` → 0).
8. **ACL / byte-freeze for ALL touched units** — `git diff --name-only
   483e2800d..HEAD` = exactly 4 paths: CU-019's LIMITATIONS.md +
   VERIFICATION.md, the report, the dispositions JSON. Nothing outside
   `examples/` and `lode/` (so no build input changed ⇒ suite binaries
   identical to the dispatch base — the reg-c07 byte-identity argument,
   spot-verified for this lane). No test files touched (pinned-test update
   rules N/A). No attribution trailers in either commit (checked). Branch
   local, not pushed.
9. **Register numbering** — tails at the fork (= controller HEAD at fork,
   register files untouched by the lane): CBL-41 / PAS-26 / ABA-35 / KRD-29
   / CLG-28; ABA-36 free at the fork AND at current controller HEAD
   (0 occurrences; no sections/ commits since `483e2800d`). The proposal
   is a NEW row (no invented amendment target); its corpus evidence rows
   are real PolicyId-valued recorded parameters (CU-023:14, CU-064:38,
   CU-226:56, CU-052:40 all read); DO/DON'T consistent with ABA-35's
   sidecar/FAM-2 laws.
10. **Controller-tree incident** — verified via the controller repo's
    reflog: `742bc66b8` (the misplaced VERIFICATION.md append; content =
    the lane's later `c709467e1` append) → `reset: moving to HEAD~1` back
    to `483e2800d`; controller worktree today has 0 tracked modifications;
    controller proceeded with `4ba5a1419`/`ab352a192`/`9a7f03162` on top of
    the restored base. Disclosed first-class in report §4.1.
11. **Orphaned processes** — `ps -axo pid,etime,command | grep
    test_driver`: none; no lingering r4p2a scratch processes.

## Findings

1. **[Low, disclosed, repaired — no action]** The controller-tree incident
   (report §4.1): one commit briefly landed on the controller's checked-out
   branch and was repaired in-session (`git reset --mixed HEAD~1` +
   `git checkout --`), verified by me via the controller reflog
   (`742bc66b8` → reset → `483e2800d`) and the controller's now-clean
   status. The COMMON-LAWS "commit on your lane branch only" law was
   momentarily violated; the disclosure is complete and honest, the repair
   surgical, and the controller has merged nothing of it (its subsequent
   commits sit on the restored base). Not gate-worthy: nothing persists to
   fix.
2. **[Low, cosmetic]** Report §1's near-miss parenthetical "(appendix has
   all 107)" cites CU-083:44/51, which are not appendix rows — they were
   completeness-sweep finds outside the subject gate (CU-083:51's
   "documented parameter" phrasing matches no gate family; its home is
   documentation-only either way). The appendix's 107 rows are exactly the
   gated set (verified by re-running the gate at base), so the load-bearing
   counts are unaffected.
3. **[Low, cosmetic]** The worker's extract script re-run at HEAD yields
   108 gated bullets (vs 107 at base) because the sharpened CU-019 bullet 2
   now matches the `parameter…deployment` family — an expected consequence
   of sharpening the text after deriving; the derivation itself was done
   at base (WO item 1 ordering) and reproduces exactly.
4. **[Controller finding, not the lane's — recorded, not dropped]**
   `reg-c07-lexer-columns:15`. Read R4P2L §5's three-point proof
   (pre-R4P1C parent `4f5d34d03` 17/17 OK → merge `ed6874f3f` FAILED :15 →
   base `483e2800d` and lane HEAD same FAILED :15, diff-outside-ACL empty).
   Spot-verified the byte-identity leg for THIS lane (no build input
   touched outside `examples/`+`lode/`). My own forced run did NOT
   reproduce the signature (0 hits — it is environment-sensitive:
   default-TMPDIR FAIL / fresh-TMPDIR OK). The controller has ALREADY
   ruled: commit `9a7f03162` enters it into the base record (18
   signatures) and clears the P2 lanes on this exact argument. Lane
   R4P2A's report does not mention it (its two runs didn't fire it either,
   and its WO predates the finding) — honest as far as its evidence went;
   the base-set refresh is the controller's, done.
5. **[Info]** Report §5's invalidated all-exit-1 five-route reading (zsh
   word-splitting) is a correct self-invalidations — I reproduced the same
   artifact class independently and discarded it the same way (diagnosed
   from stderr before recording exits).

## Dimension summary

- **A. Law compliance: PASS.** Diff confined to the WO ACL (4 files);
  accepted-row artifact byte-frozen (sha256 identical to base); fixtures
  byte-identical with five route exits 0 before/after; no ledger/register/
  test/compiler touched; no trailers; no push; coverage.jsonl absent from
  the diff.
- **B. Outcome honesty: PASS.** Zero-recorded-gap reality verified; SS1
  re-derived independently (107/89 at base; CU-019 the sole 148-class row);
  sharpened bullets match the artifact's actual parameterization shape and
  the landed ABA-35 text; all route/sweep/suite evidence reproduced by my
  own runs (17/17 base, 0 NEW).
- **C. Dispositions contract: PASS.** Entry well-formed, ledger-matched,
  terminal, honestly noted; the state-gate refusal is by design and the
  report says exactly that; ledger untouched (byte-identical after
  dry-run); the incident disclosure is true (reflog-verified).
- **D. Register proposal: PASS.** ABA-36 NEW, numbering free at fork and
  current controller HEAD; evidence rows real; laws consistent.

No REJECT-grade condition (no forced flip, no identity sidecar — no
sidecar at all, byte-frozen artifact; no weakened assertion; no hidden
limitation — the one process slip is disclosed, repaired, and verified).
Nothing left broken for a revise round to fix.

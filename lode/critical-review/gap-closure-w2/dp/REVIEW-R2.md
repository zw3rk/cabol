# D-P lane round-2 review — fix round after REVISE (gap-closure w2)

reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)

Fix round reviewed: `55b29d516..891d639fbb` (exactly one commit,
`891d639fb` "gap-closure(dp): round-2 report corrections —
corpus-presence claim (F1), threshold-v2 base set {15,16,17,18} (F2)")
on `family/dp-gap01`, worktree `/Users/angerman/Projects/zw3rk/cabol-dp-gap01`.
Whole-lane range re-checked where relevant: `ac04a625e..HEAD`. The D-P
controller ruling (w2-revise.dwf.ts LANES[1]) is explicit: "Report-accuracy
round (no code changes demanded)". The fix round obeys it exactly:
`git diff --name-only 55b29d516..HEAD -- src/ test/` → 0 files; the only
file changed is `lanes/DP-REPORT.md` (+80/−7).

## Verdict

**ACCEPT** — both round-1 findings are fixed correctly and their demanded
evidence is now true and independently re-derived by this review; the two
observations are recorded exactly per the ruling; no code, test, pin, or
corpus byte moved. The round-1 merge precondition (PC-03 re-pin by the
controller at merge) stands and is faithfully re-recorded — it is not a
lane defect and does not block ACCEPT.

## Per-finding dispositions

1. **F1 [blocking, report-only] — false corpus-absence claim in §3.4:
   FIXED.** The false parenthetical is deleted; §3.4 now states the true
   state and closes the gap with the 8-unit base-vs-HEAD corpus check
   (DP-REPORT.md:201-219). Every quantitative claim in the rewritten
   section re-derived by this review, all true:
   - `git ls-tree -r ac04a625e -- examples/corpus-idiomatic | wc -l` → **1232**
     (report: 1232 — matches).
   - `ls examples/corpus-idiomatic/cardano-2026-08-29/ | wc -l` → **154**
     units, `find … -name "*.pascard" | wc -l` → **154** (report: 154 on disk).
   - `git status --short examples/` → clean.
   - 8-unit corpus check RE-RUN by this reviewer through the lane's HEAD
     binary and a fresh detached base worktree of `ac04a625e`
     (`git worktree add --detach /tmp/dp-r2-base ac04a625e`, `direnv allow`,
     shared dune cache): CU-001/013/017/035/048 exit 0 (names identical:
     CardanoFoundationTemplateAnonymousData / …Decentralize /
     …EscrowAiken / …TokenTransfer / Nebula); CU-012 exit 1
     `CU-012-….pascard:123:13: error: [PASC-P5-E010] unknown v2 requirement
     "Datum"`; CU-201 exit 1 `…CU-201-nft-mint.pascard:36:39: error:
     [PASC-E2001] syntax error near unexpected token…`; CU-207 exit 0
     `name: GimbalabsHeliosFaucet`. **base ≡ HEAD on all eight**, exits and
     diagnostics identical — exactly what the report now records. The lane's
     own claimed rerun is materially corroborated: `/tmp/dp2-base` exists
     holding base content (lane's new files `src/pascard/output_datum.ml`,
     `test/pascard/test_output_datum_reads.ml` absent) with a threshold-v2
     OUnit log dated 2026-10-03T20:53.
   The ruling's demanded closing evidence ("record the controller-reviewer's
   8-unit base-vs-HEAD corpus check as the closing evidence") is recorded
   (§3.4 cites the round-1 dossier §checks item 6 by path) and re-proven here.
2. **F2 [minor, report-only] — incomplete threshold-v2 base set: FIXED.**
   §3.3 (DP-REPORT.md:171) and §3.5 (:239) now record the base failure set
   as {15, 16, 17, 18} with the round-2 provenance note. Independently
   re-derived at my own clean base worktree:
   `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune exec -j 1
   test/pascard/test_threshold_v2.exe` at ac04a625e → exit 1,
   `Ran: 19 tests … Failures: 4`, dot-line `FFFF`, failing cases exactly
   `threshold-v2:15:v2 size and cost envelopes`, `:16:v2 CLI matrix`,
   `:17:DEF-H-08 eval signer default replaced`, `:18:DEF-H-08 compile
   --source routes by flag position`. At HEAD the same suite runs
   `Ran: 19 … Failures: 1` (:15 only) — the material claim "this tree's set
   is a strict subset" re-verified. (Note: :16 fails in a proper git
   worktree too, so the report's "plausibly environment-sensitive" hedge is
   conservative, not wrong.)
3. **F3 [observation, controller-owned] CU-207 stale baseline: recorded
   per ruling, correctly.** Recorded in §3.4 (DP-REPORT.md:221-228) as
   controller-side, record-only. Facts re-verified: the unit's
   VERIFICATION.md:42 records `exit: 1 … [PASC-E2306] … :68:8`, while live
   `pascard parse` exits 0 (`name: GimbalabsHeliosFaucet`) at base AND at
   HEAD; the artifact header (line 61) names `lane: w1-cu-207-pascard`
   (predates this lane). Corpus records untouched:
   `git diff --name-only ac04a625e..HEAD -- examples/` → empty. The ruling's
   prohibition is obeyed: `grep -n "CU-057" lanes/DP-REPORT.md` → no matches
   (D-L's finding is not mentioned).
4. **F4 [observation, merge precondition] PC-03 pin: recorded, unchanged,
   still stands for the controller.** §6 item 10 re-records it
   (DP-REPORT.md:403-405); the pin files are untouched by the whole lane
   (`git diff ac04a625e..HEAD -- test/pascard/test_pc03_installed_api.ml
   test/pascard/installed_api_baseline.json` → empty). Re-derived both
   sides: at base, `dune build @install` then the pc03 suite → `Ran: 3
   tests … OK`, exit 0; at HEAD, pc03 runs `Ran: 3 … Failures: 1` ("not
   equal" digest). The controller must re-pin at merge exactly as for R-P
   (`e09c16cdf`, which is in this lane's base). **Merge precondition
   carried forward — do not merge without the deliberate re-pin.**

No silently-dropped findings: all four round-1 items appear in the fix
commit message, §3.3/§3.4/§3.5, and §6 item 10.

## Fix-round diff audit (round-2 scope)

- **ACL:** the fix round touches exactly one file,
  `lode/language-family/gap-closure-2026-10-03/lanes/DP-REPORT.md` — the
  lane-report path COMMON-LAWS puts in the ACL. Whole-lane surface remains
  `src/pascard/*`, `test/pascard/*`, the report, and the round-1 reviewer's
  own dossier commit. No out-of-ACL paths.
- **No weakened assertions:** zero test-file changes this round
  (`git diff 55b29d516..HEAD -- test/` → 0 files).
- **Additive-only:** code byte-identical to the round-1-reviewed tree
  (0 files changed under src/ and test/), so round-1's verified lowering/
  routing/fail-closed analysis carries over unchanged. The report's §6.10
  disclosure that golden-uplc / compile-examples were not re-run is honest
  and soundly justified on exactly this basis.
- **Git laws:** fix commit `891d639fb` full-format shows Author/Commit
  only — no attribution trailers; no tags at HEAD; no upstream for
  `family/dp-gap01` (`git rev-parse --abbrev-ref family/dp-gap01@{upstream}`
   → "no upstream configured") — never pushed; worktree clean.
- **Scope creep:** none. Every added block (round-2 preamble, §1 commit-table
  row, §3.3/§3.5 corrections, §3.4 rewrite, §6 item 10) maps one-to-one to a
  finding or a ruling clause.

## Checks run (this reviewer, lane worktree at HEAD unless noted)

1. **Serialized build** — `DUNE_CACHE=enabled direnv exec . dune build -j 1`
   → **BUILD_EXIT=0**.
2. **Lane suite** — `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv
   exec . dune exec -j 1 test/pascard/test_output_datum_reads.exe` →
   `.............................  Ran: 29 tests in 0.61 seconds.  OK`
   (29/29, matches the report's §6.10 record).
3. **Pascard scope** — `DUNE_CACHE=enabled direnv exec . dune test -j 1
   test/pascard/` → exit 1 from exactly the three documented cases:
   `flagship-envelope:5` "native artifact and sizes" (`Ran: 16 … Failures:
   1`, "FC01 pretty ceiling status changed (re-pin deliberately): exceeded
   245323 > 30000" — pre-existing at base per round 1);
   `threshold-v2:15` (`Ran: 19 … Failures: 1` — :15 only);
   `pascard-pc03-installed-api` (`Ran: 3 … Failures: 1`, digest "not
   equal" — the documented lane-caused pin movement, F4). No other
   failures.
4. **Threshold-v2 at base (F2 re-derivation)** — clean detached worktree of
   ac04a625e, own build: exit 1, `Ran: 19 tests in 1.36 seconds. FAILED:
   … Failures: 4`, cases exactly :15/:16/:17/:18 (names quoted in
   disposition 2). HEAD-side strict-subset claim confirmed.
5. **8-unit corpus check (F1 closing evidence re-run)** — base ≡ HEAD on
   all eight; exits, names, and diagnostics identical (disposition 1).
6. **COMMON-LAWS fixture pin check** —
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
   pascard,abas,karda,clog}`:
   `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c .cabol`,
   `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196 .pascard`,
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9 .abas`,
   `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153 .karda`,
   `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5 .clog`
   — all five byte-identical to the report's and round-1's recorded pins.
   Route exits: cabol parse → exit 1 (`CABOL-SYNTAX-ERROR … :10:36`);
   pascard parse → exit 1 (`[PASC-E2001] … :2:5`); adabasic parse →
   exit 1 (`[ABAS-E2101] TARGET requires a dotted target name` at 2:1);
   karda check → exit 1 (`karda syntax line 1, column 1…: unexpected
   character`); cardalog check → exit 1 (`CLOG-LC2-E-PARSE … :1:33:
   invalid character '['`). **Five real located rejections, not direnv
   artifacts** — the recorded pre-lock rejection baseline, unchanged.
7. **pc03 at base (F4 re-derivation)** — `dune build -j 1 @install` →
   exit 0, then pc03 suite → `Ran: 3 tests … OK`, exit 0.
8. **CU-057 prohibition** — `grep -n "CU-057" lanes/DP-REPORT.md` → no
   matches.

Not run by this review (unchanged from round 1 for the same reason): the
full-repo serialized suite (controller runs it at merge) and the
golden-uplc / compile-examples gates — the round-2 commit changes only
report text; the code is byte-identical to the round-1-reviewed tree, for
which round 1 already recorded those comparisons, and the report discloses
the non-rerun with that exact justification (§6.10).

## New findings

None. The fix round did exactly what the ruling demanded, nothing more,
and every claim it added survived independent re-derivation.

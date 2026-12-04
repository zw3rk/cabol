verdict: ACCEPT

# R4-P2 lane R4P2C (cabol) — round-2 focused re-review (R2 fix round)

reviewer: GLM-5.3 (residual-closure r4 R4P2C round-2 focused re-review, fresh context)

Worktree `/Users/angerman/Projects/zw3erk/cabol-r4p2c-res01`, branch
`family/r4p2c-res01`. Anchors verified from git log before reviewing:
round-1 review commit `f7178b5bb` (verdict REVISE, three documentation
findings), then exactly two fix commits: `8a73204cd` (corpus corrections)
and `6bb5d0b84` (report corrections). Reviewed diff `f7178b5bb..6bb5d0b84`,
with full-lane spot checks against base `483e2800d`. Everything below was
run or read by me this session from this worktree.

## Fix-diff nature (documentation-only: PASS)

- `git diff --name-only f7178b5bb..6bb5d0b84` = exactly 7 files: 3 corpus
  LIMITATIONS.md + 3 corpus VERIFICATION.md (CU-045, CU-207, CU-214) +
  `lanes/R4P2C-REPORT.md`. All `.md`; zero `.cabol/.pascard/.abas/.karda/
  .clog`, zero `src/`, zero `test/`, zero ledger/coverage bytes.
- The dispositions JSON is NOT in the fix diff (`git diff
  f7178b5bb..6bb5d0b84 -- …R4P2C-dispositions.json | wc -l` → 0) and reads
  `[]` at HEAD — unchanged, so round-1's contract validation stands (0
  flippable cabol rows; `[]` the only valid file).
- Full lane at HEAD stays documentation-only: `git diff --name-only
  483e2800d..HEAD` = 133 files = 132 `.md` + the `[]` dispositions JSON;
  `grep -cv '\.md$'` on the name list → 1 (that JSON). No artifact, src,
  or test byte changed anywhere in the lane.
- Both fix commits: plain author, no Co-authored-by/Generated-by/
  Assisted-by trailers (grepped the last 2 commits' bodies → none).
- Verbatim-original law (script check, base `483e2800d` vs HEAD): all
  three LIMITATIONS bullet lines are pure appends of the original bullet
  text (CU-045 base-len 354 → head-len 1962, CU-207 217 → 867, CU-214
  289 → 1388; `head.startswith(base)` true for all three) and each sits
  inside its file's `## cabol` section (CU-045 line 24 in 7..29, CU-207
  line 32 in 22..38, CU-214 line 14 in 7..19). CU-045's rewrite replaced
  only the lane-appended R4-P2 clause tail; the pre-lane bullet text is a
  byte-exact prefix. The three VERIFICATION.md changes are pure appends
  (CU-045 one line under the existing `## R4-P2 R4P2C provenance`
  heading; CU-207/CU-214 heading + one line each at EOF).

## Round-1 findings — each verified fixed

**F1 (HIGH) — CU-045 clause: FIXED.** The rewritten clause (8a73204cd)
names the NFT/LP/Admin asset identities as the served external-config
component ("…are external configuration — the compile-time parameter
channel now exists (CBL-41 … SUB-PARAM-1) … configures what the policy
checks, never what the script IS") and WS-POOL-HASH as the own-identity
residual ("WS-POOL-HASH — this placeholder is the script's OWN identity
… Named residual: own-identity (FAM-2), unblocking only via a context
self-hash role"), with the seven deliberately-undeclared parameters kept
as dead consumers ("the consumers are the recorded gaps, not the
parameter channel"). Checked against the artifact in this worktree:
`.cabol:79` "keyed on WS-POOL-HASH (the pool address's script
credential)" and `:105-106` "WS-POOL-HASH is the pool address's own
script / hash (a spending validator has no self-hash binding" — both
cites accurate. The load-bearing sentences match the CU-044 pattern
verbatim where it matters (own identity / not parameterizable /
hash-after-apply fixpoint / no self-hash binding / queued controller
decision) — I read CU-044's clause at its LIMITATIONS.md:19 side by side.
The report's own table row (R4P2C-REPORT.md:223, "mixed (external served
+ own-identity residual)") now matches the delivered clause, and the
round-1 36/10-vs-35/11 delta closes by the single-row move round-1
established (CU-045 was the review's only collision; external 36−1=35,
mixed 10+1=11). CU-045's VERIFICATION.md gained the dated correction
line under the keyed provenance heading, naming the error and its
artifact evidence.

**F2 (MEDIUM) — CU-214#6 / CU-207#9 derived: FIXED.** Both bullets now
carry appended R4-P2 clauses plus keyed provenance lines:
- CU-214 — mixed: WS-EXPIRY/WS-OWNER-PKH served (CBL-41 sidecar
  spelling), govActionId the dead-consumer residual. Artifact cites
  verified in this worktree: declarations at `.cabol:179/:180`, live
  consumers at `:267` ("IS AFTER WS-EXPIRY") and `:277` ("USING
  WS-OWNER-PKH …") — exactly the cited lines.
- CU-207 — dead-consumer residual: the two carriers declared at
  `.cabol:84-85` and grep over the whole artifact shows those are their
  ONLY occurrences (unreferenced), the CU-031 class as claimed.
Set-level mechanical confirmation of the corrected derivation of record:
`git grep -c "R4-P2 (2026-10-13" HEAD -- '*/LIMITATIONS.md'` totals 68
clauses across 65 files, and `git diff --name-only 483e2800d..HEAD --
'*LIMITATIONS.md' | wc -l` = 65 — exactly "68 rows / 65 units". The
arithmetic reconciles with the kept round-1 partition (66+41 → 68+39 =
the same 107 (a) bullets; the fix section states the two bullets move
from unrecorded to derived, i.e. round-1's "41 each with a recorded
reason" was overcounted by exactly these two — which is what finding 2
said). A keyword cross-classification of all 68 clauses found the
marker-bearing set (own-identity/mixed), shape ×2, machinery ×1,
dead-consumer rows including CU-207, and CU-214 carrying both the served
and dead-consumer components — consistent with the claimed 35/16/12/2/
2/1; my crude keyword tally is not precise enough to be the count of
record and I do not present it as one.

**F3 (LOW) — stale self-HEAD: FIXED.** The report header (6bb5d0b84) now
reads "round-1 lane HEAD `0ede801f0` … CORRECTION at review: the round-1
text recorded lane HEAD `04caa6dd2` — a pre-amend hash invalidated when
the report commit was amended to insert it; the amended report commit is
`0ede801f0`", and enumerates the two fix commits without citing a hash
the report commit cannot know of itself. Verified `0ede801f0` is indeed
the parent of the fix commits and `f7178b5bb`'s child in git log.

The fix report also keeps the round-1 text as history per the stated
L2A/R4P1C precedent and confines corrections to the dated R2 section and
header — no rewriting of the reviewed record.

## Gates (fix scope, run this session at HEAD=6bb5d0b84)

- Build: `DUNE_CACHE=enabled direnv exec … dune build -j 1` → exit 0
  (dune "Entering/Leaving directory" the worktree; the surrounding banner
  is direnv's env-load message, not dune output). Scheduling law honored
  (-j 1; no parallel runners).
- Route sweep, the round-1 dossier's exact invocation re-run:
  `python3 scripts/test/family/route_sweep.py --langs cabol --out
  /tmp/r4p2c-r2-sweep-cabol.jsonl` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0` /
  `  cabol     HOLD 154  IMPROVE   0  REGRESS   0`, exit 0 — 0 REGRESS ✓,
  and 0 IMPROVE the expected no-ledger-change shape.
- Fixture pins: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,
  karda,clog}` → e04afa5e…79e3c / 3a8ae2ce…6196 / 964b9604…49d9 /
  ad279f33…6153 / a806be07…2ff5 — all five byte-identical to the
  report's recorded digests (R4P2C-REPORT.md:443-447).
- No contention was observed; nothing recorded as inconclusive.

## Not run / limits

- I did not re-run the full failure-set dune test gate — the fix scope
  names build + sweep + pins, and the diff is documentation-only (no
  byte any test reads changed; round-1 verified no test under test/
  reads any touched file).
- I did not independently recount the 39-exclusion itemization or
  re-derive the 107-(a) universe from scratch; I verified the two new
  rows' gating and content directly, the 68/65 row/unit count
  mechanically, and the 68+39=107 arithmetic against the kept round-1
  partition. The 107 universe itself is the round-1 reviewer's
  hand-verified base.
- My keyword classification of the 68 clauses is a cross-check only
  (fuzzy phrasing makes it imprecise); the classification of record
  rests on the clauses I read and round-1's hand count.

## Verdict

ACCEPT — the fix is exactly the documentation-only round the REVISE
asked for: all three findings fixed per their dossier instructions
(F1 to the CU-044 pattern with the artifact's own-hash named as the
FAM-2 residual and the external components served; F2 both bullets
derived with accurate artifact cites and the corrected 68+39=107
derivation of record; F3 the self-HEAD corrected with cause), zero
artifact/src/test bytes anywhere in the lane at HEAD, dispositions
unchanged `[]`, and the fix-scope gates green on my own runs (build
exit 0, sweep 154 HOLD / 0 REGRESS, pins 5/5).

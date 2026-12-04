verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r4 R4-P3 round-2 focused re-review, fresh context)

Scope: the fix commit 9ec9627a0 (parent 606af5437, the round-1 REVISE
dossier) on lane R4-P3 (CC-0238 recorded posture), worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p3-res01`, branch
`family/r4p3-res01`. I verified the fix diff's documentation-only scope
name-by-name, re-extracted every published bullet of the corrected
69/21 derivation at its claimed index with my own parser, checked each
round-1 finding F1-F4 against the actual file bytes, spot-checked three
register citations verbatim, and re-ran the lane's three gates myself
this session. The controller repo was not written.

# Summary of the verdict

All four round-1 findings are fixed and verifiable in the tree. F1 (the
HIGH derivation-recall defect) is resolved by the faithful extension: the
five mechanically-admitted units (CU-089, CU-107, CU-161, plus
adjudicated-IN borderlines CU-105 and CU-230) now carry full posture
sections with in-section mesh-edge adjudications, every named exclusion
in REPORT §3 carries a reason I checked against the actual bullet texts,
the report's framing inversion is corrected, and the re-count (69
bullets / 21 units) re-derives exactly under my own extraction. F2's
false ledger-refresh claim is replaced with a statement I verified
against the dispositions file, the WO, and the actual coverage.jsonl
row. F3's asymmetry is resolved by an explicit edge note naming both
mirror adjudications. F4's two nits are corrected to the true numbers.
All gates reproduce. No new findings.

# STEP 0 — inputs read

- Round-1 dossier: `lode/critical-review/residual-closure-r4/r4p3/REVIEW.md`
  (F1 HIGH recall, F2 MEDIUM false claim, F3 LOW asymmetry, F4 NIT).
- Fix diff: `git show --stat 9ec9627a0`, `git diff --numstat
  606af5437..9ec9627a0`, full diffs of CU-087/CU-084/REPORT hunks.
- Corrected derivation of record:
  `lode/language-family/residual-closure-2026-10-05/lanes/R4P3-REPORT.md`
  (read in full, §1-§9).
- Register spot-checks (three, ask required two), verbatim:
  - Goal law `lode/language-family/RESIDUAL-CLOSURE-2026-10-05.goal:131-132`:
    "Higher-order callbacks close by recorded posture (CC-0238) — do not
    invent interpreter surfaces."
  - SUB-PARAM-1 at `STYLE-GUIDE.md:2145` (corpus-translation-2026-09-17):
    "values are DATA ONLY: the channel must not carry functions (CC-0238
    posture)".
  - CBL-25 at `STYLE-GUIDE.md:667-684`: "Parameterized subroutines —
    `PERFORM <paragraph>` passes nothing; `CALL` invokes only the
    documented builtin spellings (LD-C4) … There is no user-defined
    FUNCTION/PROCEDURE definition".
  - Bonus: DESIGN-REVIEW §1 precedence (b) > (c) > (a) with the
    multi-blocker precedent verbatim at
    `R4-parameterization-design/DESIGN-REVIEW.md:59-61` ("a bullet like
    CU-087-cardalog names both scalars and callbacks — it counts once, as
    (b)"), and the dossier's (b) row 17/9/8/13/18 = 65/18 at :67-70 — the
    borderline adjudications' cited precedent exists and says what the
    lane claims. ("SS1" is the campaign's standing shorthand for the
    dossier's §1 taxonomy method — used identically in WO-R4P2C/P/L —
    not a dangling citation.)

# STEP 1 — fix diff is documentation-only: VERIFIED

`git diff --numstat 606af5437..9ec9627a0` = exactly 13 files, all
Markdown:

- 5 new `## R4-P3 CC-0238 posture` sections: CU-089, CU-105, CU-107,
  CU-161, CU-230 LIMITATIONS.md (49-51 lines each, all insertions).
- 5 new `## R4-P3 R4P3 provenance` blocks in the same units'
  VERIFICATION.md (12 lines each, all insertions; each names the fix
  round per round-1 F1 — read all five).
- In-place edits confined to lane-added bytes: CU-087
  LIMITATIONS.md (+23/-1: F2 sentence + F3 edge note), CU-084
  LIMITATIONS.md (+0/-1: karda spelling-table row), lanes/R4P3-REPORT.md
  (+163/-56).

Zero paths under `src/` or `test/`, zero artifact extensions
(.cabol/.pascard/.abas/.karda/.clog), no coverage.jsonl / ledger /
register / style-guide file in the diff (the ledger lives at
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` and is absent).
Vs the lane base `c07fd7ec2`: `git diff --numstat c07fd7ec2..9ec9627a0`
shows deletions = 0 on every line — the corpus diff is pure append; the
round-2 deletions net out against bytes the lane itself added. Commit
message: plain, one paragraph — trailer-pattern grep over `%B` found no
matches (exit 1); no Co-authored-by or attribution of any kind. Push:
branch has no upstream, `origin/family/r4p3-res01` does not resolve,
`git remote -v` is empty — nothing pushed.

# STEP 2 — F1 (HIGH): FIXED and re-derived

a) **The five units' counted bullets exist at their claimed indices and
name the function shape.** I wrote an independent extractor (canonical
`## cabol/pascard/adabasic/karda/cardalog` sections by exact header
match, so `## karda — R…` disposition sections are excluded; numbered
`- ` bullets per section) and ran it over all 21 units' REPORT §4
claims: **69/69 verified, 0 failures**, per-language re-derivation
cabol 15 / pascard 19 / adabasic 18 / karda 7 / cardalog 10 = 69 —
exactly the §3 table. The five extension units, read line-by-line:
- CU-089 adabasic #3 at LIMITATIONS.md:11 — "Function abstraction
  (normalize_time_range, resolve_lower, resolve_upper) untranslated:
  FUNCTION is an ABA-20 gap"; pascard #6 at :90 — "Private helpers
  undeclarable — PAS-15(7) function/return gap". Posture section :114;
  counted-bullet list :119-120; non-counted cells (cabol/karda/cardalog)
  excluded with named reasons at :146-155 (I checked the reasons against
  the actual karda/cardalog bullets: branching/arithmetic lead; the
  no-Horn-spelling subject is the value-level classification — accurate).
- CU-107 pascard #3 at :24 — "has_valid_payment helper (:14-26) inlined
  into the Buy guard — function declarations are a gap (PAS-15(7))";
  adabasic #9 at :44 — "No functions/constants on the locked surface…
  (ABA-13/16/20)". Posture :76; exclusions :108-116 (cabol #1's named
  blockers are indeed all data-shape; I read the cabol #1 bullet).
- CU-161 adabasic #5 at :47 — "No functions/fixpoints construct (ABA-20)
  for the helper library (dropFast/dropR, tokenPairsUnion, …)".
  Posture :118; exclusions :148-157.
b) **Borderlines adjudicated explicitly.** CU-105 adabasic #8 at
LIMITATIONS.md:16, counted IN by an in-section "Mesh-edge adjudication
(explicit)" paragraph (function form a leading named blocker; same
multi-blocker shape as counted CU-208 adabasic #2 and CU-107 adabasic
#9; DESIGN-REVIEW SS1 precedence — precedent verified verbatim, see
STEP 0). CU-230 adabasic #3 at :40, counted IN with the same explicit
in-section paragraph ("'No functions' is the leading named blocked form
and the subject (the two-entry library API) is itself a function
library"). CU-230 pascard #5 at :28 OUT with the recursion-leg reason —
I read the actual bullet: "Poly.getG2Commitment is foldLeft recursion…
PAS-15(7) functions/recursion, PAS-15(6) iteration, PAS-15(11)
arithmetic" — the OUT reason (subject is the fold walk; the citation
rides the recursion leg with (6)/(11) co-named) is faithful to the
bullet text. CU-105's non-adabasic exclusions also check out against
the actual sections (pascard/cabol cells name input-enumeration,
data-shape, and list-count blockers; no function form named — verified
by reading both sections).
c) **The re-count reconciles.** My extractor re-derived 69 bullets / 21
units; §4's six concentrated units sum 6+6+8+10+8+8 = 46; the 15-unit
tail sums 23; per-language splits match §3 exactly (see a); +7 bullets
/+5 units over round 1's 62/16 (62+7 = 69, 16+5 = 21).
d) **Every named exclusion is disclosed with a reason in §3**
(REPORT :151-185): CU-233; the non-counted cells of CU-089 (cabol/
karda/cardalog), CU-107 (cabol #1/adabasic #2/karda #2/cardalog #1),
CU-105 (cabol #1/#2, pascard, cardalog #1/#2, karda), CU-161
(karda/cabol/pascard/cardalog), CU-230 (remaining cells); CU-001
pascard #3, CU-047 pascard #7, CU-210 pascard #5, CU-204 cabol #4;
CU-051, CU-213; the CU-043/CU-045 list-helper class. All present; the
ones I could check against actual bullet texts (the five extension
units' cells) are accurate.
e) **The framing inversion is corrected** (REPORT §3 :118-134): "That
framing was inverted: a faithful application of the stated subject test
admits MORE units than the dossier's 18, not two fewer … The true
residual disagreement with the dossier is per-bullet membership inside
shared units, not a unit shortfall" — with the only named dossier-only
candidate (CU-233) kept and reasoned.
f) **§2 restates the rule reproducibly** (REPORT :65-93): IN iff the
function form is itself a named blocked form (leading or sole; a
multi-blocker naming it counts once as (b)); IN on wrapper-subject
grounds disclosed per unit; OUT reasons enumerated (absent from named
blockers; recursion/fold-leg citation; list-helper class; no-gap
disclosure). Round 1's failure mode (in/out assignments not derivable
from the text) is closed — I applied the text's test to every extension
and borderline bullet myself and got the published assignment each time.

# STEP 3 — F2 (MEDIUM): FIXED

CU-087 LIMITATIONS.md:146 now reads "The karda row's ledger note keeps
its R4P2K refresh unchanged… CU-087 is not in R4P3-dispositions.json:
the WO names CU-083/085/088 only (the controller applies those), so no
further refresh of this row is implied by this lane." Cross-checked
against the tree:
- `lanes/R4P3-dispositions.json` carries exactly CU-083, CU-085, CU-088
  (read in full; no CU-087 entry).
- `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-087 karda row:
  revision "… r4-p2-k (2026-10-13)" (R4P2K, not R4P3), state
  recorded-gap, and the note contains verbatim "its helpers take caller
  callbacks and fold walks — the higher-order-callbacks class" and "the
  (b) callback posture stays with the R4-P3 posture lane" — the quoted
  text in the corrected sentence matches the ledger row byte-for-byte
  in substance.
- `WO-R4P3.md:32-34`: "DISPOSITIONS: for recorded-gap rows in the class
  (karda CU-083/085/088 named by R4P2K)" — the WO claim is accurate.

# STEP 4 — F3 (LOW): FIXED (edge-note resolution; count stays 69)

CU-087 LIMITATIONS.md:157 adds the explicit edge note: "cabol #4 sits on
the mesh edge, counted IN on wrapper-subject grounds: its subject
one_to_one_with_redeemer is itself the function-shaped form — the second
source helper, whose body consumes the caller-supplied validation_logic
callback — while its named blockers are data-shape… The mirror
adjudications apply the same rule to their texts: CU-084 karda #3 OUT
(…) and CU-086 cabol #4 OUT (…)". The bullet was kept (not dropped), so
the re-count still reflects it: my extractor verified CU-087 cabol #4 at
its claimed index and the total is 69, per the accepted either-resolution
rule — the asymmetry (an edge bullet with an in-section rationale on one
unit and silence on its structural twin) is gone.

# STEP 5 — F4 (NIT): FIXED

- REPORT §7 :313-328 now states the true round-1 range: "34 files — 32
  modified (16 × LIMITATIONS.md, 16 × VERIFICATION.md) + 2 new (…)" —
  I re-ran `git diff --name-status c07fd7ec2..a0fba67c3`: 34 files,
  32 M + 2 A. It also honestly describes the fix round's adds (the five
  extension units' two files each) and in-place edits (REPORT, CU-087,
  CU-084).
- CU-084's spelling table: the karda row is removed (diff = 1 deletion,
  exactly that row); the adjacent karda-cell disclosure sentence remains
  at CU-084 LIMITATIONS.md:128 ("The karda cell records the same subject
  from the purpose side… its strict-mesh (b) bullet set is empty…").

# STEP 6 — gates re-run by me this session (serialized, worktree, -j 1)

    $ DUNE_CACHE=enabled direnv exec . dune build -j 1
    BUILD_EXIT=0

    $ DUNE_CACHE=enabled direnv exec . python3 scripts/test/family/route_sweep.py --langs karda
    sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
      karda     HOLD 154  IMPROVE   0  REGRESS   0
    SWEEP_EXIT=0

    $ shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
    e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
    3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
    964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
    ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
    a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
    → all five byte-equal fixture-pins-stage0.txt (a docs-only diff
    cannot move them — verified).

The sweep was also re-run in the ask's exact bare form
(`python3 scripts/test/family/route_sweep.py --langs karda`, no direnv
wrapper): identical output, `SWEEP_BARE_EXIT=0`. Both invocations agree
with the lane's recorded result.

# What was verified clean

Everything in STEPS 1-6 above: documentation-only scope (name-by-name),
pure append vs base, no trailers, no push, 69/69 bullets at claimed
indices via my own extractor, per-language and concentration arithmetic,
borderline adjudications against actual bullet texts, exclusion reasons
against actual section contents (five extension units in full; CU-087
and CU-084 diffs in full), the dispositions file, the CU-087 ledger row
(revision r4-p2-k), the WO's disposition scope, three register citations
plus the DESIGN-REVIEW precedence, and all three gates re-run.

# New findings

None blocking; none material. Two observations for the record, neither
a defect: (1) the extractor convention (numbered `- ` bullets within
exact-match canonical sections) is my reading of the lane's stated
method — it reproduced every claimed index, which cross-validates it,
but bullet-ordering conventions in prose files are inherently a parsing
choice; (2) REPORT §2's first-cut regex count (141/62) rides
scratch-side scripts outside the repo, so I verified the final
adjudicated class at the bullet level rather than re-running the regex.

# What I did not check (honesty)

- I did not re-run the five fixture parse/check routes or the three
  disposition-row KARD-E2832 routes — round 1 ran them; they are not in
  this round's gate list, and nothing in the docs-only diff could move
  them.
- I did not re-validate R4P3-dispositions.json against
  `apply-dispositions.py` (round 1 did); I read the file and confirmed
  its entry set and the matching ledger rows' recorded-gap state
  directly.
- Register citations: I spot-checked three of the seven rows the
  round-1 dossier verified (the ask required two); the remaining four
  (PAS-15(7), ABA-20, KRD-15, CLG-15) rest on round 1's verbatim
  verification.
- The dossier's own per-bullet (b) rows were never published (REPORT §8
  item 1) — the 65/18 expectation is verified only as the DESIGN-REVIEW
  §1 table total, not row-by-row; the report discloses this itself.

# Verdict

ACCEPT. The round-1 required-for-next-round list is satisfied in full
(F1 by the extension route the round-1 review itself sketched, F2/F3 by
the exact one-line/edge-note fixes, F4 both nits). The derivation of
record is now re-derivable from its own stated method — I re-derived it
— the false claim is gone, the asymmetry is adjudicated in-tree, and
all gates reproduce under my own runs. No surface, artifact, ledger, or
register byte moved; the campaign's protection laws are untouched.

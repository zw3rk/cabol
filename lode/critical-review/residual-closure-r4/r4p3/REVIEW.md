verdict: REVISE

reviewer: GLM-5.3 (residual-closure r4 R4-P3 lane review, fresh context)

Scope: lane R4-P3 (CC-0238 recorded posture), worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p3-res01`, branch `family/r4p3-res01`,
range `c07fd7ec2..HEAD` (73c5e5d5a posture record, a0fba67c3 report +
dispositions). Dimensions reviewed: A law compliance, B derivation honesty,
C posture-note quality, D dispositions + gates. Everything load-bearing was
re-derived or re-run by me this session (method and tails below).

# Summary of the verdict

The lane is spotless on dimension A (zero surface, byte-verified), its
published row list is 62/62 precise (every claimed bullet exists and names
the function shape), all register citations verify verbatim, all gates
reproduce under my own runs, and the dispositions' claim structure around
KARD-E2832 is honest. But the derivation has a recall defect: at least four
corpus units carry LIMITATIONS bullets that pass the lane's own stated
strict subject test — and are structurally identical to bullets the lane
DID count — yet are excluded from the class without disclosure, while the
report's exclusion story for CU-089 addresses only that unit's cabol
sum-type bullet. Since the derivation record IS this lane's deliverable,
an under-inclusive, not-re-derivable class list with an incomplete
mesh-edge disclosure is a revise, not an accept. One additional false
factual claim (CU-087's ledger-refresh sentence) must also be corrected.
All fixes are mechanical docs edits; zero surface work is required.

# Findings

## F1 — HIGH — derivation recall: the strict-mesh tail is under-inclusive and the exclusion disclosure is incomplete

`lode/language-family/residual-closure-2026-10-05/lanes/R4P3-REPORT.md`
§3 (lines 105-121) and §4 (lines 152-165) publish a 10-unit single-bullet
tail and disclose exactly two dossier-only unit exclusions (CU-089, CU-233)
plus four named edge-OUTs (CU-001 pascard #3, CU-047 pascard #7, CU-210
pascard #5, CU-204 cabol #4). My independent sweep of all 154 LIMITATIONS.md
files for bullets whose named blocked form is the function shape found
additional admissible rows the report does not mention:

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/LIMITATIONS.md:11`
  (adabasic): "Function abstraction (normalize_time_range, resolve_lower,
  resolve_upper) untranslated: FUNCTION is an ABA-20 gap" — the named
  blocked form IS the function; no no-gap qualifier. Structurally identical
  to counted CU-131 adabasic #6 ("get_ratio datum method dropped:
  user-defined functions unattested (ABA-20)").
- Same file `:90` (pascard): "Private helpers undeclarable — PAS-15(7)
  function/return gap" — identical in shape to counted CU-013 pascard #9
  ("has_delegate helper … no function declarations (PAS-15(7))").
  The report's stated CU-089 exclusion reason ("its CBL-25 bullet's subject
  is a 5-constructor sum TYPE — the blocked form is a type, not a
  function", REPORT §3 lines 107-110) is true of the cabol bullet at :23
  but says nothing about these two bullets; the exclusion as argued does
  not cover the unit.
- `examples/…/CU-107-opshin-example-nft-marketplace-validator/LIMITATIONS.md:24`
  (pascard): "has_valid_payment helper (:14-26) inlined into the Buy
  guard — function declarations are a gap (PAS-15(7))" and `:44`
  (adabasic): "No functions/constants on the locked surface: helper
  has_valid_payment is inlined as rationale comments … (ABA-13/16/20)" —
  both structurally identical to counted CU-058 (must_be_signed_by
  inlined, CBL-25/PAS-15(7)) and CU-208 (traceIfFalse inlined).
- `examples/…/CU-161-plinth-plutarch-comparison-smart-tokens-/LIMITATIONS.md:47`
  (adabasic): "No functions/fixpoints construct (ABA-20) for the helper
  library (dropFast/dropR, tokenPairsUnion, …)" — named blocker is the
  function construct.
- Borderline-admissible, also undisclosed:
  `examples/…/CU-105-opshin-example-marketplace/LIMITATIONS.md:16`
  (helper functions inlined; functions/loops/constants multi-blocker —
  but counted CU-208 names trace/print alongside FUNCTION the same way)
  and `examples/…/CU-230-scalus-bilinear-accumulators/LIMITATIONS.md:40`
  ("No functions, parameters or tuples … (ABA-20)" — dual-subject,
  admissible per the DESIGN-REVIEW §1 precedent that a bullet naming
  scalars and callbacks counts once as (b)).

Defensible-but-undisclosed (lead blocker is arithmetic/iteration, same
category as the four named edge-OUTs — they should have been in the same
disclosure list): CU-051 adabasic (iteration+functions), CU-213 pascard
(arithmetic lead), and CU-043/CU-045 cardalog (list-helper/recursion
class — excluded by the report's method §2, so consistent, but only
findable from the method text, not the §3 disclosure).

Effect: under the lane's own stated test the strict mesh plausibly lands
at ~17-21 units (not 16), i.e. AT or NEAR the dossier's 18 — which
inverts the report's §3 framing that the two "likeliest dossier-only
units" are the whole unit-set delta. The published 62/16 is therefore
not re-derivable from the stated method, and the WO's deliverable
(per-unit posture notes for the derived class) is missing sections for
the mechanically-included units. Required fix (either, controller may
rule): (a) extend the posture sections to the units a faithful
application of the stated test admits (the report itself notes at §3
lines 119-121 these are "one-line extensions of the same record"), or
(b) tighten the stated tail criterion so the exclusions become true
(e.g. a declared lead-blocker ordering), re-run the counts, and disclose
every named exclusion (CU-089 adabasic/pascard, CU-107, CU-161, CU-105,
CU-230, CU-051, CU-213) with its reason. What is NOT acceptable is the
current state: a criterion whose published in/out assignments are not
reproducible from its own text.

## F2 — MEDIUM — false disposition-scope claim in CU-087's posture section

`examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/LIMITATIONS.md:146`:
"The karda row's ledger note is refreshed via R4P3-dispositions.json
(controller applies)." False: `R4P3-dispositions.json` carries exactly
CU-083/085/088 (the WO's named rows); CU-087's karda ledger row was last
flipped by R4P2K and its note ALREADY names the class ("its helpers take
caller callbacks and fold walks — the higher-order-callbacks class … the
(b) callback posture stays with the R4-P3 posture lane",
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, CU-087 karda row).
At merge time the sentence describes a refresh that will never happen.
One-line fix: state that CU-087's karda row keeps its R4P2K note (already
callback-bearing) and is out of this lane's disposition scope per WO-R4P3.
The same sentence in CU-083/085/088 is correct (verified against the
dispositions file).

## F3 — LOW — adjudication inconsistency: CU-087 cabol #4 IN vs CU-084 karda #3 OUT

`examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/LIMITATIONS.md:12`
(cabol #4): "one_to_one_with_
redeemer (:68-132) not rendered: redeemer filtering by stake credential
(:81-100), qualifying-redeemer-per-pair count (:109), inputs[in1]
credential expect (:113-116) - dropped alternative disclosed (CBL-29)" —
counted IN (REPORT §4 line 140, posture section line 115) on
wrapper-subject grounds, although no named blocker is a function form and
the citation is the subject-selection law, not CBL-25. The structurally
identical CU-084 karda #3 ("validate_mint … translated as
contract-in-comments only: ScriptPurpose value construction, positional
redeemer-list indexing … (KRD-13, KRD-15 items 5/6)") was adjudicated OUT
with the reason "blocker: minting combinator". The lane gave CU-086's
analogous edge bullet (cabol #4) an explicit in-section edge note; CU-087
cabol #4 got none. Fix: add the edge note (subject = the parameterized
wrapper; named blockers data-shape) or drop it (61 bullets) — either is
fine; the asymmetry is the defect.

## F4 — NIT — report self-description imprecision

- REPORT §7 line 220-224: "32 modified files … + 1 new file" — the range
  is 34 files; the report itself is the second new file. Harmless (the
  porcelain check ran before the report was written) but imprecise.
- CU-084's posture section prints the five-language spelling table under
  "per language carrying (b) bullets in this unit" although its karda
  cell's strict-(b) set is empty (the adjacent sentence discloses this);
  CU-058 correctly trims to the two carrying languages. Cosmetic.

# What was verified clean (evidence)

## A. Law compliance — CLEAN

- Range `c07fd7ec2..HEAD` = exactly 34 files: 16 × LIMITATIONS.md, 16 ×
  VERIFICATION.md (all under `examples/corpus-idiomatic/cardano-2026-08-29/`),
  plus the two new lane files (`lanes/R4P3-REPORT.md`,
  `lanes/R4P3-dispositions.json`). `git diff --numstat` over the range:
  1127 insertions, 0 deletions — pure append, no pre-existing byte
  modified. Zero paths under `src/`, `test/`, artifact extensions
  (.cabol/.pascard/.abas/.karda/.clog), `corpus-idiomatic/` ledgers,
  `test/family/locked_fc01/`, or style-guide/register files.
- Both commits plain-message, no trailers of any kind (`git log --format=%B`
  inspected). Branch has no upstream; nothing pushed.
- Ledger untouched by the lane: `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
  not in the diff; dispositions dry-validated by me — 3 entries, keys
  {unit_id, artifact, disposition, note, provenance} present, all
  artifacts exist, all three ledger rows are state=recorded-gap
  (flippable by `apply-dispositions.py`), disposition values terminal.

## B. Derivation honesty — precision 100%, concentration verified, recall defect (F1)

- All 62 published bullets re-extracted by script (numbered bullets per
  canonical `## <lang>` section): every one exists at its claimed index
  and names the function shape as subject or blocked form. Sample of 62/62
  (i.e. the full list) — including the six concentrated units and all ten
  tail units.
- Concentration claims verified: six units CU-083..088 = 6+6+8+10+8+8 =
  46 at the lane's mesh (dossier 53); CU-086 = exactly 10 = the dossier's
  count; adabasic in-the-six = 8 = the dossier's adabasic (b) total;
  dossier exemplars CU-058 `must_be_signed_by` and CU-108
  `derive_nft_name` present with their CBL-25 bullets.
- The seven named in-six adjudicated-OUT rows verified against their
  bullet texts (CU-083 pascard #10 redeemer-enum subject; CU-083 cardalog
  #5 positional list.at; CU-084 karda #3 combinator blockers; CU-085
  karda #6 / cardalog #6 value plumbing; CU-086 cardalog #6 net-relation
  bullet; CU-088 karda #10 Lovelace deltas) — all correct exclusions
  except the F3 asymmetry.
- CU-089/CU-233 exclusion reasons checked against the actual bullets:
  CU-233's reason is TRUE (both its function-form bullets pair the form
  with an explicit dead-code/no-capability-gap disclosure —
  "no capability gap is recorded"; a no-gap disclosure is not a blocking
  form). CU-089's reason is true only for the cabol bullet (see F1).

## C. Posture-note quality — CLEAN (5 units read in full)

CU-086, CU-087, CU-083, CU-084, CU-058 read line-by-line; CU-020, CU-208
bullet-level. Every note carries all three required elements: the WHY
(function-typed value; no function-typed datum field / literal /
declaration form, per-language register citations; SUB-PARAM-1 DATA ONLY;
goal:131-132 no-interpreter law), the closest sanctioned spelling per
carrying language, and the future-campaign unblocking condition. None is
a bare "unsupported". Register citations verified against
`lode/language-family/corpus-translation-2026-09-17/STYLE-GUIDE.md` this
session, verbatim:
- CBL-25 at :667-684 — "PERFORM <paragraph> passes nothing; CALL invokes
  only the documented builtin spellings (LD-C4) … There is no user-defined
  FUNCTION/PROCEDURE definition".
- SUB-PARAM-1 at :2145 — "Parameter values are DATA ONLY: the channel
  must not carry functions (CC-0238 posture)".
- PAS-15(7) at :1953 — "`function` / `procedure` declarations, `return`,
  recursion (dossier §11)".
- ABA-20 at :289 with the FUNCTION row at :306 ("Functions (FUNCTION …
  END FUNCTION), PARAMETER, LET, subranges (RANGE) | Dossier sketch /
  pre-lock only | Gap").
- KRD-08 at :1357-1361 (fused `+/`/`&/` reductions DO forms); KRD-15 at
  :1447-1450 ("sanction only: q bindings/lambdas/application …" — the
  posture notes' "q lambdas as local binders only, never function-valued
  parameters" is a faithful gloss; nothing in the sanctioned list lets a
  lambda be a parameter value, and sections/karda.md:1227 closes the
  channel: "the parameter channel is DATA ONLY: it must not carry
  functions (CC-0238 posture)").
- CLG-15 at :1126-1151 — meta-call `call/1` in the excluded row
  ("assert/1, retract/1, dynamic predicates, meta-call call/1, =..,
  cyclic terms | excluded (dossier 09 §4)") and "closure forms within 8,
  closure … max_depth" in the gap table.
- goal law at `RESIDUAL-CLOSURE-2026-10-05.goal:131-132` verbatim.

## D. Dispositions + gates — CLEAN (all re-run by me)

- Dispositions claim structure honest: each note keeps the standing
  first-error blocker ("the artifact stays refused — KARD-E2832 at the
  module span, 'this artifact applies none' (KRD-17 no-export posture;
  KRD-22 DON'T). Blocking form (unchanged): a LIBRARY-ONLY module …")
  and adds the CC-0238 posture as a separately-labelled finding riding
  alongside — the first error is NOT misattributed to the callback class.
  Full E2832 diagnostic confirmed on route: "KARD-E2832 line 1, column
  1-line 1, column 1: the locked module form applies a purpose combinator
  (KRD-03): … — this artifact applies none".

My gate runs (worktree, branch family/r4p3-res01, this session):

    $ DUNE_CACHE=enabled direnv exec . dune build -j 1
    BUILD_EXIT=0

    $ python3 scripts/test/family/route_sweep.py --langs karda
    sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
      karda     HOLD 154  IMPROVE   0  REGRESS   0

    $ shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
    e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
    3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
    964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
    ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
    a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
    → all five byte-equal fixture-pins-stage0.txt.

    Five fixture routes: cabol parse 0; pascard parse 0; adabasic parse 0
    (on family_vesting_claim.abas — my first loop run used a wrong
    extension and exited 1; the direct correct-extension run exits 0 with
    the parsed validator summary); karda check 0; cardalog check 0.

    Disposition-row routes (dune exec karda -- check):
    CU-083: exit 1 | KARD-E2832 | "…— this artifact applies none"
    CU-085: exit 1 | KARD-E2832 | "…— this artifact applies none"
    CU-088: exit 1 | KARD-E2832 | "…— this artifact applies none"

# Required for the next round

1. F1: extend or truly re-derive the tail (posture sections for the
   mechanically-included units, or a tightened criterion + full exclusion
   disclosure + amended counts). Controller ruling welcome on CU-089/
   CU-107/CU-161/CU-105/CU-230 admission; the report's existing
   "one-line extensions" remark (§3) already sketches the mechanical fix.
2. F2: correct the CU-087 sentence at LIMITATIONS.md:146.
3. F3: edge-note or drop CU-087 cabol #4.
4. F4 (optional): the two nits.

No surface, artifact, ledger, or register work is implied by any finding;
the campaign's protection laws are untouched by this revise.

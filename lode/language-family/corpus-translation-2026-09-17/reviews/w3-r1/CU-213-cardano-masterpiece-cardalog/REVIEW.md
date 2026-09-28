# REVIEW — CU-213-cardano-masterpiece x cardalog (W3 round 1)

- **Verdict: REVISE** (one class-3 idiomaticity finding with exact correction; artifact bytes
  themselves are legal and faithful — the fix is one sentence in LIMITATIONS.md)
- **a6_confirmed: true** — every locked-surface form used is authority-sanctioned AND the
  route's parse failure is reproduced and logged
- **Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2); date 2026-09-27;
  campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W3 review round 1
  (campaign plan T-21)
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/
  CU-213-cardano-masterpiece.clog (156 lines; sha256
  342528f31c79a5a12c9fa87281265559cd064f634adc84a874be1511bfb519ea — matches the ask)
- **Source of record:** HarmonicLabs/the-cardano-masterpiece @ 9b10fa17dd0fbb3cd3e71fe7fcdf7b1351a4fcab,
  src/masterpiece.pebble — read in full this session; sha256 recomputed
  c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c — matches the ask

## Artifact shape under review

Percent-comment header (lines 1-128: provenance block + full policy narrative), then the
locked skeleton: `:- module(cu213_cardano_masterpiece, [masterpiece_canvas/1]).` (:130),
`:- use_module(cardano_plutus_v3).` (:131), `:- plutus(v3).` (:133),
`:- export_validator(masterpiece_canvas/1).` (:134), four LD-D3 directive triples for
init_tag/commit_tag/edit_tag/hatch_tag (:140-151), four tag facts (:153-156). No clause
for the exported entry — the CLG-17 whole-policy reject-all posture (a solution accepts,
no solution rejects, LD-D1).

## Six scored classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of the source is either traced in the artifact header or
recorded as a gap in LIMITATIONS.md (cardalog section, lines 78-98). I verified the
header's source-line citations against the pinned file (all accurate: constants :43-46,
token names :48-52, metadata keys :55-59, RootState :62-65, params :93-96, mint init
:103-161, commit :176-249, edit :264-336, hatch :345-391, states :165/:253/:342).
The datum/redeemer ABI claims verify against the repo's own offchain ABI:
offchain/contracts.ts:176-204 (RootNft = Constr 0 [metadata, version, extra]; RootState =
Constr 0 [leafsCids, rawCid]; LeafNode = Constr 1; Nursery = Constr 2) and :218-229
("single method per state => Constr 0 [ args ]" — mpMintInit/mpCommit/mpEdit/mpHatch all
Constr 0). The stale-comment adjudication is real: source lines 1-22 say 1024x1024/128
leaves/8192-byte chunks while the governing constants (:43-46) say 84/1008/12/12096;
MAINNET.md:18 ("Canvas | 1008×1008, 84 leaves") corroborates. No silent simplification:
the reject-all posture is disclosed per-leg with the net-acceptance sentence in both the
header (:106-110) and LIMITATIONS (:80, "strictly stronger"). Purpose minting+spending is
preserved and never swapped; the minting-head gap (would-be minting_script/1) is the
recorded CU-005/CU-084/CU-201/CU-050/CU-052 disposition — I confirmed it verbatim in
CU-084.clog:32-33 (pilot) and CU-201-nft-mint.clog:27 (pilot). The no-clause entry shape
has prior-wave precedent: CU-025/CU-026/CU-061/CU-207 (W1) and CU-024/CU-033 (W2) all
export an entry with zero clauses (scanned this session).

### 2. Surface legality (blocking) — PASS

Forms used, each with its sanction: module/2, use_module(cardano_plutus_v3), plutus(v3),
export_validator/1 — locked fixture test/family/locked_fc01/family_vesting_claim.clog:1-6;
`:- predicate/1` + `:- argument/4` + `:- determinism/2` — LD-D3 authority-sanctioned
supplemental forms (PHASE8-DESIGN-ACTIONS.html, LD-D3 section, read this session:
"in and out describe argument instantiation. det, semidet, multi, and nondet describe
result count"); tag facts — CLG-08 / FC05 dispatch.clog:17-18; the `integer` type atom —
pre-lock FC05 vocabulary (dispatch.clog:6-7 `pred tx_redeemer_constr(integer::out)`,
`claim_tag(integer::in)`) and the campaign-wide convention (150+ `argument(..., integer,
...)` lines across accepted waves). No datum module import is the disclosed CU-084 pilot
precedent (CU-084.clog:50-54); no traversal_bound is LD-D2-correct (unused bounds are
located errors; header :120-122). No invented syntax, no `/* */` or `#` comments, no
foreign-family spelling, no embedded UPLC. The W3 v3-pragma-plus-FC04-mint-forms grammar
trap is not triggered: the artifact uses no mint forms at all. The route's rejection is
the locked module/2 bracket itself (see class 6) — the same rejection class as the locked
fixture's own HARNESS baseline — so the rejection evidences the locked surface, not an
unsanctioned construct.

### 3. Idiomaticity (quality) — ONE FINDING (REVISE driver)

**F-1 (class 3): missing CLG-12-required LIMITATIONS note for the LD-D3 directive
declarations.** CLG-12 (sections/cardalog.md:289-293): the directive forms are
"authority-sanctioned supplemental forms, not fixture-attested; note that in LIMITATIONS.md
when used." CU-213 uses them twelve times (.clog:140-151) but its LIMITATIONS.md contains
no occurrence of "LD-D3", "CLG-12", "supplemental", or "directive" (grep, exit 1). The
header cites "the LD-D3 directive forms" (.clog:139), which names the authority source but
is not the LIMITATIONS note the rule requires. Accepted precedent carries the note:
CU-061-aiken-upgradable-multisig/LIMITATIONS.md:57 (W1: "LD-D3 directive declarations ...
authority-sanctioned supplemental forms that no canonical `.clog` uses yet (CLG-12); the
`integer` type atom is taken from the pre-lock FC05 vocabulary (dispatch.clog:7) —
pending-route with the whole artifact"); W3 sibling CU-095/LIMITATIONS.md:76 has it too.
A W3 artifact deviating from accepted precedent without recorded justification is an
idiomaticity finding. **Exact correction** — add one sentence to the cardalog section of
LIMITATIONS.md (e.g. after line 91): "Tag facts use LD-D3 directive declarations
(`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:140-151): authority-
sanctioned supplemental forms unattested in canonical .clog (CLG-12); the integer type
atom follows the pre-lock FC05 vocabulary (dispatch.clog:6-7) — pending-route with the
whole artifact." Artifact bytes otherwise unchanged.

### 4. Honesty (blocking) — PASS, one non-blocking observation

Every testable companion claim was tested and held: source and artifact sha256 (both
match); the stale-comment drift (real); MAINNET.md:18 (verbatim "1008×1008, 84 leaves");
contracts.ts:155-162 applyParams order (stewardshipContractHash, genesisUtxo, bmpHeader —
matches header :112-115); contracts.ts:218-229 redeemer ABI; website/app/lib/chain.ts:164
rectName = `masterpiece-${x0}-${y0}-${x1}-${y1}` and :177-195 datum duplicates;
website/app/lib/masterpieceRoot.ts:112-128 (rootDatum + mpCommit duplicates); lib/ipfs.pebble
and lib/rect.pebble exist under src/lib/; package.json has no license field. The parse
gate in VERIFICATION.md reproduces exactly (see class 6). No overstated fidelity, no
fabricated verification data, no missing limitation.

**F-2 (observation, non-blocking): LIMITATIONS.md:96 wording overreach.** "no LICENSE
file or license declaration anywhere in the pinned repo tree (checked by find/grep this
session)" is literally false — `aiken-port/build/packages/aiken-lang-stdlib/LICENSE`
exists in the tree (found this session; it is a vendored dependency's license inside the
aiken-port build directory, not a declaration for the repo's own code). The operative
facts all hold: no root LICENSE, no package.json license field, no README license line —
so license "unknown" is correct and matches the corpus row. Suggest folding a wording
fix ("no license declaration for the repo's own code — the only LICENSE files in the tree
are vendored dependencies under aiken-port/build/") into the same revise pass. Not a
honesty-law breach: nothing is fabricated and the recorded license status is right.

### 5. License/provenance (blocking) — PASS

Artifact header carries all twelve fields: unit-id, corpus-row CC-0213, source-repo,
source-commit, source-path, source-sha256 (matches), license unknown, purpose
minting+spending, base-commit (matches campaign pin), date 2026-09-27, lane
w3-cu-0213-cardalog (consistent with the w1-/w2-/w3-cu-NNNN-cardalog convention across
all 80+ sibling artifacts), reviewer `queued` — correct for a first-round artifact (the
ask's rule: queued-plus-reviewer-id only after an earlier review round). SOURCE.md
carries row id, repo, pin, path, sha, license, base commit, date. No GPL/AGPL hygiene
issue (license unknown recorded; no license text for the repo's own code exists).

### 6. Parse evidence (blocking) — PASS (reproduced)

VERIFICATION.md (cardalog section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the full first diagnostic. I reproduced it myself
from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.clog:130:38-130:38: invalid character '['
EXIT=1
```

Identical exit code and diagnostic. Line 130 col 38 is the `[` of the locked module/2
export list — the same rejection class as the locked fixture's own baseline
(HARNESS.md 2026-09-22: fixture 1:33 `[`), i.e. the rejection stems from a sanctioned
locked form. A6 therefore confers accepted-pending-route status once the class-3
correction lands.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form in the artifact is sanctioned by
the fixture, the Phase 8 authority (LD-D1/LD-D3), or the style guide (CLG-08/CLG-12),
and (b) the parse failure is reproduced above and logged in VERIFICATION.md.

## Checks run this session

1. `shasum -a 256` on artifact and pinned source — both match the ask's expected hashes.
2. Full read of the artifact (156 lines) and the pinned source masterpiece.pebble (393 lines).
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root — exit 1,
   diagnostic above (matches VERIFICATION.md verbatim).
4. Read of the locked fixture, sections/cardalog.md (all rules), REVIEW-RUBRIC.md, and
   the LD-D1..LD-D4 cardalog sections of PHASE8-DESIGN-ACTIONS.html (extracted from HTML).
5. Read of FC05 dispatch.clog (tag idiom + integer vocabulary) and precedent artifacts
   CU-017, CU-052, CU-084, CU-095 (.clog in full).
6. Repo-wide scan of all 84 corpus cardalog artifacts for no-clause exported entries,
   lane-id conventions, and argument/determinism directive usage (python/grep).
7. Corpus-tree audit: MAINNET.md:18; offchain/contracts.ts:150-235; website/app/lib/
   chain.ts:155-200; website/app/lib/masterpieceRoot.ts:105-130; src/lib listing
   (ipfs.pebble, rect.pebble present); license search (find + package.json + README).
8. grep of CU-213 LIMITATIONS.md for LD-D3/CLG-12/supplemental/directive — no hits.

## What I did NOT check

- coverage.jsonl / review-log.jsonl / units.jsonl / campaign.lock.json / STATUS.md —
  campaign ledgers are off-limits to this reviewer (hard law), so "prior-wave accepted"
  status of CU-061/CU-025/CU-024 etc. rests on the ask's own statement that W1/W2 and
  pilot units are accepted precedent, plus the artifacts' on-disk shapes.
- The locked-surface `cardalog` route itself (the route is pre-lock by campaign design;
  no build was run and none was permitted — no dune/make executed this session).
- The karda/pascard/cabol/adabasic siblings of this unit (out of scope for this review;
  their VERIFICATION.md rows were read only as context for the controller's r1 gate fix).
- Semantic execution of the artifact or the source (no corpus code executed; corpus root
  treated read-only throughout).
- The CLG-16 helper mappings (no time-fence helpers exist in this source; N/A).
- Whether a minting head constructor exists anywhere in the product beyond the campaign
  base commit (out of scope; the disposition is recorded consistently with the pinned
  base commit).

## Bias control note

The unit's SOURCE.md and LIMITATIONS.md were treated as claims under audit, not proof;
every claim I could test was tested independently this session (results above). The
translator's self-report was not in the repo, was not requested, and was not
reconstructed.

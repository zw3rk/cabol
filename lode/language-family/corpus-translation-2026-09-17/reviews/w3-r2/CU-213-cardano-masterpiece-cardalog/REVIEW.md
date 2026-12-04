# REVIEW — CU-213-cardano-masterpiece x cardalog (W3 round 2 — FINAL)

- **Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true and the
  pre-lock route rejects the locked surface — recorded, reproduced below)
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned AND the parse failure is reproduced and logged
- **Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date
  2026-09-28; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W3
  review round 2 (campaign plan T-21/L-5 — this is the second and final revise
  round; an ACCEPT here is FINAL)
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/
  CU-213-cardano-masterpiece.clog (156 lines; sha256
  342528f31c79a5a12c9fa87281265559cd064f634adc84a874be1511bfb519ea — recomputed
  this session, matches the ask; identical to the round-1 hash, i.e. the revise
  touched no artifact byte, exactly as round 1's correction required)
- **Source of record:** HarmonicLabs/the-cardano-masterpiece @
  9b10fa17dd0fbb3cd3e71fe7fcdf7b1351a4fcab, src/masterpiece.pebble — read in full
  this session (393 lines); sha256 recomputed
  c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c — matches the ask

## Round-1 corrections verification

Round-1 dossier: reviews/w3-r1/CU-213-cardano-masterpiece-cardalog/REVIEW.md (REVISE,
one class-3 finding F-1 with an exact correction; one non-blocking observation F-2).
Verified on the current bytes AND on the revise commit's delta
(`git diff fca30f675..b91113cfa -- <unit files>`, run this session):

- **F-1 (class 3, the REVISE driver) — applied-exactly.** Round 1 prescribed adding
  verbatim to the cardalog section of LIMITATIONS.md: "Tag facts use LD-D3 directive
  declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`,
  artifact:140-151): authority-sanctioned supplemental forms unattested in canonical
  .clog (CLG-12); the integer type atom follows the pre-lock FC05 vocabulary
  (dispatch.clog:6-7) — pending-route with the whole artifact." That sentence now
  stands character-for-character at LIMITATIONS.md:93 (cardalog section), inserted
  directly after the redeemer-payload line — confirmed both in the live bytes and as
  the single `+` line of the cardalog hunk in the revise commit's diff. The
  correction's side condition "Artifact bytes otherwise unchanged" is honored: the
  commit's diff for the `.clog` is empty and the artifact sha256 is bit-identical to
  round 1's recorded hash.
- **F-2 (class 4 observation, non-blocking; suggested fold-in) — applied-exactly.**
  The suggested wording now stands at LIMITATIONS.md:98: "License unknown: no
  license declaration for the repo's own code — the only LICENSE files in the tree
  are vendored dependencies under aiken-port/build/ (checked by find/grep this
  session)." My own `find <pinned-tree> -name 'LICENSE*'` this session returned
  exactly one hit — `aiken-port/build/packages/aiken-lang-stdlib/LICENSE` — so the
  corrected sentence is accurate as written.
- **Residual (non-blocking, pre-existing, carried observation):** the cardalog
  lane-uncertainties appendix (LIMITATIONS.md:100) still ends "License: no LICENSE
  file, package.json or README license line exists in the pinned tree" — the same
  literally-loose phrasing round 1 adjudicated, left unchanged in the appendix while
  the operative entry (:98) was corrected. Round 1 explicitly ruled this class "Not
  a honesty-law breach: nothing is fabricated and the recorded license status is
  right"; the substance is verified true this session (one vendored LICENSE only;
  no package.json license field — grep exit 1; license `unknown` matches the corpus
  row). Not a blocking defect; noted for the record only.

No other cardalog-scope change occurred in the revise: the same commit's remaining
deltas for this unit are the cabol artifact/karda artifact (other lanes' r1
findings, out of scope here), the sibling-language LIMITATIONS sections, and the
VERIFICATION.md mechanical-state annotations — the cardalog VERIFICATION row's
diagnostic is unchanged and matches my own reproduction below.

## Six scored classes (fresh re-review)

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of the source is traced in the artifact header or
recorded as a cardalog gap in LIMITATIONS.md:79-100. Source read in full this
session; header citations spot-verified against the pinned file: constants :43-46
(N_LEAFS=84, LINE_LENGTH=1008, ROWS_PER_LEAF=12, CHUNK_SIZE=12096 — the file-top
comment's 1024/128/8192 at :1-22 is stale, MAINNET.md:18 "1008×1008, 84 leaves"
read verbatim this session), token names :48-52, metadata keys/values :55-59,
RootState :62-65, params :93-96 (applyParams order stewardshipContractHash,
genesisUtxo, bmpHeader confirmed at offchain/contracts.ts:154-162), init :103-161
(genesis-index :108, exact mint :113-117, nursery :125-130, root :135-158), commit
:176-249 ((100) on spent :186, one continuing root :189-193, walk :204-235, recompute
:237-238, metadata :244-248), edit :264-336 (marker :274, one continuing leaf
:278-289, stewardship :294-307, byte walk :314-335), hatch :345-391 (remaining
:355-356, hatched leaf :372-378, continuation :380-390). The datum/redeemer ABI
claims verify against the repo's own offchain code read this session:
contracts.ts:177-204 (RootNft Constr 0 [metadata map, version, extra]; RootState
Constr 0 [leafsCids, rawCid]; LeafNode Constr 1; Nursery Constr 2) and :218-229
("single method per state => Constr 0 [ args ]"; mpMintInit/mpCommit/mpEdit/mpHatch
all Constr 0), duplicated at website/app/lib/masterpieceRoot.ts:112-128 and
website/app/lib/chain.ts:177-195. rectName format confirmed at chain.ts:164
(`masterpiece-${x0}-${y0}-${x1}-${y1}`). Purpose minting+spending preserved
(header :8), never swapped; the init leg's minting head is the recorded
CU-005/CU-084/CU-201 disposition — verified in CU-084.clog:32-33 ("The minting half
has no attested purpose constructor ... a would-be minting_script/1, mirroring
CU-005's recorded disposition") and CU-201-nft-mint.clog:24-30 this session. The
reject-all posture (no clause for the exported entry) discloses every gapped
conjunct family per-leg (header :81-104; LIMITATIONS :81-91) and states the net
acceptance relation in both places (header :106-110; LIMITATIONS :81 "strictly
stronger") per CLG-17. No silent simplification found.

### 2. Surface legality (blocking) — PASS

Complete form inventory of the artifact, each sanctioned: `:- module/2` with export
list (:130; locked fixture family_vesting_claim.clog:1 — fixture sha256 recomputed
this session a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5,
matches the style-guide pin), `:- use_module(cardano_plutus_v3)` (:131; fixture:2),
`:- plutus(v3)` (:133; fixture:5), `:- export_validator/1` (:134; fixture:6),
`:- predicate/1` + `:- argument/4` + `:- determinism/2` (:140-151; Phase 8 LD-D3,
extracted from PHASE8-DESIGN-ACTIONS.html this session: "Use Prolog-shaped
directives. Do not import Mercury declaration syntax. in and out describe argument
instantiation. det, semidet, multi, and nondet describe result count." — no Mercury
grammar remains), tag facts (:153-156; CLG-08, FC05 dispatch.clog:17-18 read this
session), `integer` type atom (FC05 dispatch.clog:6-7
`pred tx_redeemer_constr(integer::out) is semidet` / `pred claim_tag(integer::in)`;
148 `:- argument(..., integer, in)` lines across the 82-artifact corpus cardalog
wave, grepped this session). No datum module and no traversal_bound are imported —
LD-D2-correct (no clause consumes a datum or enumerates; unused bounds are located
errors), CU-084-precedented (CU-084.clog:50-54 read this session) and disclosed
(header :119-122). Percent comments only; no `/* */`, `#`, cut, `;`, `->`, once,
findall, forall, foreign-family spelling, pseudo-import, or embedded UPLC anywhere
in the 156 lines. No mint forms are used, so the W3 v3-pragma+FC04-mint-forms
grammar trap is not triggered. The no-clause exported entry is the CLG-17 rung-(b)
posture the style guide itself sanctions ("reject-all as the entry relation with a
tag-fact ladder and no satisfying clause"); six prior-wave precedents confirmed by
grep this session (CU-024/CU-025/CU-026/CU-061/CU-207/CU-033 each export an entry
with zero clauses). Route rejection is NOT held against legality (rubric A6 law);
see class 6.

### 3. Idiomaticity (quality) — PASS (no findings)

The round-1 gap (missing CLG-12 LIMITATIONS note for the LD-D3 supplemental forms)
is closed at LIMITATIONS.md:93 in the exact CU-061:57 / CU-095:76 precedent shape
(both read this session; CU-095:76 carries the same sentence pattern). Naming per
CLG-14 (`masterpiece_canvas/1` policy-descriptive, module
`cu213_cardano_masterpiece` snake_case); skeleton order per CLG-02; tag facts per
CLG-08 with the four tag-0 repetitions justified and disclosed (header :123-126 —
four separate per-validator redeemer spaces, matching the offchain ABI). Layout
matches accepted corpus precedent (CU-084/CU-201-style long provenance header).
Nothing legal-but-non-idiomatic remains.

### 4. Honesty (blocking) — PASS

Every testable companion claim was re-tested this session and held: artifact and
source sha256 (both match); the stale-comment drift (real: source :2 vs :43-46);
MAINNET.md:18 (verbatim); applyParams order (contracts.ts:154-162); datum/redeemer
ABI (contracts.ts:176-204, 218-229; masterpieceRoot.ts:112-128; chain.ts:177-195);
rectName format (chain.ts:164); src/lib modules exist (ipfs.pebble, rect.pebble —
ls); package.json has no license field (grep exit 1); the corrected license wording
(:98) is accurate (exactly one LICENSE file in the tree, the vendored
aiken-port/build/packages/aiken-lang-stdlib/LICENSE — find); even the sibling
cabol-lane's code citations inside the unit LIMITATIONS resolve exactly
(src/cps/transform.ml:3617/3625 = sum-input/output-value-at-script registrations;
src/cps/transform_v3_helpers.ml:2451/2921 = read_input_datum_field_lookup /
count_outputs_at_script_lookup). The parse gate reproduces verbatim (class 6). No
overstated fidelity, no missing limitation, no fabricated verification data. The
one residual is the appendix phrasing at :100 noted above — pre-existing, adjudicated
non-blocking in round 1, substance verified true; not a class-4 breach.

### 5. License/provenance (blocking) — PASS

Artifact header carries all twelve A1/CLG-01 fields: unit-id (:1), corpus-row
CC-0213 (:2), source-repo (:3), source-commit (:4), source-path (:5), source-sha256
(:6 — matches my recomputation), license unknown (:7 — verified accurate),
purpose minting+spending (:8), base-commit (:9 — matches the campaign pin
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f), date 2026-09-27 (:10), lane
w3-cu-0213-cardalog (:11 — the unit-based convention confirmed across all 82 corpus
.clog artifacts by grep this session), reviewer queued-plus-prose (:12 — correct
for an unaccepted artifact per the round-2 rule and CLG-19.1: never self-filled).
SOURCE.md carries row id, repo, pin, path, sha256, license, base commit, date
(SOURCE.md:3-12). No GPL/AGPL hygiene issue (no license declaration exists for the
repo's own code; nothing to withhold). The campaign ledger's recording of this
review is off-limits to this reviewer (hard law) — not checked.

### 6. Parse evidence (blocking) — PASS (reproduced myself)

VERIFICATION.md:41-46 records the cardalog gate: command
`dune exec cardalog -- check <artifact>` (via _build/install/default/bin/cardalog),
exit 1, mechanical state `parse-rejected-route-prelock (re-gated post w3-r1-revise
2026-09-28)`, and the full first diagnostic. I reproduced it myself from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.clog:130:38-130:38: invalid character '['
EXIT=1
```

Byte-identical diagnostic, identical exit code. Line 130 col 38 is the `[` of the
module/2 export list — the same rejection class as the locked fixture's own
baseline (HARNESS.md:74, read this session: "cardalog `check` — exit 1,
`CLOG-LC2-E-PARSE ... 1:33 invalid character '['`"), i.e. the rejection stems from
a sanctioned locked form, not an unsanctioned construct.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form used (module/2 export list,
use_module(cardano_plutus_v3), plutus(v3), export_validator/1, LD-D3 directive
triple, integer atom, tag facts) is sanctioned by the locked fixture, the Phase 8
authority (LD-D1/LD-D2/LD-D3), or the style guide (CLG-02/CLG-08/CLG-12/CLG-17);
(b) the parse failure is reproduced above and logged in VERIFICATION.md. The
artifact is therefore recorded **accepted-pending-route**.

## Verdict law note (L-5)

This is the second and final revise round. Round 1's single blocking finding (F-1,
class 3) was applied exactly; the revision introduced no new defect (artifact bytes
unchanged; the only cardalog-scope companion changes are the two corrections and
the VERIFICATION re-gate annotation, all consistent with my own reproductions). All
six classes pass with zero blocking findings → **ACCEPT (accepted-pending-route)**,
FINAL at this round.

## Checks run this session

1. `shasum -a 256` on the artifact (342528f3…19ea) and the pinned source
   masterpiece.pebble (c752827b…f81c) — both match the ask's expected hashes.
2. Full read of the artifact (156 lines), the pinned source (393 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, the round-1 dossier REVIEW.md.
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root —
   exit 1, diagnostic above, identical to VERIFICATION.md:46.
4. `git diff fca30f675..b91113cfa -- <unit files>` — the revise commit's exact
   delta: F-1 and F-2 sentences added verbatim, .clog byte-identical; plus
   `git diff HEAD -- LIMITATIONS.md` (empty — worktree matches the revise commit).
5. Read of REVIEW-RUBRIC.md, sections/cardalog.md (all rules CLG-01..CLG-19), the
   locked fixture test/family/locked_fc01/family_vesting_claim.clog (sha256
   recomputed, matches the style-guide pin), and the LD-D1..LD-D4 sections of
   PHASE8-DESIGN-ACTIONS.html (extracted from HTML).
6. Read of FC05 dispatch.clog (tag facts :17-18, integer vocabulary :6-7) and
   precedent artifacts CU-084.clog:27-56 and CU-201-nft-mint.clog:24-30.
7. Corpus cardalog census greps: six no-clause exported entries (CU-024/025/026/
   061/207/033), 148 `integer` argument declarations, 61 artifacts using
   `:- predicate(`, lane-id convention across all 82 `.clog` artifacts.
8. Corpus-tree audit (read-only): MAINNET.md:18; offchain/contracts.ts:150-231;
   website/app/lib/chain.ts:160-200; website/app/lib/masterpieceRoot.ts:105-130;
   src/lib listing; package.json license grep (exit 1); `find` for LICENSE files
   (exactly one, vendored under aiken-port/build/).
9. Code-citation spot-check for the unit LIMITATIONS' cabol-lane claims:
   src/cps/transform.ml:3617/3625 and src/cps/transform_v3_helpers.ml:2451/2921 —
   all four resolve to exactly the named registrations/functions.

## What I did NOT check

- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — off-limits to this reviewer by
  hard law; in particular I did not verify that the ledger records this review
  (class 5 ledger clause rests on the controller's A12 duty).
- The locked-surface cardalog route itself (pre-lock by campaign design; no
  dune/make was run and none was permitted — the ask forbids building; the check
  binary at _build/install/default/bin/cardalog existed and ran as-is).
- The sibling-language artifacts of this unit (.cabol/.pascard/.abas/.karda) and
  their LIMITATIONS sections — out of scope for this cardalog review; their r1/r2
  reviews are separate cells. (The cabol-lane code citations were spot-checked only
  because they sit in the shared companion under audit.)
- Semantic execution of the artifact or the source (no corpus code executed; corpus
  root treated read-only throughout).
- CLG-16 helper mappings (no time-fence helper exists in this source; N/A).
- Whether a minting head constructor exists in the product beyond the campaign base
  commit (out of scope; the disposition is recorded consistently with the pinned
  base commit).

## Bias control note

The unit's SOURCE.md and LIMITATIONS.md were treated as claims under audit, not
proof; every cardalog-scope claim (and the cheap cross-cutting ones) was tested
independently this session with the results above. The translator's and reviser's
self-reports are not in the repo, were not requested, and were not reconstructed.

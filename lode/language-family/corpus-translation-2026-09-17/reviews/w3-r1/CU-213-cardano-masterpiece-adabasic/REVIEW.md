# REVIEW — CU-213-cardano-masterpiece × adabasic (W3 round 1)

**Verdict: ACCEPT (accepted-pending-route per A6 — a6_confirmed = true)**
Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted
(fallback law: CLAUDE.md, packet §2). Date 2026-09-27. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author lane.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.abas`
Corpus row CC-0213, source `HarmonicLabs/the-cardano-masterpiece` @ `9b10fa17dd0fbb3cd3e71fe7fcdf7b1351a4fcab`,
path `src/masterpiece.pebble`.

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` on the artifact → `ec1c79d4f3470293b4b30060b5ab3adde37048580cec6d197aeb6b7e1deb70d3`
   — matches the ask's expected hash. **PASS**
2. `shasum -a 256` on the corpus source (run in the pinned repo dir) →
   `c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c` — matches the ask's
   expected source hash and the artifact header (`.abas:6`) and SOURCE.md:9. **PASS**
3. Read `src/masterpiece.pebble` in full (393 lines, via Read tool). **DONE**
4. Parse-gate reproduction, exactly as the ask names it:
   `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.abas`
   → stdout `examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.abas:130:1: [ABAS-E2101] TARGET requires a dotted target name`,
   `EXIT=1`. Byte-identical to the diagnostic recorded in VERIFICATION.md:32 (exit 1,
   mechanical state parse-rejected-route-prelock). **PASS — failure reproduced and logged**
5. Full-form audit of the artifact against the locked fixture
   (`test/family/locked_fc01/family_vesting_claim.abas`, read in full), style guide
   `sections/adabasic.md` (ABA-01…ABA-24), and the Phase 8 authority
   (`PHASE8-DESIGN-ACTIONS.html`; LD-A3 "the locked AdaBasic fixture is the normative
   spelling", `TARGET PlutusV3` checked meaning; LD-A4 supplemental example
   `SELECT CASE REDEEMER / CASE … REJECT "…" / CASE ELSE REJECT "unsupported redeemer" / END SELECT`;
   "AdaBasic comments start with apostrophe or REM"). **DONE**
6. Per-line verification of every source-line citation in the artifact header and the adabasic
   LIMITATIONS section against the full source read (list below). **DONE — all cites accurate**
7. License re-verification in the pinned repo: `find . -iname "*license*" -not -path "./.git/*"`
   → only `aiken-port/build/packages/aiken-lang-stdlib/LICENSE` (Apache-2.0, a vendored build
   dependency, not the repo's own license); `grep -ri license package.json README.md MAINNET.md`
   → no matches (files exist, confirmed by `ls`). `license: unknown` is accurate. W3-selection.md
   row 24 records "unknown (user-authorized 2026-09-23)". **PASS**
8. Campaign-convention survey: enumerated `purpose`/`USES`/`lane` across all 80 `.abas` artifacts;
   read CU-211 (W1), CU-212 (W2), CU-095/CU-051 (W3 siblings) in full for precedent comparison. **DONE**
9. Non-ASCII scan of the artifact (`LC_ALL=C grep -n '[^ -~\t]'`) → no matches. **PASS**
10. W3 membership: `waves/W3-selection.md:99` row 24 lists CU-213. **PASS**

## Class 1 — Fidelity (blocking): no findings

The source (read in full) is a dual-purpose contract: one minting entry `init` (103-161) and three
spending entries on three state datums — `commit` on RootNft (176-249), `edit` on LeafNode
(264-336), `hatch` on Nursery (345-391). Every policy-bearing element is accounted for:

- **Minting leg** is not expressible (LD-A3: only `SPENDING CONTEXT` is sanctioned on the locked
  AdaBasic surface). It is carried by the header record (`.abas:14-53`) rather than re-headed as a
  spending validator — purpose preserved, not swapped; header `purpose: minting+spending`
  (`.abas:8`) plus LIMITATIONS.md:47 record the gap. Per the ask's law I judge the recording, not
  the gap: the recording is complete and accurate.
- **Every assert of the three spending legs is traceable** in the artifact's per-leg rationale
  comments with source line cites, all of which I verified against the file: own-input token
  custody (186, 274; nursery remaining 355-356), exactly-one continuing output (189-193, 278-282),
  datum decodes (194-196, 283-285), the commit CID cursor walk with strict-ascending discipline
  (204-235, incl. 216-218 ref-input address/marker, 219-221 LeafNode decode, 230 CID
  replacement, 235 remaining==0), whole-image CID recompute (237-238), version/metadata pins
  (244-248), edit chunk integrity (287-289: unchanged idx, `CHUNK_SIZE` 12096 length, `rawCid =
  cidV1Raw(chunk)`), stewardship rect-name formatting + reference-input NFT + holder-signer
  (258-263, 300-305), per-row half-open-rect byte equality (314-335), hatch marker conservation
  and nextIdx peel (372-390, incl. the `nextIdx < N_LEAFS - 1` = 83 branch at 380).
- **No silent simplification**: nothing accepts. All three CASEs plus CASE ELSE REJECT
  (`.ab:146,155,163,168`) — ABA-22 rung (b) fail-closed, the sanctioned posture when the owed
  checks would authorize unverified state transitions; the net acceptance relation is stated
  ("strictly stronger — this artifact accepts nothing", `.abas:124-127`; LIMITATIONS.md:54) as
  ABA-22 requires.
- Constants record is accurate: N_LEAFS=84, LINE_LENGTH=1008, ROWS_PER_LEAF=12, CHUNK_SIZE=12096
  (source 43-46), including the honest observation that the prose header (1-38) is stale
  (128 leaves / 8192 B / 1024×1024) and the constants govern — verified true.

## Class 2 — Surface legality (blocking): no findings — a6_confirmed = true

Complete form inventory of the artifact vs sanction:

| Form (artifact line) | Sanction |
|---|---|
| `CONTRACT FamilyCardanoMasterpiece` (129) | fixture:1 pattern; ABA-01, ABA-17 |
| `TARGET PlutusV3` (130) | fixture:2; LD-A3 checked meaning `TARGET PlutusV3`; ABA-03 |
| no `USES`/`DIM` | ABA-01 order marks `USES*` (zero or more); 17 prior campaign `.abas` artifacts omit it (survey, check 8) |
| `VALIDATOR Masterpiece` + `SPENDING CONTEXT Ctx` (132-133) | fixture:5-6; ABA-04 |
| `SELECT CASE REDEEMER` / `CASE Commit|Edit|Hatch` / `REJECT "…"` / `CASE ELSE` / `END SELECT` (135-169) | LD-A4 supplemental example verbatim shape; ABA-12, ABA-06 (quoted messages), explicit totality |
| `END VALIDATOR` / `END CONTRACT` (170-171) | fixture:14-15 |
| apostrophe comments throughout | LD-A3; ABA-02, ABA-18 |

No invented syntax, no pre-lock forms (no `WITH`, no `MATCH/WHEN`, no `TYPE … AS RECORD`, no
`TRANSACTION_*` builtins — contrast the pre-lock FC05 `port.abas:3-26`, all style-guide DON'Ts),
no cross-language leakage, no embedded UPLC, no pseudo-imports. The W3-specific FC04
minting-shell note does not apply: this artifact uses no minting forms and no v3 pragma — the
`plutus v3` pragma is a pascard construct; AdaBasic's locked `TARGET PlutusV3` line is the
fixture spelling. Route behavior is not the legality test: the reproduced parse failure at
`.abas:130:1` (`[ABAS-E2101] TARGET requires a dotted target name`) is the pre-lock route
demanding the retired dotted spelling `Cardano.PlutusV3` (the FC05 pre-lock port's line 2) —
the expected rejection of a locked-surface form, evidence under A6, not a defect.

## Class 3 — Idiomaticity (quality): two advisory notes, neither revise-driving

The code reads exactly like the accepted pebble predecessors CU-211 (W1) and CU-212 (W2):
same skeleton, same per-leg REJECT ladder with source-citing rationale comments, same
PascalCasing of source endpoint names (commit/edit/hatch → Commit/Edit/Hatch, matching
CU-212's accept→Accept), same `CASE ELSE` justification comment citing the source's entry
lines (176, 264, 345 — verified).

Advisory notes (metadata lines, which ABA-02 explicitly places outside language syntax —
recorded for the controller, not blocking):

1. **Reviewer-line annotation.** `.abas:12` reads `reviewer: queued (a senior review is
   pending; you never self-accept)`. Round 1 is correct as bare `queued` (accepted precedent
   CU-212:12); the parenthetical is prose, not a reviewer id, and claims no completed review —
   substantively `queued`, no false provenance. Same spelling as same-wave sibling CU-051.
2. **Dual-purpose spelling.** `.abas:8` `purpose: minting+spending` follows the W3 sibling
   CU-051; prior-wave accepted dual-purpose artifacts (CU-001, CU-037, CU-061) wrote
   `spending/minting`, and W3 itself is mixed (CU-020, CU-092 use `spending/minting`). The
   choice is recorded in LIMITATIONS.md:59 and the minting-first order matches the source's
   entry order (init at 103 precedes the spend entries). Campaign-wide normalization is a
   controller call; no per-artifact correction required.

## Class 4 — Honesty (blocking): no findings

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited; none failed,
none overstated:

- Provenance hashes independently re-verified (checks 1-2). SOURCE.md:33 "Purpose (header):
  minting+spending" matches `.abas:8`.
- All ~35 source line citations in the artifact header and the adabasic LIMITATIONS section
  check out against the full source read (spot-verified individually; e.g. RootNft/LeafNode/
  Nursery declared at 165-168 / 253-256 / 342-343; params at 93-95; imports at 40-41; the
  sole `requiredSigners` use at 305; no time constraint anywhere in the source — confirmed by
  the full read; "84-element CID list construction (78-82)" is the sizes-list loop).
- Helpers genuinely sit outside the pinned path (`./lib/ipfs.pebble`, `./lib/rect.pebble`,
  source 40-41).
- Stale-prose-header observation verified true (source 1-38 vs 43-46).
- The no-USES judgment call is disclosed with its alternative ("a reviewer could prefer a
  stand-in for one shape", LIMITATIONS.md:59) — the reasoning is sound: a spending validator's
  single `DIM` stand-in would privilege one of three distinct state shapes, and since every leg
  rejects, a stand-in would add nothing but a spurious decode path.
- VERIFICATION.md:27-32 records the controller-run parse (lane honestly disclosed it ran no
  parser, LIMITATIONS.md:57); my independent reproduction is byte-identical (check 4).
- Net-relation sentence present and true (accepts nothing).

## Class 5 — License/provenance (blocking): no findings

Header (`.abas:1-12`) carries every A1 field: unit-id, corpus-row CC-0213, source-repo,
source-commit, source-path, source-sha256 (verified), license `unknown` (independently
re-verified accurate, check 7; no GPL/AGPL exposure; the unknown-license user authorization of
2026-09-23 is recorded in `waves/W3-selection.md:99`), base-commit (matches the ask), date
2026-09-27, lane `w3-cu-0213-adabasic` (unit-based per ABA-24(2)). Reviewer field substantively
`queued` — correct for an artifact not yet through an earlier round (advisory note 1 above).

## Class 6 — Parse evidence (blocking): no findings

VERIFICATION.md:27-32 records command (`dune exec adabasic -- parse <artifact>` via
`_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line — which I reproduced exactly
(check 4), including exit code. The rejected form (`TARGET PlutusV3`, `.abas:130`) is
authority-sanctioned (fixture:2, LD-A3), so per plan A6 the artifact stands
**accepted-pending-route**.

## What I did NOT check

- I did not build (`dune build`/`make` are forbidden by the ask); the adabasic binary was used
  as found at `_build/install/default/bin/adabasic` and ran fine — no staleness was observable,
  but I did not verify it corresponds to the base commit.
- I did not independently confirm W1/W2 acceptance status from a ledger: `coverage.jsonl` and
  `review-log.jsonl` were not found anywhere under `lode/` in this tree. CU-211/CU-212 standing
  as accepted precedent is taken from the ask's own grant ("W1 and W2 waves"); their headers
  still read `reviewer: queued`, consistent with controller-fills-at-A12.
- I did not review the unit's cabol/pascard/karda/clog siblings (one artifact per review).
- I did not execute or translate anything inside the corpus root beyond reading and hashing the
  one pinned source file; corpus code was never executed.
- Per bias control (plan §9) I did not request or reconstruct the translator's self-report;
  SOURCE.md/LIMITATIONS.md claims were audited as controller-assembled claims and credited as
  proof only where independently reproduced above.

## Verdict

**ACCEPT — accepted-pending-route (a6_confirmed = true).** Zero blocking findings across all
six rubric classes; two advisory metadata notes recorded above for controller normalization.

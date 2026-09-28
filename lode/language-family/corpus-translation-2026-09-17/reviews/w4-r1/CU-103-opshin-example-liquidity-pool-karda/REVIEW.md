# REVIEW — CU-103-opshin-example-liquidity-pool x karda (W4 round 1)

**Verdict: ACCEPT** (a6_confirmed: true — the base-commit route rejects the locked
surface and the failure is reproduced and logged, so the artifact is eligible to be
recorded accepted-pending-route)

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (Kimi allowance exhausted), CLAUDE.md "Fourth review-provider substitution".
- Date: 2026-09-28. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  Review executed at HEAD 7d4a1a0ee (git log -1) with a clean unit tree
  (git status --porcelain on the unit dir: empty).
- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.karda
  (sha256 93a934b5ae18696d6603d1393221ff367e693a7359157fc0fe989e260d637d2f —
  verified by me, see checks).
- Rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six
  classes). Style authority: sections/karda.md (KRD-01..KRD-19), locked fixture
  test/family/locked_fc01/family_vesting_claim.karda, Phase 8 authority
  lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html
  §"Karda actions" (LD-K1/K2/K3, adapter lines 905-941, module grammar 943-965).
- Bias control honored: I did not request or reconstruct the translator self-report;
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as controller-assembled
  claims, none credited as proof. No campaign ledger was read.

## Six scored classes

### 1. Fidelity (blocking) — pass

The source (read in full, 643 lines) is an OpShin spending validator whose every
policy-bearing element is either boundary-owned or recorded as a gap in
LIMITATIONS.md (karda section, lines 58-72):

- Spending purpose (source 604-607 called at 615) — owned by the
  `PlutusV3.spendingValidator` call site (artifact line 173; LD-K3, authority
  lines 893-902); header lines 35-36 record it. Purpose not swapped (A9).
- Redeemer 4-variant dispatch + all redeemer fields (source 323, 626-641) —
  recorded gap (LIMITATIONS line 60, KRD-15(4)/(6)); obligations restated as
  artifact comments (lines 136-159).
- Own-input selection by index + out_ref assert (620-623), own output by index
  (625) — LIMITATIONS line 66 ("replaced by the boundary's fixed spent-input
  identity; the index-selection capability drops with the redeemer") and line 60
  (redeemer-carried indices). Accurate: the adapter decodes the SpendingScript and
  hands the policy the actually-spent input's datum (authority lines 916-937).
- License gate (326-345): byte-slice 16:32 + big-endian decode + upper-bound
  comparison — LIMITATIONS line 63; the first-token-name enumeration (339-341) is
  covered by line 62 ("the license-input probe (339-341)", KRD-15(5)).
- check_integrity (617-619, 553) — LIMITATIONS line 64.
- x-y-k/fee fraction math (361-398, 452-489) — LIMITATIONS line 65.
- Mint checks (35-43, 46-55 and call sites 404-409, 491-496, 537-542) —
  LIMITATIONS line 61 (KRD-15(6)).
- Value algebra / address equality / output-datum equality incl. 593-595 —
  LIMITATIONS line 62 (24-32, 58-134, 411-424, 498-511, 593-595, 427-429,
  513-516, 584, 430-437, 517-524, 585-592).
- Dummy tally (203-221, comment 213) preserved as shipped, labeled — LIMITATIONS
  line 68; header lines 60-69.
- Net acceptance relation stated in the KRD-17-mandated form: "strictly weaker
  than the source — the artifact rejects every spend, while the source admits
  licensed, correctly balanced add-liquidity, remove-liquidity, swap, and upgrade
  spends" (LIMITATIONS line 69). Direction correct (acceptance set strictly
  smaller).

No silent simplification: the source contains no policy-bearing literals (no
hardcoded keys, deadlines, or amounts — verified by reading the source in full),
and the artifact embeds no fabricated literals (KRD-12/KRD-19(3) respected). No
surrogate rule is stated (header lines 98-105) — the CU-019-accepted posture.

### 2. Surface legality (blocking) — pass

The artifact has exactly 9 non-comment code lines (byte-scan enumeration, checks
below), each fixture-shaped:

- `imports:`PlutusV3`PoolStateV1;` (line 130) — same two-name form as fixture
  line 2.
- `poolLogic:{[tx;datum]` … `0b` … ` };` (lines 135-167) — fixture lines 3-7
  shape; `0b` is the authority-sanctioned reject result ("Thus 0b rejects and 1b
  becomes the required V3 Unit success", authority lines 938-941), the KRD-17
  reject-all rung, and the accepted CU-019 posture (41 non-W4 corpus artifacts
  use the bare `0b` line — grep count below). This review confirms the KRD-15(8)
  "confirm with review" reservation for a constant-Boolean policy: confirmed for
  the reject-all direction under KRD-17(b).
- `compiledValidator:PlutusV3.spendingValidator[PoolStateV1.PoolState; poolLogic];`
  (lines 173-176) — fixture lines 10-13 / LD-K3; qualified datum reference per
  KRD-14.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (line 179) —
  fixture line 16 verbatim shape.

One layer only (KRD-01): no percent comments, no `plutus: v3` preamble, no
`on Tag:` dispatch, no dot paths, no dossier algebra (KRD-13), no tabs, no CR,
pure ASCII (byte scan). No cross-language leakage. No embedded UPLC, no invented
syntax (A7). The external datum module `PoolStateV1` follows the adjudicated
campaign module convention (accepted CU-111 LIMITATIONS line 65: "assumed
resolved from the installed module set like the fixture's VestingDatumV1 … this
lane writes no module file"; CU-019 `FactoryDatumV1` identical) — the artifact
itself contains only the sanctioned import form, and the nested-record
unattestation is disclosed (LIMITATIONS lines 67, 72) as a controller-adjudication
item, not hidden.

### 3. Idiomaticity (quality) — pass

Structure mirrors the fixture (comment header → imports → commented policy →
combinator → export); `poolLogic`/`compiledValidator` lowerCamelCase per KRD-11;
obligation comments inside the policy body follow the accepted CU-019 idiom
factoryLogic comment block + `0b` + ` };` (verified verbatim). No deviation from
an accepted precedent without justification: lane field `w4-cu-0103-karda`
matches the campaign-wide `wN-cu-NNNN-<lang>` convention (uniq count over all
karda headers), and the long provenance header matches every accepted corpus
artifact.

### 4. Honesty (blocking) — pass

Every testable claim audited, none failed:

- Both sha256 claims (artifact 93a934b5…, source 5cb8cace…) re-hashed by me —
  match.
- Spot-checked source line citations in the header all accurate: PoolState
  182-187, ImmutablePoolParams 164-169, UpgradeablePoolParams 173-178, dispatch
  sites 610-643, 604-607, 617-619, 620-623, 625, variants 288-294/298-303/
  307-312/316-320, mint helpers 35-43/46-55 and call sites, swap branch 462/476,
  positive-amount assert 454, upgrade ranges 555-562/564-578/579-584/585-592/
  593-595, value helpers 58-134, dummy tally 203-221 (comment at 213).
- External std-file citations verified in the pinned corpus repo:
  opshin/prelude.py Token (policy-id/token-name pair, ~lines 16-24),
  opshin/std/fractions.py Fraction (numerator/denominator, CONSTR_ID 1,
  ~31-34), opshin/std/integrity.py check_integrity (shape-check docstring,
  8-19), opshin/std/math.py unsigned_int_from_bytes_big (big-endian unsigned,
  18-24).
- KRD rule citations in LIMITATIONS are correct statements of the style guide
  (KRD-15(4) in-policy constructor dispatch, (5) traversal views, (6)
  mint/redeemer inspection — all match sections/karda.md).
- CU-089 precedent claim verified: the accepted CU-089 artifact's header states
  the documented validity views are `tx[`validity]` and `tx[`validity;`from]`;
  the operative claim (no usable upper-bound read in-policy) is sound because
  the raw interval cannot be destructured by artifact code (constrTag/constrFields
  are library-only, KRD-04; no effective-upper-bound view is documented,
  authority lines 977-982).
- The route-not-run lane statement (LIMITATIONS line 70) is consistent with the
  controller-run VERIFICATION.md gate — different actors, both true; and I
  reproduced the gate independently (checks below).
- Reviewer field reads `queued` — correct for a round-1 artifact (KRD-19(1);
  rubric class 5).

### 5. License/provenance (blocking) — pass

Header (artifact lines 1-12) carries all A1 fields: unit-id, corpus-row CC-0103,
repo OpShin/opshin, pin 870817746fecf13ac7d0bdea99ff3f35702c38ae, path
examples/smart_contracts/liquidity_pool.py, source sha256 (verified), license
MIT (matches the corpus row; no GPL/AGPL hygiene issue), purpose spending,
base-commit 2c2700dc…, date 2026-09-28, lane w4-cu-0103-karda, reviewer queued.
SOURCE.md carries the same provenance block per language.

### 6. Parse evidence (blocking) — pass

VERIFICATION.md (karda section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic. Reproduced by me from
/Users/angerman/Projects/zw3rk/cabol with the ask's exact command (see checks):
exit 1, first line `karda syntax line 1, column 1-line 1, column 1: unexpected
character` — exact match. This is the documented baseline behavior (the route
rejects the locked fixture itself, style-guide verification note, HARNESS.md
baseline evidence) — evidence under A5/A6, not a defect.

## A6 determination

a6_confirmed = **true**: every locked-surface form the artifact uses (slash
comments, two-name `imports:` line, `[tx;datum]` policy lambda, Boolean atom
`0b`, `spendingValidator` combinator, `exportValidator` registration — the
complete 9-line code inventory) is sanctioned by the locked fixture and the
Phase 8 authority, and the parse failure is reproduced and logged (by me and in
VERIFICATION.md). The artifact may be recorded accepted-pending-route.

## Findings

No blocking findings in any of the six classes. Three non-blocking observations,
recorded for the wave gate, none requiring a revise round:

- O1 (citation slack, header line 75): "before_ext 259-269" — the function is
  defined at 264-269; 259-261 is `entirely_before`. The cited range contains the
  function; immaterial.
- O2 (wording, LIMITATIONS line 63): "only the effective finite lower bound
  tx[`validity;`from] is sanctioned" — the authority (line 982) and CU-089 also
  document `tx[`validity]` as returning the complete (raw) interval. The
  operative claim stands: no documented effective-upper-bound view exists and
  artifact code cannot destructure the raw interval (KRD-04/KRD-15(4)), so
  before_ext remains inexpressible.
- O3 (for the controller's integration-gate checklist, disclosed by the lane
  itself at LIMITATIONS line 72): the PoolStateV1 module's nested constrType
  records (ImmutablePoolParams/UpgradeablePoolParams inside PoolState) are
  unattested against the locked contract (only flat PubKeyHash/POSIXTime fields
  attested). The artifact's own text contains only sanctioned forms; the module
  is external by campaign convention and needs adjudication when the route
  learns to resolve modules. No artifact change requested.

## Checks run (all executed in this review, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact> <corpus source>` → artifact
   93a934b5ae18696d6603d1393221ff367e693a7359157fc0fe989e260d637d2f (matches
   the ask), source
   5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9 (matches the
   ask and SOURCE.md).
2. Read the corpus source in full (643 lines) at
   repositories/OpShin/opshin/870817746fec/examples/smart_contracts/liquidity_pool.py.
3. Read the artifact in full (179 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md.
4. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.karda`
   → stderr `karda syntax line 1, column 1-line 1, column 1: unexpected
   character`, exit=1. Matches VERIFICATION.md's karda entry exactly.
5. Python byte scan of the artifact: zero non-ASCII bytes, 0 tabs, 0 CR, 0
   percent-leading lines; enumerated all 9 non-comment code lines (listed in
   class 2).
6. Read the rubric, sections/karda.md, the locked fixture (16 lines), and the
   Phase 8 authority's Karda section (extracted text lines 865-1000).
7. Convention surveys (grep over examples/corpus-idiomatic/cardano-2026-08-29):
   lane headers (pilot `pilot-cu-NNNN-karda`, waves `wN-cu-NNNN-karda`; this
   artifact's `w4-cu-0103-karda` consistent), `imports:` two-name form across
   artifacts, 41 non-W4 artifacts containing a bare `0b` policy line, CU-019's
   `factoryLogic` close (`0b` + ` };`) and FactoryDatumV1 external-module
   convention, CU-111 LIMITATIONS module-set wording, CU-089 validity-view
   header.
8. Verified the four opshin std-file citations by reading the pinned files in
   the corpus repo (read-only; no corpus code executed).
9. `git log --oneline -1` → 7d4a1a0ee; `git status --porcelain <unit dir>` →
   empty (clean). W4 unit set identified from reviews/w4-r1/ listing
   (CU-010/055/056/085/087/088/103) and excluded from precedent.

## What I did NOT check

- No dune build or make was run (forbidden by the ask); the existing
  `_build/install/default/bin/karda` binary was used as-is and was not stale to
  the task (it produced the documented locked-surface rejection).
- No campaign ledger was read (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — hard law. In
  particular SOURCE.md's wave-level "90/90 provenance_ok" controller claim is
  not auditable by me; only this unit's hash-relevant parts were verified.
- The PoolStateV1 module's actual resolution could not be tested (no such module
  exists in-repo; the route rejects the locked surface at line 1, so module
  resolution is unreachable mechanically). Judged by convention + disclosure
  (O3), not by execution.
- Full checking/compilation semantics of the artifact beyond the parse gate —
  impossible at the base commit by design (A6 regime).
- The sibling-language artifacts of this unit (.cabol/.pascard/.abas/.clog) and
  their LIMITATIONS sections — out of scope for this per-artifact review; the
  cabol section's "strictly stronger" vs karda's "strictly weaker" wording
  difference for the same reject-all relation is a sibling-lane phrasing matter,
  noted here only because I read the shared file; the karda section's own
  direction is correct and self-explaining.
- No corpus code was executed at any point.

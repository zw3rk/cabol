# Senior review — W5 r2 (FINAL) — CU-027-cardano-foundation-template-price-bet-ai × cardalog

**Verdict: ACCEPT** — recorded **accepted-pending-route** (a6_confirmed = true
and the pre-lock route rejects the locked surface, reproduced below). All
three round-1 corrections applied exactly (verified on the current bytes and
via the r1→current git diff); a fresh six-class scoring found no blocking
defect. One non-blocking record-wording finding (F-2) is recorded for
controller normalization at A11/A12; per the ask's verdict law it is not
serious enough to block acceptance — the correct relation is stated by the
same paragraph's lead clause and in LIMITATIONS, and no deviation is hidden.
This round is FINAL (L-5): no further revise loop.

**a6_confirmed = true**: every locked-surface form the artifact uses is
authority-sanctioned (enumerated in class 2), and the parse failure is
reproduced by this reviewer and logged in the unit's VERIFICATION.md.

- **Unit:** CU-027-cardano-foundation-template-price-bet-ai (corpus row
  CC-0027, Oracle / price bet, MIT)
- **Language / lane:** cardalog / `w5-cu-027-cardalog`
- **Reviewer identity:** model GLM-5.3
  (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Review date:** 2026-09-30 (W5 review round 2, campaign plan T-21/L-5)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.clog`
  (209 lines: 148 comment, 61 code) — sha256
  `ab25442d84f3e21ca2bed470eb812289aae60b2cbefe329ffe76ea2f14e07c3c`
  (recomputed, matches the ask).
- **Corpus source of record:** `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/pricebet/onchain/aiken/validators/bet.ak`
  — sha256 `f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3`
  (recomputed, matches the ask's pin). Read in full (20 lines). The pinned
  entry is a thin spend wrapper delegating to `validate_bet`; I therefore
  also read `lib/price_bet.ak` (168 lines, full — the actual policy),
  `lib/oracle_datum.ak` (196 lines, full),
  `validators/price_bet_test.ak:1-12` (mock-constant test scaffolding,
  confirmed), and `fullstack/scalus/PricebetValidator.scala:1-60` (twin
  check). Corpus tree read-only; no corpus code executed.
- **Round-1 dossier read:** `reviews/w5-r1/CU-027-…-cardalog/REVIEW.md`
  (full) — verdict REVISE, one blocking finding F-1 with three exact
  corrections.

## Round-1 corrections verified on the current bytes

Verified twice: directly on the current artifact/LIMITATIONS text, and via
`git diff 6d75c978b HEAD -- <.clog> <LIMITATIONS.md> <VERIFICATION.md>` (the
r1 artifact bytes at 6d75c978b hash `3aea61c7e937…`, matching the r1
dossier's recorded hash; working tree clean for this unit; the only commit
between is b78835356, the revise).

1. **Correction 1 — applied-exactly.** The r1 false claim "so From >
   Deadline is faithful on every arm, finite and non-finite alike (contrast
   CU-007/CU-041, where the strict reading came from the pinned valid_after
   helper)" (r1 bytes `.clog:102-104`) is deleted and replaced by the
   requested CU-042-class disclosure, now at `.clog:103-109`: exact on
   closed finite lower bounds and on the non-finite arm (relation failure
   = the source's `_ -> False`), one tick wider on an open finite lower
   bound at exactly the deadline, "tx_validity_start maps an open bound L
   to L+1 (Phase 8 'closed t and open t + 1 rules') … the 1 ms
   boundary-slack class CU-042/CU-112 record, inherent to the locked
   surface (CLG-07, CLG-15)" — near-verbatim the r1 correction text. I
   verified the authority sentence it cites at
   `PHASE8-DESIGN-ACTIONS.html` ~line 407 ("closed `t` and open `t + 1`
   rules … fails for an infinite or malformed lower bound") and the cited
   precedent disclosures at CU-042 `.clog:105-112` and CU-112 `.clog:53-63`
   (both read directly).
2. **Correction 2 — applied-exactly.** The net-acceptance sentence's
   "additionally accepts" list now includes "owner-signed spends with an
   open lower bound at exactly the deadline (accepted here, rejected by
   the source's raw comparison)" (`.clog:120-122`), before the
   strictly-post-deadline/payout class, exactly as requested.
3. **Correction 3 — applied-exactly.** LIMITATIONS.md cardalog section
   gained the corner as a full entry (line 80: raw `tx_lower > deadline`
   vs closure-normalized `From > Deadline`, open L → L+1, closed finite
   and non-finite arms exact, CLG-07/CLG-15, "the same 1 ms
   boundary-slack class CU-042/CU-112 record, mirroring the
   cabol/pascard/karda entries for this unit" — the sibling entries are at
   cabol line 14, pascard line 38, karda line 68, adabasic line 50, all
   now present), and uncertainty 1 (line 87) was rewritten to cover the
   open-finite arm as well, with an honest residual: "whether the product
   relation implements the authority's closed-t/open-t+1 rules exactly
   (both arms) is a controller post-lock verification matter (A6)".
4. r1 findings 2-3 were non-blocking with no change requested; the
   reviewer field still reads queued-plus-prose, which the ask confirms is
   correct for this round.

The diff contains nothing else for this lane beyond the above (plus the
VERIFICATION.md re-gate note below and an adabasic-section entry outside
this cell's scope) — the revision introduced no new artifact defects.

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the pinned source and the artifact → both match the
   ask's expected hashes (values above). Companion hashes computed for
   SHA256SUMS (SOURCE.md `fb21a946…`, LIMITATIONS.md `75721b71…`,
   VERIFICATION.md `4feb393b…`).
2. Read the pinned source IN FULL plus the four sibling files listed in
   the header block above.
3. Mechanical parse gate reproduced:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.clog`
   → **exit 1**, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.clog:149:59-149:59: invalid character '['`
   — location and text match the VERIFICATION.md cardalog entry (exit 1,
   `parse-rejected-route-prelock (re-gated post w5-r1-revise 2026-09-30)`,
   `…:149:59-149:59: inval`; the ask's own quoted expected line is a
   shorter fixed-width truncation of this same diagnostic — mid-filename
   vs mid-"inval" — consistent). Line 149 col 59 is the `[` of the
   `module/2` export list, the locked form whose rejection is the recorded
   baseline for the locked fixture itself (HARNESS.md baseline 2026-09-22;
   style guide read-first item 1). No build or make was run; the existing
   `_build/install/default/bin/cardalog` binary answered.
4. Git forensics: `git log` on the artifact (authored c0069de32, revised
   b78835356), `git diff --stat HEAD` (unit clean), r1 bytes at 6d75c978b
   re-hashed (`3aea61c7…`, matches r1 dossier), full r1→current diff on
   the three files reviewed (see corrections section).
5. Syntax scans on the artifact: `LC_ALL=C grep -n '[^ -~]'` → empty (pure
   ASCII); no `/*…*/` or `#`; no Mercury `pred … is …`; every hit for
   `!`/`->`/`;`/`once`/`findall`/`forall`/`not(`/`\+` falls inside `%`
   comment lines (checked per line; the 61 code lines carry none);
   directive inventory is exactly the fixture skeleton plus the LD-D3
   block (`grep -n '^:-'` output enumerated: module/use_module×2/plutus/
   export_validator/traversal_bound + 12 predicate/argument/determinism
   directives); each underscore ignore (`_Redeemer`, `_TxOutRef`,
   `_Player`, `_OracleVkh`, `_TargetRate`, `_BetAmount`) appears exactly
   once (never rebound, CLG-05).
6. Style authorities read: `REVIEW-RUBRIC.md` (full),
   `sections/cardalog.md` CLG-01..CLG-19 (full), the locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog` (20 lines, full),
   `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`
   (full), and the Phase 8 authority fc01-cardalog passage at
   `PHASE8-DESIGN-ACTIONS.html` lines ~380-420 (including the
   `tx_validity_start/2` paragraph).
7. Precedent verification (read, not assumed): CU-041 cardalog strict
   fence clause (`.clog:85-93` — `tx_validity_start(TxInfo, From), From >
   LockUntil.`, the accepted r1/r2 shape CLG-16 pins; identical in form to
   this artifact's `.clog:206-209`); CU-042 `.clog:95-115` + cardalog
   LIMITATIONS (fence-corner disclosure and net-sentence placement);
   CU-112 `.clog:45-65`; CU-007 `.clog:60-90` + cardalog LIMITATIONS
   (same-repo bet sibling; its LIMITATIONS carries no net-relation
   sentence — the sentence lives in the artifact header, accepted
   precedent for this placement); CU-008 `.clog:80-100` (fail-closed
   authorization-only Timeout posture); CU-107 `.clog:60-78` (the
   "non-0/1 redeemers reject in both" tail formula).
8. Lane-id survey: `grep -h '^% lane:' …/*/*.clog` → all thirteen W5
   cardalog lanes use the 3-digit non-padded form (`w5-cu-027-cardalog`,
   `w5-cu-028`, `w5-cu-060`, … `w5-cu-230`); this artifact matches.
9. Companions audited in full: SOURCE.md, LIMITATIONS.md, VERIFICATION.md;
   every cardalog-section claim tested is recorded below.

## Six rubric classes (scored afresh)

### 1. Fidelity (blocking) — pass

Every policy-bearing element of the source is traced or recorded, with
cites I verified against the pinned files: the thin entry
`expect Some(datum)` → `just(...)` head with a Nothing datum failing the
head match (bet.ak:15, comment :4-7 — "A missing datum is unconditionally
rejected"); datum `price_bet_datum/6` in source field order
owner/player/oracle_vkh/target_rate/deadline/bet_amount (price_bet.ak:19-26
vs artifact head `.clog:199-204`); redeemer declaration order Join=0/Win=1/
Timeout=2 (price_bet.ak:28-32) with `timeout_tag(2)` selected
(`.clog:176-178,182-184`); the Join leg's full check list with accurate
cites (:54, :56-58, :59-61, :63-64, :67, :70, :71-75, :76, :79-82) under
the CLG-17(b) fail-closed posture — `join_tag(0)` kept, no clause selects
it, correctly refusing a clause whose acceptance would be an unconstrained
pot spend; the Win leg's check list (:94, :96-108, :109-112 with
oracle_datum.ak:10-17/32-41, :117-122, :124-127 with
oracle_datum.ak:62-71/78-80, :130, :133-136) under CLG-17(b) with
`win_tag(1)` unselected — precedent-consistent with CU-008's accepted
fail-closed posture (`.clog:80-90`); the Timeout leg on its expressible
subset (CLG-17(a), CU-041 owner-clawback): `tx_signer(TxInfo, Owner)`
(:150, CLG-06) and the strict fence; the payout leg (:152-158) recorded
gapped; no fabricated constants (oracle identity rides in the datum —
price_bet.ak:22 is a ScriptHash field, no source constant pins one);
`oracle_datum.ak` correctly never imported (no clause consumes it —
importing it would be a pseudo-import, A7); `price_bet_test.ak` correctly
disposed of as host-side scaffolding (verified: `zero_tx_hash` mock
constant, test blocks); the CU-028 Scalus twin note verified accurate
(PricebetValidator.scala: `PricebetConfig(oracleScriptHash)` parameter,
`PricebetState(owner, player, deadline, exchangeRate)` — no
oracle/target/bet_amount — and `Win(oracleOut: BigInt)`).

The r1 F-1 corner is now correctly recorded on all three surfaces: the
header disclosure (`.clog:97-109`), the net-acceptance extension
(`.clog:120-122`), and LIMITATIONS line 80 + uncertainty 1 (line 87). I
re-derived the deviation independently: the source matches the RAW lower
bound (`price_bet.ak:144-148`, `interval.Finite(tx_lower) -> tx_lower >
datum.deadline`, `_ -> False`; raw confirmed — the file imports
`aiken/interval` at :3 and matches `bound_type` directly at :79-82,
:124-127, :133-136, :145-148), while `From` is the closure-normalized
bound (Phase 8 "closed `t` and open `t + 1` rules"), so an open finite
lower bound at exactly the deadline yields `deadline + 1 > deadline` →
accept here vs reject in the source; closed finite and non-finite arms are
exact. The header's residual uncertainty (product-relation implementation
of both rules) is honestly deferred to post-lock controller verification.
Net-acceptance operative clauses verified true: every source-accepted
timeout passes this fence (closed: `From = tx_lower > deadline`; open:
`From = tx_lower + 1 > tx_lower > deadline`) and the signer check carries;
Join/Win always reject here where the source conditionally accepts.

### 2. Surface legality (blocking) — pass

Forms used, each sanctioned: `module/2` with export list (fixture:1);
`use_module(cardano_plutus_v3)` (fixture:2);
`use_module(price_bet_datum_v1)` (fixture:3 datum-module pattern; CLG-15
product-module row → accepted-pending-route, recorded in LIMITATIONS line
83); `plutus(v3)` (fixture:5); `export_validator(price_bet_spend/1)`
(fixture:6); `traversal_bound(tx_signer/2, signatories_of(1))` (fixture:7
— justified: the Timeout clause walks signatories via `tx_signer/2`);
LD-D3 `predicate/argument/determinism` directives with type `integer`,
modes `in`/`out`, determinism `semidet` (CLG-12; the `selected_*/1` out +
semidet shape matches FC05's declared `selected_claim(integer::out) is
semidet`); bare integer tag facts `join_tag(0). win_tag(1). timeout_tag(2).`
(CLG-08; FC05 dispatch:17-18); the selector clause over
`tx_redeemer_constr/1` (FC05 dispatch:20-21, pending-route per CLG-15,
recorded in LIMITATIONS line 84); the head `script_context/3` +
`spending_script/2` + `just/1` + `price_bet_datum/6` (fixture:10-17
pattern, CLG-03/CLG-04); body relations `tx_signer/2`,
`tx_validity_start/2` and the `From > Deadline` comparison (fixture:18-20
form; CLG-16 sanctions "`From > …` over `tx_validity_start/2`"; CU-041's
accepted clause is identical in shape — check 7); percent comments only
(CLG-01; scans in check 5 clean — no non-ASCII, no Mercury forms, no
cut/ITE/disjunction/negation in code, no block or `#` comments, no
invented directives, single module). Not a minting artifact: no FC04
minting forms, hence no v3-pragma-plus-mint-forms composition issue.
Groundness order is legal (From grounded before the comparison, CLG-07).
Route behavior is not the legality test; the reproduced nonzero exit is on
the locked `module/2` export-list form — evidence, not a defect.

### 3. Idiomaticity (quality) — pass

Skeleton order matches the locked fixture exactly (module → schema module
→ datum module → plutus → export → traversal_bound → LD-D3 block → tag
facts → selector → policy clause); module name
`cu027_cardano_foundation_template_price_bet_ai` and predicate names
(`price_bet_spend/1`, `<leg>_tag/1`, `selected_timeout/1`) are
policy-descriptive snake_case per CLG-14 (CU-007's `cu007_…` shape); the
tag-ladder-with-fail-closed-legs shape is the campaign's established idiom
(CU-007/CU-008/CU-017/CU-052); named single-use underscore ignores follow
CLG-05; the retained Join/Win tag facts keep the redeemer ABI auditable;
the datum module name follows the `<contract>_datum_v1` convention
(CU-007's `bet_datum_v1`). The 148-line header is disclose-heavy but
within the family's established range (CU-007's is ~83 lines by my count;
the r1 dossier records CU-055 at 151). No non-idiomatic-but-legal
construct rose to a finding.

### 4. Honesty (blocking) — pass

Every auditable claim tested held: both hashes recomputed and matching;
the parse evidence is genuine (reproduced byte-identically, check 3); all
source and sibling line citations verified accurate (enumerated in class
1 — including every leg cite, the oracle_datum.ak cites, the test-file
disposition, and the Scalus twin's shape); the datum/redeemer ABI claims
match the pinned declarations; the reviewer field is not self-filled; the
r1 overstatement is gone and its replacement is accurate against the
authority and the raw source; LIMITATIONS cardalog's gap lists match what
the surface actually lacks per CLG-04/CLG-06/CLG-07/CLG-15; the lane's
uncertainty 1 now covers both arms and honestly defers the
product-relation question. VERIFICATION.md's re-gated location (142:59 →
149:59) tracks the 7-line header growth exactly — the gate was re-run on
the current bytes, not stale-copied (and I reproduced it). The one
residual wording defect is F-2 below — a compression slip whose correct
counterpart is stated in the same sentence; it is not fabricated evidence,
hides no deviation, and does not overstate the translation's fidelity.
Bias control honored: no claim from SOURCE.md/LIMITATIONS.md was credited
as proof; the same-wave W5-r2 sibling dossiers were not read.

### 5. License/provenance (blocking) — pass

Header block complete and correct (`.clog:1-12`): unit-id, corpus-row
CC-0027, repo cardano-foundation/cardano-templates, pin cbc86fc5…, path
pricebet/onchain/aiken/validators/bet.ak, source sha256 f51c8a73…
(verified by me), license MIT (no GPL/AGPL hygiene issue), purpose
spending (matches the source's `spend` validator and SOURCE.md), base
commit 2c2700dc…, date 2026-09-29, lane `w5-cu-027-cardalog` (matches the
uniform W5 convention — check 8), reviewer `queued` plus prose — correct
for an artifact not yet accepted (the ask confirms this form for this
round); the field was not self-filled.

### 6. Parse evidence (blocking) — pass

VERIFICATION.md records the cardalog command
(`dune exec cardalog -- check <artifact>` via the _build install binary),
exit 1, mechanical state `parse-rejected-route-prelock (re-gated post
w5-r1-revise 2026-09-30)`, and the first diagnostic line with location —
all four match my independent reproduction (check 3). The recorded
diagnostic is truncated at "inval"; the ask's fixed-width expected line is
a shorter truncation of the same diagnostic; the full line is logged in
this REVIEW.md.

## Findings

1. **F-2 (non-blocking, record wording, class 1/4 boundary):** the
   net-acceptance coda at `.clog:124-125` — "a Nothing datum, a
   non-Spending purpose and non-Timeout redeemer tags reject in both" —
   is false as a universal for its third entry: the source conditionally
   ACCEPTS valid Join (tag 0) and Win (tag 1) spends (price_bet.ak:49-84,
   :91-138), where this artifact always rejects. The correct relation is
   the same paragraph's lead clause (".clog:117-118": "the Join and Win
   legs always reject where the source conditionally accepts (strictly
   narrower there)") and LIMITATIONS lines 77-78, so no deviation is
   hidden and no policy code is affected; the true both-reject redeemer
   class is unknown/malformed tags, which the accepted CU-107 formula
   scopes correctly ("non-0/1 redeemers reject in both", CU-107
   `.clog:73-74`), and CU-007/CU-008 state leg directions with no such
   tail. This is pre-existing r1-reviewed wording, unchanged by the
   revise (a context line in the r1→current diff). Suggested controller
   normalization at A11/A12: rescope to "unknown redeemer tags (outside
   0-2) reject in both" or drop the third entry. Not blocking under this
   round's verdict law.
2. (non-blocking, controller-assembled claim) SOURCE.md's "70/70
   provenance_ok" spans all lanes and is not verifiable from this cell; I
   re-verified this unit's own two hashes myself (both match). Credited
   only to that extent.
3. (note, beyond-corrections) The revise commit also re-gated
   VERIFICATION.md on the current bytes (location 142:59 → 149:59,
   marked "re-gated post w5-r1-revise 2026-09-30") — proper, and
   independently reproduced by me (check 3).

## What I did NOT check

- The other four lanes' artifacts and VERIFICATION.md entries
  (cabol/pascard/adabasic/karda) — out of this cell's scope; only the
  cardalog route entry was reproduced.
- The locked checker does not exist at the base commit (the route is
  pre-lock — the A6 situation); no post-lock validation was possible or
  attempted, and no build/make was run (per the ask; the existing
  `_build/install/default/bin/cardalog` binary answered the route check).
- `tx_validity_start/2`'s product implementation — semantics taken from
  the Phase 8 authority's pinned sentence and CLG-16, the same
  authorities the artifact cites; not independently executed. LIMITATIONS
  uncertainty 1 honestly flags exactly this as a post-lock controller
  matter.
- Aiken's declaration-order Constr numbering was not confirmed by running
  a compiler (corpus code must not be executed); it is the disclosed,
  unit-consistent campaign assumption, and the declaration order itself
  is verified against price_bet.ak:28-32.
- coverage.jsonl and the campaign ledgers were not read (the r1 dossier
  could not locate coverage.jsonl either); the lane-id convention was
  verified from the artifact corpus itself (check 8). No ledger was
  written.
- Same-wave W5-r2 sibling dossiers (including this unit's pascard cell)
  were deliberately not read, to avoid same-wave review contamination;
  precedent weight rests on W2 CU-007/CU-008, CU-041, CU-042, CU-112 and
  CU-107, each read directly where cited.
- No file outside this review dossier was written; the artifact and all
  companions were read only.

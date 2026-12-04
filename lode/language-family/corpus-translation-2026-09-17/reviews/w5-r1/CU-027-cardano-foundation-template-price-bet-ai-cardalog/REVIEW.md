# Senior review — W5 r1 — CU-027-cardano-foundation-template-price-bet-ai × cardalog

**Verdict: REVISE** — one blocking class-1 finding (fidelity recording: the
Timeout deadline fence's open-lower-bound corner is one tick wider than the
source's raw comparison, the header affirmatively claims exactness "on every
arm", and the cardalog LIMITATIONS section omits the corner that this unit's
cabol/pascard/karda sections and multiple accepted cardalog precedents all
disclose). Exact corrections below; no clause/code change is requested — the
clause is the best available locked-surface spelling. Not REJECT: every
hash, parse record, and source line citation I audited is genuine; the defect
is an analysis overstatement on one corner arm (the lane itself flagged
boundary-semantics uncertainty for review), the same class of false-record
claim the pilot T-17 round treated as a REVISE with corrections (CLG-17
history: "forced in by round-1 review after a false fail-closed claim").

**a6_confirmed = true**: every locked-surface form the artifact uses is
authority-sanctioned (enumerated in class 2 below), and the parse failure is
reproduced by this reviewer and logged in the unit's VERIFICATION.md.

- **Unit:** CU-027-cardano-foundation-template-price-bet-ai (corpus row
  CC-0027, Oracle / price bet, MIT)
- **Language / lane:** cardalog / `w5-cu-027-cardalog`
- **Reviewer identity:** model GLM-5.3
  (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Review date:** 2026-09-29 (W5 review round 1, campaign plan T-21)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.clog`
  (202 lines) — sha256
  `3aea61c7e937269e0d05ebb77e33257db7c8d2600c06b2b9de7798c1f6dd3c3f`
  (recomputed, matches the ask)
- **Corpus source of record:**
  `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/pricebet/onchain/aiken/validators/bet.ak`
  — sha256 `f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3`
  (recomputed, matches the ask's pin). Read in full (20 lines). The pinned
  entry is a thin spend wrapper delegating to `validate_bet` in
  `lib/price_bet.ak`; I therefore also read `lib/price_bet.ak` (168 lines,
  full — the actual policy) and `lib/oracle_datum.ak` (196 lines, full), plus
  `validators/price_bet_test.ak:1-30` (test-scaffolding disposition check)
  and `fullstack/scalus/PricebetValidator.scala:1-60` (twin claim check).
  Corpus tree read-only; no corpus code executed.

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the pinned source and the artifact → both match the
   ask's expected hashes (values above). Companion hashes computed for
   SHA256SUMS (SOURCE.md, LIMITATIONS.md, VERIFICATION.md).
2. Read the pinned source IN FULL plus the three sibling files listed above.
3. Mechanical parse gate reproduced:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.clog`
   → **exit 1**, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.clog:142:59-142:59: invalid character '['`
   — location and text match the VERIFICATION.md cardalog entry (exit 1,
   `parse-rejected-route-prelock`, `:142:59-142:59: inval…`; its truncation
   matches the ask's own truncated expected first diagnostic). Line 142 col
   59 is the `[` of the `module/2` export list — the locked form whose
   rejection is the recorded baseline for the locked fixture itself
   (HARNESS.md baseline 2026-09-22, `1:33 invalid character '['`; style
   guide read-first item 1). No build or make was run; the existing
   `_build/install/default/bin/cardalog` binary answered.
4. Syntax scans on the artifact: `LC_ALL=C grep -n '[^ -~]'` → empty (pure
   ASCII); no Mercury `pred … is …` forms; every hit for `!`/`->`/`;`/`once`
   /`findall`/`forall`/`not(`/`\+` falls inside `%` comment lines (checked
   per line); no `/*…*/` or `#`; no `:- import/include/uses/purpose`;
   directive inventory is exactly the fixture skeleton plus LD-D3 forms
   (grep `^:-` output enumerated).
5. Style authorities read: `REVIEW-RUBRIC.md` (full),
   `sections/cardalog.md` CLG-01..CLG-19 (full), the locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog` (20 lines, full),
   `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`
   (full), FC00–FC07 directory listing. Phase 8 authority
   `PHASE8-DESIGN-ACTIONS.html` fc01-cardalog section read at the
   `tx_validity_start/2` paragraph (line ~407).
6. Precedent verification (read, not assumed): CU-007 cardalog artifact
   (W2, full read — same repo/commit, sibling `bet/` template; identical
   tag-fact + fail-closed skeleton); CU-008 cardalog (W2, header + leg
   postures — its Timeout leg is the cited fail-closed authorization-only
   precedent, `.clog:76-79,148-149`); CU-041 cardalog strict fence
   (`.clog:88-93`, the CU-041 r1/r2 ACCEPT shape CLG-16 pins); W4-r1
   CU-055-cardalog REVIEW.md (full — calibration model); open-corner
   disclosure precedents CU-042 `.clog:95-115` and CU-112 `.clog:45-62`
   (both read in passage), plus grep confirmation that CU-022/CU-024/CU-089/
   CU-111/CU-117/CU-139/CU-204 record the same open-bound class.
7. Lane-id survey: `grep -h "^% lane:" …/*/*.clog` → W5 cardalog lanes are
   uniformly `w5-cu-NNN-cardalog` (cu-028/060/063/064/166/162/…);
   `w5-cu-027-cardalog` matches. (coverage.jsonl itself was not found at any
   path I searched under `lode/` — see "did NOT check".)
8. Companions audited in full: SOURCE.md, LIMITATIONS.md, VERIFICATION.md;
   every cardalog-section claim tested is recorded below.

## Six rubric classes

### 1. Fidelity (blocking) — FAIL (one finding, repairable by disclosure)

**F-1 (blocking): the Timeout deadline fence's open-lower-bound corner is
undisclosed and affirmatively claimed exact.**

- Source (Timeout leg, `lib/price_bet.ak:144-148`):
  `when validity_range.lower_bound.bound_type is { interval.Finite(tx_lower) -> tx_lower > datum.deadline, _ -> False }`
  — a **raw** match on the bound endpoint that ignores the Bound's
  inclusivity flag. Confirmed raw, not a vodka/cocktail helper: the file
  imports `aiken/interval` (`price_bet.ak:3`) and matches `bound_type`
  directly at :79-82, :124-127, :133-136, :144-148.
- Artifact (`.clog:201-202`): `tx_validity_start(TxInfo, From),` /
  `From > Deadline.` — a comparison over the **effective** (closure-
  normalized) lower bound.
- Authority (Phase 8, fc01-cardalog): "`tx_validity_start/2` produces a
  ground arbitrary-precision integer, using the same closed `t` and open
  `t + 1` rules as the other frontends. It fails for an infinite or
  malformed lower bound and supplies no sentinel." CLG-16 records the same
  ("open bounds normalize to `t + 1` ms").
- Consequence: on an open finite lower bound with endpoint exactly at the
  deadline, the artifact computes `deadline + 1 > deadline` → **accept**,
  where the source computes `deadline > deadline` → **reject**. Closed
  finite bounds: exact. Infinite/malformed: exact (relation failure is the
  source's `_ -> False` arm). So the deviation is one tick (1 ms) wider on
  the open-lower corner class only.
- The header claims the opposite (`.clog:100-105`): "tx_validity_start/2
  yields the closed lower bound and FAILS on an infinite or malformed lower
  bound (Phase 8 authority, fc01-cardalog section), which is exactly the
  source's `_ -> False` arm - so From > Deadline is faithful **on every
  arm, finite and non-finite alike**". The claim quotes the infinite-arm
  half of the very authority sentence whose other half ("open `t + 1`
  rules") breaks finite-arm exactness. The contrast the header draws
  ("CU-007/CU-041, where the strict reading came from the pinned
  valid_after helper") is the correct insight misapplied: precisely because
  those sources used vodka (which normalizes like the relation), `From > t`
  was arm-exact there — this source is raw, so it is not.
- The cardalog LIMITATIONS section (lines 73-84) has no entry for the
  corner; its uncertainty 1 asks only about the **infinite** arm. The
  unit's own sibling sections disclose the mirror corner for their
  surfaces: cabol LIMITATIONS line 14 ("lower-bound fence accepts an open
  lower bound at the deadline (one tick weaker)"), pascard line 38
  ("open-lower-bound arm one tick weaker than the source's raw
  tx_lower > deadline comparison; closed and non-finite arms exact"),
  karda line 66 ("open-bound class one millisecond wider than the source's
  raw b > deadline"). Accepted cardalog precedents disclose the identical
  class: CU-042 `.clog:103-107` ("a raw open bound at exactly startTimestamp
  would pass here … the same 1 ms boundary-slack class CU-112 records; the
  locked surface exposes no closed/open distinction (CLG-07, CLG-15)"),
  CU-112 `.clog:53-60`, CU-111 `.clog:53-57`, CU-204 `.clog:29-38` (which
  discloses it even while noting "a class real transaction contexts do not
  carry").
- Net-acceptance impact: the header sentence (`.clog:111-118`) "additionally
  accepts owner-signed, strictly-post-deadline spends whose payout routing
  or amount the source would reject" does not cover this class — an
  open@deadline bound is not strictly-post-deadline in raw terms. (The
  sentence's other half — "accepts every source-accepted timeout" — I
  verified true: closed and open bounds with raw endpoint > deadline both
  pass `From > Deadline`.)

**Exact corrections for the revise lane (recording only; no clause change —
the locked surface exposes no closed/open distinction, so no better spelling
exists; `tx_validity_strict_after/1` normalizes identically):**

1. `.clog:97-105` (Timeout paragraph): replace "so From > Deadline is
   faithful on every arm, finite and non-finite alike (contrast
   CU-007/CU-041, where the strict reading came from the pinned valid_after
   helper)" with the CU-042-class disclosure: exact on closed finite lower
   bounds and on the non-finite arm (relation failure ≡ the source's
   `_ -> False`), and one tick wider on an open finite lower bound at
   exactly the deadline — tx_validity_start maps an open bound L to L+1
   (Phase 8 "closed t and open t + 1 rules"), so open@deadline passes here
   while the source's raw `tx_lower > deadline` rejects — the 1 ms
   boundary-slack class CU-042/CU-112 record, inherent to the locked
   surface (CLG-07, CLG-15).
2. `.clog:111-118` (net-acceptance sentence): extend "additionally accepts
   …" to include owner-signed spends with an open lower bound at exactly
   the deadline (accepted here, rejected by the source's raw comparison).
3. LIMITATIONS.md cardalog section: add the corner as an entry (mirror the
   unit's cabol/pascard/karda wording), and extend uncertainty 1 to the
   open-finite arm, not just the infinite arm.

**Everything else in class 1 passes.** Every policy-bearing element of the
source is traced or recorded, with line cites I verified against the pinned
files: the thin-entry `expect Some(datum)` → `just(...)` head with Nothing
failing the head match (bet.ak:15, comment :4-7); datum
`price_bet_datum/6` in source field order owner/player/oracle_vkh/
target_rate/deadline/bet_amount (price_bet.ak:19-26 vs `.clog:192-197`);
redeemer declaration order Join=0/Win=1/Timeout=2 (price_bet.ak:28-32) with
`timeout_tag(2)` selected (`.clog:171,175-177`); the Join leg's full check
list with accurate cites (:54, :56-58, :59-61, :63-64, :67, :70, :71-75,
:76, :79-82) under the CLG-17(b) fail-closed posture — `join_tag(0)` kept,
no clause selects it, correctly refusing a clause whose acceptance would be
an unconstrained pot spend; the Win leg's check list (:94, :96-108,
:109-112 with oracle_datum.ak:10-17/32-41, :117-122, :124-127 with
oracle_datum.ak:62-71/78-80, :130, :133-136) under CLG-17(b) with
`win_tag(1)` unselected — precedent-consistent with CU-008's accepted
fail-closed authorization-only Timeout posture (CU-008 `.clog:76-79`); the
Timeout leg carrying `tx_signer(TxInfo, Owner)` (:150, CLG-06) and the
strict fence, with the payout leg (:152-158) recorded gapped; no fabricated
constants (oracle identity rides in the datum — price_bet.ak:22 is
`ScriptHash`, no source constant pins one); `oracle_datum.ak` correctly
never imported (no clause consumes it — importing it would be a
pseudo-import, A7); `price_bet_test.ak` correctly disposed of as Aiken
host-side test scaffolding (verified: `test` blocks with mock constants);
the CU-028 Scalus twin note verified accurate (PricebetValidator.scala:
`PricebetConfig(oracleScriptHash)` parameter at :21-23,
`PricebetState(owner, player, deadline, exchangeRate)` at :33-39 — no
oracle/target/bet_amount fields — and `Win(oracleOut: BigInt)` at :42-45).

### 2. Surface legality (blocking) — pass

Forms used, each sanctioned: `module/2` with export list (fixture:1);
`use_module(cardano_plutus_v3)` (fixture:2); `use_module(price_bet_datum_v1)`
(fixture:3 datum-module pattern; CLG-15 product-module row →
accepted-pending-route, recorded in LIMITATIONS); `plutus(v3)` (fixture:5);
`export_validator(price_bet_spend/1)` (fixture:6);
`traversal_bound(tx_signer/2, signatories_of(1))` (fixture:7 — justified:
the Timeout clause walks signatories via `tx_signer/2`); LD-D3
`predicate/argument/determinism` directives with type `integer`, modes
`in`/`out`, determinism `semidet` (CLG-12; accepted precedents CU-007
`.clog:100-108`, CU-017, CU-052); bare integer tag facts `join_tag(0).`
`win_tag(1).` `timeout_tag(2).` (CLG-08; FC05 dispatch:17-18); the selector
clause over `tx_redeemer_constr/1` (pre-lock attested FC05 dispatch:20-21,
pending-route per CLG-15, recorded in LIMITATIONS line 81); the head
`script_context/3` + `spending_script/2` + `just/1` + `price_bet_datum/6`
(fixture:10-17 pattern, CLG-03/CLG-04); body relations `tx_signer/2`,
`tx_validity_start/2` and the `From > Deadline` comparison (fixture:18-20;
CLG-16 explicitly sanctions "`From > …` over `tx_validity_start/2`",
accepted CU-041 `.clog:92-93` and CU-007 `.clog:130-131`); percent comments
only (CLG-01; scans in check 4 clean — no non-ASCII, no Mercury forms, no
cut/ITE/disjunction/negation in code, no block or `#` comments, no invented
directives, single module). Not a minting artifact: no FC04 minting forms,
hence no v3-pragma-plus-mint-forms composition issue. Groundness order is
legal (From grounded before the comparison, CLG-07). Route behavior is not
the legality test; the reproduced nonzero exit is on the locked `module/2`
export-list form — evidence, not a defect.

### 3. Idiomaticity (quality) — pass

Skeleton order matches the locked fixture exactly (module → schema module →
datum module → plutus → export → traversal_bound → LD-D3 block → tag facts
→ selector → policy clause); module name
`cu027_cardano_foundation_template_price_bet_ai` and predicate names
(`price_bet_spend/1`, `<leg>_tag/1`, `selected_timeout/1`) are
policy-descriptive snake_case per CLG-14 (CU-007's `cu007_…` shape); the
tag-ladder-with-fail-closed-legs shape is the campaign's established idiom
(CU-007/CU-008/CU-017/CU-052); named underscore ignores
(`_Redeemer`, `_TxOutRef`, `_Player`, `_OracleVkh`, `_TargetRate`,
`_BetAmount`) follow CLG-05 and are never rebound; the retained Join/Win
tag facts keep the redeemer ABI auditable. The 141-line header is within
campaign convention (CU-055: 151). No non-idiomatic-but-legal construct
rose to a finding.

### 4. Honesty (blocking) — pass on evidence genuineness; the one overstatement is scored as F-1 above

Every auditable claim tested held: both hashes recomputed and matching; the
parse evidence is genuine (reproduced byte-identically in location and
text, check 3); all source and sibling line citations verified accurate
(enumerated in class 1 — including the lib-file cites bet.ak:4-7/15,
price_bet.ak:12-17/19-26/28-32 and every leg cite, oracle_datum.ak cites,
and the Scalus twin's PricebetValidator.scala shape); the datum/redeemer
ABI claims match the pinned declarations; the reviewer field is not
self-filled; LIMITATIONS cardalog's gap lists match what the surface
actually lacks per CLG-04/CLG-06/CLG-07/CLG-15; the lane's stated
uncertainty 1 honestly flagged the boundary-semantics question for the
reviewer (though too narrowly — infinite arm only). The single
overstatement — "faithful on every arm" — is F-1: it is an analysis error
on one corner arm that the lane itself partially flagged, not fabricated
evidence, and it is repairable by disclosure; per the campaign's own
calibrated history (pilot T-17's false directional claim → REVISE with
corrections, codified in CLG-17) it takes REVISE, not REJECT. Bias control
honored: no claim from SOURCE.md/LIMITATIONS.md was credited as proof; the
same-wave sibling dossier for pascard was deliberately not read.

### 5. License/provenance (blocking) — pass

Header block complete and correct: unit-id, corpus-row CC-0027, repo
cardano-foundation/cardano-templates, pin cbc86fc5…, path
pricebet/onchain/aiken/validators/bet.ak, source sha256 f51c8a73… (verified
by me), license MIT (no GPL/AGPL hygiene issue), purpose spending (matches
the source's `spend` validator and SOURCE.md), base commit 2c2700dc…,
date 2026-09-29, lane `w5-cu-027-cardalog` (matches the W5 convention —
check 7), reviewer `queued` — correct for a round-1 artifact that has not
been through an earlier review round; the field was not self-filled.

### 6. Parse evidence (blocking) — pass

VERIFICATION.md records the cardalog command
(`dune exec cardalog -- check <artifact>` via the _build install binary),
exit 1, mechanical state `parse-rejected-route-prelock`, and the first
diagnostic line with location — all four match my independent reproduction
(check 3). The recorded diagnostic is truncated at "inval", consistent with
the ask's own fixed-width expected line; the full line is logged in this
REVIEW.md.

## Findings

1. **F-1 (blocking, class 1 — REVISE):** Timeout fence open-lower-bound
   corner undisclosed and claimed exact — full evidence and exact
   corrections in class 1 above.
2. (non-blocking, class 5, cosmetic) The reviewer field reads
   `queued (a senior review is pending; you never self-accept)` rather than
   the bare `queued` of some precedents; identical wording was accepted in
   CU-007/CU-055 and recorded there as at most a controller normalization
   at A11/A12. No change requested.
3. (non-blocking, controller-assembled claim) SOURCE.md's "70/70
   provenance_ok" spans all lanes and is not verifiable from this cell; I
   re-verified this unit's own two hashes myself (both match). Credited
   only to that extent.

## What I did NOT check

- The other four lanes' artifacts and VERIFICATION.md entries
  (cabol/pascard/adabasic/karda) — out of this cell's scope; only the
  cardalog route entry was reproduced.
- The locked checker itself does not exist at the base commit (the route is
  pre-lock — the A6 situation); no post-lock validation was possible or
  attempted, and no build/make was run (per the ask; the existing
  `_build/install/default/bin/cardalog` binary answered the route check).
- `tx_validity_start/2`'s product implementation — semantics taken from the
  Phase 8 authority's pinned sentence and CLG-16, the same authorities the
  artifact cites; not independently executed.
- Aiken's declaration-order Constr numbering was not confirmed by running a
  compiler (corpus code must not be executed); it is the disclosed,
  unit-consistent campaign assumption, and the declaration order itself is
  verified against price_bet.ak:28-32.
- coverage.jsonl was not found at any path searched under `lode/`; the
  lane-id convention was verified from the artifact corpus itself instead
  (check 7). No campaign ledger was read beyond that failed lookup, and
  none was written.
- The same-wave W5-r1 sibling dossier for pascard (same unit) was
  deliberately not read, to avoid same-wave review contamination; precedent
  weight rests on W2 CU-007/CU-008, pilot CU-017 via CU-055's verified
  record, CU-041, CU-042, CU-112, and the W4-r1 CU-055 review, each read
  directly where cited.
- No file outside this review dossier was written; the artifact and all
  companions were read only.

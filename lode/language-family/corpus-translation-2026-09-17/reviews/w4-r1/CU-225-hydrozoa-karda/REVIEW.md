# Senior review — W4 round 1 — CU-225-hydrozoa × karda

- **Verdict: ACCEPT** (accepted-pending-route per plan A6: `a6_confirmed` true and the
  base-commit route rejects the locked surface — reproduced below).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md); date 2026-09-28; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.karda`
  (sha256 `b27f0f81b6b9f75f1faf4d1806d1ec28c621580d523fad470c6355a782cdce2f` — verified).
- **Source of record:** `…/repositories/cardano-hydrozoa/hydrozoa/c75b9d7c0627/cardano-onchain/src/main/scala/hydrozoa/rulebased/ledger/l1/script/plutus/DisputeResolutionScript.scala`,
  read in full (672 lines); sha256 `ae9623a377f97c7550b55ce78c12bd1597d6b19edbfbe6dd6c63b19643088878`
  — verified, matches the ask and the artifact header.
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
- **Bias control:** the translator's self-report was not in the repo and was not requested
  or reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality and none
  was credited as proof.

## Six-class scoring

### 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition of the source is
traced in the artifact header with line citations I verified one-by-one against my full
read, or recorded in LIMITATIONS.md (karda section) with KRD rule ids:

- Four-arm dispatch Vote/Tally/Resolve/Abstain (source :30-34, :165-166) — recorded
  (artifact :22-24, :29-87; LIMITATIONS karda line 61).
- Vote arm: ownRef identification :170, onlyNonAdaAsset :174, single-ballot-box filter
  :178-186, phase ladder :188-206 (AwaitingVote signer :191, strict ratchet :192-198,
  Abstain versionMinor > 0 :199-205), CIP-67 beacon prefix `01349900` + amount 1 :214-227,
  sole-token + headId equality :232-243, Unresolved datum + headMp :246-252, regime
  disputeId :256-257, finite upper bound <= deadlineVoting :261-265, SEC serialisation +
  head multisig length + pairwise ed25519 :270-289, sparse coil quorum :301-333,
  versionMajor match :336-339, exactly-one continuing output (value/address/no-ref-script)
  :343-355, Voted(commitment, versionMinor) output datum + key/link preserved :357-376 —
  all present in the artifact header (:29-60) and gapped in LIMITATIONS with citations.
- Tally arm: two same-address inputs + Continuing/Removed :405-428, same asset class
  :432-434, key>key && key==link :438-443, no-other-input :448-456, treasury/regime
  re-checks :468-496, finite lower bound >= deadlineVoting :498-505, residualAda
  max(0, removed ADA − fee) :512-515, combined-value output :517-526, no ref script
  :530-532, maxVote output datum :535-542, grafted link :545, preserved key :548,
  maxVote precedence :633-650 — all recorded (artifact :61-78; LIMITATIONS lines 64-70).
- Resolve arm: spent treasury beacon (exactly one headMp token, prefix, qty 1) :558-572,
  Unresolved datum :575-579 (incl. the source's own TODO at :574), headMp match :584 —
  recorded (artifact :79-82).
- Abstain arm: single box :591-601, AwaitingVote :604-607, peer signs :610, one output
  value/address/no-ref-script :614-623, Abstain datum + key/link :625-631 — recorded
  (artifact :83-87).
- Literals verified against the corpus checkout: `cip67BeaconTokenPrefix = hex"01349900"`
  (RuleBasedTreasuryScript.scala:135), regime prefix `hex"012be4e0"` (:138),
  `findRegimeReference` :145-160, `VoteDatum(key, link, voteStatus)` field order
  (VoteState.scala:53-59), `VoteStatus` order AwaitingVote/Voted/Abstain (:84-87),
  `Key`/`Link` = BigInt (:93-95), SEC record fields (VoteState.scala:112-117),
  `Unresolved(headMp, deadlineVoting, versionMajor)` (TreasuryState.scala:28-32).
- No silent simplification: the body is fail-closed `0b`; the four-arm redeemer-blind
  contradiction analysis justifying KRD-17(b) is sound — Vote's no-other-headMp-input leg
  (:178-186) vs Tally's required second headMp input (:405-434) and Resolve's spent
  headMp-bearing treasury (:558-572); Voted-output (:361-372) vs Abstain-output
  (:626-629); upper fence (:261-265) vs lower fence (:498-505) — jointly unsatisfiable
  under Cardano's exclusive validity upper bound; AwaitingVote peer signature (:604-610)
  vs Vote-from-Voted's no-signatory leg (:192-198). Net acceptance relation honestly
  stated in both header (:157-159) and LIMITATIONS (line 63): strictly stronger, rejects
  everything.
- Purpose preserved: spending (source `override inline def spend` :151-156; header
  `purpose: spending`). Not dual-purpose — the companion object (:654-671) compiles the
  same validator; recorded as non-policy (artifact :187-191).
- Cosmetic observation (non-blocking, no verdict effect): the header's Abstain summary
  says "exactly one output" where the source uses `find` (first match, :614-617) rather
  than Vote's filter+`tail.isEmpty` (:343-347); the source's own error message reads
  "There should exist one continuing vote output", the karda body enforces nothing either
  way, the output legs are recorded as no-carrier (LIMITATIONS line 72), and the
  find-vs-uniqueness asymmetry is disclosed in the unit's cardalog section
  (LIMITATIONS line 96).

### 2. Surface legality (blocking) — PASS

The artifact uses exactly the locked fixture's forms (`test/family/locked_fc01/family_vesting_claim.karda`,
sha256 verified `ad279f33…6153` matching the style guide): slash comments only
(KRD-02; body-interior comments are whitespace-preceded slashes, same as accepted CU-135
line 134 and same-wave CU-142/CU-145); ``imports:`PlutusV3`VoteDatumV1;`` (fixture:2
shape); q lambda `disputeResolutionLogic:{[tx;datum] … 0b };` (fixture:3-7 shape);
`compiledValidator:PlutusV3.spendingValidator[VoteDatumV1.VoteDatum; disputeResolutionLogic];`
(fixture:10-13 shape); `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
(fixture:16 shape). The `0b` constant-reject result is authority-sanctioned
(PHASE8-DESIGN-ACTIONS.html, require paragraph: "0b rejects and 1b becomes the required
V3 Unit success") and is the KRD-17(b) reject-all posture with the accepted CU-135
precedent (`CU-135…karda:136`); this review confirms the constant-Boolean combination
flagged "confirm with review" at KRD-15(8) for the reject direction. No invented syntax,
no percent comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no minting forms
(FC04 wave concern inapplicable — canonical locked spending shell), no cross-language
leakage, no dossier algebra (KRD-13), no fabricated literals (KRD-12: the prefixes are
recorded in comments only, never embedded).

### 3. Idiomaticity (quality) — PASS

Five-part fixture shape (comment header / imports / policy lambda / combinator / export,
KRD-01/03); lowerCamelCase `disputeResolutionLogic` (KRD-11); datum module named
`VoteDatumV1` per the `XxxV1` convention (fixture `VestingDatumV1`, CU-142 `GameStateV1`,
CU-145 `MSStateV1`); style rule ids cited throughout (KRD-07/10/12/15(4)/(5)/(6)/17(b)/19(3));
net-acceptance sentence present (KRD-17 requirement). Consistent with accepted
prior-wave precedents CU-135 (W2), CU-144 (W1), CU-089 (W1) and same-wave siblings
CU-142/CU-145; no deviation from accepted precedent without justification.

### 4. Honesty (blocking) — PASS

Every testable claim audited, none false or overstated:
- Source sha256 `ae9623a3…8878` and artifact sha256 `b27f0f81…dce2f` — both re-verified
  (shasum -a 256).
- LIMITATIONS karda line 77 "no module file exists in-tree (repo search found only
  .karda artifacts referencing such modules)" — verified: grep over `src/` and `test/`
  for `VestingDatumV1`/`constrType` finds only the fixture reference; `VoteDatumV1`
  appears nowhere else in-tree.
- All cross-file line citations listed under class 1 — verified against the corpus
  checkout.
- "Syntax check not run — the ask forbids running parsers/compilers; controller verifies"
  (LIMITATIONS line 75) is consistent with the controller-assembled VERIFICATION.md,
  which contains the actual run; my reproduction matches it exactly (class 6).
- Net-relation claim ("rejects every transaction") is trivially true of the `0b` body.
- Lane header `reviewer: queued` — correct for a first-round artifact (never self-accept).

### 5. License/provenance (blocking) — PASS

Header block complete (artifact :1-12): unit id CU-225-hydrozoa, corpus row CC-0225,
repo cardano-hydrozoa/hydrozoa, pin c75b9d7c0627…, source path, source sha256 (verified),
license Apache-2.0 (permissive — no GPL/AGPL hygiene issue, A8), purpose spending, base
commit 2c2700dcc4b9…, date 2026-09-28, lane `w4-cu-0225-karda` (matches the wave-lane
convention `w2-cu-135-karda`/`w1-cu-0144-karda`/`w4-cu-0142-karda` observed across
waves), reviewer `queued` (correct: no earlier review round on this artifact). SOURCE.md
carries the same row/pin/path/sha256/license/base/date plus the per-language artifact
list. Category and wave match `waves/W4-selection.md` line 82 (CC-0225 Hydrozoa L2/state
channel, Apache-2.0).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (karda section) records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`, snapshot copy), exit 1, mechanical
state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.
I reproduced it myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Identical failure on the locked fixture (same command on
`test/family/locked_fc01/family_vesting_claim.karda` → same diagnostic, exit 1), matching
the style guide's HARNESS.md baseline record: the rejection is the pre-lock route
rejecting the locked surface at line 1 column 1 (the slash comment), evidence, not a
defect.

**A6 determination: a6_confirmed = true** — every locked-surface form the artifact uses
is sanctioned by the locked fixture / Phase 8 authority / style guide (class 2), and the
parse failure is reproduced and logged (this class). The artifact qualifies for
`accepted-pending-route`.

## Checks run (all executed in this session)

1. `shasum -a 256` on the artifact → `b27f0f81b6b9f75f1faf4d1806d1ec28c621580d523fad470c6355a782cdce2f` (matches ask).
2. `shasum -a 256` on the pinned source → `ae9623a377f97c7550b55ce78c12bd1597d6b19edbfbe6dd6c63b19643088878` (matches ask + header).
3. Read the source file in full (672 lines).
4. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic above (A5/A6 reproduction).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic; fixture sha256 `ad279f33…6153` matches style guide.
6. Grep `src/`+`test/` for in-tree datum-module definitions (`VestingDatumV1`, `constrType`, `VoteDatumV1`) → none; confirms the LIMITATIONS module-resolution claim.
7. Verified all cross-file citations in the corpus checkout (VoteState.scala:53-59, 84-87, 93-95, 112-117; TreasuryState.scala:28-32; RuleBasedTreasuryScript.scala:135, 138, 145-160).
8. Read PHASE8-DESIGN-ACTIONS.html Karda sections (LD-K1/K2/K3, constrType grammar, require/0b/1b paragraph, `tx[`validity;`from]` checked-view paragraph, frozen-extension list, open-decisions paragraph); full sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` matches the style guide's `454ed2ab…f9bf4`.
9. Verified cited precedents: CU-135 (W2 accepted) `0b` body + upper-bound gap record; CU-144 (W1 accepted) record-owns-unattested-field-spelling convention; CU-089 (W1 accepted) integer-arithmetic-not-sancioned note; CU-142/CU-145 (W4 siblings) same structure and the AddSignature spelled-alone-unsound reasoning CU-225 reuses.
10. Wave membership via `waves/W4-selection.md` (lines 55-56, 76-82) and lane/reviewer header convention comparison across CU-088/089/135/142/144/145.

## What I did NOT check

- The controller's "90/90 provenance_ok" claim in SOURCE.md (campaign-internal ledger
  statement; campaign ledgers were neither read nor modified per the hard laws — the
  per-file hashes I could test all verified).
- The unit's other four language artifacts (cabol/pascard/adabasic/cardalog) — out of
  scope for this review.
- Actual module resolution of `VoteDatumV1` against any installed product library — no
  in-tree module set exists at the base commit (verified); it is a product-library
  contract, exactly as LIMITATIONS discloses. This is the same posture as the locked
  fixture's own `VestingDatumV1`.
- Execution/semantic behaviour of the artifact (no runner for the locked surface exists
  at the base commit; A6 accepted-pending-route is the sanctioned posture).
- The translator's self-report (bias control — not in the repo, not requested).

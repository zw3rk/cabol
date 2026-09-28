# Senior review — W4 round 1 — CU-225-hydrozoa × cabol

- **Verdict: ACCEPT** (accepted-pending-route; a6 confirmed)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-28. **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.cabol`
  (861 lines, sha256 `4f98a4a5f17466830a12370a369216b873cfd7b5016311620e465a7244015648` —
  verified by me, matches the ask).
- **Source of record:** `cardano-onchain/src/main/scala/hydrozoa/rulebased/ledger/l1/script/plutus/DisputeResolutionScript.scala`
  at `cardano-hydrozoa/hydrozoa@c75b9d7c0627`, sha256
  `ae9623a377f97c7550b55ce78c12bd1597d6b19edbfbe6dd6c63b19643088878` — verified by me,
  matches the corpus row. Read in full (671 newline-terminated lines).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2; A6 caveat §5). Style authority
  `sections/cabol.md` (CBL-01..CBL-30), locked exemplar
  `test/family/locked_fc01/family_vesting_claim.cabol`, FC00–FC07 canonical set.

## Verdict rationale by rubric class

### 1. Fidelity (blocking) — PASS

I walked every policy-bearing leg of the source against the artifact (source line refs
below are to the pinned Scala file; artifact refs to the `.cabol`).

- Datum presence/deformaty (`DatumIsMissing`, source 59/161-163): artifact 388-411 —
  `IF VOTE-DATUM IS NOT OMITTED` … `WHEN OTHER REJECT "VOTE DATUM NOT RECOGNISED"` /
  `ELSE REJECT "VOTE DATUM SHOULD BE PRESENT"`. Both failure directions preserved.
- Redeemer dispatch (source 30-34, declaration order Vote/Tally/Resolve/Abstain → Constr
  0-3, scalus derived ToData): artifact 391-403, `WHEN CONSTR 0/1/2/3` + `WHEN OTHER`
  reject. Tag order verified against the enum declaration order in the source.
- Vote arm (source 166-376): phase ladder — AwaitingVote peer signature (191) →
  `VALIDATE SIGNATURE OF WS-VOTE-PEER` (466-467); Voted strict-minor ratchet (192-198) →
  `IF WS-SEC-MINOR NOT GREATER THAN WS-PREV-MINOR REJECT` (469-472); Abstain > 0 ratchet
  (199-205) → 474-477. One-box bound (178-186) → censuses at 489-512 (substituted,
  disclosed). Treasury reference + Unresolved + headMp + versionMajor (214-252, 336-339)
  → 526-543 with the int-unwrap-of-field-1 Unresolved spelling. Time upper bound
  (261-265) → `tx-valid-to` probe + `IS GREATER THAN` reject (550-555). Regime disputeId
  (256-257) → inverted keying, `value-spent-of-asset >= 1` (562-571), disclosed.
  Continuing output (343-376) → census == 1 + token/ADA conservation + output datum
  Voted-matching-SEC + key/link (581-649). SEC multisig (267-333) → inexpressible, arm
  closes `REJECT BECAUSE "SEC MULTISIG VERIFICATION NOT EXPRESSIBLE"` (448-449) — CBL-28(b)
  posture; verified not overstated (see check 3 below: `serialise-data` absent from the
  dispatch table, no list walk/length per CBL-25; `count-signatures-in` counts tx
  signatories against fixed operands — cannot express ed25519 over serialiseData(sec) with
  regime-datum keys; `verify-ed25519-signature` exists but none of its three operands is
  obtainable).
- Tally arm (source 378-548): two-input census (405-413) → 675-680; no-other-inputs
  subset (448-456) → 685-690; Unresolved treasury + headMp + regime disputeId + validity
  start (468-505) → 699-725 (`IF WS-TREASURY-DEADLINE IS GREATER THAN WS-VALID-FROM
  REJECT` ≡ accept iff deadline ≤ from). Linked-list contraction (per-input key/link
  438-443, maxVote 633-650, residual-ADA 512-526, output datum 534-548) → inexpressible
  (read-input-datum-field-* reaches only the FIRST input at a hash — verified in the
  helper code, check 4 below); arm closes `REJECT BECAUSE "TALLY CONTRACTION NOT
  EXPRESSIBLE"` (733-734). Continuing/Removed roles run the same prefix (660-668) —
  disclosed, and immaterial since the arm is fail-closed.
- Resolve arm (source 550-584): treasury spent → census == 1 (747-753); Unresolved →
  int unwrap of field 1 (754-756); headMp match → `EQUALS-BYTES` (757-764). The
  Resolved-datum abort claim is exact: `type MembershipProof = ByteString`
  (TreasuryState.scala:76), so Resolved field 1 is bytes and `PUnIData` aborts.
- Abstain arm (source 586-631): one-box (591-601) → 772-789; AwaitingVote-only + peer
  signature (604-610) → 793-801; continuing output ADA preservation + census == 1
  (614-617) → 811-827 (token leg gapped, disclosed — no regime reference/SEC in the arm
  to key the name from); voteStatus Abstain (626-629) → 831-840; key/link (630-631) →
  846-859.
- Divergence directions are disclosed, not silent: the one-tick effective-endpoint
  fail-open on Vote's upper bound and Tally's lower bound (banner 213-219; LIMITATIONS
  bullet 10) matches the compiler's `bound_effective_endpoint` semantics I verified
  (strict lower +1 / strict upper −1 ms; non-finite aborts — the source's Finite-bound
  fail direction). The `== 1` censuses being stronger than the source's equal-value finds,
  the quantity-agnostic dispute-token leg, and the first-at-hash datum reads are all in
  banner + LIMITATIONS with correct weaker/stronger directions. The one-box multi-asset
  nuance (source `onlyNonAdaAsset` implies a single non-ADA class; the artifact's `>= 1`
  accepts a box also carrying foreign tokens) falls inside the disclosed
  "input-asset-name reads do not exist (source 174 onlyNonAdaAsset)" gap — recorded at
  the right capability granularity, not silent.
- Wire shapes in the banner (VoteDatum/VoteStatus/DisputeRedeemer/VoteRedeemer/
  TallyRedeemer/SEC/RuleBasedTreasuryDatum/RuleBasedRegimeDatum declaration orders and
  field positions) all verified against VoteState.scala (53-59, 84-98, 112-117),
  TreasuryState.scala (28-41), RegimeState.scala (21-31) in the pinned corpus checkout.
- Beacon prefix `hex"01349900"` and HRWT prefix `hex"012be4e0"` verified verbatim at
  RuleBasedTreasuryScript.scala:135/:138; both appear in the artifact only as comments,
  exactly as LIMITATIONS uncertainty 4 states.

### 2. Surface legality (blocking) — PASS (A3 by sanction; A7 clean)

Every construct traced to an authority:

- Locked fixture forms (LOCK `test/family/locked_fc01/family_vesting_claim.cabol`):
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` (artifact
  338-339 = LOCK:10-11); FILLER-with-`*>` positional skips (344-364 = LOCK:12-29);
  `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (355-357 = LOCK:20-22);
  `02 SPENDING-INFO USAGE DATA TAG 1` / `SPENDING-REF TAG 0` / `TX-ID PIC X(32) USAGE
  BYTE-STRING` / `TX-INDEX USAGE INTEGER` (373-376 = LOCK:34-37); `USAGE DATA OPTIONAL`
  datum (381; untagged-opaque spelling precedented CU-014:183, CU-017:109, CU-019:100,
  CU-135:218); qualified `VALIDATE SIGNATURE … USING TX-INFO OF SCRIPT-CONTEXT`
  (466-467, 795-796 = LOCK:48-49).
- Canonical FC set: `WHEN CONSTR n (binds)` incl. fixed-width PIC byte binds — FC05:51
  `HL-DIGEST PIC X(32)` bound at FC05:76 — sanctions `WS-OUT-COMMIT PIC X(48)` at
  artifact 616; `WHEN CONSTR n ()` empty binds (CU-005:119/129/133 and broadly);
  nested EVALUATE MATCHING inside a WHEN arm (CU-135 spelling, cf. CU-142:280-287);
  `CALL … USING … RETURNING` (FC05:70, FC06:48; CBL-25/LD-C4 documented spellings).
- Every CALL name used exists in the base-pin dispatch table (verified by name, check 3
  below): count-tx-inputs/outputs-at-script, sum-input/output-value-at-script,
  value-spent-of-asset, read-input/reference-input/output-datum-field-int/bytes/data,
  data-constr-field-int/bytes, tx-valid-from/to. `FUNCTION EQUALS-BYTES` is in the
  grammar catalogue (Formal Grammar Specification.md:210) and in the compiler
  (transform_expr.ml:1150); prior-wave accepted usage CU-040:360-class, CU-007 (pilot).
- Campaign idioms: `x""` ADA operands (CU-011:141-142), `VALUE SPACES` deployment
  placeholders (CU-084:50, CBL-30(3)), arm-ending unconditional REJECT (CU-011:270),
  probe-based deadline comparison with the effective-endpoint caveat (CU-040, W1
  accepted). No cross-language leakage, no `COPY`/imports, no embedded UPLC, no
  invented syntax found (full 861-line read).
- Minting-route hazard (wave-relevant): N/A — the artifact is a spending validator with
  no mint forms and no v3-pragma-plus-mint composition.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical FC shape: four divisions in order (13, 251, 255, 383) closed by
`END CONTRACT CU-225-HYDROZOA.` (861); verb-noun paragraphs (VALIDATE-VOTE,
VALIDATE-TALLY-CHECKS, …) per CBL-20; `WS-` storage per CBL-21; PIC conventions per
CBL-22 (X(28) hashes/policies, X(32) token names, S9(18) COMP-5 ints); word relationals
per CBL-13; every EVALUATE MATCHING carries `WHEN OTHER` (all seven blocks); CBL-07 path
discipline holds (the single `ACCEPT` at 408 is reachable via Resolve and Abstain; Vote
and Tally deliberately fail closed). Reusing the source's own error literals across the
censuses of one policy branch mirrors the source's single
`VoteOnlyOneVoteUtxoIsSpent`/`AbstainOnlyOneVoteUtxoIsSpent` variables — faithful, not a
CBL-07 breach. The probe-based time comparison instead of `VALIDATE TIME-RANGE` follows
the accepted CU-040 precedent (deadline lives in a reference-input datum, not in
LINKAGE) and is disclosed with the one-tick caveat. No citable non-idiomatic-but-legal
construct found.

### 4. Honesty (blocking) — PASS (two non-blocking record-accuracy observations)

Every testable claim in SOURCE.md / LIMITATIONS.md (cabol section) audited: provenance
hashes (re-verified), inexpressibility claims (verified against the dispatch table and
helper code — see checks 3-4), first-input-at-hash semantics (verified in
`read_input_datum_field_lookup`/`read_reference_input_datum_field_lookup`), the
effective-endpoint one-tick directions (verified in `bound_effective_endpoint`), the
Resolved-bytes abort (verified `MembershipProof = ByteString`), the regime-holder
address (verified in RuleBasedRegimeUtxo.scala — "produced by the FallbackTx at the head
multisig (native script) address", `address = config.headMultisigAddress`), beacon
prefixes (verified verbatim), net acceptance relation (Vote/Tally accept nothing — the
code confirms unconditional terminal REJECTs; Resolve/Abstain leg-by-leg directions
match). The four lane uncertainties are candid and each is grounded where checkable.

- **F-1 (minor, non-blocking — record accuracy):** the banner's dispatch-table line
  anchors ("count-tx-inputs-at-script (3616) … data-constr-field-int/bytes (3641-3642)",
  artifact 92-111) match the **current working tree** (`src/cps/transform.ml`: value-
  spent-of-asset 3612, tx-valid-to 3615, count-tx-inputs-at-script 3616,
  data-constr-field-bytes 3642) — at the stated **base pin** the same entries sit at
  3569-3600 (count-tx-inputs-at-script 3573). The named probes all exist at the pin
  (verified), so the expressibility claim itself is true as pinned; only the parenthetical
  anchors drift. Not an overstated-fidelity/missing-limitation/fake-data case; correction
  if the file is ever touched: re-anchor to 3569-3600 or drop "at the base pin" from the
  anchor clause.
- **F-2 (trivial, non-blocking):** banner "source 26-672" — `wc -l` counts 671
  newline-terminated lines (trailing-newline artifact). Cosmetic.

### 5. License/provenance (blocking) — PASS

Header block (artifact 1-12) carries every A1 field, all verified correct: unit id
CU-225-hydrozoa, corpus row CC-0225, repo `cardano-hydrozoa/hydrozoa`, pin
`c75b9d7c06272020edd5bc61e95e7de64da0456d`, path, source sha256 (re-hashed, match),
license Apache-2.0 (permissive — no GPL/AGPL hygiene issue), purpose spending (the source
validator's only purpose — `override inline def spend`, source 151), base commit
`2c2700dcc…`, date 2026-09-28, lane `w4-cu-0225-cabol` (matches the campaign
`wN-cu-NNNN-cabol` convention — verified against CU-040 (w1), CU-011/135 (w2),
CU-050/092/203 (w3), CU-142/150 (w4)). `reviewer: queued (a senior review is pending…)`
is the correct token for a first-round artifact per CBL-30(1). SOURCE.md fields match the
same facts; its "Provenance verified by lane: yes" is true (hash matches).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced the gate:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.cabol   (from /Users/angerman/Projects/zw3rk/cabol)
examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.cabol:338:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.cabol:338:36: Syntax error
 … 338 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.   (caret at col 36)
Error: Unknown keyword '0'
EXIT=1
```

First diagnostic line matches VERIFICATION.md verbatim; the failure is the locked-surface
`TAG 0` rejection mode (same mode as the LOCK exemplar's documented
`Error: Unknown keyword '0'` at its 10:36) — evidence, not a defect, per the A6 caveat.
Nothing beyond line 338 was parsed by the route; legality past that point was judged by
authority comparison (class 2 above), which is the rubric's instruction.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is
authority-sanctioned (locked fixture, FC canonical set, grammar catalogue, base-pin
dispatch table, accepted campaign precedents — itemized in class 2); (b) the parse
failure is reproduced by me and logged in VERIFICATION.md. Verdict is therefore
**ACCEPT, recorded accepted-pending-route**.

## Checks run (all executed during this review)

1. `shasum -a 256` on the artifact and the pinned source → both match the ask's expected
   hashes (output above in the header).
2. `_build/install/default/bin/cabol parse <artifact>` from the repo root → exit 1,
   diagnostic 338:36 (full output above) — reproduces VERIFICATION.md exactly.
3. `git show 2c2700dcc…:src/cps/transform.ml` → grepped every CALL name used by the
   artifact: all present in the dispatch table (entries at 3569-3600); dumped the full
   table; confirmed `serialise-data` ABSENT, no reference-script probe, no
   reference/spent-input per-UTxO value scan, no list-length intrinsic — the
   inexpressibility claims are accurate. Also read `count-signatures-in`
   (transform.ml:3029-3078): counts tx signatories among fixed candidate operands —
   cannot express the SEC multisig leg.
4. `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml` → read
   `bound_effective_endpoint` (2128), `valid_from_lookup` (2143), `valid_to_lookup`
   (2164), `value_spent_of_asset_lookup` (2197): strict bounds shift ±1 ms inward,
   non-finite bounds error at runtime; value-spent folds over all inputs tx-wide. Also
   read `read_input_datum_field_lookup` (2421) / `read_reference_input_datum_field_lookup`
   (2681): first-match-at-hash scan, aborts with "no [reference] input found at expected
   script-hash" when absent — the disclosed substitution semantics are exact.
5. Working-tree line check: `grep -n` on current `src/cps/transform.ml` → the banner's
   anchors (3612/3615/3616/3642) match the working tree, not the pin (finding F-1);
   working-tree vs pin file hashes differ for both transform.ml and
   transform_v3_helpers.ml (the helpers range 2144-2214 covers the same content at both).
6. Corpus reads (READ ONLY, never executed): DisputeResolutionScript.scala in full;
   RuleBasedTreasuryScript.scala:125-165 (beacon/regime prefixes, findRegimeReference);
   VoteState.scala:45-120 (datum/SEC shapes); TreasuryState.scala:20-45 + :76
   (MembershipProof = ByteString); RegimeState.scala:15-35 (field order);
   RuleBasedRegimeUtxo.scala (regime UTxO holder = head multisig address).
7. Precedent greps over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol` and
   `examples/family/contracts/FC0*/cabol/ref.cabol` (citations in classes 2-3).
8. Column-layout audit (awk over the artifact): 435 col-7 `*` comment lines, 39 Area A
   lines (col 8), 387 Area B lines, 0 anomalous lines — CBL-02 holds.
9. `wc -l`: source 671, artifact 861.

## What I did NOT check

- No builds: `dune build` / `make` were forbidden by the ask; I used the existing
  `_build/install/default/bin/cabol` binary as-is (it exists, is a symlink to
  `../../../default/src/cabol.exe`, and ran).
- The artifact was never compiled to UPLC or executed; no corpus code was executed.
- The four sibling-language artifacts of this unit (pascard/adabasic/karda/cardalog) and
  their LIMITATIONS sections are outside this review's scope (their VERIFICATION.md rows
  were not re-run).
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) was read or touched; consistency with
  them is the controller's step.
- Parse coverage beyond line 338 is impossible on this route (it rejects at the first
  locked-surface `TAG 0` form); sanction past that point was judged by authority, not by
  the parser — per the rubric's A3/A6 instruction.
- The 48-byte compressed-G1 width for the commitment and Hydrozoa's one-script-set-per-
  head deployment model were not verified beyond the pinned corpus's own sources; both
  are the lane's disclosed fixed-width/deployment uncertainties (LIMITATIONS
  uncertainties 2-3), and I credit them as disclosures, not as proven facts.

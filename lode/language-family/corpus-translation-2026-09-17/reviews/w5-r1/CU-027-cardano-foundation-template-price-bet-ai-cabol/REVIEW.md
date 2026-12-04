# Senior review — CU-027-cardano-foundation-template-price-bet-ai × cabol (W5 r1)

**VERDICT: ACCEPT** (accepted-pending-route recording: a6_confirmed = true and the
pre-lock route rejects the locked forms, reproduced and logged below)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-29.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W5 review round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.cabol`
  (425 lines, sha256 `c6e49796686eb2d2eca0e87124b3dd56fa7c2a6a86686a310175759fe80b6dcb`,
  re-verified this session).
- Source of record: `pricebet/onchain/aiken/validators/bet.ak` at
  cardano-foundation/cardano-templates `cbc86fc5d5a2`, sha256
  `f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3` — re-verified
  this session. Read in full (20 lines). The validator is a thin spend entry point
  (`bet.ak:15` `expect Some(datum)`, `bet.ak:16` delegates to `validate_bet`); the
  policy lives in `lib/price_bet.ak` (167 lines, read in full) and
  `lib/oracle_datum.ak` (196 lines, read in full) at the same pinned commit. The
  artifact banner states this subject choice openly (artifact lines 18-22), which is
  the correct subject: bet.ak alone carries no policy beyond the datum-required leg.

## Rubric class scoring

### 1. Fidelity (blocking) — PASS

Every policy-bearing leg of the source maps to the artifact or is recorded in
LIMITATIONS.md. Per-leg trace (source `price_bet.ak` line numbers; artifact line
numbers from the 425-line read):

- Missing spending datum → `bet.ak:15` → artifact 234/422-424
  (`IF BET-DATUM IS NOT OMITTED ... ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"`).
- **JOIN** (price_bet.ak:53-84; artifact 236-326):
  - player None (:54) → `data-constr-tag(PLAYER OF BET-DATUM) == 1` (artifact
    240-245; Aiken `None` = Constr 1 — banner lines 46-48 document the encoding).
  - own input (:56) → `count-tx-inputs-at-script == 1` (249-253) — recorded
    strengthening (banner 86-92; LIMITATIONS line 12).
  - exactly one continuing output (:58-61) → `count-tx-outputs-at-script == 1`
    (254-259).
  - inline datum + decode (:63-64) → the `read-output-datum-field-*` probes fail
    closed on a missing output / missing inline datum (transform.ml:3273-3278 doc);
    banner 261-264 states this.
  - is_some(new player) (:67) → tag == 0 on the new-player field (265-271).
  - joining signer is the new player (:70) → `VALIDATE SIGNATURE OF WS-PLAYER`
    (276), bytes extracted from Some's field 0 (272-273).
  - owner/oracle_vkh/target_rate/deadline/bet_amount unchanged (:71-75) →
    field-bytes 0 == OWNER (278-283), field-bytes 2 == ORACLE-VKH (284-289),
    field-int 3 == TARGET-RATE (292-297), field-int 4 == DEADLINE (298-303),
    field-int 5 == BET-AMOUNT (304-309).
  - pot ≥ 2 × bet_amount (:76) → `sum-output-value-at-script >= BET-AMOUNT * 2`
    (313-319); the ==1 output census makes the sum the single continuing output's
    lovelace (banner 310-312).
  - Finite(tx_upper) → tx_upper <= deadline (:79-82) → `tx-valid-to <= DEADLINE`
    (322-326) with the disclosed time mapping (banner 103-121): verified against
    the implementation — `bound_effective_endpoint`
    (src/cps/transform_v3_helpers.ml:2129-2142) closure-normalizes (strict upper
    → t−1, closed → t), and transform.ml:2733-2737 documents that an infinite
    bound errors at runtime (= script failure = the source's `_ -> False` reject).
    One-tick-weaker only on open upper bounds, exactly as disclosed.
- **WIN** (price_bet.ak:91-138; artifact 327-391):
  - Some(player) + signer (:92-94) → tag == 0 + field-bytes 0 + `VALIDATE
    SIGNATURE OF WS-PLAYER` (330-339).
  - oracle reference input by Script credential == oracle_vkh with inline datum
    (:96-110) → `read-reference-input-datum-field-data(ORACLE-VKH, 0)` (351-353);
    implementation verified: scans `txInfo.reference_inputs` for the first
    ScriptCredential (tag 1) hash match, requires inline datum (tag 2), errors
    closed otherwise (transform_v3_helpers.ml:2595-2709) — matching the banner
    claim (artifact 341-350).
  - GenericData variant (oracle_datum.ak:10-17, 32-41) → tag == 2 (354-358);
    price map reached via `data-constr-field-data` field 0 (359-360).
  - current_price >= target_rate (:130) and is_oracle_valid at tx upper
    (:124-127 via oracle_datum.ak:78-80) → **inexpressible**: verified myself —
    the shipped CALL dispatch table (src/cps/transform.ml:3555-3658) contains no
    map-entry read; the data-constr family unwraps Constr fields only. Recorded
    (banner 65-79; LIMITATIONS lines 9-10); WIN fails closed after the
    expressible legs (390-391, rung b, CU-117 precedent — I checked CU-117's
    accepted shape: expressible legs then `REJECT BECAUSE "...CANNOT BE
    VERIFIED"` at its lines 136-142).
  - own input + total pot (:114-115) → census == 1 (366-370) + `sum-input-value-
    at-script` (371-373).
  - payout to from_verification_key(player) ≥ lovelace(pot) (:119-122) →
    `value-paid-to-pubkey(player,"","") >= WS-IN-LOVELACE` (374-379) — recorded
    aggregate/credential-coarsening proxy (banner 93-101; LIMITATIONS line 13).
  - deadline fence (:133-136) → `tx-valid-to` (380-384), same disclosed mapping.
- **TIMEOUT** (price_bet.ak:143-165; artifact 392-417):
  - Finite(tx_lower) → tx_lower > deadline (:144-148) → `VALIDATE TIME-RANGE ...
    IS AFTER DEADLINE` (398-399); verified `ValidateTimeAfter` accepts iff
    deadline < effective (closure-normalized) start (transform_validate.ml:48-57)
    — exact on closed and non-finite arms, one tick weaker on open lower bounds,
    exactly as disclosed (banner 106-121).
  - owner signs (:150) → `VALIDATE SIGNATURE OF OWNER ... USING TX-INFO` (400-401).
  - payout to owner ≥ pot (:152-158) → census + sum + proxy (404-417), recorded.
- Unknown redeemers → `WHEN OTHER REJECT` (418-419): the source's `when redeemer
  is` covers exactly the three constructors, so an off-enum tag fails decode
  before the source validator runs — rejection in both. Banner 134-137 states this.
- Purpose (A9): source declares `spend` only (bet.ak:9); artifact is the spending
  side on the locked TAG 1 linkage with the purpose stated in the banner
  (`* purpose: spending`, artifact line 8) and no SCRIPT-PURPOSE — the CBL-04
  locked-linkage rule. Purpose not swapped.

No silent simplification found: every deviation I could construct from the
source is one of the five recorded families (map-entry reads, own-hash
placeholder, own-input census, payout proxy, bound-closure mapping).

### 2. Surface legality (blocking) — PASS

- Locked LINKAGE mirrors the byte-locked exemplar
  `test/family/locked_fc01/family_vesting_claim.cabol` convention-for-convention:
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (artifact 185 = LOCK:10), 16 positional
  TxInfo slots with `FILLER USAGE DATA. *>` comments in Plutus V3 order
  (186-204 = LOCK:12-29), `TIME-RANGE USAGE POSIX-TIME-RANGE` (194 = LOCK:19),
  `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (195-197 =
  LOCK:20-22), `SPENDING-INFO USAGE DATA TAG 1` + `SPENDING-REF` + `TX-ID PIC
  X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` (211-214 = LOCK:34-37),
  `BET-DATUM USAGE DATA TAG 0 OPTIONAL` (218 = LOCK:40), typed datum fields
  including `USAGE POSIX-TIME` (219-225 = LOCK:41-43). Blank-line placement
  (183/205/209/215/226) matches LOCK's own blank lines (LOCK:8,30,32,38).
- `EVALUATE MATCHING REDEEMER / WHEN CONSTR n () / WHEN OTHER` — FC05 canonical
  (ref.cabol `EVALUATE MATCHING VAULT-DATUM`) and accepted CU-007 (its lines
  199-200); `WHEN CONSTR 0 ()` empty-binds precedented at CU-007:200.
- All 13 CALL spellings used are rows in the shipped dispatch table
  (transform.ml:3555-3658): count-tx-inputs/outputs-at-script (3616/3618),
  sum-input/output-value-at-script (3617/3625), value-paid-to-pubkey (3613),
  tx-valid-to (3615), read-output-datum-field-{data,bytes,int} (3628/3627/3626),
  read-reference-input-datum-field-data (3631), data-constr-tag/-field-bytes/
  -field-data (3640/3642/3643).
- `FUNCTION EQUALS-BYTES` is in the GRAMMAR §6 catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210`) and in accepted CU-007/
  CU-008/CU-013/CU-023/CU-040/CU-050/CU-056/CU-106.
- Word relationals `IS NOT EQUAL TO / IS LESS THAN / IS GREATER THAN` (CBL-13);
  `COMPUTE` (CU-007:271); `PIC X(28) VALUE SPACES` disclosed placeholder
  (CBL-30(3), CU-084 spelling, CU-007:123); `PIC X(1) VALUE x""` (CU-007:127-128);
  `USAGE DATA` WORKING-STORAGE items precedented across accepted CU-013/016/020/
  024/028/040/050/051; guard-early/ACCEPT-last inside IF (CBL-07; LOCK:47-55).
- No invented syntax, no cross-language leakage: grep for `==|&&|\|\||->|::|fn|let
  |import` hits only inside col-7 banner comments describing the source; 0 tab
  characters; Area A/B column discipline verified mechanically (20 col-8 lines,
  sentences at col 12+). No minting FC04 forms and no v3-pragma composition issue
  (spending artifact; grep clean).
- Route behavior is not the legality test: the parse rejection (below) is on the
  sanctioned `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the same locked form
  whose pre-lock rejection the style guide's A6 caveat documents for LOCK itself
  (`Unknown keyword '0'`). Evidence, not a defect.

### 3. Idiomaticity (quality) — PASS (two minor notes, non-blocking)

Reads like LOCK/CU-007/FC05: verb-shaped paragraph `VALIDATE-BET` (CBL-20),
CONTRACT-ID derived from the unit id (CBL-20), WS- scratch groups (CBL-21), PIC
conventions (CBL-22), numbered policy comments (CBL-23), long-form datum banner
(FC05 style, CBL-03), distinct REJECT reasons per failure (CBL-07; the shared
"OWN INPUT NOT FOUND" across arms is the same-failure-same-message convention
accepted in CU-024, which repeats "UNLUCKY" and "LENGTH MISMATCH").

Notes (no rewrite demanded):
1. `WS-PRICE-MAP` (artifact 173) is bound at 359-360 and never consumed — a dead
   bind that exists to demonstrate the walk reaches the unreadable map; the
   banner (74-77) says exactly this. Acceptable as documented gap-boundary
   evidence; a purist would drop the bind.
2. Banner line 6 runs to 87 columns (the sha256 provenance line) — identical
   shape to accepted CU-007's line 6; campaign-consistent, comment-only.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited:
- Source sha256 `f51c8a73…` — re-verified (`shasum -a 256` matches).
- Artifact sha256 `c6e4979…` and "425 lines" (LIMITATIONS line 16) — re-verified
  (`wc -l` = 425).
- "No map-entry probe exists" (LIMITATIONS line 9) — verified against the full
  dispatch table transform.ml:3555-3658.
- Closure-normalized `tx-valid-to` / strict `IS AFTER` on effective bounds
  (banner 103-121, LIMITATIONS line 18 uncertainty (1)/(2)) — verified in
  transform_v3_helpers.ml:2129-2142 and transform_validate.ml:41-58.
- Reference-input probe "first script credential matching … requires an inline
  datum, failing closed" (banner 341-350) — verified in
  transform_v3_helpers.ml:2595-2709.
- Parse diagnostic and exit (VERIFICATION.md) — reproduced byte-identically
  (below). Mechanical state `parse-rejected-route-prelock` correct.
- LIMITATIONS records all five deviation families with source line cites and the
  CBL-28 net-acceptance sentences; nothing I could test is overstated; no fake
  verification data found.

Two documentation imprecisions, disclosed and non-blocking (recorded here so the
controller can reconcile wording if it ever matters; no revise round demanded):
1. Banner 123-127 / LIMITATIONS line 15 say JOIN is "exact on twelve of its
   thirteen source legs" and then, in the same sentence, disclose two deviating
   legs (own-input census stronger; deadline fence weaker by one tick on open
   upper bounds) — under the natural 13-leg enumeration the tally is eleven
   exact + one stronger + one weaker-in-a-corner. The deviations themselves and
   their directions are fully and correctly disclosed; only the count is off by
   one.
2. Banner 132-134 / LIMITATIONS line 15 say TIMEOUT is "weaker … on the payout
   proxy and the open-lower corner and otherwise neither weaker nor stronger",
   omitting that the own-input census strengthening (recorded in the same banner
   at lines 86-92 citing price_bet.ak:56,114,152 — 152 is the TIMEOUT arm — and
   in LIMITATIONS line 12) also applies to TIMEOUT, which is therefore also
   stronger on the multi-own-input corner. The limitation is recorded elsewhere
   in the same documents; only the per-arm summary sentence is incomplete.

### 5. License/provenance (blocking) — PASS

Artifact header (lines 1-12) carries every A1 field: unit-id, corpus-row CC-0027,
source-repo, source-commit, source-path, source-sha256, license MIT, purpose
spending, base-commit 2c2700dcc…, date 2026-09-29, lane w5-cu-027-cabol.
Reviewer token reads `queued (a senior review is pending)` — correct for a first
review round (this W5 r1; the queued-plus-reviewer-id form is for artifacts
already through an earlier round). SOURCE.md fields all match reality (verified).
MIT license, no GPL/AGPL hygiene issue (A8). Purpose preserved (A9).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records command (`dune exec cabol -- parse`, executed via
`_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. I reproduced it myself:

```
$ _build/install/default/bin/cabol parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.cabol
error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.cabol:185:36
…  185 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

First diagnostic line matches VERIFICATION.md's record exactly; exit code
matches; the failure is on the sanctioned locked-surface TAG line (A6 evidence).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: LOCK (CBL-09/12/17/18 with quoted lines), FC00-FC07
canonical set (FC05 dispatch, FC03 relationals/COMPUTE conventions), the style
guide's pinned mappings (CBL-27 IS AFTER strict-on-effective), the GRAMMAR §6
catalogue (EQUALS-BYTES), the shipped CALL dispatch table (all 13 spellings),
and accepted same-language precedents (CU-007 full-shape, CU-117 rung-b,
CU-084/CBL-30(3) placeholder, CU-024 literal repeats). (b) The parse failure is
reproduced by me and logged in VERIFICATION.md. The artifact may be recorded
accepted-pending-route.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on bet.ak and the artifact — both match the ask's pins.
2. Full reads: bet.ak (20 lines), lib/price_bet.ak (167), lib/oracle_datum.ak
   (196), the artifact (425), LOCK exemplar (56), CU-007 cabol (353), rubric,
   style guide sections/cabol.md, SOURCE.md/LIMITATIONS.md/VERIFICATION.md.
3. Dispatch-table audit: read transform.ml:3555-3658 (all 13 CALLs present; no
   map-entry read anywhere in the table).
4. Semantics audits: transform_v3_helpers.ml:2129-2142 + transform_validate.ml:
   40-98 (bound closure normalization; IS AFTER/IS BEFORE effective-bound
   semantics), transform.ml:2733-2756 (tx-valid-to/tx-valid-from; infinite bound
   errors at runtime), transform_v3_helpers.ml:2595-2709 (reference-input oracle
   probe), transform.ml:3273-3297 (read-output-datum-field fail-closed doc).
5. Parse gate reproduction (exact command above): exit 1, diagnostic captured.
6. Hygiene scans: tabs (0), Area A/B columns (20 col-8 lines; sentences col 12+),
   C-family/Aiken token leakage (comment-only hits), line lengths (one 87-char
   banner line, same as CU-007), CALL inventory grep, SCRIPT-PURPOSE/minting-form
   greps (absent as code), REJECT-literal census vs CU-005/CU-024/CU-050,
   USAGE DATA-in-WS precedent census across accepted artifacts, `wc -l` = 425.

## What I did NOT check

- The other four CU-027 language artifacts (pascard/adabasic/karda/cardalog) and
  their LIMITATIONS sections — out of scope for this cabol-only review.
- Any dune/make build or route beyond the named parse command (forbidden by the
  ask; the `_build/install/default/bin/cabol` binary was present and used as-is).
- Runtime/UPLC execution semantics of the artifact — no execution of corpus code,
  no compiler invocation beyond the parse gate.
- The CU-084 and CU-040 r2 review dossiers themselves (cited as precedents): I
  verified the spellings they are cited for (VALUE SPACES placeholder, probe
  family) against the accepted CU-007 artifact and the dispatch table, but did
  not open those dossiers.
- waves/W5-selection.md and campaign ledgers — not needed for the per-artifact
  verdict and off-limits to writes.
- Whether the pre-lock route parses the artifact with the locked lines removed —
  not an A6 requirement; the recorded and reproduced rejection on the sanctioned
  locked line is the evidence.

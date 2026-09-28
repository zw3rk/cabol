# REVIEW — CU-051-encoins-core-aiken x cabol (W3 review round 1, campaign plan T-21)

**VERDICT: REVISE** (**a6_confirmed: true**; mechanical state parse-rejected-route-prelock
reproduced and logged; one blocking class-1 fidelity finding with exact corrections —
F-1 — plus one non-blocking consistency note N-1). This is round 1 of the ≤2 revise-round
law (plan L-5); the corrections below go to a fresh revise lane.

Reviewer identity: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction after the
Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2). Review date
2026-09-27; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified
ancestor of HEAD: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true). Reviewer is not
the author lane (`w3-cu-0051-cabol`). No translator self-report was requested,
reconstructed, or consulted (bias control, plan §9); the unit companions were audited as
claims, never credited as proof.

Artifact reviewed (sha256 `2b50eda92c21f10faf7b928b2c719917d33fd3155e0750b9b1931eb8879ef21c`
— re-verified this session with `shasum -a 256`, matches the ask's pin; 238 lines):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.cabol`

Source of record read IN FULL and hash-verified this session (184 lines; sha256
`a342c040c6fe86a55ee0c8a48325233e420eb8a2bff7e4908868b88ac12e7feb` — matches the ask's
expected pin exactly):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/encryptedcoins/encoins-core-aiken/76f05275cf4b/validators/encoins.ak`

Authorities used: rubric (`REVIEW-RUBRIC.md`, sha256 `cf881b7a…`), style guide
(`sections/cabol.md`, sha256 `27ff76ce…`), LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`,
sha256 `e04afa5e…` — matches style-guide pin), Phase 8 authority
(`PHASE8-DESIGN-ACTIONS.html`, sha256 `454ed2ab…f9bf4` — matches pin), GRAMMAR
(`docs/CABOL - Formal Grammar Specification.md`), FC04/FC05 canonical examples, and the
accepted precedent set CU-201 (pilot r2 ACCEPT), CU-001 / CU-086 (W1 r1 ACCEPT) —
verdicts confirmed read-only from `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`.

---

## 1. Verdict summary

| Class | Result | Finding |
|---|---|---|
| 1 Fidelity (blocking) | **FAIL** | **F-1** — cond1 (`:88`) gapped on a false expressibility premise; the FUNCTION route ships the spelling |
| 2 Surface legality (blocking) | PASS | all forms sanctioned (enumerated §4); parse rejection is A6 evidence, not a defect |
| 3 Idiomaticity (quality) | PASS | reads like FC04-shell + accepted CU-201 census; N-1 note rides on F-1 |
| 4 Honesty (blocking) | PASS | every companion claim I tested held; the F-1 tension is candidly disclosed in LIMITATIONS, so it is a judgment defect, not dishonesty |
| 5 License/provenance (blocking) | PASS | header complete; `queued`-plus-parenthetical is a controller-normalize nit (N-2, non-blocking) |
| 6 Parse evidence (blocking) | PASS | VERIFICATION.md record reproduced exactly (exit 1, `155:36`, `Unknown keyword '0'`) |

A6 determination: **true** — every locked-surface form the artifact uses is
authority-sanctioned (§4) AND the parse failure is reproduced and logged (§3, check 1).

---

## 2. Fidelity audit (class 1, A2/A9)

Source read in full; every banner line-citation checked and exact: validator
`encoinsPolicyCheck` `:65-166`; `hashRedeemer` `:40-43`; params type `:21-22`; redeemer
type `:37-38`; purpose binding `:73` (`expect Mint(encoinsSymb) = context.purpose`);
destructuring `:75`; deposits fold `:79`; constants `:16` (4000000) / `:18` (1000000000);
cond0 `:84-85`; cond1 `:88`; cond2 `:92-100`; in/out scans `:103-124`; cond3 `:127`;
cond4 `:130`; cond5 `:132` with helpers `:45-63`; cond6 `:134-151`; cond7 `:154-161`;
conjunction `:163-164`; companion validator `ledgerValidatorCheck` `:172-184` with its
`has_key(rdmrs, Mint(policyId))` leg `:180-182`.

| Source leg | Disposition | Verdict |
|---|---|---|
| Subject choice: minting policy over spending validator (dual-purpose source) | minting rendered; spending dropped and recorded (banner :42-57; LIMITATIONS:9) | acceptable per ask + CBL-29; recording judged thorough. The dropped validator's single leg (redeemers-map lookup) genuinely has no spelling — no redeemers-map probe exists in the base-pin CALL table (check 8). Minting is the stronger policy (7 conditions vs 1 lookup) — banner claim exact |
| Redeemer shape `(params, input, proofHash, sig)` `:37-38,:75` | deep-typed `REDEEMER USAGE DATA TAG 0` with children (artifact :183-193); Aiken tuple→Constr 0 encoding disclosed | faithful; malformed redeemer rejects at the boundary (LD-C3), matching the source decode failure |
| cond0 `policies(vMint) == [encoinsSymb]` leg `:85` | census: exactly one entry, foreign count 0, empty mint rejects (artifact :211-225) | exact restatement; CU-201:100-117 accepted idiom verbatim; "empty mint also rejects" matches `policies([]) ≠ [encoinsSymb]` |
| cond0 `actual == inputs` leg `:85` | gapped (banner :88-93; LIMITATIONS:10) | gap verified true: no inner-map enumeration (MAP-OF binds top-level pairs only; no list-length/structural-equality spelling; `value-of-mint-asset` needs a name operand) — check 8; CU-023/CU-040/CU-201 accepted gap class |
| **cond1 `:88`** | **gapped (banner :94-103; LIMITATIONS:11)** | **F-1 — gap rests on a false premise; see below** |
| cond2 `:92-100` | gapped (banner :104-108; LIMITATIONS:12) | gap verified true: reference-input *datum* probes exist but no reference-input value probe, no whole-Address equality, no Value negate/merge (check 8) |
| cond3/cond4 `:127,:130` | gapped (banner :109-115; LIMITATIONS:13) | gap verified true: no value merge/construction/equality spelling; `sum-*-at-address` probes cannot rebuild `merge(vOut, val, valDeposits, vMint)` (multiplication `v*1000000`, per-token deposits fold — no value arithmetic) |
| cond5 `:132,:45-63` | gapped (banner :116-120; LIMITATIONS:14) | gap verified true: no asset-count probe, no exact-lovelace probe (`*-with-lovelace-at-least` is threshold-only; check 8); ladder description checked against helpers — head ≤2 assets ∧ ≥10^9; tail ==2 assets ∧ ==4·10^6 — exact |
| cond6 `:134-151` | gapped (banner :121-125; LIMITATIONS:15) | gap verified true: needs Value construction from redeemer ints (from_lovelace) — unshippable; description faithful incl. the `lovelace >= 0` first disjunct |
| cond7 `:154-161` | gapped (banner :126-129; LIMITATIONS:16) | gap verified true: per-asset enumeration is the cond0 gap class (inner map not iterable; no abs in the FUNCTION catalogue) |
| Parameters `par = (beacon, verifierPKH)` `:21-22` | not declared (banner :59-66; LIMITATIONS:17) | CBL-30(3) judgment — correct for the beacon (its only consumers, cond2, are true gaps); **incorrect for verifierPKH once F-1 is applied** (see F-1 correction (c)) |
| Net acceptance relation | "accepts nothing — strictly stronger… reject-all, CU-001 shape" (banner :131-139; LIMITATIONS:19) | verified: the procedure has no ACCEPT path; every path ends in a distinct REJECT literal; CU-001 (W1 ACCEPT) is the accepted reject-all shape (`CU-001…cabol:120` terminal REJECT, no ACCEPT); reject-all is CBL-28(b)-sanctioned given the unexpressible verifier-authorisation legs |

### F-1 (class 1 fidelity / A2; blocking) — cond1 gapped on a false capability premise; restate it

**Evidence.** Banner :94-103 and LIMITATIONS:11 record cond1
(`verify_ed25519_signature(verifierPKH, hashRedeemer(red), sig)`, `:88` — the policy's
central verifier-authorisation leg, since `hashRedeemer` `:40-43` is
`sha2_256(serialise_data((params, input, proofHash)))`) as "Not restated" on the premise
"The serialise-data leg has no shipped CALL spelling (GRAMMAR section 6 lists
SERIALISE-DATA; the base-pin dispatch table has no serialise-data entry — the CU-020
adjudication)". The CALL-table half of that sentence is true (check 8: no `serialise`
entry in `transform.ml`'s CALL dispatch). The premise as an expressibility claim is
false — the **FUNCTION** route ships the entire leg at the base pin:

1. `git show 2c2700dcc…:src/cps/transform_expr.ml | grep …` →
   `:1061-1070` `"SERIALISE-DATA" | "SERIALISE_DATA" | …` → `PSerialiseData` (one data
   arg); `:852-855` `"VERIFY-ED25519" | … | "VERIFY-ED25519-SIGNATURE"` →
   `PVerifyEd25519Signature` (ternary); `:840-842` `"SHA-256" | "SHA2-256" | …` →
   `PSha256`; `:986` LIST-DATA (`build_data_list` → `PListData`); `:992-1008`
   CONSTR-DATA (tag + fields-list → `PConstrData`).
2. GRAMMAR catalogues all of them as `<function-name>`s
   (`docs/CABOL - Formal Grammar Specification.md:203-216`, incl. `SERIALISE-DATA`,
   `VERIFY-ED25519-SIGNATURE`, `CONSTR-DATA`, `LIST-DATA`).
3. FUNCTION syntax is canonical-form: FC05:78 `MOVE FUNCTION SHA-256(PREIMAGE) TO
   WS-DIGEST`; nested composition is exercised by the shipped base-pin fixture
   `test/contracts/bank_11_cheques_unbound_key_defect.cabol:71-75`
   (`FUNCTION VERIFY-ED25519-SIGNATURE(CHEQUE-KEY…, FUNCTION SERIALISE-DATA(…),
   CHEQUE-SIGNATURE…) IS TRUE`) and `:129-131` (MOVE FUNCTION chain).
4. Accepted W1 precedent spells exactly this pattern: CU-086 cabol (review-log
   `w1-r1-CU-086-parameter-validation-cabol` → ACCEPT) used
   `MOVE FUNCTION SERIALISE-DATA(WS-PARAM) TO WS-PARAM-CBOR` + hash + compare + a
   CBL-30(3) `PIC X(28) VALUE SPACES` parameter placeholder, and its senior review
   explicitly ruled the FUNCTION SERIALISE-DATA chain **sanctioned** (dossier
   `reviews/w1-r1/CU-086-parameter-validation-cabol/REVIEW.md`, ruling R-2).
5. The style guide's own CBL-17 acknowledges `FUNCTION VERIFY-ED25519-SIGNATURE(…)` as
   the builtin "for raw payload signatures" — cond1's exact use case (the artifact
   correctly declines the VALIDATE-SIGNATURE semantic swap; the raw-payload builtin is
   the sanctioned spelling it then leaves unused).
6. The artifact's own stated basis contradicts the gap: banner :68-71 "every source leg
   with a spelling is translated (CBL-28(a))" — cond1 has a spelling.

The "CU-020 adjudication" the banner cites is a same-wave round-1 sibling, not an
accepted precedent (no review-log row for CU-020 cabol at review time), and CU-020's own
parallel W3-r1 review (Kimi K3, 2026-09-27) falsified the identical premise as its
blocking F-1 (REVISE) — `reviews/w3-r1/CU-020-cardano-foundation-template-factory-scal-cabol/REVIEW.md`.

**Why REVISE and not REJECT.** The lane found and candidly disclosed the contrary
evidence itself, with accurate file:line cites, in the LIMITATIONS cabol uncertainty
paragraph ("I verified the FUNCTION route does catalogue SERIALISE-DATA/
VERIFY-ED25519-SIGNATURE (transform_expr.ml 1061/852, fixture bank_11) … so a reviewer
could re-judge cond1 expressible with a deployment placeholder for verifierPKH — net
acceptance would be unchanged (reject-all either way)"). I verified each of those cites
(checks 6-7): all accurate. Nothing was concealed, no verification data fabricated, no
fidelity overstated (the net-relation sentence is correct). This is a repairable
authorship-judgment defect under CBL-26 (record a gap only when the policy *cannot* be
expressed) and CBL-28(a).

**Exact corrections for the revise lane.**

(a) *Spell cond1* in `VALIDATE-ENCOINS-MINT` after the census block, CU-086 chain idiom,
bank_11 nesting form — e.g. WORKING-STORAGE additions
`01 WS-VERIFIER-KEY. 05 WS-VERIFIER-PKH PIC X(32) VALUE SPACES.` (ed25519 public keys
are 32 bytes; CBL-22) plus scratch `WS-TRIPLE`, `WS-CBOR`, `WS-DIGEST`, `WS-SIG-OK`;
procedure:

```
           MOVE FUNCTION CONSTR-DATA(0, FUNCTION LIST-DATA(
              TX-PARAMS, ENCOINS-INPUT, PROOF-HASH)) TO WS-TRIPLE.
           MOVE FUNCTION SERIALISE-DATA(WS-TRIPLE) TO WS-CBOR.
           MOVE FUNCTION SHA2-256(WS-CBOR) TO WS-DIGEST.
           MOVE FUNCTION VERIFY-ED25519-SIGNATURE(
              WS-VERIFIER-PKH, WS-DIGEST, PROOF-SIG) TO WS-SIG-OK.
           IF WS-SIG-OK IS NOT EQUAL TO 1
              REJECT BECAUSE "VERIFIER SIGNATURE CHECK FAILED"
           END-IF.
```

Byte-exactness ground: Aiken `serialise_data` of the 3-tuple
`(params, input, proofHash)` is the serialisation of `Constr 0 [params, input,
proofHash]` — the same tuple→Constr 0 encoding the artifact already declares and
discloses for the 4-tuple redeemer (banner :176-183), so the rebuilt triple serialises
identically to the source's `hashRedeemer` payload (`:42`).

(b) *Update the records*: withdraw the banner :94-103 gap entry and LIMITATIONS:11 (or
re-scope it to the genuinely unshippable remainder, if any), and re-scope the
net-relation sentence — with the SPACES-unresolved key the verification fails, so the
entry remains reject-all (strictly stronger), unchanged in net acceptance; state that.

(c) *Declare the verifier-key parameter* per CBL-30(3): with cond1 spelled,
verifierPKH now has a consumer, so the banner :59-66 justification ("their only
consumers … are themselves recorded gaps", CU-048 precedent) falls for verifierPKH —
take the CU-086-accepted `VALUE SPACES` disclosed-placeholder route (do not fabricate a
key literal). The beacon `Value` parameter remains a legitimate gap-only omission (its
consumers, cond2's reference-input value containment, are true gaps — check 8).

(d) Keep everything else as reviewed: the census, boundary shape, subject choice, and
remaining gap entries all verified exact (§2 table).

### N-1 (class 3 consistency; non-blocking, fold into F-1's revise lane)

Banner :99 cites "the CU-020 adjudication" as authority for a capability claim. Cite
accepted precedent instead (CU-086 W1 ACCEPT, review ruling R-2) — after correction (a)
the citation disappears anyway. A W3 artifact should not rest a gap claim on a
same-wave, not-yet-reviewed sibling.

---

## 3. Parse evidence (class 6, A5/A6) — PASS, reproduced

- Recorded (VERIFICATION.md cabol section): command `dune exec cabol -- parse
  <artifact>` via `_build/install/default/bin/cabol`, exit `1`, mechanical state
  `parse-rejected-route-prelock`, first diagnostic
  `…/CU-051-encoins-core-aiken.cabol:155:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-0`.
- Reproduced this session (check 1):
  `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.cabol`
  → **exit 1**, diagnostic at `155:36`, careted on `01 SCRIPT-CONTEXT       USAGE DATA
  TAG 0.`, `Error: Unknown keyword '0'` — the identical pre-lock rejection of the
  locked `TAG 0` form the style guide documents for LOCK (`10:36`, same column) and the
  identical location to VERIFICATION.md's record. This is A6 evidence, not a defect.

---

## 4. Surface legality (class 2, A3/A7) — PASS; A6 enumeration

Every locked-surface form in the artifact, with its sanction:

| Form (artifact line) | Sanction |
|---|---|
| `USAGE DATA TAG 0/1` groups (:155-156, :183-200) | LOCK:10-11, :34-35, :40 (tagged positional declaration) |
| positional `FILLER USAGE DATA` + `*>` comments (:157-174) | LOCK:12-29; CBL-09 |
| `USAGE DATA MAP-OF BYTESTRING TO DATA` (:163) | CU-201:71 (pilot r2 ACCEPT); W3 convention CU-020/CU-084/CU-137/CU-203/CU-227 |
| `PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MINT-VALUE` (:211) | CU-201:100 (accepted); AGENTS.md-documented map iteration |
| `CURRENT-POLICY-ID` as comparand (:213) | FC04:60 (canonical figurative constant, docs `CABOL - COBOL for Cardano Smart Contracts.md:340`); CU-201:102 (accepted) |
| `02 MINTING-INFO USAGE DATA TAG 0 / 03 POLICY-SYMBOL` (:199-200) | CU-201:89-90 (accepted); mirror of LOCK's SPENDING-INFO TAG 1 |
| `02 REDEEMER USAGE DATA TAG 0` with typed children (:183-193) | LOCK's tagged nested-group mechanism (SPENDING-INFO → children; VESTING-DATUM → children); first accepted-wave instance disclosed in LIMITATIONS:20 — grep confirms no pilot/W1/W2 artifact precedes it (only same-wave CU-108:120) |
| `USAGE DATA OCCURS DYNAMIC` (:190-191) | CU-201:65 (accepted); LOCK:20-22 OCCURS DYNAMIC clause |
| `USAGE INTEGER` (:187, :189) | LOCK:37 |
| `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (:17) | FC04:5 verbatim (CBL-04) |
| no `SCRIPT-PURPOSE.` on the tagged LINKAGE; purpose in banner (:8) | CBL-04 / LD-C3 locked-surface rule — correctly observed |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:202) | LOCK:45 |
| word relationals `IS LESS THAN / IS GREATER THAN / IS NOT EQUAL TO` (:217, :220, :223) | CBL-13 (FC03:64, FC04:52); CU-201:106 |
| distinct `REJECT BECAUSE "…"` literals, terminal reject-all (:218-236) | CBL-07; CBL-28(b); CU-001:120 accepted shape |
| `ADD 1 TO WS-…`, `PIC 9(2) VALUE 0` counters (:149-151, :212-214) | FC03:25-27, :52-61; CU-201:54-55 |
| fixed columns: `awk` scan — zero tabs; every non-comment line carries the 7-space prefix; comments at col 7 | CBL-02 (check 9) |

No invented syntax, no host-language paths (CBL-12 clean), no imports/embedded UPLC
(CBL-24, A7), one self-contained file, `END CONTRACT CU-051-ENCOINS.` closes (CBL-01).
Cross-check with the ask's W3 note: the cabol cell does not use the pascard minting
forms (`Context.Tx.MintsExactlyOne` etc.); its minting shell is the cabol-canonical
`MINTING-POLICY-OF` + `MINTING-INFO TAG 0` composition (CU-201 accepted, CU-020 twin) —
no v3-pragma/mint-forms grammar-failure composition arises.

---

## 5. Honesty (class 4) — PASS

Every companion claim tested held; none credited as proof:

- All banner/LIMITATIONS source line-cites: exact (§2 table).
- "first-instance deep-typed TAG'd REDEEMER (prior artifacts kept the redeemer
  opaque)" (LIMITATIONS:20): verified by grep — among accepted-wave artifacts only
  opaque `02 REDEEMER USAGE DATA.` forms (CU-201:83, CU-020:185); the sole other TAG'd
  redeemer is same-wave CU-108:120.
- Lane-uncertainty cites (transform_expr.ml 1061/852; bank_11 fixture): all verified
  accurate (checks 6-7) — the lane disclosed the very evidence that falsifies its own
  cond1 gap, which is why F-1 is a fidelity REVISE and not a class-4 REJECT.
- Net-relation sentence ("accepts nothing — strictly stronger… reject-all, CU-001
  shape"): verified true (no ACCEPT path; CU-001 accepted precedent).
- VERIFICATION.md cabol row: reproduced exactly (§3). SOURCE.md provenance fields:
  match the artifact header and my own hash checks; "provenance verified by lane:
  yes" is consistent with the header's correct pins (I verified the pins myself).
- Not tested (recorded as such): SOURCE.md's claims about the four non-cabol sibling
  artifacts and VERIFICATION.md's rows for the other four languages — out of scope for
  this cabol review; their parse rows were not re-run.

## 6. License/provenance (class 5, A1/A8) — PASS

Header banner (:1-12) carries unit id, corpus row CC-0051, repo, pinned commit, source
path, source sha256 (matches my verification), license MIT (matches corpus row; no
GPL/AGPL hygiene issue), base commit `2c2700dcc…` (ancestor of HEAD, verified),
date 2026-09-27, lane `w3-cu-0051-cabol` (matches the W3 sibling convention —
CU-020/CU-108/CU-137/CU-203/CU-227 headers), purpose `minting+spending` (the dominant
dual-purpose convention: 14 of 17 `* purpose:` tokens among corpus cabol artifacts).
Reviewer token: first review round, so `queued` is correct; the parenthetical
`queued (a senior review is pending; you never self-accept)` is shared verbatim by the
W3 siblings and was disclosed by the adabasic lane as controller-normalizable —
**N-2, non-blocking**: normalize to bare `queued` at A12 recording.

---

## 7. Checks run (this session)

1. Parse gate: `_build/install/default/bin/cabol parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.cabol`
   → exit 1, `155:36`, `Error: Unknown keyword '0'` (reproduces VERIFICATION.md; no
   build was run — the installed binary was present and current).
2. `shasum -a 256` on the artifact (`2b50eda9…`, matches ask pin), the corpus source
   (`a342c040…`, matches ask pin), LOCK (`e04afa5e…`, matches style-guide pin), Phase 8
   authority (`454ed2ab…f9bf4`, matches pin).
3. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true.
4. Full read of `validators/encoins.ak` (184 lines) + line-by-line citation audit
   against banner/LIMITATIONS.
5. Grep sweeps over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol`:
   `MAP-OF` inventory; TAG'd-REDEEMER census; `USAGE DATA OCCURS DYNAMIC` precedent;
   `* purpose:` token census; `FUNCTION ` usage inventory.
6. `git show 2c2700dcc…:src/cps/transform_expr.ml` — FUNCTION catalogue verified:
   SERIALISE-DATA :1061-1070, VERIFY-ED25519-SIGNATURE :852-855, SHA-256/SHA2-256
   :840-842, LIST-DATA :986, CONSTR-DATA :992-1008.
7. Base-pin CALL dispatch table (`git show 2c2700dcc…:src/cps/transform.ml` :3514-3592):
   no `serialise` entry (banner's literal claim true); full probe inventory taken —
   value-of-{output,input,mint,spent}-asset, sum/count-at-address/script families,
   lovelace-at-least thresholds, datum-field readers, signature verify; **no** value
   merge/construction, no exact-lovelace or asset-count probe, no address equality, no
   reference-input value probe, no redeemers-map probe, no inner-map iteration.
8. Base-pin fixtures: `test/contracts/bank_11_cheques_unbound_key_defect.cabol` :18-22,
   :71-75, :129-131 (nested FUNCTION VERIFY-ED25519-SIGNATURE/SERIALISE-DATA, MOVE
   FUNCTION chain); `test/contracts/serialise_data_function_test.cabol` (exercises
   FUNCTION SERIALISE-DATA).
9. Fixed-column/tab scan (`awk`) on the artifact → clean (CBL-02).
10. Read-only review-log lookup (`corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`):
    CU-201 pilot r1 REVISE → r2 ACCEPT; CU-001 W1 ACCEPT; CU-086 W1 ACCEPT; no CU-020
    row (same-wave, under parallel review).
11. Read-only context: W1 CU-086 review dossier (ruling R-2 sanctioning MOVE FUNCTION
    SERIALISE-DATA) and the parallel W3-r1 CU-020 cabol review (its F-1 falsifies the
    identical serialise-data premise) — used as context, never as proof for my own
    checks, which were re-run independently.

## 8. Not checked

- No `dune build` / `make` (forbidden by the ask); the parse binary was present and used
  as-is.
- Did not execute or compile the corpus Aiken source (forbidden); the Aiken
  tuple→Constr 0 Data encoding rests on Aiken's documented encoding and the campaign's
  own accepted practice (CU-086), consistent with the lane's disclosure — not
  machine-verified here.
- Did not audit the four sibling-language artifacts of this unit (pascard, adabasic,
  karda, cardalog) beyond the shared SOURCE.md/LIMITATIONS/VERIFICATION.md claims;
  their VERIFICATION.md parse rows were not re-run (out of scope for a cabol review).
- Did not re-verify the upstream license file in the pinned repo (took the corpus row's
  MIT attribution, whose repo/commit/path/sha I did verify).
- The CU-020/CU-108 twin artifacts were read for convention context only; their own
  reviews belong to their reviewers.

---

## 9. Disposition

REVISE, round 1 of ≤2. The revise lane applies F-1's corrections (a)-(d) and N-1;
N-2 is a controller normalize at recording. Everything else stands as reviewed — the
census, the boundary shape, the subject choice, the remaining gap entries, the honesty
of the records, and the A6 posture (all forms sanctioned; route rejection reproduced
and logged). With F-1 applied and nothing new arising, the artifact is
accepted-pending-route eligible (a6_confirmed holds; the pre-lock route rejecting
`TAG 0` at :155:36 is the expected A6 evidence, not a defect).

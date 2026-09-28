# REVIEW — CU-051-encoins-core-aiken x cabol (W3 review round 2, campaign plan T-21/L-5)

**VERDICT: ACCEPT** — accepted-pending-route (**a6_confirmed: true**; every locked-surface
form the artifact uses is authority-sanctioned and the pre-lock route rejection is
reproduced and logged below). Round-1 F-1 and N-1 were applied exactly; the six rubric
classes were re-scored afresh on the current bytes and no new defect arose. FINAL at this
round per L-5.

Reviewer identity: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction after the
Kimi allowance was exhausted (fourth substitution, CLAUDE.md). Review date 2026-09-28;
campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(`git merge-base --is-ancestor 2c2700dcc… HEAD` → true, re-run this session). Reviewer is
not the author lane (`w3-cu-0051-cabol`). No translator or reviser self-report was
requested, reconstructed, or consulted (bias control, plan §9); SOURCE.md and
LIMITATIONS.md were audited as controller-assembled claims, never credited as proof.

Artifact reviewed (sha256 `f3af3a83f59e9af7ad4614fc9d9e6ae777af76fc2e0310e063867fbd852bcebd`
— re-verified this session with `shasum -a 256`, matches the ask's pin; 293 lines):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.cabol`

Source of record read IN FULL and hash-verified this session (184 lines; sha256
`a342c040c6fe86a55ee0c8a48325233e420eb8a2bff7e4908868b88ac12e7feb` — matches the ask's
expected pin exactly):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/encryptedcoins/encoins-core-aiken/76f05275cf4b/validators/encoins.ak`

Round-1 dossier read first (`reviews/w3-r1/CU-051-encoins-core-aiken-cabol/REVIEW.md`,
verdict REVISE, one blocking finding F-1 plus non-blocking N-1/N-2).

---

## 1. Corrections verification (round-1 F-1, N-1)

Verified against `git diff fca30f675… b91113cfa -- <artifact>` (the W3 authoring commit →
the W3 revise-round-1 commit) plus a fresh read of the current bytes.

| Round-1 item | Status |
|---|---|
| F-1(a) spell cond1 (WS additions + FUNCTION chain after the census) | **applied-exactly** — `01 WS-VERIFIER-KEY. / 05 WS-VERIFIER-PKH PIC X(32) VALUE SPACES.` (:173-174); scratch `WS-TRIPLE`, `WS-CBOR`, `WS-DIGEST PIC X(32) VALUE SPACES`, `WS-SIG-OK PIC 9 VALUE 0` (:180-184); procedure chain (:273-281) matches the prescribed text verbatim: `MOVE FUNCTION CONSTR-DATA(0, FUNCTION LIST-DATA(TX-PARAMS, ENCOINS-INPUT, PROOF-HASH)) TO WS-TRIPLE.` → `SERIALISE-DATA` → `SHA2-256` → `MOVE FUNCTION VERIFY-ED25519-SIGNATURE(WS-VERIFIER-PKH, WS-DIGEST, PROOF-SIG) TO WS-SIG-OK.` → `IF WS-SIG-OK IS NOT EQUAL TO 1 REJECT BECAUSE "VERIFIER SIGNATURE CHECK FAILED" END-IF.`, placed immediately after the census block. The prescription left WS-TRIPLE/WS-CBOR untyped; the lane completed them as `USAGE DATA` and disclosed that choice (LIMITATIONS:25) — a completion, not a deviation. |
| F-1(b) withdraw/re-scope the records | **applied-exactly** — the banner cond1 gap entry is replaced by a translated-subset bullet (:91-103); LIMITATIONS:11 now reads "cond1 (88) restated (W3 review round 1, F-1: the earlier CALL-table-only gap record rested on a false expressibility premise and is withdrawn)"; the net-relation sentence is re-scoped in the banner (:144-148) and LIMITATIONS:21 ("with the placeholder key unresolved the signature check fails on every redeemer, so net acceptance is unchanged from the all-gaps reading") — exactly the re-scope F-1(b) prescribed. |
| F-1(c) declare verifierPKH as disclosed placeholder; beacon stays undeclared | **applied-exactly** — banner :59-70 rewritten ("verifierPKH has a rendered consumer — condition 1's signature check — so it takes the disclosed-placeholder route … no key literal is fabricated. The beacon Value parameter stays undeclared"); LIMITATIONS:12 (new placeholder entry) and :19 ("verifierPKH is no longer in this class") updated. `VALUE SPACES`, not a fabricated key. |
| F-1(d) keep everything else as reviewed | **applied-exactly** — the diff touches only the F-1/N-1 regions: the census block, LINKAGE record, subject-choice banner, and all other gap entries are byte-identical; the only collateral edit is the renumbered step-2→step-3 comment ("the verifier signature" removed from the remaining-legs list), which correction (a) necessitates. |
| N-1 (cite accepted precedent, not same-wave CU-020, for the capability claim) | **applied-exactly** — the "CU-020 adjudication" capability citation is gone; the bullet now cites "the CU-086 W1-accepted idiom, its review ruling R-2, in the bank_11 nesting form" (:97-99). I verified both citations: the review log has `w1-r1-CU-086-parameter-validation-cabol → ACCEPT (a6 true)` and the CU-086 dossier's ruling R-2 reads "MOVE FUNCTION SERIALISE-DATA chain is sanctioned" (:250-254). A residual "CU-020 banner" mention at :112 is a trailing reference on the cond0 *gap* class whose primary anchors (CU-023/CU-040/CU-201) are accepted — not a capability claim; no violation. |
| N-2 (reviewer-token normalize) | controller action at recording, not a lane correction — the token still reads `queued (a senior review is pending; you never self-accept)`, which this round's ask states is correct for an unaccepted artifact. |

---

## 2. Six rubric classes, re-scored afresh

| Class | Result |
|---|---|
| 1 Fidelity (blocking) | **PASS** — cond1 now spelled with verified base-pin sanction; every remaining gap's expressibility premise independently re-verified against the full base-pin CALL and FUNCTION inventories; every source line-cite re-checked |
| 2 Surface legality (blocking) | **PASS** — all forms sanctioned (enumerated below); route rejection is A6 evidence, not a defect |
| 3 Idiomaticity (quality) | **PASS** — one non-blocking observation (O-1), no rule-id violation found |
| 4 Honesty (blocking) | **PASS** — every companion claim I tested held; the revision's own records are accurate and candid |
| 5 License/provenance (blocking) | **PASS** — header complete and pin-verified; ledger records the review |
| 6 Parse evidence (blocking) | **PASS** — reproduced exactly this session (exit 1, 188:36) |

### Class 1 — Fidelity

Source read in full; banner/LIMITATIONS line-cites re-checked and exact: validator
`encoinsPolicyCheck` :65-166; `hashRedeemer` :40-43; params :21-22; redeemer :37-38;
purpose binding :73; destructuring :75; deposits fold :79; constants :16/:18; cond0 :84-85;
cond1 :88; cond2 :92-100; in/out scans :103-124; cond3 :127; cond4 :130; cond5 :132 with
helpers :45-63; cond6 :134-151; cond7 :154-161; conjunction :163-164; companion validator
:172-184 with its redeemers-map leg :180-182.

- **Subject choice** (minting rendered, spending dropped and recorded, banner :42-57,
  LIMITATIONS:9): acceptable per the ask's dual-purpose rule; the dropped leg's premise
  re-verified — the base-pin CALL table (`git show 2c2700dcc…:src/cps/transform.ml` :3514-3592,
  full inventory taken) has no redeemers-map probe, nor does the FUNCTION catalogue.
- **cond0 policies leg**: exact census restatement (:244-258), the CU-201-accepted idiom;
  empty mint rejects, matching `policies([]) ≠ [encoinsSymb]`.
- **cond0 actual==inputs**: gapped; premise re-verified — no list-length or structural
  list-equality intrinsic exists in either inventory (FUNCTION catalogue has HEAD-LIST/
  TAIL-LIST/NULL-LIST accessors only; iteration over the unbounded redeemer list would
  need recursion, banned by CBL-25); `MAP-OF` binds top-level map pairs only, so the mint's
  inner token map is not enumerable.
- **cond1 — the round-1 blocking finding, now resolved**: spelled :273-281. Every form in
  the chain independently verified at the base pin: `git show 2c2700dcc…:src/cps/transform_expr.ml`
  → SHA-256/SHA2-256 :840-843 (unary), VERIFY-ED25519/VERIFY-ED25519-SIGNATURE :852-855
  (ternary), LIST-DATA :986-991, CONSTR-DATA :992-1008 (exactly 2 args: tag + a list data
  run through PUnListData — the artifact's `CONSTR-DATA(0, FUNCTION LIST-DATA(...))` is the
  correct shape), SERIALISE-DATA :1061-1070 (unary). GRAMMAR §6 catalogues all five
  (`docs/CABOL - Formal Grammar Specification.md:204-216`). The composition is
  fixture-exercised (`test/contracts/blaster_constr_data_function_theorem_test.cabol:27-33`
  — `MOVE FUNCTION CONSTR-DATA(2, FUNCTION LIST-DATA(...)) TO WS-PAYLOAD` with
  `77 WS-PAYLOAD USAGE DATA`; `test/contracts/bank_11_cheques_unbound_key_defect.cabol:71-75,
  :129-131` — nested VERIFY-ED25519-SIGNATURE(SERIALISE-DATA(...)) and the MOVE FUNCTION
  chain) and precedent-accepted (CU-086 W1 ACCEPT, ruling R-2). The byte-exactness premise
  (Aiken 3-tuple → `Constr 0 [params, input, proofHash]`) is the same encoding the LINKAGE
  already declares for the 4-tuple redeemer and the same premise CU-086 was accepted on;
  not machine-verified here (corpus execution forbidden) and candidly flagged as a lane
  uncertainty (LIMITATIONS:25).
- **cond2-7**: gapped; each premise re-verified against the full base-pin CALL inventory —
  only `read-reference-input-datum-field-*` exist (no reference-input *value* probe, cond2);
  no value merge/construction/equality, no `from_lovelace`, no address equality (cond3/4/6);
  only `*-with-lovelace-at-least` thresholds, no exact-lovelace or per-output asset-count
  probe (cond5); per-asset enumeration is the inner-map gap class (cond7). Integer
  arithmetic does exist in the FUNCTION catalogue (ADD-INTEGER/SUBTRACT-INTEGER/EQ-INTEGER,
  transform_expr.ml:939-960) but none of the gaps is integer-level — all are Value-level,
  Address-level, or enumeration-level. Ladder description (:125-127) re-checked against
  helpers :45-63 — head ≤2 assets ∧ ≥10^9 (:18), tail ==2 assets ∧ ==4·10^6 (:16) — exact,
  including cond6's `lovelace >= 0` first disjunct.
- **Parameters**: verifierPKH declared as the disclosed `VALUE SPACES` placeholder
  (:173-174) now that it has a consumer; beacon left undeclared with a verified-true
  rationale (its only consumers are cond2 gaps). No literal fabricated.
- **Net acceptance**: verified reject-all — `grep -n 'ACCEPT'` over the artifact returns
  only the comment at :289 ("No ACCEPT path exists by policy"); every path ends in a
  distinct REJECT literal. With the placeholder key unresolved the condition-1 check fails
  on every redeemer, so the spelled leg does not loosen the reject-all posture — the
  re-scoped record is accurate.

### Class 2 — Surface legality

Every form, with sanction: `USAGE DATA TAG 0/1` groups (:188-189, :216, :232) — LOCK:10-11,
:34-35; positional `FILLER USAGE DATA` — LOCK:12-29, CBL-09; `USAGE DATA MAP-OF BYTESTRING
TO DATA` (:196) — CU-201 accepted; `PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MINT-VALUE`
(:244) — CU-201 accepted, AGENTS.md-documented; `CURRENT-POLICY-ID` comparand (:246) —
FC04/LOCK figurative constant; `MINTING-INFO TAG 0 / POLICY-SYMBOL` (:232-233) — CU-201
accepted, mirror of LOCK's SPENDING-INFO TAG 1; deep-typed REDEEMER with TAG'd children
(:216-226) — LOCK's tagged nested-group mechanism (SPENDING-INFO → children;
VESTING-DATUM → children), LIMITATIONS:22 first-instance disclosure verified by census
(`grep -rn -A1 'REDEEMER.*USAGE DATA TAG' examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol`
→ only CU-051 and same-wave CU-108); `USAGE DATA OCCURS DYNAMIC` (:223-224) — CU-201/LOCK;
`USAGE INTEGER` (:220, :222) — LOCK:37; `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".`
(:17) — FC04:5 verbatim; no `SCRIPT-PURPOSE.` on the tagged LINKAGE — CBL-04/LD-C3 locked
rule, LOCK has none; `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:235) — LOCK:45; word
relationals (:250, :253, :256, :279) — CBL-13; WS `USAGE DATA` scratch items (:181-182) —
CU-086 accepted verbatim (`WS-PARAM USAGE DATA`, `WS-INNER-REDEEMER USAGE DATA` in its
WORKING-STORAGE); `PIC X(32) VALUE SPACES` (:174, :183) — CBL-22 digest-bytes width
(LOCK:36, FC06:39) applied to a 32-byte ed25519 public key, CU-086 placeholder convention;
`MOVE FUNCTION` chains (:273-278) — FC05 canonical form, CU-086 accepted; mint census
counters `PIC 9(2) VALUE 0` (:164-165) — CU-201 accepted. Fixed-column/tab scan (`awk` +
`grep -c $'^\t'`): zero tabs, no margin violations (CBL-02). No invented syntax, no
host-language paths (CBL-12), no imports/embedded UPLC (CBL-24, A7), single self-contained
file closed by `END CONTRACT CU-051-ENCOINS.` (CBL-01). The cabol cell does not use the
pascard minting teaching forms (no `Context.Tx.MintsExactlyOne`/`AuthoritySpent`/pragma —
grep clean), so the restricted-mint-form composition rule is not in play.

### Class 3 — Idiomaticity

Reads as FC04-shell + the accepted CU-201 census and CU-086 FUNCTION-chain idioms; banner
numbered policy steps follow CBL-23. **O-1 (non-blocking observation, no rule violation):**
the boolean function result is carried through `WS-SIG-OK PIC 9` and compared to 1; the
repo fixtures also know a direct conditional spelling (`IF FUNCTION VERIFY-ED25519-SIGNATURE(…)`
in `test/contracts/condbool_surface_test.cabol:58`; `IS EQUAL TO FALSE` in bank_11:131-135).
The carrier form was prescribed verbatim by round-1 correction (a), `MOVE FUNCTION` is the
canonical-FC idiom (FC05:78), and no style rule prefers the conditional form — recorded as
an observation only, not a defect.

### Class 4 — Honesty

- All source line-cites re-checked: exact (class 1 above).
- LIMITATIONS:11's account of the round-1 finding ("the earlier CALL-table-only gap record
  rested on a false expressibility premise and is withdrawn … the CALL-table half of the
  old claim was true; the conclusion drawn from it was not") is an accurate description of
  F-1 — verified against my own base-pin inventory re-runs.
- LIMITATIONS:12 (placeholder semantics), :13 (VALIDATE SIGNATURE stays unused — grep
  confirms no VALIDATE statement, only explanatory comments), :19 (verifierPKH reclassed),
  :20 (opaque addresses/assets), :21 (net relation, verified reject-all), :22
  (first-instance census, verified) — all held.
- LIMITATIONS:25 candidly flags the Aiken-encoding assumption for the rebuilt triple and
  that the deep-typed REDEEMER is unexercised by LOCK/FC — accurate.
- VERIFICATION.md cabol row: reproduced exactly (class 6); its "re-gated post w3-r1-revise
  2026-09-28" note is consistent with the revision commit (b91113cfa) predating the gate.
- SOURCE.md: pins match my own hash checks; "provenance verified by lane: yes" consistent.
- Not tested (recorded as such): SOURCE.md's rows for the four sibling languages and their
  VERIFICATION.md parse rows — out of scope for a cabol review, not re-run.

### Class 5 — License/provenance

Header (:1-12) carries unit id, corpus row CC-0051, repo, pinned commit 76f05275cf4b…,
source path, source sha256 (matches my verification), license MIT (matches the corpus row;
no GPL/AGPL hygiene issue), base commit 2c2700dcc… (ancestor of HEAD, verified), date
2026-09-27, lane `w3-cu-0051-cabol`, purpose `minting+spending`. Reviewer token
`queued (a senior review is pending; you never self-accept)` — correct for this round per
the ask. The ledger records the review: `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
holds the `w3-r1-CU-051-encoins-core-aiken-cabol` row (REVISE, a6 true) read-only this
session; this r2 dossier returns to the controller for recording.

### Class 6 — Parse evidence

Recorded (VERIFICATION.md cabol section): exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at `…CU-051-encoins-core-aiken.cabol:188:36`.
Reproduced this session from the repo root:

```
_build/install/default/bin/cabol parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.cabol
→ exit 1; first diagnostic
  …/CU-051-encoins-core-aiken.cabol:188:36: Syntax error
  188 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
  Error: Unknown keyword '0'
```

Identical location and error to VERIFICATION.md's record. Note: the ask quoted the
round-1 record's `155:36`; the revision added 33 lines above the TAG 0 declaration, so the
rejection site moved to 188:36 and the record was correctly re-gated — my own run confirms
the current record. The rejection is the expected pre-lock refusal of the locked `TAG 0`
form (same column as LOCK's documented :10:36 rejection), i.e. A6 evidence, not a defect.
No build was run; the installed binary was present and used as-is.

**A6 determination: true** — every locked-surface form the artifact uses is
authority-sanctioned (class 2) AND the parse failure is reproduced and logged (above).
Verdict is therefore ACCEPT in the accepted-pending-route sense.

---

## 3. Checks run (this session)

1. `shasum -a 256` — artifact `f3af3a83…` (matches ask pin), corpus source `a342c040…`
   (matches ask pin).
2. Parse gate (command and output in class 6): exit 1, `188:36`, `Unknown keyword '0'`.
3. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true.
4. `git diff fca30f675… b91113cfa -- <artifact>` — corrections scope audit (§1).
5. Full read of `validators/encoins.ak` (184 lines) + line-by-line citation audit.
6. `git show 2c2700dcc…:src/cps/transform_expr.ml` — FUNCTION dispatch verified with
   arities: SHA-256 :840, VERIFY-ED25519-SIGNATURE :852 (ternary), LIST-DATA :986,
   CONSTR-DATA :992 (2 args), SERIALISE-DATA :1061 (unary); integer arithmetic :939-960;
   full name inventory swept for value/lovelace/merge/length probes — none.
7. `git show 2c2700dcc…:src/cps/transform.ml` :3514-3600 — full CALL inventory (46 probes)
   swept: reference-input datum probes only; no value merge/construction/equality, no
   exact-lovelace or asset-count probe, no address equality, no redeemers-map probe.
8. GRAMMAR §6 function-name catalogue :204-216 — all five chain names catalogued.
9. Fixtures: `test/contracts/blaster_constr_data_function_theorem_test.cabol:27-33`
   (CONSTR-DATA + nested LIST-DATA MOVE FUNCTION, USAGE DATA carrier);
   `bank_11_cheques_unbound_key_defect.cabol:71-75, :129-131` (nested VERIFY/SERIALISE and
   MOVE FUNCTION chain); `condbool_surface_test.cabol:58-70` (boolean conditional forms).
10. Accepted-precedent reads: CU-086 artifact (WS `USAGE DATA` items, `MOVE FUNCTION
    SERIALISE-DATA … TO WS-PARAM-CBOR`, `PIC X(28) VALUE SPACES` placeholder) and its
    review dossier ruling R-2 (:250-254); CU-201 artifact (census idiom :52-55); LOCK in
    full; FC04 canonical in full.
11. Review-log lookup (read-only): CU-201 pilot r2 ACCEPT, CU-001/CU-086 W1 ACCEPT,
    CU-051-cabol w3-r1 REVISE.
12. Artifact greps: no ACCEPT statement; no VALIDATE statement; no pascard minting forms /
    pragma / cross-language tokens; TAG-children REDEEMER census across all corpus cabol
    artifacts; fixed-column and tab scan.

## 4. Not checked

- No `dune build` / `make` (forbidden by the ask); the installed parse binary was present
  and used as-is.
- Did not execute or compile the corpus Aiken source (forbidden); the Aiken tuple→Constr 0
  encoding for the rebuilt triple rests on the same documented encoding the LINKAGE
  declares for the 4-tuple redeemer and on the accepted CU-086 precedent — not
  machine-verified here, and the lane records it as an uncertainty.
- Did not audit the four sibling-language artifacts of this unit beyond the shared
  companions; their VERIFICATION.md parse rows were not re-run (out of scope for a cabol
  review).
- Did not re-verify the upstream LICENSE file in the pinned repo (took the corpus row's MIT
  attribution; repo/commit/path/sha I did verify myself).
- Route acceptance semantics of the FUNCTION chain (Bool result coerced to the PIC 9
  carrier) are the controller's route concern, not the legality test; flagged as O-1.

## 5. Disposition

ACCEPT (accepted-pending-route; a6_confirmed true), FINAL at round 2 per L-5. Round-1 F-1
was applied exactly and correctly — the condition-1 verifier-authorisation leg, the
policy's central checkable leg, is now spelled with base-pin-verified, grammar-catalogued,
fixture-exercised, precedent-accepted forms, and the records were re-scoped honestly.
The remaining gaps all rest on premises I independently re-verified against the full
base-pin capability inventories. The reject-all posture is unchanged, correctly recorded,
and CBL-28(b)-sanctioned for the unexpressible verifier-dependent legs. No new defect was
introduced by the revision.

# Senior review — W4 round 1 — CU-145-plutus-apps-use-case-multisig-state-mach x cabol

**VERDICT: ACCEPT** (coverage state: **accepted-pending-route**; **a6_confirmed: true**).
Zero blocking findings in all six rubric classes. Two non-blocking observations are
recorded below (O-1, O-2) for any future touch; neither affects policy, provenance,
or evidence.

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-28. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  W4 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.cabol`
  (sha256 `ed59fd7be2e45a709e228e53be7bebdf7a066491ceb37565b9bf255a6bfb0872` —
  re-hashed by me, matches the ask).
- Source of record: `…/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/MultiSigStateMachine.hs`
  (sha256 `880bd40f879da21d39881f5ff9152ff61f2f462a7ed75d74673b54a9e6c76b85` —
  re-hashed by me, matches the ask; read IN FULL, 284 lines, read-only, never
  executed).
- Framework sources additionally read IN FULL at the pin (read-only, never
  executed): `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs` (142
  lines), `…/StateMachine/ThreadToken.hs` (checkThreadToken),
  `plutus-tx-constraints/src/Ledger/Tx/Constraints/OnChain/V2.hs`
  (checkScriptContext/checkTxConstraint/L1/La), `…/Constraints/ValidityInterval.hs`
  (from/lessThan/toPlutusInterval).
- Authorities used: REVIEW-RUBRIC.md; `sections/cabol.md` (CBL-01..CBL-30); LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol`; canonical FC00–FC07
  (`examples/family/contracts/FC0{0..7}-*/cabol/ref.cabol`, FC03/FC05/FC06 read in
  full this session); `docs/CABOL - Formal Grammar Specification.md`; the
  base-commit compiler surface (`src/cps/transform.ml` CALL registry,
  `src/cps/transform_v3_helpers.ml`, `src/cps/transform_validate.ml`,
  `src/parser/syntax_helper.ml`); accepted prior-wave precedents CU-017 (pilot r2
  ACCEPT), CU-040 (w1-r2 ACCEPT), CU-144 (w1-r2 ACCEPT), CU-006/CU-135/CU-138 (w2
  ACCEPTs), CU-048/CU-213 (W3 FINAL ACCEPTs) — verdicts read from their review
  dossiers this session. W4 siblings CU-142/CU-088 are NOT accepted precedent
  (CU-088's w4-r1 verdict is REVISE; CU-142's dossier is empty) and I relied on
  none of their citations for legality — every form they were cited for was
  re-grounded in LOCK/FC/grammar/accepted artifacts (details below).

---

## Class 1 — Fidelity: PASS

Every policy-bearing literal, branch, operator, and state transition of the source
traced. The source's on-chain subject is the state-machine validator
(`mkValidator` 248-250 over `machine` 242-246, `mkStateMachine Nothing` 244). I
verified the framework claims against the pinned `OnChain.hs` itself:

- Datum = raw `MSState`, redeemer = raw `Input`: `ValidatorTypes` instance at
  OnChain.hs:98-100 (`RedeemerType = i`, `DatumType = s`) — the artifact's banner
  claim is exact, and its wire levels are correct: the continuation datum is
  `newData` (OnChain.hs:137 `mustPayToTheScriptWithInlineDatum @s @Void newData
  …`), so `read-output-datum-field-data(WS-OWN-HASH, 0)` on a CollectingSignatures
  continuation (Constr 1 [Payment, list]) reads the Payment — the right level for
  the artifact's `data-equals` checks (artifact 411-417, 469-475).
- Transition table: the four stepping pairs map to VALIDATE-PROPOSE /
  VALIDATE-ADD-SIGNATURE / VALIDATE-CANCEL / VALIDATE-PAY; every non-stepping
  pair rejects with a distinct literal (artifact 326-377), matching
  `transition … _ -> Nothing` (source 238) + OnChain.hs:140 S6.
- Framework tails all verified at the cited lines: smCheck always-true
  (OnChain.hs:94), S0 findOwnInput (118), S2 thread-token pass-through
  (`checkThreadToken Nothing _ _ _ = True`, ThreadToken.hs:99), S3 (129-130), S4
  with V2.hs:45-51, S5 (132-139), S6 (140).
- Constraint semantics verified in the pinned V2.hs: L3 = `toPlutusInterval
  interval `contains` txInfoValidRange` (82-84), L4 = `txSignedBy` (85-87), La =
  `vl `leq` valuePaidTo` + inline-datum `any (checkOutput dv) outs` (109-125),
  L1 own-output form (63-74). ValidityInterval.hs: `from s = ValidityInterval
  (Just s) Nothing` ([a,+∞]) and `lessThan s = ValidityInterval Nothing (Just s)`
  ([-∞,a)), lowered closed-lower/open-upper by toPlutusInterval — the banner's
  closure derivation is exact, and the two fences are decision-exact under the
  campaign's pinned mappings: Cancel `from d` → `IS AT OR AFTER WS-PMT-DEADLINE`
  (CU-138 accepted precedent); Pay `lessThan (d-1)` → MOVE/SUBTRACT then
  `IS BEFORE WS-PAY-BY` (CU-008 idiom; CBL-27 mirror). Payment field 2 = deadline
  (source 71-78, 0-based index 2) — `data-constr-field-int(WS-PMT, 2)` is the
  correct probe.
- The inexpressibility claims are real, not omissions — verified against the
  base-commit CALL registry (`src/cps/transform.ml:3608-3660`): there is no
  whole-output-datum read (only `read-output-datum-field-{int,bytes,data}`
  projectors), so a field-less continuation (Holding = Constr 0 []) has nothing
  readable and its tag is genuinely unprobeable; there is no arbitrary-Data value
  comparison (isValidProposal, the La value leg) and no list-scan primitive over
  datum Data (containsPk double-sign guard, proposalAccepted). All are recorded
  in LIMITATIONS.md with source lines and keyed fail-closed rejects
  (CBL-28(b)).
- Net acceptance relation: I traced every arm — all four VALIDATE-* paragraphs
  end in an unconditional `REJECT BECAUSE` (artifact 427-428, 485-486, 538-539,
  572-573), and every EVALUATE arm rejects or PERFORMs such a paragraph, so the
  paragraph-terminal `ACCEPT` (374) is unreachable. The LIMITATIONS claim
  "accepts nothing … strictly stronger" is TRUE.
- Dead helpers: `proposalExpired`/`valuePreserved`/`valuePaid` are absent from
  the export list (source 20-30) and unused by `transition` (194-238) — verified
  by my own read; citing-not-silencing them is correct.
- Off-chain endpoints (144-149, 259-275) dropped per the campaign's on-chain
  subject rule, disclosed in banner and LIMITATIONS. Purpose `spending` preserved
  (header line 8; TAG 1 SPENDING-INFO; no SCRIPT-PURPOSE, per CBL-04).

## Class 2 — Surface legality: PASS (basis for a6_confirmed)

- LINKAGE block is LOCK-verbatim in shape: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`,
  `02 TX-INFO USAGE DATA TAG 0.` with the same 18 positional slots and `*>`
  comments, `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`, `03 SIGNATORY PIC X(28)
  USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`, `02 REDEEMER USAGE DATA.`,
  `02 SPENDING-INFO USAGE DATA TAG 1.` with `SPENDING-REF USAGE DATA TAG 0.` /
  `TX-ID PIC X(32) USAGE BYTE-STRING.` / `TX-INDEX USAGE INTEGER.`
  (artifact 280-310 vs LOCK:10-37).
- `03 MULTISIG-STATE USAGE DATA OPTIONAL.` (no TAG — payload is a sum) + `IF …
  IS NOT OMITTED` guard + payload-arity binds dispatching the MSState sum
  (Constr 0 Holding, Constr 1 two binds, Constr 2 Finished): the CU-017
  convention exactly (CU-017…cabol:109/117/141, pilot r2 ACCEPT), and precisely
  the sanctioned OPTIONAL branch of the binder-level semantics (an unreviewed
  W4 sibling, CU-088, was just REVISEd for binding payload arity on a
  plain-`USAGE DATA` Maybe slot — CU-145 does NOT make that error; its OPTIONAL
  declaration is the sanctioned spelling, and its plain-`USAGE DATA` REDEEMER is
  not Maybe-wrapped at all, so payload-arity binds are correct there too, as in
  CU-017:118/CU-006).
- Nested EVALUATE MATCHING inside an EVALUATE MATCHING arm: CU-006 (w2-r2
  ACCEPT) attests the identical composition. `WHEN CONSTR n ()` empty binds:
  attested in ~48 corpus artifacts including accepted ones (CU-005/017/040/048/
  135/138). USAGE DATA WS bind targets: attested by CU-213 (W3 r2 FINAL ACCEPT,
  `WS-ELEM USAGE DATA` per its accepted shape) and CU-142-family; `WHEN OTHER`
  present on every EVALUATE (CBL-14).
- All seven CALL spellings registered at the base commit:
  count-tx-inputs-at-script (transform.ml:1337/2799), count-tx-outputs-at-script
  (transform.ml:1397; transform_v3_helpers.ml:2840), sum-input-value-at-script
  (transform.ml:1503), sum-output-value-at-script (transform.ml:1512;
  helpers:2841), read-output-datum-field-data (transform.ml:3628),
  data-constr-field-int (transform.ml:2955/3642), data-equals
  (transform.ml:3644) — operand shapes match the registry's documented forms.
- `VALIDATE SIGNATURE OF WS-PK USING TX-INFO OF SCRIPT-CONTEXT`: the WS-operand
  lift is real — `src/cps/transform_validate.ml:172-186` verbatim ("a
  WORKING-STORAGE bytestring constant lands as a raw bytestring — wrap it with
  PBData"); the USING tail is LOCK's qualified form (LOCK:48-49).
- Time-fence verbs: `IS AT OR AFTER WS-…` attested by CU-138:343 (accepted);
  `IS BEFORE` attested by CU-008:326 (accepted; WS-operand storage class
  sanctioned by CU-138). `MOVE`/`SUBTRACT 1 FROM` are grammar §5 statements
  (grammar:140-142; SUBTRACT also in the parser keyword list,
  `src/parser/syntax_helper.ml:55`) — SUBTRACT is a corpus first-use but
  grammar-sanctioned, and honestly flagged in LIMITATIONS.
- `IF FUNCTION EQUALS-BYTES(…)`: EQUALS-BYTES is in the grammar's function
  catalogue (grammar:210); the negated form is broadly attested (CU-007/008/013/
  023/040…); the positive form used here is the base condition of that attested
  form combined with FC03's counted-PERFORM `IF … ADD 1 TO WS-PRESENT` pattern
  (FC03:52-57) — novel but sanctioned, and honestly flagged ("prior artifacts
  attest only the negated reject-guard form").
- WS-level `OCCURS … VALUE SPACES/0` deployment tables: CU-138:170-180 accepted
  precedent; `VALUE SPACES` disclosed placeholder: CU-040:153 / CU-084 (CBL-30(3),
  accepted); `PIC X(1) VALUE x""` ADA selectors: CU-040:157-158.
- No invented syntax, no host-language leakage (no dotted paths, no C operators),
  no SCRIPT-PURPOSE on the tagged linkage, no mint-form/v3-pragma composition
  (spending artifact; minting-route grammar trap not applicable). Column
  discipline verified mechanically (CBL-02): every non-blank line carries the
  7-space prefix; divisions/paragraphs at col 8; comments at col 7.

## Class 3 — Idiomaticity: PASS (two cosmetic observations)

Reads like the canonical set: named verb-noun paragraphs, numbered policy steps
in comments (CBL-23), 18 distinct REJECT literals (CBL-07), WS- scratch naming
(CBL-21), PIC conventions per CBL-22, terminal ACCEPT (CBL-07), banner-documented
Constr tags (CBL-15), lane id `w4-cu-0145-cabol` matching the accepted
`w<N>-cu-<NNNN>-cabol` convention (cf. CU-213/CU-137/CU-048/CU-138 headers).
Non-blocking observations (concrete rewrites supplied for any future touch;
not style-rule breaches, so not REVISE grounds):

- **O-1 (comment accuracy).** Artifact lines 101-104 gloss L3 containment as
  "Interval.hs contains 399-404, the second interval entirely contains the
  first" — inverted as prose: Plutus `contains i1 i2` means the FIRST entirely
  contains the SECOND (constraint ⊇ tx range), which is exactly what V2.hs:82-84
  applies and what the banner's own derived fences ("the validity range's
  effective lower bound is at or after d"; "the effective upper bound is before
  d - 1") correctly state and the code correctly enforces. Comment-only; no
  policy effect. Suggested rewrite: "the first interval (the constraint)
  entirely contains the second (the tx validity range)".
- **O-2 (comment precision).** Banner lines 133-139 say a WS-SIGNATORY-COUNT
  above 5 "is a deployment error, rejected fail-closed" — no explicit count-bound
  guard is spelled; the accepted CU-138 wording for the identical construct says
  "cannot be deployed here (… disclosed deployment-scope narrowing)". Net effect
  is still fail-closed (the containing arm ends in an unconditional REJECT, so
  no acceptance is possible either way), but the mechanism attribution is loose.
  Suggested rewrite: align with CU-138's "cannot be deployed here" phrasing.
- Cosmetic only: five lines exceed 72 columns (336, 353 string continuations;
  5/6/12 provenance fields) — FC05 itself carries one >72 line, so this is within
  canonical tolerance.

## Class 4 — Honesty: PASS

Every testable claim in SOURCE.md and the cabol section of LIMITATIONS.md was
audited against reality; none overstated, none fabricated:

- Provenance "verified by lane: yes" — true (both sha256s re-verified by me).
- All gap recordings match what I independently verified against the CALL
  registry and the pinned framework sources (see Class 1).
- The "strictly stronger / accepts nothing" net-relation sentence is TRUE
  (ACCEPT at 374 is unreachable — traced arm by arm).
- The four flagged compositions are genuinely novel-vs-accepted-precedent and
  correctly flagged (positive IF FUNCTION EQUALS-BYTES: only CU-145 + unreviewed
  CU-150 use it; VALIDATE SIGNATURE on a WS bind target: transform lift
  verified; WS-level OCCURS tables: CU-138-attested, flagged anyway; chained
  data-constr-field-int on an EVALUATE MATCHING bind target: CALL-on-bind-target
  is CU-213/CU-088-attested shape, `data-constr-field-int` specifically is
  registry-sanctioned).
- "WS lift verified at src/cps/transform_validate.ml:172-186" — verified
  verbatim by me.
- "LOCK reproduces 'Unknown keyword 0'" — verified by my own run (below).
- Placeholder behavior claims ("0 as shipped makes the signer scan vacuous";
  "if unresolved, the censuses read 0 and every arm rejects") — traced true.
- The lane's "I ran no parser/build — the controller verifies" is consistent
  with VERIFICATION.md recording the controller's run; my own run reproduced it.
- No dependence on unaccepted precedent for any legality claim (W4 siblings
  CU-142/CU-088 are cited only for shapes that independently carry
  accepted-precedent or registry backing).

## Class 5 — License / provenance: PASS

Artifact header (lines 1-12) carries every A1 field with correct values:
unit-id CU-145-plutus-apps-use-case-multisig-state-mach, corpus-row CC-0145,
repo IntersectMBO/plutus-apps, pin dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a,
path plutus-use-cases/src/Plutus/Contracts/MultiSigStateMachine.hs, source sha256
(verified), license Apache-2.0 (no GPL/AGPL hygiene issue), purpose spending,
base commit 2c2700dcc…, date 2026-09-28, lane w4-cu-0145-cabol. Reviewer token
reads `queued` — correct for a round-1 artifact (queued-plus-reviewer-id is only
for artifacts already through an earlier round). SOURCE.md agrees on all fields.

## Class 6 — Parse evidence: PASS (reproduced)

VERIFICATION.md records command (`_build/install/default/bin/cabol parse
<artifact>`), exit 1, mechanical state `parse-rejected-route-prelock`, and the
diagnostic. I reproduced it myself:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.cabol
examples/…/CU-145-…cabol:280:36: …Syntax error
 280 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
EXIT=1
```

Exit 1; first diagnostic line
`examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.cabol:280:36:`
— matching VERIFICATION.md exactly. The failing line 280 is the locked
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` form — the identical failure class the
style guide documents for LOCK itself (`10:36 Unknown keyword '0'`, A6 caveat).
This is evidence, not a defect.

## A6 determination

**a6_confirmed = true**: (a) every locked-surface form the artifact uses is
authority-sanctioned (LOCK-verbatim tagged LINKAGE; CU-017 OPTIONAL +
IS-NOT-OMITTED + payload-arity dispatch; grammar verbs incl. SUBTRACT;
registry-listed CALLs; compositions each carrying an accepted prior-wave
precedent — CU-006/CU-008/CU-017/CU-040/CU-084/CU-135/CU-138/CU-213); and
(b) the parse failure is reproduced and logged (by me above, and in
VERIFICATION.md). Verdict law: ACCEPT with a6_confirmed and a rejecting route →
recordable as accepted-pending-route.

## Checks run (all executed this session)

1. `shasum -a 256` on artifact and pinned source — both match the ask.
2. Full reads: source .hs (284 lines), OnChain.hs, ThreadToken.hs (95-102),
   V2.hs (40-125), ValidityInterval.hs (70-112), LOCK, FC03/FC05 ref.cabol,
   the artifact (575 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   REVIEW-RUBRIC.md, sections/cabol.md.
3. `_build/install/default/bin/cabol parse <artifact>` from the repo root —
   exit 1, diagnostic `280:36 … Unknown keyword '0'` (reproduced; logged above).
4. CALL-registry verification: `grep` over `src/cps/transform.ml` /
   `transform_v3_helpers.ml` (registry block 3608-3660) — all seven spellings +
   operand shapes present at the base commit.
5. `sed -n 160,195p src/cps/transform_validate.ml` — WS-operand PBData lift
   verified verbatim (the LIMITATIONS citation is accurate).
6. Grammar checks: EQUALS-BYTES (grammar:210), SUBTRACT/MOVE/ADD/COMPUTE
   (grammar:140-143), parser keyword list (`src/parser/syntax_helper.ml:55`).
7. Precedent verification with verdict lookups in the reviews tree:
   CU-017 (pilot ACCEPT), CU-040/CU-144 (w1-r2 ACCEPT), CU-006/CU-135/CU-138
   (w2 ACCEPT), CU-048/CU-213 (W3 FINAL ACCEPT); CU-088 (w4-r1 REVISE — noted as
   non-precedent); W4-selection read to establish wave membership (CU-142 and
   CU-088 are W4 siblings; none of their citations were relied on for legality).
8. Corpus-wide form surveys: `WHEN CONSTR n ()` (48 artifacts);
   `IF FUNCTION EQUALS-BYTES` positive form (only CU-145 + unreviewed CU-150);
   `IS BEFORE WS-` (CU-132 sibling + CU-145; datum-qualified form in accepted
   CU-008; WS-operand storage class in accepted CU-138:343); `SUBTRACT 1 FROM`
   (CU-145 only — grammar-sanctioned first use); WS-level OCCURS+VALUE
   (CU-138:170-180); VALUE SPACES / `x""` (CU-040:153,157-158).
9. Column discipline: awk/grep checks — no non-blank line without the 7-space
   prefix; divisions/paragraphs at col 8; >72-column lines enumerated (5, within
   FC05 tolerance).
10. Arm-by-arm reachability trace establishing the unreachable ACCEPT and hence
    the strictly-stronger net-acceptance claim.

## Not checked (stated honestly)

- `Interval.hs` `contains` at the pin: the file is NOT vendored in the pinned
  corpus repo (plutus-ledger-api dependency). I verified the containment
  expression itself in the vendored V2.hs:82-84 and the closure forms in the
  vendored ValidityInterval.hs, and relied on the standard Plutus definition of
  `contains` (first ⊇ second) — which the banner's own derived fences correctly
  apply (see O-1 for the inverted gloss).
- No build or execution of the artifact (forbidden by the ask). Verb behavior on
  infinite bounds ("verb error coincides with the source's containment
  rejection") rests on the accepted CU-089 precedent and the registry code read,
  not on execution.
- Out-of-bounds OCCURS subscript behavior (WS-SIGNATORY-COUNT > 5) — not
  executable here; net effect absorbed by the containing arm's unconditional
  terminal REJECT (see O-2).
- The pascard/adabasic/karda/cardalog sections of SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md — out of scope for this cabol review (other lanes' cells).
- The corpus row file itself (CC-0145) — taken as given by the ask; the pinned
  source hash was verified instead.

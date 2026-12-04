# REVIEW — CU-124-plinth-faucet-validator × cabol (W3 round 1)

**VERDICT: REVISE** — two exact corrections in the unit companions (LIMITATIONS.md);
the artifact body itself is faithful, surface-legal and idiomatic, and no `.cabol`
change is required. `a6_confirmed: true`.

- Reviewer identity (per directive): model GLM-5.3
  (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 direction after the Kimi allowance was
  exhausted (fallback law: CLAUDE.md, packet section 2); dossier date 2026-09-27,
  review session run 2026-09-28.
- Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W3 review round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.cabol`
  (336 lines; sha256 `08145706580ce6676dcd0b7667edc0ffb169fe45e585f417a11732f30d746466` — verified).
- Corpus source of record: `repositories/lley154/cardano-plinth-examples/3ee4607dc51b/src/FaucetValidator.hs`
  (sha256 `1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229` — verified),
  read in full. Row CC-0124, Faucet / controlled distribution, Apache-2.0.
- Bias control: the translator self-report was neither requested nor reconstructed;
  SOURCE.md / LIMITATIONS.md claims were audited against reality and none credited
  as proof.

---

## 1. Six-class scoring

### Class 1 — Fidelity (blocking): PASS (one residual corner noted, non-blocking)

Every policy-bearing element of `faucetTypedValidator`
(FaucetValidator.hs:117-175) plus the untyped wrapper's datum/redeemer gates
(:178-192) is present or recorded:

| Source | Artifact | Direction |
|---|---|---|
| getDatum "No datum found" (:182-186) | `IF FAUCET-DATUM IS OMITTED REJECT "NO SPENDING DATUM FOUND"` (.cabol:210-212) | exact (hashed datum ⇒ OMITTED ⇒ reject; source traceError) |
| redeemer `unsafeFromBuiltinData` (:188-190, :105-108) | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0 (WS-R-PKH, WS-R-NAME) … WHEN OTHER REJECT` (:217-218, 331-332) | exact (reject = abort direction; disclosed) |
| inputHasAccessToken (:122-126) | `CALL "value-spent-of-asset"` pairwise ≥ 1 (:222-229) | stronger; disclosed (banner :62-71, LIMITATIONS :10) — verified: nonzero (symbol,name) total ⇒ symbol ∈ `symbols valueSpent`; symbol-under-other-name-only passes source / rejects here |
| outputHasAccessToken (:128-132) | `CALL "value-paid-to-pubkey"` ≥ 1 (:233-241) | exact — verified against Plutus V3 `valuePaidTo`/`pubKeyOutputsAt` (staking credential ignored by both: probe walker `src/cps/transform_v3_helpers.ml:1005-1082` matches payment credential Constr 0 + hash) |
| outputHasFaucetToken (:134-135) | same probe, `IS LESS THAN WITHDRAWAL-AMOUNT` reject (:245-254) | exact |
| findOwnInput defensive arm (:137-140) | not restated | disclosed unreachable (banner :79-82, LIMITATIONS :15) — correct: TAG 1 SPENDING-INFO guarantees the own input |
| getContinuingOutputs census (:143-146) | `CALL "count-tx-outputs-at-script"` ≠ 1 reject (:259-265) | placeholder-gated; disclosed fail-closed (banner :83-88, LIMITATIONS :11) |
| faucetContractGetsRemainingTokens (:148-157) | `sum-input-value-at-script` − withdrawal `=` `sum-output-value-at-script` (:270-287) | input-side fold corner disclosed (banner :89-99, LIMITATIONS :12); operators exact |
| checkDatum + FaucetDatum Eq (:99-101, :159-169) | field-wise 4-field restatement via `read-output-datum-field-{int,data,bytes}` + `data-equals`/`EQUALS-BYTES` (:294-330) | exact modulo disclosed X(28) width corner and relocation (LIMITATIONS :9, :14) |
| FaucetParams (:82-85, applied :194-197) | relocated into datum fields 2-3 | CBL-30(3) default; disclosed instance/trust-model change (banner :33-45, LIMITATIONS :9) — CU-123 precedent |
| no signature check in source (senderPkh only feeds valuePaidTo :129; author note :142) | no `VALIDATE SIGNATURE` invented; signatories stays FILLER | honest (LIMITATIONS :16) — verified |
| no time policy in source | no `VALIDATE TIME-RANGE` | honest (LIMITATIONS :17) — verified |

`traceIfFalse`/`traceError` strings are paraphrased into six distinct `REJECT`
literals (CBL-07) — messages are off-chain diagnostics, consistent with campaign
treatment; not policy-bearing.

**Residual corner (noted, non-blocking):** the script-hash probe family
(`count-tx-outputs-at-script`, `sum-output-value-at-script`,
`read-output-datum-field-*`) matches outputs by **script payment credential**
(transform.ml base-pin doc comments: "entries whose payment credential is a
ScriptCredential matching script-hash"), while Plutus V3 `getContinuingOutputs`
filters by **full-address equality** against the own input's address (verified
against PlutusLedgerApi.V3.Contexts). A stake-bearing output at the faucet hash
counts for the probes but not for the source, so the banner's "the output side is
exact under the census gate" (.cabol:97-99) slightly overstates on that corner
(bidirectional: overcount ⇒ reject; only-stake-bearing-output ⇒ census 1 + datum
read from a non-continuing output where the source errors). The accepted W2
precedent CU-123 carries the identical characterization with the identical probes
and no stake-corner note (CU-123 `.cabol:87-93`), so CU-124 does not deviate from
accepted precedent; recommend the controller add the stake-credential corner to
the shared probe-proxy convention note rather than per-artifact revision.

### Class 2 — Surface legality (blocking): PASS

- LINKAGE is the byte-pattern LOCK shape (`.cabol:163-203` vs
  `test/family/locked_fc01/family_vesting_claim.cabol:10-43`): `USAGE DATA TAG 0`
  / `TAG 1` / `OPTIONAL` / typed children (`PIC X(32) USAGE BYTE-STRING`,
  `USAGE INTEGER`) / `FILLER USAGE DATA.` + `*>` comments — CBL-09. Unused
  TIME-RANGE/SIGNATORY slots are honestly FILLER-commented (CBL-09 types only
  used fields; CU-123:194-197 types them because it uses them).
- No `SCRIPT-PURPOSE.` with the tagged LINKAGE — CBL-04/LD-C3 correct; purpose in
  the A1 banner (`* purpose: spending`, :8).
- All nine `CALL` spellings are in the shipped dispatch table **at the base pin**
  (verified `git show 2c2700dcc:src/cps/transform.ml`): `value-spent-of-asset`
  :3569, `value-paid-to-pubkey` :3570, `sum-input-value-at-script` :3574,
  `count-tx-outputs-at-script` :3575, `sum-output-value-at-script` :3582,
  `read-output-datum-field-{int,bytes,data}` :3583-3585, `data-equals` :3601 —
  arities/orders match the implementations (`transform.ml:2758-2797, 3082-3098,
  3233-3298, 3370-3414, 3417-3455`).
- `FUNCTION EQUALS-BYTES` is in the FUNCTION registry
  (`src/cps/transform_expr.ml:1150`, binary `PEqualsByteString`).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE.`
  — FC05:68-88; on REDEEMER per CU-123:232-233. Mixed bind targets
  (`PIC X(28)` + `USAGE DATA`) = FC05's PIC binds composed with CU-123's
  USAGE-DATA target (CU-123:73, 152) — sanctioned by composition; the lane
  flagged it as an uncertainty and the composition resolves cleanly.
- `IF FAUCET-DATUM IS OMITTED` (positive form) — LOCK:47 exercises the negation;
  the positive form is used by accepted pre-W3 artifacts (CU-011, CU-016,
  CU-105, CU-107; also CU-050 W3-queued).
- `MOVE` (FC04:57,66; FC05:78), `COMPUTE … = … - …` (GRAMMAR §143
  `<compute-statement>`; used by accepted CU-007/023/039/113…), COBOL word
  relationals (CBL-13), `REJECT BECAUSE`/final `ACCEPT.` (CBL-07).
- W3 minting-route concern N/A: spending purpose, no FC04 minting forms, no
  v3-pragma composition.
- Layout: `*` comments at col 7, code at col ≥ 8, Area A/B respected, no tabs;
  non-ASCII is em-dashes in comments only — FC05 (parse-verified per style-guide
  checks), CU-123 and CU-084 carry the same.

### Class 3 — Idiomaticity (quality): PASS

Reads like the canonical family: verb-noun paragraph `VALIDATE-FAUCET.`
(CBL-20), `CONTRACT-ID. CU-124-PLINTH-FAUCET-VALIDATOR.` derived from the unit
id, `AUTHOR. "W3-CU-0124-CABOL".` + `DATE-WRITTEN` matching CU-123's accepted
header convention, `WS-` scratch groups (CBL-21), `PIC S9(18) USAGE COMP-5`
amounts and `PIC X(28)` hashes (CBL-22), numbered leg comments (FC04 style,
CBL-23), qualified `OF` accesses (CBL-12), leg order following the source
conjunction (:171-175). Six distinct reject literals. No findings.

### Class 4 — Honesty (blocking): ONE REPAIRABLE FINDING + one convention finding

**F-1 (blocking; repairable): false precedent claim in LIMITATIONS.md.**
`LIMITATIONS.md:19` states: "data-equals (src/cps/transform.ml:3601) is in the
shipped dispatch table but **not yet exercised by a queued/accepted corpus
artifact** (CU-123 left its TokenName unchecked)". This is false under every
reading of "queued/accepted":
- CU-040 (W1, lane `w1-cu-0040-cabol` — the artifact CU-124's own banner cites as
  its expressibility precedent, `.cabol:47` "CU-040 round 1 F-1") exercises
  `CALL "data-equals"` at `.cabol:321`.
- CU-023 (W2) at `:260, 267, 292, 299`; CU-007 (W2) at `:220, 248, 255, 291,
  302, 308`; also present in CU-008/013/016/020/053 (quoted-spelling grep).
- CU-050 (W3-queued sibling) at `:540`.
The claim's accurate parts I verified: `data-equals` is at exactly
`transform.ml:3601` at the base pin, and CU-123 did leave its TokenName
unchecked (CU-123 `.cabol:106-107`). The false part understates the artifact's
precedent backing (conservative direction — it could not have manufactured
acceptance), and the load-bearing verification data (parse gate, hashes,
dispatch-table presence, line numbers) is all genuine. Per campaign precedent —
the pilot's false "fail-closed" claim in CU-017's cardalog section drew REVISE
with a forced correction, not REJECT (style guide CBL-28 provenance;
`reviews/pilot-t17/REVIEW.md`, verdict REVISE) — this is REVISE, not the rubric's
REJECT trio (overstated fidelity / missing limitations / fake verification
data). Exact correction below.

**F-2 (blocking; convention): missing CBL-28 net-acceptance-relation sentence in
the LIMITATIONS.md cabol section.** CBL-28: "Every LIMITATIONS language section
must state the net acceptance relation against the source". The cabol section
(LIMITATIONS.md:9-19) carries per-bullet directions but no consolidated
net-relation sentence, while the unit's own other four language sections each
carry one (pascard :23, adabasic :42, karda :65, cardalog :88) and accepted
precedents carry it in LIMITATIONS (CU-123:39 "Net acceptance relation (CBL-28):
neither weaker nor stronger…"; CU-035:26 et al.). The correct sentence exists in
the artifact banner (`.cabol:112-121`) and is accurate per my class-1 audit.
Exact correction below.

Verified-accurate companion claims (no credit taken on trust): both sha256s;
`transform.ml:3601` and `:3569` at the base pin; CU-123's unchecked TokenName;
the no-signature/no-time claims; the placeholder fail-closed claim (SPACES hash
matches no script credential ⇒ census 0 ⇒ every arm rejects); the parse gate
(class 6).

### Class 5 — License/provenance (blocking): PASS

Header (`.cabol:1-12`) carries all A1 fields, each verified: unit-id, corpus-row
CC-0124, repo `lley154/cardano-plinth-examples`, pin
`3ee4607dc51bd63524238d81b42c38cb1d513dbe`, path `src/FaucetValidator.hs`,
source sha256 (verified), license Apache-2.0 (matches corpus row), purpose
spending, base commit (matches campaign pin), date 2026-09-27, lane
`w3-cu-0124-cabol` (consistent with `w1-`/`w2-` convention: CU-040
`w1-cu-0040-cabol`, CU-123 `w2-cu-123-cabal`→`w2-cu-123-cabol` family),
reviewer `queued` — correct for a first-round artifact (the parenthetical is the
campaign's standard annotation, CU-123:12 identical). SOURCE.md's per-language
facts (path, purpose spending) match the artifact.

### Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cabol section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic (truncated first line). I
reproduced it myself (see check 6): exit 1; first diagnostic line begins exactly
with the recorded string (prefix-match verified programmatically); failure at
`.cabol:164:36` — the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line,
`Error: Unknown keyword '0'` — the same pre-lock rejection the style guide's A6
caveat documents for LOCK itself (LOCK:10:36). This is evidence, not a defect.

### A6 determination

`a6_confirmed: true` — every locked-surface form the artifact uses is
authority-sanctioned (class 2 above: LOCK pattern, CBL-09/12/13/15/22/30, FC05
exercise, CU-123/CU-084 accepted precedent, LD-C4 registry spellings at the base
pin) AND the parse failure is reproduced and logged. With verdict REVISE the
artifact is not yet recorded accepted; on a clean revise round the
accepted-pending-route recording is supported by this determination.

---

## 2. Exact corrections for the revise lane (verdict REVISE)

1. **LIMITATIONS.md, cabol section, uncertainties paragraph (line 19):** replace
   the clause "data-equals … is in the shipped dispatch table but not yet
   exercised by a queued/accepted corpus artifact (CU-123 left its TokenName
   unchecked)" with the accurate statement, e.g.: "data-equals
   (src/cps/transform.ml:3601 at the base pin) is exercised by prior-wave
   artifacts (CU-040 .cabol:321 W1; CU-023 .cabol:260-299 and CU-007
   .cabol:220-308 W2), so the unbounded-TokenName equality form is
   precedent-backed; CU-123's TokenName was left unchecked, this unit checks
   it." The dispatch-table citation and line numbers stay as verified.
2. **LIMITATIONS.md, cabol section:** add the CBL-28 net-acceptance-relation
   sentence, adapted from the artifact banner (.cabol:112-121), e.g.: "Net
   acceptance relation (CBL-28): neither weaker nor stronger — weaker only on
   the multi-input conservation corner; stronger on the pairwise leg-1 probe,
   the unresolved WS-OWN-HASH placeholder, the probe runtime aborts, and the
   boundary decode of the relocated datum shape; exact on legs 2-3, the census
   under a resolved placeholder, and the field-wise datum equality."
3. (Recommended, non-blocking, controller-level: record the probe-family
   stake-credential corner — script payment-credential matching vs
   `getContinuingOutputs` full-address equality — in the campaign's shared
   probe-proxy convention note; do not charge it to this artifact, which matches
   accepted CU-123 precedent.)

No change to `CU-124-plinth-faucet-validator.cabol` is required.

---

## 3. Checks run (all executed in this session)

1. `shasum -a 256` artifact → `08145706580ce6676dcd0b7667edc0ffb169fe45e585f417a11732f30d746466` (matches ask).
2. `shasum -a 256` corpus source → `1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229` (matches ask); read FaucetValidator.hs in full.
3. Read in full: artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK, FC05 ref.cabol.
4. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.cabol` (from /Users/angerman/Projects/zw3rk/cabol) → exit 1, `…cabol:164:36: Syntax error / Error: Unknown keyword '0'` at the locked TAG-0 line; recorded VERIFICATION.md diagnostic verified as exact prefix of the reproduced first line (programmatic prefix-match).
5. `git show 2c2700dcc…:src/cps/transform.ml | grep` → all nine probe spellings present at the base pin (lines 3569-3601); `data-equals` exactly at :3601.
6. Probe semantics: read `transform.ml:2755-2810` (doc+arity of value-spent-of-asset, value-paid-to-pubkey), `transform.ml:3082-3098, 3233-3298`, and `transform_v3_helpers.ml:1000-1084` (payment-credential walker).
7. Plutus V3 authority via WebFetch of PlutusLedgerApi.V3.Contexts.hs: `valuePaidTo`/`pubKeyOutputsAt` (staking credential ignored — probe exact), `getContinuingOutputs` (full-address equality vs own input), `findOwnInput`, `valueSpent`.
8. Precedent greps: CU-123 (EVALUATE MATCHING REDEEMER :232, USAGE DATA binds/targets :73/:152-171, read-output-datum-field-* :312-352, FUNCTION EQUALS-BYTES :322, VALUE SPACES placeholder :145, net-relation sentence LIMITATIONS:39), CU-084 placeholder (.cabol:50), lane-id conventions (w1-cu-0040 / w2-cu-123 / w2-cu-105 / w2-cu-007 / w3-cu-0050), `COMPUTE` in GRAMMAR §143 + accepted artifacts, `MOVE` in FC04/FC05, positive `IS OMITTED` in CU-011/016/105/107 (+050), em-dashes in FC05/CU-123/CU-084 comments.
9. `data-equals` prior-use grep across all corpus-idiomatic cabol artifacts; body `CALL "data-equals"` confirmed in CU-040:321, CU-023:260/267/292/299, CU-007:220/248/255/291/302/308, CU-050:540.
10. Layout check (awk): no tabs; all comment lines start col 7; all code lines start col ≥ 8; non-ASCII only em-dashes in comments.

## 4. Not checked (stated, not guessed)

- The unit's pascard/adabasic/karda/cardalog artifacts and their LIMITATIONS sections — out of scope for this one-artifact review (their sections were read only as context for F-2's convention comparison).
- SOURCE.md's wave-level claims ("T-19 selection", "120/120 provenance_ok") — unverifiable without campaign ledgers, which this reviewer is forbidden to touch.
- review-log.jsonl / coverage.jsonl verdict records for CU-040/023/007 (forbidden); their accepted status rests on the ask's own statement that W1/W2 waves are accepted precedent plus their on-disk accepted-shape conventions.
- Runtime/compiled behavior of the artifact (no builds allowed; artifact execution forbidden).
- CU-154 (the other cited relocation precedent) — not read; CU-123 suffices as accepted precedent.
- The boundary-decode claim that non-spending purposes reject at the TAG 1 boundary (LD-C3) — accepted on LOCK/authority semantics, not executed.

## 5. Verdict law note

REVISE per rubric §2 (class-4 repairable + convention finding), consistent with
the campaign's own pilot precedent for false companion claims (REVISE + forced
correction, not REJECT). The false clause is understatement-of-precedent, not
inflated fidelity or fabricated verification data; had it overstated fidelity or
faked gate data, REJECT would be mandatory. One revise round suffices: both
corrections are companion-text edits with exact replacement text given in §2.

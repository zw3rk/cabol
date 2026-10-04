# W7 r1 senior review — CU-127-muesliswap-order-book-contracts × karda

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects)
**A6 confirmed: yes** — every locked-surface form used is authority-sanctioned and the parse
failure is reproduced and logged (below).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30. W7 review
  round 1 (campaign plan T-21). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.karda`
  (sha256 `771e92e520945c8add2dfeb7cb2d952ccfa5ed8bbf22de7ce586485ae5a3dbf0` — verified this
  session; matches the ask and the coverage.jsonl row verbatim).
- **Corpus source of record:** `order-validator/src/Cardano/MuesliSwapOrderValidator/OrderValidator.hs`
  @ `bdd5b2f344697b3d866d12918e1a03c9009bc3e9`, read IN FULL (183 lines); sha256 verified
  `96677cc0436775a2b0c4e9091c75955033b3739784316b6d075daa1e5fc68748` — matches the ask, the
  artifact header (`:6`), and SOURCE.md (`:10`).
- Bias control honored: the translator self-report was never requested or reconstructed;
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited claim-by-claim against the source,
  the artifact, the style guide, the locked fixture, and coverage.jsonl, and no companion
  claim was credited as proof of anything I did not independently verify.

## Six rubric classes

### 1. Fidelity — no findings (blocking clear)

Every policy-bearing element of the source is either translated or recorded:

- **CancelOrder** (source `:87-88`, `checkSig` `:148-149` = `txSignedBy info (oCreator order)`):
  translated exactly as `require["signature does not match creator in datum";(datum`creator) in tx`signatories];`
  (artifact `:117`) — the source's own trace string as the require message (source `:88`, verbatim),
  the KRD-10 membership idiom over the checked signatory list, key read from the decoded datum,
  no literal (KRD-12). Lambda ends `1b` (artifact `:118`, KRD-07).
- **FullMatch** (source `:89-91` = `correctFull` `:141-146` ∧ `twoParties` `:151-156`): every
  leg it depends on is inexpressible on the locked surface and is recorded, not approximated —
  `getsValue`/`resolvePubKeyHash` output scan with address→pkh projection (`:108-118`, error
  `:111`), `orderedValue` singleton construction (`:100-102`), `lovelaceValueOf 1500000`
  thresholds (`:144-146`), `ownInValue` via `findOwnInput` (`:104-106`),
  `isOwnScriptInput`/`scriptAddress` own-input scan (`:120-129`), `inputValueFromScript`
  (`:131-136`), and the `[_,_]` exactly-two count (`:151-156`, pattern at `:155`) — all
  KRD-15(5)/(6) gaps, each named with its source lines in the artifact header (`:67-77`,
  `:103-107`) and LIMITATIONS karda `:50-53`. No surrogate condition was fabricated for them
  (the KRD-10 surrogate prohibition, correctly applied).
- **Redeemer-blind soundness** (the load-bearing judgment): no redeemer reaches the locked
  policy (KRD-15(4)), so one body serves both arms. The artifact states the adjudicated
  standard explicitly — "sound only if every tx it admits is still accepted by the source
  under some arm (the adjudicated CU-212/CU-138 soundness rule)" (artifact `:59-63`) — and the
  stated guard {well-formed datum ∧ creator signs} is exactly the source's CancelOrder
  acceptance set (source `:88`, `:148-149`), so no artifact-admitted spend is refused under
  every arm. I verified the rule's provenance: CU-212 karda W2-r2 REVIEW `:52` records
  "nothing is admitted that the source refuses under every arm (the CU-138 rule)", and both
  cells are `accepted-pending-route | ACCEPT (W2 round 2, FINAL)` in coverage.jsonl. The
  structure here is identical to the accepted CU-212 artifact (its admitted set equals the
  settle arm's set while other arms refuse some of those txs under their own redeemers), so
  this posture is squarely inside the adjudicated rule, not an extension of it. See O-2 for
  the actual-redeemer nuance, recorded for the controller, not a defect.
- **Maximality claim** ("the maximal expressible redeemer-blind subset", artifact `:66-67`):
  verified — no other source leg has a locked spelling (the FullMatch legs need
  output/input/value views, KRD-15(5)/(6)), so nothing expressible was left unstated.
- **Net acceptance relation** (artifact `:79-86`; LIMITATIONS karda `:50` "net relation
  strictly stronger, liveness loss on the match path"): verified against the source —
  artifact admits ⊆ source admits (every admitted spend is CancelOrder-valid); source-valid
  FullMatch spends without the creator's signature are artifact-refused (liveness loss on the
  match path only). KRD-17's mandatory net-relation sentence is present.
- **Datum shape**: source nests `Order` inside `OrderDatum{odOrder}` (`:48-53`, `:72-74`);
  the module record `OrderDatumV1.OrderDatum` flattens to four leaves in source order —
  creator/buyCurrency/buyToken/buyAmount (artifact `:88-102`), disclosed as a "Recorded
  deviation" with the reasoned alternative (nested wrapper leaves creator unreachable under
  single-key lookup, KRD-06 — LIMITATIONS karda `:54`, `:60`). Tag claims verified:
  `unstableMakeIsData` declaration order gives CancelOrder=0/FullMatch=1 over
  `data OrderAction = CancelOrder | FullMatch` (source `:67`) and tag 0 for the
  single-constructor datum — as the header records (artifact `:24-25`, `:90`).
- **Purpose**: spending, preserved — the source's only entry is the typed spending validator
  (`mkOrderValidator` `:85`, wrap `:160-165`); the module remainder is serialization of that
  one validator (`:167-182`), exactly as the header states (artifact `:28-31`). Header
  `purpose: spending` (`:8`) and the combinator call site (`:124`) agree.
- **Line citations**: every source range cited in the header and LIMITATIONS (`48-53`, `67-70`,
  `72-74`, `85`, `86-91`, `88`, `89-91`, `100-102`, `104-106`, `108-111`, `113-118`, `117`,
  `120-122`, `124-129`, `131-136`, `141-146`, `144`, `145-146`, `148-149`, `151-156`, `155`,
  `160-165`, `167-182`) was checked against the file — all accurate.
- The source states no validity-interval/mint/deadline constraint; none was added.

### 2. Surface legality — no findings (blocking clear)

Full code census (python scan, listed under Checks): exactly 10 non-comment lines —
`imports:`PlutusV3`OrderDatumV1;` (artifact `:109`), `orderLogic:{[tx;datum]` (`:114`),
one `require["msg";(datum`creator) in tx`signatories];` (`:117`), `1b` (`:118`), ` };` (`:119`),
`compiledValidator:PlutusV3.spendingValidator[` + `  OrderDatumV1.OrderDatum;` +
`  orderLogic` + ` ];` (`:124-127`), and `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
(`:130`, byte-identical to fixture `:16`). Every line is a byte-shape match of the locked
fixture `test/family/locked_fc01/family_vesting_claim.karda` (sha256 verified this session =
`ad279f33…b6153`, the style-guide pin) with only identifiers/messages substituted — KRD-01/02/03/05/06/07/10/11/14.
`imports:`PlutusV3`OrderDatumV1;` is the named-but-unbuilt datum-module convention,
adjudicated (CU-110 W4-r2 REVIEW `:79-81` "named-but-unbuilt module = the adjudicated CU-019
convention, pilot-r1 ACCEPT O-6/O-7"; `:205-206` "whether the module will eventually exist in
the installed module set … out of scope for artifact review"). Hygiene scan: no tabs, no CR,
no trailing whitespace, no non-ASCII glyphs (KRD-13), no percent comments / `plutus: v3`
preamble / `on Tag:` dispatch / dossier algebra / pre-lock vocabulary (KRD-01/02/13); the only
`ScriptContext` hit is prose in a comment describing the source's type (`:29`). Nothing
outside the frozen module/`imports:`/`constrType`/`cast`/`spendingValidator`/`exportValidator`
extension list (authority HTML grep: combinators present; KRD-15(2)). No cross-language
leakage. Route behavior was NOT used as the legality test (the pre-lock route rejects the
locked fixture itself — reproduced below). W7 context: this row's source defines one
validator, so no subject-selection question arises; unit posture divergence (cabol partial
fail-open vs the other four fail-closed/unstated) is the controller's unit-level
reconciliation item (already recorded as O-3 by this unit's adabasic review), not a per-cell
defect.

### 3. Idiomaticity — no findings (quality clear)

The artifact reads like its accepted same-language precedents, which I read in full: CU-154
(W1-r1 ACCEPT, `w1-cu-0154-karda`), CU-212 (W2-r2 FINAL ACCEPT), and the CU-110 W4-r2 review
record. Shared conventions all present: the 12-key lowercase-dashed provenance block in the
same canonical order (artifact `:1-12` ↔ CU-154 `:1-12`); the locked-layer banner citing the
fixture layer (artifact `:16-17`, KRD-01); `xxxLogic:{[tx;datum] … 1b };` with the fixture's
comment placement before combinator and export (artifact `:111-113`, `:121-123`, `:129` ↔
fixture `:1,9,15`); lowerCamelCase `orderLogic`/`compiledValidator` (KRD-11); source trace
string as the require message (CU-154 used a paraphrase — using the source's exact string is
at least as idiomatic); datum module named `<Datum>V1` with unread fields declared and marked
"ride the datum shape unread" (artifact `:100-102`) matching the adjudicated CU-019/CU-103/
CU-144 "datum-shape fidelity only" banner convention; lane id `w7-cu-0127-karda` — the
KRD-19(2) unit-based form, wave-uniform (`w7-cu-NNNN-karda`), matching coverage.jsonl
verbatim. No non-idiomatic-but-legal constructs found.

### 4. Honesty — no findings (blocking clear)

Every testable claim in the karda sections of SOURCE.md/LIMITATIONS.md/VERIFICATION.md was
audited:

- "no redeemer reaches the locked policy (KRD-15(4),(6)) … the stated guard is sound because
  it is exactly the CancelOrder arm (CU-212/CU-138 rule)" (LIMITATIONS `:49`) — KRD-15(4)/(6)
  say what the lane says; the rule and both citations are real and FINAL-accepted
  (coverage.jsonl + W2-r2 dossiers read; CU-212 REVIEW `:52` words the rule exactly so).
- "needs outputs traversal + toPubKeyHash address resolution … value construction …
  lovelaceValueOf thresholds — all KRD-15(5)/(6) gaps" (LIMITATIONS `:50`) — verified against
  KRD-15(5) ("ledger traversal views … attested only on the pre-lock route; not in the locked
  contract") and (6), and against the source lines cited.
- "twoParties … isOwnScriptInput 124-129 … scriptAddress 120-122 — KRD-15(5)" (`:51`),
  "ownInValue via findOwnInput (104-106)" (`:52`), the 1500000 threshold and all three
  remaining trace strings "recorded in comments, not instantiated" (`:53`) — each verified:
  the strings and constant appear verbatim in the artifact header (`:103-107`) and nowhere in
  the policy body.
- "Datum shape flattened … no nested datum read on this surface, KRD-06" (`:54`) — consistent
  with KRD-06 (single-key `datum`field` lookup is the only attested datum read;
  index-at-depth is documented for TxInfo checked views only) and the adjudicated module
  convention; the flagged judgment call (`:60`) is exactly the right one to flag.
- "field spellings unattested on the locked contract (KRD-12, KRD-15(1)) — module-owned;
  declared unread" (`:55`) — true: `PlutusV3.PubKeyHash` is attested (KRD-11/KRD-14 quotes),
  byte-string/integer field spellings are not; the artifact marks only `creator` as attested
  (artifact `:91-92`).
- "txSignedBy mapped to signatories-membership per KRD-10 … not a deviation" (`:56`) —
  correct: membership traverses the complete checked signatory list (authority `:969-971`),
  which is `txSignedBy`'s semantics.
- "Syntax route not run (lane forbids builds/parsers)" (`:57`) — consistent with VERIFICATION.md
  (the controller's gate ran it) and the W7 lane interlock; nothing claims otherwise.
- "License value 'unknown' taken verbatim … never upgraded or invented" (`:58`) — matches the
  header (`:7`) and SOURCE.md (`:11`) verbatim.
- The header's one loose phrase — "the adjudicated CU-110/CU-128 module convention"
  (artifact `:99-100`) — is recorded as O-1 below (CU-128 karda is same-wave
  `authored-pending-review`, not yet adjudicated); the convention itself IS adjudicated via
  CU-110 (W4-r2 FINAL) and CU-019, so the substantive claim stands. Not an overstated
  fidelity or verification claim.
- No overstated fidelity, no missing limitation for any dropped source element, no
  verification data beyond what the gate produced.

### 5. License/provenance — no findings (blocking clear)

Artifact header carries all required fields with correct values (artifact `:1-12`): unit-id
`CU-127-muesliswap-order-book-contracts`, corpus-row `CC-0127`, source-repo
`https://github.com/MuesliSwapTeam/muesliswap-cardano-contracts`, source-commit
`bdd5b2f344697b3d866d12918e1a03c9009bc3e9`, source-path (verified against the local corpus
tree), source-sha256 (verified this session), license `unknown`, purpose `spending`,
base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date `2026-09-30`, lane
`w7-cu-0127-karda`, reviewer `queued`. The lane matches the coverage.jsonl row verbatim;
`reviewer: queued` is correct — this is round 1 (coverage row: `review: "queued (W7 r1)"`,
`state: authored-pending-review`), the artifact has not been through an earlier round.
License disclosure (the only thing under review for a W7 user-ruling promotion row): recorded
verbatim as `unknown` in the header and SOURCE.md (`:6` "empty corpus record — user promotion
2026-09-30", `:11`), never invented or upgraded — disclosure proper; the underlying license
question was settled by the user on 2026-09-30 and is not re-litigated here.

### 6. Parse evidence — no findings (blocking clear)

VERIFICATION.md (`:35-40`) records the gate: command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. I reproduced it myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Diagnostic, exit code, and mechanical state match the record and the coverage.jsonl row
exactly. Baseline cross-check: the same command on the locked fixture itself
(`test/family/locked_fc01/family_vesting_claim.karda`) exits 1 with the byte-identical
diagnostic — the pre-lock route rejects the locked surface as such (style guide §Verification
note, HARNESS.md baseline), so this artifact's rejection is the expected A6 evidence, not a
defect. A6 determination: (a) every locked-surface form used is authority-sanctioned
(class 2 census); (b) the failure is reproduced and logged — a6_confirmed = true.

## Non-blocking observations (not rubric defects; no action required for this cell)

1. **O-1 — "adjudicated CU-110/CU-128" co-citation.** Artifact `:99-100` calls the module
   convention "the adjudicated CU-110/CU-128 module convention". CU-110 karda is W4-r2 FINAL
   ACCEPT (adjudicated, sufficient on its own); CU-128 karda is same-wave
   `authored-pending-review` in coverage.jsonl — not yet adjudicated. Prose provenance
   imprecision only; the substantive convention is adjudicated and correctly applied.
2. **O-2 — redeemer-blind net relation, actual-redeemer nuance (for the record).** The
   artifact's "no artifact-admitted spend is source-refused" (artifact `:85-86`) is true under
   the exists-an-arm standard the artifact itself states (`:59-63`) and which the campaign
   adjudicated (CU-212/CU-138, W2-r2 FINAL). Under literal actual-redeemer semantics, a
   creator-signed spend carrying the FullMatch redeemer and failing `correctFull`/`twoParties`
   would be artifact-admitted and source-refused under that redeemer. The accepted CU-212
   artifact has the identical structure (its admitted set equals the settle arm's set while
   the accept/refund arms refuse some of those txs under their own redeemers), so this is the
   adjudicated posture, not a new loosening; only the creator (the party every FullMatch leg
   protects) can sign such a spend. Recorded so the controller sees the nuance was examined.
3. **O-3 — unit-level posture reconciliation (controller item, not this cell).** Same as
   recorded by this unit's adabasic review: the cabol cell renders partial FullMatch legs with
   disclosed fail-open corners (LIMITATIONS cabol `:9-11`) while pascard/adabasic hold
   FullMatch fail-closed and karda/cardalog leave it unstated/fail-closed. Per the review
   instructions this is a unit-level reconciliation item between the unit's languages, not a
   per-cell defect.
4. **O-4 — considered and dismissed: V1-source-on-V3-encoding note.** The cabol cell records
   the "V1 source declared in the locked V3 ScriptContext encoding" stance; the karda
   LIMITATIONS does not. Not a gap here: the locked karda surface offers only the
   `PlutusV3` adapter (no V1 alternative exists to choose), the policy consumes only
   `tx`signatories` (semantics identical across the V1/V3 TxInfo encodings), and the accepted
   CU-154 precedent (also a V1-era source, W1-r1 ACCEPT) carries no such note.

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact → `771e92e5…3dbf0` (matches ask + coverage.jsonl row).
2. `shasum -a 256` on the pinned corpus source → `96677cc0…c68748` (matches ask + header `:6`
   + SOURCE.md `:10`); source read IN FULL (183 lines).
3. `shasum -a 256` on the locked fixture → `ad279f33…b6153` (matches the style-guide pin);
   fixture read in full.
4. `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md → identical to the hashes
   in this unit's adabasic review dossier (companions unchanged since that review).
5. `_build/install/default/bin/karda check <artifact>` from the repo root → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` (A6 reproduction
   above). No build was run; the binary pre-existed.
6. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, byte-identical diagnostic (baseline cross-check).
7. Python census of the artifact: 130 lines, 10 code lines (listed in class 2), 0 tabs,
   0 CR, 0 trailing whitespace, 0 non-ASCII bytes; every non-blank non-code line is a
   `/`-comment; pre-lock keyword scan clean (`plutus: v3`, `ScriptContext` as code, `on Tag`,
   `ctx:`, `%` — no code hits).
8. Read SOURCE.md, VERIFICATION.md, LIMITATIONS.md in full; audited every karda-section claim.
9. Read-only coverage.jsonl lookups: CU-127 karda row (lane/sha/diagnostic/exit/state match
   the header and VERIFICATION.md verbatim) and precedent rows CU-154 karda
   (`accepted-pending-route | ACCEPT (W1 round 1)`), CU-212/CU-138 karda (`ACCEPT (W2 round
   2, FINAL)`), CU-110 karda (`ACCEPT (W4 round 2, FINAL)`), CU-128 karda
   (`authored-pending-review` — basis of O-1).
10. Read in full: CU-154 `.karda`, CU-212 `.karda`; read CU-212 W2-r2 REVIEW (rule wording),
    CU-110 W4-r2 REVIEW (module-convention adjudication), this unit's adabasic W7-r1 REVIEW
    (unit context, O-3).
11. Style-guide audit: `sections/karda.md` read in full; every KRD citation in the artifact
    and LIMITATIONS checked against its rule text.
12. grep of the Phase 8 authority HTML: `spendingValidator`/`exportValidator` present (11
    hits); FC00-FC07 karda example directories confirmed present under
    `examples/family/contracts/`.

## What I did NOT check

- The four sibling-language artifacts of this unit (cabol/pascard/adabasic/cardalog) were not
  parsed or reviewed — out of scope for this cell; their gate rows were read in coverage.jsonl
  only as context for O-3 (the adabasic cell's own r1 review, already ACCEPT, was read for
  unit context).
- The controller's "(snapshot copy)" execution environment for the recorded gate was not
  reconstructed; I ran the live `_build/install/default/bin/karda` binary directly instead.
- No claim about the underlying license of MuesliSwapTeam/muesliswap-cardano-contracts was
  investigated (user-settled 2026-09-30; only the disclosure was judged, and it is proper).
- The corpus catalogue row for CC-0127 was not independently opened; the ask's record
  ("license unknown") and the verbatim header/SOURCE.md disclosure were the judged material.
- SOURCE.md's "(5/5 provenance_ok)" controller-tally was not auditable from the repo; the
  verifiable substance (source sha256) was re-verified independently and matches.
- No dune build or make was run (prohibited); the parse used the pre-existing binary.

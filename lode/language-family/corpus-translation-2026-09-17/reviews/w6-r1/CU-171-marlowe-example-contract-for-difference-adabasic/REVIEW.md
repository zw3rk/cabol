# REVIEW — CU-171-marlowe-example-contract-for-difference × adabasic (W6 r1)

- **Verdict: ACCEPT** — recorded **accepted-pending-route** per the verdict law (a6_confirmed is true and the route rejects).
- **a6_confirmed: true.**
- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md), date 2026-09-30. Campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W6 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.abas`
  (sha256 `3862c8a9a6818c7b57b58224da0efa8e47ef9dcd6942e72c3ab23739b937a8f1`, verified
  myself with `shasum -a 256` — matches the ask's expected hash).
- Source of record: `marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f`,
  `marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml` — read IN FULL this
  session (336 lines); sha256 `d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b`
  verified myself against the pinned corpus copy (the corpus directory uses the short pin
  `99f432d8ef9d`; the ask's long-pin path resolved to it) and it matches the ask's expected hash.
- Bias control: the translator's self-report was neither requested nor reconstructed; the
  controller-assembled SOURCE.md/LIMITATIONS.md claims were audited against reality and none
  was credited as proof.

## Verdict header line

`unit_id=CU-171-marlowe-example-contract-for-difference, language=adabasic, verdict=ACCEPT (accepted-pending-route), a6_confirmed=true`

## What the artifact is

A locked-surface AdaBasic spending validator (169 lines: 132 lines of apostrophe provenance
notes, then `CONTRACT FamilyMarloweContractForDifference` / `TARGET PlutusV3` / one
`VALIDATOR ContractForDifference` with `SPENDING CONTEXT Ctx` and a `SELECT CASE REDEEMER`
over the four Marlowe `InputContent` classes, every arm a keyed `REJECT`) rendering the
embedded Marlowe contract-for-difference definition (yaml `:41-182`) in the CU-145 reject-all
posture (ABA-22), with the net acceptance relation stated in the notes and in LIMITATIONS.md.

## Six rubric classes

### 1. Fidelity — PASS (no findings)

Judged per the W6 track instruction: against the pinned Marlowe V1 semantics the artifact
cites and the unit's declared subject selection (the embedded contract as a spending
stand-in; role-payout `Withdraw` → rewarding and the role-token `Mint` → minting recorded
as purpose gaps), not against a direct Plutus-port expectation.

Every policy-bearing element of the source is traceable in the header notes or recorded in
LIMITATIONS.md — I verified each cite against my own full read of the yaml:

- Margins: party 20000000 (`:42-50`, amount at `:45`), counterparty 30000000 (`:53-61`,
  amount at `:56`) — documented at artifact `:33-35`, `:80-81`, `:126-127`; gap recorded
  (deposit legs unverifiable, LIMITATIONS adabasic bullet 4/8).
- Choice bounds [0,1000000000] and names "Price in first window" (`:67-74`, bounds `:69-70`)
  and "Price in second window" (`:80-87`, bounds `:82-83`) — documented at artifact `:37-41`,
  `:149-151`; gap recorded.
- Settlement algebra: `gt` decrease path (`:89-99`), `let Decrease = first - second`
  (`:101-112`), pay `if Decrease < 30000000 then Decrease else 30000000` from
  CounterpartyRoleToken to PartyRoleToken (`:114-130`, cap at `:121`, from `:125-126`,
  to `:127-129`); `lt` increase path (`:132-142`), `let Increase = second - first`
  (`:144-155`), pay capped at 20000000 (`:164`) from Party to Counterparty (`:157-173`);
  tie → close (`:174`) — all documented at artifact `:41-48` with correct cites; gap recorded
  (settlement inexpressible, LIMITATIONS bullet 6).
- Six timeout fences 1929587625000 (`:181`), 1961123625000 (`:179`), 1645590825000 (`:64`),
  1645590885000 (`:77`), 2024195625000 (`:177`), 2087267625000 (`:175`) — artifact `:36-41`
  cites each correctly; six-fence count and unrenderability recorded (LIMITATIONS bullet 5).
  The "six When nodes / four action stages + two bare gates" shape claim (artifact `:30-32`)
  matches the yaml structure exactly; all four action-stage timeout continuations are close
  (`:182,:180,:178,:176`) as stated.
- Ada-as-empty-token (`:46-47,:57-58,:122-123,:165-166`) — verified, cited at artifact `:27-28`.
- Scenario trace (prices 10 ADA `:270`, 25 ADA `:294`; increase 15 of the 20 ADA margin;
  party redeems 5, counterparty redeems 45; `:310-334`) — arithmetic and balance checks
  (`CheckBalance` Party 67, Counterparty 77) all consistent; documented at artifact `:19-25`.
- Pinned-semantics citations verified line-exact in the corpus copy:
  `Core/V1/Semantics/Types.hs` — `InputContent = IDeposit AccountId Party Token Integer |
  IChoice ChoiceId ChosenNum | INotify` at `:337-340`, `ChoiceId` name+Party at `:162`,
  `Party = Address | Role` at `:122-127`, `AccountId = Party` at `:140`, `Timeout = POSIXTime`
  at `:143`; `Marlowe/Scripts/Types.hs` — `MarloweInput = [MarloweTxInput]` at `:85`,
  `Input | MerkleizedTxInput` at `:88-89`, constructor indices 0/1 at `:105`;
  `Core/V1/Semantics.hs` — When interval gate `endTime < timeout` / `timeout <= startTime` /
  interior-ambiguity at `:620-630`, deposit exact account/party/token/amount match at
  `:684-694`, choice id+bounds match at `:695-696`, `applyInput` When-only at `:736-738`
  with catch-all `ApplyNoMatchError` at `:733` and `ApplyAllNoMatchError` at `:793`,
  `refundOne` on Close at `:594-598`.
- The INotify arm's coincide claim ("the contract defines no Notify action, so the source
  itself rejects this class") is true — every case in the yaml is a Deposit or a Choice; an
  INotify input hits the case-match failure path (`Semantics.hs:733` via `:736-738`).
- Net relation "strictly stronger (rejects strictly more)" is correct: the artifact's
  acceptance set is empty; the source's is not (the scenario itself completes), so the
  inclusion is strict. "Must not be deployed in the source's place" is stated in both the
  artifact (`:133`) and LIMITATIONS.md (`:32`).

No silent simplification found: nothing is dropped from the record, and no leg pretends to
be verified. Purpose not swapped (spending stand-in for the contract-UTxO-spending Marlowe
semantics; dual purposes recorded as gaps and judged as recordings, per the ask).

### 2. Surface legality — PASS (no findings)

Every form is sanctioned; A3 judged by sanction, not route acceptance:

- `CONTRACT Family<Phrase>` / `TARGET PlutusV3` / `VALIDATOR <Name>` / indented
  `SPENDING CONTEXT Ctx` / `END VALIDATOR` / `END CONTRACT` — the locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas:1-2,5-6,14-15` (fixture sha256
  `964b9604…` re-verified myself, matches the style guide). Locked `TARGET PlutusV3`
  spelling, not the pre-lock `Cardano.PlutusV3` (ABA-03).
- Apostrophe comments only (ABA-02/LD-A3); no `*>`, `%`, `//`, `{}`, `REM` (grep clean).
- `SELECT CASE REDEEMER` / `CASE <label>` / `CASE ELSE` / `END SELECT` — the LD-A4
  authority-supplemental form (style guide ABA-12). CASE labels `IDeposit`/`IChoice`/
  `INotify` are the source domain's InputContent constructor names — same convention as the
  accepted CU-145 ladder (`ProposePayment`/`AddSignature`/`Cancel`/`Pay`, source redeemer
  constructors) and the CU-170 sibling; redeemer access is bare selection only (LD-A4).
- `REJECT "message"` — ABA-06/LD-A4 form; four messages, one per leg, `CASE ELSE` carrying
  `"unsupported redeemer"` exactly as the LD-A4 example and CU-145/CU-017 precedents do.
- No USES, no DIM — optional constructs; the no-datum posture is the accepted CU-142
  precedent (verified: CU-142 `.abas:40-42` — no USES/no DIM because the state-machine datum
  cannot be a typed record), justified here at artifact `:75-84`.
- No banned/pre-lock tokens: `grep -nE 'MATCH|WHEN OTHER|WITH DATUM|TRANSACTION_|CONST |FOR
  EACH|WHILE |REM |%|//|\*>|\{|\}'` → no matches; no tab characters (`grep "$(printf '\t')"`
  and `awk /\t/` → none).
- No cross-language leakage; one surface throughout (ABA-19).

### 3. Idiomaticity — PASS (no findings)

- Naming: `FamilyMarloweContractForDifference`, `ContractForDifference`, `Ctx` — ABA-17
  PascalCase shapes; matches the FC00 idiom (`CONTRACT FamilyAlwaysAccept`) and the CU-170
  sibling (`FamilyMarloweEscrow`/`Escrow`).
- Layout: 4/8/12-space indentation for SELECT/CASE/REJECT — byte-consistent with the
  accepted CU-145 artifact (`SELECT CASE REDEEMER` at 4, `CASE` at 8, `REJECT` at 12).
- Header convention: lowercase `key: value` provenance lines, lane id `w6-cu-0171-adabasic`
  (accepted W4 precedent shape `w4-cu-0145-adabasic`), long apostrophe provenance block —
  all match the accepted prior-wave artifacts (CU-145, CU-017, CU-142) rather than deviating
  from any accepted precedent.
- One message per inexpressible leg with a rationale comment in the arm — the ABA-22 DO
  shape (CU-017).

### 4. Honesty — PASS (no findings)

Every testable SOURCE.md/LIMITATIONS.md claim audited:

- "Reject-all … accepts nothing; strictly stronger than the source … must not be deployed"
  (LIMITATIONS `:32`) — true against the artifact bytes and the semantics.
- "No USES/DIM … unrepresentable" (`:33`) — true; no USES/DIM in the artifact, CU-142
  precedent confirmed.
- "Role-token authorization inexpressible … no Ctx.Signers gate rendered" (`:34`) — true;
  no Signers reference in the artifact; the yaml contains only role tokens (no
  PaymentKeyHash anywhere), so the FAM-2/ABA-16 "invented identity" reasoning is sound and
  the CU-146-rule citation is the accepted W4 posture.
- "Six timeout fences unrenderable … no sanctioned constant-literal spelling" (`:35`) —
  fence count verified (six); the "no corpus artifact compares ValidityStart against a
  literal" claim verified by grep across all prior-wave `.abas` artifacts
  (`ValidityStart (<|>|<=|>=) <digit>` → zero matches; all comparisons are against decoded
  datum fields).
- Settlement-inexpressible, purpose gaps (rewarding/minting), redeemer-payload-unattested
  (`:36-38`) — all true against the surface inventory (ABA-08/ABA-20 table).
- The lane-uncertainty note ("parse route not run per work-order prohibition; structural
  greps run instead") is a process claim I cannot falsify from artifacts; its substance
  (no banned tokens, no tabs) I re-verified myself and it holds. The unit-level
  VERIFICATION.md parse gate is the controller's and I reproduced it (class 6 below).
- Nothing in SOURCE.md overstates: the adabasic section's description matches the artifact
  byte-for-byte in posture, structure, and disclosure inventory.
- No fabricated verification data found; the recorded diagnostic matches my own run exactly.

### 5. License/provenance — PASS (no findings)

Header block (artifact `:1-12`) carries all required fields with correct values, each
verified this session: unit-id + corpus-row CC-0171, repo `marlowe-lang/marlowe-cardano`,
pin `99f432d8ef9dbd1b52b7fa089254de15913b490f`, path, source sha256 (matches my `shasum`),
license Apache-2.0 (matches the corpus row), base commit `2c2700dcc…`, date 2026-09-30,
lane `w6-cu-0171-adabasic`, purpose `spending`. `reviewer: queued` is the correct spelling
for a first-round artifact (the queued-plus-reviewer-id form is only for artifacts already
through an earlier round; this is W6 r1).

### 6. Parse evidence — PASS (no findings)

- VERIFICATION.md records the adabasic gate: command, exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic
  `…CU-171-marlowe-example-contract-for-difference.abas:136:1: [ABAS-E2101]`.
- I reproduced it myself from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.abas`
  → exit 1, output
  `…/CU-171-marlowe-example-contract-for-difference.abas:136:1: [ABAS-E2101] TARGET requires a dotted target name`.
  Identical path:line:code to the recorded diagnostic (the route truncates before the
  message; VERIFICATION.md records the first diagnostic line up to the code, which matches).
- The failure is on line 136 = `TARGET PlutusV3` — the LOCKED spelling the pre-lock route
  rejects (it demands a dotted name, i.e. the retired `Cardano.PlutusV3`, ABA-03). This is
  the sanctioned-form-rejected-by-pre-lock-route case: evidence, not a defect (A6).

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form in the artifact is sanctioned by the
locked fixture, the Phase 8 authority (LD-A3/LD-A4), and the style guide — see class 2;
(b) the parse failure is reproduced by me and logged in VERIFICATION.md — see class 6.
Verdict recorded ACCEPT (accepted-pending-route) per the rubric's verdict law.

## Checks run (this session, by me)

1. `shasum -a 256` artifact → `3862c8a9…` matches the ask's expected hash.
2. `shasum -a 256` pinned corpus yaml → `d0df1d14…` matches the row's expected hash; read
   the file in full (336 lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…`
   matches the style guide's normative fixture hash.
4. Parse gate reproduction (exact command above) → exit 1, diagnostic
   `…abas:136:1: [ABAS-E2101] TARGET requires a dotted target name`.
5. Banned-token grep (`MATCH|WHEN OTHER|WITH DATUM|TRANSACTION_|CONST |FOR EACH|WHILE |REM |%|//|\*>|{|}`) → no matches; tab grep (`printf '\t'` + `awk /\t/`) → no tabs.
6. `ValidityStart` vs numeric-literal grep across all prior-wave `.abas` corpus artifacts → zero matches (claim verified).
7. Semantics/Types line-cite verification via `sed -n` against the pinned corpus copy
   (Types.hs `:122-145`, `:160-165`, `:335-342`; Scripts/Types.hs `:83-91`, `:103-107`;
   Semantics.hs `:592-600`, `:618-632`, `:682-698`, `:730-740`, `:790-796`).
8. Precedent verification: read w4-r1 REVIEW.md verdict headers for CU-142/CU-145
   (ACCEPT, accepted-pending-route, a6_confirmed=true) and the CU-146 dossier header; read
   the CU-145, CU-017, CU-142, CU-170 `.abas` artifacts for convention comparison.
9. Yaml line-cite audit of every `:NNN` reference in the artifact header against my own
   full read of the source (all listed in class 1; all correct).

## What I did NOT check

- I did not run `dune build`/`make` (prohibited by the ask); the `_build/install/default/bin/adabasic`
  binary pre-existed and was used as instructed. No staleness signal arose.
- I did not verify the lane's process claim that it ran structural greps in-session
  (unfalsifiable from artifacts; I re-ran the substance myself — it holds).
- I did not review the unit's four sibling-language artifacts (cabol/pascard/karda/cardalog)
  — out of scope for this per-artifact review; consistency of subject selection across the
  unit was checked only at the level of the SOURCE.md summaries.
- I did not consult `coverage.jsonl`/`review-log.jsonl`/`units.jsonl`/`campaign.lock.json`/
  `catalogue-map.jsonl`/STATUS.md — no such files exist anywhere under `lode/` (searched);
  precedent acceptance was instead established from the per-round REVIEW.md verdict headers,
  which I read directly.
- I did not read `waves/W6-selection.md`; the ask itself states the W6 model-translation
  framing, which is the material fact I relied on.
- I did not execute any corpus code; corpus repository files were only read.

## Findings

None. Zero findings across all six classes; the artifact stands as-is
(accepted-pending-route).

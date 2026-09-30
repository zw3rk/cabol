# REVIEW — CU-171-marlowe-example-contract-for-difference × adabasic (W6 r2, post-acceptance controller-fix verification)

- **Verdict: ACCEPT** — recorded **accepted-pending-route** per the verdict law (a6_confirmed is true and the route rejects). FINAL at this round.
- **a6_confirmed: true.**
- **Controller fix verified: yes** (see "Controller-fix verification" — every factual element re-derived from the pinned sources by my own reads; comment-only confirmed from the commit diff; no defect introduced or masked).
- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md), date 2026-09-30. Campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W6 review round 2 (campaign plan T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.abas`
  (sha256 `f3b2904ce0dac0750cc38abcfe5c9b4da3a1925a6027ddc8bd3ce1759fdd52a6`, verified myself with
  `shasum -a 256` — matches the ask's expected hash; differs from r1's recorded `3862c8a9…`, consistent
  with the controller fix changing bytes).
- Source of record: `marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f`,
  `marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml` — read IN FULL this
  session (336 lines); sha256 `d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b`
  verified myself; matches the ask's expected hash.
- Bias control: translator's, reviser's and controller's notes were not credited as proof; the
  sibling r1 reviews (CU-176/CU-169) that prescribed the fix wording were treated as claims and
  every load-bearing fact was re-derived from the pinned repo by my own reads. SOURCE.md /
  LIMITATIONS.md are controller-assembled and were audited against reality, none credited as proof.

## Verdict header line

`unit_id=CU-171-marlowe-example-contract-for-difference, language=adabasic, verdict=ACCEPT (accepted-pending-route), a6_confirmed=true`

## What the artifact is

A locked-surface AdaBasic spending validator (172 lines: 137 apostrophe comment/provenance lines,
then `CONTRACT FamilyMarloweContractForDifference` / `TARGET PlutusV3` / one `VALIDATOR
ContractForDifference` with `SPENDING CONTEXT Ctx` and a `SELECT CASE REDEEMER` over the four
Marlowe `InputContent` classes, every arm a keyed `REJECT`) rendering the embedded Marlowe
contract-for-difference definition (yaml `:41-182`) in the CU-145 reject-all posture (ABA-22),
with the role-payout boundary now correctly recorded as a second spending script (controller fix)
and the net acceptance relation stated in the notes and LIMITATIONS.md.

## Controller-fix verification (corrections_verified)

The fix claimed: banner paragraph rewritten from "run on the rewarding role-payout validator and
are a recorded non-spending-purpose gap (ABA-20), as is the role-token mint (:25-32)" to the
sibling-reviewer-prescribed wording ("run on the separate role-payout spending validator (role
token required in valueSpent; withdrawn by spending the payout UTxO -- per Run.hs withdrawFunds)
and are a recorded second-script gap (ABA-20: no value access, no pair-datum schema), while the
role-token mint (:25-32) is the one minting-purpose gap"); the unit LIMITATIONS adabasic bullet
updated to match; comment-only. **Verified in full:**

1. **Diff is exactly as described and comment-only.** `git show a7cf7f6bd -- <artifact>`: the only
   `.abas` hunk replaces 2 apostrophe-comment lines (old `:55-56`) with 5 (new `:55-60`); every
   changed line is `'`-prefixed; no code form (lines 138–172) touched. LIMITATIONS.md adabasic
   bullet rewritten as claimed (1 hunk). Artifact went 169 → 172 lines.
2. **The corrected facts are true at the pin (my own reads, this session):**
   - `marlowe/src/Language/Marlowe/Scripts.hs:12-13` — `payoutValidator :: PlutusScript
     PlutusScriptV2` (compiled `scripts/marlowe-rolepayout.plutus`, present at
     `marlowe/scripts/`, `"type": "PlutusScriptV2"`), declared beside `marloweValidator` — a
     **second script**, as the fix says.
   - `marlowe/test/response-to-audit-report.md` (~`:2071-2090`): `rolePayoutValidator =
     mkTypedValidator @TypedRolePayoutValidator … wrap = Scripts.mkUntypedValidator
     @(CurrencySymbol, TokenName) @()` and `mkRolePayoutValidator (currency, role) _ ctx =
     Val.singleton currency role 1 \`Val.leq\` valueSpent (scriptContextTxInfo ctx)` — a typed
     **spending** validator (pair datum, unit redeemer) whose body requires the **role token in
     valueSpent**. Exactly the fix's parenthetical.
   - `marlowe-cli/src/Language/Marlowe/CLI/Run.hs:814-880` — `withdrawFunds` queries UTxOs at the
     role validator's address and builds `spend = buildPayFromScript roleScript (Just roleDatum)
     roleRedeemer . fst <$> utxos` — the withdrawal is effected by **spending the payout UTxO**,
     not a reward withdrawal.
   - `marlowe-cli/src/Language/Marlowe/CLI/Export.hs:676-699` — `buildRoleDatum (Token
     currencySymbol tokenName) = … toBuiltinData (currencySymbol, tokenName)` and
     `buildRoleRedeemer = … toBuiltinData ()` — the datum is a **pair** (supports the fix's "no
     pair-datum schema" gap classification; in-file type declarations are pre-lock only per
     ABA-20).
   - No reward script exists in the Marlowe setup at this pin — nothing in `Scripts.hs` or the
     withdrawal path touches the rewarding purpose. The old "rewarding" label was false; the fix
     corrects it.
3. **Wording matches the sibling prescription and applied sibling fixes.** The CU-176 r1 F-1
   prescription (`reviews/w6-r1/CU-176-…-adabasic/REVIEW.md`, "Exact corrections" item 2) demands
   exactly this reading; the applied CU-169 sibling banner (`CU-169-….abas:43-48`) carries the
   same wording modulo per-cell yaml cites. CU-171's new `:55-60` matches it (and the ask's quoted
   form verbatim).
4. **No residue and no masking.** `grep -n 'rewarding' <artifact>` → no matches; family-wide grep
   across CU-169/170/171/172/175/176/182 `.abas` → no matches (matches the commit's "rewarding
   residue: zero"). The LIMITATIONS count "four revised adabasic siblings" is accurate: r1 REVISE
   verdicts on this finding = CU-169, CU-172, CU-176, CU-183 (verdict headers read in
   `reviews/w6-r1/`); CU-170/CU-174 r1-ACCEPTed clean; the three r1-ACCEPTed-with-mislabel cells
   (CU-171/175/182) are exactly the three the commit says it controller-fixed.
5. **Ledger records it** (read-only check): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   CC-0171 adabasic row carries `controller_fix = "2026-09-30 post-acceptance controller fix: …
   comment-only; r2 focused confirmation queued"`, `artifact_sha256 = f3b2904c…` (matches disk),
   and a refreshed `diagnostic = …abas:139:1: [ABAS-E2101]` that matches my own parse run.
6. **Policy preserved, no defect introduced or masked.** The diff touches only the one comment
   paragraph; the SELECT CASE/REJECT code, posture (reject-all, ABA-22), net-relation statement,
   and all other notes are byte-identical. The new text makes the record strictly more accurate
   (second spending-script gap + one minting gap, replacing a false purpose label).

## Six rubric classes (scored afresh; the r1 ACCEPT does not carry)

### 1. Fidelity — PASS (no findings)

Judged per the W6 track instruction: against the pinned Marlowe V1 semantics the artifact cites
and the unit's declared subject selection (the embedded contract as a spending stand-in; the
role-payout second spending script and the role-token mint recorded as gaps), not against a
direct Plutus-port expectation. I read the yaml in full (336 lines) and audited every
policy-bearing element:

- Margins: party 20000000 (`:42-50`, amount `:45`), counterparty 30000000 (`:53-61`, amount
  `:56`) — artifact `:33-35`, `:83-84`, `:126-127`, arm `:146-147`; gap recorded (LIMITATIONS
  adabasic, settlement bullet).
- Choice bounds [0,1000000000] and names "Price in first window" (`:67-74`) / "Price in second
  window" (`:80-87`) — artifact `:37-41`, `:101-103`, arm `:152-153`; gap recorded.
- Settlement algebra: `gt` decrease path (`:89-99`), `Decrease = first − second` (`:101-112`),
  pay `min(Decrease, 30000000)` from CounterpartyRoleToken to PartyRoleToken (`:114-130`); `lt`
  increase path (`:132-142`), `Increase = second − first` (`:144-155`), capped 20000000
  (`:157-173`); tie → close (`:174`) — artifact `:41-48`; gap recorded (LIMITATIONS bullet 6).
- Six timeout fences 1929587625000 (`:181`), 1961123625000 (`:179`), 1645590825000 (`:64`),
  1645590885000 (`:77`), 2024195625000 (`:177`), 2087267625000 (`:175`) — artifact `:32-41` cites
  each correctly; all four action-stage timeout continuations are close (`:182,:180,:178,:176`)
  as stated (`:32`); six-fence count and unrenderability recorded (LIMITATIONS bullet 5).
- Ada-as-empty-token (`:46-47,:57-58,:122-123,:165-166`) — artifact `:26-28`.
- Role-token mint `:25-32`, Withdraw ops `:312,:325` (post-fix cites) — verified in the yaml;
  the mint is correctly the one minting-purpose gap.
- Scenario trace: prices 10000000 (`:270`) / 25000000 (`:294`); party redeems 5 (62→67,
  `:310-321`), counterparty 45 (32→77, `:323-334`) — artifact `:19-25` consistent; balance checks
  verified.
- Pinned-semantics citations verified line-exact by my own `sed` reads this session:
  `Core/V1/Semantics/Types.hs` — InputContent three-ctor at `:337-340`, `ChoiceId` name+Party at
  `:162`, `Party = Address | Role` at `:122-127`, `AccountId = Party` at `:140`, `Timeout =
  POSIXTime` at `:143`; `Scripts/Types.hs` — `MarloweInput = [MarloweTxInput]` at `:85`,
  `Input | MerkleizedTxInput` at `:88-89`, indices 0/1 at `:105`; `Core/V1/Semantics.hs` — When
  interval gate (`endTime < timeout` / `timeout <= startTime` / ambiguity) at `:620-630`, deposit
  exact match at `:684-694`, choice id+bounds at `:695-696`, `applyInput` When-only with
  `ApplyNoMatchError` catch-all at `:733-738`, `ApplyAllNoMatchError` at `:793`, `refundOne` on
  Close at `:594-598`.
- The INotify arm's coincide claim is true: every case in the yaml is a Deposit or a Choice (and
  the two bare gates `:63,:76` carry `when: []`), so an INotify input hits the case-match failure
  path (`Semantics.hs:733` via `:736-738`).
- Net relation "strictly stronger (rejects strictly more)" is correct: the artifact's acceptance
  set is empty; the source's is not (the scenario completes). "Must not be deployed in the
  source's place" stated in the artifact (`:136`) and LIMITATIONS (`:32`).

No silent simplification; purpose not swapped; dual/multi-boundary subjects (role-payout second
spending script, minting) recorded as gaps and judged as recordings — the recording is now
factually correct post-fix.

### 2. Surface legality — PASS (no findings)

A3 judged by sanction, not route acceptance:

- Skeleton `CONTRACT Family<Phrase>` / `TARGET PlutusV3` / `VALIDATOR <Name>` / indented
  `SPENDING CONTEXT Ctx` / `END VALIDATOR` / `END CONTRACT` (artifact `:138-142,171-172`) — the
  locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256 `964b9604…`
  re-verified myself, matches the style guide's normative hash). Locked `TARGET PlutusV3`
  spelling, not pre-lock dotted (ABA-03).
- Apostrophe comments only (ABA-02/LD-A3: "AdaBasic comments start with apostrophe or REM; the
  CABOL `*>` marker is rejected" — authority text extracted and read this session); 135 comment
  lines, all `^'`.
- `SELECT CASE REDEEMER` / `CASE <label>` / `CASE ELSE` / `END SELECT` (artifact `:144-170`) —
  the LD-A4 supplemental example, extracted from the Phase 8 authority HTML this session; the
  artifact's `CASE ELSE` arm carries `REJECT "unsupported redeemer"` exactly as the authority's
  example. CASE labels `IDeposit`/`IChoice`/`INotify` are the source domain's InputContent
  constructor names (same convention as accepted CU-145 and the CU-170 sibling); redeemer access
  is bare selection only (LD-A4 sanctions selection; binding beyond it is the recorded ABA-20
  gap).
- `REJECT "message"` quoted, no numeric codes (ABA-06/LD-A4); every arm terminates explicitly
  (ABA-05).
- No USES/DIM — optional constructs; the no-datum fail-closed posture is the accepted CU-142
  precedent (re-checked myself: `CU-142-….abas:38-44` states the same no-USES/no-DIM posture for
  an unreadable state-machine datum), justified here at artifact `:78-87`.
- Banned/pre-lock token grep `MATCH|WHEN OTHER|WITH DATUM|TRANSACTION_|CONST |FOR EACH|WHILE |REM |%|//|\*>|{|}` → no matches; tab check via `awk /\t/` → none.
- No cross-language leakage; one surface throughout (ABA-19).

### 3. Idiomaticity — PASS (no findings)

- Naming `FamilyMarloweContractForDifference` / `ContractForDifference` / `Ctx` — ABA-17
  PascalCase shapes; FC00 `CONTRACT FamilyAlwaysAccept` idiom (style guide §E-tier 3) and the
  CU-170 sibling.
- Layout: SELECT at 4, CASE at 8, REJECT at 12 — consistent four-space-per-level (ABA-18),
  matching the accepted CU-145/CU-170 ladders.
- Header: lowercase `key: value` provenance lines; lane id `w6-cu-0171-adabasic` matches the
  coverage.jsonl `lane` field (ABA-24(2): lane ids match coverage.jsonl) and the accepted W4
  precedent shape (verified myself: CU-145 `.abas:11` `w4-cu-0145-adabasic`, CU-142 `.abas:11`).
- One message per inexpressible leg with a rationale comment in the arm — the ABA-22 DO shape
  (CU-017 precedent).

### 4. Honesty — PASS (no findings)

Every testable SOURCE.md/LIMITATIONS.md claim audited afresh:

- "Reject-all … accepts nothing; strictly stronger than the source … must not be deployed"
  (LIMITATIONS `:32`) — true against the artifact bytes and the semantics.
- "No USES/DIM … unrepresentable" (`:33`) — true; CU-142 precedent re-verified.
- "Role-token authorization inexpressible … no Ctx.Signers gate rendered" (`:34`) — true; no
  Signers reference in the code; the yaml contains only role tokens (no PaymentKeyHash anywhere
  in 336 lines — verified by my full read).
- "Six timeout fences unrenderable … no sanctioned constant-literal spelling" (`:35`) — fence
  count verified (six); ABA-16/FAM-2 open decision per the style guide's ABA-20 table.
- The rewritten role-payout bullet (`:37`) — every element verified against the pinned sources
  this session (see Controller-fix verification); its provenance note ("four revised adabasic
  siblings", "the r1 review of this cell missed the mislabel") — both verified accurate against
  the r1 dossiers' verdict headers and this cell's r1 REVIEW.md (which indeed contains no such
  finding and repeated the 'rewarding' framing in its §1).
- "Redeemer payload binding beyond bare constructor selection is unattested (LD-A4)" (`:38`) —
  matches the style guide ABA-20 table row verbatim.
- "Parse route not run per work-order prohibition; structural greps run instead" (`:39`) —
  process claim not falsifiable from artifacts; its substance (no banned tokens, no tabs) I
  re-ran myself and it holds; the unit-level parse gate is the controller's and I reproduced it
  (class 6).
- SOURCE.md adabasic section matches the artifact bytes in posture, structure, and disclosure
  inventory.
- No fabricated verification data; my parse run matches the recorded gate (class 6).

### 5. License/provenance — PASS (no findings)

Artifact header `:1-12` carries all required fields, each verified this session: unit-id,
corpus-row CC-0171, repo `marlowe-lang/marlowe-cardano`, pin
`99f432d8ef9dbd1b52b7fa089254de15913b490f`, path, source sha256 (matches my `shasum` of the
pinned yaml), license Apache-2.0 (matches the corpus row), purpose `spending`, base commit
`2c2700dcc…`, date 2026-09-30, lane `w6-cu-0171-adabasic`. `reviewer: queued` is the correct
spelling per ABA-24(1) (filled only by the controller after acceptance; never self-filled); the
ask confirms queued-plus-prose is correct at this round. SOURCE.md carries the same block
(`:3-12`). The ledger records the r1 review (`review = ACCEPT (W6 round 1)`, reviewer
`glm-5.3/w6-r1/…`) and the controller fix (coverage.jsonl, read-only check).

### 6. Parse evidence — PASS (no findings)

- VERIFICATION.md (adabasic section) records command `dune exec adabasic -- parse <artifact>`,
  exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
  `…CU-171-….abas:136:1: [ABAS-E2101]`.
- I reproduced the gate myself from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.abas`
  → **exit 1**, output
  `…/CU-171-marlowe-example-contract-for-difference.abas:139:1: [ABAS-E2101] TARGET requires a dotted target name`.
- The recorded `136:1` is the pre-fix line number (the controller fix added 3 comment lines;
  `TARGET PlutusV3` moved 136 → 139). The ask explicitly anticipates this shift ("record your own
  diagnostic and judge the state, not the stale line number"); the diagnostic *code* (ABAS-E2101)
  and the failing form are unchanged, and the ledger's refreshed diagnostic field reads `:139:1`
  — matching my run. Non-blocking, recorded as an observation.
- The failure is on `TARGET PlutusV3` — the LOCKED spelling the pre-lock route rejects (it
  demands a dotted name, i.e. the retired `Cardano.PlutusV3`, ABA-03; the style guide's parse-route
  note states the route rejects the locked fixture at the base commit). Sanctioned-form-rejected-
  by-pre-lock-route: evidence, not a defect (A6).

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form in the artifact is sanctioned by the locked
fixture (skeleton/spelling, hash re-verified), the Phase 8 authority (LD-A3 apostrophe comments,
LD-A4 SELECT CASE supplemental example — both extracted and read this session), and the style
guide (ABA-02/03/04/05/06/12/17/18/19; ABA-20 gap table); (b) the parse failure is reproduced by
me and logged (VERIFICATION.md records the gate; ledger diagnostic refreshed to my line).
Verdict recorded ACCEPT (accepted-pending-route) per the rubric's verdict law — FINAL at this
round.

## Checks run (this session, by me)

1. `shasum -a 256` artifact → `f3b2904c…` matches the ask's expected hash.
2. `shasum -a 256` pinned corpus yaml → `d0df1d14…` matches the row's expected hash; read the
   file IN FULL (336 lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` matches the
   style guide's normative fixture hash.
4. Parse gate reproduction (exact command above) → exit 1, diagnostic
   `…abas:139:1: [ABAS-E2101] TARGET requires a dotted target name`.
5. `git show a7cf7f6bd -- <unit dir>` → controller-fix diff read; comment-only confirmed;
   LIMITATIONS hunk confirmed; `git log` for the unit (2 commits: author + revise/fix).
6. Pinned-source reads for the fix: `Scripts.hs` (full), `Run.hs:805-880` (withdrawFunds),
   `Export.hs:670-700` (buildRoleDatum/buildRoleRedeemer), `response-to-audit-report.md:2065-2095`
   (mkRolePayoutValidator / valueSpent / mkTypedValidator pair datum), `marlowe/scripts/
   marlowe-rolepayout.plutus` header (PlutusScriptV2).
7. Banned-token grep (`MATCH|WHEN OTHER|WITH DATUM|TRANSACTION_|CONST |FOR EACH|WHILE |REM |%|//|\*>|{|}`) → no matches; tab check (`awk /\t/`) → none.
8. `grep -n 'rewarding'` artifact → none; family-wide across CU-169/170/171/172/175/176/182
   `.abas` → none.
9. Sibling verification: r1 verdict headers + role-payout finding presence for all eight
   Marlowe-family adabasic dossiers (four REVISE on this finding: CU-169/172/176/183; CU-170/174
   clean ACCEPTs; CU-171/175/182 the controller-fixed ACCEPTs); CU-176 F-1 prescription read;
   CU-169 applied wording compared.
10. Pinned-semantics line-cite verification via `sed -n` (Types.hs `:122-145`, `:162`,
    `:337-340`; Scripts/Types.hs `:85`, `:88-89`, `:105`; Semantics.hs `:594-598`, `:620-630`,
    `:684-696`, `:733-738`, `:793`).
11. Phase 8 authority LD-A3/LD-A4 text extracted from the HTML and read (SELECT CASE supplemental
    form; apostrophe/REM comment law).
12. Precedent spot-checks: CU-145/CU-017/CU-142 header lane lines (accepted lane-id convention);
    CU-142 no-USES/no-DIM posture `:38-44`.
13. Coverage.jsonl CC-0171 adabasic row read (read-only): controller_fix, artifact_sha256,
    refreshed diagnostic `:139:1`, lane, review/reviewer fields.
14. Yaml line-cite audit of every `:NNN` reference in the artifact header against my own full
    read of the source (all listed in class 1; all correct, including the post-fix `:312,:325`
    and `:25-32` cites).

## What I did NOT check

- I did not run `dune build`/`make` (prohibited by the ask); the `_build/install/default/bin/adabasic`
  binary pre-existed and was used as instructed. No staleness signal arose.
- I did not decode the compiled `marlowe-rolepayout.plutus` CBOR; the validator-body facts
  (spending type, pair datum, valueSpent role-token check) were verified from the pinned
  `response-to-audit-report.md` source and the CLI usage side (Run.hs/Export.hs) instead — every
  load-bearing element of the fix is covered by those reads.
- I did not verify the lane's process claim that it ran structural greps in-session
  (unfalsifiable from artifacts; I re-ran the substance myself — it holds).
- I did not review the unit's four sibling-language artifacts beyond the SOURCE.md summaries and
  the adabasic-family comparisons needed for the fix verification — out of scope for this
  per-artifact review.
- I did not modify any ledger, artifact, or campaign file; the only writes are this REVIEW.md and
  SHA256SUMS in this dossier.
- I did not execute any corpus code; corpus repository files were only read.

## Findings

None blocking. Zero findings across all six classes; the artifact stands as-is
(accepted-pending-route). Two non-blocking observations, recorded for the controller:

1. Unit `VERIFICATION.md` still records the pre-fix diagnostic line (`:136:1`); the fix shifted
   `TARGET PlutusV3` to line 139 (my run: `…abas:139:1: [ABAS-E2101] TARGET requires a dotted
   target name`, exit 1). The ask anticipates exactly this shift and instructs judging the state,
   not the stale number; the ledger's refreshed diagnostic already reads `:139:1`. No action
   required for acceptance; refreshing the unit file at the next integration pass would be tidy.
2. The fix's "role token required in valueSpent" parenthetical is verified from the pinned
   audit-report validator source and the datum/redeemer design, not by decoding the shipped
   compiled script — noted so the provenance of that verification is explicit.

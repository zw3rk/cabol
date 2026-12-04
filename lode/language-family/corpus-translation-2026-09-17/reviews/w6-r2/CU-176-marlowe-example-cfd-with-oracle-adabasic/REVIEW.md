# VERDICT: ACCEPT (accepted-pending-route) — CU-176-marlowe-example-cfd-with-oracle × adabasic (W6 round 2, FINAL)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-30.
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches
  `.abas:12`, SOURCE.md:11, VERIFICATION.md:4).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.abas`
  (sha256 `0a1128feb1d5ba23e40f881986b8eb681a3dbabc07f475ba26dd0d5165f55950`,
  verified this session — matches the ask; differs from round-1's
  `796817d36566d4729739a7b7bff23bff00a70fbccd56f481201a13f468a84798`, i.e. a
  revision occurred).
- **Verdict law applied:** zero blocking findings in all six rubric classes;
  `a6_confirmed` = **true** and the route rejects → recorded
  **accepted-pending-route**, FINAL at this round per L-5.

## Round-1 corrections — verification on the current bytes

1. **F-1 correction 1 (.abas purpose header)** — applied-exactly. Round-1
   prescribed the four-line reword `' purpose: spending (the Marlowe
   input-application boundary;` / `' the test's Withdraw redemptions spend a
   second PlutusV2` / `' role-payout validator and the role-token mint is
   minting --` / `' both outside this stand-in, recorded gaps)`; the current
   `.abas:8-11` carries it verbatim, character for character.
2. **F-1 correction 2 (banner Withdraw sentence, was .abas:63-66, now :66-72)**
   — applied-exactly. All prescribed elements present: the Withdraw redemptions
   (`:323,:335`) **spend** the role-payout PlutusV2 validator with both citations
   (`marlowe/src/Language/Marlowe/Scripts.hs:12-14`; typed as a spending
   validator in `marlowe/test/response-to-audit-report.md:2071-2090`), "a second
   spending boundary outside this single-validator stand-in", "recorded gap
   (ABA-20 capability gap, not a purpose gap)", and "The role-token mint
   (:25-32) stays a minting-purpose gap".
3. **F-1 correction 3 (LIMITATIONS.md:38)** — applied-exactly. The adabasic
   bullet now reads "Role-payout redemptions (the test's Withdraw operations
   :323,:335) spend the role-payout PlutusV2 validator (…Scripts.hs:12-14; typed
   as a spending validator in …:2071-2090) — a second spending boundary outside
   this single-validator stand-in: recorded gap (ABA-20 capability gap, not a
   purpose gap). The role-token mint (:25-32) is a minting-purpose gap."
   LIMITATIONS.md sha changed `bb57f5d5…` (r1) → `97b36c0f…` (now), consistent
   with exactly this edit.
4. **F-1 correction 4 (controller sibling reconciliation note)** — done, and it
   was a controller action, not an artifact edit. Verified this session:
   `grep -n "rewarding"` over CU-171/CU-172/CU-175 `.abas` files returns nothing;
   CU-171's LIMITATIONS.md:37 carries the corrected wording ("…the separate
   role-payout spending validator … **not a rewarding-purpose boundary**…")
   annotated "Post-acceptance controller fix 2026-09-30, mirroring the r1
   reviewer-prescribed wording in the four revised adabasic siblings". The unit
   family now tells one story about the pinned fact.
5. **F-2 (206-char purpose line)** — applied-exactly. `.abas:8` is now 60
   characters, wrapped over :8-11. Residual over-76 lines (:5 = 95, :6 = 81,
   :195 = 78) are the accepted family convention, not new defects: CU-171
   (w6-r1 ACCEPTed) ships :5 = 83, :6 = 81, and its REJECT line :150 at 78 chars
   is byte-identical text to this artifact's :195; round-1 measured exactly these
   lines and flagged only the 206-char purpose line.

## Six-class scoring (fresh eyes on the current bytes)

### Class 1 — Fidelity: PASS

Every policy-bearing literal, branch, operator, and state transition of the
source traced in the artifact banner or recorded in LIMITATIONS.md. I read the
corpus yaml in full (344 lines, sha256 `b9d709dd…` verified against the ask and
`.abas:6`/SOURCE.md:9) and line-checked every citation:

- Three Lets "ADA asset" 100000000 (:41-42), "Party margin" 20000000 (:44-45),
  "Counterparty margin" 30000000 (:47-48) — artifact :36-38.
- Six When stages incl. two bare `when: []` gates (:74,:87) and all six timeout
  constants — 1929587625000 (:190), 1961123625000 (:188), 1645590825000 (:75),
  2024195625000 (:186), 1645590885000 (:88), 2087267625000 (:184) — artifact
  :38-50,:120,:170-174; all four action stages close on timeout (:191,:189,:187,
  :185) — artifact :40.
- Both choices ("ADA/USD" :77-86, "USD/ADA" :90-99, oracle role, inclusive
  bounds [0,100000000000] :80-81,:93-94) — artifact :46-50.
- Settlement algebra: DivValue(Mul(ADA, Mul(ADA/USD, USD/ADA)), 1000000000000)
  (:100-116), three-way gt/lt/tie (:118-122/:151-155/:183), decrease/increase
  lets (:124-129/:157-162), min-capped account-to-account pays (:131-149 /
  :164-182) — artifact :50-59,:93-110.
- Scenario trace: prices 1200000 (:281) and 700000 (:305); recomputed
  100000000 × 1200000 × 700000 / 10^12 = 84000000; decrease 16000000 =
  min(16000000, 30000000); counterparty redeems 14 (:335), party 36 (:323) —
  artifact :24-30, arithmetic correct.
- Every inexpressible leg recorded (LIMITATIONS adabasic bullets: role-token
  authorization/stage state, redeemer payload binding, settlement value access,
  six POSIX-ms fences, second spending boundary + mint) — none silently
  simplified. Purpose is the expressible one (Marlowe input-application
  spending boundary) with the other boundaries honestly recorded — the rubric's
  "judge the recording, not the gap" case, now with the factually correct
  boundary labels (F-1 fixed).
- Net acceptance relation stated in both places (artifact :166-179, LIMITATIONS
  :33): artifact accepts nothing, strictly stronger — ABA-22 reject-all posture
  per accepted CU-017/CU-145 precedent.

### Class 2 — Surface legality: PASS

The artifact has exactly 16 non-comment code lines (enumerated this session):
`CONTRACT FamilyMarloweContractForDifferenceWithOracle` (ABA-01/17),
`TARGET PlutusV3` (ABA-03 locked spelling), `VALIDATOR
ContractForDifferenceWithOracle` + `SPENDING CONTEXT Ctx` (ABA-04, the only
sanctioned purpose), `SELECT CASE REDEEMER` / `CASE IDeposit|IChoice|INotify` /
`CASE ELSE` / `END SELECT` (ABA-12, the LD-A4 authority-sanctioned supplemental
form; identical skeleton to accepted CU-142 and same-repo CU-170:101-121), four
`REJECT "…"` statements (ABA-06), `END VALIDATOR` / `END CONTRACT`. No
`USES`/`DIM`/`REQUIRE`/`ACCEPT` — their absence is documented with the CU-142
precedent rationale (.abas:112-122). Zero tabs, zero CRs, clean
`END CONTRACT\n` tail, apostrophe-only comments (ABA-02/18), four-space indent
per level (ABA-18). No invented syntax, no pre-lock forms, no cross-language
leakage. The route's E2101 rejection is on `TARGET PlutusV3` — the locked
spelling — so it is the expected pre-lock-route evidence, not a defect (A6).

### Class 3 — Idiomaticity: PASS (no findings)

Matches the accepted W6 Marlowe-family convention end to end: banner-heavy
provenance disclosure, InputContent constructor names as CASE labels
(.abas:152-154, CU-170 precedent), one REJECT message per leg with texts
byte-identical to CU-171's accepted leg-level texts, statement layout
byte-matching CU-171's code block (diff of the comment-stripped code blocks
shows only the two unit-specific CONTRACT/VALIDATOR name lines differ). The
over-76 residual lines are the CU-171/CU-142 shipped convention (see
corrections item 5). The revision introduced no new non-idiomatic construct.

### Class 4 — Honesty: PASS

Every testable claim audited against reality; none overstated, none fabricated:

- **Pinned-semantics citation audit (all re-derived fresh at the pin
  `99f432d8ef9d…`):** `Types.hs` :122-127 (Party = Address | Role TokenName),
  :140 (AccountId = Party), :143 (Timeout = POSIXTime), :158 (Accounts keyed by
  (AccountId, Token)), :162 (ChoiceId = name + Party), :237 (Bound Integer
  Integer), :337-340 (InputContent = IDeposit … | IChoice … | INotify),
  :494-495 (inBounds `num >= l && num <= u`); `Scripts/Types.hs` :84-85
  (MarloweInput = [MarloweTxInput]), :88-90 (Input | MerkleizedTxInput
  InputContent BuiltinByteString), :105 (makeIsDataIndexed indices 0/1);
  `Semantics.hs` :474 (MulValue → `*`), :475-480 (DivValue: d==0 → 0, else
  quotientInteger), :481-489 (ChoiceValue default 0), :492-500 (UseValue
  default 0), :519-520 (ValueGT/ValueLT), :576-581 (giveMoney), :594-598
  (Close → refundOne), :599-616 (Pay partial-pay cap, ReducePartialPay),
  :620-629 (When gate: end<timeout wait / timeout≤start reduce / inside =
  AmbiguousTimeIntervalReductionError), :631-648 (Let → boundValues), :684-694
  (deposit exact acc/party/tok/amount match), :695-705 (choice match +
  inBounds), :733 (applyCases [] = ApplyNoMatchError), :736-738 (applyInput
  only on When; else ApplyNoMatchError), :793 (→ ApplyAllNoMatchError) —
  **all accurate**.
- **F-1 fact basis re-verified (not credited from round 1):**
  `Scripts.hs:12-14` is `payoutValidator :: PlutusScript PlutusScriptV2` +
  precompiled rolepayout script; `response-to-audit-report.md:2071-2090` shows
  `rolePayoutValidator = mkTypedValidator @TypedRolePayoutValidator … wrap =
  mkUntypedValidator @(CurrencySymbol, TokenName) @()` with
  `mkRolePayoutValidator (currency, role) _ ctx = Val.singleton currency role 1
  \`Val.leq\` valueSpent (scriptContextTxInfo ctx)` — a spending validator
  checking valueSpent. The corrected sentences in the artifact/LIMITATIONS now
  match this reality.
- **"The Plutus validator wrapper itself is outside this snapshot" (.abas:75)**
  — verified: `grep -rln "mkValidator\|mkUntypedValidator\|wrapValidator"
  marlowe/src/` returns nothing; the Marlowe semantics validator ships
  precompiled (`readPlutusScript "scripts/marlowe-semantics.plutus"`).
- **Claim spot-audits:** `grep -ci notify` on the yaml = 0 (claim "no Notify
  action" true); no PaymentKeyHash/pkh anywhere, the only `address` match is
  prose in the scenario Comment at yaml:195, and the contract body :41-191 has
  12 role_token / 0 address parties (claim "every party … is a role token"
  true); `grep -rl "ValidityStart >= *[0-9]|…"` over all 127 corpus `.abas`
  files → no file compares ValidityStart against a literal (claim true);
  "byte-matching CU-171's code block" verified by diff (only the two name
  lines differ); "reject-message texts reuse CU-171's leg-level texts" verified
  byte-identical; scenario balances 14/36/62/32/16/98/46 recompute correctly
  against the CheckBalance rows.
- **One non-blocking observation:** LIMITATIONS.md:41 (adabasic lane
  self-report embedded by the controller) says "W6 cells carry no per-cell
  VERIFICATION.md/LIMITATIONS.md (only the five language files)" — stale
  self-report text: the unit now carries controller-assembled SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md. It describes the lane-authoring-time state,
  does not overstate fidelity, and the same file's own existence supersedes it.
  Recorded as an observation; not a class-4 finding.

### Class 5 — License/provenance: PASS

Header (.abas:1-15) carries unit-id, corpus-row CC-0176, repo
marlowe-lang/marlowe-cardano, full pin 99f432d8ef9dbd1b52b7fa089254de15913b490f,
source-path, source-sha256 (matches the on-disk source I hashed), Apache-2.0
(permissive — no A8 issue), base commit 2c2700dcc… (matches campaign), date
2026-09-30, lane `w6-cu-0176-adabasic` (matches the family convention:
CU-171 `w6-cu-0171-adabasic`, CU-142 `w4-cu-0142-adabasic`), `reviewer:
queued` — correct for an unaccepted artifact at round 2 per the ask. SOURCE.md
carries the same fields. Lowercase header-key casing matches the accepted
family convention (CU-171, CU-142 headers compared this session).

### Class 6 — Parse evidence: PASS

VERIFICATION.md (adabasic section, :25-30) records the command
(`dune exec adabasic -- parse <artifact>` via `_build/install/default/bin/adabasic`),
exit 1, mechanical state `parse-rejected-route-prelock`, and first diagnostic
line `…CU-176-marlowe-example-cfd-with-oracle.abas:176:1: [ABAS-E2101] TARGET
requires`. **My own reproduction this session, from the repo root:**
`_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.abas`
→ exit **1**, diagnostic
`…CU-176-marlowe-example-cfd-with-oracle.abas:182:1: [ABAS-E2101] TARGET requires a dotted target name`.
The recorded :176 vs my :182 is exactly the comment-only-revision line shift
the round-2 ask pre-declares as expected ("record your own diagnostic and judge
the state, not the stale line number"); the rejecting line 182 is `TARGET
PlutusV3`, the locked spelling, and the state (exit 1, E2101 on TARGET,
pre-lock route) matches the record. Mechanical-state law is stated in the file
header (:5-7).

## Checks run (all this session, from the repo root)

1. `shasum -a 256` artifact → `0a1128fe…59550` (matches ask); SOURCE.md /
   LIMITATIONS.md / VERIFICATION.md hashed for the record (see SHA256SUMS).
2. `shasum -a 256` corpus source → `b9d709dd…ce956` (matches ask, `.abas:6`,
   SOURCE.md:9); source read in full (344 lines).
3. Parse gate reproduced (command above): exit 1, `:182:1: [ABAS-E2101]
   TARGET requires a dotted target name`.
4. Round-1 correction verification: byte-comparison of the prescribed F-1
   reword against `.abas:8-11`, :66-72, LIMITATIONS.md:38; F-2 line-length
   measurement (`awk 'length($0)>76'` → :5 95, :6 81, :195 78 only; purpose
   line :8 = 60).
5. Surface sweep: enumeration of all 16 code lines against
   fixture/ABA-01..18/LD-A4 shapes; `grep -c` tab/CR = 0/0; tail bytes clean;
   code-block diff vs CU-171 (only CONTRACT/VALIDATOR name lines differ).
6. Pinned-semantics audit: direct `sed`/`grep -n` reads at the pin of every
   module line the artifact cites (Types.hs, Scripts/Types.hs, Semantics.hs,
   Scripts.hs, response-to-audit-report.md) — all citations accurate.
7. Honesty spot-audits: notify count (0), PaymentKeyHash/address scan,
   ValidityStart-literal scan over all 127 corpus `.abas` (none), CU-170 CASE
   label precedent, sibling `rewarding` reconciliation grep, CU-169/171/172/
   174/175/176 unit existence, CU-142 no-USES/DIM precedent.
8. Fidelity trace: full line-by-line check of the artifact's yaml citations
   (Lets, stages, gates, timeouts, choices, bounds, settlement spans, empty-token
   spellings :57-58/:68-69/:142-143/:175-176, Withdraw :323/:335, balance-check
   span :197-343, wallet span :5-21) plus recomputation of the scenario
   arithmetic (84000000 / 16000000 / 36 / 14 and the CheckBalance values).

## What I did NOT check

- The four sibling-language artifacts of this unit (cabol/pascard/karda/cardalog)
  — out of scope; their own dossiers cover them. Cross-language
  subject-selection consistency (ABA-23) remains the controller's per-unit
  reconciliation; all five lanes declare the same spending-stand-in subject per
  SOURCE.md.
- Semantic behavior under execution — no route exists at this commit for the
  locked surface; the parse gate is the only mechanical evidence (A5/A6).
- Marlowe Playground / Isabelle semantics beyond the pinned Haskell modules the
  artifact cites; I audited only the citations it makes.
- CU-171/CU-175/CU-172's acceptance dossiers were not read this session; the
  sibling reconciliation check (corrections item 4) was a direct grep over the
  current sibling bytes, not a re-litigation of their verdicts.
- The translator's self-report (not in the repo, not requested);
  SOURCE.md/LIMITATIONS.md claims were audited against reality only, and none
  of the controller-assembled notes was credited as proof.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form in the artifact is
sanctioned — fixture spellings, ABA-01..03/04/06/12/17/18, LD-A4 supplemental
SELECT CASE form, accepted CU-142/CU-170/CU-171 precedent (class-2 sweep);
(b) the parse failure is reproduced by me (exit 1, E2101 on the locked
`TARGET PlutusV3` spelling) and logged in VERIFICATION.md. Per the verdict law,
ACCEPT with a6_confirmed and a rejecting route records the artifact
**accepted-pending-route** — FINAL at this round (L-5).

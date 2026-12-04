# Senior review — CU-171-marlowe-example-contract-for-difference x cabol (W6 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per plan A6: a6_confirmed = true and the
base-commit route rejects the locked-surface forms, reproduced and logged below)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.cabol`
  (1124 lines; sha256 `7029adc12229d4978c91fbe4c4d85b90bc567183f4193caf94979d654faf2003`,
  verified by me).
- Corpus source: `marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml`
  at marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f, read in
  full; sha256 `d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b`,
  verified by me (note: on disk the repo checkout directory is the short-hash
  `99f432d8ef9d`, so the pinned file resolves under
  `.../marlowe-cardano/99f432d8ef9d/marlowe-cli/...`).

## Six rubric classes

### 1. Fidelity — PASS (one non-blocking observation, F-N1)

Every policy-bearing literal traced source→artifact (yaml line refs are the source file):

- Margins: 20000000 (yaml 45) → `WS-PARTY-MARGIN` (artifact :306); 30000000 (yaml 56)
  → `WS-CP-MARGIN` (:307). Enforced by equality `IS NOT EQUAL TO` legs (:611-613, :733-736).
- All six fences: 1929587625000 (yaml 181) → `WS-DEPOSIT-BY` (:310); 1961123625000
  (yaml 179) → `WS-CP-DEPOSIT-BY` (:311); 1645590825000 (yaml 64) → `WS-WINDOW-1-OPEN`
  (:312); 2024195625000 (yaml 177) → `WS-FIRST-BY` (:313); 1645590885000 (yaml 77) →
  `WS-WINDOW-2-OPEN` (:314); 2087267625000 (yaml 175) → `WS-SECOND-BY` (:315). Each is
  used on the arm that plays the corresponding When (input fences `WS-TO IS NOT LESS THAN`
  at :562, :687, :818, :943; wait fences `WS-FROM IS LESS THAN` at :811, :936; close
  fences two-leg at :1040-1044, :1061-1065, :1084-1088, :1106-1110).
- Choice identity: "Price in first window" (yaml 72) → `WS-FIRST-NAME PIC X(21)` (:324,
  21 chars, exact); "Price in second window" (yaml 85) → `WS-SECOND-NAME PIC X(22)`
  (:325, 22 chars, exact); owner `OracleRoleToken` → `WS-ORACLE-ROLE PIC X(15)` (:322,
  exact); bounds [0, 1000000000] (yaml 68-70, 81-83) → `WS-PRICE-MIN`/`WS-PRICE-MAX`
  (:308-309) with `IS LESS THAN`/`IS GREATER THAN` legs (:853-858, :972-977) matching
  `inBounds` (`num >= l && num <= u`, Types.hs:494-495, verified).
- Deposit equality legs (account/party/token/quantity per `applyAction`,
  Semantics.hs:683-693, verified at pin): Constr-1 Role dispatch + `FUNCTION
  EQUALS-BYTES` against PartyRoleToken/CounterpartyRoleToken (:572-610, :694-732);
  Token "" "" via `PIC X(1) VALUE x""` ADA operands (:334-335) checked as Constr 0
  policy+name (:598-610, :720-732); quantities :611, :733.
- Role-token authorization: `value-spent-of-asset` per role (:619-624, :742-748, :864-869,
  :982-987), grounded in the pinned CLI's role extraction and singleton mint
  (Run.hs:1069-1076, 1090-1093 — both verified verbatim at the pin).
- State machine: 4 reachable Marlowe states pinned per position (banner :86-102),
  per-state × per-input dispatch with out-of-sequence rejections (:446-550) — each
  non-transition input gets a distinct REJECT reason; state minTime fence
  (`WS-TO IS LESS THAN WS-MIN-TIME`, IntervalInPastError per `fixInterval`
  Semantics.hs:447-463, verified) on all four states (:449, :474, :499, :525).
- Continuation restatement: minTime = max(from, minTime) via the nested-IF two-branch
  read (:646-656, :769-779, :892-902) + first-price restatement into state Constr 3
  field 1 (:903-907) — matches `fixInterval` trimming and the choices insert
  (Semantics.hs:694-704, verified).
- Settlement tree (yaml 88-174): the three-way branch (decrease pays min(first−second,
  30000000) cp→party; increase pays min(second−first, 20000000) party→cp; equal →
  close) is described in the banner (:26-33, :183-199) and is NOT executable policy —
  the second-price arm runs its expressible prefix and rejects on the keyed
  settlement-payout pin (:1028). Recorded in LIMITATIONS.md cabol § ("Value-delivery
  legs ... keyed fail-closed") with the net acceptance relation stated. Per CBL-28(b)
  this is the correct rung (no probe reads a non-own script output; accepting would
  authorize unverified payout delivery). Judge the recording, not the gap: recorded.
- S0-close decision-exactness: I independently re-derived it. Source: empty-input
  reduction requires `timeout <= startTime` with startTime = max(low, minTime)
  (Semantics.hs:620-630 + fixInterval 447-463, both read at pin); the ambiguous span
  (startTime < timeout <= endTime) errors (AmbiguousTimeIntervalReductionError) and
  the pre-timeout case is TEUselessTransaction (Semantics.hs:821-822 — read at pin:
  `not reduced && (notClose contract || Map.null $ accounts state)`; for state 0 the
  accounts are empty so an unreduced empty-input tx errors, a reduced one is accepted).
  Artifact: rejects iff `WS-FROM < deadline AND WS-MIN-TIME < deadline` (:1040-1044) —
  exactly ¬(startTime >= deadline) — then requires continuation-count 0 (:1050-1053).
  Since the state-level fence guarantees `WS-TO >= WS-MIN-TIME`, startTime <= endTime
  always holds here, so the accepted set coincides with the semantics' reduction set:
  exact, including both error classes. The claim (banner :263-268) is true.
- Purpose preserved: spending — the on-chain subject is the Marlowe semantics spending
  validator carrying MarloweData (Semantics.hs:421-427, verified: MarloweData =
  MarloweParams + State + Contract); TAG 1 SPENDING-INFO in LINKAGE (:419); no
  SCRIPT-PURPOSE on the tagged linkage (CBL-04 honored), purpose stated in the header
  banner (:8).
- Off-chain scenario layer (wallets, Mint, Prepare/AutoRun/Withdraw/CheckBalance,
  min-ADA, role-payout second script) excluded and disclosed (LIMITATIONS.md cabol §).

**F-N1 (observation, non-blocking).** The two wait fences spell the raw effective
lower bound (`WS-FROM IS LESS THAN WS-WINDOW-n-OPEN`, :811, :936) where the exact
boundary is the trimmed startTime = max(from, minTime) — which the four close fences
spell correctly with two legs. In the corner `minTime >= window-open > from` (interval
otherwise valid: `WS-TO >= minTime`), the source reduces the case-less wait and accepts
the choice while the artifact rejects "WINDOW NOT OPEN". The divergence is
stricter-direction only, decision-invisible (the arm rejects on its keyed
continuation-tag leg regardless — :925), and subsumed by the disclosed net relation
("accepts nothing the source conditionally accepts"); it therefore has a limitations
entry in the CBL-28 sense and is not a silent simplification. The banner's wait-fence
justification (:149-154 "rejects the pre-window span, where the choice would find no
matching case") is slightly imprecise in that corner. No revise required; a future
revision may re-spell the wait fences as the close fences' two-leg conjunction for
symmetry and exactness of the stated "expressible prefix decision-for-decision" claim
(:269-270).

### 2. Surface legality — PASS

Judge by sanction, not route acceptance. Every form used is authority-sanctioned:

- LOCK-identical LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (:393), `02 TX-INFO
  USAGE DATA TAG 0.` (:394) + 13 positional `FILLER USAGE DATA. *>` slots with the
  TxInfo field order (:395-411; LOCK:10-29 identical order),
  `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (:402; LOCK:19), `02 REDEEMER USAGE DATA.`
  (:417; LOCK:31), `02 SPENDING-INFO USAGE DATA TAG 1.` (:419; LOCK:34),
  `03 SPENDING-REF USAGE DATA TAG 0.` + `04 TX-ID PIC X(32) USAGE BYTE-STRING.` +
  `04 TX-INDEX USAGE INTEGER.` (:420-422; LOCK:35-37 identical shape).
- `03 CFD-STATE USAGE DATA OPTIONAL.` with no TAG (the state is a sum; :423-427):
  precedented in ACCEPTed artifacts CU-017/CU-142/CU-153/CU-225 (grep-verified), and
  disclosed in-banner citing CU-017/CU-142.
- `EVALUATE MATCHING ... WHEN CONSTR n (binds)` incl. empty binds `WHEN CONSTR 4 ()`
  and nesting inside WHEN branches: FC05 (CBL-15) + grammar §5; empty binds and nesting
  appear in ACCEPTed CU-005/017/124/136/142/153/159/225/027 (counted by script).
- CALL probes `tx-valid-from`/`tx-valid-to`/`value-spent-of-asset`/
  `count-tx-inputs-at-script`/`count-tx-outputs-at-script`/`sum-input-value-at-script`/
  `sum-output-value-at-script`/`read-output-datum-field-int`: all registered in the
  compiler's builtin table (src/cps/transform.ml:3609-3635 read: one line each for
  tx-valid-from, tx-valid-to, value-spent-of-asset, count-tx-inputs/outputs-at-script,
  sum-input/output-value-at-script, read-output-datum-field-int) — LD-C4 one-spelling
  registry; each spelling also used in 3-7 ACCEPTed prior-wave artifacts (grep census).
- `FUNCTION EQUALS-BYTES`: grammar §6 catalogue (docs/CABOL - Formal Grammar
  Specification.md:210) + 5 ACCEPTed artifacts.
- `COMPUTE WS-EXPECTED = WS-IN-LOVELACE + WS-PARTY-MARGIN` (:669, :791, :1005):
  grammar `<compute-statement> ::= COMPUTE <identifier> = <arithmetic-expression>`
  (grammar:143) with `<arithmetic-expression> ::= <term> { ( + | - ) <term> }`
  (grammar:194); precedent ACCEPTed CU-124/153/027.
- `PIC X(1) VALUE x""` (:334-335): hex bytestring literals are lexer-supported
  (src/parser/lexer.mll:215, 499); precedent ACCEPTed CU-142/225/027/050.
- WORKING-STORAGE `USAGE DATA` bind targets incl. the record name `WS-BIND-STATE`
  (:353-389): byte-for-byte the ACCEPTed CU-142 pattern (CU-142 .cabol:214-229).
- Phase 8: LD-C3 locked positional tagged LINKAGE honored (ledger read: "Put the
  complete projection in LINKAGE SECTION ... Use TAG for a Plutus Data constructor
  alternative"); LD-C4 honored via exact registry spellings; no SCRIPT-PURPOSE on the
  tagged linkage (CBL-04).
- No banned constructs (CBL-25 sweep): no PROGRAM-ID / FILE SECTION / TRANSACTION
  SECTION / REMARKS / GO TO / GOBACK / STOP RUN / NEXT SENTENCE / STRING / UNSTRING /
  INSPECT REPLACING / CURRENT-TIME / COPY / imports / embedded UPLC. The only `==`,
  `&&`, `{...}` hits are inside `*`-comment banners quoting the Haskell source
  (:170, :205, :214, :247) — same convention as the ACCEPTed CU-142 banner.
- Columns (CBL-02): 0 tabs, 0 CR (byte-counted); `*` at col 7 on comment lines,
  division/paragraph names at col 8 (Area A), sentences at col 12+ (Area B) —
  scripted check over all 1124 lines.

### 3. Idiomaticity — PASS

Reads like the canonical set: four divisions in order closed by
`END CONTRACT CU-171-MARLOWE-CONTRACT-FOR-DIFFERENCE.` (:1123, CBL-01);
`CONTRACT-ID./AUTHOR./DATE-WRITTEN.` (:14-16, CBL-03); numbered policy-step comments
per paragraph (CBL-23, FC04 pattern); every REJECT carries a distinct reason literal
(CBL-07 — ~30 distinct messages); single terminal `ACCEPT.` (:551); verb-noun
paragraphs VALIDATE-CFD / CHECK-* (CBL-20); WS- prefixes (CBL-21); S9(18) COMP-5 for
times/amounts and nominal X(n) for byte names per the ACCEPTed CU-142 convention
(CBL-22); word-form relationals only (CBL-13). Lane id `w6-cu-0171-cabol` (:11)
matches the accepted wave convention (`w5-cu-027-cabol`, `w4-cu-0142-cabol`,
`w3-cu-0124-cabol`, `w1-cu-0089-cabol` — grep-verified in ACCEPTed artifacts),
i.e. unit-based per CBL-30(2) (the retired form was the pilot's CC-row-based id).
Long banner follows FC05's long-form precedent. No deviations from accepted
precedent without justification.

### 4. Honesty — PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md (cabol sections):

- Source hash `d0df1d14...f2e1b`: re-verified by shasum — matches.
- "the wire Input adds the NormalInput wrapper (Types.hs:1120) and numbers
  IDeposit/IChoice/INotify 0/1/2 (Types.hs:1118)": verified verbatim at the pin
  (`makeIsDataIndexed ''InputContent [('IDeposit, 0), ('IChoice, 1), ('INotify, 2)]`,
  `Input = NormalInput InputContent | MerkleizedInput ...` at Types.hs:376-377).
- All semantics citations verified at the pinned repo copy: Semantics.hs:421-427
  (MarloweData), 447-463 (fixInterval max-trim + IntervalInPastError), 465-473
  (evalValue/SubValue), 566-572 (addMoneyToAccount), 576-581 (giveMoney/Party payee),
  594-598 (refundOne one-account-at-a-time), 599-616 (paidAmount = min balance
  amountToPay), 620-630 (When reduction trichotomy), 683-693 (IDeposit equality),
  694-704 (IChoice + choices insert), 758-790 (applyAllInputs), 821-822
  (TEUselessTransaction), 430 (MarloweParams.rolesCurrency); Types.hs:122-127+1058
  (Party Address 0 / Role 1), 149 (ChoiceName = BuiltinByteString), 154-155
  (TimeInterval inclusive of both endpoints), 162+1060 (ChoiceId Constr 0),
  170+1062 (Token Constr 0), 311-316 (State.minTime), 376-377, 494-495 (inBounds),
  140 (AccountId = Party); Run.hs:775-781, 1045-1047, 1069-1076, 1090-1093;
  Scripts.hs:9-10 (precompiled `readPlutusScript "scripts/marlowe-semantics.plutus"`).
  None misstated.
- transform.ml citations verified in-tree (file unmodified at HEAD per git status):
  :2733-2741 "Errors at runtime if the bound is NegInf / PosInf" (infinite-bound
  probes); :2758-2775 value-spent-of-asset folds txInfo.inputs.
- "No parser/build/compiler run - the ask forbids it" (LIMITATIONS) vs VERIFICATION.md
  recording a run "executed via _build/install/default/bin/cabol, snapshot copy":
  consistent — the gate record is the controller's; and my own reproduction matches it
  (Class 6 below). Not fabricated.
- Net-acceptance-relation sentence present (LIMITATIONS cabol § + banner :263-281) and
  true per my independent derivation (S0-close exact; all other arms reject; never
  weaker than the source; as-shipped placeholder behavior described correctly —
  SPACES role-currency makes the role probes read 0, and the S0-close count==0 leg
  reads 0 and passes).
- Precedent claims ("CU-169/CU-027/FC05") check out: CU-027 is ACCEPT (W5 r1,
  coverage.jsonl), CU-142/CU-124/CU-153/CU-225 likewise; CU-169 is same-wave
  unreviewed, and the LIMITATIONS say so explicitly ("followed but not yet
  review-blessed") — honest.
- No overstated fidelity, no missing limitation found: the settlement algebra,
  refund delivery, continuation-tag, multi-input collapse, scenario layer, redeemer
  renumbering, placeholder constants, and output-census narrowing are all disclosed.
  (The one imprecision found is F-N1, corner-case and decision-invisible.)

### 5. License / provenance — PASS

Artifact header (:1-12) carries: unit id, corpus row CC-0171, repo, pinned commit,
source path, source sha256, license Apache-2.0, purpose, base commit, date, lane,
reviewer. Apache-2.0 is permissive — no GPL/AGPL hygiene issue (A8). Reviewer field
reads `queued (a senior review is pending; you never self-accept)` — correct for a
round-1 artifact (CBL-30(1); identical wording to ACCEPTed CU-142). SOURCE.md carries
the same fields and matches the artifact header exactly.

### 6. Parse evidence — PASS

VERIFICATION.md (cabol §) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic
`error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-differe`
— the exact expected first-diagnostic form. My reproduction (this session, from
/Users/angerman/Projects/zw3rk/cabol):

```
$ _build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.cabol:393:36
... Error: Unknown keyword '0'   [at 393 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.]
EXIT=1
```

Exit 1 reproduced; the rejection sits on the locked `USAGE DATA TAG 0` form — the
identical rejection mode the style guide documents for LOCK itself (`Unknown keyword
'0'` at 10:36, A6 caveat). This is pre-lock route evidence, not a defect.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form in the artifact is
authority-sanctioned (LOCK / grammar / lexer / builtin registry / Phase 8 LD-C3+C4 /
ACCEPTed W1-W5 precedents, itemized in class 2); (b) the parse failure is reproduced
by me (above) and logged in VERIFICATION.md.

## Checks run (this session)

1. `shasum -a 256` artifact → 7029adc12229d4978c91fbe4c4d85b90bc567183f4193caf94979d654faf2003 (matches ask).
2. `shasum -a 256` corpus source (short-hash path .../99f432d8ef9d/...) → d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b (matches ask); source read in full.
3. Full read of artifact (1124 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `_build/install/default/bin/cabol parse <artifact>` from repo root → exit 1, diagnostic above.
5. Reads at the pinned corpus copy: Semantics.hs (421-427, 447-463, 465-473, 566-581, 594-616, 620-630, 683-704, 758-766, 818-832, 429-431), Types.hs (120-128, 138-142, 148-172, 310-317, 374-379, 490-496, 1056-1064, 1116-1122), Run.hs (775-781, 1045-1047, 1069-1076, 1090-1093), Scripts.hs (1-14).
6. In-tree reads: src/cps/transform.ml (builtin table ~3609-3635; 2728-2790), src/parser/lexer.mll (74, 215, 499), docs/CABOL - Formal Grammar Specification.md (§5 statements, §6 catalogue, literal/arith productions), phase8-action-ledger.json (LD-C3, LD-C4, FAM-2, C7), REVIEW-RUBRIC.md, sections/cabol.md, locked fixture test/family/locked_fc01/family_vesting_claim.cabol (full), FC05 ref.cabol.
7. Scripted precedent census over the 20 ACCEPTed prior-wave cabol artifacts (acceptance states read from corpus-idiomatic/cardano-2026-08-29/coverage.jsonl, read-only) for every contested form (results in class 2/3); lane-id grep over accepted artifacts; CU-142 WS/LINKAGE pattern read directly.
8. Scripted hygiene checks on the artifact: tab/CR counts, Area A/B column discipline, EVALUATE/END-EVALUATE balance (15/15 + 2 banner mentions), banned-construct sweep, ACCEPT/REJECT census.

## What I did NOT check

- The unit's four sibling artifacts (.pascard/.abas/.karda/.clog) and their LIMITATIONS
  sections — out of scope for this per-artifact review (this dossier covers the cabol
  cell only).
- Any compiler/build/make/dune-build behavior beyond invoking the existing
  `_build/install/default/bin/cabol` snapshot for `parse` (builds prohibited by the ask;
  no build was attempted).
- Compiled-UPLC semantic equivalence (no compilation possible under this ask); the
  route's post-lock acceptance of the artifact (that is the future integration gate's
  job, A6).
- CU-169's artifact content beyond confirming it exists and is reviewer-queued (used
  only to confirm the LIMITATIONS' disclosed dependence on an unreviewed sibling; no
  credit taken from it — every contested form was independently grounded in ACCEPTed
  waves, the grammar, the lexer, or the builtin registry).
- Campaign ledger integrity beyond reading coverage.jsonl acceptance states for the
  precedent census; no ledger was written.
- The W6 selection file (waves/W6-selection.md) was not read; the ask's framing
  (model-translation track, Marlowe yaml Initialize subject) was taken from the ask.

## Findings summary

- F-N1 (observation, non-blocking): wait fences spelled on raw `tx-valid-from` where
  the exact boundary is trimmed startTime = max(from, minTime) (close fences spell it
  correctly with two legs). Stricter-direction, corner-case
  (minTime >= window-open > from), decision-invisible (keyed leg rejects anyway),
  inside the disclosed strictly-stronger net relation. Suggested (optional) future
  re-spell for symmetry with the close fences; not a revise condition.

No class-1..6 blocking findings. VERDICT: ACCEPT, accepted-pending-route (A6).

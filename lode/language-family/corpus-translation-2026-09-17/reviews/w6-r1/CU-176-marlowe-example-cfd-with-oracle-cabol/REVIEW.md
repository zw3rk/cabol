# Senior review — CU-176-marlowe-example-cfd-with-oracle x cabol (W6 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per plan A6: a6_confirmed = true and the
base-commit route rejects the locked-surface forms — reproduced and logged below)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.cabol`
  (1181 lines; sha256 `3a24f0e72c73b49ea096e15cbf4d65ac96b3dcaf8acc1954588376e5fb5e31dd`,
  verified by me).
- Corpus source: `marlowe-cli/test/inline/role-based/cli/contract-for-differences-with-oracle.yaml`
  at marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f, read in
  full (345 lines); sha256 `b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956`,
  verified by me (note: on disk the repo checkout directory is the short-hash
  `99f432d8ef9d`, so the pinned file resolves under `.../marlowe-cardano/99f432d8ef9d/...`).
- W6 model-translation track: judged against the pinned Marlowe V1 semantics the
  artifact cites (Semantics.hs / Semantics/Types.hs at the row pin, read in this
  session) and the declared subject selection (spending validator carrying MarloweData),
  not against a direct-Plutus-port expectation.
- Bias control honored: the translator self-report was neither requested nor
  reconstructed; SOURCE.md / LIMITATIONS.md claims were audited against reality and
  credited as proof of nothing.

## 1. Fidelity — PASS (one non-blocking observation, F-1)

Every policy-bearing literal traced source → artifact (yaml line refs = the source file):

- Let constants: ADA asset 100000000 (yaml 41-42) → `WS-ADA-ASSET` (:356); Party margin
  20000000 (yaml 44-45) → `WS-PARTY-MARGIN` (:357); Counterparty margin 30000000
  (yaml 47-48) → `WS-CP-MARGIN` (:358). Enforced by `IS NOT EQUAL TO` equality legs
  (:663-665, :786-789).
- All six fences: 1929587625000 (yaml 190) → `WS-DEPOSIT-BY` (:361); 1961123625000
  (yaml 188) → `WS-CP-DEPOSIT-BY` (:362); 1645590825000 (yaml 75) → `WS-WINDOW-1-OPEN`
  (:363); 2024195625000 (yaml 186) → `WS-FIRST-BY` (:364); 1645590885000 (yaml 88) →
  `WS-WINDOW-2-OPEN` (:365); 2087267625000 (yaml 184) → `WS-SECOND-BY` (:366). Each is
  used on the arm playing the corresponding When (input fences `WS-TO IS NOT LESS THAN`
  at :613, :739, :871, :997; wait fences `WS-FROM IS LESS THAN` at :864, :990; close
  fences two-leg at :1098-1102, :1119-1123, :1142-1146, :1164-1168).
- Choice identity: "ADA/USD" (yaml 83) → `WS-FIRST-NAME PIC X(7)` (:375, 7 chars,
  exact); "USD/ADA" (yaml 96) → `WS-SECOND-NAME PIC X(7)` (:376, exact); bounds
  [0, 100000000000] (yaml 79-81, 92-94) → `WS-PRICE-MIN`/`WS-PRICE-MAX` (:359-360)
  with `IS LESS THAN`/`IS GREATER THAN` legs (:905-910, :1026-1031) matching `inBounds`
  (`num >= l && num <= u`, Types.hs:494-495 — verified verbatim at the pin).
- Role identities: PartyRoleToken/CounterpartyRoleToken/OracleRoleToken (yaml 53, 65,
  85, 98, 110, 115) → `PIC X(14)/X(21)/X(15)` (:371-373, exact widths); owner dispatch
  `EVALUATE MATCHING WS-Pn-OWNER WHEN CONSTR 1/0` + `FUNCTION EQUALS-BYTES`
  (:883-904, :1004-1025) matching Party = Address 0 | Role 1 (Types.hs:122-127 and
  :1058 `makeIsDataIndexed ''Party [('Address, 0), ('Role, 1)]` — both verified).
- Deposit equality legs per `applyAction` (Semantics.hs:683-694, verified verbatim:
  `accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount == evalValue...`):
  account/party Role dispatch + EQUALS-BYTES (:624-649, :747-772), Token "" "" via
  `PIC X(1) VALUE x""` ADA operands (:385-386) checked as Constr 0 policy+name
  (:650-662, :773-785), quantities (:663, :786). AccountId = Party (Types.hs:140,
  verified: `type AccountId = Party`).
- Role-token authorization: `value-spent-of-asset` per role (:671-676, :795-801,
  :916-921, :1036-1041), grounded in the pinned CLI's role extraction ("Extract the
  roles needed to authorize the inputs", IDeposit party and IChoice owner alike —
  Run.hs:1069-1075) and singleton role outputs (`singleton (mtRolesCurrency ...) role 1`
  — Run.hs:1089-1095). All four spans read verbatim at the pin.
- State machine: the four reachable positions (await party margin / counterparty
  margin / ADA-USD report / USD-ADA report) pinned as datum Constr 0 [minTime] /
  Constr 1 [minTime] / Constr 2 [minTime] / Constr 3 [minTime, firstPrice]
  (banner :113-129, dispatch :497-601) — matches the yaml tree order; per-state ×
  per-input dispatch with out-of-sequence rejections each carrying a distinct reason
  (e.g. "COUNTERPARTY MARGIN BEFORE THE PARTY MARGIN" :512-513 — exact against the
  semantics: an input matching no exposed case is `ApplyAllNoMatchError →
  TEApplyNoMatchError`, Semantics.hs:829-830, verified); state minTime fence
  (`WS-TO IS LESS THAN WS-MIN-TIME` → IntervalInPastError per `fixInterval`
  Semantics.hs:446-461, verified: `high < curMinTime → IntervalError
  (IntervalInPastError ...)`) on all four states (:500, :525, :550, :576).
- Continuation restatement: minTime = max(from, minTime) via the nested-IF two-branch
  read (:698-708, :822-832, :946-956) + first-price restatement into state Constr 3
  field 1 (:957-961) — matches `fixInterval`'s `newLow = max low curMinTime` (verified)
  and the choices insert (applyAction IChoice, Semantics.hs:695-705, verified).
- Settlement tree (yaml 100-183): the three-way branch (decrease pays
  min(base − value, 30000000) cp→party then close; increase pays min(value − base,
  20000000) party→cp then close; equal → close) and the value formula
  100000000 × ADA/USD × USD/ADA ÷ 1000000000000 are described with exact literals in
  the banner (:30-39, :229-246, citing yaml 100-116) and are NOT executable policy —
  the second-price arm runs its expressible prefix (window, choice equality/bounds,
  oracle authorization, one-state-input census, margins-held, no continuation) and
  rejects on the keyed settlement-refund pin (:1086). Recorded in LIMITATIONS.md cabol §
  ("settlement ... described in banner/paragraph comments but not COMPUTEd ... covered
  by the SETTLEMENT REFUND DELIVERY keyed leg") with the net acceptance relation
  stated. Per CBL-28(b) this is the correct rung (an Account payee credits the winner's
  internal account then Close refunds via the role-payout validator — Run.hs:775-781,
  1045-1047, 1056-1059 all verified; no probe reads a non-own script output; accepting
  would authorize unverified payout delivery). Judge the recording, not the gap:
  recorded.
- S0-close decision-exactness: independently re-derived. Source: empty-input reduction
  requires `timeout <= startTime` with startTime = max(low, minTime) (Semantics.hs:620-630
  + fixInterval 446-461, both read at the pin); the ambiguous span (startTime < timeout
  <= endTime) errors (AmbiguousTimeIntervalReductionError) and the pre-timeout case is
  `TEUselessTransaction` (Semantics.hs:821-822, verified: `not reduced && (notClose
  contract || Map.null $ accounts state)`). Artifact rejects iff
  `WS-FROM < WS-DEPOSIT-BY AND WS-MIN-TIME < WS-DEPOSIT-BY` (:1098-1102) — exactly
  ¬(startTime >= deadline) — then requires continuation-count 0 (:1108-1111). Since
  the state-level fence guarantees `WS-TO >= WS-MIN-TIME`, startTime <= endTime always
  holds here, so the accepted set coincides with the semantics' reduction set, both
  error classes rejecting. The claim (banner :313-331) is true in its scoped form.
- Purpose preserved (A9): spending — subject is the Marlowe semantics spending
  validator carrying MarloweData (Semantics.hs:420-427 verified: MarloweData =
  MarloweParams + State + Contract); TAG 1 SPENDING-INFO in LINKAGE (:470); no
  SCRIPT-PURPOSE emitted (grep: only a banner comment mentioning it, :101), purpose in
  header banner (:8) — CBL-04 honored on the tagged linkage.
- Off-chain scenario layer (CreateWallet/Mint/Initialize plumbing, AutoRun, Prepare,
  CheckBalance, Withdraw, yaml 3-343) excluded and disclosed (banner :103-109,
  LIMITATIONS.md cabol §).
- Model encodings audited and coherent: datum omits boundValues because the three
  outer Lets are contract constants (folded to WS- constants — the Let step evaluates
  into state.boundValues, Semantics.hs:631-636; the banner's ":629-633" citation is
  ~2 lines short but the cited span still contains the Let reduction — see finding
  F-2); accounts pinned via script-value probes (the CU-169 pin); redeemer numbering
  is the model's own with the wire encoding disclosed accurately (InputContent 0/1/2
  and NormalInput wrapper — Types.hs:1118/1120 verified verbatim); multi-input
  collapse disclosed with a correct argument (any source-accepted multi-input tx for
  this contract must contain a deposit or choice — the contract exposes no Notify
  case — so it lands in an arm that rejects on its keyed leg).

**F-1 (observation, non-blocking; same class as CU-171 r1's F-N1).** The two wait
fences spell the raw effective lower bound (`WS-FROM IS LESS THAN WS-WINDOW-n-OPEN`,
:864, :990) where the exact boundary is the trimmed startTime = max(from, minTime) —
which the four close fences spell correctly with two legs. In the corner
`minTime >= window-open > from` (interval otherwise valid: `WS-TO >= minTime`), the
source reduces the case-less wait and accepts the choice while the artifact rejects
"WINDOW NOT OPEN". The divergence is stricter-direction only and decision-invisible
(the arm rejects on its keyed continuation-tag leg regardless, :979/:1086), subsumed
by the disclosed net relation ("accepts nothing the source conditionally accepts");
it therefore has a limitations entry in the CBL-28 sense and is not a silent
simplification. No revise required; a future revision may re-spell the wait fences as
the close fences' two-leg conjunction for symmetry with the "expressible prefix
decision-for-decision" claim (banner :319-320).

## 2. Surface legality — PASS

Judge by sanction, not route acceptance (rubric §5). Every form used is
authority-sanctioned:

- LOCK-identical LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (:444), `02 TX-INFO
  USAGE DATA TAG 0.` (:445) + 13 positional `FILLER USAGE DATA. *>` slots in TxInfo
  field order (:446-462; LOCK:10-29 identical order — inputs, reference inputs,
  outputs, fee, mint, certificates, withdrawals, TIME-RANGE, signatories, redeemers,
  datums, transaction ID, votes, proposals, treasury amount, treasury donation),
  `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (:453; LOCK:19), `02 REDEEMER USAGE DATA.`
  (:468; LOCK:31), `02 SPENDING-INFO USAGE DATA TAG 1.` (:470; LOCK:34),
  `03 SPENDING-REF USAGE DATA TAG 0.` + `04 TX-ID PIC X(32) USAGE BYTE-STRING.` +
  `04 TX-INDEX USAGE INTEGER.` (:471-473; LOCK:35-37 identical shape).
- `03 CFD-STATE USAGE DATA OPTIONAL.` with no TAG (state is a Constr sum, :474-478,
  in-banner disclosed citing CU-017/CU-142): precedented in accepted artifacts —
  grep census found `USAGE DATA OPTIONAL` in CU-017/CU-019 (pilot, accepted),
  CU-048/CU-142/CU-153/CU-225 and others.
- `EVALUATE MATCHING ... WHEN CONSTR n (binds)` (CBL-15, FC05:68-88) incl. empty binds
  `WHEN CONSTR 4 ()` (:508, :533, :557, :583) and nesting inside WHEN branches
  (:504-522 etc.): empty binds appear in accepted CU-005 (pilot r1 ACCEPT)/CU-007/
  CU-008/... ; nesting verified structurally in accepted CU-142 (W4 ACCEPT,
  review-log target "CU-142-... x cabol (W4 authored artifact)") at its :284, :298,
  :424, :426; `EVALUATE MATCHING REDEEMER` in accepted CU-005/CU-008/CU-010/...;
  `EVALUATE MATCHING` on WORKING-STORAGE `USAGE DATA` bind targets is CU-142's
  byte-matched pattern (WS-BIND-* groups :404-440 mirror FC05's WS-BIND-TL).
- CALL probes `tx-valid-from`/`tx-valid-to`/`value-spent-of-asset`/
  `count-tx-inputs-at-script`/`count-tx-outputs-at-script`/`sum-input-value-at-script`/
  `sum-output-value-at-script`/`read-output-datum-field-int`: all registered in the
  compiler's builtin table — src/cps/transform.ml:3612-3626 read (one line each; grep
  output in my check log), plus implementations at :2758-2775 (value-spent-of-asset
  folds txInfo.inputs) and :3273+ (read-output-datum-field-int) — LD-C4 one-spelling
  registry. `CALL ... USING <var> <literal-int>` (e.g. `USING WS-OWN-HASH 0`, :696-697)
  precedented in accepted CU-007/CU-008/CU-016/CU-040/... (grep census).
- `FUNCTION EQUALS-BYTES`: grammar §6 catalogue (docs/CABOL - Formal Grammar
  Specification.md:210) + lexer (src/cps/transform_expr.ml:1150).
- `COMPUTE WS-EXPECTED = WS-IN-LOVELACE + WS-PARTY-MARGIN` (:721, :844, :1062):
  grammar:143 `<compute-statement> ::= COMPUTE <identifier> =
  <arithmetic-expression>`.
- `PIC X(1) VALUE x""` (:385-386): hex bytestring literal, precedented in accepted
  CU-142/CU-171; `PIC X(28) VALUE SPACES` placeholders (:379-380): the CBL-30(3)
  CU-084 spelling.
- Phase 8 authority: LD-C3 locked positional tagged LINKAGE honored; LD-C4 honored via
  exact registry spellings; no SCRIPT-PURPOSE on the tagged linkage (CBL-04).
- CBL-25 sweep (scripted): no PROGRAM-ID / FILE SECTION / TRANSACTION SECTION /
  REMARKS / GO TO / GOBACK / STOP RUN / NEXT SENTENCE / STRING / UNSTRING /
  INSPECT REPLACING / CURRENT-TIME / COPY / pseudo-imports / embedded UPLC. The only
  `data-constr-tag` and `SCRIPT-PURPOSE` hits are inside `*`-comment banners (:273,
  :101). No C-family operators outside comments (awk over non-comment lines: zero
  hits of `==`/`&&`/`||`/`{`).
- Columns (CBL-02): 0 tabs, 0 CR (grep-counted); every non-blank line has cols 1-6
  blank and col 7 space-or-`*` (awk check over all 1181 lines); `*` at col 7 on
  comment lines; division/paragraph/01 names at col 8; statements at col 12+ — the
  artifact's indentation byte-matches the FC set's (e.g. `05` level at col 11, FC05:47).
- Line width: 22 code lines exceed col 72, max 76 (:360-366, :448, :455, :516, :519,
  :541, :544, :562, :569, :588, :675, :900, :920, :1021, :1040, :1121 — awk census);
  this byte-matches the accepted same-round sibling CU-171's shipped convention and
  is disclosed in LIMITATIONS.md (see §4). Seven comment/banner lines also exceed 72
  (incl. the controller-joined :5, 101 chars — see controller-fix audit).

## 3. Idiomaticity — PASS

Reads like the canonical set: four divisions in order closed by
`END CONTRACT CU-176-MARLOWE-CFD-WITH-ORACLE.` (:1181, matching CONTRACT-ID :14,
CBL-01/CBL-20); `CONTRACT-ID./AUTHOR./DATE-WRITTEN.` (:14-16, CBL-03; AUTHOR is the
lane id, byte-matching accepted CU-171:15); numbered policy-step comments per
paragraph (CBL-23, FC04 pattern); every REJECT carries a distinct reason literal per
policy leg (CBL-07 — ~30 distinct messages; repeats only for the identical condition
class across states, the CU-171 convention); single terminal `ACCEPT.` (:602) after
the outer dispatch; verb-noun paragraphs VALIDATE-CFD / CHECK-* (CBL-20); WS- prefixes
(CBL-21); S9(18) COMP-5 for times/amounts, nominal X(n) for byte names per the
accepted CU-142/CU-169 convention (CBL-22); word-form relationals only (CBL-13 — no
bare `<`/`=` anywhere in code). Long banner follows FC05's long-form precedent. Lane
id `w6-cu-0176-cabol` (:11) matches the coverage row's lane field exactly and the
unit-based wave convention (CBL-30(2)). No deviation from accepted precedent without
justification; the banner itself flags its non-obvious compositions for review
(:333-343), all of which I verified as sanctioned (§2).

## 4. Honesty — PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md (cabol sections) and the
artifact banner:

- Source hash `b9d709dd...ce956`: re-verified by shasum — matches; artifact hash
  matches the ask and coverage row.
- LIMITATIONS.md line-width claim ("22 code lines exceed col 72 (max 72..76)",
  uncertainty 1): verified exactly by awk census (22 code lines, max 76).
- LIMITATIONS.md settlement claim ("described in banner/paragraph comments but not
  COMPUTEd - same posture as accepted sibling CU-171 (its CHECK-SECOND-PRICE also
  never computes the difference)"): verified — CU-171's CHECK-SECOND-PRICE
  (CU-171.cabol:927-1028) has no settlement COMPUTE and ends in the keyed
  "SETTLEMENT PAYOUT DELIVERY NOT EXPRESSIBLE" reject, exactly as CU-176's :1086 does;
  CU-171's only COMPUTEs are the conservation legs (:669, :791, :1005) mirroring
  CU-176's (:721, :844, :1062). Caveat recorded as finding F-3: CU-171's r1 ACCEPT
  exists as a dossier (reviews/w6-r1/CU-171-...-cabol/REVIEW.md, ACCEPT) but is not
  yet recorded in review-log.jsonl (the log ends at w5-r2; no W6 entries), so
  "accepted" anticipates the controller's A12 recording — the same LIMITATIONS
  paragraph's item (3) discloses CU-171 as "a same-wave untracked sibling (possibly
  not yet senior-reviewed)", so nothing is concealed.
- All pinned-semantics citations verified verbatim at the pin (read this session):
  Types.hs 122-127 (Party Address|Role), 140 (AccountId = Party), 149 (ChoiceName =
  BuiltinByteString), 154-155 (TimeInterval inclusive of both endpoints), 162
  (ChoiceId), 170 (Token), 311-316 (State.minTime), 376-377 (Input NormalInput),
  494-495 (inBounds), 1058/1060/1062 (Party/ChoiceId/Token ToData indices),
  1118/1120 (InputContent 0/1/2, NormalInput wrapper); Semantics.hs 420-427
  (MarloweData), 430 (MarloweParams.rolesCurrency), 446-461 (fixInterval max-trim +
  IntervalInPastError), 473-479 (MulValue/DivValue, zero divisor → 0), 501 (Cond),
  519-520 (ValueGT/ValueLT), 564-581 (addMoneyToAccount/giveMoney), 593-597
  (refundOne → ReduceWithPayment), 598-615 (paidAmount = min balance amountToPay),
  620-630 (When reduction trichotomy), 683-705 (applyAction deposit/choice
  equality), 758-789 (applyAllInputs), 821-822 (TEUselessTransaction), 829-830
  (TEApplyNoMatchError); Run.hs (marlowe-cli/src/Language/Marlowe/CLI/Run.hs) 775-781,
  1045-1047, 1056-1059, 1069-1075, 1089-1095; Scripts.hs:9-10
  (`marloweValidator = $(readPlutusScript "scripts/marlowe-semantics.plutus")`).
  One imprecision: finding F-2 — the banner's "Semantics.hs:629-633" for the Let step
  is ~2 lines short of the Let case (631-636); the cited span still contains the Let
  reduction head, substance correct.
- transform.ml citations verified in-tree: :2733-2746 (probes error at runtime on
  infinite bounds) and :2758-2775 (value-spent-of-asset folds txInfo.inputs) — both
  read.
- "No parser/build/compiler run - the ask forbids it" (LIMITATIONS, lane uncertainty
  for cabol §) vs VERIFICATION.md recording a controller gate run: consistent — the
  gate record is the controller's own re-gate, and my independent reproduction
  matches it exactly (§6). Not fabricated.
- Net-acceptance-relation sentence present (LIMITATIONS cabol § + banner :313-331)
  and true per my independent derivation: with deployment constants substituted,
  every advancing arm and every funded close rejects on its keyed leg and the S0
  close is decision-exact — the artifact is then strictly stronger than the source's
  conditional accepts; as shipped, SPACES placeholders make the role probes and
  advancing-arm censuses read 0 → fail-closed rejects, disclosed. One precision
  gloss recorded as finding F-4: the universal "In every configuration the artifact
  is never weaker than the source" (:326-331) is loose against the artifact's own
  disclosed as-shipped mechanism (the S0-close count==0 census is vacuous with a
  blank own-hash, so a close tx leaving a bogus output at this script's address
  would be accepted as shipped where the real Marlowe validator rejects) — but the
  mechanism is disclosed two sentences earlier (:263-266) and the operative scoped
  claims (with-constants strictly stronger; as-shipped fail-closed arms) are true;
  the identical formulation was already adjudicated acceptable in this round's
  CU-171 r1 ACCEPT. Consistency maintained; no concealment, no fake data.
- Precedent claims check out: CU-142/CU-169/CU-171/FC05/CU-084 all exist with the
  cited shapes; CU-142 is ACCEPT (W4, review-log); CU-169/171 are same-wave W6
  (disclosed as such by the LIMITATIONS uncertainty (3)).
- No overstated fidelity, no missing limitation found: the settlement algebra,
  refund delivery, continuation-tag gap, multi-input collapse, scenario layer,
  redeemer renumbering, datum model encodings, placeholder constants, output-census
  narrowing, and ADA-only conservation are all disclosed (banner + LIMITATIONS).

## 5. License / provenance — PASS

Artifact header (:1-12) carries every A1 field: unit id CU-176-marlowe-example-cfd-
with-oracle, corpus row CC-0176, repo marlowe-lang/marlowe-cardano, pinned commit
99f432d8ef9dbd1b52b7fa089254de15913b490f, source path, source sha256 b9d709dd...ce956,
license Apache-2.0, purpose spending, base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f,
date 2026-09-30, lane w6-cu-0176-cabol, reviewer `queued`. Cross-checked against
units.jsonl of record (read-only): source.path, source_sha256, license, wave W6, row
CC-0176 all equal. Apache-2.0 is a permissive license — no GPL/AGPL hygiene issue
(A8). W6-selection.md:39 lists CU-176. The reviewer field reads `queued` with an
explanatory parenthetical — correct for a first-round artifact (no earlier round).

## 6. Parse evidence — PASS (A6 confirmed)

Reproduced myself, from /Users/angerman/Projects/zw3rk/cabol:

```
_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.cabol
```

- exit: 1
- first diagnostic line: `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.cabol:444:36`
- detail: `Error: Unknown keyword '0'` with the caret under the `0` of `TAG 0` on
  line 444 — `       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`, byte-identical in
  shape to the locked fixture LOCK:10, whose rejection at 10:36 with the same
  `Unknown keyword '0'` is the style guide's documented A6 baseline (sections/cabol.md
  "Surface-baseline caveat").

This matches VERIFICATION.md's recorded command/exit/mechanical state/diagnostic
exactly. The rejection stems from the locked-surface TAG declaration, sanctioned by
LOCK + LD-C3/FAM-2 — A6(a) and A6(b) both hold → a6_confirmed = true; verdict is
ACCEPT in the accepted-pending-route form.

## Controller gate fix — audited independently (disclosed in the ask)

The r1 gate note (VERIFICATION.md:16, coverage.jsonl controller_fix) says the wrapped
header source-path was joined onto its token line. Audit of the final bytes:

- Artifact :5 now reads, as one token line:
  `      * source-path: marlowe-cli/test/inline/role-based/cli/contract-for-differences-with-oracle.yaml`
  — the joined value equals units.jsonl's `source.path` for CU-176 (read-only
  comparison) and equals the actual on-disk corpus file path I hashed. The lane's
  expressed pin (repo + commit + path + sha256, :3-6) is preserved intact.
- The join touched only a col-7 comment line; no code line changed. The mechanical
  gate still rejects at :444:36 on the locked form — the fix neither introduced nor
  masked any finding; the post-fix digest in coverage.jsonl
  (`3a24f0e7...e31dd`) equals my independently computed sha256 of the on-disk file.
- Cosmetic residue only: the joined comment line is 101 chars (:5). Comment-banner
  prose is not bound by the code-line width convention (the 72/76 discussion in
  LIMITATIONS covers code lines); no action required.

## Findings register

- **F-1** (non-blocking, fidelity/idiomaticity): wait fences use raw `WS-FROM` not
  trimmed max(from, minTime); stricter-direction only, decision-invisible behind the
  keyed legs. Same class as CU-171 r1's accepted F-N1.
- **F-2** (non-blocking, honesty-precision): banner cites "Semantics.hs:629-633" for
  the Let step; the Let case is 631-636. Substance correct, span partially overlapping.
- **F-3** (non-blocking, honesty-precision): LIMITATIONS.md calls CU-171 an "accepted
  sibling" while its A12 recording is still pending (r1 ACCEPT dossier exists;
  review-log.jsonl ends at w5-r2); the same paragraph's uncertainty (3) discloses the
  same-wave status, so the claim is anticipatory, not fabricated.
- **F-4** (non-blocking, honesty-precision): the universal "In every configuration
  the artifact is never weaker than the source" glosses the disclosed as-shipped
  vacuous S0-close census; scoped claims are true; formulation identical to this
  round's accepted CU-171.
- **F-5** (cosmetic): controller join left a 101-char comment line (:5).

None of these is a class-1/2/5/6 repairable finding or a class-4 honesty breach; the
artifact stands as-is → ACCEPT.

## Checks run (this session)

1. `shasum -a 256` artifact + corpus source + SOURCE.md + LIMITATIONS.md +
   VERIFICATION.md (all recorded in SHA256SUMS).
2. Full read of the corpus yaml (345 lines) and the artifact (1181 lines).
3. Parse reproduction (§6) — exit 1, diagnostic byte-equal to VERIFICATION.md.
4. LOCK fixture full read; FC05 full read (EVALUATE MATCHING + bind-target pattern).
5. Grammar-doc greps: EQUALS-BYTES (:210), COMPUTE (:143), CONSTR forms.
6. Compiler-source greps: builtin table transform.ml:3612-3626 (all eight CALL
   spellings), value-spent-of-asset :2758-2775, tx-valid-from :2733-2746,
   read-output-datum-field-int :3273+; EQUALS-BYTES lexer transform_expr.ml:1150.
7. Precedent greps across the corpus tree: `USAGE DATA OPTIONAL` (accepted CU-017/
   CU-019/CU-048/CU-142/...), `WHEN CONSTR n ()` (accepted CU-005/CU-007/CU-008/...),
   `EVALUATE MATCHING REDEEMER` (accepted CU-005/CU-008/...), literal CALL args
   (accepted CU-007/CU-040/...), nested EVALUATE MATCHING (accepted CU-142:284,298,
   424,426 — structural awk verification).
8. Pinned-semantics spot-checks at the corpus repo (read-only): Types.hs, Semantics.hs,
   Run.hs, Scripts.hs spans listed in §4 — all verbatim-verified except the F-2
   off-by-two.
9. units.jsonl / coverage.jsonl / review-log.jsonl read-only cross-checks (§4, §5,
   controller-fix audit).
10. Hygiene sweep: tabs/CR counts, column-7/Area-A/Area-B awk check, banned-construct
    grep, C-operator-outside-comments awk, over-72 census, distinct-reject scan,
    ACCEPT/REJECT path audit.
11. W6-selection.md CU-176 presence; CU-171 r1 dossier read for consistency.

## Not checked

- The other four language artifacts of the unit (pascard/adabasic/karda/cardalog) —
  out of scope for this per-artifact review; their parse rows in VERIFICATION.md were
  not re-run.
- Route behavior beyond the single named parse command (no other routes invoked; no
  builds — per the ask, none were run: `dune`/`make` untouched).
- The lane's in-session reading of Semantics.hs beyond the spans cited (the full
  module was not read end-to-end; every policy-bearing citation was).
- Whether the controller's A12 recording for CU-171/169/176 happens after this review
  (process, not artifact).
- Execution semantics of the artifact (no compiler run beyond the parse gate — the
  surface is pre-lock by design; decision analyses above are static derivations
  against the pinned semantics).

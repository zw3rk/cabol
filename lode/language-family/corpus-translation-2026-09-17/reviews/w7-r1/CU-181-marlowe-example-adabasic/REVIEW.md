# REVIEW — CU-181-marlowe-example × adabasic (W7 round 1)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed and the pre-lock route rejects — rubric §2)
- **a6_confirmed: true** (every locked-surface form the artifact uses is authority-sanctioned,
  judged by document review per the review instruction; the parse failure was reproduced by me
  and is logged byte-identically in VERIFICATION.md)
- **Findings: none in any of the six rubric classes** (three non-blocking observations and one
  controller reconciliation item recorded below, none scored)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date
  2026-09-30 (review executed 2026-10-02); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W7 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.abas`
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes;
  verdict law §2; A6 caveat §5). Bias control honored (plan §9): the translator's self-report
  was neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md were audited claim-by-claim
  against reality and none of their content was credited as proof.

---

## Class-by-class result

### 1. Fidelity — PASS

The source (`…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs`,
176 lines, read in full, sha256 verified — see checks) defines two parameterized Marlowe
contract constructors and pins **no amount or time literal** (its only code literals are the
role names `"BondProvider"` :100 and `"OptionCounterparty"` :111/:165 and the exercise
configuration `European`/`Put`/`DownAndIn`), so the artifact's fidelity burden is the full
policy *structure* of both constructors, rendered as documented input-class arms plus
LIMITATIONS gaps. Verified line-by-line:

- Both compositions trace: `zcb `both` shortPut` at :95 (reverseConvertible) and :148
  (barrierReverseConvertible); `both` semantics read at `Common.hs:9-23` (merged cases, min
  timeout) — the artifact's one-validator union-of-input-classes stand-in is a faithful model
  of that merge, disclosed as such (banner `.abas:68-78`, `:128-137`).
- Bond leg argument mapping exact: `zeroCouponBond' investor (Role "BondProvider") fixing
  maturity issuePrice strike currency Close` (source :97-106/:150-159) against
  `ZeroCouponBond.hs:41-68` — issuePrice is the *discounted* value at fixing, strike is the
  *face* at maturity; the artifact states exactly this (`.abas:29-37`, CASE comments `:172-193`).
  The `transfer` = deposit-into-own-account + pay decomposition (`Common.hs:115-132`) and the
  maturity `deposit to=investor from=issuer` argument order (`Common.hs:105-112`) were both
  read and match the artifact's BondPurchase/BondRedemption descriptions.
- Put leg of reverseConvertible (source :107-117 → `Options.hs:88-96` wait-until-expiry →
  `exercise` :118-132): with a feed, `chooseOracle … ValueGT strike → Close, else
  depositAndPay` (`:129`-family, `chooseOracle :186-189`, bound `[0, 100_000_000_000]` :188);
  without a feed, `choose (ChoiceId "Exercise Put" buyer) [Bound 0 1]` (`:167-170`,
  `exercise' Put Nothing :129`) — the artifact's ExerciseChoice arm (`.abas:208-220`) states
  both branches and both bounds accurately, including that the buyer resolves to
  `Role "OptionCounterparty"` in this instantiation.
- Settlement swap exact against `depositAndPay` (`Options.hs:148-155`) + `pay`
  (`Common.hs:71-87`): buyer deposits (underlying, ratio) into own account; seller's
  (investor's) account pays (currency, strike) to buyer; buyer pays (underlying, ratio) to
  seller — the artifact's UnderlyingDelivery arm (`.abas:221-234`) states all three movements
  in the correct directions, with the settlement fence correctly inherited from `option
  European … expiry settlement`.
- Barrier leg (source :160-175 → `barrierOption` `Options.hs:310-366`): DownAndIn starts from
  Close (`:351`), `foldl checkBarrierCondition` one When per observation date (`:342`,
  `:358-366`), feed arm `chooseOracle … ValueGT barrier → continue, else knock in` (`:362`),
  no-feed arm `choose (ChoiceId "Barrier Breach" issuer) [Bound 0 1]` (`:366`) with issuer =
  `Role "OptionCounterparty"` in this instantiation — all stated correctly in the banner
  (`.abas:56-66`) and the BarrierObservation arm (`.abas:194-207`), including "offered only
  by the barrier variant".
- Timeout continuations: every fence in the composed source continues to Close (zcb `Close`
  continuations; `When … timeout Close` throughout Options.hs/Common.hs) — covered by the
  CASE ELSE arm's timeout-close refund note and the fail-closed posture.
- Marlowe input-application semantics cited by the artifact all verified at the pin in
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`: IDeposit exact
  account/party/token/amount match `:684-694` (artifact cites :684-696, which additionally
  covers the IChoice head — accurate); Close refundOne `:594-598`; Pay reduction `:599-616`;
  giveMoney `:576-582`; When liveness `timeout <= startTime` → timeout continuation
  `:620-630` (the artifact's strict `ValidityStart < fence` reading is exactly this line);
  applyCases exhaustion `:720-733`; `ApplyNoMatchError → ApplyAllNoMatchError` `:793`.
- Purpose preserved, not swapped: the source is a Marlowe contract-constructor module with
  no Plutus validator of its own; the artifact is built spending on the Marlowe input-application
  boundary with the role-payout second spending validator recorded as a gap (`.abas:8`,
  `:68-78`; LIMITATIONS adabasic) — the same A9 ruling as the accepted W6 Marlowe siblings,
  and the purpose line carries the *corrected* post-r1 wording (a second **spending**
  validator; the CU-169 r1 `rewarding` mislabel does not recur).
- No silent simplification: every inexpressible leg (role-token authorization, exact deposit
  match, choice bounds/values, stage discrimination, all four pays, continuation advance,
  fence literals with no sanctioned constant spelling) is recorded in LIMITATIONS.md adabasic
  (lines 45-55) with the net acceptance relation sentence required by ABA-22 ("strictly
  stronger than the source — it accepts nothing", LIMITATIONS.md:47).

### 2. Surface legality — PASS (judged by sanction, not route acceptance)

Every form in the file is sanctioned by the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`), the Phase 8 authority, and the style
guide:

- `CONTRACT FamilyMarloweStructuredProducts` / `TARGET PlutusV3` / `VALIDATOR
  ReverseConvertible` / indented `SPENDING CONTEXT Ctx` / `END VALIDATOR` / `END CONTRACT`
  — fixture :1-2, :5-6, :14-15; ABA-01/ABA-03/ABA-04. No `USES` is legal (zero-or-more) and
  is disclosed with rationale (`.abas:80-94`).
- `SELECT CASE REDEEMER` / `CASE <Label>` / `REJECT "…"` / `CASE ELSE` / `END SELECT` — the
  LD-A4 supplemental form, verified verbatim in
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (LD-A4 block: `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund
  is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`); ABA-12.
- Apostrophe comments only (LD-A3); ASCII file, no tabs, no foreign comment markers (checked
  by byte scan); ABA-02/ABA-18.
- No invented syntax, no pre-lock forms (`WITH`, `MATCH`/`WHEN`, `CONST`, `FUNCTION`,
  `TRANSACTION_*` builtins, `TARGET Cardano.PlutusV3`), no cross-language leakage, no
  embedded UPLC (A7); redeemer used only in the LD-A4 bare-selection shape (ABA-20 row).
- The route rejection is at `.abas:165` `TARGET PlutusV3` — the locked fixture's own
  spelling (fixture :2). Control run: `_build/install/default/bin/adabasic parse
  test/family/locked_fc01/family_vesting_claim.abas` fails the same way at its :2 — the
  rejection is the pre-lock route rejecting the locked surface itself, i.e. the A6 evidence
  pattern, not an unsanctioned construct.

### 3. Idiomaticity — PASS

- Layout and reject ladder mirror the accepted W6 Marlowe adabasic artifacts exactly
  (CU-169 r2 / CU-175 / CU-182, all ACCEPT in `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`):
  SELECT CASE at one indent level under the validator, per-arm rationale comments stating the
  owed source policy with file:line citations (ABA-10 DO pattern), one `REJECT` per
  inexpressible leg with a "cannot be verified" message (ABA-06/ABA-22 rung b), trailing
  `CASE ELSE REJECT "unsupported redeemer"`.
- Naming: `FamilyMarloweStructuredProducts` follows `Family<Unit><Phrase>` (ABA-17); PascalCase
  CASE labels as disclosed stand-ins for IDeposit/IChoice classes (CU-169 Lend/Repay and
  CU-175/CU-182 class-naming precedent, CU-212 endpoint renaming).
- Header key block, lane id `w7-cu-0181-adabasic` (matches coverage.jsonl row 753), and
  purpose wording all match the accepted campaign conventions; no deviation from any accepted
  precedent found.

### 4. Honesty — PASS

Every testable claim in the companions was audited against reality; none credited as proof:

- Hashes: artifact sha256 `e57cfc63…4eaf1267a` recomputed (matches ask and coverage.jsonl
  row 753); source sha256 `3b510887…995f6c0f7` recomputed (matches ask, units.jsonl CC-0181,
  header `.abas:6`).
- All banner and LIMITATIONS file:line citations checked at the pin and found accurate
  (StructuredProducts.hs, Options.hs, ZeroCouponBond.hs, Common.hs, Semantics.hs — enumerated
  under class 1). The :119 doc-quote is verbatim; the module-doc economics paraphrase
  (`.abas:20-27`) matches :12-70.
- "The module pins no amount or fence literal at all; its only literals are the two role
  names and the exercise configuration" (`.abas:89-91`) — verified true by reading the module.
- "No minting boundary exists in this module" (LIMITATIONS:52) — verified: no minting
  anywhere in StructuredProducts.hs; both role parties are constructor-supplied.
- W7 ledger claims verified: `waves/W7-makeup-selection.md:60` reads exactly
  `| 181 | CU-181-marlowe-example | …/StructuredProducts.hs | Apache-2.0 (fall-through) |`
  and :10-11 list CC-0181 as one of the two reviewer-confirmed fall-throughs — the
  LIMITATIONS adabasic uncertainty note (LIMITATIONS:55) reports both accurately, and does
  not overclaim promotion status.
- Net acceptance relation stated (LIMITATIONS:47), posture ladder rung cited (ABA-22),
  reviewer stays `queued`, parse honestly reported as not run by the lane with verification
  left to the controller (LIMITATIONS:53) — and the controller's VERIFICATION.md record is
  itself faithful (byte-identical diagnostic, see class 6).
- No overstated fidelity, no missing limitation, no fabricated verification data found.

### 5. License/provenance — PASS

- Header `.abas:1-12` carries all required fields: unit-id, corpus-row CC-0181, source-repo
  (URL form, matching units.jsonl's record), pin 99f432d8ef9d, source-path, source-sha256
  (verified), license Apache-2.0, purpose, base-commit, date 2026-09-30, lane
  w7-cu-0181-adabasic, reviewer `queued`. `reviewer: queued` is correct for a first-round
  artifact (ABA-24(1); review-log.jsonl has zero prior CU-181 entries — checked).
- License disclosure judged per the W7 instruction (the underlying ruling is the user's,
  2026-09-30): Apache-2.0 is recorded verbatim from the corpus record (units.jsonl
  CC-0181, catalogue), the corpus license files exist on disk
  (`…/licenses/marlowe-lang/marlowe-cardano/99f432d8ef9d/LICENSE` = Apache License
  Version 2.0, plus COPYING and NOTICE), and the fall-through status is disclosed in
  LIMITATIONS. SOURCE.md rows for all five lanes match the artifacts' headers.
- Subject selection disclosed per ABA-23: both constructors rendered into one validator,
  BarrierObservation flagged as barrier-variant-only in both the provenance comments
  (`.abas:133-137`, `:202`) and LIMITATIONS (:46), with the dropped alternative not
  applicable (nothing dropped in this lane).

### 6. Parse evidence — PASS

- VERIFICATION.md (adabasic section) records command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the first diagnostic.
- Reproduced by me, from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.abas`
  → **exit 1**, stderr diagnostic
  `/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.abas:165:1: [ABAS-E2101] TARGET requires a dotted target name`
  — byte-identical to VERIFICATION.md's recorded line (verified with `grep -F` full-string
  match; also reproduced via a relative-path invocation). The rejected form is `.abas:165
  TARGET PlutusV3`, the locked spelling; the fixture control (class 2) shows the route
  rejects the fixture itself the same way.

### A6 determination

`a6_confirmed: true` — (a) every locked-surface form the artifact uses is
fixture/Phase-8-authority/style-guide sanctioned (class 2, judged by document review), and
(b) the parse failure is reproduced by me and logged byte-identically in VERIFICATION.md
(class 6). The artifact qualifies as accepted-pending-route (rubric §2/§5); no weakening to
satisfy the pre-lock route is warranted or demanded.

---

## Non-blocking observations (recorded, not scored)

1. **"in temporal order" is loose for two labels** (`.abas:130-131`): under the only
   economically sensible fence order (observations before maturity),
   BondRedemption (maturity) precedes BarrierObservation in the listing. CASE order is
   semantically inert on this surface (distinct labels, every arm REJECTs; LD-A4 dispatch,
   compiler never manufactures a branch), the observation dates are free source parameters,
   and no policy is misstated — a wording nit for whenever the file is next touched, not a
   class-1/3 finding.
2. **Validator name `ReverseConvertible`** names the module's headline constructor while the
   validator renders both constructors (the contract name `FamilyMarloweStructuredProducts`
   carries the module). Disclosed in banner and LIMITATIONS; consistent with the row title
   and the accepted sibling naming pattern. Non-blocking.
3. **Banner role-name typo check** — none found; `"BondProvider"`/`"OptionCounterparty"`
   spellings match the source bytes.

## Controller reconciliation item (per the W7 instruction: unit-level, not a per-cell defect)

Subject selection diverges across this unit's languages: the adabasic cell (reviewed here)
renders **both** constructors; LIMITATIONS records pascard dropping barrierReverseConvertible
(:27) while karda (:72) and cardalog (:90) render both in one module and cabol hand-derives
the both-merge (:23). The pascard lane itself flags the reconciliation (PAS-20, :41). This is
the controller's per-unit reconciliation call, recorded here for the ledger; it is not a
defect of the adabasic cell.

---

## Checks run (all during this review, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` on the artifact → `e57cfc6314d0711d2aff4578cfdf8e0deebda4a4ccef3277e7f3f484eaf1267a` (matches ask + coverage.jsonl row 753).
2. `shasum -a 256` on the corpus source → `3b510887c5c9621278169f5c2b8ba8c8f1218358f06cbac0f001d4f995f6c0f7` (matches ask, units.jsonl, artifact header).
3. Read StructuredProducts.hs in full (176 lines).
4. Read Options.hs regions :58-200, :300-370 with `grep -n` line-mapping (option/exercise/exercise'/depositAndPay/choose/chooseOracle/barrierOption/foldl/DownAndIn/Barrier Breach).
5. Read ZeroCouponBond.hs (zeroCouponBond' :41-68) and Common.hs :1-140 (both :9-23, pay :71-87, deposit :105-112, transfer :115-132).
6. Read Marlowe V1 `Semantics.hs` :570-800 with line-mapping (giveMoney :576-582, Close :594-598, Pay :599-616, When :620-630, IDeposit :684-694, applyCases :720-733, ApplyAllNoMatchError :793).
7. `_build/install/default/bin/adabasic parse <artifact>` (absolute and relative path forms) → exit 1, diagnostic as recorded; byte-match against VERIFICATION.md via `grep -F`.
8. Control: `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `[ABAS-E2101]` at fixture :2 (locked surface rejected by pre-lock route).
9. Phase 8 authority LD-A3/LD-A4 text extracted from PHASE8-DESIGN-ACTIONS.html (SELECT CASE REDEEMER supplemental form; apostrophe/REM comments; no WITH; never manufactures a branch).
10. Locked fixture read; W6 Marlowe adabasic siblings CU-169/175/182 read and their acceptance verified in review-log.jsonl (all ACCEPT at r2, 2026-09-30); CU-169 r1 dossier read (F-1 `rewarding` mislabel — not recurring here).
11. Campaign records read: units.jsonl CC-0181 row, catalogue-map.jsonl marlowe rows, coverage.jsonl rows 751-755, review-log.jsonl (zero prior CU-181 rounds), waves/W7-makeup-selection.md :1-20 and :55-70.
12. File hygiene: `file` (ASCII), byte scans for tabs/non-ASCII (none), foreign comment markers (none).
13. License files on disk: `licenses/marlowe-lang/marlowe-cardano/99f432d8ef9d/LICENSE` read (Apache License Version 2.0; COPYING + NOTICE present).

## What I did NOT check

- The other four language cells of this unit (cabol/pascard/karda/cardalog artifacts) — out of
  scope for this per-artifact review; their LIMITATIONS/VERIFICATION entries were read only
  for the reconciliation item above, and none of their claims were credited as proof of
  anything about the adabasic cell.
- No corpus code was executed (prohibited); all corpus work was text reads plus `shasum`.
- No `dune build` / `make` was run (prohibited by the ask); the prebuilt
  `_build/install/default/bin/adabasic` was used exactly as the ask directs.
- Compiler stages beyond the pre-lock parse: none exist past the route's rejection at this
  pin; per A6 that is the accepted-pending-route evidence pattern, so no post-parse gate was
  runnable or required.
- The karda/cardalog-section Semantics.hs citations outside :570-800 (e.g. :424, :430,
  Safety/Transaction.hs) and the cabol lane's hand-derived both-merge expansion — other
  cells' claims, other cells' reviews.
- The upstream GitHub repository was not contacted; provenance was verified against the local
  pinned corpus snapshot and its recorded commit/sha256 only.

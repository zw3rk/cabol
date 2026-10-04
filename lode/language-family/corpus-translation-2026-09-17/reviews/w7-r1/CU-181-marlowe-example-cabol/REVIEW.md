# W7 r1 senior review — CU-181-marlowe-example × cabol

- **Verdict: REVISE** (two exact corrections; no REJECT-tier finding. After the corrections
  are applied and the mechanical gate re-run, the cell qualifies as accepted-pending-route.)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned; the parse
  failure is reproduced and logged below).
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date 2026-09-30; W7 review round 1 (campaign plan T-21).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.

## Artifacts under review

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.cabol`
  — sha256 `430e61c448eb416532832a9130115c9b78d60f91fa2a5aa5cb0a7838eacf7e5e` (verified by me,
  matches the ask). 1497 lines, read in full.
- Companions audited (none credited as proof): `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`.
- Corpus source of record:
  `…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs`
  — sha256 `3b510887c5c9621278169f5c2b8ba8c8f1218358f06cbac0f001d4f995f6c0f7` (verified by me,
  matches the expected pin). Read in full (176 lines). Corpus code never executed.

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact and the corpus source → both match the pins above.
2. `_build/install/default/bin/cabol parse <artifact>` (from the repo root, exactly as the ask
   names) → **exit 1**, first diagnostic line
   `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.cabol:591:36`
   with `Error: Unknown keyword '0'` pointing at the `TAG 0` of
   `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (artifact line 591). This reproduces
   VERIFICATION.md's recorded gate exactly (exit 1, same first diagnostic line).
3. Read in full: REVIEW-RUBRIC.md, `sections/cabol.md` (CBL-01..CBL-30), the locked exemplar
   `test/family/locked_fc01/family_vesting_claim.cabol` (56 lines), source module, artifact,
   companions. Listed `examples/family/contracts/FC00..FC07`.
4. Pinned-repo citation audit (read-only, at 99f432d8ef9d): `Common.hs` (both :12-21,
   advanceTillWhenAndThen :25-31, pay :82-87, deposit :105-112, transfer :130-132, waitUntil
   :61-68), `ZeroCouponBond.hs:60-68`, `Options.hs` (option :88-97, exercise :118-125,
   exercise' Put Nothing :129, oracle arm :132, depositAndPay :148-155, choose :167-170,
   chooseOracle :186-189 with Bound 0 100_000_000_000 :188, barrierOption :341-366 with the
   DownAndIn initial Close :351, checkBarrierCondition' Just/DownAndIn :362, manual arm :366),
   `Semantics.hs` (MarloweData :421-426, rolesCurrency :429-431, fixInterval :446-461,
   addMoneyToAccount :565-571, giveMoney Party-arm :574-579, Close/refundOne :591-599,
   paidAmount = min :601-616, When reduction endTime<timeout / timeout<=startTime /
   ambiguity :617-630, applyAction :683-705, applyCases [] = ApplyNoMatchError :731,
   applyAllInputs :756-793 with ApplyAllNoMatchError propagation :781-782, TEUselessTransaction
   :815-822), `Semantics/Types.hs` (TimeInterval inclusive :154-155, State.minTime :311-316,
   inBounds :492-494, Party Constr 0/1 :1057-1058, ChoiceId Constr 0 :1060, Token Constr 0
   :1062, InputContent tags 0/1/2 :1118, NormalInput wrapper :1119-1120), CLI `Run.hs`
   (roleAddress :1046, Role-arm payout datum (rolesCurrency, role) :1056-1059, role extraction
   :1069-1075, singleton role-token mint to changeAddress :1089-1093), `Scripts.hs:9-10`
   (precompiled marlowe-semantics blob). **Every citation checked held.**
5. CALL-spelling registry audit: all nine probe names the artifact uses
   (`tx-valid-from`, `tx-valid-to`, `count-tx-inputs-at-script`, `count-tx-outputs-at-script`,
   `sum-input-value-at-script`, `sum-output-value-at-script`, `sum-output-value-at-address`,
   `read-output-datum-field-int`, `value-spent-of-asset`) are implemented builtins in
   `src/cps/transform.ml:3610-3627`; `EQUALS-BYTES` at `src/blaster_operand_internal.ml:301`
   and `src/cps/transform_expr.ml:1150`; the infinite-bound runtime error claim verified at
   `src/cps/transform.ml:2734-2741`. (Read-only; nothing built.)
6. Precedent audit: `WHEN CONSTR n ()` nullary form (CU-146 `.cabol:222-236`), `COMPUTE … + …`
   (CU-175 `.cabol:801,1182`), `IF NOT FUNCTION EQUALS-BYTES(` (CU-169 `.cabol:404`),
   `USAGE DATA OPTIONAL` untagged sum datum (CU-169 `.cabol:317`), nested `EVALUATE MATCHING`
   (CU-169 `.cabol:336,343`), `tx-valid-from/to` deadline idiom (CU-169 `.cabol:334-335`),
   `PIC X(57)` payout address (CU-170 `.cabol:257`), header 12-key block and order (CU-169
   `.cabol:1-12` — identical key set/order to the artifact's lines 1-12).
7. Column-discipline check (scripted over all 1497 lines): every full-line comment has `*` in
   col 7; no code line starts before col 8; level-05/02 items in Area A (cols 8-11) match both
   LOCK (`02 TX-INFO` at col 11) and FC01 (`05 SCRIPT-TRANSACTION.` at col 8). Clean.
8. Header-form survey: `grep -h "source-repo:" …/*/*.cabol` → 154 artifacts, 15 with the
   `https://github.com/…` form; all 15 are W7-wave cells (CU-043/044/045/046/057/058/059/
   081/082/118/127/129/134/165/181); all 139 non-W7 artifacts, including the 9 accepted
   marlowe-cardano siblings, use the `owner/repo` shorthand.
9. `grep "unapplied"` across every unit's LIMITATIONS.md → only CU-181 carries the word.
10. coverage.jsonl read (never written): the cabol row records the same sha, parse_exit 1,
    diagnostic, lane `w7-cu-0181-cabol`, state `authored-pending-review`, review `queued (W7 r1)`.
11. `waves/W7-makeup-selection.md` read: CC-0181 is one of the two reviewer-confirmed
    fall-throughs (T-27 fragment-only ESCALATE upheld at t31), not a license promotion; the
    Apache-2.0 catalogue record was recorded verbatim — consistent with the ledger disclosures.

## Rubric scoring

### 1. Fidelity — PASS (no blocking finding)

The source module defines two builders over one shared zcb leg; the artifact renders BOTH
(variant 0/1 in the state datum) with the combinator expansion derived and disclosed in the
banner. I re-derived the expansion independently from the pinned siblings and it is correct,
including the subtle points: `both`'s min-timeout merge and its if-selected timeout
continuations (Common.hs:12-21), `advanceTillWhenAndThen` distribution of the premium `Pay`
(Common.hs:25-31), the M0 strike-case/timeout shape at equal maturity timeouts, the plain
product's outer timeout continuation reducing to the option-only tree (`both Close shortPut`),
and the barrier fold's innermost-first date order with the DownAndIn initial `Close`
(Options.hs:342, 351). Deposit equality legs match `applyAction` field-for-field
(Semantics.hs:683-693); choice name/owner/bounds legs match :695-705 with the concrete
`Bound 0 100000000000` pinned as WS-PRICE-MIN/MAX (Options.hs:188); the ValueGT decision is
spelled strict `IS GREATER THAN` (Options.hs:132/362). Timing fences carry the correct
strictness from Semantics.hs:617-630 (inputs while endTime < timeout strict; close when
timeout <= startTime with the fixInterval max(from, minTime) trim spelled as nested IFs;
ambiguous span rejects both ways; IntervalInPastError modeled per state). Payment mapping is
faithful (Party pays leave accounts, same-transaction quiescence, min-capped strike receipt,
Close refunds). Role authorization per Run.hs. Every gap I could test is recorded in
LIMITATIONS.md (continuation-tag keyed fail-closed, barrier list-data phase rejecting all
inputs, Address-party narrowing, Nothing-priceFeed branches, fence-order assumption, delivery
gaps, one-redeemer pinning, as-shipped accept-leaning terminal closes). No silent
simplification found; no purpose swap (spending, consistent with the accepted W6 Marlowe
sibling ruling; the source is a contract library whose on-chain subject is the Marlowe
spending validator).

### 2. Surface legality — PASS (A3 by sanction; A6)

Every construct is sanctioned: the locked tagged LINKAGE is LOCK's own form set (`TAG 0`/`TAG 1`,
`FILLER USAGE DATA` + `*>` tails, `POSIX-TIME-RANGE`, `REDEEMER`, `SPENDING-REF`/`TX-ID`/
`TX-INDEX`, `OPTIONAL`); `EVALUATE MATCHING … WHEN CONSTR n (binds)` per CBL-15/FC05; the
nullary `WHEN CONSTR 4 ()` per the accepted CU-146 precedent; `REJECT BECAUSE`/`ACCEPT.` per
CBL-07; all CALL probe spellings are implemented registry builtins (LD-C4 one-registry law);
`FUNCTION EQUALS-BYTES` is implemented and used by 31 accepted artifacts; `COMPUTE` with `+`
per CU-175; four divisions in order closed by `END CONTRACT` (CBL-01); no `SCRIPT-PURPOSE.`
on the tagged LINKAGE with the purpose stated in the banner (CBL-04 locked clause); columns
clean (CBL-02); single self-contained file, no imports (CBL-24). The route rejection at
591:36 is the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the identical form and
error class the style guide's A6 caveat documents for LOCK itself (10:36, `Unknown keyword
'0'`). Evidence, not a defect.

### 3. Idiomaticity — one finding (F1 below)

Otherwise reads like the canonical set and the CU-169 sibling (same paragraph decomposition,
same WS-BIND-* naming scheme, numbered policy-step comments per CBL-23/FC04, distinct reason
literals, verb-noun paragraphs, `WS-` scratch per CBL-21, `S9(18) COMP-5` times/amounts and
X(28)/X(32) byte widths per CBL-22).

### 4. Honesty — one finding (F2 below); everything else tested true

SOURCE.md claims verified (artifact path/sha, purpose, provenance — I re-verified the source
sha myself). VERIFICATION.md's gate reproduced byte-for-byte on the first diagnostic line.
The LIMITATIONS claims I could test all held (keyed fail-closed legs present in the artifact;
barrier phase rejects all inputs; as-shipped fence-placeholder behavior matches the banner's
own account — the terminal close arms' census-free EXPIRE legs accept trivially with
placeholder hashes while the advancing arms reject on "STATE INPUT NOT FOUND"; the run of
citations listed in check 4). F2 is the single inaccuracy found.

### 5. License/provenance — PASS

Complete 12-key header in the sibling key order (artifact lines 1-12): unit id, row id
CC-0181, repo, pin 99f432d8ef9d…, path, source sha256, license Apache-2.0 (the catalogue
record, verbatim — CC-0181 is a fall-through, not a promotion, per the W7 selection ledger;
the promotion question is itself disclosed in LIMITATIONS), base commit, date, lane
`w7-cu-0181-cabol` (unit-based per CBL-30(2)), reviewer `queued` — correct for a first-round
artifact. Nothing missing, nothing wrong.

### 6. Parse evidence — PASS

VERIFICATION.md records command, exit 1, mechanical state `parse-rejected-route-prelock`, and
the first diagnostic line; I reproduced exit 1 and the identical first diagnostic line with the
exact command the ask names.

## Findings (REVISE — exact corrections)

- **F1 (class 3, idiomaticity — header form deviates from accepted precedent without recorded
  justification).** Artifact line 3: `* source-repo: https://github.com/marlowe-lang/marlowe-cardano`.
  The campaign's accepted precedent is the `owner/repo` shorthand — all 139 non-W7 cabol
  artifacts and all 9 marlowe-cardano siblings (e.g. CU-169 `.cabol:3`
  `* source-repo: marlowe-lang/marlowe-cardano`); the URL form appears only in this wave
  (15 W7 cells). The value is correct and complete (no class-5 wrongness) — it is a form
  deviation. **Correction:** either write `* source-repo: marlowe-lang/marlowe-cardano`, or
  record the W7 URL-form convention at the wave/controller level; per-cell it should match the
  accepted precedent absent a recorded justification. (If the controller standardizes the URL
  form wave-wide, this finding is discharged by that record instead of an artifact edit.)

- **F2 (limitations accuracy — mischaracterizes the pinned source; disclosure-safe direction,
  so REVISE not REJECT).** LIMITATIONS.md cabol section, line 19: "Non-matching redeemer tags
  reject where Marlowe leaves non-applicable inputs unapplied (stronger; sibling convention)."
  Both halves are wrong: the pinned source ERRORS the whole transaction on a non-applying
  input — `applyCases _ _ _ [] = ApplyNoMatchError` (Semantics.hs:731), propagated as
  `ApplyAllNoMatchError` by applyAllInputs (Semantics.hs:781-782) — it does not leave them
  unapplied; and no sibling unit's LIMITATIONS carries this claim (grep over every unit's
  LIMITATIONS.md → only CU-181 contains "unapplied"). The artifact's reject is therefore
  decision-equivalent there, not stronger. **Correction:** replace the entry with, e.g.:
  "Non-matching redeemer tags reject; the source errors the transaction on a non-applying
  input (ApplyNoMatchError, Semantics.hs:731; ApplyAllNoMatchError, :781-782), so this leg is
  decision-equivalent there, not stronger." Not REJECT: the error overstates strength (hides
  no weakening), is not load-bearing for the artifact's net-acceptance relation (which is
  separately and accurately stated, artifact lines 433-457), and no verification data is
  fabricated.

## Non-blocking notes (recorded for the controller / optional tightenings)

- N1: CHECK-S0-CLOSE's comment (artifact :923-930) describes only the plain product's timeout
  continuation (the option-only tree); for variant 1 the outer timeout continuation is the
  observation tree W(t_n) (fold per Options.hs:342). Both variants reject on the same keyed
  continuation-tag leg, so no policy rides on the comment. A revise lane may tighten it while
  editing the file for F1.
- N2: unit-level subject divergence — pascard renders only `reverseConvertible` (barrier
  sibling dropped, disclosed PAS-20) while cabol/cardalog/adabasic render both constructors;
  per the review ask this is a controller reconciliation item (CBL-29 cross-language
  consistency), not a per-cell defect.
- N3: the banner's M0 notation (lines 122-125) flattens the intermediate `When [] maturity`
  wait that `both` leaves on the strike-case continuation; the artifact's actual legs carry
  that wait (CHECK-REPORT's maturity gate), so the flattening is presentational only — checked
  benign.

## What I did NOT check

- I did not build anything, run dune/make, or execute any corpus or artifact code (forbidden
  by the ask and lane law); the only executable invoked was the existing
  `_build/install/default/bin/cabol parse` binary, as the ask directed.
- I did not verify the Marlowe semantics beyond the lines cited above (no execution, no
  Isabelle cross-check); the expansion's correctness was checked by hand-derivation against
  the pinned sources only.
- I did not review the pascard/adabasic/karda/cardalog cells of this unit (separate reviews);
  their VERIFICATION.md entries were read only as context.
- I did not audit the campaign ledgers beyond reading coverage.jsonl's CU-181 rows and the W7
  selection ledger; no ledger was written.
- The `transform.ml` PIC-unwrap semantics claim ("the PIC selects the unwrap only", banner
  :471-474) was not independently verified against the compiler source beyond the registry
  entries above.

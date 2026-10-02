# W7 r2 FINAL review — CU-181-marlowe-example × cabol

- **Verdict: ACCEPT (accepted-pending-route)** — zero blocking findings across the six rubric
  classes after a fresh re-score. The r1 corrections were applied exactly; the mechanical gate
  reproduces; a6_confirmed is true. Per L-5 this verdict is FINAL for the cell.
- **a6_confirmed: true** (every locked-surface form the artifact uses is authority-sanctioned;
  the parse failure is reproduced and logged below).
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date 2026-09-30; W7 review round 2, the FINAL round (campaign plan T-21/L-5).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.

## Artifacts under review

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.cabol`
  — sha256 `df5f39a9186d79ae2ec26edaa04eecee364af8243cdbbe14fb1dd60609a2302c` (verified by me,
  matches the ask and the coverage row). 1497 lines, read in full this session.
- Companions audited (none credited as proof): `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`.
- Corpus source of record:
  `…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs`
  — sha256 `3b510887c5c9621278169f5c2b8ba8c8f1218358f06cbac0f001d4f995f6c0f7` (verified by me,
  matches the expected pin). 175 lines, read in full. Corpus code never executed.

## Round-1 corrections verified on the current bytes

- **F1 (class 3, header form) — applied-exactly.** The r1 correction prescribed writing
  `* source-repo: marlowe-lang/marlowe-cardano` (or a wave-level URL-form record, which does not
  exist — I checked the W7 selection ledger; no such convention was recorded, so the artifact-edit
  branch applies). Artifact line 3 now reads exactly
  `      * source-repo: marlowe-lang/marlowe-cardano` — byte-identical in form to the accepted
  sibling `CU-169-marlowe-example-zero-coupon-bond/CU-169-….cabol:3`, which I re-read this session.
  The one-line edit changed no other line (the artifact is still 1497 lines and the recorded
  diagnostic's position 591:36 is unchanged).
- **F2 (class 4, limitations accuracy) — applied-exactly.** The r1 correction prescribed the exact
  replacement text; LIMITATIONS.md cabol section line 19 now carries it verbatim:
  "Non-matching redeemer tags reject; the source errors the transaction on a non-applying input
  (ApplyNoMatchError, Semantics.hs:731; ApplyAllNoMatchError, :781-782), so this leg is
  decision-equivalent there, not stronger." I independently re-verified the entry's SUBSTANCE
  against the pinned source (it is true — see finding N1 below for the two line refs inside it,
  which the r1 prescription itself supplied stale and which therefore also landed verbatim).
- r1's non-blocking notes N1 (CHECK-S0-CLOSE comment describes only the plain product's timeout
  continuation) and N3 (the M0 notation flattens the intermediate `When [] maturity` wait) were
  explicitly optional; neither was applied. Both remain presentational-only; I re-checked them
  (see findings N2 and N4).

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact and the corpus source → `df5f39a9…` and `3b510887…`, both
   matching the ask's pins. LOCK
   `test/family/locked_fc01/family_vesting_claim.cabol` re-verified at `e04afa5e…`
   (the style guide pin).
2. `_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.cabol`
   (from the repo root, exactly as the ask names) → **exit 1**, first diagnostic line
   `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.cabol:591:36`
   with `Error: Unknown keyword '0'` pointing at the `TAG 0` of
   `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (artifact line 591). This reproduces
   VERIFICATION.md's recorded gate byte-for-byte (exit 1, same first diagnostic line, same
   absolute-path form), and it is the identical error class the style guide's A6 caveat documents
   for LOCK itself (`Unknown keyword '0'` at 10:36).
3. Read in full: REVIEW-RUBRIC.md, `sections/cabol.md` (CBL-01..CBL-30), the locked exemplar
   `test/family/locked_fc01/family_vesting_claim.cabol` (56 lines), FC05's
   `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol` (92 lines), the corpus
   source module, the artifact, the companions. Listed the FC00–FC07 dirs.
4. Pinned-sibling citation audit (read-only, at 99f432d8ef9d), every line re-read by me:
   `Common.hs` (both :9-23 with the case-list concatenation :14-15, min timeout :17, the
   if-selected continuations :18-21; advanceTillWhenAndThen :25-31; oracleInput bounds :56;
   waitUntil :61-68; pay :82-87; deposit :105-112; transfer :130-132),
   `ZeroCouponBond.hs` (zeroCouponBond' :60-68 — the prime variant depositing the face value
   into the investor's account), `Options.hs` (option :88-97, exercise :118-125, exercise' Put
   Nothing :129, exercise' Put Just :132, depositAndPay :148-155, choose :167-170 with bounds
   [0,1] and 0=expire/1=exercise, chooseOracle :186-189 with `Bound 0 100_000_000_000` at :188,
   barrierOption :341-366 with the foldl at :342, the DownAndIn initial Close :351, the
   observation step :358-359, the DownAndIn oracle arm :362, the manual arm :366),
   `Semantics.hs` (MarloweData :421-426, rolesCurrency :429-431, fixInterval :446-461 with the
   max(low, minTime) trim :455-459 and IntervalInPastError :460-461, addMoneyToAccount :566-572,
   giveMoney with the Party arm leaving accounts untouched :576-581 (arm at :579), refundOne
   :527-539, the Close reduction :594-598, paidAmount = min balance amountToPay :600-616 (min at
   :607), the When reduction :620-630 (endTime < timeout NotReduced :623-624; timeout <= startTime
   → continuation :627-628; else ambiguity error :630), applyAction :683-705 (the deposit equality
   conjunction at :685; the choice equality + inBounds + the choices insert at :695-705),
   applyCases :720-733 (the `[] = ApplyNoMatchError` equation AT :733), applyInput :736-738,
   applyAllInputs :758-795 (the NoMatch propagation AT :793; the []/close path :776-782),
   computeTransaction :815-829 (IntervalTrimmed→applyAllInputs :819; TEUselessTransaction :822;
   TEApplyNoMatchError :830)), `Types.hs` (AccountId = Party :140, ChoiceId :162,
   the TimeInterval inclusive comment :154-155, State :311-316, inBounds :492-494,
   Party tags :1058, ChoiceId tag :1060, Token tag :1062, InputContent tags :1118,
   NormalInput wrapper :1120), CLI `marlowe-cli/src/Language/Marlowe/CLI/Run.hs`
   (roleAddress :1046, the Role-arm payout datum (rolesCurrency, role) :1056-1059, the roles
   extraction for input authorization :1069-1075, the singleton role-token mint to the change
   address :1089-1095), and `marlowe/src/Language/Marlowe/Scripts.hs` (the precompiled
   marlowe-semantics/rolepayout blobs at :9-12). **All citations held except the two in the
   corrected F2 entry — see finding N1.**
5. CALL registry audit (compiler source, read-only, nothing built): every probe name the artifact
   uses is an implemented builtin in the V3 probe registry of `src/cps/transform.ml`
   (~:3606-3630), and I read each arity matcher: `count-tx-inputs-at-script` [hash],
   `sum-input-value-at-script` [hash, policy, name], `count-tx-outputs-at-script` [hash],
   `sum-output-value-at-script` [hash, policy, name], `read-output-datum-field-int`
   [hash, idx], `sum-output-value-at-address` [address, policy, name],
   `value-spent-of-asset` [policy, name], `tx-valid-from`/`tx-valid-to` [] — every arity matches
   the artifact's USING forms exactly. `FUNCTION EQUALS-BYTES` is implemented
   (`src/blaster_operand_internal.ml` ~:295-310 and `src/cps/transform_expr.ml` ~:1145-1155 →
   PEqualsByteString), and the infinite-bound runtime error claim matches the registry's own doc
   comment at `src/cps/transform.ml` ~:2733-2741.
6. Precedent audit (re-read at the cited lines this session): the nullary `WHEN CONSTR n ()`
   form (CU-146 `.cabol:222-236`), `USAGE DATA OPTIONAL` untagged sum datum (CU-169
   `.cabol:317`), the `tx-valid-from`/`tx-valid-to` deadline idiom (CU-169 `.cabol:334-335`),
   nested `EVALUATE MATCHING` (CU-169 `.cabol:336,343`), `IF NOT FUNCTION EQUALS-BYTES(` (CU-169
   `.cabol:404`), `COMPUTE … = … + …` (CU-175 `.cabol:801,1182`), the payout address
   `PIC X(57) VALUE SPACES` (CU-170 `.cabol:257`), and the 12-key header block and key order
   (CU-169 `.cabol:1-12` — identical key set and order to the artifact's lines 1-12, now
   including the shorthand repo form at line 3).
7. Column-discipline and banned-form sweep (scripted over all 1497 lines): every full-line
   comment has `*` in column 7; no code line starts before column 8; no tabs; the four divisions
   in fixed order plus `END CONTRACT CU-181-MARLOWE-STRUCTURED-PRODUCTS.`; a banned-form grep
   (`SCRIPT-PURPOSE|REMARKS|FILE SECTION|TRANSACTION SECTION|PROGRAM-ID|GO TO|STOP RUN|NEXT
   SENTENCE|GOBACK|STRING|UNSTRING|INSPECT|COPY|import|//|/\*`) returns only comment lines about
   the CBL-04 omission and LOCK's own `USAGE BYTE-STRING` form (a substring hit on "STRING",
   LOCK:36 spells the identical line). Clean.
8. Independent re-derivation of the combinator expansion (class 1): I re-expanded
   `zeroCouponBond'` via `transfer`/`deposit`/`pay` and `option`/`exercise`/`chooseOracle`/
   `depositAndPay` myself and re-merged the `both` shapes at the pinned fence order, including
   the equal-maturity-timeout M0 merge, the M0'≡M0 identity at the knock-in breach, the outer
   fixing When's merge, and the foldl barrier descent (innermost = the first list element, the
   DownAndIn initial `Close` at the innermost clean continuation). The banner's expansion
   (artifact lines 44-141) is CORRECT against the pinned sources.
9. Ledger reads (read-only, nothing written): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   CU-181 cabol row (records the current sha `df5f39a9…`, parse_exit 1, the same 591:36
   diagnostic, lane `w7-cu-0181-cabol`, state `revise-needed`, review `REVISE (W7 round 1)` —
   awaiting this r2 verdict); `review-log.jsonl` carries the r1 entry (REVISE, GLM-5.3, dossier
   path, a6_confirmed true, "revise lane queued per L-5");
   `waves/W7-makeup-selection.md` (:11 and :60) records CC-0181 as one of the two
   reviewer-confirmed fall-throughs of the T-28 set, with the catalogue license record
   `Apache-2.0 (fall-through)` — a fall-through, not a copyleft/empty-record promotion, so the
   header's verbatim `Apache-2.0` is the correct disclosure.

## Rubric scoring (fresh, this round)

### 1. Fidelity — PASS (no blocking finding)

The source module defines two builders (`reverseConvertible`, `barrierReverseConvertible`)
sharing one zcb leg and differing in the option leg; the artifact renders BOTH via a variant
discriminator in the state datum (states 0-3 serve both variants; state 4 is variant-1-only and
rejects "BARRIER PHASE IS NOT REACHABLE FOR THE PLAIN PRODUCT" for variant 0). My independent
re-derivation (check 8) confirms the banner's expansion is exact, including the subtle points:
the expanded bond leg (the fixing When with the premium deposit, the same-tx Pay out to the
BondProvider Party, the inner strike-deposit When at maturity), the option leg (the pure wait at
maturity, the exercise When at settlement, the choice with bounds [0, 100000000000], the ValueGT
decision spelled strict `IS GREATER THAN`, the breach→Close / exercise→depositAndPay branches,
the deposit-pay-pay chain), the equal-timeout M0 merge whose strike case continues into the wait
(carried by the artifact's CHECK-REPORT wait fence), the M0'≡M0 knock-in identity, and the
foldl observation descent with the DownAndIn initial Close. Deposit equality legs match
applyAction :684-685 field-for-field; choice legs match :695-705 with inBounds :493-494 and the
concrete bounds pinned as WS-PRICE-MIN/MAX. Timing fences carry the correct strictness from
Semantics.hs:620-630 (inputs strictly before the fence; the close arms' two-leg nested-IF shape
with the fixInterval max(from, minTime) trim; the ambiguity span rejecting both ways, matching
the ambiguity error; the IntervalInPastError leg spelled on the state minimum). Payment mapping
is faithful (Party pays leave the contract accounts per giveMoney :579; every step reduces to
quiescence in the same transaction per applyAllInputs; the strike receipt min-capped per :607;
Close refunds via refundOne; the role-payout delivery per Run.hs:1046,1056-1059). Role
authorization per the Run.hs role-token model (:1069-1075, :1089-1095). Every gap I could test
is recorded in LIMITATIONS.md (continuation-tag keyed fail-closed on every advancing arm;
barrier list-data phase rejecting all inputs; Address-party narrowing; Nothing-priceFeed
branches with both source lines verified; fence-order assumption; delivery gaps; one-redeemer
pinning; the as-shipped accept-leaning terminal closes). No silent simplification found; no
purpose swap (spending, consistent with the accepted W6 Marlowe siblings). One new subtlety
found and judged non-blocking (finding N3 below).

### 2. Surface legality — PASS (A3 by sanction; A6)

Every construct is sanctioned: the LINKAGE is LOCK's own form set (`TAG 0`/`TAG 1`, `FILLER
USAGE DATA` + `*>` tails, `POSIX-TIME-RANGE`, `REDEEMER`, `SPENDING-REF`/`TX-ID`/`TX-INDEX`/
`OPTIONAL` — LOCK:10-40, re-verified byte-pinned); the untagged `USAGE DATA OPTIONAL` sum datum
is the accepted CU-169:317 spelling (the artifact's state is a multi-tag sum; LOCK's own `TAG 0
OPTIONAL` covers a single-tag datum); `EVALUATE MATCHING … WHEN CONSTR n (binds)` per
CBL-15/FC05, including nested and applied to the REDEEMER and to WS- bind targets (CU-169
:336,343); the nullary `WHEN CONSTR 4 ()` per CU-146:222-236; `REJECT BECAUSE`/`ACCEPT.` per
CBL-07 with distinct reason literals; all CALL spellings are implemented registry builtins with
matching arities (check 5 — the LD-C4 one-registry law); `FUNCTION EQUALS-BYTES` is implemented;
`COMPUTE` with `+` per CU-175; four divisions in order closed by `END CONTRACT` (CBL-01);
columns clean (CBL-02); no `SCRIPT-PURPOSE.` on the tagged LINKAGE with the purpose stated in
the banner (CBL-04); single self-contained file (CBL-24). The route rejection at 591:36 is the
locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the identical form and error class LOCK
itself produces. Evidence, not a defect.

### 3. Idiomaticity — PASS (r1's F1 fixed; nothing new)

The header now matches the accepted sibling form exactly. The body reads like the canonical set
and the CU-169 sibling family: the same paragraph decomposition (per-state EVALUATE MATCHING on
RC-STATE dispatching a nested EVALUATE MATCHING on REDEEMER), the WS-BIND-* naming scheme for
per-arm bind targets (FC05's pattern), numbered policy-step comments per CBL-23/FC04, distinct
reason literals, verb-noun paragraphs, `WS-` scratch per CBL-21, `S9(18) COMP-5` times/amounts
and X(28)/X(32) byte widths per CBL-22, and exact-width role-name literals ("BondProvider" =
12 chars on `PIC X(12)`, "OptionCounterparty" = 18 chars on `PIC X(18)` — both counted).

### 4. Honesty — PASS (one precision note, N1; everything else tested true)

Every SOURCE.md claim I can test held (row id, repo, pin, path, source sha re-verified by me,
license, base commit, lane, purpose, artifact path/sha). VERIFICATION.md's gate reproduced
byte-for-byte. The LIMITATIONS claims I could test all held — the keyed fail-closed legs are
present in the artifact as described; the barrier phase rejects all inputs after its expressed
prefixes; the as-shipped accept-leaning account of the terminal closes matches the artifact's
own fence shapes; the corrected F2 entry's relation claim (decision-equivalent) is TRUE and I
verified its mechanism in the pinned source. No overstated fidelity, no missing limitation of
any weaker direction, no fabricated verification data.

### 5. License/provenance — PASS

Complete 12-key header in the sibling key order (CU-169:1-12 verified identical): unit id, row
id CC-0181, repo `marlowe-lang/marlowe-cardano` (the sibling shorthand, F1 applied), pin
`99f432d8ef9d…b490f` in full, path, source sha256 `3b510887…` (re-verified by me), license
Apache-2.0 (the catalogue record verbatim — CC-0181 is a reviewer-confirmed fall-through per
the W7 selection ledger, not a promotion; the promotion caveat was still disclosed in the
LIMITATIONS uncertainties), base commit `2c2700dcc…`, date, lane `w7-cu-0181-cabol` (unit-based
per CBL-30(2), matching coverage.jsonl), reviewer `queued (…)` — correct for an unaccepted
artifact at this round, per the ask's explicit ruling. The ledger records the r1 review
(review-log.jsonl, verified) and the coverage row carries the current artifact sha.

### 6. Parse evidence — PASS

VERIFICATION.md records the command, exit 1, mechanical state `parse-rejected-route-prelock`,
and the first diagnostic line; I reproduced exit 1 and the identical first diagnostic line with
the exact command the ask names, on the current bytes.

## Findings — all NON-BLOCKING (none warrants a REVISE under L-5)

- **N1 (citation precision — LIMITATIONS.md:19, the corrected F2 entry, carries two stale line
  refs; substance verified true).** The entry's mechanism claim is correct: the source errors
  the whole transaction on a non-applying input. But the pinned file puts
  `applyCases _ _ _ [] = ApplyNoMatchError` at **Semantics.hs:733** (the entry cites :731, which
  is `Nothing -> ApplyHashMismatch`) and `ApplyNoMatchError -> ApplyAllNoMatchError` at
  **:793** (the entry cites :781-782, which is the `[] -> ApplyAllSuccess` close path inside the
  same function). Supporting chain verified: `applyInput _ _ _ _ = ApplyNoMatchError` :738 and
  `ApplyAllNoMatchError -> Error TEApplyNoMatchError` :830. The staleness originates in the
  round-1 prescription text, which supplied exactly these two refs and which the reviser copied
  verbatim as instructed — so the correction was applied exactly and the defect is inherited,
  not introduced, by the revision. Non-blocking: the entry's relation claim is true, both refs
  still land inside the correct functions, and nothing rides on them. Optional controller fix:
  edit the two numbers (731→733, 781-782→793).

- **N2 (r1's N1 leftover, re-checked and still benign).** CHECK-S0-CLOSE's comment (artifact
  :923-930) still describes only the plain product's timeout continuation ("the option-only
  tree"); for variant 1 the outer timeout continuation is the observation tree W(t_n) (fold per
  Options.hs:342; the banner describes this correctly at :126-137). Both variants reject on the
  same keyed continuation-tag leg, so no policy rides on the comment. Still optional.

- **N3 (new this round — the barrier product's outer When also carries the oracle-report case;
  the artifact's state 0 rejects pre-fixing reports; strictly stronger, net-covered, not
  per-arm named).** Derivation from the pinned sources: `shortPut` (variant 1) is the foldl
  result C_n (Options.hs:342), and `both` (Common.hs:12-21) concatenates BOTH case lists into
  the merged outer When at the fixing timeout: [premium-deposit, oracle-report]. The true source
  therefore ACCEPTS a pre-fixing oracle report for variant 1 (any IChoice matching the oracle
  case while the When stands, i.e. endTime < fixing — Marlowe cases apply throughout the When's
  window, not only "at" the observation dates) and transitions (clean → still awaiting the
  premium with the descent advanced; breach → the option activates while the premium is still
  pending). The artifact's state-0 Constr 2 arm rejects it outright
  ("REPORT BEFORE THE OPTION PHASE IS NOT A TRANSITION" — accurate for variant 0, where the
  reject is decision-equivalent with ApplyNoMatchError :733/:793, but a strengthening for
  variant 1). Judged NON-BLOCKING: (a) the direction is fail-closed (rejects more, never less)
  — the artifact accepts nothing the source rejects; (b) the post-report state is list data the
  model's datum alphabet cannot represent (the same CBL-25 gap that collapses the whole M_k/W_k
  descent into tag 4), so rung (b) fail-closed is the sanctioned posture for exactly this input;
  (c) the banner's net-acceptance sentence — "The barrier product is strictly stronger
  everywhere" (:451-453) — is TRUE and covers this transition class at the net level; (d) r1's
  own N1 precedent treats a variant-0-flavored description of a shared arm as non-blocking when
  no policy rides on the difference. The residual imprecision is that the banner's structural
  description ("adds, between the fixing and the knocked-in state, the observation descent",
  :126-127) presents the observations as starting at/after the fixing, whereas the merged case
  list exposes the oracle-report arm from time 0. Optional controller tightening: one LIMITATIONS
  clause naming the pre-fixing report arm as a disclosed strictly-stronger reject, plus (if
  desired) a variant-agnostic wording of the state-0 report reason literal.

- **N4 (r1's N3 leftover, re-checked and still benign).** The banner's M0 notation (:122-125)
  still flattens the intermediate `When [] maturity` wait that `both` leaves on the strike-case
  continuation; the artifact's actual legs carry that wait (CHECK-REPORT's maturity gate), so
  the flattening is presentational only. Still optional.

- **N5 (not independently re-derived — the PIC-unwrap semantics claim).** The banner (:471-474)
  claims the nominal PIC widths "select the unwrap only" for full bytestrings bound from USAGE
  DATA. I did not re-derive this from the compiler source beyond the registry entries (same
  posture as r1); it is the same claim the accepted marlowe siblings (CU-169/170/174/175/176)
  rest on with identical widths, so the accepted precedent carries it here.

## What I did NOT check

- I did not build anything, run dune/make, or execute any corpus or artifact code (forbidden by
  the ask and lane law); the only executable invoked was the existing
  `_build/install/default/bin/cabol parse` binary, as the ask directed. Nothing was compiled.
- I did not verify the Marlowe semantics beyond the lines cited above (no execution, no Isabelle
  cross-check); the expansion's correctness was checked by hand-derivation against the pinned
  sources only.
- I did not review the pascard/adabasic/karda/cardalog cells of this unit (separate reviews);
  their LIMITATIONS/VERIFICATION entries were read only as context. The unit-level subject
  divergence (pascard renders only reverseConvertible, disclosed per PAS-20, while cabol renders
  both constructors) remains a controller reconciliation item per the ask's framing, not a
  per-cell defect — and for the cabol cell both constructors ARE rendered, so this cell is not
  the diverging one.
- I did not audit the campaign ledgers beyond reading the CU-181 rows, the r1 review-log entry,
  and the W7 selection ledger; no ledger was written.
- I did not independently verify r1's full pinned-sibling citation corpus beyond the entries
  re-listed in check 4 above (which covers every load-bearing citation for this round's
  findings, including both corrections).
- The transform.ml PIC-unwrap semantics claim (N5) was not re-derived; the pre-fixing-report
  reachability (N3) was established by reading the pinned sources' merge equations
  (Common.hs:12-21, Options.hs:342,358-366), not by executing anything.

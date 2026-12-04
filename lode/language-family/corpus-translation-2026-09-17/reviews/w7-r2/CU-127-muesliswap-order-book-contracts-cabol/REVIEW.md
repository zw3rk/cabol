# REVIEW — W7 round 2 (FINAL) — CU-127-muesliswap-order-book-contracts × cabol

- **Verdict: ACCEPT** (a6_confirmed → eligible for recording as
  `accepted-pending-route`; FINAL at this round per L-5)
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (LOCK / LD-C3 / GRAMMAR / style guide / accepted-cell
  attestations, all re-verified by me this session from primary bytes), and
  the pre-lock route's parse failure is reproduced by my own run
  (`_build/install/default/bin/cabol parse …` → exit 1, first diagnostic
  `…cabol:170:36`, `Error: Unknown keyword '0'` careted on the locked
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` line) and is logged.
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 2 (campaign
  plan T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.cabol`
  (352 lines; sha256 `2667cbc9ed2835546f7027aabd264082fb8d95a5e36a0ea4830832342399b7c5`
  — verified by me, matches the ask's pin; differs from round 1's
  `bddcd0aa…`, consistent with a substantive revision).
- Corpus source of record: `order-validator/src/Cardano/MuesliSwapOrderValidator/OrderValidator.hs`
  @ MuesliSwapTeam/muesliswap-cardano-contracts `bdd5b2f344697b3d866d12918e1a03c9009bc3e9`
  (183 lines; read IN FULL by me; sha256 `96677cc0436775a2b0c4e9091c75955033b3739784316b6d075daa1e5fc68748`
  — verified by me, matches the ask's pin exactly).

---

## 1. Round-1 corrections verification (on the current bytes)

- **F1 (class 1+4, blocking): applied-exactly** — option (i), the preferred
  correction, AND additionally option (ii)'s record-keeping. Both
  `CHECK-CREATOR-PAID` (artifact :263-275) and `CHECK-INPUTS-COVER`
  (:310-322) now branch on `IF FUNCTION EQUALS-BYTES(O-BUY-CURRENCY OF
  ORDER, WS-ADA-POL) AND FUNCTION EQUALS-BYTES(O-BUY-TOKEN OF ORDER,
  WS-ADA-NAME)` and on that branch `COMPUTE WS-NEED-TOTAL = O-BUY-AMOUNT
  OF ORDER + WS-MIN-ADA` (artifact :267-268, :314-315 — the exact COMPUTE
  spelling the correction specified, attested CU-116 `.cabol:211-213`,
  verified by me), then one `IS LESS THAN WS-NEED-TOTAL` reject per leg
  (:272-274, :319-321); the non-ADA class keeps the two-probe decomposition
  in the ELSE arms (:276-291, :323-337). `WS-NEED-TOTAL PIC S9(18) USAGE
  COMP-5 VALUE 0` declared at :166. The banner was rewritten to state the
  collapse premise correctly (:60-69, :156-159, :254-261, :303-308), and the
  r1-falsified "leg 1 is exact" claims (old :57-58, :113-114) were replaced
  by true per-class statements (:124-129: "leg 1 is exact on the non-ADA
  class (two-entry per-asset decomposition) and on the ADA-priced class
  (summed one-entry threshold)"). Beyond the minimum, the r2 record also
  carries option (ii)'s entry: LIMITATIONS.md:13 documents the corner with
  the summed-threshold semantics, the rendering claim ("Rendered exactly
  (W7 r1 correction) … no residual fail-open on this class"), and the exact
  decode-liveness caveat the correction demanded (capacity vs exact-width
  reading, both directions named, "The pending route's reading decides —
  disclosed, not resolved").
- **F2 (class 3, net-relation sentence in LIMITATIONS §cabol):
  applied-exactly** — LIMITATIONS.md:16 now opens "Net acceptance relation
  (CBL-28): with WS-OWN-HASH resolved and in-width datums, CancelOrder is
  exact; leg 1 is exact on the non-ADA class … and on the ADA-priced class
  (summed one-entry threshold); … leg 2 is weaker (own contents may cover
  the sums) …" — present, per-class accurate, and consistent with the
  banner (:124-132).
- **F3a (class 3, citation range): applied-exactly** — LIMITATIONS.md:10
  now cites `(transform.ml:2799-2804, 3417-3423)`; both ranges verified
  accurate by my own reads this session (:2799-2804 is
  `count-tx-inputs-at-script`'s docstring, :3417-3423 is
  `sum-input-value-at-script`'s; both state credential-only keying).
- **F3b (class 3, COMP-5/INTEGER wording): applied-exactly** —
  LIMITATIONS.md:12 now spells the datum field "oBuyAmount USAGE INTEGER
  (the LOCK:37 spelling)" (verified: LOCK:37 is
  `04 TX-INDEX    USAGE INTEGER.`) and attributes the S9(18) COMP-5
  ceilings to "the WS scratch comparators (WS-GETS-BUY/WS-IN-BUY/
  WS-MIN-ADA), not of the datum decode"; the banner (:103-111) was updated
  to the same effect.
- **F4 (unit-level posture divergence): not-a-per-cell-defect**, exactly as
  r1 judged — cabol renders FullMatch's expressible subset with disclosed
  weaker corners while pascard/adabasic fail-close the FullMatch arm and
  karda/cardalog render cancel-only (LIMITATIONS §pascard :20-34,
  §adabasic :36-47, §karda :49-62, §cardalog :64-78). Per the ask's W7
  review instructions this is a controller reconciliation item at unit
  level, not a defect of this cell. Recorded for the controller in §3.

---

## 2. Fresh six-class scoring (round-1 verdict does not carry)

### Class 1 — Fidelity: PASS

Source read in full by me; every policy-bearing element traced (banner line
citations all verified against the actual source bytes):

- Redeemer dispatch (`OrderValidator.hs:86-91`): `EVALUATE MATCHING
  REDEEMER` (:231-245) with `WHEN CONSTR 0 ()` (CancelOrder, field-less —
  constructor set at :67-69) → `VALIDATE SIGNATURE OF O-CREATOR OF ORDER
  USING TX-INFO OF SCRIPT-CONTEXT` (:232-236) = `txSignedBy info (oCreator
  order)` (:87-88, :148-149) — exact, LOCK:48-49 spelling (CBL-17).
  `WHEN CONSTR 1 ()` → FullMatch. `WHEN OTHER → REJECT` (:244-245) — same
  fail-closed direction as the source's decode failure.
- FullMatch legs in source order (:241-243 = the two `correctFull` conjuncts
  at :141-146, then `twoParties` at :151-156):
  - Leg 1 (`:141-144`): **non-ADA class** (:276-291) — two probes
    `value-paid-to-pubkey(creator, oBuyCurrency, oBuyToken) >= oBuyAmount`
    and `value-paid-to-pubkey(creator, "", "") >= 1500000` — the exact
    per-asset decomposition of `Value.geq` against the two-entry threshold
    `orderedValue <> lovelaceValueOf 1500000` (Value.geq is pointwise ≥ per
    asset class; singleton asset keys are distinct map keys). **ADA class**
    (:263-275) — `WS-NEED-TOTAL = oBuyAmount + 1500000` and the single
    lovelace probe `>= WS-NEED-TOTAL` — exact for the one-entry summed
    threshold (Value's `<>` sums per-asset quantities, `:144`). The
    half-empty corner (exactly one of the two buy operands empty) takes the
    ELSE branch and probes two distinct entries — exact, since `("", x) ≠
    ("", "")` as map keys; the branch condition `currency="" AND token=""`
    identifies exactly the class where the buy entry coincides with the
    lovelace entry. Zero/negative `oBuyAmount` degenerate classes behave
    identically on both sides (probe sums ≥ 0 vs threshold entries ≤ 0).
  - Leg 2 (`:145-146`): same class split (:310-337); both legs restated as
    per-asset sums over all inputs at the script credential — the weaker
    own+counterparty totals, **recorded** (LIMITATIONS:9) with the accurate
    cause (`value-of-input-asset` requires a compile-time literal index —
    verified by me at `src/cps/transform.ml:2681-2691`: "value-of-input-asset
    N must be an integer literal").
  - Census (:339-349): `count-tx-inputs-at-script(WS-OWN-HASH) = 2` =
    `twoParties` (:151-156); exact on datum-bearing inputs, both directions
    at the datum-less corner recorded (LIMITATIONS:10 — the probes key on
    the script payment credential only, verified at transform.ml:2799-2804
    and :3417-3423).
- Floor literal `1500000` in both legs (:155, :268, :288, :315, :334) —
  source :144, :146, verbatim.
- Datum ABI (:208-216): `ORDER-DATUM USAGE DATA TAG 0 OPTIONAL` wrapping
  `ORDER USAGE DATA TAG 0` [creator, buyCurrency, buyToken, buyAmount] =
  OrderDatum = Constr 0 [Order] / Order = Constr 0 [pkh, cs, tn, int]
  (:48-53, :64, :69, :72-74, :76) — arity exact per LD-C3 ("The direct
  children of each tagged group also state its exact arity").
- Purpose: spending — preserved (banner :8; `SPENDING-INFO USAGE DATA TAG
  1` :198 is the one purpose declaration per CBL-04/LD-C3; no
  SCRIPT-PURPOSE on the tagged LINKAGE, correct).
- V1 source in the locked V3 encoding: disclosed (banner :29-33,
  LIMITATIONS:15); consistent with LOCK itself (a V1-era vesting rendered in
  the locked V3 encoding) and the artifact's `COMPILER-TARGET.
  CARDANO-UPLC-V3.` (:136). Sanctioned stance.
- No silent simplification found: the three real inexpressibilities
  (counterparty isolation, datum-hash leg, script-address
  `resolvePubKeyHash`) are each recorded with direction labels verified
  accurate against the compiler (`transform_v3_helpers.ml:994-1012` —
  PubKeyCredential-only fold, non-PubKey outputs contribute 0).
- WS-OWN-HASH placeholder (:147): CU-106's exact spelling (verified
  CU-106 `.cabol:152`); fail-closed analysis verified (no probe CALL in the
  CancelOrder arm; census ≠ 2 when the hash matches nothing). Recorded
  LIMITATIONS:14.

### Class 2 — Surface legality: PASS

- LINKAGE byte-parallel to LOCK:10-37 (verified by my own reads; the only
  divergence is slot 8 as `03 FILLER USAGE DATA. *> validity range; no
  deadline in the source` where LOCK:19 types TIME-RANGE — the sanctioned
  FILLER-skip for an unused field per CBL-09, and the source genuinely
  carries no deadline policy). SIGNATORY `PIC X(28) USAGE PAYMENT-KEY-HASH
  OCCURS DYNAMIC` (:180-182) = LOCK:20-22; bare `02 REDEEMER USAGE DATA.`
  (:193) = LOCK:31; SPENDING-INFO/SPENDING-REF/TX-ID/TX-INDEX (:198-201) =
  LOCK:34-37.
- The one novel datum shape (OPTIONAL TAG-0 group wrapping a TAG-0 group
  with typed 05 leaves) is sanctioned by LD-C3's rule text: "CABOL must
  accept ordinary COBOL levels 02 through 49. **Levels state nesting.**",
  LOCK itself nests a TAG group under a TAG group (SPENDING-INFO→
  SPENDING-REF), OPTIONAL wraps a TAG payload (VESTING-DATUM), and neither
  composition ban (OPTIONAL+OCCURS on one entry; ordered-children+
  FIELD-INDEX mixing within one group) is triggered. Arity exact (1 and 4).
- The r2-added forms, each independently sanctioned:
  - `FUNCTION EQUALS-BYTES(x, y)` — GRAMMAR:170 (FUNCTION as condition) +
    :210 (function catalogue); attested CU-106 `.cabol:269-271` (verified by
    me) and in **30 accepted cabol cells** (my census).
  - `COMPUTE WS-NEED-TOTAL = A + B` — GRAMMAR:143; attested CU-116
    `.cabol:211-213` (verified by me — the identical pattern, including the
    following compare-and-REJECT shape) and in **48 accepted cells**.
  - Compound condition with AND — GRAMMAR:168 (`<condition> ( AND | OR )
    <condition>`, recursive; FUNCTION calls are conditions); the
    continuation-line shape attested in an accepted cell at CU-059
    `.cabol:755-756` (`IF WS-PAIR-TAG IS EQUAL TO 0 / AND WS-PAIR-KEY IS
    EQUAL TO 2 / CALL …`; also :1143-1144, :1341-1342 — verified by me);
    same-line form at CU-017 `.cabol:178` (verified by me).
  - Nested `IF … END-IF` inside IF/ELSE arms — GRAMMAR:110 (`<statement>`
    includes `<if-statement>`) + :123-128 (arm body is a statement list);
    LOCK:47-55 sanctions multi-statement IF/ELSE arms; **25 accepted cells**
    attest IF-nested-in-IF-arm shapes (my census).
  - `ELSE` — LOCK:53 (byte-locked); **98 accepted cells**.
  - `IF … IS OMITTED` positive guard (:225) — LD-C3 ("CABOL extends … the
    OMITTED condition … to an OPTIONAL LINKAGE item"); 28 accepted cells.
  - Probe CALLs — registered at `src/cps/transform.ml:3608-3617` (verified:
    value-paid-to-pubkey, count-tx-inputs-at-script, sum-input-value-at-
    script); operand orders verified against the implementations — (pkh,
    policy, name) for value-paid-to-pubkey (:2784-2797), (hash) for
    count-tx-inputs-at-script (:2805-2808), (hash, policy, name) for
    sum-input-value-at-script (:3417-3426) — the artifact's CALLs match;
    18/39/41 accepted cells attest the three spellings (my census).
- No invented syntax, no host-language path spellings (all qualified access
  via `OF` — CBL-12), no embedded UPLC, no imports/COPY (CBL-24 — single
  self-contained file).
- Route behavior judged by sanction, not acceptance: my parse run exits 1
  on the locked CBL-09/LD-C3 form — the expected A6 evidence, matching the
  style guide's recorded LOCK:10:36 failure (2026-09-22 check), not a
  defect.

### Class 3 — Idiomaticity: PASS

Four divisions in fixed order (:13-16, :134-136, :138-168, :218+);
division/section headers and paragraph names mechanically at Area A col 8
(verified by script; `VALIDATE-ORDER.` :219, `CHECK-CREATOR-PAID.` :249,
`CHECK-INPUTS-COVER.` :293, `CHECK-TWO-PARTIES.` :339 — all at 7 leading
spaces); sentences in Area B col 12+; no tabs anywhere (scripted check);
column-7 `*` comments and `*>` inline tails (CBL-23); verb-noun paragraphs
(CBL-20); `WS-` grouped scratch, `S9(18) COMP-5` amounts, `PIC X(28)`/
  `X(32)` byte widths, `PIC X(1) VALUE x""` ADA operands (CBL-21/CBL-22 +
  CU-106:156-157, verified); word relationals `IS LESS THAN` /
  `IS NOT EQUAL TO` (CBL-13); EVALUATE MATCHING with WHEN OTHER
  (CBL-14/15); numbered policy comments and shape banner (CBL-03);
  ACCEPT last (:247). Seven distinct REJECT reason literals for seven
  distinct policy conditions (CBL-07) — the two duplicated literals each
  cover the same source condition across the two input classes (the same
  source conjunct on its two threshold shapes), which is the per-branch
  distinctness requirement met. The thorough banner matches the long-form
  campaign convention (FC05:6-32 documents datum shapes in the banner).
  No idiomaticity findings.

### Class 4 — Honesty: PASS

Every testable claim audited:

- Hashes: artifact and source sha256 both re-verified by me (match the ask's
  pins and the header's `source-sha256`).
- All banner probe-mapping citations verified accurate against the actual
  compiler bytes: `transform.ml:2777-2783` (value-paid-to-pubkey docstring
  — it literally names the order-book reading: "Used by order-book
  validators to enforce 'owner gets at least MIN-WANT of the WANT asset'
  without requiring the matcher to know which output index pays the
  owner"); `transform.ml:2681-2691` (literal-index requirement);
  `transform.ml:2799-2804, 3417-3423` (credential-only keying, both);
  `transform_v3_helpers.ml:994-1012` (PubKeyCredential-only fold with the
  contributes-0 fallback — verifying the script-address corner's fail-open
  direction).
- The r1-falsified exactness claim is now correct per class, in both the
  banner (:124-129) and LIMITATIONS:16.
- LIMITATIONS:13's ADA-corner semantics verified against the source: the
  Value Semigroup's `<>` sums per-asset quantities, so
  `orderedValue <> lovelaceValueOf 1500000` is one summed lovelace entry
  on the `("","")` class — the record's statement is accurate, and the
  "Rendered exactly … no residual fail-open" claim is true of the r2 bytes
  (I re-derived the acceptance conditions per class: leg-1 ADA branch
  demands exactly `L >= oBuyAmount + 1500000`; non-ADA branch demands the
  two per-asset bounds; both match the source's `geq`).
- LIMITATIONS:18's precedent claim verified true: CU-106 keeps
  optional-datum children flat (`03 PAYMENT-CHANNEL USAGE DATA TAG 0
  OPTIONAL.` + flat 04 leaves, verified `.cabol:196-204`), and LOCK's only
  TAG-under-TAG nesting is SPENDING-INFO→SPENDING-REF.
- The lane's decode-width disclosure is honest and correctly scoped
  (capacity vs exact-width reading named as undecided; both directions'
  consequences labeled).
- SOURCE.md's "5/5 provenance_ok": the cabol cell's provenance re-verified
  by me this session; the other four cells are controller-assembled and
  outside this cell's review scope.
- No overstated fidelity claim, no missing limitation, no fabricated
  verification data (the parse gate is genuine and reproduces byte-for-byte
  in state; see class 6).

### Class 5 — License/provenance: PASS

Header (:1-12) carries all twelve A1 fields verbatim: unit-id, corpus-row
CC-0127, repo, pin, path, source sha256, `license: unknown` (the corpus
record verbatim — judged as disclosure only per the ask's W7 instruction;
the 2026-09-30 user promotion ruling is disclosed in SOURCE.md:6), purpose
spending, base commit `2c2700dcc4b9…`, date 2026-09-30, lane
`w7-cu-0127-cabol` (matches coverage.jsonl), `reviewer: queued` (correct
for an unaccepted artifact — CBL-30(1); the controller fills it only after
ACCEPT; the ledger, not the lane, records the r1 REVISE and this r2
review). SOURCE.md consistent with the header.

### Class 6 — Parse evidence: PASS (one record-hygiene note)

- My own run (the ask's exact command, from the repo root):
  `_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.cabol`
  → **exit 1**; first diagnostic
  `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.cabol:170:36`
  with `Error: Unknown keyword '0'` careted on
  `       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (the artifact's line
  170, verified by `sed -n '170p' | cat -A`) — the locked CBL-09/LD-C3
  form failing exactly as LOCK:10 fails for the style guide's recorded
  A6 check (LOCK → exit 1, `Unknown keyword '0'` at 10:36). This is
  evidence, not a defect.
- VERIFICATION.md (:9-14) records the command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and a first diagnostic on the same locked
  form — the state, exit, and error class all match my reproduction.
  **Record-hygiene note (non-blocking):** its diagnostic line cites
  `155:36` — the round-1 bytes' line number; the r2 revision (which added
  the ADA branch, the WS-NEED-TOTAL field, and banner text above the
  LINKAGE) shifted the locked line to 170. The controller's re-gate of the
  r2 bytes in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (CU-127
  cabol row, artifact_sha256 `2667cbc9…` — the current bytes, verified by
  me) records exactly my own run's diagnostic
  (`…CU-127-muesliswap-order-book-contracts.cabol:170:36`, parse_exit 1,
  `parse-rejected-route-prelock`). Per the ask's explicit tolerance
  instruction — "record your own diagnostic and judge the state, not the
  stale line number" — the state is correctly recorded and reproduced; the
  unit-file line number is one revision stale. (The ask's parenthetical
  description of VERIFICATION.md's record as `170:36` matches the
  controller's ledger row, not the unit file's own line; noted honestly
  rather than credited.)

---

## 3. Findings (all non-blocking; none justify REVISE)

1. **[class 6, record hygiene, non-blocking]** VERIFICATION.md:14's
   diagnostic line number is one revision stale (`155:36` = r1 bytes;
   current locked line is 170). My own run reproduces 170:36 and the
   controller's coverage.jsonl re-gate of the current sha256 records
   170:36; exit code and mechanical state match everywhere. Per the ask's
   tolerance note this does not block acceptance; the controller may
   refresh the unit file's line number at its next records pass.
2. **[class 2, judgment record, non-blocking]** The exact composition
   `IF FUNCTION EQUALS-BYTES(…) AND FUNCTION EQUALS-BYTES(…)` (with the
   AND on a continuation line, :263-266 and :310-313) has no byte-identical
   accepted precedent (my census: 0 accepted cells with that exact shape).
   Sanction is by composition: the AND continuation shape (CU-059:755-756,
   accepted), FUNCTION-as-condition (CU-106:269-271, accepted; 30 cells),
   EQUALS-BYTES (GRAMMAR:210; 30 cells), compound conditions (GRAMMAR:168).
   Every constituent is individually sanctioned and the composition is
   grammar-production-legal — the same judgment class as the r1-blessed
   datum nesting, and the lane itself disclosed the neighboring datum-shape
   precedent gap honestly (LIMITATIONS:18). Recorded for the
   post-lock route's attention.
3. **[class 3, wording nit, non-blocking]** LIMITATIONS.md:12's WS-scratch
   comparator enumeration names `WS-GETS-BUY/WS-IN-BUY/WS-MIN-ADA` but not
   the r2-added `WS-NEED-TOTAL` (nor `WS-GETS-ADA/WS-IN-ADA/WS-OWN-COUNT`)
   — the enumeration is illustrative, and the generic "beyond-ceiling
   arithmetic is out-of-spec for the surface" clause (which does cover the
   new COMPUTE's overflow class) is present in the same sentence. Substance
   correct; exhaustive enumeration not required.
4. **[unit-level, controller reconciliation item, not a cell defect]** The
   posture divergence across CU-127's five languages remains (cabol
   FullMatch subset-faithful with disclosed weaker corners; pascard/
   adabasic fail-close the whole FullMatch arm; karda/cardalog render
   cancel-only). Per the ask's W7 instructions this is reconciled at unit
   level by the controller, not scored per cell. For the record the cabol
   cell's rung choice remains defensible under CBL-28(a): both value legs
   are now rendered exactly on both price classes, the creator-payout
   economics are enforced, and the two residual weakenings (funding-source
   isolation, script-address outputs) are recorded with accurate
   directions.

---

## 4. Checks run (this session)

1. `shasum -a 256` on the artifact and the corpus source (both match the
   ask's pins; artifact sha differs from r1 as expected for a revision).
2. `_build/install/default/bin/cabol parse <artifact>` from the repo root →
   exit 1, diagnostic `…cabol:170:36`, `Error: Unknown keyword '0'` on the
   locked SCRIPT-CONTEXT line (my own run; full error output captured).
3. Full reads: `OrderValidator.hs` (183 lines), the artifact (352 lines),
   LOCK `test/family/locked_fc01/family_vesting_claim.cabol` (56 lines),
   `sections/cabal.md` (style guide, all rules CBL-01..CBL-30), the rubric,
   the r1 dossier REVIEW.md, SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   the full LD-C3 action text from `phase8-action-ledger.json` (read-only).
4. GRAMMAR reads: statement enumeration (:100-121), if-statement/
   EVALUATE/PERFORM (:123-146), condition production incl. compound AND/OR
   and FUNCTION-as-condition (:160-175), COMPUTE (:143), EQUALS-BYTES in
   the function catalogue (:210).
5. Compiler verification reads: `src/cps/transform.ml` (:2777-2815
   value-paid-to-pubkey + count docstring, :3417-3430 sum docstring,
   :2681-2691 literal-index requirement, :3608-3617 registration block) and
   `src/cps/transform_v3_helpers.ml` (:582-610 asset lookup, :994-1012
   PubKeyCredential-only fold).
6. Coverage/ledger cross-tabs (read-only): coverage.jsonl rows for CU-106
   (accepted-pending-route, W2 r1), CU-116 (accepted-pending-route, W3
   r1), CU-127 cabol (revise-needed, r1 REVISE — with the controller's r2
   re-gate row: current sha256 + 170:36 diagnostic, parse_exit 1, state
   parse-rejected-route-prelock) and CU-127 pascard (accepted W7 r1,
   same-round precedent context). Form-attestation census across 739
   accepted cells (all languages): EQUALS-BYTES 30 accepted cabol cells,
   COMPUTE 48, ELSE 98, nested IF-in-IF-arm 25, value-paid-to-pubkey 18,
   sum-input-value-at-script 39, count-tx-inputs-at-script 41, EVALUATE
   MATCHING REDEEMER 92, IS OMITTED 28, VALUE SPACES 81, VALUE x"" 39,
   same-line IF..AND 1 (CU-017), continuation IF..AND 1 (CU-059).
7. Precedent byte-reads: CU-106 `.cabol:145-165, :195-215, :265-275`
   (WS-OWN-HASH spelling, ADA operands, flat-optional-datum shape,
   EQUALS-BYTES); CU-116 `.cabol:205-218` (COMPUTE pattern);
   CU-059 `.cabol:751-759, :1141-1146, :1339-1344` (continuation-AND);
   CU-017 `.cabol:176-182` (same-line AND).
8. Mechanical layout check (python): no tabs; column-7 `*` comments;
   division/section headers at Area A col 8; `01` entries at col 8;
   level entries at col 11+ (LOCK-parallel).
9. Stale/current diagnostic grep across the unit and campaign dirs
   (`170:36` vs `155:36`) + unit directory mtime survey (artifact 18:07,
   LIMITATIONS.md 18:14, SOURCE.md/VERIFICATION.md 15:00 — consistent with
   an r2 records refresh that missed VERIFICATION.md's diagnostic line).
10. Banner line-citation spot-check: every OrderValidator.hs line range the
    banner cites (48-53, 64, 67, 69, 72-74, 85-98, 87-91, 89-91, 100-102,
    104-106, 113-118, 120-129, 124-129, 131-136, 138-139, 141-146, 144,
    145-146, 148-149, 151-156, 181-182) checked against my own full read —
    all accurate.

## What I did NOT check

- The other four language cells of CU-127 (separate reviews; their
  VERIFICATION.md entries and provenance re-verifications taken as
  controller-recorded, not reproduced).
- Route acceptance of the locked forms (impossible at the base commit by
  design — the route is pre-lock; that is the A6 posture itself).
- The pending route's decode-width semantics for `PIC X(n) USAGE
  BYTE-STRING` (capacity vs exact) — LIMITATIONS:13 correctly records this
  as disclosed-undecided; resolving it needs the post-lock route. The
  artifact's record is correct either way.
- The PHASE8 HTML was not re-read in full this session (the style guide
  quotes it with pinned sha256 values re-verified 2026-09-22, and my
  legality judgments rest on LOCK/LD-C3/GRAMMAR/style guide/census, all of
  which I did read); likewise the FC00-FC07 refs were grepped for form
  attestations, not re-parsed (their route acceptance is
  controller-recorded; A3 is judged by sanction here).
- Whether the corpus catalogue's CC-0127 license field is empty beyond the
  ask's own statement (the ask pins "license unknown"; the header records
  it verbatim — judged as disclosure only, per the 2026-09-30 user ruling).
- No builds were run (per the ask; none were needed — the gate binary
  existed and answered).

## Verdict rationale

All four round-1 corrections verified applied exactly (F1 via the preferred
option (i) plus the option (ii) record-keeping; F2/F3a/F3b exactly; F4
remains a unit-level reconciliation item, not a cell defect). Re-scored
afresh under all six rubric classes with fresh eyes: classes 1-6 all pass;
the revision introduced no new defects — the four new forms it added
(EQUALS-BYTES branch, COMPUTE, compound AND, nested IF) are each
independently sanctioned by GRAMMAR/LOCK/LD-C3 and attested in accepted
cells (evidence in class 2 above), and the new ADA-branch arithmetic is
exact against the source on both value legs (re-derived per class, evidence
in class 1). The one record-hygiene item (VERIFICATION.md's stale
diagnostic line number) is explicitly designated tolerable by the ask's own
instruction and the mechanical state itself is correctly recorded and
reproduced. No class-4 (honesty) finding of any kind; no fabricated
evidence. ACCEPT, a6_confirmed true → the controller records the artifact
`accepted-pending-route` and fills the reviewer token (CBL-30(1)). Round 2
of ≤2 — FINAL.

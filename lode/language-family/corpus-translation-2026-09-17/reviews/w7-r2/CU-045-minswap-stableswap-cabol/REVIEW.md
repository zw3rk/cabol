# W7 round 2 FINAL senior review — CU-045-minswap-stableswap x cabol

- **Verdict: ACCEPT** (recorded accepted-pending-route: a6_confirmed true and the route rejects —
  per plan A6 / rubric §5 this is the FINAL recording at this round)
- **a6_confirmed: true** — every locked-surface form the artifact uses is authority-sanctioned
  (LOCK byte-shape, Phase 8 LD-C3, CU-010/CU-013/CU-084/CU-089/CU-230 precedents, base-pin CALL
  table) AND the parse failure is reproduced and logged (by this review and in VERIFICATION.md).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); review date 2026-09-30 recorded per the ask; session date 2026-10-02.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Review round: W7 r2
  (campaign plan T-21/L-5 — second and final revise round; this ACCEPT is terminal).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.cabol`
  (535 lines; sha256 `155f45e61f55f034fbcfc7554d6503449de280a687bc02c6c7d19f61337edcbc`,
  verified this review — matches the ask's pin; differs from r1's `9635eabd…` because the
  revision landed).
- **Corpus source of record:** `repositories/minswap/minswap-stableswap/0f093d57f158/validators/pool_validator.ak`
  (read in full this review, 1199 lines; sha256
  `3ca2f971829a569cf4a938fb8ea999433083ba910cbfd957d1c1979a127715dc`, verified — matches the
  ask's expected hash).

## 1. Round-1 corrections — verification on the current bytes

`git diff 0851e64b7..HEAD -- <artifact> <LIMITATIONS.md>` (read-only) shows the revision touched
EXACTLY the three r1 corrections, all comment/banner text — the procedure division, LINKAGE and
DATA divisions are byte-identical to the r1-gated bytes.

- **F-1 (UpdateAmp pool-value-unchanged leg 424–441): applied-exactly.** Banner bullet added at
  artifact:183–187 verbatim per the correction ("UpdateAmp pool-value-unchanged leg
  (pool_validator.ak:424-441, expect at :441): per-asset value algebra over the PoolParams asset
  list; no probe; not restated (fail-open on that leg)") and the LIMITATIONS.md cabol entry added
  at :18 with the same content. Source verified: `value_balances_in`/`value_balances_out` at
  pool_validator.ak:424–439, `expect value_balances_in == value_balances_out` at :441 under the
  comment "Pool Value must be unchanged in this redeemer" (:440). Diff-confirmed (+5 comment
  lines, nothing else).
- **F-2 (redeemers-dict == 1 leg, both instances): applied-exactly.** "(310)" → "(310, 412)" in
  the banner bullet (artifact:157–158) and in LIMITATIONS.md:13. Source verified: the leg is at
  :310 (WAF) and :412 (UpdateAmp). Residual cosmetic note, not a failure to apply: the
  LIMITATIONS entry keeps its historical "WAF" prefix and the banner bullet sits under the
  "WithdrawAdminFee legs:" heading, so the 412 instance is named under a WAF label — the
  correction's text asked only for the "(310, 412)" extension, which is what landed.
- **F-3 (expressibility-basis citations labelled "at the base pin"): applied-exactly.** Banner
  dispatch-table numbers now 3568/3569/3571-3572/3573/3574/3575/3582/3583-3584 (artifact:119–124),
  `value-of-input-asset … transform.ml:2639-2669` (artifact:167–168), and LIMITATIONS.md:27
  "all 10 CALL names in transform.ml:3568-3584". I re-verified all of these against
  `git show 2c2700dcc4b…:src/cps/transform.ml` myself: the ten probe table entries sit at exactly
  3568–3584 (grep output reproduced in §3 check 3); `value_of_input_asset` spans base lines
  2639/2640–2670 with the "value-of-input-asset N must be an integer literal" error at 2646–2649
  — the cited 2639–2669 is the r1 correction's own range and fully covers the literal-index
  error; the one-line tail (2670, the closing error string) is immaterial. Substance was already
  true at the base pin; the anchors are now correct.

## 2. Six-class scoring (fresh eyes — the r1 verdict carries nothing)

### Class 1 — Fidelity (blocking): CLEAN

Purpose preserved and never swapped: single-purpose source (`expect Spend(pool_ref)`,
pool_validator.ak:27) → header `purpose: spending` (artifact:8) + `SPENDING-INFO USAGE DATA TAG 1`
(artifact:328, the one purpose declaration per CBL-04/LD-C3).

Wire encodings verified against `lib/stableswap/types.ak` at the pinned commit (sed 20–70):
PoolDatum at types.ak:45–50 declares fields in order balances/total_liquidity/amp/order_hash →
the continuation probes read field 1 → WS-OUT-LIQUIDITY, 2 → WS-OUT-AMP, 3 → WS-OUT-ORDER-HASH
(artifact:375–380) — indexes correct; PoolRedeemer at types.ak:52–56 → EVALUATE MATCHING WHEN
CONSTR 0/1/2 with arm payloads in declared order (artifact:403–412); PoolParams 58–69 and
OrderStep 23–29 as the banner cites them.

Rendered legs, all traced this review:
- Datum required at the typed boundary (source 20–24) → artifact:350–352; witness-datum corner
  recorded weaker (banner 188–192).
- Output census ==1 (95–102, 275–276, 374–382) → artifact:365–369; the ApplyPool/WAF
  full-address vs payment-credential stake corner recorded fail-open, UpdateAmp exact
  (banner 199–209).
- Input census ==1 (107–116, payment-credential shaped in the source) → artifact:360–364, exact
  for ApplyPool (see observation O-2 below for the WAF/UpdateAmp hoist).
- NFT 1→1 on both sides (142–143, 312–313, 414–415) → artifact:387–398 under the census pinning.
- ApplyPool: amp/order_hash immutability (148–149) → artifact:432–439; finite-validity decode
  (1163–1167, `expect Finite` ×2) → tx-valid-from/to calls (artifact:425–426) whose
  runtime-error-on-infinite-bound semantics are documented at base-pin transform.ml:2690–2694
  ("Errors at runtime if the bound is NegInf / PosInf") and in accepted CU-089:57–66,147; LP
  mint == liquidity delta (240–255) → artifact:448–454 with the from_minted_value positive-part
  corner recorded boundary-owned (banner 214–218).
- WithdrawAdminFee: scalar datum immutability (317) → artifact:463–474 field-wise with the
  balances component dropped-and-disclosed in-procedure ("the balances list equality is the
  recorded gap (banner)") and unit-wide in LIMITATIONS.md:20 ("re-assert only the 3 scalar
  fields, not the output balances list"); admin token (341–348) → artifact:480–485 with the
  index-exactness corner recorded (banner 165–173); mint-zero (350) → artifact:490–494
  LP-entry-only corner recorded (banner 174–177).
- UpdateAmp: liquidity/order_hash immutability (420–422) → artifact:506–514 (balances gap
  recorded, banner 178–182; amp unconstrained per source TODO 419); pool-value-unchanged
  (424–441) → NOW recorded (F-1); admin token (442–448) → artifact:519–524; mint-zero (450) →
  artifact:529–533.
- Gapped legs all recorded where gaps live: stableswap core (get_d/get_y/get_y_d 255-round
  Newton loops — verified pool_utils.ak:29/61/108 with the `255` converging calls at :36/:93/:127
  — and the whole apply_orders walk 454–616), license gate (151–165, 1191–1198;
  bytearray_to_int at utils.ak:36 verified), batching bookkeeping (31, 180–209),
  check_pool_value (1171–1189; 315, 417), redeemers-dict (310, 412), per-asset balance algebra
  and admin-fee exactness (319, 321–340), datum-resolution corners (118–122, 280–284, 386–390 —
  must_find_script_datum at utils.ak:382 verified), arithmetic width S9(18) (banner 210–213).

No leg inverted; no policy literal fabricated; the three placeholders (WS-POOL-HASH and the
asset identities) are disclosed VALUE SPACES with the fail-closed-total consequence recorded
(banner 98–115, LIMITATIONS.md:24–25) — CBL-30(3) spelling per accepted CU-084:50.

Two non-blocking observations, recorded for the controller (neither silent, neither blocking):

- **O-1:** the user_inputs order_hash script-credential filter (source 166–178) is not
  line-cited in the batching-bookkeeping gap bullet (banner 148–153 cites 31, 180–189, 190–197,
  199–209). It is subsumed twice over: the bullet's class reason ("no list algebra here; not
  restated") applies verbatim to a `list.filter` walk, and the filter feeds only
  sorted_users_inputs/apply_orders, which the order-math gap bullet (banner 131–140) records as
  wholesale fail-open. Adequate recording in substance; a "(166–178)" would be polish.
- **O-2:** the hoisted input census ==1 is, for the WAF/UpdateAmp arms, marginally STRONGER
  than the source mechanism on one corner: `dict.size(redeemers) == 1` (source :310/:412,
  redeemers keyed by script hash) does not bound the count of inputs at the SAME script, so a
  consolidation tx spending two pool UTxOs with one pool output passes the source and fails the
  artifact. r1's rationale ("implied by the source's own dict.size==1 + this spend") is not a
  strict implication. I do not score this blocking because (a) the source's own comment at :309
  and :411 documents the intent as "Having only one Pool Input in the transaction", which is
  exactly what the census renders; (b) the direction is conservative (rejects more, never
  authorizes an unverified transition — the opposite of a silent simplification); (c) the banner's
  WAF bullet discloses the census↔dict-size relationship ("the input census covers this script
  only", artifact:158–159) though not this specific corner; (d) the net-relation claim
  ("neither uniformly weaker nor stronger", artifact:220–237) remains true. Controller may wish
  to add a one-line corner note at integration; it does not bar acceptance.

### Class 2 — Surface legality (blocking): CLEAN

- LINKAGE byte-shaped like LOCK (test/family/locked_fc01/family_vesting_claim.cabol, read in
  full; sha256 `e04afa5e…` verified, matches the style-guide pin): `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0` / `02 TX-INFO USAGE DATA TAG 0` with all 16 TxInfo positional slots in LOCK's order
  (FILLERs with `*>` comments; `03 TIME-RANGE USAGE POSIX-TIME` at LOCK's slot 8, artifact:309
  vs LOCK:19); `02 REDEEMER USAGE DATA`; `02 SPENDING-INFO USAGE DATA TAG 1` → `03 SPENDING-REF
  USAGE DATA TAG 0` → `04 TX-ID PIC X(32) USAGE BYTE-STRING` / `04 TX-INDEX USAGE INTEGER`;
  `03 … DATUM USAGE DATA TAG 0 OPTIONAL` with typed children (LOCK:33–43 shape) — LD-C3's "one
  inline, tagged LINKAGE record with ordered positional fields" (Phase 8 authority — LD-C3
  present, grep-confirmed).
- `04 BALANCES USAGE INTEGER OCCURS DYNAMIC` (artifact:338) — typed OCCURS DYNAMIC; attested by
  accepted CU-230 (grep: CU-230 uses `USAGE INTEGER OCCURS DYNAMIC`) and LOCK's own typed
  `OCCURS DYNAMIC` form (LOCK:20–22); `USAGE INTEGER` as a tagged child attested in LOCK itself
  (LOCK:37).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER REJECT … END-EVALUATE` (artifact:403–412)
  — byte-shaped like accepted CU-010's dispatch (CU-010:312–318 read this review), including the
  opaque `USAGE DATA` bind target (CU-010 `05 SW-T0-IN USAGE DATA.` ≡ artifact `05 AP-INDEXES
  USAGE DATA.`); CBL-15.
- `IF SPENDING-DATUM IS OMITTED` positive form (artifact:350) — CU-010:280 attests the positive
  form; `IF NOT FUNCTION EQUALS-BYTES(a, b)` (artifact:435–437, 470–472, 510–512) — identical
  arg shape to accepted CU-013:236–248.
- `CALL "<probe>" USING … RETURNING …` with all ten names (count-tx-inputs/-outputs-at-script,
  sum-input/-output-value-at-script, value-of-mint-asset, value-spent-of-asset, tx-valid-from,
  tx-valid-to, read-output-datum-field-int/-bytes) — every name present in the base-pin dispatch
  table at transform.ml:3568–3584 (verified by grep this review); integer-literal field indexes
  1/2/3 for read-output-datum-field-* per the base-pin literal-index law (2646–2649).
- `PIC S9(18) USAGE COMP-5` (CBL-22), `PIC X(28)`/`X(32)` byte widths, WS- prefixes (CBL-21),
  four divisions in order closed by `END CONTRACT` (CBL-01), COMPILER-TARGET V3 (CBL-05),
  VALUE SPACES disclosed placeholders (CBL-30(3), CU-084:50).
- No SCRIPT-PURPOSE anywhere (grep count 0 — CBL-04 locked-surface rule); no COPY/import/embedded
  UPLC (the single "UPLC" grep hit is the sanctioned `COMPILER-TARGET. CARDANO-UPLC-V3.`
  artifact:241); single self-contained file (CBL-24/A7).
- Header lane `w7-cu-0045-cabol` follows the uniform accepted convention (w1-cu-0089,
  w4-cu-0110, w5-cu-0230, pilot-cu-0084 surveyed this review).
- Route behavior NOT held against the artifact (A6): the reproduced rejection at 300:36 is the
  `USAGE DATA TAG 0` form byte-identical to LOCK:10 — pre-lock route evidence, not a defect.

### Class 3 — Idiomaticity (quality): CLEAN

Reads like the canonical long form: FC05-style wire-shape banner with the full A1 block; numbered
policy-step comments per paragraph (FC04 pattern; artifact:346–349, 353–358, 370–373, 381–385,
399–401, 417–430, 440–446, 457–461, 475–478, 486–488, 497–504, 515–517, 526–527); verb-shaped
named paragraphs (VALIDATE-POOL, HANDLE-APPLY-POOL, HANDLE-WITHDRAW-FEE, HANDLE-UPDATE-AMP);
column ladder exact (Area A col 8 on all divisions/sections/paragraphs, Area B sentences, col-7
`*` comments — CBL-02/CBL-23); one `ACCEPT.` as the last statement after the dispatch (CBL-07).
Non-blocking notes only (no rewrite demanded): REJECT-literal reuse across arms
("POOL DATUM MUST BE UNCHANGED" ×3 within the WAF field-wise legs, "ORDER HASH CHANGED" ×2,
"ADMIN TOKEN NOT SPENT" ×2) is accurate per branch — the source repeats the same checks at
148–149/317/420–422 and 341–348/442–448 — and the reuse is self-disclosed (LIMITATIONS.md:27);
WS-RANGE-FROM/TO assigned-then-unread is the CU-089-documented finite-bound guard idiom,
explained in the banner (artifact:89–92) and at the call site (artifact:418–423).

### Class 4 — Honesty (blocking): CLEAN — no REJECT-level finding

Every controller-assembled claim I could test verifies on the current bytes:
- 14 distinct REJECT literals — I count 18 REJECTs / 14 distinct (uniq -c reproduced).
- IF 17 / END-IF 17; EVALUATE 1 / END-EVALUATE 1 — verified.
- Zero tabs — verified (BSD-safe grep, count 0).
- All 10 CALL names shipped at the base pin — verified at transform.ml:3568–3584.
- Both >72-col lines are lines 6 (87 cols, the source-sha256 line) and 12 (76 cols, the reviewer
  line), shape-identical to accepted CU-110's own lines 6/12 (awk on both files).
- Column ladder matches LOCK — verified.
- types.ak / pool_utils.ak / utils.ak read from the pinned checkout: all line cites verified
  (types.ak 23–29/45–50/52–56/58–69; pool_utils 29/61/108 + 255 at 36/93/127; utils.ak 36/382).
- sha256 of pool_validator.ak — verified by me, matches.
- The banner's style-provenance citation "(the CU-040 round-1 F-1 idiom)" checks out:
  w1-r1/CU-040-…-cabol/REVIEW.md F-1 is exactly the "shipped V3 probe CALL catalogue expresses
  nearly the whole policy" finding that established the expressibility-basis idiom.
- Post-revision, the F-3 citations are true anchors (§1) — the r1 wrong-pin-label defect is gone.
- SOURCE.md's "each lane re-verified independently (5/5 provenance_ok)" is outside my reach (no
  lane records available to me); I verified both hashes independently instead. Not credited as
  proof; not a defect.

### Class 5 — License/provenance (blocking): CLEAN

Header (artifact:1–12) carries every A1 field in the accepted token order — unit-id, corpus-row,
source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date,
lane, reviewer — byte-order-identical to accepted CU-110:1–12. License `GPL-3.0-only` recorded
verbatim per the corpus row and the 2026-09-30 user ruling; the W7 promotion is disclosed
(SOURCE.md:6 "License situation: GPLv3 — user license exception 2026-09-30"; SOURCE.md:15–16;
LIMITATIONS.md:27) — per the ask's judge-the-disclosure rule for W7 promotion rows, the
disclosure is present and accurate. A8 satisfied (GPL source with a recorded user decision).
`reviewer: queued (…)` is the correct queued-plus-prose spelling for an unaccepted artifact at
this round; the ledger records this review. Both sha256 pins verified by me. The unit's sibling
lanes additionally record the pinned tree's own license-fact conflict (LICENSE.md GPL-3 vs
aiken.toml:3 Apache-2.0) — recorded as found, controller-owned; no misstatement in this cell.

### Class 6 — Parse evidence (blocking): CLEAN

VERIFICATION.md (cabol section) records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic. I reproduced the gate independently
(`_build/install/default/bin/cabol parse <artifact>` from the repo root): **exit 1**, first
diagnostic `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.cabol:300:36`
(underlying `Error: Unknown keyword '0'` on the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line) —
the identical diagnostic form the ask states, on the identical sanctioned form as LOCK:10.
VERIFICATION.md's recorded `295:36` is the pre-revision line position (the F-1 bullet added five
banner lines, moving SCRIPT-CONTEXT from 295 to 300); the ask explicitly rules this expected for
comment-only revisions — the mechanical state (exit 1, parse-rejected-route-prelock) matches
exactly, so this is not a finding.

## 3. Checks run (all this review, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `155f45e6…edcbc` (matches the ask's pin) and on
   `pool_validator.ak` → `3ca2f971…15dc` (matches the ask's expected hash); also on the LOCK
   exemplar → `e04afa5e…79e3c` (matches the style-guide pin).
2. `_build/install/default/bin/cabol parse <artifact>` → exit 1; first diagnostic at 300:36
   (`Unknown keyword '0'` on the `USAGE DATA TAG 0` line) — reproduced, logged above.
3. `git show 2c2700dcc4b…:src/cps/transform.ml` (read-only) → ten probe dispatch entries at
   3568–3584 (value-of-mint-asset 3568, value-spent-of-asset 3569, tx-valid-from 3571,
   tx-valid-to 3572, count-tx-inputs-at-script 3573, sum-input-value-at-script 3574,
   count-tx-outputs-at-script 3575, sum-output-value-at-script 3582,
   read-output-datum-field-int 3583, read-output-datum-field-bytes 3584);
   `value_of_input_asset` at 2639/2640–2670 with the integer-literal error at 2646–2649;
   tx-valid-from/to doc "Errors at runtime if the bound is NegInf / PosInf" at 2690–2694.
4. `git diff 0851e64b7..HEAD -- <artifact> <LIMITATIONS.md>` → exactly the three r1 corrections,
   comment/banner text only; `git log --oneline -- <artifact>` → authored 0851e64b7, revised
   0a6db8879; working tree clean for the unit directory.
5. Structural counts on the artifact: IF 17 / END-IF 17; EVALUATE 1 / END-EVALUATE 1; 18 REJECTs
   / 14 distinct literals (uniq -c); 10 distinct CALL names; 0 tab characters; 356 column-7 `*`
   comment lines (= r1's 351 + the 5 revision lines); Area-A column ladder on all 14
   division/section/paragraph lines; exactly two >72-col lines (6: 87 cols, 12: 76 cols),
   shape-matched against accepted CU-110's lines 6/12.
6. Pinned-checkout reads: `lib/stableswap/types.ak` sed 20–70 (PoolDatum 45–50, PoolRedeemer
   52–56, PoolParams 58–69, OrderStep 23–29); `lib/stableswap/pool_utils.ak` greps (get_d 29,
   get_y 61, get_y_d 108; `255` converging calls at 36/93/127); `lib/stableswap/utils.ak` greps
   (bytearray_to_int 36, must_find_script_datum 382); pool_validator.ak read in full (1199 lines).
7. Precedent reads/greps: LOCK in full; CU-010 dispatch 199–208/310–318 + `IS OMITTED` :280;
   CU-013 EQUALS-BYTES :236–248; CU-230 `USAGE INTEGER OCCURS DYNAMIC`; CU-084 VALUE SPACES :46–50;
   CU-089 tx-valid-from/to idiom :57–66/:147; CU-110 header 1–14 + long-line shapes; lane-id
   survey (w1/w4/w5/pilot + w7 rows); CU-040 w1-r1 REVIEW.md F-1.
8. Authorities read: REVIEW-RUBRIC.md in full; sections/cabol.md in full; Phase 8
   PHASE8-DESIGN-ACTIONS.html LD-C3 presence grep-confirmed.

## 4. What I did NOT check

- No dune/make builds (forbidden by the ask); the parse gate used the prebuilt
  `_build/install/default/bin/cabol` snapshot as directed.
- Runtime behavior of tx-valid-from/to on infinite bounds verified only via the base-pin
  implementation doc and the accepted CU-089 precedent — I did not execute compiled output.
- SOURCE.md's "5/5 provenance_ok" — no lane records are available to me; both hashes verified
  independently instead.
- The four sibling artifacts (pascard/adabasic/karda/cardalog) and their sections — out of scope
  for this per-cell review. Unit-level posture divergence (this cabol cell expressible-subset
  "neither uniformly weaker nor stronger" vs the siblings' reject-all/strictly-stronger
  postures) is a controller reconciliation item per the W7 instruction, not a per-cell defect —
  each posture is individually disclosed.
- aiken/std `from_minted_value` positive-part semantics — the std library is not vendored in the
  pinned checkout; the artifact records it boundary-owned, credited as honest disclosure, not as
  verified fact.
- The CBL-30(3) claim that the compiler rejects a VALUE literal narrower than the PIC width —
  would require a compile run; it is campaign-documented (CU-084 r2-verified) and the artifact's
  VALUE SPACES spelling follows the accepted CU-084 precedent regardless.
- No execution of any corpus code; corpus root treated read-only throughout.

## 5. Disposition

**ACCEPT — FINAL at round 2.** All three r1 corrections landed exactly (diff-verified,
comment-only); scored afresh under all six classes the artifact is faithful on every rendered
leg with every gapped leg recorded, fully sanctioned on the locked surface, idiomatic, honest,
provenance-complete, and its parse rejection is the expected pre-lock evidence (a6_confirmed
true → recorded accepted-pending-route). The two observations O-1/O-2 are non-blocking and
recorded above for the controller's integration pass; neither hides a policy change nor bars
acceptance.

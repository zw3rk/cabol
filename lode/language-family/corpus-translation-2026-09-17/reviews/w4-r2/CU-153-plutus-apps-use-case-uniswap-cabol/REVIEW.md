# REVIEW — CU-153-plutus-apps-use-case-uniswap × cabol (W4 round 2, FINAL)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed is true and the pre-lock
  route rejects — per the ask's verdict law this is the recorded-accept form at this
  round). Round-1 F-1 is repaired exactly and I verified the repair's semantics at
  the base pin; all six rubric classes pass; the revision introduced no new blocking
  defect. Two non-blocking notes are recorded below for the controller (N-1′, N-2
  carried).
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (class 2 below), and the pre-lock parse failure is reproduced
  by me and logged in VERIFICATION.md (class 6).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md). Date
  2026-09-28; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4
  review round 2 (campaign plan T-21/L-5 — second and final revise round).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.cabol`
  (sha256 `22f569d8bbee50dad5713137f1a3eb77832bfb61157f5bec89fcab57dae79ac2` —
  verified by me with `shasum -a 256`, matches the ask and the coverage row).
- **Corpus source of record:** `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Uniswap/OnChain.hs`
  (sha256 `4a4094f84f27b44395e676acb385c078f92c37312d79d3721229e04be26df6b2` —
  verified by me, matches the pin; read in full, 319 lines). I also read the two
  imported siblings in full at the same pin — `Uniswap/Pool.hs` (all five helpers,
  109 lines) and `Uniswap/Types.hs` (all datum/redeemer/coin types, 144 lines) —
  because the policy math and wire shapes live there.

## Round-1 corrections — verification on the current bytes

R1 dossier: `reviews/w4-r1/CU-153-plutus-apps-use-case-uniswap-cabol/REVIEW.md`
(verdict REVISE; one blocking finding F-1 with four exact corrections; two
non-blocking notes N-1/N-2). The artifact hash changed
`5020eed4…` → `22f569d8…`, i.e. a revision happened. Applied status:

1. **F-1 correction 1 (bind the Amount as Data): applied-exactly.** `:324-327`
   `01 WS-BIND-POOL.` now carries `05 WS-POOL-AMOUNT-DATA USAGE DATA.` alongside the
   retained `05 WS-POOL-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.`, and the dispatch
   bind is `WHEN CONSTR 1 (WS-POOL-LP, WS-POOL-AMOUNT-DATA)` (`:389`). I verified the
   pin semantics this relies on: `git show 2c2700dcc…:src/cps/transform.ml`
   `unwrap_for_bind` — a bind with no PIC and not MAP-OF takes the raw-Data path
   (`Utils.mark_data_bound; None`), so the wrapper arrives whole (the r1 defect —
   `PUnIData` on a PIC-9 bind — is gone).
2. **F-1 correction 2 (derive the integer as the first statement of every Pool
   arm): applied-exactly.** `CALL "data-constr-field-int" USING WS-POOL-AMOUNT-DATA 0
   RETURNING WS-POOL-AMOUNT` opens VALIDATE-CLOSE-POOL (`:540-541`), VALIDATE-SWAP
   (`:559-560`), VALIDATE-REMOVE (`:631-632`) and VALIDATE-ADD (`:705-706`). The
   helper at the pin (`transform.ml` `data_constr_field_walker`, `PUnConstrData` →
   field list → `PHeadList` ×index → `PUnIData`) decodes `Constr 0 [I n]` → n with
   0-based indexing — exactly the wrapper shape `Types.hs:76-81` gives `Amount`.
3. **F-1 correction 3 (the three continuing-output reads as Data + unwrap):
   applied-exactly in substance.** `:607-610` (swap), `:651-654` (remove),
   `:733-736` (add) now read `read-output-datum-field-data … 1 RETURNING
   WS-OUT-AMT-DATA` then `data-constr-field-int … 0 RETURNING WS-OUT-AMT`. Pin check:
   `read_output_datum_field_data` carries `unwrap_op:None` (raw field Data), so the
   two-step decode is sound. No `read-output-datum-field-int` remains (grep: zero
   hits). Naming deviation, immaterial: the r1 correction text itself alternated
   between `WS-OUT-AMT-DATA`/`WS-OUT-AMOUNT-DATA`; the artifact uses
   `WS-OUT-AMT-DATA` consistently (declared `:272`).
4. **F-1 correction 4 (banner + LIMITATIONS re-derivation): applied-exactly.**
   Banner `:37-43` states the wrapper (`Constr 0 [Integer]`, Types.hs 76-81, "NOT a
   bare integer") and the decode recipe for both bind and output reads; `:182-197`
   re-derives the net-acceptance relation "on the corrected Amount-wrapper decode".
   LIMITATIONS `:23` is a new entry that honestly discloses the r1 defect and the
   false r1 record; `:24` carries the re-derived relation; `:26` resolves the r1
   lane-uncertainties (AssetClass depth confirmed, Amount wrapper corrected).
5. **N-1 (banner citation provenance): applied.** `:71-78` adds a citation-provenance
   paragraph and every W4-sibling citation is tagged W4-queued in place. See N-1′
   below for a staleness nit carried with this note.
6. **N-2 (token-name `PIC X(32)`): unchanged and still disclosed**
   (LIMITATIONS `:22`), acceptable per r1 — X(32) is Plutus TokenName's exact byte
   width, fail-closed corner recorded.

## Six rubric classes (scored afresh)

### 1. Fidelity (blocking) — PASS

Audited against OnChain.hs (read in full) plus Pool.hs/Types.hs (read in full at the
same pin). Verified faithful on the current bytes:

- **Dispatch** (`OnChain.hs:297-303` ↔ `:375-412`): datum Factory=0/Pool=1 and
  redeemer Create=0/Close=1/Swap=2/Remove=3/Add=4 match `Types.hs:126-142` exactly;
  both `WHEN OTHER` fall-throughs and the `IS NOT OMITTED` guard model the source's
  `= False` (`:303`) and the V3 `Maybe Datum` boundary; `ACCEPT` only after an arm
  completes (`:409`).
- **checkSwap** (`Pool.hs:64-90` ↔ `CHECK-SWAP-MATH :813-856`): literals exact
  (feeNum 3 `:221`, feeDen 1000 `:222`, feeDen² 1000000 `:223`); all four positivity
  guards (`Pool.hs:69-72`) present `:823-834`; `inA = max 0 (newA − oldA)` spelled as
  IF/ELSE twice `:835-844`; the invariant `((newA·1000 − inA·3)·(newB·1000 − inB·3))
  ≥ 1000·1000·oldA·oldB` term-for-term `:845-855`, reject-on-`<` `:854-855`.
- **calculateRemoval** (`Pool.hs:50-62`, `g x = x − divide (x·diff) liquidity` ↔
  `CHECK-REMOVAL-MATH :858-886`): `diff = liquidity − outAmt` (`:869-870`, source
  `OnChain.hs:226`) and both legs `:871-878`; `QUOTIENT-INTEGER` equals the source's
  Euclidean divide on this leg's guarded domain — the guards are established before
  the math (`:655-661` gives `0 < WS-OUT-AMT < WS-POOL-AMOUNT`, so dividend ≥ 0,
  divisor > 0); LIMITATIONS `:18` discloses the substitution and `:26` candidly marks
  it "asserted from the operand guards, not tested".
- **Unity/burn/mint probes**: `== 1` on in/out pool-state and Uniswap coins, the
  create `== 1` mint, the close-factory `== −1` burn (`:517`), the `> 0` reserve and
  removal legs — all match `OnChain.hs:48-49, 105, 111-116, 142-143, 191-198, 237-242`
  via `sum-{input,output}-value-at-script`, `value-spent-of-asset`,
  `value-of-mint-asset` (all in the pin dispatch table, `transform.ml:3568-3582`).
- **noUniswapMinting** (`OnChain.hs:78-84` ↔ `CHECK-NO-POOL-SYMBOL-MINT :797-811`):
  top-level policy-key census over the typed mint view, reject on hit — exact.
- **Coin/AssetClass/Amount destructure depth**: `LiquidityPool = Constr 0 [CoinA,
  CoinB]` (`:771-774`), `Coin = Constr 0 [AssetClass]` and `AssetClass = Constr 0
  [cs, tn]` (`:784-795`), `Amount = Constr 0 [Integer]` (the corrected decode) —
  all three consistent with `Types.hs:68-81, 112-118` derivation families.
- **close-pool at the source's own weakness** (`OnChain.hs:174-185` ↔ `:529-546`):
  the whole translation is `value-spent-of-asset usCoin == 1`, exactly
  `isUnity (valueSpent info) (usCoin us)` — not strengthened (A2), recorded
  (LIMITATIONS `:21`). The leading unwrap (`:540-541`) adds no constraint beyond the
  source's own ledger-level datum decode.
- **Dual purpose**: `validateLiquidityMinting` (`OnChain.hs:305-318`) honestly
  recorded as the LD-C3 one-ScriptInfo-tag boundary gap (banner `:45-56`;
  LIMITATIONS `:9`), CU-012 precedent. Purpose never swapped: header
  `purpose: spending+minting` with the minting half recorded as a gap.
- **Recorded strengthenings/deviations** (census pins create 1/2, swap/add 1/1,
  remove in 1 with out 1 exact per `OnChain.hs:207-209`; inline-only datum
  restatement vs the source's hash matching `:58-64, 216-221, 258-264`; S9(18)
  width; `VALUE SPACES` placeholder fail-closed posture) all match what the code
  does — I checked each against the artifact body and the source.
- **Net-acceptance record now true on the corrected decode** (LIMITATIONS `:24`,
  banner `:182-197`): I re-derived it independently — swap accepts exactly the
  source's well-formed Pool swaps modulo the census pinnings (stronger) and the
  hash-witnessed-continuation corner (weaker); close-pool decision-identical;
  create/close-factory/remove/add terminal-reject (accept nothing, strictly
  stronger); minting invocations reject at the TAG 1 boundary; placeholders
  unresolved ⇒ total-reject. The r1-false sentences are gone and the re-derivation
  is correct.

**Non-blocking fidelity note (N-3, recorded for the controller, no rewrite
demanded):** `Eq LiquidityPool` (`Types.hs:120-124`) is orientation-insensitive
(`(A,B) == (B,A)` holds), while the artifact's LP equality is `data-equals`
(structural). This matters only on remove cond-4 (`fst lpLiquidity == lp`,
`OnChain.hs:194`) and add cond-2 (`lp == fst outDatum`, `:238`), both rendered with
`data-equals` (`:646-649`, `:727-731`) — and both sit inside arms that terminate in
unconditional `REJECT` (`:689`, `:760-761`), so no acceptance outcome can differ
(the difference is which diagnostic fires, covered by the disclosed
rejection-precedence note, LIMITATIONS `:19`). On swap — the accepting arm — the
source's equality is a datum-HASH match (`:61`), i.e. structural, where
`data-equals` is the correct translation. The unit's cardalog section records this
Eq nuance (`LIMITATIONS.md:84`); the cabol section does not, but no cabol acceptance
claim depends on it.

### 2. Surface legality (blocking) — PASS

- Locked tagged LINKAGE mirror of LOCK (`test/family/locked_fc01/family_vesting_claim.cabol:10-37`):
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (`:331`), `02 TX-INFO … TAG 0.` (`:332`),
  `03 FILLER USAGE DATA.` skips, `02 REDEEMER USAGE DATA.` (`:355`),
  `02 SPENDING-INFO USAGE DATA TAG 1.` + `SPENDING-REF TAG 0` + `TX-ID PIC X(32)
  USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` (`:357-360`) — verbatim LOCK shapes;
  TxInfo positional layout (4 fillers + mint at slot 5 + 11 fillers = 16 slots)
  matches LOCK `:12-29`.
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (`:341`) and
  `PERFORM VARYING WS-MINT-POLICY, WS-POLICY-TOKENS IN MINT-VALUE` (`:804`):
  verbatim the accepted CU-104 forms (CU-104 cabol `:120, :154`; W3, ACCEPT
  2026-09-28 per review-log).
- `03 SPENDING-DATUM USAGE DATA OPTIONAL.` without TAG (payload is a
  two-constructor sum), nested `EVALUATE MATCHING`, empty-arm binds
  `WHEN CONSTR n ()`: all three in accepted prior-wave artifacts (CU-135 cabol
  `:218, :230-236`; CU-149 cabol `:272, :284-288, :293, :311, :321`; W2 ACCEPT
  2026-09-26 per review-log); `EVALUATE MATCHING … WHEN CONSTR n (binds)` is
  FC05/CBL-15; the datum-then-redeemer nesting is CBL-14/CBL-15 composition.
- CALL probe spellings — all 12 names used are in the base-pin dispatch table
  (`git show 2c2700dcc…:src/cps/transform.ml` lines 3568-3601:
  `value-of-mint-asset`, `value-spent-of-asset`, `count-tx-inputs/-outputs-at-script`,
  `sum-input/-output-value-at-script`, `read-output-datum-field-data` (:3585),
  `data-constr-field-int` (:3598), `-bytes` (:3599), `-data` (:3600),
  `data-equals` (:3601)); multi-operand `CALL … USING a b c RETURNING x` matches
  accepted CU-010 (`:289-306`) verbatim.
- `FUNCTION QUOTIENT-INTEGER` — grammar §6 catalogue
  (`docs/CABOL - Formal Grammar Specification.md:211`); `COMPUTE` §5; word
  relationals and `OR` conditions (CBL-13); `ADD`/`MOVE`/`IF … END-IF` — FC set.
- No `SCRIPT-PURPOSE.` with the tagged LINKAGE (CBL-04 / Phase 8 LD-C3 — id present
  in `PHASE8-DESIGN-ACTIONS.html`, grep); purpose stated in the banner (`:8`),
  the CU-041-corrected shape.
- No invented syntax, no pseudo-imports, no embedded UPLC, no host-language code
  (A7); single self-contained file (CBL-24). The route's rejection is the expected
  pre-lock evidence, not a defect (A6).

### 3. Idiomaticity (quality) — PASS with two non-blocking notes

CBL-01 division order + `END CONTRACT CU-153-UNISWAP.` (unit-derived, CBL-20);
CBL-02 columns respected (spot-checked: paragraph names col 8, sentences col 12+
— `:375, :540, :804` first non-space at col 12, `:559/:631/:705` at col 16 — and
`*` col 7); CBL-03/30 banner with all A1 fields; CBL-07 within-arm distinct reason
literals on every guard (and the two cross-arm duplicates trace the source's own
duplicated traceIfFalse strings — "Uniswap coin not present" `OnChain.hs:105/142`
→ `"UNISWAP COIN NOT PRESENT"` `:445/:507`); CBL-15 banner-documented Constr tags +
`WS-BIND-*` targets; CBL-21 `WS-` scratch (`WS-POOL-AMOUNT-DATA` follows it);
CBL-22 PIC conventions (`X(28)` policy ids, `X(32)` tx-id/token names, `S9(18)
COMP-5` amounts, `9(2)` counters); CBL-25 respected (swap max-legs inlined twice,
disclosed `:285-287`); CBL-28 posture + net-relation sentence present; CBL-30(3)
disclosed `VALUE SPACES` placeholders.

Notes (no rewrite demanded):

- **N-1′ (carried from r1 N-1, now stale in the conservative direction):** the
  banner's citation-provenance paragraph (`:71-73`) says CU-110, CU-103, CU-145 and
  CU-146 "are W4 sibling artifacts still queued for senior review". The ledger
  (`corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`, read-only) shows their
  round-1 verdicts concluded 2026-09-28: CU-110×cabol, CU-145×cabol and CU-146×cabol
  ACCEPT (round-1-final); only CU-103×cabol is REVISE/queued. The label was written
  post-r1 by the revise lane and understates the precedent. It errs conservative
  (never credits an unreviewed unit as accepted), every form it anchors is
  independently sanctioned (class 2), and the banner's own accepted-anchor list
  (CU-104/CU-010/CU-135/CU-149) is accurate per the ledger — so this is a
  provenance-of-citation nit, not an honesty defect.
- **N-2 (carried):** token-name operands `PIC X(32)` (`:214, :216, :239, :241`) —
  no accepted precedent binding a Plutus TokenName, but X(32) is exactly
  TokenName's byte width and the truncation corner is disclosed fail-closed
  (LIMITATIONS `:22`). Acceptable as-is.

### 4. Honesty (blocking) — PASS

- Provenance claims: source sha256, repo/pin/path, license — re-verified by me
  byte-level.
- Parse claims in VERIFICATION.md — reproduced by me (class 6); the recorded
  diagnostic prefix matches my run byte-for-byte up to its recorded truncation, at
  the post-revision line (`:331:36`; VERIFICATION.md `:13-14` records the re-gate).
  Note: the ask's quoted `:301:36` is the round-1-era line number; the current
  record correctly tracks the moved first-TAG line, and the coverage row carries
  both the old `diagnostic` and the updated `parse_diag` fields.
- LIMITATIONS.md cabol section: every entry I could test checks out against the
  source, the artifact body and the pin (census pins, hash-witnessed corner, width,
  quotient domain, placeholder posture, close-pool non-strengthening, mint-map
  inner-map gap, lpTicker/isqrt/rsqrt gaps, datum-construction gaps, notElem gap,
  the corrected Amount entry `:23`, the re-derived net relation `:24`). The `:26`
  uncertainties paragraph is candid about what rests on doc comments and what is
  asserted-not-tested — I verified the doc-comment claims against the pin source
  (first-at-script, inline-only, `unwrap_op:None` for the data variant).
- The r1 false records are gone; `:23` discloses the r1 defect history rather than
  hiding it. No fabricated verification data anywhere; no overstated fidelity —
  the net-relation sentences now match my independent re-derivation.
- The stale "still queued" sibling label (N-1′) understates precedent and
  overstates nothing about this artifact's own fidelity or evidence — not a class-4
  finding.

### 5. License/provenance (blocking) — PASS

Header (`:1-12`) carries every A1 field: unit id, row CC-0153, repo
IntersectMBO/plutus-apps, pin `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, path,
source sha256 (verified), license Apache-2.0 (permissive; no GPL/AGPL hygiene
issue), purpose, base commit `2c2700dcc…`, date 2026-09-28, lane
`w4-cu-0153-cabol` — matches the coverage row's `lane` field exactly (read-only
lookup). Reviewer field reads `queued (a senior review is pending; you never
self-accept)` — the correct unaccepted-artifact value (CBL-30(1); no
self-accept). The ledger records the review lifecycle (coverage row:
`review: REVISE (W4 round 1)`, `revision: w4-r1-revise`, `state: revise-needed`;
review-log carries the r1 REVISE entry; recording this r2 verdict is the
controller's write, not mine).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock` (re-gated post w4-r1-revise 2026-09-28), and the
first diagnostic line. I reproduced the gate myself from
`/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.cabol
→ exit 1
  …CU-153-plutus-apps-use-case-uniswap.cabol:331:36: … Syntax error
  Error: Unknown keyword '0'   (caret under the '0' of TAG 0, line 331
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`)
```

The failure sits on the first locked-surface line with the same `Unknown keyword
'0'` diagnostic class the style guide's A6 caveat records for the LOCK fixture
itself (`10:36`, verified 2026-09-22; LOCK line 10 is the identical declaration).
This is evidence, not a defect. The binary was used as-found; no build was run.

## Checks run (all during this review session)

1. `shasum -a 256` on the artifact and on `OnChain.hs` — both match the ask's pins.
2. Read in full: `OnChain.hs`, `Pool.hs`, `Types.hs` (corpus, read-only), the
   artifact, `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, the round-1 dossier
   REVIEW.md, the rubric, the style guide `sections/cabol.md`, LOCK
   `family_vesting_claim.cabol`.
3. Parse gate reproduced (command and output above, exit 1 recorded).
4. `git show 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f:src/cps/transform.ml`:
   dispatch table (all 12 CALL names, incl. `data-constr-field-int` :3598,
   `read-output-datum-field-data` :3585); `unwrap_for_bind` (raw-Data path for
   PIC-less non-map binds — the corrected bind's semantics);
   `data_constr_field_walker` (0-based field walk, `PUnIData` for the int variant);
   `read_output_datum_field_int` (`unwrap_op:(Some PUnIData)`, first-at-script,
   inline-only — the r1 defect mechanism and the banner's semantics claim);
   `read_output_datum_field_data` (`unwrap_op:None`).
5. Ledger lookups (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   (CU-153 cabol row: lane `w4-cu-0153-cabol`, sha `22f569d8…` = current bytes,
   parse_diag `:331:36` = my run, state `revise-needed`, revision `w4-r1-revise`);
   `review-log.jsonl` (CU-110/CU-145/CU-146 × cabol round-1 ACCEPT, CU-103 × cabol
   REVISE; anchors CU-104 W3 ACCEPT, CU-010 W4-r1 ACCEPT, CU-135/CU-149 W2 ACCEPT).
6. Precedent greps in accepted artifacts: CU-104 `:120, :154` (MAP-OF + VARYING);
   CU-135 `:218, :230-236` and CU-149 `:272, :284-288, :293, :311, :321`
   (OPTIONAL-no-TAG, nested MATCHING, empty binds); CU-010 `:289-306`
   (multi-operand CALL).
7. Grammar (`docs/CABOL - Formal Grammar Specification.md`): QUOTIENT-INTEGER
   §6:211. Phase 8 authority grep: LD-C3 present in `PHASE8-DESIGN-ACTIONS.html`.
8. Artifact residue greps: zero `read-output-datum-field-int`, zero
   `WS-OUT-AMOUNT-DATA`; 8 `data-constr-field-int` hits (7 CALLs + 1 banner
   mention); column spot-checks (col 8/12/16, `*` col 7).

## What I did NOT check

- The unit's four sibling-language artifacts (pascard/adabasic/karda/cardalog) —
  out of scope for this ask; their cells are other reviewers' cells.
- No dune/make/build of any kind (per ask); `_build/install/default/bin/cabol` was
  used as-found.
- No corpus code was executed (read-only law).
- The claim that PlutusTx `makeIsDataIndexed` wraps single-field newtypes
  (`Constr 0 [field]`) rests on standard TH derivation semantics, not on executing
  Plutus; the artifact's own correct two-level `Coin`/`LiquidityPool` destructures
  (same derivation family, `Types.hs:68-71, 112-117`) corroborate it. The
  `deriving newtype` pair encoding for `AssetClass` likewise rests on the library's
  standard instance.
- Whether the route would someday accept the TAG-less `OPTIONAL` datum or the TAG
  forms — unanswerable pre-lock; judged by sanction (accepted CU-135/CU-149,
  LOCK), per the ask.
- SOURCE.md's campaign-wide "90/90 provenance_ok" — only this unit's slice was
  tested (by me: pin, path, sha256 all match).
- The W4 selection/campaign-ledger internals — not needed for this verdict.

## Verdict restated

**ACCEPT** (accepted-pending-route; a6_confirmed = true). Round-1 F-1's four
corrections are applied exactly and pin-verified; classes 1-6 pass; N-1′/N-2/N-3
are non-blocking notes recorded above for the controller. Per the ask's verdict
law this ACCEPT is FINAL at this round; the controller records it (A11/A12).

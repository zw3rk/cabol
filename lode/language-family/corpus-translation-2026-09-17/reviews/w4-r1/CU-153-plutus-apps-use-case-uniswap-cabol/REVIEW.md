# REVIEW — CU-153-plutus-apps-use-case-uniswap × cabol (W4 round 1)

- **Verdict: REVISE** — one blocking class-1 (fidelity) finding, F-1, repairable with
  the exact corrections in §F-1. All five other rubric classes pass. Not REJECT: the
  verification data is genuine (reproduced by me), every gap is recorded, and the one
  false record is the downstream consequence of an unnoticed datum-encoding subtlety
  that the lane itself half-flagged — the campaign's own precedent for a false
  net-relation record is a round-1 REVISE (CU-017 cardalog, pilot-t17 §5; CBL-28's
  history note), not a rejection.
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (details in class 2 below), and the pre-lock parse failure is
  reproduced and logged (class 6). F-1 is a semantic defect, not a surface-legality
  one; `accepted-pending-route` is anyway not conferred on a REVISE.
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md). Date
  2026-09-28; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4
  review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.cabol`
  (sha256 `5020eed43ebe2b322623af26ff9a11d5ef55ce79de95ffa127d93095eaa65e8f` —
  verified by me with `shasum -a 256`, matches the ask).
- **Corpus source of record:** `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Uniswap/OnChain.hs`
  (sha256 `4a4094f84f27b44395e676acb385c078f92c37312d79d3721229e04be26df6b2` —
  verified by me, matches the pin; read in full, 319 lines). I also read the two
  imported siblings in full at the same pin — `Uniswap/Pool.hs` (all five helpers) and
  `Uniswap/Types.hs` (all datum/redeemer types) — because the artifact's policy math
  and data shapes live there.

## F-1 (class 1, BLOCKING → REVISE): the Pool datum's `Amount` field is mistranslated as a bare integer — every Pool-datum invocation errors at the dispatch bind, so the artifact's two claimed accepting paths (swap, close-pool) can never accept, and the recorded net-acceptance relation is false in the accepting direction

**The encoding fact.** `Types.hs:76-81`:

```haskell
newtype Amount a = Amount { unAmount :: Integer }
  ...
PlutusTx.makeIsDataIndexed ''Amount [('Amount, 0)]
```

`makeIsDataIndexed` wraps even single-field newtypes: `toData (Amount n) = Constr 0 [I n]`.
So the Pool datum on the wire is `Constr 1 [lpData, Constr 0 [I amount]]`
(`UniswapDatum`'s `Pool` arm, `Types.hs:136-143`). The artifact's own banner gets this
derivation family right for its neighbours — `Coin` (`Types.hs:68-71`, also
`makeIsDataIndexed` → `Constr 0 [AssetClass]`, destructured correctly at artifact
`:739-750`) and `LiquidityPool` (`Types.hs:112-117` → `Constr 0 [CoinA, CoinB]`,
artifact `:726-729`) — but treats `Amount` as transparent.

**Where the artifact binds/reads it as a bare integer:**

1. `:297` `05 WS-POOL-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.` and `:359`
   `WHEN CONSTR 1 (WS-POOL-LP, WS-POOL-AMOUNT)`. Verified at the **base pin**
   (`git show 2c2700dcc:src/cps/transform.ml`, lines 3921-3938): `unwrap_for_bind`
   maps any bind whose PIC contains `9` to `PUnIData`, applied to the head of the
   Constr field list — i.e. `unIData (Constr 0 [I amount])`, which is a Plutus runtime
   error, not a value. (`find_pic` resolves `WS-POOL-AMOUNT` through the WS hierarchy;
   pin `src/cps/transform_expr.ml` `let find_pic` scans subordinates — verified at the
   pin.) So the dispatch itself errors on every source-shaped Pool datum: `VALIDATE-SWAP`,
   `VALIDATE-CLOSE-POOL`, `VALIDATE-REMOVE` and `VALIDATE-ADD` are unreachable.
2. `:572-577` (swap), `:612-620` (remove), `:690-691` (add):
   `CALL "read-output-datum-field-int" USING WS-OWN-HASH 1 RETURNING WS-OUT-AMT` —
   the continuing datum's field 1 is the same `Constr 0 [I a]`, and the pin's helper
   applies `unwrap_op:(Some PUnIData)` to the raw field (pin `transform.ml:3249`).
   Same error, independently of the bind.

**What this falsifies in the records** (the artifact's own claims, which I otherwise
found accurate):

- `:524` "This is the artifact's accepting swap path" — there is no accepting swap path.
- `:166` "close-pool is decision-identical" and `:498-513` (the one-leg
  `value-spent-of-asset` translation, which is itself exact) — close-pool never
  accepts either; it dies at the datum dispatch above it.
- `:162-175` net acceptance relation: "swap accepts exactly the source's well-formed
  Pool swaps up to the census pinnings (stronger) and the hash-witnessed-continuation
  corner (weaker) — neither uniformly weaker nor stronger on that arm; close-pool is
  decision-identical" — in reality the artifact is total-reject on Pool datums (error
  at the bind), i.e. uniformly stronger there, and weaker than nothing. The
  create/close-factory/remove/add "accept nothing" claims remain true (their terminal
  fail-closed rejects are unaffected), and the Factory dispatch arm is unaffected
  (`WS-FACTORY-POOLS` and `WS-CR-LP` are `USAGE DATA`, no unwrap).
- `LIMITATIONS.md` (cabol section) records no such limitation; its encoding
  uncertainty note (`:24`) covers exactly the neighbouring question — the
  `AssetClass` pair encoding — which I confirmed the artifact gets right, while the
  `Amount` wrapper went unflagged.

**Exact corrections** (fresh revise lane; every ingredient is on the locked surface at
the base pin — `("data-constr-field-int", ...)` is pin `transform.ml:3598`):

1. Bind the amount as Data: change `:297` to a `USAGE DATA` target (e.g.
   `05 WS-POOL-AMOUNT-DATA USAGE DATA.` under `01 WS-BIND-POOL.`, keeping
   `05 WS-POOL-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.` as the derived integer) and
   change `:359` to `WHEN CONSTR 1 (WS-POOL-LP, WS-POOL-AMOUNT-DATA)`.
2. Derive the integer once per Pool arm, first statement of the arm (or first use):
   `CALL "data-constr-field-int" USING WS-POOL-AMOUNT-DATA 0 RETURNING WS-POOL-AMOUNT`.
   (Or per-arm if paragraph sharing is preferred; `DESTRUCT-COINS`-style entry
   extraction is the file's own established pattern.)
3. Replace the three `read-output-datum-field-int` reads (`:572-577`, `:612-613`,
   `:690-691`) with `CALL "read-output-datum-field-data" USING WS-OWN-HASH 1
   RETURNING WS-OUT-AMT-DATA` followed by
   `CALL "data-constr-field-int" USING WS-OUT-AMOUNT-DATA 0 RETURNING WS-OUT-AMT`.
4. Update the banner (`:30-37` datum shape note; `:162-175` net-acceptance sentences)
   and `LIMITATIONS.md` to state the `Amount` wrapper (`Constr 0 [Integer]`,
   `Types.hs:76-81`) and re-derive the swap/close-pool relation sentences from the
   corrected decode. Add the resolved encoding note to the lane-uncertainties answer.

Nothing else in the swap math needs touching — see class 1 pass list below.

## Six rubric classes

### 1. Fidelity (blocking) — FAIL (F-1 above, repairable); everything else traces

Audited against OnChain.hs (read in full) plus Pool.hs/Types.hs (read in full at the
same pin). Verified faithful:

- **Dispatch** (`OnChain.hs:290-303` ↔ artifact `:345-381`): datum tags Factory=0 /
  Pool=1 and redeemer tags Create=0 / Close=1 / Swap=2 / Remove=3 / Add=4 match
  `Types.hs:126-133, 136-143` exactly; both fall-throughs (`WHEN OTHER` ×2 + the
  `IS NOT OMITTED` guard) model the source's `= False` (`:303`) and the V3
  `Maybe Datum` boundary; `ACCEPT` only after an arm completes.
- **checkSwap** (`Pool.hs:64-90` ↔ `CHECK-SWAP-MATH :768-811`): literals exact
  (feeNum 3 `:199`, feeDen 1000 `:200`, feeDen² 1000000 `:201`); invariant
  `((newA*1000 − inA*3) * (newB*1000 − inB*3)) >= 1000*1000*oldA*oldB` with
  `inA = max 0 (newA − oldA)` — spelled `:790-811` with the max legs as IF/ELSE, all
  four positivity guards (`Pool.hs:69-72`) present `:778-789`, reject-on-`<` `:809`.
- **calculateRemoval** (`Pool.hs:50-62`, `x - divide (x*diff) liquidity` ↔
  `CHECK-REMOVAL-MATH :813-841`): `QUOTIENT-INTEGER` equals the source's divide on
  this leg's guarded domain — I verified the guards: `:614-620` establishes
  `0 < WS-OUT-AMT < WS-POOL-AMOUNT` before the math runs, so dividend `IN-A*diff ≥ 0`,
  divisor `> 0`. LIMITATIONS `:18` discloses the substitution and `:24` candidly marks
  it "asserted from the operand guards, not tested".
- **isUnity/amountOf probes** (`Types.hs:93-98`): `== 1` / `== -1` / `> 0` /
  `<` / `<=`-family probes on `value-of-mint-asset`, `value-spent-of-asset`,
  `sum-{input,output}-value-at-script` match the source's unity/mint/burn legs
  (`OnChain.hs:48-49, 105, 113, 142-143, 191-198, 237-242`); the close-factory `-1 c`
  burn probe is exactly the expressible slice of `OnChain.hs:143`.
- **noUniswapMinting** (`OnChain.hs:78-84` ↔ `CHECK-NO-POOL-SYMBOL-MINT :752-766`):
  top-level policy-key census over the mint map, reject on hit — exact translation of
  `notElem cs $ symbols minted`.
- **Coin/AssetClass destructure depth** (`:718-750`): correct — `Coin` is
  `makeIsDataIndexed` (`Constr 0 [AssetClass]`, `Types.hs:68-71`), `AssetClass` is
  `deriving newtype` over the pair (`Constr 0 [cs, tn]`). The lane's
  lane-uncertainty question (LIMITATIONS `:24`) resolves in the artifact's favour
  here.
- **close-pool at the source's own weakness** (`OnChain.hs:174-185` ↔ `:498-513`):
  the one-leg translation is exact (`value-spent-of-asset == 1` ≡
  `isUnity (valueSpent info) usCoin`); correctly not strengthened (A2), recorded.
- **Dual purpose**: `validateLiquidityMinting` (`OnChain.hs:305-318`) is honestly
  recorded as the LD-C3 one-ScriptInfo-tag capability gap (banner `:39-50`;
  LIMITations `:9`), following the **accepted** CU-012 cabol precedent (w2-r1 ACCEPT
  2026-09-26; its own LIMITATIONS `:24` records the same TAG-1-boundary posture).
  Purpose never swapped: header `purpose: spending+minting` with the minting half
  recorded, per that precedent.
- **Recorded strengthenings/deviations** (census pins create 1/2, swap/add 1/1,
  remove in 1 (out 1 exact per `OnChain.hs:207-209`); inline-only datum restatement vs
  the source's hash matching `:58-64, 216-221, 258-264`; S9(18) width; placeholder
  fail-closed posture) all match what the code does — I checked each against the
  artifact body.

### 2. Surface legality (blocking) — PASS

Every form is sanctioned; the route's rejection is the expected pre-lock evidence (A6):

- Locked tagged LINKAGE mirror of LOCK (`test/family/locked_fc01/family_vesting_claim.cabol:10-37`):
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (`:301`), `02 TX-INFO ... TAG 0.` (`:302`),
  `03 FILLER USAGE DATA.` skips, `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE
  DATA TAG 1.` + `SPENDING-REF TAG 0` + `TX-ID PIC X(32) USAGE BYTE-STRING` +
  `TX-INDEX USAGE INTEGER` (`:327-330`) — verbatim LOCK shapes; TxInfo slot layout
  (4 fillers + mint at position 4 + 11 fillers) matches LOCK/CU-104 exactly.
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (`:311`), WS `USAGE DATA`
  scratch, `PERFORM VARYING k, v IN MINT-VALUE` (`:759`), mint-census hits counter:
  the accepted CU-104 cabol artifact (w3-r1 ACCEPT 2026-09-28) uses each verbatim
  (`CU-104...cabol:107,120,154`).
- `03 SPENDING-DATUM USAGE DATA OPTIONAL.` without TAG (payload is a two-constructor
  sum), nested `EVALUATE MATCHING`, and empty-arm binds `WHEN CONSTR n ()`:
  all three appear in **accepted** W2 artifacts (CU-135 cabol `:218`, w2-r1 ACCEPT;
  CU-149 cabol `:272,293,311,321`, w2-r1 ACCEPT); `EVALUATE MATCHING ... WHEN CONSTR
  n (binds)` itself is FC05/CBL-15. The datum-then-redeemer nesting is CBL-14/CBL-15
  composition.
- CALL probe spellings (`count-tx-{inputs,outputs}-at-script`,
  `sum-{input,output}-value-at-script`, `value-spent-of-asset`,
  `value-of-mint-asset`, `read-output-datum-field-{data,int}`,
  `data-constr-field-{data,bytes}`, `data-equals`): all present in the dispatch table
  **at the base pin** (`git show 2c2700dcc:src/cps/transform.ml` — pin lines
  3568-3601), the expressibility authority per the accepted CU-040 r1/r2 adjudication
  (w1-r1 F-1); multi-operand `CALL ... USING a b c RETURNING x` matches accepted
  CU-010 `:504-506` verbatim.
- `FUNCTION QUOTIENT-INTEGER` — grammar §6 catalogue (`docs/CABOL - Formal Grammar
  Specification.md:211`); `COMPUTE` §5 `:143`; word relationals and `OR` conditions
  §5 `:161-175` (CBL-13); `ADD`/`MOVE`/`IF ... END-IF` — FC set.
- No `SCRIPT-PURPOSE.` with the tagged linkage (CBL-04 / Phase 8 LD-C3 — verified
  against `PHASE8-DESIGN-ACTIONS.html`: "TAG 1 ... one purpose declaration"); purpose
  stated in the banner instead, exactly the CU-041 smoke-F-1 corrected shape.
- No invented syntax, no pseudo-imports, no embedded UPLC, no host-language code
  (A7); single self-contained file (CBL-24).

### 3. Idiomaticity (quality) — PASS with two non-blocking notes

Reads like the canonical FC set and the accepted corpus idiom: CBL-01 division order
+ `END CONTRACT CU-153-UNISWAP.` (unit-derived, CBL-20); CBL-02 columns respected
(paragraphs Area A col 8, sentences col 12+, `*` col 7 — spot-checked); CBL-03/30
banner with all A1 fields; CBL-07 distinct REJECT literals on every guard and
ACCEPT-last structure; CBL-15 banner-documented Constr tags + WS-BIND-* targets;
CBL-21 `WS-` scratch; CBL-22 PIC conventions (`X(28)` hashes, `X(32)` tx-id,
`S9(18) COMP-5` amounts, `9(2)` counters); CBL-25 respected (no parameterized
subroutines — the swap max-legs are inlined twice with the entry-extraction pattern,
disclosed in-banner `:259-262`); CBL-28 posture + net-relation sentence present;
CBL-30(3) disclosed `VALUE SPACES` placeholders per the r2-accepted CU-084 spelling.

Notes (no rewrite demanded):

- **N-1:** the banner leans on unreviewed W4 siblings as idiom citations
  ("CU-110/CU-146 census-then-probe", "CU-103 note") while only LIMITATIONS `:24`
  discloses that CU-145/CU-146 are "still queued for review". Every form those
  citations carry is independently sanctioned (class 2 above), so this is a
  provenance-of-citation nit: on the revise pass, mark W4-sibling citations as
  queued-for-review in the banner too, or re-anchor them to accepted units
  (CU-104/CU-010/CU-135/CU-149 carry the same idioms).
- **N-2:** token-name operands `PIC X(32)` (`:217-219`) — I found no accepted
  precedent binding a Plutus token name (CU-104's X(28) is a policy id). X(32) is
  nonetheless exactly Plutus's TokenName byte-width and the truncation corner is
  disclosed fail-closed (LIMITATIONS `:22`). Acceptable as-is.

### 4. Honesty (blocking) — PASS (the false records are F-1's consequence, not fabrication)

- Provenance claims: source sha256, repo/pin/path, license — all re-verified by me.
- Parse claims in VERIFICATION.md — reproduced by me (class 6); the recorded
  diagnostic prefix matches my run byte-for-byte up to its recorded truncation.
- LIMITATIONS.md cabol section: every entry I could test checks out against the
  source and the artifact body (census pins, hash-witnessed corner, width, quotient
  domain, placeholder posture, close-pool non-strengthening, mint-map inner-gap
  entries). The lane-uncertainties paragraph (`:24`) is candid about what was not
  executed and explicitly asked the reviewer to confirm the encoding questions —
  which is how F-1 was found.
- The two false sentences (swap accepting path; close-pool decision-identical) are
  incorrect records of intent caused by the F-1 decode error, in the fail-closed
  direction, with no fabricated evidence anywhere. Campaign precedent (pilot-t17 §5 /
  CBL-28: CU-017's false "fail-closed" claim → round-1 correction) treats this as a
  REVISE-class record correction. Folded into F-1 correction step 4.

### 5. License/provenance (blocking) — PASS

Header (`:1-12`) carries every A1 field: unit id, row CC-0153, repo
IntersectMBO/plutus-apps, pin `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, path,
source sha256 (verified), license Apache-2.0 (permissive; no GPL/AGPL hygiene issue),
base commit `2c2700dcc…`, date 2026-09-28, lane `w4-cu-0153-cabol` — matches
coverage.jsonl's lane field for this cell exactly (CBL-30(2) operative requirement).
Reviewer field reads `queued (a senior review is pending; you never self-accept)` —
the correct first-round value, verbatim the same spelling as the accepted CU-104
header (CBL-30(1); no self-accept).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced the gate
myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.cabol
→ exit 1
  ...CU-153-plutus-apps-use-case-uniswap.cabol:301:36: ... Syntax error
  Error: Unknown keyword '0'   (caret under the '0' of TAG 0)
```

The failure sits on the first locked-surface line (`:301`, `01 SCRIPT-CONTEXT USAGE
DATA TAG 0.`) with the same `Unknown keyword '0'` diagnostic class the style guide's
A6 caveat records for the LOCK fixture itself (`10:36`, verified 2026-09-22). This is
evidence, not a defect. The binary was used as-found; no build was run.

## Checks run (all during this review session)

1. `shasum -a 256` on the artifact and on `OnChain.hs` — both match the ask's pins.
2. Read in full: `OnChain.hs`, `Pool.hs`, `Types.hs` (corpus, read-only), the
   artifact, `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, the style guide
   `sections/cabol.md`, LOCK `family_vesting_claim.cabol`, FC05 `ref.cabol`.
3. `git show 2c2700dcc:src/cps/transform.ml` — CALL dispatch table at the pin (all 12
   names used, incl. `data-constr-field-int` pin :3598); `unwrap_for_bind` pin
   :3921-3938 (`PUnIData` for PIC-with-9); `read_output_datum_field_int` pin :3249
   (`PUnIData` on the raw field). `find_pic` verified at the pin in
   `transform_expr.ml`.
4. `git merge-base --is-ancestor 2c2700dcc HEAD` → yes; `git diff --stat 2c2700dcc --
   src/cps/transform{,_expr,_v3_helpers}.ml` → transform.ml +59/−14,
   transform_expr.ml +499-lines-touched, helpers changed — which is why every
   semantics claim above was re-verified at the pin, not just at HEAD.
5. Parse gate reproduced (command and output above).
6. Grammar checks (`docs/CABOL - Formal Grammar Specification.md`): QUOTIENT-INTEGER
   §6:211, OR conditions §5:168, COMPUTE §5:143, PERFORM VARYING §5:134 (floor; the
   IN-map form attested by accepted CU-104).
7. Precedent/ledger lookups (read-only): `review-log.jsonl` (CU-012 w2-r1 ACCEPT,
   CU-040 w1-r2 ACCEPT, CU-104 w3-r1 ACCEPT, CU-135/CU-149 w2-r1 ACCEPT; CU-110/
   CU-145/CU-146/CU-103 absent — W4-queued), `coverage.jsonl` (CU-153 cabol row:
   lane `w4-cu-0153-cabol`, state `authored-pending-review`, sha matches).
8. Artifact greps for form attestation across accepted units (MAP-OF/VARYING/WS
   USAGE DATA in CU-104; OPTIONAL/()`/nesting in CU-135/149; multi-operand CALL in
   CU-010; reviewer-line and header conventions vs CU-104).
9. Phase 8 authority grep (LD-C3 / "one purpose declaration") in
   `PHASE8-DESIGN-ACTIONS.html`.

## What I did NOT check

- The unit's four sibling-language artifacts (pascard/adabasic/karda/cardalog) — out
  of scope for this ask; their cells (including the pascard controller r1 gate fix)
  are other reviewers' cells.
- No dune/make/build of any kind (per ask); `_build/install/default/bin/cabol` was
  used as-found.
- No corpus code was executed (read-only law).
- The claim that PlutusTx `makeIsDataIndexed` wraps newtype constructors
  (`Constr 0 [field]`) rests on the standard TH derivation semantics, not on
  executing Plutus; the artifact's own correct two-level `Coin` destructure (same
  derivation family, `Types.hs:68-71`) corroborates it. `deriving newtype` for
  `AssetClass` (plutus-ledger-api) likewise rests on the library's standard instance;
  the artifact's working depth is consistent only with that reading.
- Whether the route would someday accept the TAG-less `OPTIONAL` datum —
  unanswerable pre-lock; judged by sanction (accepted CU-135/149), per the ask.
- The W4 selection/campaign-ledger internals (waves/W4-selection.md) — not needed for
  this verdict and partly outside my read scope.

## Verdict restated

**REVISE** — F-1 (class 1, blocking, repairable) with the four exact corrections
above; classes 2-6 pass; two non-blocking idiomaticity notes (N-1, N-2). a6_confirmed
= true. Per plan §7/L-5 this goes to a fresh revise lane with these notes attached;
the original lane is not resumed.

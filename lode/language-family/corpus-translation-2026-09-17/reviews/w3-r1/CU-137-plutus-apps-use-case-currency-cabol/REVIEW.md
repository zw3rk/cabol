# REVIEW — CU-137-plutus-apps-use-case-currency × cabol (W3 round 1)

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route` per plan A6:
a6_confirmed = true and the pre-lock route rejects the artifact on a sanctioned
locked-surface form).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md "Fourth
  review-provider substitution — 2026-09-28 (GLM-5.3 for the W3-r1 remainder)"; packet §2).
  Date 2026-09-27 (review session 2026-09-28); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.cabol`
- **Artifact sha256:** `e180a552e850f14d10d8514be5c59e4fdad5b7960570acd3a86eee6fac8f777d` —
  matches the ask's pin; re-verified this session with `shasum -a 256`.
- **Corpus row:** CC-0137 (plutus-apps use case — Currency), category Token minting,
  license Apache-2.0.
- **Source of record:** repo `IntersectMBO/plutus-apps`, commit
  `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, path
  `plutus-use-cases/src/Plutus/Contracts/Currency.hs`, sha256
  `8583f2176221615bb54b33b6a437fd87150385b6fa8d0db8da41c893e11c3d28` — **verified this
  session** against the local corpus snapshot with `shasum -a 256`; the file was read in
  full (194 lines).
- Standard applied: `REVIEW-RUBRIC.md` six classes; style authorities
  `sections/cabol.md` (CBL-01..CBL-30), the locked exemplar
  `test/family/locked_fc01/family_vesting_claim.cabol`, the FC00–FC07 canonical set
  (FC04 read in full), and the accepted same-language precedents CU-084-cabol (pilot r2),
  CU-001-cabol (W1-r1 ACCEPT, reject-all posture), CU-052/CU-104/CU-108-cabol
  (W3-r1 ACCEPT, GLM-5.3 this round).

Zero blocking findings in all six rubric classes. Three non-blocking observations
(OB-1..OB-3) are recorded at the end; none requires an artifact change.

---

## Six rubric classes

### 1. Fidelity (blocking) — PASS

The on-chain subject is `checkPolicy` (Currency.hs:86-107), applied by `curPolicy`
via `mkUntypedMintingPolicyScript` (109-113): a conjunction of mintOK
(`expected == txInfoMint`, traceIfFalse "C0", 97-99) and txOutputSpent
(`V2.spendsOutput txinfo refHash refIdx`, traceIfFalse "C1", 103-105), with
`expected = currencyValue ownSymbol c` (73-77, 90-93).

- **Every source citation in the artifact banner verified against the file read in
  full:** haddock 14-15; `OneShotCurrency` fields at 60-67 (`curRefTransactionOutput ::
  (V2.TxId, Integer)` at 61, `curAmounts :: AssocMap.Map TokenName Integer` at 64);
  makeLift at 71; currencyValue 73-77; checkPolicy 86-113; ownCurrencySymbol 90;
  txInfoMint 92; C0 97-99; C1 103-105; conjunction 107; curPolicy/mkMintingPolicyScript
  109-113; mintContract haddock 148-152; mintContract 153-171 (getUnspentOutput 161);
  SimpleMPS 175-179; CurrencySchema 183-184; mintCurrency 187-193; V2 context import 37
  and `V2.ScriptContext` 87; the ignored redeemer `_` at 87. All exact.
- **C0 exact equality — recorded gap, correctly reasoned.** The banner's claim that the
  per-name exactness cannot be spelled is verified at the base pin:
  `git show 2c2700dcc…:src/cps/transform.ml | grep -n value_of_mint_asset` → the
  doc-comment at **line 2672** (`[value-of-mint-asset policy name] — looks up
  [(policy, name)]`), i.e. the banner's "transform.ml 2672" citation is exact at the
  campaign pin (the current working tree has drifted to 2719/2766 — uncommitted W3
  changes, not a citation error). The probe needs a per-name operand, and the locked
  `PERFORM VARYING … IN MINT-VALUE` iteration binds only the top-level policy entries
  (the inner token map arrives as raw Data — the CU-084/CU-104 accepted-gap class), so
  the exact name set and per-name quantities are not comparable on this surface.
- **The two spelled guards are genuine necessary fragments of C0, not inventions.**
  Guard 1 (policy-hits ≥ 1): whenever `curAmounts` is non-empty, `expected` is a
  non-zero own-symbol value, so `minted == expected` fails when nothing is minted here.
  Guard 2 (foreign-hits = 0): `expected` carries own-symbol entries only (Value.singleton
  under `ownSymbol`, 76/90), so any foreign-policy entry makes `minted != expected` — a
  reject in the source too. Both guards therefore reject only transactions the source
  also rejects. The k==0 corner (empty `curAmounts` → source accepts a mint-nothing tx,
  guard 1 rejects it) is disclosed in the banner (lines 119-125) and LIMITATIONS
  (line 13) — honest and subsumed by total rejection.
- **C1 designated spend — recorded gap, verified inexpressible.** The base-pin CALL
  dispatch table has no spends-output probe (`git show 2c2700dcc…:src/cps/transform.ml |
  grep -in "spends-output\|spends_output\|spendsOutput"` → no matches; the input-related
  probes are value-of-input-asset / count-tx-inputs-at-script / sum-input-value-* /
  read-input-datum-field-*), and INSPECT TALLYING projects an input's TxOutRef only for
  SELECT UTXO-REFERENCE-bound identifiers — verified exact at the pin:
  `src/cps/transform_validate.ml:1184` `let project_input_ref = List.mem id
  ctx.select_utxo_names in` (base pin and working tree agree on 1184). The banner's claim
  that a comparison against a WS placeholder "runs over whole TxInInfo Data and never
  matches" is consistent with that gate.
- **Posture is the correct CBL-28 rung.** The residual of guards 1-2 would accept any
  transaction minting arbitrary quantities of arbitrary names under this policy,
  repeatedly — exactly the unverified minting this one-shot fixed-supply policy exists to
  gate — so fail-closed (rung (b)) is right, and reject-all for a wholly inexpressible
  policy is a permitted posture (CBL-28; CU-017 adabasic shape; cabol precedents
  CU-001 W1-r1 ACCEPT and CU-052/CU-104 W3-r1 ACCEPT). The required net-acceptance
  sentence is present and accurate: "the artifact accepts nothing — strictly stronger
  than the source" (banner 119-125; LIMITATIONS line 11).
- **No silent simplification:** off-chain wallet code (mintContract/SimpleMPS/
  CurrencySchema/mintCurrency) is dropped as non-on-chain with the subject choice
  disclosed (banner 24-28, 106-110) — the campaign's on-chain subject rule; the
  redeemer-ignored semantics is preserved (source `_` at 87; artifact declares
  `02 REDEEMER USAGE DATA.` and never reads it); purpose is minting on both sides (A9).
- **V2→V3 surface upgrade** is disclosed (LIMITATIONS line 16); the only field the
  policy reads (mint) is position 4 in the artifact's 16-field V3 TxInfo, matching the
  locked exemplar's layout (LOCK:12-16: inputs, reference inputs, outputs, fee, mint).

### 2. Surface legality (blocking) — PASS

Every form is sanctioned; route behavior judged by A6 (below), not by route acceptance.

- Four divisions in fixed order, `END CONTRACT CU-137-ONE-SHOT-CURRENCY.` (13, 127,
  131, 190, 228) — CBL-01.
- COBOL fixed columns verified programmatically (see Checks run): 170 col-7 `*`
  comment lines, Area-A division/section/01-level lines at col 8, procedure sentences
  at col 12+ — CBL-02.
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (line 17) is the FC04:5 spelling
  (CBL-04); no fabricated policy-id literal. No `SCRIPT-PURPOSE.` — correct on the
  locked tagged LINKAGE (CBL-04: TAG 0 on MINTING-INFO is the one purpose declaration,
  LD-C3); the purpose is stated in the header banner (`* purpose: minting`).
- Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA
  TAG 0.` with `FILLER USAGE DATA. *>` skips and typed used fields (156-176) — the exact
  LOCK:10-29 shape; mint at position 4 with `03 MINT-VALUE USAGE DATA MAP-OF
  BYTESTRING TO DATA.` (165) — sanctioned by the migration ledger
  (`migration-ledger.json` records `MAP-OF` among required locked cabol features), the
  shipped lexer (`src/parser/lexer.mll:334`), and accepted precedent (CU-084:67,
  CU-104:120, both reviewed accepted).
- `02 MINTING-INFO USAGE DATA TAG 0.` + `03 POLICY-SYMBOL USAGE DATA.` (187-188) — the
  MintingScript = Constr 0 [CurrencySymbol] analogue of LOCK's SPENDING-INFO TAG 1;
  identical to accepted CU-104:142-143.
- `PERFORM VARYING WS-MINT-POLICY, WS-POLICY-TOKENS IN MINT-VALUE … END-PERFORM.`
  (196-202) — CU-084:98 / CU-104:154 accepted form; `IF … IS EQUAL TO CURRENT-POLICY-ID`
  word relational (197) — CBL-13, identical to CU-104:155; `CURRENT-POLICY-ID` is
  compiler-bound on a minting purpose (FC04:60 precedent).
- WS shapes: `PIC X(28)` policy (149), `PIC X(32)` tx-id with `VALUE SPACES` (139) —
  CBL-22 + the CBL-30(3) disclosed-placeholder spelling (DO example CU-084:50);
  `PIC S9(18) USAGE COMP-5 VALUE 0` (143); `PIC 9(2)` counters (151-152); raw
  `USAGE DATA` WS items (147, 150) — CU-084:53 / CU-104:107 accepted shape.
- No invented syntax, no pseudo-imports, no embedded UPLC, no host-language spellings
  (A7); `IS EQUAL TO` / `IS LESS THAN` / `IS GREATER THAN` word forms throughout; no
  C-family operators. No `REMARKS.`, no `TRANSACTION SECTION`, no pre-V3 datum records
  (CBL-25 respected).
- The W3 minting-shell trap (v3-pragma + FC04 mint forms) is not present: the artifact
  uses no `SELECT … UTXO-REFERENCE` minting shell at all — the ref parameter takes the
  CBL-30(3) WS placeholder spelling instead.

### 3. Idiomaticity (quality) — PASS (observations OB-1..OB-3 below)

The artifact reads as the campaign's accepted minting-policy register: banner structure,
guard numbering as numbered comments, `WS-MINT-COUNTERS` scratch group, distinct REJECT
literals, and the CU-084/CU-104 MINT-VALUE scan idiom are all the established
convention. `CONTRACT-ID. CU-137-ONE-SHOT-CURRENCY.` and paragraph
`VALIDATE-ONE-SHOT-MINT.` are verb-noun and unit-derived (CBL-20); `WS-` prefixes
correct (CBL-21). Guard 2 (the foreign-hits ELSE branch) is an addition beyond
CU-104's single guard, justified by this source's own-symbol-only `expected` and
recorded in the banner — a justified extension, not an unexplained deviation from
precedent.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md was audited; none overstated.

- Artifact and source sha256 verified (see Checks run). SOURCE.md provenance fields all
  match the ask. "Purpose (header): minting" — true.
- LIMITATIONS cabol entries 1-3 (C0/C1 gap grounds, fail-closed posture with net
  relation) — each ground verified at the base pin (transform.ml:2672 doc line for
  value-of-mint-asset; no spends-output probe in the dispatch table;
  transform_validate.ml:1184 project_input_ref gate exact).
- Entry 5 (k==0 corner) — accurate reading of haddock 148-152 ("If k == 0 then no value
  is minted").
- Entry 7 (raw unbound amounts parameter) — matches artifact line 147; the lane's own
  flagged uncertainty ("whether this satisfies CBL-30(3)") is resolved by this review in
  the artifact's favor: the parameter is declared (not "left undeclared"), no source
  value is fabricated, and no map VALUE literal exists to write — the only honest
  spelling available.
- Entry 17-equivalent (traceIfFalse labels → distinct REJECT literals, CBL-07) — the
  three literals are distinct (208, 215, 226).
- The "Lane uncertainties" paragraph's precedent claims check out: CU-108-cabol W3-r1
  REVIEW.md → ACCEPT; CU-104-cabol W3-r1 REVIEW.md → ACCEPT (reject-all posture); the
  disclosed cross-language posture difference with the pascard cell is a CBL-29
  controller-reconciliation matter, correctly disclosed rather than hidden, and both
  cells keep purpose = minting.
- VERIFICATION.md's recorded parse output is a faithful (truncated) rendering of the
  real first diagnostic line — reproduced exactly this session (see class 6). No
  fabricated verification data found.

### 5. License/provenance (blocking) — PASS

Header block (artifact lines 1-12) carries every A1 field: unit-id CU-137-…, corpus-row
CC-0137, source-repo IntersectMBO/plutus-apps, source-commit dbafa0ffd…, source-path,
source-sha256 (verified), license Apache-2.0 (matches the corpus row; permissive — no
A8 hygiene issue), base-commit 2c2700ddc…, date 2026-09-27, lane `w3-cu-0137-cabol`,
reviewer `queued` — correct for a round-1 artifact never through an earlier review.
Lane id follows the accepted wave convention verified across the campaign's accepted
set (`w1-cu-0001-cabol` in CU-001, `w2-cu-006-cabol` in CU-006, `w3-cu-0048-cabol` in
CU-048) — CBL-30(2), matching coverage.jsonl's wave-<unit-slug> law in the campaign's
established spelling.

### 6. Parse evidence (blocking) — PASS — reproduced

VERIFICATION.md records the gate: exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`…CU-137-…cabol:156:36: examples/corpus-idiomatic/c` (a truncation of the real line,
which echoes the path twice). I re-ran the exact command named by the ask from
`/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.cabol
```

→ **exit 1**; first diagnostic line:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.cabol:156:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.cabol:156:36: Syntax error`
with caret at `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` column 36 and
`Error: Unknown keyword '0'`. This is byte-for-byte the pre-lock rejection the style
guide documents for the locked exemplar itself (LOCK's `USAGE DATA TAG 0` line,
`Unknown keyword '0'` — cabol.md A6 caveat), at the same relative column. The binary
existed and ran (no stale/missing-executable finding). Reproduced and logged — class 6
satisfied.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: `USAGE DATA TAG 0` tagged LINKAGE and `FILLER … *>` skips
(LOCK:10-29, CBL-09); `MAP-OF BYTESTRING TO DATA` (migration-ledger required-feature
inventory, lexer.mll:334, accepted CU-084:67 / CU-104:120); `PERFORM VARYING … IN`
(CU-084:98); `IS EQUAL TO CURRENT-POLICY-ID` (CU-104:155; FC04:60);
`MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER"` (FC04:5, CBL-04); no SCRIPT-PURPOSE on
the tagged linkage (CBL-04/LD-C3, LOCK shape). (b) The parse failure is reproduced and
logged (class 6 above). Per plan A6 the artifact is `accepted-pending-route`; the
rejection is evidence, not a defect.

## Findings (all non-blocking; none triggers REVISE)

- **OB-1 (citation, unverifiable reference):** the banner's "#151 VALUE-width check"
  parenthetical (artifact line 137) references what appears to be an issue number I
  could not independently verify — `grep -rn "narrower" src` finds no such check text in
  the tree. The behavior it describes is nonetheless pinned by the style guide itself
  (CBL-30(3): "the compiler rejects a VALUE literal narrower than the PIC width, so
  SPACES defers initialization") and the identical parenthetical appears in accepted
  CU-084:48. No artifact change required.
- **OB-2 (serialization claim rests on precedent, not re-derived):** "Serializers emit
  no empty token maps (the CU-084 precedent)" (artifact line 95) is a Plutus Value
  Data-encoding claim I could not re-derive without executing corpus code (forbidden).
  It is precedented (accepted CU-084:95-97, CU-104:151-153) and load-bearing here only
  for guard 1's framing as a necessary fragment — the artifact rejects everything, so no
  acceptance behavior depends on it. Recorded, not blocking.
- **OB-3 (mild CBL-22 stretch, no rewrite demanded):** `05 WS-REF-TX-IDX PIC S9(18)
  USAGE COMP-5 VALUE 0.` (143) spells a TxOutRef index in the amounts form; LOCK uses
  `USAGE INTEGER` for its LINKAGE TX-INDEX and FC04:35 uses `PIC 9(5)`. As a WS
  parameter placeholder whose only consumer is the recorded C1 gap, this is harmless
  and honestly annotated (142-144); noted for convention-watching only.

## Checks run (all executed in this review session)

1. `shasum -a 256` on the artifact and on
   `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Currency.hs`
   → `e180a552…f777d` and `8583f217…c3d28`, both exact matches to the ask.
2. Read Currency.hs in full (194 lines); verified every banner/LIMITATIONS source line
   citation listed under class 1.
3. `_build/install/default/bin/cabol parse <artifact>` from the repo root → exit 1,
   `156:36`, `Unknown keyword '0'` (full output above).
4. `git show 2c2700dcc…:src/cps/transform.ml | grep -n value_of_mint_asset` → 2672
   (doc), 2676 (def), 2687, 3568 — banner's "transform.ml 2672" exact at the pin;
   working-tree drift to 2715+ is uncommitted W3 change, recorded here as context, not
   a citation error.
5. `git show 2c2700dcc…:src/cps/transform.ml | grep -in "spends-output|spends_output|
   spendsOutput"` → no matches (C1 gap ground verified); dispatch-table probe inventory
   listed (value-of-input-asset, count-tx-inputs-at-script, sum-input-value-*,
   read-input-datum-field-*).
6. `grep -n project_input_ref src/cps/transform_validate.ml` → 1184 exact (also
   verified at the base pin via `git show`).
7. Read in full: the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the rubric,
   `sections/cabol.md`, `test/family/locked_fc01/family_vesting_claim.cabol`,
   `examples/family/contracts/FC04-nft-mint-one-shot/cabol/ref.cabol`, accepted
   precedents CU-084 `.cabol` (pilot) and CU-104 `.cabol` (W3 sibling).
8. Precedent verdicts read from their dossiers: w1-r1/CU-001-…-cabol REVIEW.md →
   ACCEPT; w3-r1/CU-052, CU-104, CU-108 -cabol REVIEW.md → ACCEPT (a6_confirmed true).
9. Column audit of the artifact (awk): 170 col-7 `*` comment lines; Area-A lines
   (divisions/sections/01-levels) at col 8; all procedure sentences at col ≥ 12; 17
   blank lines; zero free-format/tab violations — CBL-02 pass.
10. Lane-convention check: `grep -h "lane:" CU-001/CU-006/CU-048 …/*.cabol` →
    `w1-cu-0001-cabol`, `w2-cu-006-cabol`, `w3-cu-0048-cabol` — `w3-cu-0137-cabol`
    consistent.
11. `grep -n "MAP-OF" migration-ledger.json` → 17 hits, recorded as a required locked
    cabol feature; `src/parser/lexer.mll:334` tokenizes MAP-OF.

## What I did NOT check

- I did not run the other four language cells' parse commands (pascard/adabasic/karda/
  cardalog) — out of scope for this cabol-cell review; their VERIFICATION.md entries
  were read but not credited as proof.
- I did not verify the "serializers emit no empty token maps" Plutus encoding claim
  from first principles (would require executing corpus/library code, which is
  forbidden) — see OB-2.
- I did not verify the "#151" issue reference (see OB-1); the underlying VALUE-width
  behavior is style-guide-pinned.
- I did not re-run the accepted precedents' parse gates or the FC00-FC07 set; the style
  guide's 2026-09-22 verification of those was taken as authority as the rubric directs.
- I did not evaluate the unit's cross-language posture reconciliation (CBL-29,
  cabol-vs-pascard net-relation difference) — controller-owned, per unit, outside this
  per-artifact verdict.
- I did not build anything (per the review constraints); the existing
  `_build/install/default/bin/cabol` binary was used as-is and ran without staleness
  symptoms.

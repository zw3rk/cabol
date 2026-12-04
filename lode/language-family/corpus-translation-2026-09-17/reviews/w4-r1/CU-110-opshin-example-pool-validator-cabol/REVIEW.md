# REVIEW — CU-110-opshin-example-pool-validator × cabol (W4 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per rubric §5/A6: a6_confirmed = true and the pre-lock route rejects)
- **Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-28; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W4 review round 1 (campaign plan T-21).
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.cabol
- **Corpus source:** OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae, examples/smart_contracts/pool_validator.py (CC-0110, MIT), read in full (130 lines).

## Verdict header

ACCEPT — zero blocking findings across the six rubric classes; four non-blocking
observations recorded below (O1 route/spec debt, O2–O4 companion-wording nits).
The artifact may be recorded accepted-pending-route.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (locked fixture LOCK, formal grammar doc, style guide
CBL-01..CBL-30, and accepted campaign precedent — evidence per form below);
(b) the parse failure is reproduced by this review and logged in the unit's
VERIFICATION.md (evidence in check C3). The first rejected form is
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` at line 240 col 36 (`Error: Unknown
keyword '0'`) — the identical form and failure signature as the locked fixture
at test/family/locked_fc01/family_vesting_claim.cabol:10:36 (style-guide §A6
caveat, verified 2026-09-22).

## Class 1 — Fidelity (blocking): PASS

Source read in full; every policy-bearing element traced:

- fee_den = 1000 (source :36) → WS-FEE-DEN VALUE 1000 / WS-FEE-DEN-SQ VALUE
  1000000 (artifact :163-164). 1000² = 10⁶ correct.
- get_diff = max(new−old, 0) (:29-33) → inlined twice in CHECK-SWAP
  (:512-521): `IF WS-OUT-A IS GREATER THAN WS-IN-A / COMPUTE WS-DIFF-A =
  WS-OUT-A - WS-IN-A / ELSE MOVE 0 TO WS-DIFF-A`. Exact.
- check_swap (:39-48): `fee_den²·old_a·old_b <= (new_a·fee_den − diff_a·fee_num)·
  (new_b·fee_den − diff_b·fee_num)` → :522-533 term-by-term
  (WS-SWAP-LHS/TERM/SUB/LEG ×2, WS-SWAP-RHS), accept iff LHS <= RHS
  (`IF WS-SWAP-LHS IS GREATER THAN WS-SWAP-RHS → REJECT`). fee_num = swap_fee
  rendered as WS-IN-SWAP-FEE; sound because swap_fee immutability (:431-433)
  is enforced before the EVALUATE. Exact.
- Redeemer ints Swap=0/Deposit=1/Withdraw=2 (:13-15) + "Invalid redeemer"
  (:129-130) → `EVALUATE REDEEMER WHEN 1 … WHEN 2 … WHEN 0 … WHEN OTHER REJECT
  "INVALID REDEEMER"` (:438-478). Exact, WHEN OTHER present.
- 6-field datum ABI (:68-71, :89-96) → SPENDING-DATUM USAGE DATA TAG 0 OPTIONAL
  with six typed 04 fields (:277-283); out-datum read via
  read-output-datum-field-{data,bytes,int} indices 0-5 (:372-383).
- new_minted_lp = quantity_of(tx.mint, lp_token, pool_nft.name) (:74) →
  `CALL "value-of-mint-asset" USING LP-TOKEN OF SPENDING-DATUM WS-NFT-NAME`
  (:347-349). Verified the lowering defaults to integer 0 on missing keys
  (src/cps/transform_v3_helpers.ml, value_of_asset_lookup uses zero_term
  defaults) — exactly quantity_of (:22-26), negative on burn.
- in/out reserves (:76-80) → sum-input/output-value-at-script folds for
  (A-SYM,A-NAME) and (B-SYM,B-NAME) (:355-366); exact under the census pinning.
- Inline out-datum requirement (:82-88) → verified the probe enforces the
  inline wrapper: read_output_datum_field_lookup (transform_v3_helpers.ml:4699+)
  requires datum Constr tag 2 and errors "matched output lacks inline datum"
  otherwise — the banner's step-6 claim is exact.
- Input pool-NFT == 1 (:98) and own-output-NFT == 1 (:51-56) → folds + checks
  (:390-401).
- Five immutability legs (:101-105) → data-equals ×3 (:409-426),
  FUNCTION EQUALS-BYTES on LP-TOKEN (:427-430), integer equality on SWAP-FEE
  (:431-433).
- Deposit (:107-112): continuity CHECK-LP-CONTINUITY (:484-492) = source :108;
  `new_minted_lp > 0` → reject iff `<= 0` (:445-448) = :109; bound
  out_minted² <= out_a·out_b → CHECK-PRODUCT-BOUND (:494-501) = :110-112.
- Withdraw (:113-118): same continuity (:454), reject iff `>= 0` (:455-458)
  = :115, same bound (:459).
- Swap (:119-128): LP supply frozen (:465-469) = :120; nothing minted
  (:470-473) = :121; CHECK-SWAP (:474) = :122-128.
- Non-Spending purpose rejection (:62-65) → the TAG 1 SPENDING-INFO linkage
  decode (LD-C3 mapping, the campaign's CU-112 boundary convention).

Deviations, every one recorded in both banner (:96-146) and LIMITATIONS.md
(cabol section): own-output/own-input identification address-keyed via census
== 1 (stronger, :9-11 LIMITATIONS); witness/hash input datum (weaker, :12);
reference-script leg not restated — verified the shipped CALL table
(src/cps/transform.ml:3608-3657) has no output reference-script probe
(fail-open corner, :13); missing-asset corners fail-open (:14); S9(18)
ceiling (:15); LP-TOKEN exact-28-byte decode + PIC X(32) names (:16);
WS-OWN-HASH placeholder total-while-unresolved (:17); net acceptance relation
"neither uniformly weaker nor stronger" (:20) — accurate per my trace. No
silent simplification found. Purpose preserved: spending (A9).

## Class 2 — Surface legality (blocking): PASS (observation O1)

- Locked tagged LINKAGE, FILLER×16 TxInfo, TAG 0/1, OPTIONAL, PIC X(32)
  USAGE BYTE-STRING TX-ID, USAGE INTEGER — LOCK:10-43 verbatim shapes;
  16 FILLER slots match LOCK's field count; all-FILLER TxInfo has the accepted
  CU-213/CU-088 precedent (verified: 16 FILLER, no typed slots).
- `02 REDEEMER USAGE INTEGER.` — CU-107:110 (accepted w3-r1).
- `04 LP-TOKEN PIC X(28) USAGE BYTE-STRING` under OPTIONAL datum — corpus-wide
  precedent (CU-005:108, CU-012:235, CU-021:97, …); `04 MINTED-LP USAGE
  INTEGER` under OPTIONAL — CU-106:204.
- All 10 distinct CALL names present in the dispatch table
  (src/cps/transform.ml:3609-3644: value-of-mint-asset :3611,
  count-tx-inputs/-outputs-at-script :3616/:3618, sum-input/-output-value-at-script
  :3617/:3625, read-output-datum-field-{int,bytes,data} :3626-3628,
  data-constr-field-bytes :3642, data-equals :3644); arities verified against
  the lowerings (2/1/1/3/3/2/2/2/2/2 + RETURNING).
- Qualified LINKAGE operands and integer literals in CALL USING —
  parser.mly:2059 `call_using_clause: USING params = nonempty_list(operand)`;
  operand includes OpQualified and OpInteger (parser.mly:2157+);
  lift_operand_to_data handles OpQualified (src/cps/transform_expr.ml:1781+,
  Field_resolver.resolve_qualified_field). The lane's flagged uncertainty is
  resolved statically in the affirmative.
- MOVE (parser.mly:1747), COMPUTE (parser.mly:1796; grammar doc :143; 27
  prior artifacts), EVALUATE…WHEN n…WHEN OTHER (parser.mly:1617-1673,
  value_or_condition → operand → OpInteger; CU-107:131-156), PERFORM paragraph
  (parser.mly:1680), FUNCTION EQUALS-BYTES (grammar doc :210; CU-106:259),
  word relationals IS NOT EQUAL TO / IS GREATER THAN (parser.mly:2124-2142).
- No SCRIPT-PURPOSE sentence (correct for a tagged-LINKAGE artifact, CBL-04;
  the single grep hit is a banner comment citing the rule); no v3-pragma mint
  forms (spending unit, n/a); no cross-language leakage (C-family operators
  appear only inside banner comments quoting Python semantics); no COPY/
  import/embedded UPLC (CBL-24).

**O1 (non-blocking, controller/substrate action):** `IS LESS THAN OR EQUAL
TO` (:445) and `IS GREATER THAN OR EQUAL TO` (:455) are sanctioned by the
written formal grammar (docs/CABOL - Formal Grammar Specification.md:174-175)
and used by six accepted artifacts (CU-011, CU-012, CU-030, CU-089, CU-210,
CU-211 — acceptance confirmed in corpus-idiomatic/cardano-2026-08-29/
review-log.jsonl), but the implemented comparison_op (parser.mly:2124-2142)
has no `OR EQUAL` production — I parse-tested CU-089/CU-210/CU-012/CU-030 and
all fail earlier on locked forms, so the form is mechanically undemonstrated.
Not invented syntax; per A6 the artifact must not be weakened to the
implemented subset. Post-lock, the route needs the spec's production added or
≥7 artifacts will fail past their TAG 0 lines. Flagging as route-vs-spec debt,
not an artifact defect.

## Class 3 — Idiomaticity (quality): PASS

Conforms to CBL-01..CBL-30 (four divisions :148-285, END CONTRACT :535;
columns — Area A verified at :13-16/:148-153/:238/:285-286/:484/:494/:503/:535,
comments col 7 throughout; provenance banner :1-12 with every A1 field;
verb-noun paragraphs VALIDATE-POOL/CHECK-LP-CONTINUITY/CHECK-PRODUCT-BOUND/
CHECK-SWAP; WS- prefixes on all scratch; S9(18) COMP-5 amounts, PIC X(28)
hashes, PIC X(32) tx-ids/names; 18 distinct REJECT literals; ACCEPT last).
The census-then-probe construction, banner-documented datum ABI and EVALUATE
dispatch read exactly like the accepted CU-213/CU-106/CU-107 family — no
deviation from accepted precedent without justification. No rewrite
suggestions.

## Class 4 — Honesty (blocking): PASS (nits O2-O4)

Every testable SOURCE.md/LIMITATIONS.md claim audited; none credited as proof
(bias control §9 honored — verdict formed from artifact + source + authorities
before reading the companions' uncertainty notes):

- sha256 pins: artifact 478b7714…ee5c and source 8fa5826a…41c7 both verified
  by my own shasum runs (C1, C2).
- Structural census claims (LIMITATIONS:22): zero tabs ✓; IF/END-IF 19/19 ✓;
  EVALUATE 1/1 ✓; 18 REJECT literals all distinct ✓; divisions in order ✓;
  all CALL names in the dispatch table ✓ (24 CALL statements / 10 names).
- Parse record (VERIFICATION.md): reproduced exactly (C3).
- Net acceptance relation: accurate per the class-1 trace.

**O2 (wording):** LIMITATIONS:22 says the two >72-col lines "byte-match
accepted precedents (CU-104:6, CU-088:12)". Line 12 is byte-identical to
CU-088:12 (md5 e4975880… both); line 6 matches CU-104:6 in shape, length (87
chars) and columns but not bytes — the sha256 hex necessarily differs between
units. Overstated by one word for that line; no fidelity impact.
**O3 (typo):** LIMITATIONS:18 "check_split rendered as named paragraphs" —
the source function is check_swap; the artifact spells CHECK-SWAP correctly.
**O4 (wording):** LIMITATIONS:22 "all 24 CALL names" — 24 CALL statements
over 10 distinct names; and the cited table range :3610-3643 is off by a few
lines (table spans :3608-3657). Substance correct.

## Class 5 — License/provenance (blocking): PASS

Header (:1-12) carries unit-id, corpus-row CC-0110, repo OpShin/opshin, pin
870817746fec…, path, source sha256 (verified), license MIT (matches corpus
row; permissive, no A8 issue), base-commit 2c2700dcc… (matches campaign pin),
date 2026-09-28, lane w4-cu-0110-cabol (unit-based, CBL-30(2)). Reviewer
field reads `queued (a senior review is pending; you never self-accept)` —
correct for a round-1 artifact not yet through an earlier review; matches
CU-088:12 byte-for-byte.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command (`dune exec cabol -- parse <artifact>`,
executed via the install binary), exit 1, mechanical state
parse-rejected-route-prelock, and the first diagnostic line. I reproduced the
gate independently: same binary, exit 1, and the recorded diagnostic is an
exact 200-character prefix of the reproduced 278-character first line
(verified programmatically). Failure mode = locked `USAGE DATA TAG 0`
(`Error: Unknown keyword '0'`), identical signature to LOCK:10:36.

## Checks run (all executed this review, from /Users/angerman/Projects/zw3rk/cabol)

- C1 `shasum -a 256 <artifact>` → 478b7714e264fd29019be1a38d0014258ac54afc17d97c582a7c36de756ee5ec (matches ask).
- C2 `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/pool_validator.py` → 8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7 (matches pin; file read in full).
- C3 `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.cabol` → exit 1; first line `examples/…/CU-110-…cabol:240:36: examples/…/CU-110-…cabol:240:36: Syntax error`; `Error: Unknown keyword '0'` at line 240 (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`).
- C4 Read src/cps/transform.ml:3590-3657 (CALL dispatch table) — all 10 names present.
- C5 Read lowerings: value_of_mint_asset (transform.ml:2719+), count_tx_inputs_at_script (:2805+), data_constr_field_* (:2964+), data_equals (:3013+), read_output_datum_field_* (:3279+, :3372+, :3396+), sum_input_value_at_script (:3424+); read transform_v3_helpers.ml read_output_datum_field_lookup (:4699+, inline-datum enforcement) and value_of_asset_lookup (zero defaults).
- C6 Read src/parser/parser.mly rules: operand/call_using_clause/comparison_op/evaluate/when/move/compute (lines 2059, 2076-2142, 1617-1673, 1734-1760, 1796+).
- C7 Read src/cps/transform_expr.ml:1775-1825 (lift_operand_to_data / OpQualified).
- C8 Structural sweeps on the artifact (grep/awk): tabs 0; IF 19 / END-IF 19; EVALUATE 1 / END-EVALUATE 1; REJECT BECAUSE 18, all literals distinct; CALL 24 statements / 10 names; TX-INFO 16 FILLER; >72-col lines exactly 2 (:6 87 chars, :12 76 chars); Area-A col-8 starts; col-7 comments; no SCRIPT-PURPOSE sentence; forbidden-syntax sweep clean in code.
- C9 md5 comparison: artifact:12 ≡ CU-088:12 (e4975880…); artifact:6 vs CU-104:6 same shape/length, different bytes (sha hex).
- C10 Precedent reads: CU-106/CU-107/CU-213/CU-088/CU-104 .cabol idioms; acceptance status from corpus-idiomatic/cardano-2026-08-29/review-log.jsonl (read-only).
- C11 Parse spot-tests on CU-089/CU-210/CU-012/CU-030 (OR EQUAL precedents) — all exit 1 on earlier locked forms.
- C12 Read VERIFICATION.md, SOURCE.md, LIMITATIONS.md; audited every cabol-section claim.

## What I did NOT check

- On-chain/runtime behavior: no UPLC execution, no pluc run, no resource
  measurement — the campaign's mechanical gate is parse-only.
- Full compile beyond parse (dune build/make forbidden for this review; the
  pre-lock route rejects at parse anyway).
- Arithmetic behavior beyond the S9(18) COMP-5 ceiling — unverifiable by
  construction; recorded by the lane and not credited.
- The unit's other four language artifacts (.pascard/.abas/.karda/.clog) and
  their LIMITATIONS sections — out of scope for this per-artifact review
  (read for context only, no claim audited).
- The controller-side provenance census ("90/90 provenance_ok") — only the
  cabol cell's pin was independently re-verified (C2).
- Waves/W4-selection.md and the campaign ledger write path — not needed for
  the verdict; no ledger was modified (read-only on review-log.jsonl).
- Corpus code was never executed; the corpus tree was only read.

## Findings summary

- F-1..F-4 = observations O1 (route lacks the grammar doc's `OR EQUAL`
  relationals — substrate debt, affects ≥7 artifacts, no artifact change
  demanded per A6), O2 (LIMITATIONS "byte-match" overstates the sha256-line
  match vs CU-104:6), O3 (LIMITATIONS:18 "check_split" typo for check_swap),
  O4 ("24 CALL names" wording / table line-range off by a few lines). None
  blocking; none require a revise round for this artifact.

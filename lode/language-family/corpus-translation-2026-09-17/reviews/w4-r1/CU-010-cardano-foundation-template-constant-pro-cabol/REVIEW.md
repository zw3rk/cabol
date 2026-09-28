# REVIEW — CU-010-cardano-foundation-template-constant-pro × cabol (W4 round 1)

- **Verdict: ACCEPT** (a6_confirmed = true → recordable as accepted-pending-route)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-28. **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Wave:** W4 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.cabol`
- **Source of record:** `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/constant-product-amm/fullstack/scalus/AmmValidator.scala` (CC-0010, MIT), read in full (213 lines).

## Verdict summary

| # | Class | Result |
|---|---|---|
| 1 | Fidelity (blocking) | **PASS** — every policy leg traced exact; all gaps recorded |
| 2 | Surface legality (blocking) | **PASS** — every form authority-sanctioned |
| 3 | Idiomaticity (quality) | **PASS** — two non-blocking notes (N-1, N-2) |
| 4 | Honesty (blocking) | **PASS** — every testable companion claim verified true |
| 5 | License/provenance (blocking) | **PASS** — header complete and correct |
| 6 | Parse evidence (blocking) | **PASS** — gate reproduced: exit 1, 241:36, `Unknown keyword '0'` |

Zero blocking findings; ACCEPT. The parse failure is the locked-surface A6 posture
(the same `USAGE DATA TAG 0` line LOCK itself fails on), reproduced below.

## Class 1 — Fidelity: PASS

Source walked leg-by-leg against the artifact (source line → artifact line):

- Datum presence `d.getOrFail("Pool datum missing")` (:100) → `IF POOL-DATUM IS OMITTED
  REJECT BECAUSE "POOL DATUM MISSING"` (artifact 280-282). De Morgan-exact guards throughout.
- Unique continuation output (:57-63) → count-probe census with `< 1` / `> 1` rejects
  carrying the source's two messages (artifact 288-295).
- Continuation datum read (:51-54, :101-102) → three `read-output-datum-field-int`
  probes at indices 0/1/2 (artifact 301-306); the probe's inline-datum assert is the
  source's `OutputDatum.OutputDatum`-only match (verified at base pin, see checks).
- Redeemer dispatch (:104-111, enum :36-39) → `EVALUATE MATCHING REDEEMER` with
  `WHEN CONSTR 0/1/2` binds + `WHEN OTHER` reject (artifact 312-321). Scalus encodes
  sum types as Constr with constructor index as tag — Deposit=0, Redeem=1, Swap=2 —
  verified in the vendored scalus `Data.scala:27` at pin ea3f939bdc3b.
- Deposit (:126-152): positivity (:133) → 330-333; ratio `x0*r1 == x1*r0` (:138) →
  349-353; `lp0 = x0*lpSupply/r0`, `lp1 = x1*lpSupply/r1`, `min` (:139-141) → 354-362;
  zero-LP reject (:144) → 366-368; expected datum r0+x0/r1+x1/lp+mint (:146-151) →
  372-383. Initial-mint sqrt (:136) fails closed with the recorded CBL-28(b) gap
  (see Class 4 — gap verified real: no sqrt intrinsic in the base-pin catalogue).
- Redeem (:154-176): `lp > 0` (:164) → 390-392; `lp <= lpSupply` (:165) → 393-395;
  pro-rata `lp*r0/lpSupply`, `lp*r1/lpSupply` (:167-168) → 399-402; expected datum
  r0−out0/r1−out1/lpSupply−lp (:170-175) → 406-417.
- Swap (:178-208): amountIn > 0 (:191) → 432-434; Boolean t0In decode → tag probe with
  `> 1` rejected (artifact 440-444; scalus `Data.scala:30`: Boolean = Constr 0 false /
  Constr 1 true — the `IS EQUAL TO 1` arm is exactly `t0In`); fee curve
  `out = rOther*dxAdj/(rIn*feeDen+dxAdj)`, `(r0+in, r1−out)` / `(r0−out, r1+in)`
  (:193-201) → 450-466 verbatim per branch; slippage `amountOut >= minAmountOut`
  (:203) → 471-473 (negation-exact); invariant `newR0*newR1 >= r0*r1` (:204) →
  474-478 (negation-exact); LP unchanged (:206-207) → 483-494.
- Reserve binding (:116-123, after the handlers as in `spend`) → `PERFORM
  CHECK-RESERVE-BINDING` after the EVALUATE, before `ACCEPT.` (artifact 322-323,
  496-515); `sum-output-value-at-script` under the count==1 census is exactly the
  single output's `quantityOf` (base-pin semantics verified).
- Dual-purpose subject: the source object is spend+mint (:41-48). The artifact renders
  the spending subject and records the minting endpoint (:66-86) as the dropped
  alternative — banner 33-52 and LIMITATIONS.md:9-10, including the system
  consequence (no LP can ever mint/burn → Deposit/Redeem cannot complete; Swap live)
  and "its leg is recorded here, not silenced". Per the review instruction for
  dual-purpose sources, the recording is judged and is thorough and truthful. LD-C3
  ("One inline, tagged LINKAGE record with ordered positional fields" — Phase 8
  authority, extracted below) and CBL-04 sanction the one-ScriptInfo boundary that
  forces the choice.
- Net acceptance relation stated (banner 130-150; LIMITATIONS.md:10) with the
  weaker/stronger corners enumerated — CBL-28's requirement met.

No silent simplification found; no policy literal, branch, or operator missing,
altered, or inverted.

## Class 2 — Surface legality: PASS

- Locked tagged LINKAGE is verbatim the LOCK shape: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
  / `02 TX-INFO USAGE DATA TAG 0.` with all sixteen TxInfo slots as `FILLER USAGE DATA.`
  + `*>` comments in LOCK's exact positional order (artifact 241-258 vs LOCK:10-29);
  `02 REDEEMER USAGE DATA.` (262, LOCK:31); `02 SPENDING-INFO USAGE DATA TAG 1.` with
  `SPENDING-REF USAGE DATA TAG 0` / `PIC X(32) USAGE BYTE-STRING` / `USAGE INTEGER`
  (265-267, LOCK:34-37); `USAGE DATA TAG 0 OPTIONAL` datum with INTEGER children
  (269-272, LOCK:40-43). No `SCRIPT-PURPOSE.` statement (grep: comment mentions only,
  lines 42/68) — correct under CBL-04/LD-C3 for a tagged-linkage artifact.
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE.` — FC05
  ref.cabol:68-88 form; bind groups declared in WORKING-STORAGE per CBL-15
  (artifact 196-210), the verbatim CU-012 pattern (CU-012 `.cabol:180-190, 255-258`).
- All four CALL spellings exist in the base-pin dispatch table with matching arities:
  `git show 2c2700dcc:src/cps/transform.ml` → `("count-tx-outputs-at-script", …)` :3575,
  `("sum-output-value-at-script", …)` :3582, `("read-output-datum-field-int", …)` :3583,
  `("data-constr-tag", …)` :3597; `read-output-datum-field-int` requires an
  integer-literal field index — the artifact uses literals 0/1/2 (301-306). No
  FC04-minting-form + v3-pragma composition exists in this artifact (no
  MintsExactlyOne/AuthoritySpent/SCRIPT-PURPOSE at all).
- `COMPUTE` / `MOVE` are grammar §5 statements (`docs/CABOL - Formal Grammar
  Specification.md:140,143`); qualified operands `R0 OF POOL-DATUM` inside arithmetic
  are grammar §6 (`<operand> ::= <identifier> [<qualified-reference>] …` :183);
  compound `IF … OR …` is `<condition> ( AND | OR ) <condition>` :168; word
  relational operators per CBL-13.
- PIC conventions: `PIC X(28)`/`PIC X(32)` for hashes/names and `PIC S9(18) USAGE
  COMP-5` for amounts (CBL-22); `VALUE SPACES` placeholders are the CBL-30(3)
  sanctioned spelling, attested at CU-020 `.cabol:151` (X(28)) and CU-113
  `.cabol:151-152` (X(28)+X(32)).
- Bare `05 SW-T0-IN USAGE DATA.` WORKING-STORAGE leaf — CU-012 precedent
  (`.cabol:184,188-189` opaque Data binds).
- Structure: four divisions in order, `END CONTRACT CU-010-CONSTANT-PRODUCT-AMM.`
  matching CONTRACT-ID (CBL-01/CBL-20); `COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-05);
  `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45); distinct REJECT literals,
  `ACCEPT.` last (CBL-07). No invented syntax, no cross-language leakage, no embedded
  UPLC, no imports (CBL-24).

Route behavior is not the legality test (A6): the parse rejects at the first locked
tagged LINKAGE line — evidence, not a defect, per the style guide's own LOCK result
(exit 1, `Unknown keyword '0'` at 10:36).

## Class 3 — Idiomaticity: PASS (two non-blocking notes)

Reads like FC05/CU-012: banner documents the Constr tags before the dispatch
(CBL-15), numbered policy-step comments (CBL-23/FC04), verb-noun paragraphs
(VALIDATE-POOL-SPEND, HANDLE-*, CHECK-RESERVE-BINDING), WS- scratch prefix (CBL-21),
probes in the CU-020 idiom with the disclosed hash placeholder.

- **N-1 (note):** qualified operands inside `COMPUTE` (e.g. `COMPUTE WS-DP-LHS =
  DP-X0 * R1 OF POOL-DATUM`, artifact 349) are grammar-legal (§6:183) but no accepted
  prior artifact computes on qualified operands (CU-012 used them in conditions;
  CU-013/CU-157 in EVALUATE/IF subjects only) — the lane itself flagged this. I judge
  it acceptable (CBL-12 sanctions OF-qualification; the alternative MOVE-then-COMPUTE
  staging would add ~12 scratch items for zero clarity). No rewrite demanded.
- **N-2 (note):** `purpose: spending+minting` matches the accepted cabol-lane
  precedent exactly (CU-008 `.cabol:8`, CU-012 `.cabol:8`), and the subject choice is
  disclosed in the banner — consistent conventions maintained.

## Class 4 — Honesty: PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (cabol section) was audited:

- Textual self-check claims all reproduced: 12 header tokens in order (artifact 1-12);
  col-7 comments / col-8 levels / col-12 sentences (awk audit clean); IF 27 / END-IF 27
  (grep counts 27/27); EVALUATE MATCHING 1 / END-EVALUATE 1; CONTRACT-ID/END match;
  no tabs (tabcount=0); lines ≤ 80 except line 6 (87 chars, the sha256 banner) — and
  CU-020's own line 6 is also 87 chars, the exact disclosed precedent.
- "No sqrt intrinsic in the locked catalogue" — verified: full base-pin builtin table
  inspected (extract quoted in checks); no sqrt/isqrt entry.
- "No own-script-hash binding on the spending subject" — verified: the base-pin
  catalogue's hash-taking probes all take the hash as an operand; no own-hash builtin.
- Probe semantics claims (payment-credential census, inline-datum assert, first-output
  field read) — verified verbatim from the base pin's transform.ml docstrings.
- Scalus isqrt citation ("vendored scalus ea3f939bdc3b Math.scala:142-148, Babylonian")
  — verified: `repositories/scalus3/scalus/ea3f939bdc3b/.../prelude/Math.scala:142`
  is `def sqrt(radicand: BigInt): BigInt` calling `sqrtBabylonian`.
- "CU-084 round-1 #151" (compiler rejects a VALUE literal narrower than the PIC width)
  — verified: pilot-r1 CU-084-cabol REVIEW.md:58 records commit d51586f8a
  "feat(transform): #151 — warn when VALUE literal width ≠ PIC X(N)" as an ancestor
  of the base pin; CBL-30(3) documents the `VALUE SPACES` resolution as the DO form.
- "CU-040 round-1 F-1" (probe CALL table as expressibility basis) — verified: the
  w1-r1 CU-040-cabol dossier's F-1 is exactly the expressibility-vs-catalogue finding.
- Lane uncertainty disclosures are honest and were resolved by this review: the
  working-tree transform.ml reading matches the base pin identically (spellings and
  semantics), so that admission is moot; qualified COMPUTE operands are grammar-legal
  (N-1).
- VERIFICATION.md cabol entry (command via _build binary, exit 1, state
  parse-rejected-route-prelock, diagnostic at 241:36) — reproduced exactly (below).
  The recorded diagnostic string is a path-prefix truncation of the true doubled-path
  first line; the file:line it pins is correct. Truthful, not fabricated.
- Net acceptance relation present and accurate (stronger on initial-deposit and
  unconfigured-fee corners, weaker on staking-credential/arity corners, total on the
  minting subject) — matches my own leg-by-leg derivation.

## Class 5 — License/provenance: PASS

Artifact header lines 1-12 carry all A1 fields: unit-id, corpus-row CC-0010,
source-repo, source-commit cbc86fc5…, source-path, source-sha256, license MIT,
purpose, base-commit 2c2700dcc…, date 2026-09-28, lane `w4-cu-0010-cabol`,
reviewer `queued` — correct for a first-round artifact (no earlier round). Lane id
follows the accepted wave convention (`w1-cu-0040-cabol`, `w2-cu-012-cabol`,
`w3-cu-0020-cabol` observed). SOURCE.md carries the same provenance, matches the
artifact's purpose string, and its sha256 claim matches my hash. MIT license — no
GPL/AGPL hygiene issue. DATE-WRITTEN matches the date field.

## Class 6 — Parse evidence: PASS — reproduced

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.cabol
```

Output (verbatim head): `…CU-010-…-pro.cabol:241:36: …cabol:241:36: Syntax error`
with source frame `241 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` and
`Error: Unknown keyword '0'` — **exit 1**, matching VERIFICATION.md's recorded
exit/state/diagnostic-location, and matching the style guide's LOCK baseline (same
error at its line 10:36). Line 241 is the artifact's first locked tagged-LINKAGE
form. A6 determination: every locked-surface form in the artifact is
authority-sanctioned (Class 2) AND the parse failure is reproduced and logged →
**a6_confirmed = true**.

## Checks run (all executed in this review)

1. `shasum -a 256` artifact → `12109e734a9594c971531a63209dbb29739e3f87c1a0cac2a5de88a97ee88bf7` (matches ask); source → `9ba46ada5205af7ad6c2ccbd32b5e6974009a2b45ffce174514113d099b7320d` (matches ask).
2. Full reads: AmmValidator.scala (213 lines), artifact (517 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, locked fixture family_vesting_claim.cabol.
3. Parse reproduction above (exit 1, 241:36, `Unknown keyword '0'`).
4. `git show 2c2700dcc…:src/cps/transform.ml` — four CALL spellings at :3575/:3582/:3583/:3597; full builtin catalogue extract (no sqrt, no own-script-hash); probe docstrings (payment-credential match :3039-3055, aggregate :3190-3230, first-output inline-datum field read :3230-3260).
5. Grammar §5/§6 (COMPUTE :143, MOVE :140, qualified operand :183, AND/OR :168).
6. Phase 8 authority LD-C3 text extracted: "One inline, tagged LINKAGE record with ordered positional fields".
7. Precedent greps: COMPUTE in accepted CU-007/008/023/024/039/053; `count-tx-outputs-at-script` in 29 accepted artifacts; `read-output-datum-field-int` in 14; `sum-output-value-at-script` in CU-007/008/011/013; `data-constr-tag` in CU-016/024/040/050; CU-012 bind groups + `USAGE DATA` WS leaves; CU-020 `WS-PRODUCT-HASH PIC X(28) VALUE SPACES` + 87-char banner line; CU-113 X(32) VALUE SPACES; purpose `spending+minting` at CU-008/CU-012 `.cabol:8`; wave lane spellings.
8. Mechanical style audit (awk/grep): tabs 0, trailing whitespace 0, >80 cols only line 6 (87), IF/END-IF 27/27, EVALUATE 1/1, column discipline clean.
9. Vendored scalus at pin ea3f939bdc3b: Math.scala:142 `def sqrt` → sqrtBabylonian; Data.scala:27-30 (sum-type tag = constructor index; Boolean = Constr 0/1).
10. Dossier citations: pilot-r1 CU-084-cabol REVIEW.md (#151, commit d51586f8a ancestor of base pin); w1-r1 CU-040-cabal REVIEW.md (F-1).

## What I did NOT check

- Route acceptance of anything after line 241: the pre-lock parser halts at the first
  locked LINKAGE form, so PROCEDURE forms were judged by sanction (grammar + FC05 +
  CU-012 + base-pin dispatch table), not by route — the A6 law's intended posture.
  No build was run (ask forbids dune/make).
- The compiler's #151 VALUE-width rejection was not re-executed (would require
  writing test files, outside my write law); credited to the pilot-r1 dossier
  evidence and CBL-30(3).
- Sibling-language artifacts in the unit (.abas/.clog/.karda/.pascard) — other cells'
  reviews; cross-language subject-choice reconciliation is controller-owned.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — not read, per the hard law.
- Generated-UPLC execution semantics — no execution permitted; parity was judged at
  the source-text level plus the base-pin transform semantics.
- Scalus FromData macro expansion was not re-derived from its Scala implementation;
  the tag/Boolean encodings were taken from the vendored library's own Data.scala
  documentation (pin ea3f939bdc3b), which is the library's normative encoding note.

## Findings

None blocking. Non-blocking notes: N-1 (qualified operands in COMPUTE —
grammar-sanctioned, precedent-thin, honestly flagged by the lane; accepted as-is),
N-2 (none — purpose/lane conventions confirmed consistent). VERIFICATION.md's
truncated diagnostic string and the CBL-29 citation nuance (CBL-29 proper governs
contract-free rows; the operative sanction here is LD-C3 + CBL-04 + the CU-020/CU-012
dual-purpose idiom, which the artifact also cites) are recorded as observations, not
findings.

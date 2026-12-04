# Senior review — CU-010-cardano-foundation-template-constant-pro × adabasic (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — the route rejects the locked surface, reproduced below)
**a6_confirmed: true**
**Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-28; campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: `git cat-file -t` → commit); W4 review round 1 (campaign plan T-21).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.abas`
Source of record: `…/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/constant-product-amm/fullstack/scalus/AmmValidator.scala` (read in full, 213 lines)

## Verdict header line

`CU-010-cardano-foundation-template-constant-pro adabasic W4-r1 ACCEPT a6_confirmed=true (accepted-pending-route)`

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source is a dual-purpose Scalus AMM (spend endpoint owns all invariants, mint endpoint only binds the LP delta). Every policy-bearing element is either rendered or recorded:

- Redeeemer dispatch `Deposit(x0,x1)/Redeem(lp)/Swap(t0In,amountIn,minAmountOut)` (source :36-39, :104-111) → `SELECT CASE REDEEMER` with `CASE Deposit/Redeem/Swap` + `CASE ELSE` (artifact :75-107); the ELSE covers the source's redeemer decode failure (:95) — a real source behavior, correctly mapped.
- Datum decode with fail-on-missing/malformed (:100 `d.getOrFail(...).to[AmmDatum]`) → `DIM PoolState AS AmmDatum = Ctx.Datum` (artifact :73), the exact ABA-07 analogue; the mapping is stated at artifact :70-72.
- Deposit legs (:133 positivity; :135-144 sqrt initial LP / ratio / min; :146-151 datum transition) — cited accurately in the CASE comment (:77-83); `lpMinted > 0` (:144) is inside the cited range though not named — no policy content lost since the whole leg is gapped and the net relation is stated.
- Redeem legs (:164-175 `0 < lp <= lpSupply`, payouts, datum transition) — cited accurately (:86-90).
- Swap legs (:191-204 fee-adjusted quote `rOther*dx*feeN/(rIn*feeD+dx*feeN)`, slippage floor, `newR0*newR1 >= r0*r1` invariant) — the artifact's formula (:93-97) matches source :193-204; reserve-binding epilogue (:116-123) cited (:97-99).
- Mint endpoint (:66-86) — dual-purpose source translated to its expressible purpose (spending) with the minting side recorded as a gap (artifact :25-30, LIMITATIONS adabasic bullet 1). The rubric explicitly accepts this when honestly recorded; it is.
- AmmParams (:14-20) not relocated into the datum — ABA-24(3) default set aside with the CU-113 posture, disclosed in the artifact (:53-57) and LIMITATIONS (bullet 6). CU-113 (W3, `w3-cu-0113-adabasic`, same `purpose:` spelling) is the accepted precedent: "the three parameters are not relocated into a datum either … binding them would still leave the whole invariant unspellable" (CU-113 `.abas:39-42`). Deviation-from-default with recorded justification and precedent — not a finding.
- No expressible leg left unrendered: I checked every source leg for spellability with only `Ctx.Signers`/`Ctx.ValidityStart`/datum fields (the whole locked context, per LD-A3) — none exists; all remaining legs need redeemer payloads, arithmetic, outputs, or value lookups.
- No silent simplification: nothing accepts that the source would reject. Net relation honestly stated in LIMITATIONS: "artifact accepts nothing … strictly stronger (fail-closed, ABA-22 rung b); must not be deployed in the source's place" — the ABA-22-mandated sentence, correctly derived (reject-all is stronger than the source's conditional acceptance).
- Purpose never swapped. All 17 source line citations in the artifact were checked against the source and are accurate (:41-46, :66-86, :87-124, :14-20, :22-27, :36-39, :68-73, :82-84, :51-54, :57-63, :101, :116-123, :126-208, :133, :135-144, :146-151, :164-175, :191-204, :95, :100).

### 2. Surface legality (blocking) — PASS

Every form is sanctioned; nothing invented; no cross-language leakage:

- `CONTRACT FamilyConstantProductAmm` / `END CONTRACT` — ABA-01, fixture :1/:15.
- `TARGET PlutusV3` (undotted, locked spelling) — ABA-03/LD-A3; this is the line the pre-lock route rejects (see class 6) — expected locked-surface evidence, not a defect.
- `USES AmmDatumV1` + `DIM PoolState AS AmmDatum` — the exact fixture pattern (`USES VestingDatumV1` + `DIM … AS VestingDatum`, fixture :3/:7); the `<Type>V1` stand-in module is the universal campaign convention (surveyed: 60+ distinct `<X>V1` modules across all accepted `.abas` artifacts, e.g. CU-017 `EscrowDatumV1`).
- `VALIDATOR AmmPool` + indented `SPENDING CONTEXT Ctx` — ABA-04/LD-A3 (name has no ABI effect; disposition disclosed in LIMITATIONS).
- `SELECT CASE REDEEMER` / `CASE <Label>` / `CASE ELSE` / `END SELECT` — the LD-A4 supplemental control-flow example verbatim in shape (ledger `phase8-action-ledger.json` action LD-A4), ABA-12. CASE labels `Deposit/Redeem/Swap` are the source variant names — CU-017 precedent (labels `RecipientDeposit/CancelTrade/CompleteTrade` from its source).
- `REJECT "…"` with quoted messages — ABA-06.
- Apostrophe comments only — ABA-02/ABA-18; comment-block purity checked (lines 1-63: apostrophe lines + two blanks, nothing else).
- Absent by design and correctly so: no loops (ABA-13), no arithmetic (no fixture/LD-A3/LD-A4 sanction — verified by extracting LD-A3/LD-A4 from the Phase 8 ledger), no output/value access (ABA-08 confines context to `Ctx.Signers`/`Ctx.ValidityStart`), no redeemer payload binding (ABA-20 row 2), no `WITH`/`MATCH`/`TRANSACTION_*`/`Ctx.Tx.*`, no minting purpose (ABA-20 row 1 — the FC04 v3-pragma+mint composition hazard is not triggered; SPENDING only).

### 3. Idiomaticity (quality) — PASS

Reads like the canonical house style: it is the CU-017 shape (the ABA-22 DO precedent, r1 ACCEPT) applied to this source — one `REJECT` per inexpressible leg with the owed policy stated in a rationale comment per leg, plus `CASE ELSE`. Naming per ABA-17 (`Family<Unit><Phrase>` contract, PascalCase validator/local/context; datum fields R0/R1/LpSupply PascalCase vs source snake_case, per fixture `Beneficiary/Deadline`). Layout per ABA-18 (four-space indent per level — SELECT at 4, CASE bodies at 8, same as accepted CU-017; one statement per line; 0 tabs, 0 trailing whitespace, no CRLF — checked). The 63-line provenance/rationale comment block matches the accepted CU-113 house pattern for dual-purpose inexpressible units. No non-idiomatic-but-legal construct found; no rewrite suggestions.

### 4. Honesty (blocking) — PASS

Every auditable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md was tested:

- Hashes: artifact `d852a1b4…b8a02`, source `9ba46ada…7320d`, fixture `964b9604…49d9` — all re-hashed by me, all match (`shasum -a 256`). Matches SOURCE.md :9, the artifact header :6, and the ask.
- LIMITATIONS adabasic bullets 1-5 (mint gap, payload unreadability, no output access/iteration, no value lookup, no arithmetic/datum equality) — each verified against LD-A3/LD-A4 (no such sanction exists) and ABA-13/ABA-20.
- LIMITATIONS bullet 8 (net relation, strictly stronger) — correct: accepts nothing.
- VERIFICATION.md adabasic section (exit 1, `parse-rejected-route-prelock`, diagnostic `…abas:65:1: [ABAS-E2101] TARGET requires a dotted target nam`) — reproduced exactly by me (below).
- No overstated fidelity anywhere; the artifact understates and over-rejects, and says so ("this validator accepts nothing", "must not be deployed in the source's place", artifact :45-51).
- The lane's claimed static checks were not taken on trust; the properties they assert about the artifact's bytes were independently re-verified (tabs/trailing-WS/indent/comment form).

### 5. License/provenance (blocking) — PASS

Artifact header (:1-12) carries all A1 fields: unit-id, corpus-row CC-0010, source-repo, pinned commit, source-path, source-sha256 (verified), license MIT (matches corpus row; no GPL/AGPL hygiene issue), base-commit (matches campaign pin, commit exists), date 2026-09-28, lane `w4-cu-0010-adabasic`, `reviewer: queued` — correct for a first-round artifact (queued-plus-reviewer-id is only for artifacts already through an earlier round). SOURCE.md carries the same fields consistently. Header keys use the campaign's lowercase convention — universal across all ~97 accepted `.abas` artifacts surveyed (e.g. accepted CU-017 uses identical spellings), so the ABA-02 sketch's capitalized key forms are superseded by uniform campaign practice; all required fields are present, which is the class-5 test.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the gate (command shape, exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line). I reproduced it with the ask's exact command from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.abas
→ examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.abas:65:1: [ABAS-E2101] TARGET requires a dotted target name
→ EXIT=1
```

Line 65 is `TARGET PlutusV3` — the locked spelling (ABA-03/LD-A3); the pre-lock route demands a dotted target name. The rejected form is authority-sanctioned and the failure is reproduced and logged: this is the A5/A6 `accepted-pending-route` evidence, not a defect. (Binary present as symlink to `src/adabasic/adabasic_main.exe`, dated Sep 28; no build was run or needed.)

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is sanctioned by the locked fixture, the Phase 8 authority (LD-A3/LD-A4, extracted from `phase8-action-ledger.json`), and the style guide (ABA-01..ABA-24); (b) the parse failure is reproduced by me and logged in VERIFICATION.md.

## Checks run (all executed in this review)

1. `shasum -a 256` on artifact, corpus source, locked fixture — all three match their records.
2. `_build/install/default/bin/adabasic parse <artifact>` — exit 1, diagnostic reproduced verbatim (above).
3. Phase 8 ledger extraction of LD-A3/LD-A4 (`lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`) — sanctioned-form inventory; no arithmetic, output access, or redeemer-payload sanction exists.
4. Mechanical style: 0 tabs, 0 trailing whitespace, 0 CR chars, comment-block purity (lines 1-63), line lengths (max 81 = the sha256 header line, identical to accepted CU-017's line 6; adabasic guide fixes no column limit).
5. Convention surveys across all campaign `.abas` artifacts: lane ids (`wN-cu-NNNN-adabasic` universal, pilot ids retired), `<Type>V1` USES stand-ins (60+), purpose spellings (`spending/minting (dual-purpose; built as spending)` — 5 artifacts incl. W3 CU-113).
6. Precedent reads: CU-017 `.abas` in full (ABA-22 DO ladder), CU-113 `.abas` :1-60 (dual-purpose purpose spelling + no-relocation posture).
7. Source line-citation audit: all citations in the artifact checked against the 213-line source — accurate.
8. `git cat-file -t 2c2700dcc…` — base pin exists (read-only).

## What I did NOT check

- Schema/module resolution for `AmmDatumV1` at the base pin (requires builds — forbidden by the ask); taken as the campaign-wide stand-in convention, which the uniform `<X>V1` survey corroborates but does not prove per-module.
- The sibling-language artifacts in the unit (`.cabol`, `.pascard`, `.karda`, `.clog`) and the controller's cross-language reconciliation — out of scope for this per-artifact review.
- Semantic execution of the artifact (no route accepts locked-surface files at this base; the parse stops at line 65, so statements after TARGET are mechanically unvalidated — expected at this baseline, identical for the locked fixture itself).
- The lane's self-reported static checks as historical facts (not creditable per bias control); only their artifact-byte consequences were re-verified.

## Non-blocking notes (for the record, no action required)

- Deposit case comment cites `:135-144` but does not name the `lpMinted > 0` check at :144; the range covers it and the whole handler range is gapped in LIMITATIONS with the net relation stated — no policy content lost.
- Validator named `AmmPool` where the source object is `AmmValidator`; LD-A3 fixes no ABI meaning to the name and the choice is disclosed in LIMITATIONS. Consistent with CU-017's source-name-derived choice; acceptable either way.

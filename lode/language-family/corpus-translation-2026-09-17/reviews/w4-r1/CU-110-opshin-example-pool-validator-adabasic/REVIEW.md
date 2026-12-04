# Senior review — CU-110-opshin-example-pool-validator × adabasic (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — the route rejects the locked surface, reproduced below)
**a6_confirmed: true**
**Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-28; campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: `git cat-file -t` → commit, subject `review(stage0): accept finite R4 exit correction`); W4 review round 1 (campaign plan T-21).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.abas` (111 lines, read in full)
Corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/pool_validator.py` (read in full, 131 lines)
Style authorities applied: `sections/adabasic.md` (ABA-01..ABA-24), locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (hash re-verified), Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (LD-A3/LD-A4 forms grepped directly), accepted precedents CU-017 / CU-112 / CU-104 `.abas` and `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`.

## Verdict header line

`CU-110-opshin-example-pool-validator adabasic W4-r1 ACCEPT a6_confirmed=true (accepted-pending-route)`

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source is a single-UTxO DEX pool spending validator. Every policy-bearing element is either traced to an expressible boundary or recorded as a gap in `LIMITATIONS.md` (adabasic section, lines 43–59):

- Spending-purpose assert + `own_spent_utxo` (source :62–65) → `SPENDING CONTEXT Ctx` boundary (artifact :78), the accepted CU-112 mapping; recorded at LIMITATIONS :54.
- `resolve_datum_unsafe` 6-tuple decode (source :68–71) → `DIM PoolState AS PoolDatum = Ctx.Datum` (artifact :82) with rationale comment :79–81; recorded (LIMITATIONS :52 schema stand-in).
- Redeemer dispatch Swap=0 / Deposit=1 / Withdraw=2 + totality arm `assert False "Invalid redeemer"` (source :13–15, :107–130) → `SELECT CASE REDEEMER` three named legs + `CASE ELSE` REJECT "invalid redeemer" (artifact :84–108); the raw-int → symbolic-label ABI deviation is recorded (LIMITATIONS :51, ABA-20 redeemer row — accurate: the style guide's ABA-20 table attests no integer CASE-label or redeemer-value comparison).
- Gaps recorded, each with the exact source lines: `find_own_output` output scan (:51–56, :73; LIMITATIONS :43), output inline-datum read (:82–96; :44), value quantity lookups (:18–26, :76–80; :45), mint LP delta (:74; :46), own-input NFT==1 assert (:98; :47), NoScriptHash reference-script assert (:99–100; :48), five datum equalities (:101–105; :49), all leg arithmetic including `fee_den=1000`, `get_diff` max(0,new−old) and the exact `check_swap` inequality (:29–48, :107–128; :50).
- I verified every source-line citation in the artifact's comment block against the source file I read in full (:6–11 AssetClass, :13–15 redeemer ints, :36 fee_den, :46–48 check_swap formula as quoted, :51–56, :62–71, :74, :82–96, :98–105, :107–112, :113–118, :119–128, :129–130) — all correct, including the deposit/withdraw inequalities `out_minted² ≤ out_a·out_b`, the supply equation `minted + new == out_minted`, the delta signs (>0 / <0 / ==0) and the swap-leg "supply and delta unchanged" pair.
- Posture: reject-all with one REJECT message per leg — ABA-22 rung (b), correctly cited; the net-relation sentence is present and accurate ("artifact accepts nothing — strictly stronger than the source (fail-closed…); not deployable in the source's place", LIMITATIONS :53; artifact :59–63). Purpose preserved: header `purpose: spending`, SPENDING shell.
- No silent simplification found. The `resolve_datum_unsafe` datum-hash nuance recorded by the cabol/karda siblings is not in the adabasic section, but on a surface where every path rejects it has zero policy effect and the accepted CU-112 precedent maps `resolve_datum_unsafe` → `DIM` identically without it.

### 2. Surface legality (blocking) — PASS

The artifact's complete statement inventory (non-comment, non-blank lines) is 17 statements, artifact :73–110, each sanctioned:

- `CONTRACT FamilyOpshinPool` / `TARGET PlutusV3` / `USES PoolDatumV1` / `END CONTRACT` — fixture :1–3, :15 (ABA-01/ABA-03; module-naming follows the fixture's `VestingDatumV1` → type `VestingDatum` pattern). The `USES <X>DatumV1` campaign stand-in is established by the ACCEPTed CU-017 `.abas:29` (`USES EscrowDatumV1`, review-log ACCEPT 2026-09-23) and is disclosed in the artifact's schema note :65–71.
- `VALIDATOR Pool` / `    SPENDING CONTEXT Ctx` / `END VALIDATOR` — fixture :5–6, :14 (ABA-04; confirmed verbatim in PHASE8-DESIGN-ACTIONS.html: 3 hits `SPENDING CONTEXT Ctx`).
- `    DIM PoolState AS PoolDatum = Ctx.Datum` — fixture :7 shape (ABA-07; authority: 2 hits `DIM ClaimDatum AS VestingDatum = Ctx.Datum`).
- `SELECT CASE REDEEMER` / `CASE <PascalCase label>` ×3 / `CASE ELSE` / `END SELECT` / `REJECT "…"` ×4 — LD-A4 supplemental example, which I grepped directly in the Phase 8 HTML and reproduces exactly this shape (`SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`, plus "keeps an explicit CASE ELSE when totality requires it"); ABA-06/ABA-12.
- No pre-lock or invented forms: zero hits for dotted TARGET, `WITH`, `MATCH`/`WHEN`, `TRANSACTION_*`, `MINTING|CERTIFYING|REWARDING|VOTING|PROPOSING` context lines, `CONST`, `FUNCTION`, `FOR`/`WHILE`/`DO`, `GOTO`, `REM`, `*>`, `%`, `//` — grep returned nothing outside comments. Only context projection used is `Ctx.Datum` (the fixture's own). Zero tabs (`od -c` grep: 0), zero non-ASCII bytes (`LC_ALL=C grep -c '[^ -~]'` → 0), one statement per line, four-space indent per level (ABA-18). Not a FC04 case: spending-only artifact, no mint forms, no pragma composition.
- The route's rejection is at the locked `TARGET PlutusV3` spelling (artifact :74) — the fixture's own spelling (fixture :2); the pre-lock route demands a dotted target. Per the campaign law this is evidence, not a defect.

### 3. Idiomaticity (quality) — PASS

- Naming ABA-17: `FamilyOpshinPool` (Family+Unit+Phrase, matches accepted `FamilyOpshinVesting` CU-112 :13), one PascalCase validator name `Pool` (cf. CU-010 `AmmPool`), `Ctx`, `PoolState`, `PoolDatum`.
- Layout ABA-18: provenance block → CONTRACT skeleton → validator, blank-line and indent discipline identical to accepted CU-017 `.abas` (SELECT CASE at 4, CASE at 8, REJECT at 12 — CU-017 :37–66 same).
- ABA-22 ladder done per the CU-017 accepted DO: one distinct lowercase message per inexpressible leg (`"swap cannot be verified"` / `"deposit liquidity cannot be verified"` / `"withdraw liquidity cannot be verified"`) plus totality `"invalid redeemer"` mirroring the source's own `assert False, "Invalid redeemer"` (:130) modulo case — recorded as a deliberate choice (LIMITATIONS :55, CU-010/CU-017 house style). The CU-104-accepted net-relation phrasing ("must not be deployed … in its place") is present :62–63.
- Provenance header keys, order, and lowercase spelling match the campaign convention uniform across all 100 `.abas` artifacts I surveyed (`grep "' lane:"` → pilot×10, w1×24, w2×24, w3×24, w4×18; this artifact `w4-cu-0110-adabasic`).
- Only >78-column line is the sha256 pin (:6, 81 chars) — same as every artifact in the campaign.
- No non-idiomatic-but-legal constructs found; no rewrite suggestions.

### 4. Honesty (blocking) — PASS

Every testable claim audited:

- Source sha256: I ran `shasum -a 256` on the corpus source → `8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7`, matching the pin in SOURCE.md :9, the artifact header :6, and the ask.
- Artifact sha256: `5c95b472836b4a2cb304f576c7a645b70a235ef53b37a237f5b301b6be2eb20d`, matching the ask exactly.
- SOURCE.md header fields ↔ artifact header :1–12: row id CC-0110, repo OpShin/opshin, commit 87081774…, path, sha256, MIT, base commit, date 2026-09-28, purpose spending — all match; "Provenance verified by lane: yes" is true for the one cell I can test (hash verified).
- LIMITATIONS adabasic claims: each gap entry's source-line citation verified (above); the ABA-22 rung-(b) citation, the ABA-20 redeemer-row citation, the CU-112 mapping citation and the LD-A3/ABA-17 name-ABI citation all check out against the style guide and authority.
- Parse data: reproduced byte-identically (below) — VERIFICATION.md's diagnostic is real, not fabricated. The LIMITATIONS :57 statement "parse NOT run (lanes forbidden)… controller-owned" is consistent with VERIFICATION.md recording the controller-run gate; no contradiction.
- The "Lane uncertainties" paragraph (LIMITATIONS :59) is candid: CU-010 is reviewer-queued not accepted, arithmetic spellability untested and moot, cross-language reconciliation controller-owned. No overstated fidelity anywhere — the artifact's own claim ceiling is "accepts nothing", which the bytes bear out (no ACCEPT/REQUIRE statement exists in the file).

### 5. License/provenance (blocking) — PASS

Header :1–12 carries every required field: unit-id, corpus-row CC-0110, source-repo, pinned commit, source-path, source-sha256, license MIT (matches the corpus row; no GPL/AGPL exposure, A8 clean), purpose, base-commit (verified to exist in this repo), date, lane `w4-cu-0110-adabasic`, reviewer `queued` — correct for a first-round artifact per the ask's rule (no earlier review round exists for this cell; confirmed no CU-110 entries in `review-log.jsonl`). SOURCE.md mirrors all fields exactly.

### 6. Parse evidence (blocking) — PASS

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.abas:74:1: [ABAS-E2101] TARGET requires a dotted target name
$ echo $?
1
```

Single diagnostic, exit 1 — byte-identical to VERIFICATION.md :23–28 (command, exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic). Line 74 is `TARGET PlutusV3`, the first code statement, in the fixture's exact spelling; the pre-lock route's demand for a dotted target is the canonical locked-surface rejection (style guide §"Parse route": at this base the route rejects the locked fixture itself). No missing data, no unlogged failure.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is authority-sanctioned (fixture + Phase 8 HTML verified directly + accepted CU-017/CU-104/CU-112 precedents), and (b) the parse failure is reproduced by me and logged in VERIFICATION.md. The artifact qualifies for `accepted-pending-route` recording.

## Checks run (all executed this ask)

1. `shasum -a 256` on corpus source and artifact — both match pins (outputs above/SHA256SUMS).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…f649d9`, matches the style-guide pin.
3. `_build/install/default/bin/adabasic parse <artifact>` from repo root → exit 1, `[ABAS-E2101] TARGET requires a dotted target name` at 74:1 (reproduction above).
4. Full read of the source (131 lines) and artifact (111 lines); every source-line citation in artifact comments and LIMITATIONS adabasic cross-checked.
5. Statement census + illegality grep (dotted/WITH/MATCH/TRANSACTION_*/non-spending purposes/CONST/FUNCTION/loops/GOTO/REM/comment markers) — no hits outside comments; 17 statements total.
6. `od -c` tab scan (0) and `LC_ALL=C grep -c '[^ -~]'` non-ASCII scan (0); `awk length>78` → only the sha256 pin line (:6, 81 chars).
7. Phase 8 authority greps: `SELECT CASE REDEEMER` LD-A4 example verbatim; `TARGET PlutusV3`×4, `USES VestingDatumV1`×3, `DIM … = Ctx.Datum`×2, `SPENDING CONTEXT Ctx`×3, "never manufactures a branch".
8. `git cat-file -t 2c2700dcc…` → commit (base pin present).
9. Lane-id survey across all 100 `.abas` artifacts (pilot×10, w1×24, w2×24, w3×24, w4×18 — uniform `wN-cu-NNNN-adabasic`); `review-log.jsonl` query: no CU-110/CU-010/CU-103 entries recorded yet (W4 r1 in flight).
10. Accepted-precedent reads: CU-017 `.abas` (REVISE→ACCEPT), CU-112 `.abas` (REVISE→ACCEPT), CU-104 `.abas` (W3-revised ACCEPT 2026-09-28) — all three verdicts per review-log.jsonl.

## What I did NOT check

- The four sibling-language artifacts (.cabol/.pascard/.karda/.clog) and their VERIFICATION.md parse entries — out of scope for this per-artifact review; I reproduced only the adabasic route. Each has its own reviewer.
- The non-adabasic sections of LIMITATIONS.md (controller-assembled from other lanes' self-reports) — audited only where they bore on the adabasic artifact's claims.
- The 13 FC00–FC07 example files individually: I relied on the style guide's quoted FC citations (the fixture outranks them for locked-surface syntax; the artifact uses no FC-only form). The ask's FC04 mint-shell caveat is N/A — this artifact contains no mint forms.
- The "90/90 provenance_ok" controller claim — verifiable only for this cell (it holds here).
- No build was run (per instructions); the pre-built `_build/install/default/bin/adabasic` binary was used as-is.
- Process disclosure: while inspecting the sibling dossier `w4-r1/CU-010-…-adabasic/SHA256SUMS` for its file format, its REVIEW.md verdict header appeared in the same command output. My verdict was derived independently and fully before that peek (all analysis above predates it); the peek is disclosed here rather than hidden. The translator self-report for THIS artifact was neither seen nor reconstructed; SOURCE.md/LIMITATIONS.md controller-assembly claims were audited, not credited.

## Findings

None blocking; none quality. Two non-blocking observations, for the record only (no action required):

1. The header's swap-leg formula comment (:31–35) uses the symbol `fee_num` without stating `fee_num = swap_fee` in prose; the binding is carried by the cited source lines (:122–128, where `check_swap(swap_fee, …)` appears) and by the datum-field description (:21). Comment completeness only — no policy content missing.
2. LIMITATIONS adabasic, unlike the cabol/karda sibling sections, does not mention `resolve_datum_unsafe`'s datum-hash resolution nuance; on this reject-all surface it cannot change any outcome, and the accepted CU-112 precedent makes the same silence.

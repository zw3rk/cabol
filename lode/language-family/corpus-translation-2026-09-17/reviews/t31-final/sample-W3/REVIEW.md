# T-31 final closure spot-audit — sample W3 (deterministic hash-ordered sample)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — fourth-substitution review provider per user
  direction 2026-09-28 (CLAUDE.md); reviewer never an author lane.
- **Date:** 2026-09-30. **Campaign base commit:**
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Working tree at final HEAD
  (past base through controller bookkeeping); parse reproduction deliberately
  uses HEAD binaries per the T-31 ask.
- **Scope:** closure spot-audit of two accepted W3 adabasic cells. The earlier
  ACCEPTs do not carry; every class re-scored afresh against the artifact
  bytes, the corpus sources, and the authorities only. Unit docs
  (SOURCE.md / LIMITATIONS.md / VERIFICATION.md) audited, credited as nothing.
- **Leg verdict: ACCEPT** — both sampled cells hold in all six rubric classes.
  No campaign-level revise sweep opens from this sample.

## Cells

| Cell | Verdict (fresh) |
|---|---|
| CU-203-nft-multisig x adabasic | ACCEPT (6/6 classes pass) |
| CU-104-opshin-example-lp-minting-policy x adabasic | ACCEPT (6/6 classes pass) |

## Checks run (this session, commands as executed)

1. `shasum -a 256` on both artifacts:
   - `CU-203-nft-multisig.abas` → `eaa3f2918a0f3c0687a6fbf8ae4f7eae7c60cf44ad3a441dcb13855c5213f0cd` (matches ask)
   - `CU-104-opshin-example-lp-minting-policy.abas` → `cd5b6bc6b697684c995954e85ca615663c2a58fe9a6341dac807fe7da533401a` (matches ask)
2. `shasum -a 256` on both pinned corpus sources (read-only corpus root):
   - `repositories/lley154/helios-examples/186166e1a8df/nft-multisig/pages/index.tsx` → `a5df812adb7a5086fe9777734d4981347000471eb12e04b869d6f52a16945758` (matches ask)
   - `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/lp_minting_policy.py` → `5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d` (matches ask)
3. Mechanical gate reproduction with the HEAD binary, exact ask command form:
   - `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.abas`
     → `CU-203-nft-multisig.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1 — byte-for-byte the recorded state of record (`parse-rejected-route-prelock`, VERIFICATION.md:28).
   - `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.abas`
     → `CU-104-opshin-example-lp-minting-policy.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1 — matches VERIFICATION.md:28 (re-gated post w3-r1-revise). No drift from the recorded states; no stale-binary issue (binaries ran).
4. A6(a) sanction check — the rejected form is the fixture's own spelling:
   `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1. The locked fixture itself fails the same HEAD route with the same diagnostic, so both artifacts' rejection is the documented pre-lock route behavior on a fixture-sanctioned form (`TARGET PlutusV3`, fixture line 2; ABA-03), not an unsanctioned construct.
5. Source-fidelity audit, CU-203: read `nft-multisig/pages/index.tsx` in full and checked every citation in the artifact against it — mint script template `:168-196`, compile `:201`, `minting nft` `:168`, TX_ID/idx `:170-172`, BUYER/SELLER bech32 `:142-143`, ADMIN fixed key `b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682` `:144` (exact hex match), asset-class exact-one leg `:181-188`, input-spend leg `:189-191`, 3-of-3 signer legs `:192-194` (conjunctive `&&` chain — the artifact's "conjunctively" is correct; source parenthesization `NFT1 && (NFT2 && NFT3 && NFT4 && NFT5)` is semantically a flat conjunction), trace labels `NFT1: `..`NFT5: ` `:188-194`, off-chain constants 2000000/500000/1000000 `:146-148`, CIP-721 label-721 `:241`, buyer→seller→backend signing order `:262-307`, `/api/getSignature` `:290`, submission `:303`. All verified.
6. Source-fidelity audit, CU-104: read `lp_minting_policy.py` in full (32 lines) and checked the artifact's rendering: redeemer `pool_nft_cs_raw: Anything` → `PolicyId` `:20-21`, Minting-purpose assert with `"Invalid purpose"` `:24-27`, `tx.mint[own_symbol].keys()` enumeration `:29` (burn entries are negative-quantity map entries, so keys() includes them — "burns included" is the correct reading of the opshin Value model), per-input `has_nft` probe `value[pool_nft_cs][pool_nft_tn] == 1` `:5-8`, early-return scan `:11-17`, universal assert `:30-31`, no datum schema anywhere (2-arg minting shape). **The load-bearing semantic claim verified at the pinned compiler:** read `repositories/OpShin/opshin/870817746fec/opshin/compiler.py:1083-1106` — the `DictType` subscript case compiles to `plt.FindList` with `plt.TraceError("KeyError")` at `:1106`, i.e. dict indexing on a missing key errors the script rather than defaulting. The artifact's scan-order strictness claim (entry demanded on every input probed before the first `== 1` match; inputs after the match never probed — `spends_pool_nft` returns on first success `:15-16`) is a correct derivation from that.
7. Authority read: `sections/adabasic.md` (all rules ABA-01..ABA-24), locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (read in full), FC04 pre-lock example `examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas` (read in full) — confirms the pre-lock mint idiom (`TARGET Cardano.PlutusV3`, `VALIDATOR … MINTING`, `CONST` literal) is exactly what ABA-03/ABA-20/ABA-16 bar on the locked surface, so the fail-closed spending-boundary record is the mandated treatment, not a weakening.
8. Unit docs audited (no credit): both units' SOURCE.md / LIMITATIONS.md / VERIFICATION.md read in full. LIMITATIONS adabasic sections carry the purpose gap, per-leg inexpressibility, ABA-23 subject disclosure (CU-203), redeemer-binding gap and declined datum relocation (CU-104), and the ABA-22 net-acceptance-relation sentence (CU-203 "artifact accepts nothing; source accepts a mint only when all five legs hold — strictly stronger (fail-closed)"; CU-104 "the artifact accepts nothing; net acceptance relation is strictly stronger (fail-closed)"). VERIFICATION.md records command, exit 1, state, and full diagnostics matching my reproductions.
9. Ledger cross-check (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` rows record lane `w3-cu-0203-adabasic` / `w3-cu-0104-adabasic`, state `accepted-pending-route` — lane ids match the artifact headers exactly (ABA-24(2)). `catalogue-map.jsonl` rows CC-0203 / CC-0104 match the headers and the ask on title, category, license MIT, wave W3, pinned commits, paths, and source sha256s. `review-log.jsonl` shows the prior cycle (CU-203 adabasic w3-r1 ACCEPT; CU-104 adabasic w3-r1 REVISE → w3-r2 ACCEPT, both GLM-5.3 2026-09-28) — context only; the r2 dossier records the artifact hash `cd5b6bc6…`, i.e. the exact current bytes I re-scored.
10. License verification in the pinned repos (read-only): `lley154/helios-examples/186166e1a8df/LICENSE` first line "MIT License"; `OpShin/opshin/870817746fec/LICENSE.txt` is the MIT license body ("Permission is hereby granted, free of charge…"). Both headers' `license: MIT` is true.
11. Byte hygiene: both artifacts — tabs 0, CR 0, trailing newline present, max line length 81 (the fixed-shape source-sha256 provenance line; uniform campaign shape, no adabasic line-length law).

## Cell 1 — CU-203-nft-multisig x adabasic: ACCEPT

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.abas` (73 lines).

1. **Fidelity — pass.** The source's only on-chain policy (the Helios `minting nft` template embedded in the Next.js page) is fully accounted for: all five legs (exact-one mint of `AssetClass(own mph, utf8(name))`; some input spending the pinned `TxOutputId`; 3-of-3 BUYER/SELLER/ADMIN signatures), all five runtime-injected parameters, the diagnostic-only status of the trace labels, and the dropped off-chain remainder are each recorded with citations that all verify against `index.tsx` (§Checks 5). Nothing policy-bearing is missing, altered, or inverted; every unrendered leg carries a LIMITATIONS entry. No datum is invented (the source policy has none — datum relocation correctly declined with the trust-model reason, `.abas:62-66`). Net relation stated in artifact and LIMITATIONS.
2. **Surface legality — pass.** Syntax inventory is exclusively fixture-sanctioned: `'` comments, `CONTRACT Family<Unit><Phrase>`, `TARGET PlutusV3`, `VALIDATOR <PascalCase>`, indented `SPENDING CONTEXT Ctx`, quoted `REJECT "…"`, `END VALIDATOR` / `END CONTRACT`. No `MINTING CONTEXT` by analogy (ABA-20 row 1), no `WITH`, no `MATCH`, no loops, no `CONST`, no invented `Ctx` fields (ABA-08). The route-rejected form is the fixture's own `TARGET` spelling, and the fixture fails the same HEAD route identically (§Checks 3-4) — A6(a)+(b) both hold.
3. **Idiomaticity — pass.** Reads like the locked surface's fail-closed record: the ABA-22 whole-policy-inexpressible posture (CU-017 DO pattern) — one quoted `REJECT` with the owed policy in apostrophe comments; ABA-17 naming (`FamilyNftMultisig`, `MintNftMultisig`, `Ctx`); ABA-18 layout (4-space indent, one statement per line, uppercase keywords). Header spacing (blank line before `CONTRACT`) matches the accepted CU-201 precedent; the fixture itself uses blank lines.
4. **Honesty — pass.** Every checkable claim verified true (hashes, line cites, the ADMIN key hex, the conjunction structure). The artifact under-claims rather than over-claims: "this validator accepts nothing … must not be deployed as a spending validator in its place" (`.abas:68-70`). LIMITATIONS states the strictly-stronger net relation and the declined-relocation reasoning.
5. **License/provenance — pass.** Complete 12-key header in the campaign's uniform lowercase-key shape (identical to accepted CU-084/CU-201); all fields verified against the pinned source, the catalogue row, and the repo's MIT LICENSE. Lane id matches coverage.jsonl.
6. **Parse evidence — pass.** VERIFICATION.md records the exact command form, exit 1, state `parse-rejected-route-prelock`, and the full diagnostic — reproduced byte-for-byte at HEAD this session (§Checks 3).

## Cell 2 — CU-104-opshin-example-lp-minting-policy x adabasic: ACCEPT

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.abas` (57 lines).

1. **Fidelity — pass.** Every policy element of `lp_minting_policy.py` is accurately recorded: the redeemer shape (`Anything` → `PolicyId`), the Minting-purpose gate and its `"Invalid purpose"` failure, the own-symbol minted-name enumeration including burns, the per-input exact-one pool-NFT probe, the universal quantification over minted names, and — the sharpest claim in the sample — the opshin KeyError scan-order strictness, which I verified directly at the pinned compiler source (`opshin/compiler.py:1083-1106`, `plt.TraceError("KeyError")` at `:1106`) and derived against the early-return scan (`:14-17`). The "no datum schema" and "redeemer not relocatable into a usable datum" judgments are correct (using it would still require the missing mint/input/value machinery). Net relation stated in artifact and LIMITATIONS.
2. **Surface legality — pass.** Same exclusive fixture inventory as cell 1; the redeemer is *not* bound (only LD-A4's variant `SELECT CASE REDEEMER` is sanctioned, and a raw policy id is not that — correctly left a gap rather than fabricating a `PolicyId` literal spelling, ABA-20/ABA-16/FAM-2). A6(a)+(b) hold via the fixture reproduction.
3. **Idiomaticity — pass.** Same fail-closed record idiom; `FamilyOpshinLpMinting` / `MintLp` naming per ABA-17; header spacing (no blank line before `CONTRACT`) matches the CU-112 precedent recorded in the unit's own LIMITATIONS — both spacings are attested accepted precedents.
4. **Honesty — pass.** All claims verified, including the compiler-semantics citation. The r1→r2 revision history is disclosed in VERIFICATION.md ("re-gated post w3-r1-revise 2026-09-28") and the r2 review's hash-of-record equals the current bytes — the record describes exactly what is on disk. Under-claims rather than over-claims ("this validator accepts nothing", `.abas:50-53`).
5. **License/provenance — pass.** Same 12-key header shape; all fields verified against the pinned source, the catalogue row, and the repo's MIT LICENSE.txt. Lane id matches coverage.jsonl.
6. **Parse evidence — pass.** VERIFICATION.md records the post-revision gate (exit 1, full diagnostic); reproduced byte-for-byte at HEAD this session (§Checks 3).

## Non-blocking observations (no revise required; recorded for the closure record)

- **O-1 (campaign-wide):** accepted artifacts keep `' reviewer: queued` in their headers; acceptance is recorded in `review-log.jsonl` (A12) instead of mutating the artifact. All 127 adabasic artifacts behave identically (`grep` census this session: 112 + 15 with an inline note), so this is the campaign's settled reading of ABA-24(1) ("filled ONLY by the controller"), not a defect of the sampled cells. Flagging solely so the closure record states it consciously.
- **O-2 (campaign-wide):** the header `purpose:` key records the *source's* purpose (`minting` here; `spending` on CU-084, `minting` on CU-201), not the artifact's validator boundary. Consistent campaign-wide, disclosed per-unit in LIMITATIONS with the purpose gap, and serves A9 (purpose preserved). Not a per-cell finding.
- **O-3 (CU-104 only):** header `date: 2026-09-27` is the authoring date; the r2 revision (2026-09-28) did not bump it. The re-gate note in VERIFICATION.md and the sha256-of-record pin the exact reviewed bytes, so no ambiguity results. Cosmetic.
- **O-4 (informational):** max line length 81 in both artifacts comes from the fixed-shape `source-sha256` provenance line — uniform across the campaign; no adabasic line-length law exists to violate.

## Statement on scope

I reviewed only; I modified nothing outside this dossier. No campaign ledger, artifact, source, or authority file was written. The corpus root was only read. The two sampled cells hold under fresh six-class scoring; the sample verdict is **ACCEPT**.

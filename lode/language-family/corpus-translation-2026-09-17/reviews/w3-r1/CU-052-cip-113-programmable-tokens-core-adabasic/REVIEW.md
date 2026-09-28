# REVIEW — CU-052-cip-113-programmable-tokens-core x adabasic (W3 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per rubric §5 / A6: a6_confirmed = true and the pre-lock route rejects)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2)
- **Date:** 2026-09-27
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Round:** W3 review round 1 (campaign plan T-21)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.abas` (124 lines, sha256 `567f17c23fc64fb0261ee6f1b7508533b62c20067a05c06d696a1863e987eb3c`, verified below)
- **Source:** `validators/issuance_mint.ak` @ `cardano-foundation/cip113-programmable-tokens` `9db7e0629a1509cc9d41d069f0ef0ed251601173`, read in full (350 lines), sha256 `eb9a07bafcdcd004fae48f8146981b799c95af083b5f4002606f37c62b0e982b` (verified below)

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source (Aiken `issuance_mint`, mint purpose) has no literals; its policy-bearing
elements are all recorded with accurate source line citations in the artifact header
(`.abas:14-90`) and in `LIMITATIONS.md` adabasic section (`LIMITATIONS.md:39-50`).
Every citation was checked against the source read in full:

| Source element (verified at line) | Recorded at |
|---|---|
| `minting_logic_invoked` withdrawals scan, `cred == minting_logic_cred` (`issuance_mint.ak:45-51`) | `.abas:29-32,98-102`; `LIMITATIONS.md:41` |
| OutputIndex arm: `list.at(self.outputs, index)`, `expect Some`, `verify_registry_node`, local custody (`:88-105`) | `.abas:33-38,104-109`; `LIMITATIONS.md:42` |
| RefInput arm: reference-input lookup + `or{delegate, custody}` (`:107-125`) | `.abas:39-41,110-116`; `LIMITATIONS.md:43` |
| `and{minting_logic_invoked, valid_minting}` conjunction (`:128-135`) | `.abas:29-32`; header states the AND |
| `no_escape` custody: payment-credential equality, inline stake credential, seizable shape, `dict.is_empty(assets.tokens(...))` (`:143-176`, fn at `:157-176`) | `.abas:42-47`; `LIMITATIONS.md:45` |
| `verify_registry_node`: `has_nft_strict` (asset name == own_policy), inline datum, `RegistryNode` decode, `key == own_policy` (`:178-198`) | `.abas:33-38`; `LIMITATIONS.md:42` |
| Delegation: coordination UTxO locate by params NFT (`:228-238`), live creds from datum fields 2/3 (`:242-259`), transfer `TokenExists(idx)` membership (`:343-350`), third-party `registry_node_idx ==` (`:273-283`), redeemer lookup with Withdraw/credential equality (`:288-329`), fail-safe fallback (`:216-221`) | `.abas:48-58`; `LIMITATIONS.md:44` |
| Four validator parameters (`:20-37`: 22, 24, 26, 37) — no fabricated literals, no placeholder consts | `.abas:19-26,64-68`; `LIMITATIONS.md:40` (ABA-16/ABA-24(3) correctly applied) |
| Catch-all `else(_) { fail }` (`:138-140`) | `.abas:82-84` |
| unfracking-never-a-delegate notes (`:79`, `:339-342`) | `.abas:57-58` |

Reject-all posture is ABA-22-permitted when the whole policy is inexpressible, with the
required net-acceptance-relation sentence present in both the header (`.abas:86-90`)
and LIMITATIONS (`LIMITATIONS.md:46`). Purpose not swapped: header `purpose: minting`
(`.abas:8`) names the source's purpose; the SPENDING boundary gap is recorded
(`.abas:60-64`, `LIMITATIONS.md:39`) per the accepted CU-201 precedent (checked:
`CU-201-nft-mint/CU-201-nft-mint.abas` — same minting-source/spending-record shape,
`purpose: minting`, single REJECT). No silent simplification: each REJECT arm's comment
names the owed policy leg with source lines.

### 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned:

- `CONTRACT FamilyIssuanceMint` / `END CONTRACT`, `VALIDATOR IssuanceMint` / `END VALIDATOR` (`:92,95,123,124`) — locked fixture (`test/family/locked_fc01/family_vesting_claim.abas:1,5,14,15`).
- `TARGET PlutusV3` (`:93`) — fixture line 2; LD-A3 table ("TARGET PlutusV3 — Select the versioned V3 ABI", verified in `PHASE8-DESIGN-ACTIONS.html`). The pre-lock route's `[ABAS-E2101]` rejection of the undotted locked spelling is the expected A6 evidence, not a defect.
- `SPENDING CONTEXT Ctx` (`:96`) — fixture line 6; LD-A3: SPENDING is the AdaBasic boundary. No `MINTING CONTEXT` was invented (ABA-20 row 1 explicitly forbids it — the artifact correctly renders the purpose gap instead).
- `SELECT CASE REDEEMER` / `CASE OutputIndex` / `CASE RefInput` / `REJECT "…"` / `CASE ELSE` / `END SELECT` (`:103-122`) — LD-A4 supplemental form, verified verbatim in the Phase 8 authority ("SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT \"refund is unavailable\" / CASE ELSE / REJECT \"unsupported redeemer\" / END SELECT"); bare constructor-name CASE labels are exactly the sanctioned shape (ABA-12, ABA-20 row 2).
- Apostrophe comments (`.abas:1-91,98-102,105-108,111-115,118-120`) — LD-A3 ("AdaBasic comments start with apostrophe or REM").
- No `USES`/`DIM`: not required — no imported type is used and no datum is read (the mint purpose reads no script datum); the accepted CU-201/CU-051/CU-137 artifacts share this exact no-USES/no-DIM SPENDING shape (checked: `CU-051-encoins-core-aiken/*.abas:73-86`, `CU-137-plutus-apps-use-case-currency/*.abas:13-66`), and CU-051's header records the same judgment.
- No FC04 mint forms (`Context.Tx.MintsExactlyOne`/`Context.Tx.AuthoritySpent`) and no v3-pragma+mint-forms composition — the artifact correctly uses none of them (AdaBasic has no locked minting shell at all; ABA-20 row 1).
- No cross-language leakage, no invented syntax (checked line by line against the fixture + authority vocabulary; `cat -A` confirms spaces-only, no tabs/trailing whitespace).

### 3. Idiomaticity (quality) — PASS

- Naming per ABA-17: `Family<Unit><Phrase>` → `FamilyIssuanceMint`; PascalCase validator `IssuanceMint`; `Ctx`; uppercase keywords.
- Layout per ABA-18: four-space indent per level (verified `cat -A`: `    SPENDING CONTEXT`, `        CASE`, `            REJECT`), one statement per line, apostrophe comments.
- REJECT messages per ABA-06 and the ABA-22 CU-017 ladder idiom ("… cannot be verified"); CASE ELSE `"unsupported redeemer"` matches the LD-A4 supplemental text and CU-017/CU-048.
- Lane id `w3-cu-0052-adabasic` deviates from ABA-24(2)'s `wave-<unit-slug>-adabasic` spelling but matches the W3 sibling convention exactly (checked: CU-048 `w3-cu-0048-adabasic`, CU-051 `w3-cu-0051-adabasic`, CU-137 `w3-cu-0137-adabasic`) and carries a recorded justification (`LIMITATIONS.md:50`) — consistent convention, no finding.
- Two-variant ladder vs CU-201's single REJECT: disclosed judgment call (`LIMITATIONS.md:50`) grounded in ABA-22's DO ladder (CU-017, one message per inexpressible leg) and the same-wave CU-048 shape; the two variants are policy-distinct custody modes, so the ladder carries more of the source's structure. No finding.
- Header key casing lowercase (`unit-id:` etc.) — uniform across all checked campaign artifacts (CU-017, CU-201, CU-048, CU-051, CU-137); campaign-consistent.

### 4. Honesty (blocking) — PASS

Every testable claim audited; none overstated:

- Artifact sha256 `567f17c2…` — reproduced by `shasum -a 256` (below), matches the ask.
- Source sha256 `eb9a07ba…` — reproduced by `shasum -a 256` (below), matches header `.abas:6` and `SOURCE.md:9`.
- Parse claim (`VERIFICATION.md:23-28`: exit 1, `[ABAS-E2101]` diagnostic at `:93:1`) — reproduced byte-identically (below); line 93 is `TARGET PlutusV3`, i.e., the rejection stems from the sanctioned locked spelling.
- All source line citations listed in class 1 verified against the source read in full — no mis-citation found.
- Helper facts used (`params.protocol_params_token`, `transfer_cred` field 2 / `third_party_cred` field 3) are grounded in the pinned file's own text (`issuance_mint.ak:232-237` and `:30-33`), consistent with the honest disclosure that helper module bodies were not read (`LIMITATIONS.md:50`).
- Net-relation claims are accurate against the artifact's bytes: every path REJECTs, so the artifact indeed accepts nothing, is strictly stronger than the source, and is indeed not deployable as the minting policy (`SPENDING CONTEXT` boundary; `LD-A3`).
- Lane uncertainties disclosed rather than papered over (`LIMITATIONS.md:50`: ladder-vs-single-REJECT, no-USES composition, lane-id prefix).

### 5. License/provenance (blocking) — PASS

Header (`.abas:1-12`) carries all required fields: unit-id, corpus-row CC-0052, source-repo, source-commit, source-path, source-sha256 (verified), license Apache-2.0 (permissive — no GPL/AGPL concern, A8), purpose, base-commit `2c2700dcc…` (matches campaign pin), date 2026-09-27, lane `w3-cu-0052-adabasic`, reviewer `queued` — correct for a first review round (ABA-24(1): never self-filled). `SOURCE.md:29-33` facts match the artifact header.

### 6. Parse evidence (blocking) — PASS

`VERIFICATION.md:23-28` records the mechanical gate (command, exit 1, mechanical state
`parse-rejected-route-prelock`, full diagnostic, date, base pin). Reproduced in this
review (below) with identical exit and byte-identical diagnostic. The rejection is the
expected pre-lock rejection of the locked-surface TARGET spelling — A6 evidence.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is
fixture/Phase-8-authority sanctioned (class 2 above); (b) the parse failure is
reproduced by this reviewer and logged in VERIFICATION.md. The artifact qualifies for
`accepted-pending-route`.

## Checks run (all executed in this review, from /Users/angerman/Projects/zw3rk/cabol)

1. `mkdir -p <dossier>`; `shasum -a 256 <artifact> <corpus source>` →
   `567f17c23fc64fb0261ee6f1b7508533b62c20067a05c06d696a1863e987eb3c` and
   `eb9a07bafcdcd004fae48f8146981b799c95af083b5f4002606f37c62b0e982b` — both match.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches style-guide §evidence tier 1.
3. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.abas` →
   exit `1`, single diagnostic:
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.abas:93:1: [ABAS-E2101] TARGET requires a dotted target name`
   — byte-identical to `VERIFICATION.md:28` and to the ask's truncated first line.
4. Read the corpus source `issuance_mint.ak` in full (350 lines) — no execution of corpus code.
5. Read the artifact in full (124 lines); `cat -A` on the skeleton lines (92-96) — spaces only, four-space indent, no trailing whitespace.
6. Read `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in full; audited the adabasic sections and spot-audited sibling sections only where they bear on this artifact's claims.
7. Extracted LD-A3/LD-A4/FAM-1/FAM-2 text from `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (python3 regex over the de-tagged text) — confirmed the locked vocabulary, the SPENDING boundary semantics, the apostrophe/REM comment rule, and the verbatim `SELECT CASE REDEEMER` supplemental example.
8. Read precedents: `CU-017-…-escrow-aiken/*.abas` (full), `CU-201-nft-mint/*.abas` (full), `CU-048-nebula/*.abas` (header + structure grep), `CU-051-encoins-core-aiken/*.abas` and `CU-137-…-currency/*.abas` (structure grep) — campaign-convention consistency confirmed.
9. `ls -la` the unit directory — five language artifacts + three companions, nothing unexpected.

## What I did NOT check

- The four sibling-language entries in `VERIFICATION.md` (cabol/pascard/karda/cardalog gates) — not re-run; they belong to those languages' reviews.
- `SOURCE.md:14-15`'s "120/120 provenance_ok" controller-wide claim — not testable from this artifact; no weight given to it (bias control).
- The `types.ak:115-118` constructor tag order relied on by the pascard/cardalog siblings — irrelevant to this artifact (its CASE labels are symbolic names, no positional tag encoding); the adabasic section rests only on facts visible in the pinned file.
- Semantic equivalence by execution — none performed (corpus code never executed; artifact not compiled; no dune build/make run per the ask).
- Whether a post-lock route will accept the no-USES/no-DIM composition — unverifiable at this base commit by design (A6); the judgment here rests on LD-A3/LD-A4 sanction plus the accepted CU-201/CU-051/CU-137 precedent.

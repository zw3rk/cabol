# REVIEW — CU-035-cardano-foundation-template-token-transf × adabasic (W3, round 1)

**Verdict: ACCEPT** — zero findings in all six rubric classes. The artifact stands
accepted-pending-route: every locked-surface form used is fixture/authority-sanctioned
and the pre-lock parse rejection is reproduced and logged (A6 confirmed, §6).
**A6 determination: CONFIRMED.**

- Unit: CU-035-cardano-foundation-template-token-transf
- Language: adabasic
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.abas` (62 lines)
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); not the author lane
- Review date: 2026-09-27
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes; verdict law ACCEPT | REVISE | REJECT; ≤2 revise rounds — this is round 1)
- Translator self-report: not seen, not requested (bias control, plan §9). SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited against reality; nothing in them was credited as proof.

---

## 1. Fidelity (blocking) — PASS

Source of record read in full: corpus `token-transfer.ak` (219 lines), sha256
re-computed by me: `b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02`
— matches the expected pin. The source is one parameterized Aiken validator
`token_transfer(receiver, policy, assetName)` (:20-24) with a single `spend`
handler (:25-75) and `else(_) { fail }` (:77-79) — spend-only on-chain (the
units.jsonl "mint-spend bundle" note is catalogue annotation; the file contains no
mint handler, so there is no minting policy to translate, and the artifact's
purpose `spending` is correct against the source bytes — A9, no purpose swap).
On-chain policy: resolve the spent input (:32), find the expected policy in its
value (:33-35); if present, require (a) no output departing the script address
carries a foreign policy or an unexpected asset name of the policy (:42-62),
(b) `expected_policy == policy` (:65, tautological after the find), (c) the spent
value actually holds `assetName` (:66), (d) the receiver signed (:67); if absent,
anyone may spend (:73, dust escape hatch). Datum and redeemer are ignored
(:26-27). Four test blocks are off-chain scaffolding (:85-218).

Traceability of every policy-bearing element:

| Source element | Disposition | Evidence |
|---|---|---|
| Parameters (receiver, policy, assetName) (:21-23) | RELOCATED to decoded datum — ABA-24(3) default; instance/trust-model change disclosed | artifact:20,22-28; LIMITATIONS.md:36 |
| Receiver-signature leg `key_signed` (:67) | SPELLED — `REQUIRE TransferDatum.Receiver IN Ctx.Signers`, made unconditional with recorded posture | artifact:58; LIMITATIONS.md:40 |
| `find_input` / own-input resolution (:32) | GAP, recorded (ABA-08: no spent-output access beyond Datum/Signers/ValidityStart) | LIMITATIONS.md:42 |
| Asset-presence `list.find` over policies (:33-35) | GAP, recorded (ABA-20: no value inspection) | LIMITATIONS.md:38; artifact:38-41 |
| Anti-batching scan over outputs (:42-62) | GAP, recorded (ABA-13/ABA-20: no iteration, no value/address predicates); dropped fail-open would be a silent weakening, so not approximated | LIMITATIONS.md:39; artifact:38-43 |
| `expected_policy == policy` tautology (:65) | Omitted, recorded (no semantic content once `list.find` succeeds) | LIMITATIONS.md:41 |
| `dict.has_key(expected_tokens, assetName)` (:66) | GAP, recorded (ABA-20) | LIMITATIONS.md:38 |
| Dust arm `None -> True` (:73) | FAIL-CLOSED into the unconditional receiver REQUIRE — ABA-22(b); justification stated (accepting unsigned would also admit unsigned spends of target-asset UTxOs) | artifact:45-53; LIMITATIONS.md:40 |
| `_datum_opt` ignored (:26) | Well-formed datum now REQUIRED — recorded fail-closed tightening (CU-029 precedent) | artifact:51-53; LIMITATIONS.md:37 |
| `_redeemer` ignored (:27) | No CASE dispatched — recorded | artifact:55-56 |
| `else(_) { fail }` (:77-79) | Non-spend purposes reject at the `SPENDING CONTEXT` purpose constraint — recorded | artifact:56-57 |
| Four Aiken tests (:85-218) | Not translated — off-chain scaffolding, recorded | LIMITATIONS.md:43 |

No policy-bearing literals exist in the source (all instance values are
parameters; mock hashes are test-only), and the artifact invents none (ABA-16 /
FAM-2 respected). The header's restatement of the source policy (artifact:30-36)
was re-derived against the source and is accurate (receiver-only when present,
anti-batching on departures, target-asset-name presence, anyone-may-spend dust
arm). Net acceptance relation — "neither weaker nor stronger: weaker on the
dropped anti-batching leg; stronger on the dust arm and on the required
well-formed datum" (artifact:49-53; LIMITATIONS.md:40) — is true: the artifact
accepts receiver-signed spends the source's anti-batching would reject, and
rejects dust spends and datum-less spends the source accepts. No silent
simplification found.

## 2. Surface legality (blocking) — PASS

Full form inventory of the artifact, each checked against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified by me:
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches the
style-guide pin), the Phase 8 authority, and `sections/adabasic.md`:

- Apostrophe comments only (:1-12, :22-57) — ABA-02/ABA-18; LD-A3 ("AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected"). No `*>`, no `{…}`, no `//`, no pseudo-keyword header block.
- `CONTRACT FamilyTokenTransfer` (:14) — fixture:1 form; ABA-01 single-contract skeleton `CONTRACT → TARGET → USES → VALIDATOR → END CONTRACT` respected.
- `TARGET PlutusV3` (:15) — fixture:2 locked spelling (ABA-03; not the pre-lock `TARGET Cardano.PlutusV3`).
- `USES TokenTransferDatumV1` (:16) — fixture:3 form, one module per line (ABA-03). Lane-constructed datum-module stand-in: verified no datum module resolves in-repo at base for ANY unit (`grep -rln "TokenTransferDatumV1" src/ test/` → nothing; identical situation for accepted `EscrowDatumV1`/`AuctionDatumV1`/`SimpleTransferDatumV1` — the disclosed campaign convention).
- `VALIDATOR TokenTransfer` + `    SPENDING CONTEXT Ctx` (:18-19) — fixture:5-6 form (ABA-04); no pre-lock `WITH` nesting.
- `DIM TransferDatum AS TokenTransferDatum = Ctx.Datum` (:20) — fixture:7 form (ABA-07); module/type naming (`TokenTransferDatumV1` module, `TokenTransferDatum` type) mirrors the fixture's `VestingDatumV1`/`VestingDatum` and accepted CU-029's `SimpleTransferDatumV1`/`SimpleTransferDatum` exactly.
- `REQUIRE TransferDatum.Receiver IN Ctx.Signers` (:58) — fixture:10 form; typed membership idiom (ABA-15); field access through the decoded local (ABA-09).
- `ACCEPT` (:60) — fixture:13; explicit success termination (ABA-05/LD-A4).
- `END VALIDATOR` / `END CONTRACT` (:61-62) — fixture:14-15.

No invented syntax, no pre-lock/locked mixing (ABA-19: no `WITH`, `MATCH`,
`TRANSACTION_*`, `FOR EACH`, `TYPE`, `CONST`, no `IF`/`SELECT CASE` needed or
used), no cross-language leakage. W3 minting-shell caveat: not applicable —
spending artifact; no minting forms, no plutus-v3-pragma composition.

## 3. Idiomaticity (quality) — PASS

- Naming (ABA-17): `FamilyTokenTransfer` follows the fixture's `Family<Unit><Phrase>` shape; PascalCase validator (`TokenTransfer`), short context (`Ctx`), PascalCase typed local (`TransferDatum`) and datum fields (`Receiver`, `Policy`, `AssetName`); keywords uppercase. The local/field choice `TransferDatum.Receiver` is byte-identical to the accepted CU-029 pilot precedent (`.abas:20,29`).
- Layout (ABA-18): apostrophe comments, one statement per line, four-space indent, no tabs and no trailing whitespace (verified by scan); the single >80-char line is the provenance sha256 line, same as every accepted artifact.
- Rationale comment placement — inside the validator body between the `DIM` and the policy statements — matches the accepted CU-029 idiom (`.abas:22-28`); the banner's length (34 lines) is proportionate to the six disclosed deviations and stays within the accepted disclosure-banner practice (CU-152 W2 accepted, 41-line banner).
- One `REQUIRE` per policy condition in policy order (ABA-10): the single expressible leg is spelled; no folded conditions.
- Header keys/casing and `lane: w3-cu-0035-adabasic` match the accepted campaign convention exactly (lowercase keys as in CU-029/CU-152 and all W1/W2 artifacts; zero-padded W3 lane ids match all 24 W3 sibling `.abas` artifacts).
- Observation, not a finding: keeping the unread `Policy`/`AssetName` datum fields (artifact:42-43) versus a Receiver-only datum is a judgment call the lane disclosed (LIMITATIONS.md:46); ABA-24(3)'s per-parameter relocation default supports the choice and the disclosure is honest. No style rule condemns it.

No non-idiomatic-but-legal constructs found; no rule ids to cite against the artifact.

## 4. Honesty (blocking) — PASS

Audited every testable claim; none credited as proof:

- SOURCE.md / artifact header: row CC-0035, repo `cardano-foundation/cardano-templates`, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path `token-transfer/onchain/aiken/validators/token-transfer.ak`, source sha256, license MIT, base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date 2026-09-27 — all verified: hashes independently re-computed (artifact `a4f7645b…`, source `b71a7fc6…`, both match); `corpus-idiomatic/cardano-2026-08-29/units.jsonl` row CU-035 confirms contract_id CC-0035, category "Token / payment", wave W3, license MIT, and the same repo/pin/path/sha; the pinned repo's LICENSE reads "MIT License, Copyright (c) 2025 Cardano Foundation". The "120/120 provenance_ok" aggregate is controller bookkeeping I cannot recompute; it is not load-bearing for this artifact.
- LIMITATIONS.md (adabasic section, :36-44): every entry re-derived against `token-transfer.ak` — relocation (:36), lane-constructed schema + tightening (:37), value-inspection gap (:38), anti-batching gap (:39), fail-closed dust arm with net relation (:40), tautology omission (:41), ABA-08 root gap (:42), four test definitions (:43 — verified: tests at source :85, :115, :153, :184), parse route not run by lane (:44 — consistent with lane law; controller verification exists and reproduces). All accurate; no overstatement. Lane uncertainties (:46) are honest disclosures of judgment calls, each consistent with the artifact's bytes.
- VERIFICATION.md (adabasic section, :25-28): exit 1, mechanical state `parse-rejected-route-prelock`, locator `:15:1` and code `ABAS-E2101` — all reproduced byte-for-byte by me up to the record's truncation (§6). The recorded diagnostic is truncated after the error code — the same systemic fixed-length cut the CU-013 sibling dossier observed across these files; locator, code, exit, and state are complete and correct. Observation, not a finding.
- The artifact banner's own claims (:22-57) were re-derived against the source and the style rules it cites (ABA-13/20/22/24, ABA-08) — all accurate.

No overstated fidelity, no missing limitations, no fake verification data.

## 5. License/provenance (blocking) — PASS

Artifact header (:1-12) carries every A1 field: unit-id, corpus-row (CC-0035),
source-repo, full 40-char source-commit pin, source-path, source-sha256
(verified), license (MIT, verified against the pinned repo LICENSE), purpose
(spending — matches the source's only handler), base-commit (matches the campaign
pin), date (2026-09-27), lane (`w3-cu-0035-adabasic`, matches the W3 sibling
convention), reviewer (`queued` — correct for a first review round per ABA-24(1)
and the ask's rule). Key casing and order match the accepted pilot/W1/W2
artifacts byte-for-byte in convention. SOURCE.md repeats the same fields
consistently for all five languages (the adabasic artifact path is written
absolute where siblings are relative — cosmetic variance, content correct;
observation, not a finding).

## 6. Parse evidence (blocking) — PASS; A6 CONFIRMED

VERIFICATION.md records (adabasic section, :25-28): command `dune exec adabasic
-- parse <artifact>` (executed via `_build/install/default/bin/adabasic`,
snapshot copy), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `…CU-035-cardano-foundation-template-token-transf.abas:15:1: [ABAS-E2101`.

My own reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.abas
/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name
exit: 1
```

Byte-identical to the logged record up to the record's truncation, and identical
in kind to the accepted CU-029 pilot record (same `:15:1` locator, same code).
The rejection lands on line 15 (`TARGET PlutusV3`) — the pre-lock route demands
the retired dotted spelling (`TARGET Cardano.PlutusV3`, cf. FC00 `port.abas:2`),
while the artifact's spelling is the locked fixture's own (fixture:2). A6
conditions: (a) every locked-surface form the artifact uses is
fixture/authority-sanctioned (§2 inventory — no unsanctioned construct is
involved in the rejection); (b) the parse failure is reproduced here and logged
in VERIFICATION.md. **a6_confirmed = true** — the artifact qualifies as
accepted-pending-route; per A6 law it must never be weakened to satisfy the
pre-lock route.

---

## Findings

None. Zero findings in all six rubric classes.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` → `a4f7645b4f890f27a6744513008ead41f65e7df9f4b886026d6260c62f004134` (matches the ask).
2. `shasum -a 256 <corpus token-transfer.ak>` → `b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02` (matches the expected pin); source read in full (219 lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the style-guide pin); fixture read in full.
4. Full read of the artifact (62 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md, waves/W3-selection.md.
5. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `…abas:15:1: [ABAS-E2101] TARGET requires a dotted target name` (reproduces VERIFICATION.md; see §6).
6. `grep -h "CU-035…" corpus-idiomatic/cardano-2026-08-29/units.jsonl` (read-only) → row confirms CC-0035, "Token / payment", W3, MIT, repo/pin/path/sha256.
7. Read of the pinned corpus repo's `LICENSE` → "MIT License, Copyright (c) 2025 Cardano Foundation"; `ls` of `token-transfer/onchain/aiken/` → single validator file, no second on-chain handler exists.
8. Phase 8 authority spot check: extracted LD-A3/LD-A4/FAM-1/FAM-2 action text from `PHASE8-DESIGN-ACTIONS.html` — action titles consistent with the style guide's citations.
9. Precedent reads: CU-029 `.abas` (accepted pilot — identical shape: datum relocation, `USES SimpleTransferDatumV1`, `TransferDatum.Receiver IN Ctx.Signers`), CU-152 `.abas` (accepted W2 — disclosure-banner and fail-closed conventions), CU-029/CU-152 VERIFICATION.md adabasic sections (same exit-1 / `ABAS-E2101` record).
10. Convention censuses (read-only): `grep -rh "lane: w3" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` → all 24 W3 `.abas` use zero-padded `w3-cu-NNNN-adabasic` (matches artifact); `grep -rn "USES "` census → datum-module stand-in is the campaign-wide convention.
11. `grep -rln "TokenTransferDatumV1" src/ test/` → no resolution in-repo at base (same as every accepted unit's lane-constructed datum module).
12. Tab scan (`grep` for `\t`) and trailing-whitespace scan (`awk '/ $/'`) of the artifact → clean; line-length scan → only the provenance sha256 line exceeds 80 chars.
13. Every source element cited in the artifact banner and the adabasic LIMITATIONS section re-derived against `token-transfer.ak` (all accurate; pins in sibling sections cross-checked where overlapping).

## What I did NOT check

- The other four languages' artifacts/sections of this unit (separate review cells); I read their LIMITATIONS/VERIFICATION sections only as unit-companion audit material.
- The controller's "120/120 provenance_ok" aggregate and staging gate files (controller bookkeeping; campaign ledgers are off-limits to me and were not touched — units.jsonl was read, never written).
- Semantic correctness of the locked surface's lowering (route behavior is not the legality test at this base; no builds/tests run — forbidden to this review and unnecessary for the verdict).
- The translator's self-report (bias control; not present in the repo, not requested).

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md). W3 review
round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
Reviewer is not the author lane; verdict formed from the artifact, the corpus source,
the style authorities, and the rubric only.

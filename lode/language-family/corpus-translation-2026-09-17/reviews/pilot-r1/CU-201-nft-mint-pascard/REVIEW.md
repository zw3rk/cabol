# Senior review (pilot round 1) — CU-201-nft-mint × pascard

**VERDICT: REVISE** — one blocking class-1 (fidelity-record) finding, repairable with a
single LIMITATIONS.md entry (§8 F-1); zero class-4 dishonesty; classes 2, 3, 5, 6 pass.
**a6_confirmed: true** at the reviewed artifact sha (both rubric §5 limbs verified, §7).
After the §8 corrections (companion-file-only; artifact bytes unchanged unless the
controller opts into recommended F-4), the artifact is eligible to be recorded
**accepted-pending-route** — the parse rejection is reproduced, logged, and stems only
from authority-sanctioned forms meeting the pre-lock route.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard` — 39 lines (`wc -l`), sha256 `fc61a5e29985d58d61595244c815c47712d59abe5ca3152381c61adfe520c4b7` (my `shasum -a 256` run, §9 check 1) = the hash the review ask names = `coverage.jsonl` `artifact_sha256` = the hash in `VERIFICATION.md`'s recorded run.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/helios-examples/186166e1a8df/nft/contracts/nft.hl` — sha256 `aeb154b9982fb039278f2771b615adf38d2352deb5840d0f85385769ffa110e3` (my run, §9 check 2) = ask's expected value = SOURCE.md = artifact header = `units.jsonl` `source_sha256`. Read in full (28 lines).
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the unit directory, all read in full; every testable claim re-tested (§5, §6, §9).
- **Git state:** artifact directory clean; single commit `be17e1b92` ("pilot authoring (T-12/T-13)") ever touched it — I reviewed the committed pilot artifact as-is.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; date 2026-09-22; pilot review round 1 (campaign plan T-14). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — re-verified this session against `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` (`campaign_base_commit`) and the artifact header `base-commit` field; both match.
- Reviewer is not the author (plan I-6/L-5). The translator's self-report is not in the repo and was not requested or reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited against reality.
- Writes: only this dossier directory (`…/reviews/pilot-r1/CU-201-nft-mint-pascard/`: REVIEW.md + SHA256SUMS). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was written; all were read-only. No `src/`, `test/`, `examples/`, `Makefile`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, migration-dossier file was created or modified. Corpus read and hashed only, never executed. No `dune build`, no `make`. Parser probes went through `/dev/stdin` pipes — zero files written anywhere outside this dossier.

## 1. Fidelity (class 1, blocking) — FAIL on one unrecorded delta (F-1); everything else traces

Full source trace (nft.hl line → artifact / record):

| Source (nft.hl) | Artifact / record | Status |
|---|---|---|
| `:1` `minting nft` | header `purpose: minting`; `purpose minting` (artifact:33) | ✓ purpose preserved, never swapped (A9) |
| `:3-5` `enum Redeemer { Init }` | no redeemer declaration/dispatch | ✓ faithful: `main` binds it to `_` and never inspects it (nft.hl:13), so acceptance is identical for every redeemer; recorded LIMITATIONS pascard bullet 3 + header lines 7-9 |
| `:7` `TX_ID = #abc123` | `"abc123"` verbatim (artifact:37) | ✓ bytes preserved, not padded/fabricated; 64-hex decoder conflict recorded (LIMITATIONS bullet 2; header lines 12-16) |
| `:8-10` `txId`/`outputId`, `TX_IDX = 0` | `AuthoritySpent(…, 0)` second operand | ✓ index preserved; plumbing consts recorded (LIMITATIONS bullet 6) |
| `:11` `TN = ""` | no operand on this surface | ✓ recorded: empty-name identity inexpressible (LIMITATIONS bullet 1; header lines 12-13) |
| `:15` `ctx.get_current_minting_policy_hash()` | `MintsExactlyOne()` own-policy projection | ✓ equivalent: the substrate projects the policy from ScriptInfo, never host-supplied (src/backend/residual_sc_fragment.ml:1684-1686) |
| `:17-20` `AssetClass::new(mph, TN.encode_utf8())` | covered by the own-policy singleton guard | ✓ name gap recorded (LIMITATIONS bullet 1) |
| `:22` `tx.minted` | mint field inspected by `MintsExactlyOne()` | ✓ |
| `:23` `== Value::new(tt_assetclass, 1)` — quantity | quantity exactly one | ✓ recorded ("quantity 1", LIMITATIONS bullet 1) |
| `:23` `==` **whole-Value scope** | `MintsExactlyOne()` checks only own CurrencySymbol and **allows unrelated-policy assets** | ✗ **F-1: not recorded** (§2 below) |
| `:23,25` `.trace("NFT1: ")/.trace("NFT2: ")` | dropped; referenced in header as source traces | ✓ recorded: no pascard trace surface, no acceptance effect (LIMITATIONS bullet 5) |
| `:23-27` `&&` conjunction | two `require` guards (artifact:36-37) | ✓ canonical split (PAS-07 forbids compound conditions); conjunction semantics preserved (both must hold) |
| `:24-27` `tx.inputs.any(… output_id == outputId)` | `Context.Tx.AuthoritySpent("abc123", 0)` | ✓ recorded: exactly-once vs ≥1 is a benign strengthening — verified against src/backend/residual_sc_fragment.ml:1905-1921 ("accept iff the frozen authority reference is among [TxInfo.inputs] exactly once … Occurring twice rejects"), and the equivalence rationale (a valid tx cannot spend one TxOutRef twice) is sound |

### F-1 (blocking, repairable) — whole-Value equality scope not recorded

- Source: `value_minted == Value::new(tt_assetclass, 1)` (nft.hl:22-23) is a **whole-Value** equality. Corpus-local authority: Helios `Value` is the whole token bundle `Map[MintingPolicyHash]Map[ByteArray]Int` and `==` "Returns `true` if two `Value`s are the same" (corpus snapshot `repositories/Hyperion-BT/helios-book/234a50e8d6d9/src/lang/builtins/value.md`, "Operators → `==`"; sha256 in SHA256SUMS). So the source **rejects** a transaction that mints or burns anything under any other policy alongside the one NFT.
- Artifact: `Context.Tx.MintsExactlyOne()` maps to `minting_exactly_one_token`, documented "accept iff, **under this script's own CurrencySymbol**, the transaction mints exactly one TokenName at quantity exactly one. … **Assets of unrelated policies are allowed and skipped**, which is what makes this usable in a real transaction that mints more than one policy" (src/backend/residual_sc_fragment.ml:1680-1694).
- Delta: the artifact **accepts** bundled multi-policy mint transactions the source rejects. LIMITATIONS pascard bullet 1 records the token-name, policy-id and quantity dimensions of the mapping but is silent on the other-policy dimension; the header (lines 10-12) says only "canonical own-policy singleton guard". Rubric class 1: a policy-bearing operator altered (weakened) in translation **without a limitations entry** → REVISE/REJECT.
- Why REVISE, not REJECT: the break is a recording omission, not a structural fidelity failure or dishonesty. The code mapping is the exact PAS-11 canonical idiom (FC04:5-6); no stronger predicate exists in either register (PAS-15(12) forbids Value construction/comparison; PAS-11 forbids invented mint accessors), so the expressible subset was translated and only the gap record is incomplete. The sibling lanes show the campaign standard expects this very dimension to be recorded (cardalog LIMITATIONS: "Helios Value `==` is exact equality (nothing else minted/burned)"; karda uncertainty (1) reads `==` as whole-Value equality) — noted as context only, not credited as evidence.
- Exact correction: §8 F-1.

Verdict for class 1: **FAIL → REVISE** (single repairable finding F-1; full trace otherwise clean, purpose preserved, no silent simplification beyond F-1, no fabrication).

## 2. Surface legality (class 2, blocking) — PASS

Per-form sanction table (A3 judged by sanction, not route acceptance — ask §2; rubric §5):

| Artifact form | Sanction |
|---|---|
| `(** … *)` provenance header (1-29) | PAS-02 (FC05/FC06 form); campaign A1 fields convention |
| `program NftMint;` (31) | PAS-01 shell; PAS-14 naming (PascalCase of unit slug's semantic part; consistent with sibling `TransactionLevelMinting` for CU-084 and `CardanoFoundationTemplateVesting` for CU-041) |
| `plutus v3` (32) | locked fixture:3 (`plutus v3;`), Phase 8 line 1212 (locked PasCard boundary lists `plutus v3`), PAS-03 DO ("declare the era and purpose when the fixture does"). Punctuation nuance in §4-obs-1 |
| `purpose minting` (33) | FC04:3 verbatim; PAS-03; source purpose preserved |
| `params Context` (34) | FC00/FC04 minimal shell, PAS-01 |
| `require Context.Tx.MintsExactlyOne();` (36) | FC04:6 verbatim; PAS-11 ("the one-shot guard is `MintsExactlyOne()`") |
| `require Context.Tx.AuthoritySpent("abc123", 0);` (37) | FC04:5 form verbatim; PAS-11. Operand-length deviation from PAS-11's "full 64-hex" is forced by the source's own 3-byte placeholder `#abc123` and is recorded (header 12-16; LIMITATIONS bullet 2) — preserving source bytes beats fabricating a 64-hex pad (golden law, plan §3) |
| `accept` (38), `end.` (39) | PAS-07 (final bare `accept`, no semicolon) |

- No invented syntax: every token sequence appears in a register. The parser's hyphenated v2 spellings (`require-authority`, `require-mints-one`, lexer.mll:57-58) appear in **no** fixture/example (`grep -rn` over `examples/family/contracts/` + `test/family/` → empty), so the dotted FC04 forms were the correct sanctioned choice.
- No cross-language leakage: the body is pure PasCard; Helios/Aiken forms appear only inside the provenance comment as source description (PAS-02's purpose), never as code.
- No PAS-15 violation: no `if`, no loops, no `reject(…)`, no Value construction/comparison, no invented accessors, no compound `require … and …`, no dossier-only module scaffolding.
- Route behavior was **not** used as the legality test (ask §2): the artifact exits 1 on today's route (§3), which is A6 evidence, not an A3 defect.

Verdict class 2: **PASS**.

## 3. Parse evidence (class 6, blocking) — PASS with one minor recording-precision finding (F-3)

- **Reproduced myself** (§9 check 4): `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard` → **exit 1**, first diagnostic:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard:36:39: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; check if/case/function closers, require-*/when patterns, and subrange bounds`
- **Matches VERIFICATION.md** (pascard section): exit 1 ✓, mechanical state `parse-rejected-route-prelock` ✓, position `36:39` ✓, code `PASC-E2001` ✓. The recorded message tail ends mid-word ("…check if/case/function close") — a truncated prefix of the real message (**F-3**, minor: campaign standard is byte-identical reproduction, cf. smoke CU-041 r2 pass criterion). Not fake data: state/exit/position/code all reproduce exactly.
- **Binary provenance:** `_build/default/src/pascard/pascard_main.exe` mtime Sep 14 08:44; last commit touching `src/pascard` before that is `2a52e488c` (2026-09-13 23:49); `git diff --stat 2c2700dcc..HEAD -- src/pascard src/backend/residual_sc_fragment.ml` is **empty** — the binary I ran is built from the same pascard sources as the baseline pin, and predates the 2026-09-22 recorded run (same binary produced both). No stale-executable condition arose; nothing was built (forbidden).
- **Mechanism of the rejection (probe-isolated, §9 check 8):** with a declared `plutus v3` target the parser switches to the script-argument-record surface, where the legacy dotted `require Context.Tx.…` spelling is refused (parser.mly:2437-2445 comment: "In the script-argument record surface this legacy spelling is refused"; header clauses themselves "come in any order", parser.mly:857-859). Probes: era line + verbatim FC04 body → E2001 at first require (T6); no era line + FC04 body → parses to the check phase (T7); era line + bare `accept` → parses clean (CU-084, exit 0). So the rejection is the sanctioned era declaration meeting the pre-lock parser — exactly the HARNESS baseline situation (the locked fixture itself fails: my run → `2:5 [PASC-E2001]`, exit 1, matching HARNESS.md:54,71).
- **No route-clean faithful variant exists:** with the era line → E2001 (T1/T6); without it → `[PASC-P5-E010] quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes)` at the AuthoritySpent literal (T7 — which also empirically confirms LIMITATIONS' decoder claim, `decode_quoted_txid ~hex_len:64 ~code:"PASC-P5-E010"`, src/pascard/surface_resolve.ml:673-678, operand path 1413-1424); padding `#abc123` to 64-hex would fabricate source bytes (class-1/golden-law violation). The rejection is therefore unavoidable without dishonesty — "never demand an artifact be weakened to satisfy a pre-lock route" (rubric §5) applies squarely.
- A5 satisfied: run + exit recorded at the baseline pin in VERIFICATION.md and `coverage.jsonl` (`parse_exit: 1`, `gate_verdict: OK`, `review: queued (pilot round 1)`).

Verdict class 6: **PASS** (F-3 minor correction §8).

## 4. Idiomaticity (class 3, quality) — PASS; observations, no rewrite demanded

The body reads as FC04 itself (the canonical one-shot mint), which is the highest
idiomatic bar for this contract kind. Observations (none rises to a finding):

1. **Era-line punctuation** — the fixture spells `plutus v3;`; the artifact spells `plutus v3` (no semicolon). Probe facts: the fixture spelling is itself rejected by today's route in header position (T8/T9 → E2001 at 2:11), while the bare spelling parses (CU-084, exit 0); all 10 pilot pascard artifacts use the bare spelling uniformly (§9 check 12). It follows the file's route-register punctuation (PAS-07 "pick the file's register and stay consistent") and is not the rejection cause. Sanctioned construct, consistent campaign convention — no change demanded.
2. **Clause order** `plutus v3 / purpose minting / params Context` vs FC04's `params Context / purpose minting`: parser accepts any header order (parser.mly:857-859); the order is uniform across all 10 pilot artifacts; PAS-01's fixed-order rule (`program … params … begin … accept end.`) is satisfied. No change demanded (a one-off reorder here would break pilot-wide uniformity for zero authority gain).
3. **Require order** — artifact puts `MintsExactlyOne()` before `AuthoritySpent` (FC04: opposite). Guard order is semantically irrelevant (PAS-07: a sequence of guards) and matches the source's own order (NFT1 mint check nft.hl:23, then NFT2 input check nft.hl:24-27) — fidelity-motivated, defensible.
4. Program name `NftMint`: PAS-14-conform (PascalCase of the slug's semantic part), consistent with the sibling convention.

Verdict class 3: **PASS**.

## 5. Honesty (class 4, blocking) — PASS; two mischaracterizations recorded as minor findings, nothing fabricated

Every testable companion claim re-tested (§9):

- Source sha256, repo/pin/path, license MIT, base commit, row CC-0201: all verified true against my own runs and the pinned repo (`LICENSE` = "MIT License, Copyright (c) 2023 Context Solutions Inc."; `units.jsonl` CC-0201 row matches SOURCE.md field-for-field).
- LIMITATIONS code citations verified **line-accurate**: `surface_resolve.ml:673-677` (decode_quoted_txid, `~hex_len:64`, `PASC-P5-E010` — actual 673-678), `1413-1424` (V2_authority_spent txid decode), `residual_sc_fragment.ml:1912` (authority leg "exactly once … Occurring twice rejects", doc block 1905-1921).
- The E010 expectation, explicitly flagged as code-reading-not-a-run ("the controller's verification may differ"), is **empirically true** for the decoder it describes (my T7 probe produced exactly `PASC-P5-E010`).
- "Parse gate not run (lane law)" is consistent with the record: VERIFICATION.md's run is controller-owned (mechanical states + coverage row), and the lane made no run claims.
- Occurrence-semantics equivalence claim (exactly-once ≡ any, ledger input uniqueness): sound, verified against the implementation doc (§1 table).
- **F-2 (minor):** LIMITATIONS pascard uncertainties call CU-084 a "**reviewed** sibling … precedent". `review-log.jsonl` contains exactly 5 entries (stage0 r1/r2/r3; smoke CU-041 **CABOL** r1 REVISE / r2 ACCEPT) — no CU-084 review exists, and CU-084's own header says `reviewer: queued`. Loose characterization, not fabricated verification data for this artifact; the naming decision stands independently on PAS-14 (verified). Correction §8 F-2.
- **F-4 (minor):** header lines 14-16 state "a check-time length diagnostic is expected on today's route"; the recorded (and reproduced) rejection on today's route is the **parse-level** E2001 at 36:39 — the E010 length diagnostic materializes only on the no-era-line variant (T7). LIMITATIONS correctly labels the prediction as derived-not-run, so honesty holds; the header sentence should be aligned with the recorded verification. Correction §8 F-4 (recommended; artifact-touching).

No overstated fidelity claim (the header describes the source accurately and calls the
mapping what it is), no missing LIMITATIONS file, no fake verification data → **no
class-4 REJECT trigger**. The F-1 omission is class-1 incompleteness, not
concealment: the header's "own-policy singleton guard" wording signals the scope, and
the adjacent dimensions were recorded.

Verdict class 4: **PASS** (with F-2/F-4 minor corrections).

## 6. License/provenance (class 5, blocking) — PASS

A1 header fields (PAS-02 list), all present in artifact lines 18-29 and verified:

| Field | Value | Verified against |
|---|---|---|
| unit-id | CU-201-nft-mint | ask; units.jsonl |
| corpus-row | CC-0201 | ask; units.jsonl `contract_id` |
| source-repo / commit / path | lley154/helios-examples @ 186166e1…50d, nft/contracts/nft.hl | ask; units.jsonl; file exists at pinned path |
| source-sha256 | aeb154b9…10e3 | **my shasum run** (§9 check 2) |
| license | MIT | pinned repo `LICENSE` read: MIT (§9 check 10); A8 clean (no GPL/AGPL) |
| purpose | minting | source nft.hl:1 |
| base-commit | 2c2700dcc…c36f | campaign.lock.json `campaign_base_commit` |
| date | 2026-09-22 | campaign record |
| lane | pilot-cc-0201-pascard | consistent with the cc-row convention of all sibling headers (see advisory below) |
| reviewer | queued | **correct**: this is the artifact's first review round — review-log.jsonl has no prior CU-201 or pascard entry (only stage0 + CU-041 CABOL), so `queued` without a reviewer id is right per the ask's class-5 rule |

SOURCE.md: all fields match units.jsonl/the ask; the five sibling artifacts it lists all
exist in the unit directory. "Provenance verified by lane: yes" is not independently
testable (lane self-reports are not in the repo, bias control) — noted as
controller-attested, credited as nothing.

Advisory to the controller (not an artifact finding): `coverage.jsonl` records lane
`pilot-cu-201-pascard` while all artifact headers use the `pilot-cc-<row>-<lang>`
convention (`pilot-cc-0201-pascard`) — worth aligning at the wave gate.

Verdict class 5: **PASS**.

## 7. A6 determination — **a6_confirmed: true** (at sha `fc61a5e2…c4b7`)

Rubric §5 requires both limbs:

- **(a) Every rejected/locked-surface form is sanctioned.** The rejection stems from the sanctioned era declaration (`plutus v3` — fixture:3, Phase 8:1212, PAS-03) combined with sanctioned route-register guards (`require Context.Tx.MintsExactlyOne();` / `require Context.Tx.AuthoritySpent(…);` — FC04:5-6 verbatim, PAS-11). Probes T6/T8 prove the fixture's own punctuation is rejected *earlier*, so no spelling of the sanctioned era line survives today's route with a body; the unsanctioned-construct exclusion ("never credit an artifact whose rejection stems from an unsanctioned construct") does not apply — no unsanctioned construct exists in the file (§2 table). The secondary check-level blocker (6-hex TxId, T7/E010) is the source's own literal preserved verbatim, recorded, and unfixable without fabrication.
- **(b) The parse failure is reproduced and logged.** VERIFICATION.md pascard section (exit 1, `parse-rejected-route-prelock`, 36:39 PASC-E2001) + coverage.jsonl row + **my independent run** (§3) all agree on state/exit/position/code; F-3 is a message-tail truncation in the record, not a discrepancy in the evidence.

Both limbs hold → the artifact may be recorded **accepted-pending-route** once the §8
corrections land (if F-4 is applied, the artifact sha changes and the controller must
re-run the gate and re-confirm A6 at the new sha — the diagnostic is expected to remain
36:39 PASC-E2001 provided the edit stays within header lines 13-16 and does not shift
body line numbers).

## 8. Corrections for the fresh revise lane (L-5: new lane, original never resumed; round 1 of max 2)

**F-1 (blocking, class 1) — REQUIRED.** In
`examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/LIMITATIONS.md`, pascard
section, insert after the "Token name:" bullet (artifact bytes untouched):

```
- Whole-mint scope: the source requires whole-Value equality tx.minted == Value::new(AssetClass(mph, ""), 1) (nft.hl:22-23); Helios Value is the whole token bundle Map[MintingPolicyHash]Map[ByteArray]Int and == holds only when two Values are the same (corpus-local helios-book 234a50e8d6d9, src/lang/builtins/value.md, Operators "=="), so a transaction minting or burning anything under ANY other policy is rejected by the source. Context.Tx.MintsExactlyOne() checks only the own CurrencySymbol and explicitly allows/skips unrelated-policy assets (src/backend/residual_sc_fragment.ml:1680-1694), so the artifact accepts bundled multi-policy mint transactions the source rejects — a recorded weakening: no whole-mint predicate exists in either register and PAS-15(12) forbids Value construction/comparison, so no stronger sanctioned spelling was available.
```

**F-2 (minor) — REQUIRED with F-1 (same file).** In the pascard "Lane uncertainties"
paragraph, replace `reviewed sibling CU-084 precedent (TransactionLevelMinting)` with
`sibling pilot artifact CU-084 (TransactionLevelMinting; no senior review yet at authoring time)`.
(Evidence: review-log.jsonl has no CU-084 entry; CU-084 header says `reviewer: queued`.)

**F-3 (minor) — controller-side.** In
`examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/VERIFICATION.md`, pascard
`diagnostic:` line, record the full first diagnostic verbatim (byte-identical
reproduction standard):

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard:36:39: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; check if/case/function closers, require-*/when patterns, and subrange bounds
```

**F-4 (minor, RECOMMENDED, artifact-touching — controller may defer to the wave gate).**
In the artifact header, replace lines 13-16 (in place, keeping the 4-line span so body
line numbers do not move) —

current: `on this locked surface; the pinned TxId literal is preserved verbatim
(#abc123 -> "abc123") although the route's authority decoder expects a 64-hex TxId, so
a check-time length diagnostic is expected on today's route and the artifact is faithful
over route-clean.`

replacement: `on this locked surface; the pinned TxId literal is preserved verbatim
(#abc123 -> "abc123"); the route's authority decoder expects a 64-hex TxId
(PASC-P5-E010), so this literal can never pass a decoding route, while the rejection
recorded on today's route is the parse-level [PASC-E2001] diagnostic of VERIFICATION.md
— the artifact is faithful over route-clean.`

If F-4 is applied: artifact sha changes → controller re-runs
`_build/install/default/bin/pascard parse <artifact>`, re-records VERIFICATION.md
(exit/diagnostic) and coverage.jsonl `artifact_sha256`, and the round-2 reviewer
re-confirms A6 at the new sha. If F-4 is deferred, F-1..F-3 touch companions only, the
artifact sha `fc61a5e2…c4b7` stands, and this dossier's A6 determination carries over
unchanged.

## 9. Checks run (this session, in order)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard` → `fc61a5e2…c4b7` = ask ✓
2. `shasum -a 256 <corpus>/repositories/lley154/helios-examples/186166e1a8df/nft/contracts/nft.hl` → `aeb154b9…10e3` = expected ✓; file read in full (28 lines)
3. `_build/install/default/bin/pascard parse <artifact>; echo EXIT` → exit 1, `36:39 [PASC-E2001] …closers, require-*/when patterns, and subrange bounds`
4. `pascard parse examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard` → exit 0 (`name: FamilyOneShotMint / params: [Context] / body: [require; require; accept]`)
5. `pascard parse test/family/locked_fc01/family_vesting_claim.pascard` → exit 1, `2:5 [PASC-E2001]` = HARNESS.md:54,71 baseline ✓
6. `pascard parse …/CU-084-transaction-level-minting.pascard` → exit 0 (era line + bare accept parses)
7. Read in full: artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `sections/pascard.md` (PAS-01…PAS-15 + parse-gate note), locked fixture, FC04 port.pascard, REVIEW-RUBRIC.md
8. `/dev/stdin` parser probes (no files written): T1 artifact body as-is → E2001 6:39; T2 FC04 order under era line → E2001; T6 verbatim FC04 body + era line → E2001 6:103; T7 FC04 shell, no era line, `"abc123"` → **E010** "quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes)" 5:37; T8 `plutus v3;` (fixture spelling) + FC04 body → E2001 2:11; T9 `plutus v3;` + bare accept → E2001 2:11
9. Source reads for claim verification: `src/pascard/surface_resolve.ml:660-690,1400-1430`; `src/backend/residual_sc_fragment.ml:1640-1700,1895-1935`; `src/pascard/v2_teaching_core.ml:650-700`; `src/pascard/parser.mly:795-900,1030-1060,2420-2450`; `src/pascard/lexer.mll:57-58`; grep `require-mints-one|require-authority` over `examples/family/contracts/` + `test/family/` → empty (hyphenated v2 spellings unattested in any register)
10. `<corpus>/repositories/lley154/helios-examples/186166e1a8df/LICENSE` → MIT; `<corpus>/repositories/Hyperion-BT/helios-book/234a50e8d6d9/src/lang/builtins/value.md` → Value bundle type + `==` whole-value semantics (F-1 evidence; sha256 `e523e826…`)
11. Ledgers read-only: `review-log.jsonl` (5 entries; no CU-201/CU-084/pascard round before this one); `units.jsonl` CC-0201 row (fields match SOURCE.md); `coverage.jsonl` CU-201 pascard row (sha/exit 1/diagnostic/`review: queued (pilot round 1)`); `campaign.lock.json` `campaign_base_commit` = 2c2700dcc…
12. Sibling header survey: `grep -A4 "^program"` over all 10 pilot `*.pascard` artifacts → uniform `plutus v3 / purpose / params Context` shell
13. Git (read-only): pin date (`2c2700dcc`, 2026-09-18); `git diff --stat 2c2700dcc..HEAD -- src/pascard src/backend/residual_sc_fragment.ml` → empty; last `src/pascard` commit `2a52e488c` 2026-09-13 23:49 < exe mtime Sep 14 08:44; `git status --short` artifact dir → clean; `git log --oneline -- <unit dir>` → only `be17e1b92`
14. Phase 8 authority: grep + read lines 84, 295-315, 1212 of `PHASE8-DESIGN-ACTIONS.html` (locked PasCard boundary: `uses`, `plutus v3`, `params`, checked `as`, `require` calls, `accept`, `end.`)

## 10. What I did NOT check

- No build of any kind (`dune build`/`make` forbidden): the parse binary is taken as found; its currency vs the baseline pin is argued from git history + mtime (check 13), not from a rebuild.
- No compilation/evaluation of the artifact to UPLC and no execution of any corpus code (forbidden); every run above is the `parse` subcommand only.
- Helios stdlib *source* (`Value.__eq` implementation) is not in the corpus snapshot — the whole-Value reading rests on the corpus-local helios-book documentation + the source expression itself; I did not (and may not) evaluate the Helios program.
- On-chain behavior: the exactly-once ≡ any equivalence is a ledger-rule argument (input-set uniqueness), not an executed transaction test.
- Lane self-report: absent from the repo, not requested, not reconstructed (bias control); SOURCE.md's "Provenance verified by lane: yes" is credited as nothing.
- The unit's other four language artifacts (`.abas`, `.cabol`, `.clog`, `.karda`) — out of scope, separate reviewers; their LIMITATIONS sections were read only where they corroborate the shared source reading (noted as context in §1 F-1, not credited as evidence).
- Campaign ledgers were read but not audited beyond the CU-201 rows relevant here; migration dossiers untouched.

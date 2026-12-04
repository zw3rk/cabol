# VERDICT: REVISE — CU-037-cardano-foundation-template-upgradable-p × pascard (W1 review round 1)

- **unit_id:** `CU-037-cardano-foundation-template-upgradable-p`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.pascard` (89 lines)
- **artifact sha256 (recomputed by me):** `28fb806f1857dcf003f97d51f82783ad1a0ea00fe714df56fd665e44b1a494bd` — matches the value in the ask and the `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` pascard cell
- **verdict:** `REVISE` — one blocking class-1 finding (F-1: the mint-redeemer constructor-tag parenthetical in the artifact header states the source ABI inverted). Exact corrections below; everything else in the cell passed, including several posture/naming questions the lane expressly left to review (rulings R-1…R-4).
- **a6_confirmed:** `true` — both limbs hold: (a) every form the artifact uses is authority-sanctioned (class-2 inventory below; PAS-17 shell 2, pure route register, no hybridization), and (b) there is no parse failure to reproduce — the gate exits 0 and the logged diagnostic matches my run exactly, so limb (b) is satisfied by exact reproduction. The REVISE finding is class 1 (record accuracy), not surface legality; the recordable state after a verified revise round is `accepted` (route accepts), not `accepted-pending-route`.
- **blocking findings:** 1 (F-1, class 1, repairable — two-token correction, no re-rendering)
- **advisory for the revise lane (optional, not required for acceptance):** A-1
- **non-blocking observations routed to the controller:** 3 (O-1 lane token, O-2 date, O-3 purpose spelling — all wave-wide, work-order-pinned or controller-document items with recorded adjudications; none is an artifact correction)
- **revise rounds consumed:** 0 of 2 (this is round 1)

## Reviewer identity

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning `xhigh`.
- Date 2026-09-22 (reviewer identity per the ask; every command below was run in this session on 2026-09-23 host time).
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified against `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` (`campaign_base_commit`, read this session) and identical in the artifact header (:64) and SOURCE.md (:11).
- W1 review round 1 (campaign plan T-14/T-21). Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (read in full).
- I am not the author lane (`w1-cc-0037-pascard` per artifact header :66). One worker cannot accept its own work (plan I-6, verified at plan :114-116).
- Bias control (plan §9): the translator's self-report is not in the repo; I did not request or reconstruct it. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims under audit and credited as proof for nothing; every testable claim was re-derived from the pinned source, the style authorities, the ledgers, or my own command runs.
- I read four sibling w1-r1 pascard dossiers (CU-001/CU-021/CU-025/CU-031) by targeted grep **only** for recorded campaign-level adjudications of the wave-wide lane-id and date items and the SHA256SUMS convention, after my own analysis of those items was complete (I had independently found both mismatches in the ledgers and traced them to STATUS.md :54-55 and pilot-t17 S-9 myself). I did not read this unit's sibling-language reviews; the CU-037 adabasic/karda dossiers exist but were not opened. No verdict alignment was taken from any sibling dossier.

## What the artifact is

Single-purpose spending rendering of the dual-purpose Aiken validator `proxy(utxo_ref)` (CC-0037, Cardano Foundation upgradable-proxy template). Code section (artifact :69-89, the whole program):

```pascard
program CardanoFoundationTemplateUpgradableProxy;
params Context
purpose spending
const nobody: PaymentKeyHash = "00000000000000000000000000000000000000000000000000000000";
type ProxyDatum record
  script_pointer: PaymentKeyHash;
  script_owner: PaymentKeyHash;
end;
type ProxySpendAction = (Spend, Update);
begin
  case Context.Redeemer of
  Spend: begin
    require Context.Tx.SignedBy(nobody);
    accept
  end;
  Update: begin
    require Context.Tx.SignedBy(Datum.script_owner);
    accept
  end
  end
end.
```

The `nobody` const is 56 hex zeros (verified: literal length 56 by `grep -o '"0*"' … | tr -d '"' | wc -c` → 57 incl. newline).

## Class 1 — Fidelity (BLOCKING: 1 finding)

Source of record read IN FULL this session: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/onchain/aiken/validators/proxy.ak` (281 lines), sha256 recomputed = `5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a` = the ask's, the header's (:61), SOURCE.md's (:9), and units.jsonl's expected value. Leg-by-leg trace:

| Source leg (proxy.ak) | Artifact treatment | Recorded? |
|---|---|---|
| mint handler INIT (:67-100): seed consumed (:68-69), one script output with minted token (:70-81), inline ProxyDatum (:83-84), token_amount==1 / one output / name==state_token_name / owner signed (:94-99) | dropped with minting leg | ✓ header :4-6, :10-11; LIMITATIONS :66 enumerates every guard |
| mint handler MINT (:105-146): no state-token remint (:140), withdrawal from datum-pointed logic script (:137-145) | dropped with minting leg | ✓ LIMITATIONS :66 |
| state_token_name = sha3_256(concat(txid, int→string(index))) from validator param (:53-61, :175-181) | inexpressible; param NOT relocated to datum | ✓ header :20-27; LIMITATIONS :67-68; PAS-13 does name `sha3_256` unevidenced (style guide :324); register grep confirms no hash/concat/int-to-string/token-inspection form |
| spend self-credential expects (:165-166 `find_input`, `expect Script(policy_id) = …payment_credential`) | not restated | partially — see A-1 (tautological at ledger invocation; cabol :27 and cardalog :42 siblings record it; pascard cell does not) |
| `state_token_still_locked` = NOT carries state token (:186-187) | inexpressible | ✓ header :27-31; LIMITATIONS :69-70 |
| UPDATE (:194-236): continuing state-UTxO output + inline new datum (:195-220), input inline datum (:222-226), `!state_token_still_locked` (:229), `key_signed(extra_signatories, old_script_owner)` (:230), new-owner opt-in disjunction (:231-234) | only :230 survives, as `require Context.Tx.SignedBy(Datum.script_owner);` (artifact :85) | ✓ header :16-31; LIMITATIONS :69-70, :75 (inline-vs-full datum resolution) |
| SPEND (:241-274): non-state UTxO (:268 via :186-187), withdrawal from pointed script (:269-272 via :242-265) | fail-closed: `require Context.Tx.SignedBy(nobody);` (artifact :81) — rejects everything | ✓ header :32-40; LIMITATIONS :71 |
| ProxyDatum { script_pointer: ScriptHash, script_owner: VerificationKeyHash } (:27-30) | record preserved, field order preserved, both typed PaymentKeyHash | ✓ header :41-45; LIMITATIONS :72-73 (nominal coarsening; pointer never dereferenced; CU-029 precedent — verified: CU-029 `.pascard:42-46` types source `receiver: VerificationKeyHash` as `receiver: PaymentKeyHash`) |
| ProxySpendRedeemer { SPEND UPDATE } (:32-35) → SPEND=0, UPDATE=1 | `type ProxySpendAction = (Spend, Update);` — order preserved, no cross-binding (PAS-18) | ✓ header :45-47; LIMITATIONS :74 |
| ProxyMintRedeemer { MINT INIT } (:22-25) → **MINT=0, INIT=1** | no rendering (dropped leg) — but the header/LIMITATIONS parenthetical states the tags **inverted** | ✗ **F-1 below** |
| `else(_) { fail }` (:278-280) | implicit: single-purpose spending program | ✓ header :48-50; LIMITATIONS :76 |
| withdrawal-delegation core mechanism (withdrawals, reference inputs) | wholly unmapped | ✓ LIMITATIONS :77; my register grep (`withdraw|reference` over all 12 FC pascard examples + locked fixture) → no output, exit 1 |

Purpose never swapped: the source's dual purpose is stated in the header (:63 `purpose: spending/minting`), the rendered purpose declared (`purpose spending`, :71), the dropped leg disclosed as the alternative (:9-14). Per the ask, I judge the recording, not the gap: the recording is complete and specific.

Net acceptance relation (LIMITATIONS :79, header :50-53): "neither weaker nor stronger overall — Spend strictly stronger (rejects all), Update strictly weaker (superset)". I re-derived this independently and confirm: Spend branch requires a 56-zero-hash signature (blake2b-224 preimage — infeasible; effectively ∅) vs source SPEND conditionally accepting → strictly stronger; Update branch requires exactly the old-owner signature the source also requires (:230) and nothing else, so every source UPDATE acceptance is an artifact acceptance and planted-UTxO/non-continuing spends by the owner are additionally accepted → strict superset; redeemer positions preserved so no cross-leg binding; minting entry unrendered. PAS-19's required net-relation sentence is present and true.

### F-1 (BLOCKING, class 1 — false source-ABI statement in the record of the dropped leg; repairable)

The artifact header asserts the mint redeemer's constructor tags inverted:

- Artifact :47 — `(PAS-18); the mint-side ProxyMintRedeemer (INIT=0, MINT=1) has no` (:48 `rendering with the dropped leg.`)
- LIMITATIONS.md :74 — `…mint-side ProxyMintRedeemer (INIT=0, MINT=1) has no rendering (dropped leg).`

The source declares `pub type ProxyMintRedeemer { MINT INIT }` (proxy.ak:22-25) — MINT first, INIT second — so under Aiken declaration-order indexing, which is this campaign's own codified reading (style guide PAS-18 :465-467 "the declared constructor order **is** the wire position"; the CU-017 counterexample derives source tags from declaration order, PAS-18 :472-481), the tags are **MINT=0, INIT=1**. This unit's own cabol section (LIMITATIONS.md :32 "MINT=0, INIT=1") and cardalog section (:48 "MINT=0, INIT=1", citing proxy.ak:22-35) state the correct order — the pascard cell contradicts the source and its own unit siblings.

Materiality: no rendered branch is misbound (the spending ABI `Spend=0/Update=1` is correct per proxy.ak:32-35, and a mint redeemer never reaches a single-purpose spending program). But the parenthetical sits inside the artifact's own PAS-18 ABI-preservation claim, and constructor-order records are precisely the failure mode PAS-18 exists to prevent — a record that stakes ABI preservation cannot carry a false source-ABI fact. This is an accuracy defect in the fidelity record, not dishonesty (class 4 is not triggered: the error is direction-neutral, self-inconsistent with the same file's sibling sections, and nothing is overstated in the lane's favor).

**Exact correction for the revise lane (the only required change):**
1. Artifact :47 — replace `(INIT=0, MINT=1)` with `(MINT=0, INIT=1)`.
2. LIMITATIONS.md :74 — replace `(INIT=0, MINT=1)` with `(MINT=0, INIT=1)`.
3. Re-run the mechanical gate (`_build/install/default/bin/pascard parse <artifact>` from the repo root) and update VERIFICATION.md only if the output changes (it should not: exit 0, `name: CardanoFoundationTemplateUpgradableProxy | params: [Context] | body: [case]`; the edit is inside a comment). No code-section change; the artifact sha256 will change, so the controller re-registers the cell hash per its own gate process.

### A-1 (advisory, optional — not required for acceptance)

proxy.ak:165-166 (`expect Some(spent_input) = find_input(…)`, `expect Script(policy_id) = …payment_credential`) has no individual LIMITATIONS entry in the pascard cell, though the cabol (:27) and cardalog (:42) siblings record it. I do **not** score this blocking: the check is tautological at ledger invocation on both surfaces (a spending program only ever runs on a UTxO paying its own address; no credential-introspection form exists in either register — my grep, exit 1), so it carries no acceptance-set consequence, and the header's "Everything else is below the expressive subset and recorded, not silenced" (:19-20) covers it as below-surface. Since the revise lane is already editing LIMITATIONS.md for F-1, adding one line noting :165-166 as a tautological below-surface item (mirroring the siblings) would make the unit's five records uniform — recommended, not demanded.

## Class 2 — Surface legality (BLOCKING: 0 findings)

Judged by sanction, not by route acceptance (the ask's A3 rule). Complete form inventory against the two registers (style guide :6-27) and the Phase 8 authority (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` — "The locked PasCard fixture is normative", extracted this session at :651-652 of the text-stripped excerpt; `SignedBy` sanctioned at :319):

| Artifact form (line) | Sanction |
|---|---|
| `(** … *)` provenance header (:1-67) | PAS-02; FC05 `vault.pascard:1-3`, FC06 `port.pascard:1-4` |
| `program CardanoFoundationTemplateUpgradableProxy;` (:69) | PAS-01, PAS-14 (PascalCase; R-3 below) |
| `params Context` (:70) | FC00:2, FC01:2, FC02:2, FC04:2, FC05:6, FC06:7 |
| `purpose spending` (:71) | PAS-03; FC07:3 (`purpose spending`), FC04:3 |
| `const nobody: PaymentKeyHash = "0…0";` (:72) | PAS-08 typed-const form (FC02:3); PAS-21(3) 56-zero spelling (CU-019 `.pascard:40` — verified identical this session); R-1 below |
| `type ProxyDatum record … end;` (:73-76) | PAS-04; FC01:3-6, FC05:7-12 exact shape (multi-line, `;` fields) |
| `type ProxySpendAction = (Spend, Update);` (:77) | PAS-04; FC05:13, FC06:14 exact shape |
| `case Context.Redeemer of` + bare PascalCase labels + `begin…end` branches + FC05 punctuation (non-final `end;`, final `end`, case `end`, program `end.`) (:79-89) | PAS-06; FC05:15-26, FC06:16-27 — punctuation identical |
| `require Context.Tx.SignedBy(nobody);` (:81) | PAS-07/PAS-08; FC02:6 shape (const operand) |
| `require Context.Tx.SignedBy(Datum.script_owner);` (:85) | PAS-05 route register / PAS-08; FC01:8, FC05:17 shape (datum-field operand) |
| bare `accept`, no semicolon (:82, :86) | PAS-07; every example |

Shell ruling: PAS-17 **shell 2** (params-before-purpose, no era clause; "optional `const` or `type` declarations" between purpose and `begin`), clause order exact, one shell throughout, no hybridization. The const+record+enum+case combination has each part individually attested in accepted artifacts (CU-019 const in shell 2 — verified :37-44 this session; CU-029 datum record in shell 2; CU-005 record+enum+case in shell 1; FC05 record+enum+case in shell 1) and shell 2's declaration slot is categorical, not singular — the lane's uncertainty 3 resolved in the affirmative. No locked-register-only form appears (`uses`, `plutus v3;`, typed params, `var` section, `as` casts, parenthesized `require(…)` — none present): the file is pure route register, registers not mixed (style guide :6-8). No invented syntax, no cross-language leakage: my sweep `grep -nE "reject|when .* is \{|->|if .* then|fn\(|expect |let |:=|uses |plutus v3"` over the artifact hits only English prose inside the header comment (:39 "rejecting", :52 "rejects"); zero foreign forms in live code; no `reject(` anywhere (consistent with PAS-15(4), which my register grep corroborates). A7: no imports at all, no pseudo-modules, no embedded UPLC. PAS-15 gap discipline honored: every inexpressible mechanism (sha3_256/concat/int-to-string, token inspection, output scan, withdrawals, reference inputs, validator parameters, if/else, Option plumbing) is recorded, none invented.

Route behavior note (the ask's A6 framing): exit 0 is expected here, not suspicious — the parse-gate note (style guide :375-384) says route-register artifacts are expected to parse, and this artifact uses no locked-register form the pre-lock route would reject. A3 was judged by sanction as tabulated above.

## Class 3 — Idiomaticity (quality: 0 findings)

Reads exactly like FC05/FC06: header block comment naming strategy and ABI, record + action enum + exhaustive case, `require` guards one per line, bare `accept`. Naming follows PAS-14: PascalCase program/types/labels, lowercase const, lowercase keywords. The four questions the lane expressly left to review:

- **R-1 — SPEND fail-closed spelling (lane uncertainty 2): SANCTIONED; posture confirmed as PAS-19(b), correctly applied.** The source SPEND leg has real policy (non-state-token test + withdrawal delegation, :241-274) that is wholly inexpressible; accepting would authorize unverified extraction of proxy funds, so rung (c) documented fail-open is excluded by PAS-19(c)'s own condition ("ONLY when the source's own leg is a no-op-ish accept" — the CU-084 case, not this one). The surface has no reject statement (register grep exit 1; PAS-15(4)), so a fail-closed branch can only be spelled as an unsatisfiable `require`; `SignedBy` against the PAS-21(3) 56-zero typed const is the sanctioned spelling of an unmeetable signer gate, and the header (:37-40) plus LIMITATIONS (:71, :79) disclose the mechanism, the direction (strictly stronger), and that it costs liveness on source-valid delegated spends. The CU-025 review's rejection of a zero-const gate is distinguishable and does not bind here: there the source had *no* signer policy, so the const would have fabricated one; here it fabricates nothing — it is disclosed as an artificial abort, and the net relation is recorded as PAS-19 requires.
- **R-2 — snake_case datum fields `script_pointer`/`script_owner` (lane uncertainty 4): SANCTIONED.** The accepted CU-005 pascard artifact (review-log: `pilot-r1-…-pascard` REVISE → `pilot-r2-…-pascard` ACCEPT, "state -> accepted", read this session) carries `highest_bidder` in its record — multi-word fields keep source spelling under an accepted precedent; CU-041's accepted `lockUntil` (style guide PAS-16 :410) shows camelCase is equally tolerated. PAS-14's snake_case DON'T targets program/file identifiers (its example is `family_vesting_claim`). Keeping the source's exact field spellings is the higher-fidelity choice.
- **R-3 — program name `CardanoFoundationTemplateUpgradableProxy`: SANCTIONED.** Expanding the length-truncated slug tail `-p` to `Proxy` matches the accepted convention of rendering the human name, not the truncation (CU-005 `…Auction` from `…auction-aike`; CU-019 `…Factory` from `…factory-aike` — both read this session), and the ask itself pins the expected first diagnostic line to this name.
- **R-4 — `utxo_ref` not relocated to the datum: SANCTIONED under PAS-21(3)'s policy-change exception.** Relocation would make the seed reference (hence state-token identity) owner-mutable — a trust-model change; and no expressible leg consumes the parameter anyway (its only use feeds the inexpressible sha3_256 derivation). CU-025 pascard precedent verified directly (its LIMITATIONS pascard section: "NOT relocated into the datum because nothing consults it…"). No placeholder was needed because no sanctioned predicate consumes an OutputReference; none was fabricated.
- Header banner depth: the deep-prose banner matches the campaign convention (coverage.jsonl note for this very cell: "A1 tokens verified within the leading comment block (deep prose banner; 60-line lint window was too shallow)"); CU-005/CU-019 carry comparable banners.

## Class 4 — Honesty (BLOCKING: 0 findings; no ground for REJECT)

Every testable claim audited; none credited as proof until re-derived:

- **Source line citations** — every proxy.ak reference in the header and the pascard LIMITATIONS section checked against my full read: :22-25, :27-30, :32-35, :37, :53-61, :63-147, :175-181, :186-187, :228-231 (key_signed at :230 within the cited range), :229, :231-234, :241-274, :268, :269-272, :278-280, inline-datum expects :83/:134/:216/:222/:262 — all accurate. The single false factual claim found is F-1 (tag order), which is an accuracy defect, not an overstatement in the lane's favor; the same file's cabol/cardalog sections carry the correct order.
- **Style-rule citations** — PAS-01, PAS-12, PAS-13 (sha3_256 named a gap at style guide :324), PAS-14, PAS-15(6)/(8)/(10), PAS-17, PAS-18, PAS-19(b), PAS-21(3): each checked against `sections/pascard.md` as cited — accurate.
- **Precedent citations** — CU-005 (dual-purpose → single spending artifact; record+enum+case; `highest_bidder`): verified in artifact + review-log (r2 ACCEPT). CU-001 (dual-purpose Commit/Reveal → single spending artifact): verified in its header :3-15. CU-019 (56-zero typed const placeholder): verified :40. CU-025 (parameter not relocated): verified in its LIMITATIONS pascard section. CU-029 (VerificationKeyHash→PaymentKeyHash): verified `.pascard:42-46` + review-log r2 ACCEPT. Plan I-6 ("one worker owns exactly one output artifact at a time"): verified plan :114-116. Lane law L-4 ("Lanes do not run builds; the controller verifies"): verified plan :250-252 — the lane's "parse gate not run" claim (LIMITATIONS :78) is consistent with lane law, and the controller's gate did run (VERIFICATION.md pascard section; coverage.jsonl `parse_exit: 0`).
- **Net-relation and fail-open/fail-closed directions**: independently re-derived (class 1 above) — stated truthfully, including against the lane's interest (the Update branch's fail-open widening is volunteered at :70, and the liveness loss on Spend at :71).
- **VERIFICATION.md pascard data**: not fake — reproduced exactly (class 6 below).
- **SOURCE.md pascard section (:41-45)**: artifact path ✓ (exists, hash matches), purpose description ✓ (dual-purpose source verified), "Provenance verified by lane: yes" is a process claim — the *values* are verified by me (sha256, repo, commit, path, license); the act itself is not independently checkable and is credited with nothing.
- No overstated fidelity, no missing limitation for a *policy-bearing* dropped behavior (A-1's item is tautological, advisory only), no fabricated verification data → no class-4 REJECT ground. The limitations record is candid, specific, and directionally honest.

## Class 5 — License/provenance (BLOCKING: 0 findings; 3 controller-routed observations)

A1 field table (artifact header :56-67):

| Field | Value | Verification |
|---|---|---|
| unit-id | CU-037-cardano-foundation-template-upgradable-p | = directory name = units.jsonl `unit_id` |
| corpus-row | CC-0037 | = units.jsonl / catalogue-map.jsonl `contract_id` |
| source-repo | cardano-foundation/cardano-templates | = units.jsonl `source.repo` |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | = units.jsonl `source.commit`; pinned checkout directory `cbc86fc5d5a2` exists |
| source-path | upgradable-proxy/onchain/aiken/validators/proxy.ak | = units.jsonl `source.path`; file exists, read in full |
| source-sha256 | 5e48a45e…b3771a | recomputed by me, matches |
| license | MIT | units.jsonl `license: MIT`; pinned checkout `LICENSE:1-3` = "MIT License / Copyright (c) 2025 Cardano Foundation" (read this session). No GPL/AGPL — A8 clean |
| purpose | spending/minting | true of the source (mint :38 + spend :150 handlers); see O-3 for the sibling-spelling variance |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | = campaign.lock.json `campaign_base_commit` |
| date | 2026-09-22 | see O-2 |
| lane | w1-cc-0037-pascard | present, unambiguous; see O-1 |
| reviewer | `queued (a senior review is pending; you never self-accept)` | **correct**: review-log.jsonl has zero CU-037 rows (my grep, empty) → round 1 → bare `queued` per PAS-21(1) and the ask (queued-plus-reviewer-id only after an earlier round); never self-filled. The parenthetical is the work-order-pinned annotation (identical on the CU-025 sibling). |

- **O-1 (controller-owned, integration-gate item — not an artifact correction):** header :66 `lane: w1-cc-0037-pascard` (CC-row-based) vs coverage.jsonl cell `"lane": "w1-cu-037-pascard"` (unit-based). PAS-21(2) retires CC-row-based header ids and asks for coverage-matching unit-based ids. Wave-wide, not artifact-specific: my census shows all 24 W1 units × 5 languages carry `w1-cc-NNNN-<lang>` header tokens while all 120 coverage rows carry `w1-cu-NNN-<lang>`; the CU-025 sibling's LIMITATIONS attests the token was written verbatim from the work order, and STATUS.md :54-55 item 2 already queues the reconciliation "once at the wave integration gate" (pilot-t17 S-9 :424-427 concurs: "keep it at the integration gate"). Routing to the controller; a per-artifact REVISE here would fight the wave's own pin.
- **O-2 (controller-owned):** header :65 `date: 2026-09-22` vs SOURCE.md :12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`; the W1 authoring commit `6697c680e` is dated 2026-09-23. My census: all 31 pascard corpus artifacts (W1 + pilot) carry `date: 2026-09-22` — the artifact followed its pin; the inconsistency is between controller-owned records and belongs to the same integration-gate reconciliation (as the CU-021 w1-r1 sibling dossier also dispositioned it).
- **O-3 (controller normalization candidate):** header :63 `purpose: spending/minting` states the source's dual purpose, while W1 pascard siblings CU-001/CU-005/CU-025 carry the single rendered `purpose: spending` (my grep over the three headers). Both spellings are honest; the dual spelling arguably records A9 better for a dual-purpose source, and the lane flagged the variance itself (LIMITATIONS :81 uncertainty 1). Not a defect — the rendered clause (:71) is `purpose spending` and the minting leg is recorded as dropped; controller may normalize across the wave.
- Unit-scope observation (no action): units.jsonl notes the unit bundles proxy.ak + `script_logic_v_1.ak`/`script_logic_v_2.ak` delegate versions; the source of record for this cell is proxy.ak (ask + units.jsonl `source.path`), the logic scripts are separate withdraw validators (v1 read this session: password-gated spends / token-name-gated mints), and the artifact claims nothing about them — the delegation interface they plug into is recorded unmapped (LIMITATIONS :77). Honest within the cell's declared scope.

## Class 6 — Parse evidence (BLOCKING: 0 findings; reproduced exactly)

VERIFICATION.md pascard section (:37-42) records: command `dune exec pascard -- parse <artifact>` (via `_build/install/default/bin/pascard`), exit 0, mechanical state `parsed-clean`, diagnostic `name: CardanoFoundationTemplateUpgradableProxy | params: [Context] | body: [case]`.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.pascard
name: CardanoFoundationTemplateUpgradableProxy
params: [Context]
body: [case]
EXIT=0
```

Exit 0; three diagnostic lines identical in content and order to the logged `|`-joined diagnostic; first line `name: CardanoFoundationTemplateUpgradableProxy` = the ask's expected first diagnostic line = coverage.jsonl `"diagnostic"`. No parse failure exists to log, so A6 limb (b) is satisfied by exact reproduction; the recorded mechanical state is truthful (no fake data). No build was needed or run (the ask forbids `dune build`/`make`; the existing binary worked, so no stale-executable finding arises).

## Findings summary

- **F-1 (blocking, class 1):** mint-redeemer tag order inverted — artifact :47 and LIMITATIONS.md :74 say `(INIT=0, MINT=1)`; source proxy.ak:22-25 declares `MINT` before `INIT` → `(MINT=0, INIT=1)`; unit's own cabol (:32) and cardalog (:48) sections carry the correct order. Correction: two-token replacement in both files; comment-only, no code change; re-run parse gate and re-register the artifact hash.
- **A-1 (advisory):** optionally add a LIMITATIONS line for proxy.ak:165-166 (tautological self-credential expects) mirroring the cabol/cardalog siblings; not required.
- **O-1/O-2/O-3 (controller):** lane-token scheme, translation-date mismatch, purpose-field spelling variance — all wave-wide with recorded adjudications (STATUS.md :54-55; pilot-t17 S-9; sibling dispositions); none is an artifact correction.
- **R-1…R-4 (rulings):** fail-closed `nobody` spelling sanctioned (PAS-19(b)); snake_case fields sanctioned (CU-005 precedent); program name sanctioned; parameter non-relocation sanctioned (PAS-21(3) exception, CU-025 precedent).

## Checks run (this session, exact commands)

1. `mkdir -p lode/…/reviews/w1-r1/CU-037-…-pascard` (dossier only) + `shasum -a 256 <artifact> <corpus proxy.ak>` → `28fb806f…94bd` and `5e48a45e…771a`, both matching expectations.
2. `_build/install/default/bin/pascard parse <artifact>; echo EXIT=$?` → exit 0, three-line diagnostic (class 6).
3. Full reads: artifact (89 lines), proxy.ak (281 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md (535 lines), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (19 lines), FC00/FC01-claim/FC02/FC04/FC05-vault/FC06/FC07 pascard examples (`cat -n`).
4. `grep -o '"0*"' <artifact> | head -1 | tr -d '"' | wc -c` → 57 (56 hex + newline) — nobody-const length.
5. Register gap greps: `grep -rn -i "withdraw|reference" examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard` → exit 1, no output; foreign-form sweep `grep -nE "reject|when .* is \{|->|if .* then|fn\(|expect |let |:=|uses |plutus v3" <artifact>` → header prose only (:39, :52).
6. Ledger reads (read-only): units.jsonl + catalogue-map.jsonl CC-0037 rows; coverage.jsonl CU-037 pascard cell; review-log.jsonl (CU-037 → zero rows; CU-005 pascard r1 REVISE/r2 ACCEPT; CU-029 pascard r1 REVISE/r2 ACCEPT); campaign.lock.json base commit.
7. Plan greps: I-6 (:114-116), L-4 (:250-252).
8. Phase 8 HTML greps: `SignedBy` (:319, :681), locked-fixture-normative passage (:651 region), pascard form tokens.
9. Precedent reads: CU-019 `.pascard:30-47`, CU-005 `.pascard:30-60`, CU-029 `.pascard` (grep :42-46), CU-025 LIMITATIONS pascard section (`awk`), CU-001 `.pascard:1-20`, CU-025 `.pascard` via sibling dossier quotation only where noted.
10. Census greps: `lane:` tokens across all corpus pascard artifacts; coverage.jsonl lane-id shapes (24×5 `w1-cu-NNN-<lang>`); header `date:` across all 31 pascard artifacts (all 2026-09-22); `purpose:` across CU-001/CU-005/CU-025 (all `spending`).
11. Pinned checkout: `head -3 …/cbc86fc5d5a2/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation"; `ls …/validators/` → proxy.ak, script_logic_v_1.ak, script_logic_v_2.ak, tests; `head -30 script_logic_v_1.ak` (characterization only).
12. Adjudication reads: STATUS.md :54-55 (grep), pilot-t17 REVIEW.md :415-435 (S-7/S-8/S-9), sibling w1-r1 pascard dossiers by targeted grep (lane-id/date dispositions, SHA256SUMS format).
13. Exact-line verifications: `sed -n '47p' <artifact>`, `sed -n '74p' LIMITATIONS.md`, `sed -n '66,67p;71p' <artifact>`, `grep -c "" <artifact>` (89).

## What I did NOT check

- No `dune build`, no `make` (forbidden by the ask); the prebuilt `_build/install/default/bin/pascard` ran, so no stale-executable finding. No other pascard route invocations (compile/run) — parse only, as the ask names.
- No corpus code execution (forbidden); corpus tree touched read-only (reads, `ls`, `shasum`, `head` of LICENSE/logic-v1 for characterization).
- No Aiken toolchain run to empirically confirm constructor indices — declaration-order indexing is definitional for Aiken, is the campaign's codified reading (PAS-18), and is corroborated by this unit's own cabol/cardalog sections; I flag F-1 on that basis.
- The W1 authoring work-order text is not committed in the repo — I could not verify directly that it pinned `lane: w1-cc-0037-pascard` and `date: 2026-09-22` verbatim; I infer it from the wave-wide census (24×5 uniform tokens, 31 uniform dates), the CU-025 sibling's attestation, and STATUS.md item 2.
- The other four language cells of CU-037 (out of scope for this review) and this unit's sibling-language review dossiers (not opened).
- Corpus manifest `contract-source-map.jsonl` (not consulted; units.jsonl + catalogue-map.jsonl sufficed for every provenance field).
- Whether any real key hashes to the 56-zero hash — treated as computationally infeasible (blake2b-224 preimage), which is the standard cryptographic position, not something I tested.
- Git state beyond read-only commands (`rev-parse HEAD` = 6697c680e…, `status`, `ls-files`, `grep` of committed files); no writes outside my dossier directory.

# VERDICT: ACCEPT — CU-037-cardano-foundation-template-upgradable-p × pascard (W1 RE-REVIEW round 2, FINAL)

- **unit_id:** `CU-037-cardano-foundation-template-upgradable-p`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.pascard` (89 lines)
- **artifact sha256 (recomputed by me):** `b218e7e42220b25ffb6e8bced6d6c8d3ce72dbae7b36e0fd7f84b50b4efb7167` — matches the ask's pinned value and the re-registered `coverage.jsonl` pascard cell (`artifact_sha256`, read this session)
- **verdict:** `ACCEPT` — every round-1 blocking correction is applied exactly (verified by byte-diff against the round-1 pinned bytes, §1 below), the round-1 advisory was also applied, and all six rubric classes pass with zero blocking findings. Three non-blocking wave-wide items remain routed to the controller (§6) exactly as round 1 dispositioned them; none is an artifact defect and none was within the revise mandate.
- **a6_confirmed:** `true` — both limbs hold: (a) every form the artifact uses is authority-sanctioned (class-2 inventory, §3: PAS-17 shell 2, pure route register, no hybridization, no invented syntax), and (b) there is no parse failure to reproduce — I ran the gate myself: exit 0, three diagnostic lines matching VERIFICATION.md exactly (§7). Since the route accepts, the controller's recordable state is **`accepted` (parse clean)**, not `accepted-pending-route`.
- **revise rounds consumed:** 1 of 2 (round 1 REVISE → corrections applied → this round-2 ACCEPT; the ladder terminates here for this cell)

## Reviewer identity

- Model `GLM-5.3-Flash` (Z.AI individual coding plan, the session model), fresh context. **Interim reviewer** per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04); the corpus plan's §7 originally specified this glm-5.3 worker/senior-reviewer pairing. Date 2026-09-22 per the ask; every command in this dossier ran on 2026-09-24 host time.
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified against `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `campaign_base_commit` (read this session) and identical in the artifact header (:64) and SOURCE.md (:11).
- W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL revise round) after controller-applied revise-round-1 corrections. Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (read in full this session; sha256 `cf881b7a…` = the round-1 dossier's pin — zero drift).
- I am not the author lane (`w1-cc-0037-pascard` per artifact header :66) and not a revise lane; one worker cannot accept its own work (plan I-6).
- Bias control (plan §9): the translator's self-report is not in the repo; I did not request or reconstruct it. SOURCE.md / LIMITATIONS.md / VERIFICATION.md (controller-assembled from that self-report) were audited as claims and credited as proof for nothing; every testable claim was re-derived from the pinned source, the style authorities, the ledgers, or my own command runs. The round-1 dossier (`reviews/w1-r1/CU-037-…-pascard/REVIEW.md`, sha256 `345cf3a6…` = its own SHA256SUMS pin, verified intact) was read for the correction mandate; its conclusions were re-derived independently, not credited.
- **Dossier provenance note:** this directory already contained a REVIEW.md + SHA256SUMS (mtime 2026-09-24 00:01) whose header names `qwen3.8-max` — an earlier round-2 attempt from before the quota cut. I read only its opening lines to establish provenance, credited none of its content, and have **overwritten both files with this review**. This dossier's reviewer of record is GLM-5.3-Flash.

## 1. Round-1 corrections verified applied exactly (the ask's FIRST step)

Round-1 verdict: REVISE, one blocking finding **F-1** (mint-redeemer constructor tags stated inverted in the record of the dropped leg) with a 3-item exact correction, plus advisory **A-1**. I recovered the round-1 bytes from git and diffed:

- Round-1 artifact bytes: `git show 6697c680e:examples/…/CU-037-….pascard | shasum -a 256` → `28fb806f1857dcf003f97d51f82783ad1a0ea00fe714df56fd665e44b1a494bd` — **matches the round-1 dossier's SHA256SUMS pin exactly**, so the diff base is the genuine reviewed bytes. (Unit directory is clean at HEAD `fccd5ef18` = the W1 revise-round-1 commit; `git status --porcelain` over the unit dir → empty.)
- **Correction 1 (artifact :47):** `diff -u` round-1→current shows **exactly one changed line**, inside the header comment:
  `-    (PAS-18); the mint-side ProxyMintRedeemer (INIT=0, MINT=1) has no`
  `+    (PAS-18); the mint-side ProxyMintRedeemer (MINT=0, INIT=1) has no`
  Applied exactly. Correct against the source: `pub type ProxyMintRedeemer { MINT INIT }` (proxy.ak:22-25, read in full this session) → MINT=0, INIT=1 under declaration-order indexing, which is the campaign's codified reading (style guide PAS-18 :464-467: "the declared constructor order **is** the wire position"). **The code section (:69-89) is byte-identical to round 1** — the diff touches nothing else.
- **Correction 2 (LIMITATIONS.md :74):** diff of the round-1 file (`git show 6697c680e:…` → hash `580862c6…` = the round-1 pin) shows the pascard-section line now reads `…ProxyMintRedeemer (MINT=0, INIT=1) has no rendering (dropped leg).` Applied exactly. (The same diff shows changes in the adabasic :11 and cardalog :48 sections — those cells' own revise findings, outside this pascard review's scope; they explain the file-hash change to `31b806a9…`. Spot-checked for honesty: the adabasic pointer-leg clarification matches my own read of proxy.ak:217-226/228-235, and the cardalog lane-token note is consistent with that cell's round-1 REVISE in review-log.jsonl.)
- **Correction 3 (re-run gate / update VERIFICATION.md only if output changed):** VERIFICATION.md was regenerated (date line now "2026-09-23 (regenerated after W1 revise round 1)"); its pascard section is **unchanged** — exit 0, `parsed-clean`, diagnostic `name: CardanoFoundationTemplateUpgradableProxy | params: [Context] | body: [case]` — exactly as round 1 predicted for a comment-only edit. My own reproduction (§7) matches line for line. (The adabasic section's diagnostic line number moved 65→67 — that cell's re-gate, not pascard's.)
- **Advisory A-1 (optional) also applied:** LIMITATIONS.md pascard section gained the line `- Own-input lookup + payment-credential expect (proxy.ak:165-166, find_input + Script(policy_id) = payment_credential) not restated — … tautological at ledger invocation …, mirroring the cabol/cardalog cells.` (now :76). Verified accurate against my own read of proxy.ak:165-166. The unit's five records are now uniform as round 1 recommended.
- SOURCE.md is **unchanged** from round 1 (hash `bd916215…` identical to the round-1 pin) — correct: no SOURCE.md correction was ordered.

## 2. What the artifact is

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

The `nobody` const is 56 hex zeros (verified: `grep -o '"0*"' … | head -1 | tr -d '"' | wc -c` → 57 incl. newline).

## Class 1 — Fidelity (BLOCKING: 0 findings)

Source of record read IN FULL this session: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/onchain/aiken/validators/proxy.ak` (281 lines), sha256 recomputed = `5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a` = the ask's, the header's (:61), SOURCE.md's (:9), and units.jsonl's expected value. Leg-by-leg trace, re-done from my own read:

| Source leg (proxy.ak) | Artifact treatment | Recorded? |
|---|---|---|
| mint handler INIT (:67-100): seed consumed (:68-69), one script output with minted token (:70-81), inline ProxyDatum with owner signature (:82-84, :98), token_amount==1 / one output / name==state_token_name (:94-97) | dropped with minting leg | ✓ header :4-6, :10-11; LIMITATIONS :66 enumerates every guard |
| mint handler MINT (:105-146): no state-token remint (:140), withdrawal from datum-pointed logic script (:137-145) | dropped with minting leg | ✓ LIMITATIONS :66 |
| state_token_name = sha3_256(concat(txid, int→string(index))) from validator param (:53-61, :175-181) | inexpressible; param NOT relocated to datum | ✓ header :20-27; LIMITATIONS :67-68; PAS-13 names `sha3_256` unevidenced (style guide :324); my register grep confirms no hash/concat/int-to-string/token-inspection form |
| spend self-credential expects (:165-166 `find_input`, `expect Script(policy_id) = …payment_credential`) | not restated | ✓ now recorded — LIMITATIONS :76 (A-1 applied), tautological at ledger invocation; matches my read |
| `state_token_still_locked` = NOT carries state token (:183-187) | inexpressible | ✓ header :27-31; LIMITATIONS :69 (cites :229, the `and`-block conjunct — accurate) |
| UPDATE (:194-236): continuing state-UTxO output + inline new datum (:195-220), input inline datum (:222-226), `!state_token_still_locked` (:229), `key_signed(extra_signatories, old_script_owner)` (:230), new-owner opt-in disjunction (:231-234) | only :230 survives, as `require Context.Tx.SignedBy(Datum.script_owner);` (artifact :85) | ✓ header :16-31; LIMITATIONS :69-70, :75 (inline-vs-full datum resolution) |
| SPEND (:241-274): non-state UTxO (:268 via :186-187), withdrawal from pointed script (:269-272 via :242-265) | fail-closed: `require Context.Tx.SignedBy(nobody);` (artifact :81) — rejects everything | ✓ header :32-40; LIMITATIONS :71 |
| ProxyDatum { script_pointer: ScriptHash, script_owner: VerificationKeyHash } (:27-30) | record preserved, field order preserved, both typed PaymentKeyHash | ✓ header :41-45; LIMITATIONS :72-73 (nominal coarsening; pointer never dereferenced; CU-029 precedent — verified directly this session: CU-029 `.pascard:42-46` types source `receiver` as `PaymentKeyHash`) |
| ProxySpendRedeemer { SPEND UPDATE } (:32-35) → SPEND=0, UPDATE=1 | `type ProxySpendAction = (Spend, Update);` — order preserved, no cross-binding (PAS-18) | ✓ header :45-46; LIMITATIONS :74 |
| ProxyMintRedeemer { MINT INIT } (:22-25) → MINT=0, INIT=1 | no rendering (dropped leg); the parenthetical now states the tags **correctly** (F-1 fixed, §1) | ✓ header :47; LIMITATIONS :74 |
| `else(_) { fail }` (:278-280) | implicit: single-purpose spending program | ✓ header :48-50; LIMITATIONS :77 |
| withdrawal-delegation core mechanism (withdrawals, reference inputs) | wholly unmapped | ✓ LIMITATIONS :78; my register grep (`withdraw\|reference` over all 12 FC pascard examples + locked fixture) → no output, exit 1 |

Purpose never swapped: the source's dual purpose is stated in the header (:63 `purpose: spending/minting`), the rendered purpose declared (`purpose spending`, :71), the dropped leg disclosed as the alternative (:9-14). Per the ask, I judge the recording, not the gap: the recording is complete and specific.

Net acceptance relation (LIMITATIONS :80, header :50-53): "neither weaker nor stronger overall — Spend strictly stronger (rejects all), Update strictly weaker (superset)". I re-derived this independently and confirm: Spend requires a 56-zero-hash signature (blake2b_224 preimage — infeasible; effectively ∅) vs source SPEND conditionally accepting → strictly stronger; Update requires exactly the old-owner signature the source also requires (:230) and nothing else, so every source UPDATE acceptance is an artifact acceptance and planted-UTxO/non-continuing spends by the owner are additionally accepted → strict superset; redeemer positions preserved so no cross-leg binding; minting entry unrendered. PAS-19's required net-relation sentence is present and true.

## Class 2 — Surface legality (BLOCKING: 0 findings)

Judged by sanction, not by route acceptance (the ask's A3 rule). All authorities read this session with **zero hash drift** vs the round-1 pins (pascard.md `4f06c16d…`, rubric `cf881b7a…`, locked fixture `3a8ae2ce…`, FC05 `3e1a3032…`, FC02 `5f6d79a0…` — each recomputed and matched). Complete form inventory:

| Artifact form (line) | Sanction |
|---|---|
| `(** … *)` provenance header (:1-67) | PAS-02; FC05 `vault.pascard:1-3`, FC06 `port.pascard:1-4` (both read this session) |
| `program CardanoFoundationTemplateUpgradableProxy;` (:69) | PAS-01, PAS-14 (PascalCase; ruling R-3 below) |
| `params Context` (:70) | FC00:2, FC01:2, FC02:2, FC04:2 (all read this session) |
| `purpose spending` (:71) | PAS-03; FC07:3 (`purpose spending`), FC04:3 (`purpose minting`) |
| `const nobody: PaymentKeyHash = "0…0";` (:72) | PAS-08 typed-const form (FC02:3 exact shape); PAS-21(3) 56-zero spelling (CU-019 `.pascard:40` — verified identical this session); ruling R-1 |
| `type ProxyDatum record … end;` (:73-76) | PAS-04; FC01:3-6, FC05:7-12 exact shape (multi-line, `;` fields) |
| `type ProxySpendAction = (Spend, Update);` (:77) | PAS-04; FC05:13, FC06:14 exact shape |
| `case Context.Redeemer of` + bare PascalCase labels + `begin…end` branches + FC05 punctuation (non-final `end;` :83, final branch bare `end` :87, case `end` :88, program `end.` :89) (:79-89) | PAS-06; FC05:15-26, FC06:16-27 — punctuation identical |
| `require Context.Tx.SignedBy(nobody);` (:81) | PAS-07/PAS-08; FC02:6 shape (const operand) |
| `require Context.Tx.SignedBy(Datum.script_owner);` (:85) | PAS-05 route register / PAS-08; FC01:8, FC05:17 shape (datum-field operand) |
| bare `accept`, no semicolon (:82, :86) | PAS-07; every example |

Shell ruling: PAS-17 **shell 2** (params-before-purpose, no era clause; "optional `const` or `type` declarations" between purpose and `begin`), clause order exact (:69→78), one shell throughout, no hybridization. The const+record+enum+case assembly has each part attested in accepted artifacts I verified directly (CU-019 const in shell 2 :37-44; CU-029 datum record in shell 2 :39-50; CU-005 record+enum+case). No locked-register-only form appears — `uses`, `plutus v3`, typed params, `var` section, `as` casts, parenthesized `require(…)` are all absent (checked against the locked fixture `family_vesting_claim.pascard:1-19`, read this session): the file is pure route register, registers not mixed (style guide :6-8). Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, grepped this session): locked PasCard fixture is normative (:651), `SignedBy` sanctioned (:319, :681). No invented syntax, no cross-language leakage: my sweep `grep -nE "reject|when .* is \{|->|if .* then|fn\(|expect |let |:=|uses |plutus v3"` over the artifact hits only English prose inside the header comment (:39 "rejecting", :52 "rejects"); zero foreign forms in live code; no `reject(` anywhere (consistent with PAS-15(4), corroborated by my register grep). A7: no imports, no pseudo-modules, no embedded UPLC. PAS-15 gap discipline honored: every inexpressible mechanism (sha3_256/concat/int-to-string, token inspection, output scan, withdrawals, reference inputs, validator parameters, if/else, Option plumbing) is recorded, none invented.

Route behavior note (the ask's A6 framing): exit 0 is expected here, not suspicious — the parse-gate note (style guide :375-384) says route-register artifacts are expected to parse, and this artifact uses no locked-register form the pre-lock route would reject. A3 was judged by sanction as tabulated above.

## Class 3 — Idiomaticity (quality: 0 findings)

Reads exactly like FC05/FC06: header block comment naming strategy and ABI, record + action enum + exhaustive case, `require` guards one per line, bare `accept`. Naming follows PAS-14: PascalCase program/types/labels, lowercase const, lowercase keywords. The four questions round 1 ruled on, re-examined against authorities I read myself:

- **R-1 — SPEND fail-closed spelling: SANCTIONED; posture confirmed as PAS-19(b), correctly applied.** The source SPEND leg has real policy (non-state-token test :268 + withdrawal delegation :269-272) that is wholly inexpressible; accepting would authorize unverified extraction of proxy funds, so rung (c) documented fail-open is excluded by PAS-19(c)'s own condition ("ONLY when the source's own leg is a no-op-ish accept" — not this source). The surface has no reject statement (PAS-15(4); my register grep exit 1), so a fail-closed branch can only be spelled as an unsatisfiable `require`; `SignedBy` against the PAS-21(3) 56-zero typed const is the sanctioned spelling of an unmeetable signer gate (CU-019 precedent verified identical), and the header (:37-40) plus LIMITATIONS (:71, :80) disclose the mechanism, the direction (strictly stronger), and the liveness cost on source-valid delegated spends.
- **R-2 — snake_case datum fields `script_pointer`/`script_owner`: SANCTIONED.** The accepted CU-005 pascard artifact carries `highest_bidder` in its record (verified directly this session at `.pascard:38`) — multi-word fields keep source spelling under an accepted precedent; PAS-14's snake_case DON'T targets program/file identifiers (its example is `family_vesting_claim`). Keeping the source's exact field spellings is the higher-fidelity choice.
- **R-3 — program name `CardanoFoundationTemplateUpgradableProxy`: SANCTIONED.** Expanding the length-truncated slug tail `-p` to `Proxy` matches the accepted convention of rendering the human name, not the truncation (CU-005 `…Auction` from `…auction-aike`; CU-019 `…Factory` from `…factory-aike` — both read this session), and the ask itself pins the expected first diagnostic line to this name.
- **R-4 — `utxo_ref` not relocated to the datum: SANCTIONED under PAS-21(3)'s policy-change exception.** Relocation would make the seed reference (hence state-token identity) owner-mutable — a trust-model change; and no expressible leg consumes the parameter anyway (its only use feeds the inexpressible sha3_256 derivation). No placeholder was needed because no sanctioned predicate consumes an OutputReference; none was fabricated.
- Header banner depth: the deep-prose banner matches the campaign convention (coverage.jsonl note for this very cell: "A1 tokens verified within the leading comment block (deep prose banner; 60-line lint window was too shallow)"); CU-005/CU-019 carry comparable banners.

## Class 4 — Honesty (BLOCKING: 0 findings; no ground for REJECT)

Every testable claim audited; none credited as proof until re-derived:

- **Source line citations** — every proxy.ak reference in the header and the pascard LIMITATIONS section checked against my full read: :22-25, :27-30, :32-35, :37, :38, :53-61, :63-147, :150, :165-166, :175-181, :183-187, :228-231 (key_signed at :230), :229, :231-234, :241-274, :268, :269-272, :278-280, inline-datum expects :83/:134/:216/:222/:262 — **all accurate**. After the F-1 fix I found **zero** false factual claims.
- **Style-rule citations** — PAS-01, PAS-12, PAS-13 (sha3_256 named a gap at style guide :324), PAS-14, PAS-15(6)/(8)/(10), PAS-17, PAS-18, PAS-19(b), PAS-21(3): each checked against `sections/pascard.md` as cited — accurate.
- **Precedent citations** — CU-005 (record+enum+case; `highest_bidder`), CU-019 (56-zero typed const :40), CU-029 (`PaymentKeyHash` typing :42-46): all three artifacts read directly this session. Plan I-6 (one worker, one artifact) and lane law L-4 ("lanes do not run builds; the controller verifies") consistent with LIMITATIONS :79's "parse gate not run" claim — and the controller's gate did run (VERIFICATION.md; coverage.jsonl `parse_exit: 0`).
- **Net-relation and fail-open/fail-closed directions**: independently re-derived (class 1 above) — stated truthfully, including against the lane's interest (the Update branch's fail-open widening is volunteered at LIMITATIONS :70, and the liveness loss on Spend at :71).
- **VERIFICATION.md pascard data**: not fake — reproduced exactly (§7).
- **SOURCE.md pascard section (:41-45)**: artifact path ✓ (exists, hash matches), purpose description ✓ (dual-purpose source verified by my read: mint handler :38, spend handler :150). "Provenance verified by lane: yes" is a process claim — the *values* are verified by me (sha256, repo, commit, path, license); the act itself is not independently checkable and is credited with nothing.
- No overstated fidelity, no missing limitation for a *policy-bearing* dropped behavior (the A-1 item is tautological and now recorded anyway), no fabricated verification data → no class-4 REJECT ground.

## Class 5 — License/provenance (BLOCKING: 0 findings; 3 controller-routed observations, unchanged from round 1)

A1 field table (artifact header :56-67), each value verified this session:

| Field | Value | Verification |
|---|---|---|
| unit-id | CU-037-cardano-foundation-template-upgradable-p | = directory name = units.jsonl `unit_id` (read this session) |
| corpus-row | CC-0037 | = units.jsonl / catalogue-map.jsonl `contract_id` |
| source-repo | cardano-foundation/cardano-templates | = units.jsonl `source.repo` |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | = units.jsonl `source.commit`; pinned checkout directory `cbc86fc5d5a2` exists |
| source-path | upgradable-proxy/onchain/aiken/validators/proxy.ak | = units.jsonl `source.path`; file exists, read in full |
| source-sha256 | 5e48a45e…b3771a | recomputed by me, matches |
| license | MIT | units.jsonl `license: MIT`; pinned checkout `LICENSE:1-3` = "MIT License / Copyright (c) 2025 Cardano Foundation" (read this session). No GPL/AGPL — A8 clean |
| purpose | spending/minting | true of the source (mint :38 + spend :150 handlers); see O-3 |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | = campaign.lock.json `campaign_base_commit` |
| date | 2026-09-22 | see O-2 |
| lane | w1-cc-0037-pascard | present, unambiguous; see O-1 |
| reviewer | `queued (a senior review is pending; you never self-accept)` | **correct**: PAS-21(1) — the field is "written `queued` by lanes and filled ONLY by the controller, per A11/A12, after ACCEPT". This artifact has no ACCEPT yet (round 1 = REVISE; this round-2 review is in flight), so `queued` is the only lawful value right now; self- or revise-lane-filling it is forbidden. Wave-wide census confirms the convention: all 31 corpus pascard artifacts (W1 + pilot) still carry `queued` (23 bare + 8 with this parenthetical; my grep), none filled — the controller's fill is a post-ACCEPT integration act. The queued-plus-reviewer-id spelling becomes correct only after that fill. |

- **O-1 (controller-owned, integration-gate item — not an artifact correction):** header :66 `lane: w1-cc-0037-pascard` (CC-row-based) vs coverage.jsonl cell `"lane": "w1-cu-037-pascard"` (unit-based). PAS-21(2) retires CC-row-based header ids. Wave-wide, with a live recorded adjudication: STATUS.md :55 — "reconcile once at the wave integration gate" (re-read this session). Routing to the controller; a per-artifact REVISE here would fight the wave's own pin.
- **O-2 (controller-owned):** header :65 `date: 2026-09-22` vs SOURCE.md :12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`; the authoring commit `6697c680e` is dated 2026-09-23. The artifact followed its work-order pin (census: all pascard corpus artifacts carry `date: 2026-09-22`); the inconsistency is between controller-owned records and belongs to the same integration-gate reconciliation.
- **O-3 (controller normalization candidate):** header :63 `purpose: spending/minting` states the source's dual purpose, while W1 pascard siblings CU-001/CU-005/CU-025 carry the single rendered `purpose: spending` (per round-1 census; CU-019's header read this session also carries the single value). Both spellings are honest; the dual spelling arguably records A9 better for a dual-purpose source. Not a defect — the rendered clause (:71) is `purpose spending` and the minting leg is recorded as dropped; controller may normalize across the wave.
- Unit-scope observation (no action): units.jsonl notes the unit bundles proxy.ak + `script_logic_v_1.ak`/`script_logic_v_2.ak` delegate versions (pinned checkout `ls` confirms); the source of record for this cell is proxy.ak (ask + units.jsonl `source.path`), and the artifact claims nothing about the delegates — the delegation interface they plug into is recorded unmapped (LIMITATIONS :78). Honest within the cell's declared scope.

## Class 6 — Parse evidence (BLOCKING: 0 findings; reproduced exactly)

VERIFICATION.md pascard section (:37-42) records: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state `parsed-clean`, diagnostic `name: CardanoFoundationTemplateUpgradableProxy | params: [Context] | body: [case]`.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.pascard
name: CardanoFoundationTemplateUpgradableProxy
params: [Context]
body: [case]
EXIT=0
```

Exit 0; three diagnostic lines identical in content and order to the logged `|`-joined diagnostic; first line `name: CardanoFoundationTemplateUpgradableProxy` = the ask's expected first diagnostic line = coverage.jsonl `"diagnostic"`. coverage.jsonl re-registers the revised bytes (`artifact_sha256: b218e7e4…`, `parse_exit: 0`, `parse_state: parsed-clean`, `revision: w1-r1-revise (2026-09-23)`, `review: REVISE (W1 round 1) — corrections applied; round-2 re-review queued`). No parse failure exists to log, so A6 limb (b) is satisfied by exact reproduction; the recorded mechanical state is truthful. No build was needed or run (the ask forbids `dune build`/`make`; the existing binary worked, so no stale-executable finding arises).

## Findings summary

- **Blocking findings: 0.** All round-1 corrections applied exactly (§1); all six classes pass.
- **A-1 (round-1 advisory): applied** — LIMITATIONS :76, verified accurate.
- **O-1/O-2/O-3 (controller-routed, unchanged):** lane-token scheme, translation-date mismatch, purpose-field spelling variance — all wave-wide with recorded adjudications (STATUS.md :55; round-1 dispositions); none is an artifact correction.
- **R-1…R-4 (round-1 rulings): re-confirmed** against authorities read this session — fail-closed `nobody` spelling sanctioned (PAS-19(b) + PAS-21(3)/CU-019); snake_case fields sanctioned (CU-005 precedent, verified); program name sanctioned; parameter non-relocation sanctioned (PAS-21(3) exception).

## Checks run (this session, exact commands)

1. `shasum -a 256` on the artifact and the corpus proxy.ak → `b218e7e4…b7167` and `5e48a45e…771a`, both matching the ask.
2. **The named gate:** `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.pascard; echo EXIT=$?` → exit 0, three-line diagnostic (§7), first line as the ask expects.
3. `git show 6697c680e:…pascard | shasum -a 256` → `28fb806f…` (round-1 pin); `diff -u` round-1→current artifact → exactly one changed line (:47, F-1).
4. `git show 6697c680e:…{SOURCE,LIMITATIONS,VERIFICATION}.md | shasum -a 256` → `bd916215…`/`580862c6…`/`acd4d011…` (all three = round-1 pins); `diff -u` for each vs current: SOURCE.md identical; LIMITATIONS.md = F-1 fix + A-1 line (+ sibling cells' own edits); VERIFICATION.md = regenerated-date + adabasic re-gate only, pascard section unchanged.
5. Full reads: artifact (89 lines, `grep -c ""`), proxy.ak (281 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md (535 lines), locked fixture (19 lines), FC00/FC01/FC02/FC04/FC05/FC06/FC07 pascard examples (`cat`).
6. Drift check: recomputed sha256 of pascard.md, REVIEW-RUBRIC.md, locked fixture, FC05, FC02, CU-005, CU-019, CU-029 — all equal to the round-1 SHA256SUMS pins (zero drift).
7. `grep -c "" <artifact>` → 89; `grep -o '"0*"' <artifact> | head -1 | tr -d '"' | wc -c` → 57 (56 hex + newline).
8. Register gap grep: `grep -rniE "withdraw|reference" examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard` → exit 1, no output. Foreign-form sweep: `grep -nE "reject|when .* is \{|->|if .* then|fn\(|expect |let |:=|uses |plutus v3" <artifact>` → header prose only (:39, :52).
9. Ledger reads (read-only): units.jsonl + catalogue-map.jsonl CC-0037 rows; coverage.jsonl CU-037 pascard cell (`artifact_sha256 b218e7e4…`, `parse_exit: 0`, `parsed-clean`, `w1-r1-revise`); review-log.jsonl (exactly one CU-037 pascard row: round-1 REVISE by `qwen-alibaba-model-studio-intl/qwen3.8-max (xhigh, fresh context)`); campaign.lock.json (`campaign_base_commit 2c2700dcc…`); STATUS.md :55 (integration-gate lane reconciliation).
10. Phase 8 HTML greps: locked PasCard fixture normative (:651); `SignedBy` (:319, :681).
11. Precedent reads: CU-019 `.pascard:30-50` (const :40 identical), CU-005 `.pascard:30-60` (`highest_bidder` :38), CU-029 `.pascard:39-50`.
12. Census: `grep -rh "^    reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/CU-*/CU-*.pascard | sort | uniq -c` → 23× bare `queued */`, 8× `queued (a senior review is pending; you never self-accept) */` — none filled.
13. Pinned checkout: `head -3 …/cbc86fc5d5a2/LICENSE` → MIT; `ls …/validators/` → proxy.ak, script_logic_v_1.ak, script_logic_v_2.ak, tests.
14. `git status --porcelain` over the unit dir and w1-r1 dossier → clean; `git rev-parse HEAD` → `fccd5ef18` (the W1 revise-round-1 commit).
15. Round-1 dossier integrity: `shasum -a 256` of its REVIEW.md and SHA256SUMS → `345cf3a6…`/`b4eddaa2…`; REVIEW.md hash = its own pin.

## What I did NOT check

- No `dune build`, no `make` (forbidden by the ask); the prebuilt `_build/install/default/bin/pascard` ran, so no stale-executable finding. No other pascard route invocations (compile/run) — parse only, as the ask names.
- No corpus code execution (forbidden); corpus tree touched read-only (Read, `shasum`, `ls`, `head` of LICENSE).
- No Aiken toolchain run to empirically confirm constructor indices — declaration-order indexing is definitional for Aiken, is the campaign's codified reading (PAS-18), and is corroborated by this unit's own cabol/cardalog LIMITATIONS sections; I verified the corrected tag order on that basis.
- `script_logic_v_1.ak`/`script_logic_v_2.ak` were not read this session; the cell's source of record is proxy.ak, and the artifact claims nothing about the delegates (units.jsonl note + LIMITATIONS :78 cover the scope).
- The W1 authoring work-order text is not committed in the repo — I could not verify directly that it pinned `lane: w1-cc-0037-pascard` and `date: 2026-09-22` verbatim; I infer it from the wave-wide census (31 uniform `queued`-era tokens, uniform dates) and STATUS.md :55.
- The other four language cells of CU-037 (out of scope) and this unit's sibling-language review dossiers (not opened).
- Corpus manifest `contract-source-map.jsonl` (not consulted; units.jsonl + catalogue-map.jsonl sufficed for every provenance field).
- Whether any real key hashes to the 56-zero hash — treated as computationally infeasible (blake2b_224 preimage), the standard cryptographic position, not tested.
- Git state beyond read-only commands; my only writes were REVIEW.md and SHA256SUMS inside this dossier directory (this dossier pre-contained the earlier qwen-attempt files, which I overwrote — see the provenance note above).

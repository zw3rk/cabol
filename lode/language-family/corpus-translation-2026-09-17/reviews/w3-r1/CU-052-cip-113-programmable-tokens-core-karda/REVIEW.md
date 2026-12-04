# Senior review (W3 round 1) — CU-052-cip-113-programmable-tokens-core × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six rubric
classes. The route rejects the artifact at the campaign base commit (`karda check`
exit 1, diagnostic reproduced by me byte-identical to `VERIFICATION.md:35` **and** to
the locked fixture's own baseline rejection), so the controller-side recording is
**accepted-pending-route** per rubric §5 and the ask's verdict law. The artifact takes
the KRD-17 no-export posture for a whole-body minting-endpoint source (the accepted
CU-201 disposition), registers no entry, and translates the one policy-bearing kernel
this surface can express — `transfer_scope_covers` (source :343-350) — as the
KRD-08 threshold-count idiom, with the input re-spelling recorded as a deviation
whose exactness I re-derived from the pinned type declaration rather than crediting.
Every other policy leg of `validators/issuance_mint.ak` is recorded twice over (in
the artifact's own slash-comment header and in the `LIMITATIONS.md` karda section)
with source line citations I re-verified one by one against a full read of the
pinned source and the `lib/types.ak` declaration it depends on. Five non-blocking
observations (§8) are controller-owned; **none requires an artifact line change**.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.karda` — 95 lines (`grep -c ''`), sha256 `c82820bcc421d7f64dbebe9118ca2ee7b466a2eb1be3074246cec98aee8ed8ae` = the hash the ask names (my `shasum -a 256`, check 1). `git status --porcelain` on the unit directory is empty (check 16); the file is committed at `fca30f675` ("corpus-idiomatic: W3 wave authoring (T-19) — 24 units × 5 languages, controller r1 gate passed") — unmodified by me.
- **Corpus source of record (read in full, 351 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cip113-programmable-tokens/9db7e0629a15/validators/issuance_mint.ak` — sha256 `eb9a07bafcdcd004fae48f8146981b799c95af083b5f4002606f37c62b0e982b` = the expected value in the ask, in the artifact header (:6) and in `SOURCE.md:9` (check 2). Read and hashed only; **no corpus code executed**.
- **Corroboration read:** `lib/types.ak` of the same pinned snapshot (120 lines) — the `RegistryProof` declaration at :10-15 that the kernel's exactness argument turns on, plus `TransferRedeemer` :27-31 and `ThirdPartyRedeemer` :53-60; the pinned `LICENSE` (Apache License 2.0). Read this session.
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines), `LIMITATIONS.md` (83 lines; karda section = :52-65), `VERIFICATION.md` (43 lines; karda section = :30-35) — all read in full this session; every testable claim re-derived from primary evidence (§4).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, 337 lines); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 6); Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 6; regions read this session: 186-194 literal-decision table, 425-450 locked-fixture prose, 865-988 Karda actions LD-K1/K2/K3 incl. the LD-K1 reduction fragment at ~:878-881, 1204-1217 conformance gates, 1260-1290 open decisions); `REVIEW-RUBRIC.md` (80 lines) and `HARNESS.md` (:24 route table, :73 baseline route evidence); canonical example `examples/family/contracts/FC03-multisig-threshold/karda/port.karda` (:28-33 threshold idiom); precedent artifacts `CU-201-nft-mint.karda` and `CU-084-transaction-level-minting.karda` read in full with their pilot-r1 dossiers (check 15).
- **Corpus catalogue:** row CC-0052 in `catalogue/tables/contract_catalogue.jsonl` — "CIP-113 programmable tokens — core", Category "Token / policy framework", Primary URL `https://github.com/cardano-foundation/cip113-programmable-tokens` — matches the ask and `SOURCE.md:3-6`. The row's "Script purpose: Minting + spending + governance" is the row-level classification of the whole 58-file repo (W3-selection.md:97 "58-file split; issuance_mint.ak main"); the pinned source of record is a **single minting validator**, and the artifact's `purpose: minting` matches it (§1).

## Reviewer identity

- Model: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), reasoning **max**,
  **fresh context**. Date **2026-09-27** (ask-pinned reviewer date; host clock reads
  2026-09-28). Review provider per the user's **2026-09-28 direction** after the Kimi
  allowance was exhausted (fourth substitution, CLAUDE.md "Fourth review-provider
  substitution — 2026-09-28 (GLM-5.3 for the W3-r1 remainder)"; fallback law:
  DEFECT-REMEDIATION-PACKET §2). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (given by the ask; = artifact header :9;
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → true, check 12). **W3 review round
  1** (campaign plan T-21). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not
  request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from
  that self-report, so I treated every claim in them as an assertion to test, never as
  proof — §4 lists each testable claim and the primary evidence I checked it against.
- **Writes:** only this dossier directory (`…/reviews/w3-r1/CU-052-cip-113-programmable-tokens-core-karda/`):
  `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`,
  `STATUS.md`) created, modified or staged — and none read either (review-round
  existence was established from the `reviews/` tree, check 14; the W3 census figure
  in `SOURCE.md` is accordingly reported not-checked, §9). No write to `src/`, `test/`,
  `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any
  locked-surface migration dossier, or
  `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and
  everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no
  `make`** — the pre-existing `_build/install/default/bin/karda` was used as-is
  (staleness checked, §6). Corpus read + hashed, never executed. No branch switch.

---

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

The source (`validators/issuance_mint.ak`, 351 lines) is a **single-purpose minting**
Aiken validator: `validator issuance_mint(…4 params…)` (:20-38) whose only live
endpoint is `mint(redeemer: MintingRegistryProof, own_policy: PolicyId, self:
Transaction)` (:39) and whose every other purpose fails — `else(_) { fail }` (:138-140).
The artifact header states exactly this (:16-19) and the line citations are exact.

**Purpose never swapped (A9):** header :8 `/ purpose: minting`; **no entry is stated
and nothing is exported** — in particular no `PlutusV3.spendingValidator` is applied,
which is the only purpose-fixing combinator on this surface and would have swapped the
purpose the source declares (header :19-23; KRD-15(2): the frozen extension list is
exactly module/`imports:`/`constrType`/`cast`/`spendingValidator`/`exportValidator`,
verified at authority lines 1267-1269 read this session). Not a dual-purpose *file*,
so no purpose-gap recording is owed; the row-level "Minting + spending + governance"
is the repo-wide classification, and the pinned source of record is the issuance rung.

**Traceability table** — every policy-bearing source element → artifact or record
(all citations re-verified against my full read of the source; `lib/types.ak` read
for the redeemer/proof declarations):

| Source | Where it lands | Verified |
|---|---|---|
| `minting_logic_invoked` :45-51 — `list.any(self.withdrawals, fn(wdrl){ let Pair(cred,_) = wdrl; cred == minting_logic_cred })`, the substandard's proof-of-instance | **untranslated, recorded**: header :41-44 (item 1); LIMITATIONS :56 (KRD-15(6): no withdrawals TxInfo view) | ✓ :45-51 exact; `self.withdrawals` is TxInfo field 12 — not among the documented checked views, whose only exemplar is `tx[`validity;`from]` (KRD-06/authority :977-981) |
| `custody_ok` thunk :58-60 and `no_escape` :157-176 — no `own_policy` token at any non-PLB output; `expect Some(Inline(_))` stake credential :166; `prog_assets.is_seizable_output_shape(output)` :170 (no datum hash, no reference script); `dict.is_empty(assets.tokens(output.value, own_policy))` :172 | **untranslated, recorded**: header :45-51 (item 2, all four sub-requirements named); LIMITATIONS :57 (KRD-15(5)) | ✓ :157-176 exact; each sub-check confirmed at the cited lines; output/value/credential traversal is pre-lock-only (KRD-15(5)) |
| `OutputIndex { index }` arm :88-105 — `list.at(self.outputs, index)`, `expect Some(output)`, `verify_registry_node(output, …)`, `custody_ok()?` | **untranslated, recorded**: header :52-58 (item 3); LIMITATIONS :58 (KRD-15(4) in-policy constructor dispatch pre-lock only; positional `list.at` + expect-Some unattested) | ✓ :101-104 exact |
| `RefInput { index }` arm :107-125 — `list.at(self.reference_inputs, index)`, `verify_registry_node(ref_input.output, …)`, `or { delegate_covers_own_registry_node(self.redeemers, self.reference_inputs, params_policy, index), custody_ok()? }` | **untranslated, recorded**: header :52-58 (item 3, "a delegate validator MAY enforce custody instead, with local custody as the fallback"); LIMITATIONS :58 | ✓ :109-124 exact, incl. the or-fallback at :114-124 |
| `verify_registry_node` :178-198 — `assets.has_nft_strict(output.value, registry_node_cs, own_policy)` :194 (asset name MUST equal own_policy), `expect_inline_datum` :195, `expect registry: RegistryNode` :196, `registry.key == own_policy` :197 | **untranslated, recorded**: header :59-63 (item 4, all four sub-checks named); LIMITATIONS :59 | ✓ :178-198 exact |
| `delegate_covers_own_registry_node` :222-265 — `list.find` over reference inputs by the params NFT :229-239, `None -> False` :240, `unconstr_fields` of the coordination datum :242, `or { transfer leg :247-253, third_party leg :257-261 }` | **untranslated, recorded**: header :64-73 (item 5, incl. "read the LIVE delegate credentials from its datum fields 2 and 3" — matching the source's own parameter comment :30-33); LIMITATIONS :60 | ✓ :222-265 exact; `params.transfer_cred_field` / `params.third_party_cred_field` at :248/:259 |
| `find_tp_redeemer` :288-306 and `find_transfer_redeemer` :311-329 — recursive `Pairs<ScriptPurpose, Data>` walk, `Withdraw(c)` + `c == cred`, expect-decode of the redeemer | **untranslated, recorded**: header :64-73 (item 5 names both); LIMITATIONS :60 | ✓ both functions inside the :222-329 span the header cites |
| `third_party_covers_own_registry_node` :273-283 — `registry_node_idx == own_registry_node_idx` | **untranslated, recorded**: header :64-73 (item 5 names it); LIMITATIONS :60 | ✓ :280-281 exact — see observation O-3 (its pure equality is trivially expressible; recorded, so no silent simplification) |
| `transfer_scope_covers` :343-350 — `let TransferRedeemer { proofs, .. }`, `let expected_proof = TokenExists(own_registry_node_idx)`, `list.any(proofs, fn(proof){ expected_proof == proof })` | **translated**: artifact :92-95 `transferScopeCovers:{[proofNodeIndices;ownRegistryNodeIdx] coveredCount:+/ownRegistryNodeIdx=proofNodeIndices; coveredCount>=1 };` | ✓ exactness re-derived, §1.1 |
| final composition :128-135 — `and { minting_logic_invoked?, valid_minting? }` | **untranslated, recorded**: header :74-76 (item 6, "an issuance without the substandard's withdrawal proof rejects even when custody or delegation holds"); LIMITATIONS :62 | ✓ :128-135 exact; conjunction order preserved in the record |
| `else(_) { fail }` :138-140 | header :18-19 ("whose every other purpose fails (lines 138-140)") | ✓ exact |
| the four validator parameters :22 `programmable_logic_base`, :24 `registry_node_cs`, :26 `minting_logic_cred`, :37 `params_policy` | **recorded as contract comments, not symbols/literals**: header :29-36 with the four exact line cites; LIMITATIONS :55 (KRD-12 no frozen identity-literal spelling; KRD-19(3) no stated entry or datum module to relocate into) | ✓ all four line cites exact; grep confirms no identifier or literal for any of them appears in artifact code (check 9) — they exist only in `/` comments |

**No silent simplification.** Every dropped leg has both an in-artifact record
(header items 1-6, :38-76) and a `LIMITATIONS.md` karda entry (:54-62). I found no
source obligation without a record, and no record without a source obligation.

**Net acceptance relation (KRD-17's mandatory sentence) — verified TRUE, not
credited.** Header :24-27 and LIMITATIONS :54 claim the artifact **admits nothing —
strictly stronger (reject-all by absence of an entry)**. I verified the premise
myself: the artifact's only code is the unregistered top-level binding
`transferScopeCovers` (:92-95); there is no `exportValidator` registration anywhere in
the file (grep, check 9), and entry selection on this surface is explicit and
name-blind — "No entry is selected from the spelling `compiledValidator`" (authority
:441-443; KRD-05), "Karda requires explicit export registration" (authority :1212).
With no registered entry there is no script to apply, so the accepted set is empty ⊊
the source's (which accepts custody-proven mints under either proof mode). Strictly
stronger, as claimed.

### 1.1 The one expressed kernel — exactness re-derived (not credited)

Header :78-90 and LIMITATIONS :61 claim: the proofs arrive "as the node indices of
their TokenExists entries", this is "a recorded deviation", and it is **exact**
because "a non-TokenExists proof never equals TokenExists(idx) in the source's own
equality, so filtering it out first cannot change the verdict". I tested that claim
against the pinned type declaration rather than the docs:

- `lib/types.ak:10-15` (read this session):
  `pub type RegistryProof { TokenExists { node_idx: Int } / TokenDoesNotExist { node_idx: Int } }`
  — exactly two variants, both single-`Int`.
- Source :347-349: `expected_proof = TokenExists(idx)`, then
  `list.any(proofs, fn(proof: RegistryProof) { expected_proof == proof })`.
  Aiken constructor equality is tag-then-fields, so `TokenExists(idx) == proof` is
  true **iff** proof is `TokenExists` with `node_idx == idx`; a `TokenDoesNotExist`
  with the same index is a different tag and never matches.
- Artifact :92-95 with the recorded input domain ("node indices of their TokenExists
  entries" — a filter-then-map): `+/ (ownRegistryNodeIdx = thoseIndices) >= 1` is
  true iff some `TokenExists` entry carries `ownRegistryNodeIdx`.

The two predicates are therefore the same function of `proofs`. **The exactness claim
is TRUE.** Empty edge: `list.any []` is `False` and `+/` over an empty vector is `0`,
`0 >= 1` false — matching on both sides, exactly as header :87-90 states. The
parameter-domain re-spelling (indices in, not `RegistryProof` values) is the same
recorded-deviation class as the accepted CU-084 precedent's "amounts parameter"
(CU-084 `.karda:36-38`, pilot-r1 ACCEPT), and "constructor construction/comparison
unattested" (LIMITATIONS :61) is accurate — no constructor-literal form is in the
frozen extension list (KRD-15, authority :1267-1269).

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS** — judged by sanction, not by route acceptance

The file's non-comment content is exactly four lines (check 9: `grep -n -v '^/'` →
:92-:95 plus two blank separators :13/:91). Form-by-form:

| Artifact line | Form | Sanction |
|---|---|---|
| :1-12 | `/`-slash A1 provenance header, one `/` per line, `/` at line start | KRD-02; authority :984-987 ("A slash starts a comment at the beginning of a line or after whitespace"), :1209; fixture :1 same device |
| :14-90 | `/`-slash narrative comments (incl. lone `/` separator lines :28/:37/:77) | KRD-02; CU-201 :23 / CU-084 :49 same device in accepted artifacts |
| :92 | `transferScopeCovers:{[proofNodeIndices;ownRegistryNodeIdx]` | q named lambda binding, semicolon-separated parameters — fixture :3 `claimLogic:{[tx;datum]` verbatim shape; KRD-15 sanctions "q bindings/lambdas/application"; KRD-11 lowerCamelCase |
| :93 | `coveredCount:+/ownRegistryNodeIdx=proofNodeIndices;` | `+/` reduction over an inline `<scalar> <cmp> <vector>` mask = KRD-08's DO and the authority's own LD-K1 supplemental fragment `allPositive:&/0<amounts;` (authority ~:878-881, read this session); accepted precedent CU-084 `.karda:58` `movedCount:+/0<>amounts;` (pilot-r1 ACCEPT, its REVIEW.md:164 adjudicates exactly this shape) |
| :94 | `coveredCount>=1` | comparison with an arbitrary-precision integer literal — fixture :5 uses `>=`; `FC03-…/karda/port.karda:32` `enough: count >= 2`; KRD-12 integer literals |
| :95 | ` };` | fixture :7 identical closing shape; final expression carries no trailing semicolon, as in fixture :6 and CU-084 :60-61 |
| *(absent)* | no `imports:`, no combinator, no `exportValidator` | KRD-17: "When the whole policy is inexpressible, reject-all and no-export are permitted postures … no-export as withholding the `exportValidator` registration — DO (CU-084/CU-201 karda)". CU-084 (one expressible kernel, no imports/entry/export) and CU-201 (no code at all) are both accepted with exactly this shape |

**No invented syntax, no retired syntax, no cross-language leakage (A3/A7, plan §3).**
Scans run this session (check 9): pure ASCII (`LC_ALL=C grep -n '[^ -~]'` → nothing);
zero percent-comment lines (`grep -n '^ *%'` → nothing); every hit for a pre-lock or
foreign token (`plutus:`, `on Tag`, `ctx`, `SCRIPT-CONTEXT`, `USAGE`, `TARGET`,
`USES`, `end.`, `:-`, `accept`, dossier algebra `select`/`join`/`align`/`lookup[`/
`covers`/`0v`, projection suffixes `int'`/`sha256'`/`lovelace'`/`credential'`,
`cast[`, `constrTag`, `unwrapJust`, `module`, `imports:`, `constrType`,
`spendingValidator`, `exportValidator`, `require[`) falls inside a `/` comment line —
none appears in code. No 28-byte/32-byte identity literal and no fabricated policy id
is embedded (KRD-12 respected: the four source parameters are prose, never spelled).
No embedded UPLC, no pseudo-import (there is no import at all). Byte-level check
(`cat -A` on :92-95): LF endings, no tabs, no trailing whitespace, file ends with a
newline.

**W3-specific minting-shell hazard: not triggered.** The ask warns that
`Context.Tx.MintsExactlyOne` / `Context.Tx.AuthoritySpent` FC04 forms are sanctioned
only under the canonical minting shell without the v3 pragma, and that
v3-pragma-plus-mint-forms is a known grammar failure. This artifact contains **no**
FC04 form and **no** `plutus:` pragma of any kind (check 9) — the hazard does not
apply.

## 3. Class 3 — Idiomaticity (quality, A4): **PASS** — no findings

The file reads as the accepted CU-084 karda artifact with this unit's kernel
substituted: same layer discipline (slash comments only, no pre-lock mixing, KRD-01),
same one-pure-lambda-over-an-unregistered-binding shape, same mask→count→threshold
order as KRD-08's canonical FC03 (`flags: … / count: +/ flags / enough: count >= 2`,
`FC03-…/karda/port.karda:30-32`), lowerCamelCase throughout (`transferScopeCovers`,
`proofNodeIndices`, `ownRegistryNodeIdx`, `coveredCount` — KRD-11, paralleling
`claimLogic`), and a short lowercase per-leg boolean binding (`coveredCount` —
KRD-11). The prose header documents the purpose posture, the four parameters, all six
inexpressible legs with source line cites, the deviation and its exactness argument,
and the empty-edge match — the campaign's disclosure idiom as practiced by CU-201 and
CU-084. **No W3 deviation from an accepted precedent without justification**: the
no-export posture is CU-201's, the kernel-as-bare-lambda posture is CU-084's, and
LIMITATIONS :65 cites both. No rule id is violated and no rewrite is suggested.

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS** — every testable claim re-derived

`LIMITATIONS.md` exists with a karda section (A10 ✓). Claim-by-claim audit — each row
is my own verification, none credited from the docs:

| # | Claim (location) | My verdict | Evidence |
|---|---|---|---|
| H1 | "No minting combinator on the locked surface (KRD-15(2)): no entry stated, nothing exported … net acceptance relation: the artifact admits nothing — strictly stronger (reject-all by absence of an entry)" (LIMITATIONS :54; header :19-27) | **TRUE** | KRD-15(2) + authority :1267-1269 (frozen list has no minting combinator); grep shows no `exportValidator`/`spendingValidator`/`imports:` in code (check 9); §1 net-relation derivation from KRD-05/authority :441-443, :1212 |
| H2 | "Four source validator parameters … have no locked home (no identity literals per KRD-12; no entry/datum module to relocate into per KRD-19(3)) — recorded as contract comments, not symbols or placeholder literals" (LIMITATIONS :55; header :29-36) | **TRUE** | :22/:24/:26/:37 line cites exact; KRD-12 + authority :190-192, :1280-1281 (spelling an open decision); KRD-19(3); grep — the four names occur only in `/` comment lines (check 9) |
| H3 | minting_logic_invoked "not expressed — needs the withdrawals TxInfo view (KRD-15(6))" (LIMITATIONS :56) | **TRUE** | :45-51 exact; the documented checked views' only exemplar is `tx[`validity;`from]` (KRD-06, authority :977-981); KRD-15(6): "TxInfo views beyond the documented ones … are unsanctioned guesses" |
| H4 | no_escape "not expressed — needs outputs traversal, address/credential, and value-token views (KRD-15(5)); carries the inline-stake-credential and seizable-shape requirements" (LIMITATIONS :57) | **TRUE** | :157-176 exact; all four sub-requirements present in the record; KRD-15(5) ledger-traversal views are pre-lock only |
| H5 | "OutputIndex/RefInput redeemer dispatch … not expressed — in-policy constructor dispatch is pre-lock only (KRD-15(4)) and positional list.at with expect-Some is unattested" (LIMITATIONS :58) | **TRUE** | :87-126 exact; KRD-15(4) cites `FC05-…/karda/port.karda:13-27` as pre-lock route only; no positional-index form exists in the locked list (KRD-15) |
| H6 | verify_registry_node "not expressed — needs NFT-value inspection (has_nft_strict), inline-datum extraction, and RegistryNode datum decode" (LIMITATIONS :59) | **TRUE** | :178-198 exact; none of the three is in KRD-15's locked list |
| H7 | delegation group (incl. `third_party_covers_own_registry_node` by name) "not expressed — needs the reference-inputs view, ScriptPurpose construction/matching, redeemer-map lookup, and raw constructor-field access" (LIMITATIONS :60) | **TRUE** | :222-329 exact (fn spans :222-265, :273-283, :288-306, :311-329); none of the four capabilities is in KRD-15's locked list |
| H8 | "transfer_scope_covers expressed with a recorded deviation: proofs arrive as the node indices of their TokenExists entries … exact for the source's equality because a non-TokenExists proof never equals TokenExists(idx) (source lines 343-350)" (LIMITATIONS :61; header :78-90) | **TRUE** | §1.1 — re-derived from `lib/types.ak:10-15` (two Int-carrying variants) + :347-349 |
| H9 | "Final composition minting_logic_invoked AND valid_minting (lines 128-135) kept as contract comment, not code" (LIMITATIONS :62) | **TRUE** | :128-135 exact; appears only at header :74-76 |
| H10 | "Syntax check not run: the ask prohibits running builds/parsers/compilers … controller verifies at the integration gate" (LIMITATIONS :63) | **TRUE and honest** | the karda records claim no command output of their own; `VERIFICATION.md:30-35` presents the gate as controller-run, and my independent reproduction matches it byte-for-byte (§6); `HARNESS.md:73` records the same baseline |
| H11 | Lane uncertainty note: kept the kernel "per KRD-17 rung (a) and the accepted CU-084 precedent (validateMintMinimal); a reviewer may prefer the pure CU-201 all-contract form — dropping the lambda would not change the acceptance relation (still no-export)"; `list.any` "spelled as the threshold-count idiom (CU-084's accepted shape …); membership … is the equally sanctioned alternative" (LIMITATIONS :65) | **TRUE as to precedent and convention; adjudicated as to posture** | CU-084 `.karda:57-61` and its pilot-r1 ACCEPT dossier verified real (check 15); CU-201 `.karda` and its pilot-r1 ACCEPT dossier verified real; the acceptance-relation claim is correct (no registration either way). Membership `(x) in v` is indeed equally sanctioned (KRD-15, fixture :4) — the choice between them is taste, not correctness. My adjudication of the rung question is §8 O-3 |
| H12 | `SOURCE.md` karda block (:35-39): artifact path, "Purpose (header): minting", "Provenance verified by lane: yes" | **TRUE** | path exists and hashes to the ask's value (check 1); header :8 is `minting`; provenance re-verified independently by me (check 2) |
| H13 | `SOURCE.md` per-language artifact list (:17-46) and corpus-row data (:3-12) | **TRUE** | all five sibling artifacts exist in the unit directory (`ls`, check 1); row CC-0052 data matches the catalogue jsonl (check 4); source sha256 = my own computation. `SOURCE.md:14-15`'s "120/120 provenance_ok" census figure is controller-side — see §9 (not checked, no ledger read) |

**No fabricated verification data, no overstated fidelity claim, no missing
limitation.** The one place a reviewer could press — the header sentence "What the
locked surface does express, kept as code: the pure decision kernel of
transfer_scope_covers" (:78-79) — is not an exhaustive expressibility claim once
`LIMITATIONS.md:60` explicitly names `third_party_covers_own_registry_node` as not
expressed; the record as a whole is not misleading (O-3). Dates agree across all
three companions (`SOURCE.md:12`, `VERIFICATION.md:3`, header :10 all read
2026-09-27) — no duality to record.

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS**

Header :1-12 carries every A1 field, each verified against primary evidence:

| Field | Value | Verified |
|---|---|---|
| `unit-id` :1 | `CU-052-cip-113-programmable-tokens-core` | ✓ = directory name = the ask |
| `corpus-row` :2 | `CC-0052` | ✓ = catalogue jsonl row "CIP-113 programmable tokens — core" = the ask |
| `source-repo` :3 | `cardano-foundation/cip113-programmable-tokens` | ✓ = catalogue Primary URL = pinned checkout path = the ask |
| `source-commit` :4 | `9db7e0629a1509cc9d41d069f0ef0ed251601173` | ✓ = pinned checkout directory prefix (`…/cip113-programmable-tokens/9db7e0629a15/`) = the ask |
| `source-path` :5 | `validators/issuance_mint.ak` | ✓ file exists at that path under the pin = the ask |
| `source-sha256` :6 | `eb9a07ba…e982b` | ✓ **my own `shasum -a 256`** on the pinned file = this value = `SOURCE.md:9` = the ask (check 2) |
| `license` :7 | `Apache-2.0` | ✓ the pinned checkout's `LICENSE` opens "Apache License / Version 2.0, January 2004"; the corpus license record `licenses/cardano-foundation/cip113-programmable-tokens/9db7e0629a15/LICENSE` is byte-identical to it (same sha256 `a29b69fa…67c7`, check 4). Permissive — **A8 ✓**, no GPL/AGPL, no user decision owed |
| `purpose` :8 | `minting` | ✓ §1 (A9) |
| `base-commit` :9 | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | ✓ = the ask; `git cat-file -t` → `commit`; `git merge-base --is-ancestor … HEAD` → true (checks 11-12) |
| `date` :10 | `2026-09-27` | ✓ present; the W3-wave-pinned header value — every W3 karda artifact sampled carries `2026-09-27` (census of 5 unit headers, check 13). Agrees with `SOURCE.md:12` and `VERIFICATION.md:3` |
| `lane` :11 | `w3-cu-0052-karda` | ✓ present; matches the wave-wide W3 lane-token shape `w3-cu-NNNN-karda` carried by every W3 karda sibling header I sampled (check 13) and the 24-unit W3 census (check 10). Unit-based per KRD-19(2); the pilot-era `pilot-cc-NNNN-karda` shape is retired and not used |
| `reviewer` :12 | `queued` | ✓ **correct**: bare `queued` per KRD-19(1) and the ask's rule, because this artifact has been through **no** earlier review round — no `CU-052-…-karda` dossier exists under `reviews/pilot-r1`, `pilot-r2`, `pilot-t17`, `w1-r1`, `w1-r2`, `w2-r1`, `w2-r2` or `w3-r1` before this one (check 14) |

`SOURCE.md` and the artifact agree on repo/pin/path/sha/license/purpose; no
provenance field is missing or wrong.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

`VERIFICATION.md:30-35` records, for karda: command `dune exec karda -- check
<artifact>` "(executed via `_build/install/default/bin/karda`, snapshot copy)",
**exit 1**, mechanical state **parse-rejected-route-prelock**, diagnostic
``karda syntax line 1, column 1-line 1, column 1: unexpected character`` — exactly
the mechanical-state law and first-diagnostic line the ask names.

**I reproduced it myself** (check 7), from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit code and diagnostic **byte-identical** to the recorded values.

**Control run proving the rejection is route-level, not artifact-level** (check 8):
the same binary on the sanctioned locked fixture gives the *same* result:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

This matches the campaign's own baseline evidence (`HARNESS.md:73` "karda `check` —
exit 1, `karda syntax line 1, column 1: unexpected character`") and
`sections/karda.md:239-252` ("the route still speaks the pre-lock surface and
**rejects the locked fixture**"; `parse` is not a karda subcommand). Since the golden
fixture is rejected at line 1 column 1 exactly as this artifact is, the failure is
the pre-lock route's, and per rubric §5 the artifact must **not** be weakened to
please it.

**Executable present and not stale** (check 5): `_build/install/default/bin/karda` →
`../../../default/src/karda/karda_main.exe` (real file, mtime Sep 28 02:09);
`find src/karda -newer _build/default/src/karda/karda_main.exe -type f` → **empty**
(0 files), so no `src/karda` source is newer than the binary. **I did not build**
(`dune build`/`make` forbidden by the ask); no missing or stale executable was found,
so there is no such finding to record.

**A6 determination — both limbs satisfied:** (a) every locked-surface form the
artifact uses is sanctioned by the locked fixture / Phase 8 authority / style guide —
established form-by-form in §2; (b) the parse failure is reproduced (by me, this
session, on the artifact *and* the fixture control) and logged in `VERIFICATION.md`.
⇒ **a6_confirmed: true**, and the controller may record **accepted-pending-route**,
re-verified at the wave integration gate. Per the ask, I judged A3 by sanction, not by
route acceptance; the nonzero exit is evidence, not a defect.

## 7. Checks run (this session, in order)

1. `ls -la` on the unit directory (8 files: `.abas` `.cabol` `.clog` `.karda` `.pascard` + 3 `.md`); `shasum -a 256` on the artifact → `c82820bc…ed8ae` = the ask's value; `grep -c ''` → 95 lines.
2. `shasum -a 256 <pinned issuance_mint.ak>` → `eb9a07ba…e982b` = the ask's expected value = header :6 = `SOURCE.md:9`; then **read the source in full** (351 lines).
3. Corroboration reads in the same pinned snapshot: `lib/types.ak` in the :1-70 region (`RegistryProof` :10-15, `TransferRedeemer` :27-31, `ThirdPartyRedeemer` :53-60), `head` of `LICENSE` → Apache License 2.0; `ls` of the pinned repo's `validators/` and `lib/`.
4. Corpus licence record `licenses/cardano-foundation/cip113-programmable-tokens/9db7e0629a15/LICENSE` hashed → byte-identical to the repo `LICENSE` (both `a29b69fa…67c7`); catalogue row CC-0052 read from `catalogue/tables/contract_catalogue.jsonl` (contract name / category / Primary URL / Script purpose fields).
5. Staleness: `ls -la _build/install/default/bin/karda _build/default/src/karda/karda_main.exe` (Sep 28 02:09) + `find src/karda -newer _build/default/src/karda/karda_main.exe -type f` → empty.
6. `shasum -a 256` on the locked fixture → `ad279f33…0b6153` (= `sections/karda.md:5`) and on the Phase 8 authority → `454ed2ab…f9bf4` (= `sections/karda.md:8`); read the fixture (16 lines), `sections/karda.md` (337 lines), `REVIEW-RUBRIC.md` (80 lines), `HARNESS.md` karda lines, and the authority regions 186-194, 425-450, 865-988, 1204-1217, 1260-1290; read `FC03-multisig-threshold/karda/port.karda` (:28-33).
7. **The ask's named parse command:** `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.karda` → exit **1**, ``karda syntax line 1, column 1-line 1, column 1: unexpected character``.
8. Control: same binary on `test/family/locked_fc01/family_vesting_claim.karda` → exit **1**, identical diagnostic.
9. Form scans on the artifact: `LC_ALL=C grep -n '[^ -~]'` → no non-ASCII; `grep -n '^ *%'` → no percent comments; token scan for pre-lock/foreign vocabulary (list in §2) → every hit inside a `/` comment; `grep -n -v '^/'` → code is exactly :92-:95; byte-level `cat -A` on :92-95 → LF, no tabs, no trailing whitespace, trailing newline at EOF.
10. W3 census: `ls examples/corpus-idiomatic/cardano-2026-08-29/` → 82 unit dirs; count of unit dirs whose `.karda` carries `lane: w3-` → **24** (×5 languages = 120, the figure `SOURCE.md:15` cites).
11. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1 --format` on it (2026-09-18, "review(stage0): accept finite R4 exit correction").
12. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true.
13. W3 header census: `sed -n '8,12p'` of five W3 karda artifacts (CU-013, CU-020, CU-048, CU-051, CU-053) → all carry `date: 2026-09-27`, `lane: w3-cu-NNNN-karda`, `reviewer: queued`.
14. Review-round existence: `ls reviews/pilot-r1 pilot-r2 pilot-t17 w1-r1 w1-r2 w2-r1 w2-r2 | grep -i 052` → nothing; `reviews/w3-r1/` was empty before my dossier.
15. Precedent verification: read `CU-201-nft-mint.karda` (53 lines) and `CU-084-transaction-level-minting.karda` (62 lines) in full, and their pilot-r1 dossier REVIEW.md verdict headers (both **ACCEPT**, accepted-pending-route, a6_confirmed true).
16. `git status --porcelain examples/corpus-idiomatic/…/CU-052-…/` → **empty**; `git log --oneline -3 -- <artifact>` → committed at `fca30f675`.
17. Wrote only `REVIEW.md` + `SHA256SUMS` in my dossier directory (created with `mkdir -p`).

## 8. Non-blocking observations (records-only; controller-owned — no artifact line changes)

- **O-1 — observation, no action.** `VERIFICATION.md` records the command with the
  literal placeholder `<artifact>` rather than the resolved path, in all five language
  sections. The karda diagnostic itself carries no file path (the fixture control
  produces the same bare diagnostic), so the record is nonetheless exactly
  reproducible (§6) and A5 is satisfied; naming the resolved path would make the
  record self-contained. Same observation the W2 CU-047 karda review recorded as its
  O-4.
- **O-2 — advisory, locked-route grammar risk (controller-side, campaign-wide).** The
  artifact's `+/ownRegistryNodeIdx=proofNodeIndices` (:93) is sanctioned *as an
  idiom* — KRD-08's DO text, the authority's LD-K1 fragment
  `allPositive:&/0<amounts;`, and the accepted CU-084 `+/0<>amounts` all reduce an
  inline comparison mask. But the **pre-lock** karda grammar binds reductions tighter
  than comparisons: the precedence chain in `src/karda/syntax.ml` runs
  `parse_expr`→`parse_or`→`parse_and`→`parse_where`→`parse_ge`→`parse_equality`→`parse_sum`→`parse_membership`
  (syntax.ml:233-346), so under *that* parser `+/x=y` groups as
  `Equality_each(Reduction(Sum,x),y)` — the reduction applies to the bare atom and the
  result is the mask, not the count (and `mask>=1` stays a vector). The authority's
  own fragment is only meaningful under the opposite grouping, so this is a
  route/authority divergence, not an artifact defect: the artifact follows the
  adjudicated precedent exactly (CU-084 pilot-r1 ACCEPT analysed this construction at
  its REVIEW.md:164) and I therefore raise no finding. **Action for the controller,
  not the lane:** when the locked route lands, either its grammar must implement the
  authority's grouping (reduction over the full following comparison) or the campaign
  should standardize on the unambiguous FC03 two-line spelling
  (`mask:…; count:+/mask;`), which several already-accepted artifacts use
  (`CU-144-…-multisig.karda:88`, `CU-061-…-multisig.karda:116`) and which is correct
  under both groupings. CU-084 and CU-052 would then need a wave-gate re-check
  together.
- **O-3 — observation, adjudicated (the lane itself raised it, LIMITATIONS :65).**
  `third_party_covers_own_registry_node` (source :273-283) reduces to a bare scalar
  equality `registry_node_idx == own_registry_node_idx` (:281), which *is* spellable
  as a lambda on this surface. It is **recorded** as not expressed (LIMITATIONS :60
  names the function), so there is no silent simplification, and since nothing is
  exported it has no acceptance-relation consequence. My adjudication: spelling
  `x=y` as a named function adds no policy content beyond the language's own `=`
  operator; the header's "What the locked surface does express, kept as code"
  (:78-79) is fairly read as naming what was *kept*, and `LIMITATIONS.md` keeps the
  disclosure complete. No change required. If the controller prefers symmetry with
  the transfer kernel, adding `thirdPartyCovers:{[tpRegistryNodeIdx;ownRegistryNodeIdx] tpRegistryNodeIdx=ownRegistryNodeIdx };`
  is a permitted, semantics-neutral addition for a future revision lane — not a
  defect of this artifact.
- **O-4 — observation, cross-lane unit posture (controller reconciliation,
  per-unit).** The unit's five languages each disclose a posture on the same
  inexpressible whole: cabol/adabasic/cardalog/karda reject-all-or-no-export (net
  strictly stronger), pascard records documented fail-open legs (net strictly weaker
  on its re-spelled redeemer ABI, `LIMITATIONS.md:30`). Each is individually
  disclosed with its net-relation sentence, and rubric verdicts are per artifact, so
  this is not a defect of the karda artifact. I record the spread for the
  controller's unit-level reconciliation, noting KRD-17 permits every posture taken
  and that the karda artifact is the only one of the five that also *expresses* a
  policy-bearing kernel of the source.
- **O-5 — observation.** `SOURCE.md:14-15` states the controller pre-resolved and
  hash-verified provenance and that "each lane re-verified independently (120/120
  provenance_ok)". The arithmetic is coherent with my own census (24 W3 unit dirs × 5
  languages = 120, check 10), but the census figure itself lives in campaign ledgers
  I must not read (§9); I re-verified this lane's provenance independently instead
  (checks 2, 4).

## 9. Not checked / not run

- **No `dune build`, no `make`, no compilation** (forbidden by the ask). Consequence:
  the route's diagnostic sits at line 1 column 1 for both the artifact and the
  fixture, so **the route says nothing about artifact lines 2-95**; my
  surface-legality judgment rests on sanction (fixture/authority/style guide) plus
  the CU-201/CU-084 accepted precedents, exactly as A6 prescribes — not on any tool
  accepting this file. Full route re-verification is owed at the wave integration
  gate.
- **No semantic execution**: I did not compile the artifact to UPLC or evaluate
  `transferScopeCovers` at runtime; the fidelity and net-relation conclusions are
  read off the artifact body, the source text, the pinned `lib/types.ak`
  declaration, and the authority's documented surface semantics — not observed
  behaviour. Related: the grouping question in O-2 is a *reading* of
  `src/karda/syntax.ml` (the current pre-lock parser, which never reaches this
  file's body), not an executed parse of the artifact.
- **Campaign ledgers not opened**: `campaign.lock.json`, `units.jsonl`,
  `coverage.jsonl`, `catalogue-map.jsonl`, `review-log.jsonl`, `STATUS.md` were
  neither written nor read — every fact I needed was re-derived from the artifact,
  the companions, the corpus (catalogue + pinned checkout + licence record), git,
  and the `reviews/` tree. The `SOURCE.md` "120/120 provenance_ok" census figure and
  the `VERIFICATION.md` cabol/pascard/adabasic/cardalog sections' gate outputs are
  accordingly **not checked** here (per-artifact scope; O-5).
- **Other languages of this unit** (`.abas`, `.cabol`, `.clog`, `.pascard`): out of
  scope for this per-artifact review; I read their `LIMITATIONS.md` sections only for
  the unit-level posture observation (O-4), and I ran none of their routes.
- **Off-path corpus material**: `lib/assets.ak`, `lib/utils.ak`,
  `validators/programmable_logic/params.ak` and the other 50-odd repo files were not
  read in full; the karda artifact's records cite only `validators/issuance_mint.ak`
  and `lib/types.ak`, and both of those I read in the regions its claims depend on.
  The `registry_node.ak:51`, `lib/assets.ak:230-236`, `params.ak:9`, `params.ak:131-141`
  and `types.ak:115-118` citations appear in the **sibling languages'** LIMITATIONS
  sections, not the karda section, so they are outside this review's scope.
- No `escalate` was needed: nothing blocked me.

## 10. Verdict

**ACCEPT**, with **a6_confirmed: true**; controller records
**accepted-pending-route** (route rejects the locked surface at base `2c2700dcc`,
reproduced and logged). Zero blocking findings in classes 1-6. O-1…O-5 are advisory
and controller-owned. No artifact line requires change.

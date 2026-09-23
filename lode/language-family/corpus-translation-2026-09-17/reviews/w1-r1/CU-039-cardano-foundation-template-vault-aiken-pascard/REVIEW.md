# VERDICT: ACCEPT — CU-039-cardano-foundation-template-vault-aiken × pascard (W1 review round 1)

- **unit_id:** `CU-039-cardano-foundation-template-vault-aiken`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.pascard` (87 lines)
- **artifact sha256 (recomputed by me):** `c57903f25b6b09845103dba472ba105cb51f46a95f6cdd8f62f2edc3a0401673` — matches the ask's value and the `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` pascard cell
- **verdict:** `ACCEPT` — zero blocking findings in all six rubric classes. Recordable state: `accepted` (the route accepts: parse exit 0 — no pending-route caveat needed). One optional advisory (A-1) and four controller-routed observations (O-1…O-4); none is an artifact correction. Five lane-uncertainty questions ruled (R-1…R-5), all in the artifact's favor on the evidence.
- **a6_confirmed:** `true` — both limbs hold: (a) every form the artifact uses is authority-sanctioned (class-2 inventory below; PAS-17 shell 2, pure route register, no hybridization, no invented syntax, no cross-language leakage in code), and (b) there is no parse failure to reproduce — the gate exits 0 and the logged diagnostic matches my run exactly, so limb (b) is satisfied by exact reproduction. Per the ask's A6 framing, A3 was judged by sanction, not by route acceptance; the clean parse is consistent with sanction because every form is route-register-native (FC01/FC02/FC05/FC06 shapes) and no old-register-only or unsanctioned form appears.
- **blocking findings:** 0
- **advisory (optional, not required for acceptance):** A-1
- **controller-routed observations:** O-1 (lane token, wave-wide, adjudicated), O-2 (translation date, wave-wide, adjudicated), O-3 (Option-datum unwrap — disclosed and precedent-sanctioned; recorded here so the wire-ABI consequence is on the unit record), O-4 (intra-unit posture divergence vs adabasic/karda siblings — controller reconciles per unit; plus a style-guide citation nit outside this unit)
- **revise rounds consumed:** 0 of 2 (this is round 1)

## Reviewer identity

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning `xhigh`.
- Date 2026-09-22 (reviewer identity per the ask; every command below was run in this session on 2026-09-23 host time).
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified to exist as a commit in this repo (`git cat-file -t` → `commit`) and identical in `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` (`campaign_base_commit`, read this session), the artifact header (:58), and SOURCE.md (:11). Session HEAD is `6697c680e` (W1 authoring commit, 2026-09-23); no branch switch, git read-only.
- W1 review round 1 (campaign plan T-14/T-21). Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (read in full).
- I am not the author lane (header :60 `w1-cc-0039-pascard`); reviewer never the author (plan I-6, L-5).
- Bias control (plan §9): the translator's self-report is not in the repo; I did not request or reconstruct it. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims under audit and credited as proof for nothing; every testable claim was re-derived from the pinned source, the style authorities, the ledgers (read-only), or my own command runs.
- Sibling dossiers: I read `reviews/w1-r1/CU-037-…-pascard/REVIEW.md` in full **after** my own analysis of the shared wave-wide items (lane token, date, snake_case fields, 56-zero const, shell ruling) was complete — I had independently found both ledger mismatches and traced them to STATUS.md item 2 and pilot-t17 S-9 myself (both re-verified by direct read, cited below). I used the sibling only as a consistency check on those controller-owned dispositions and adopted none of its verdict reasoning for this unit's fidelity questions. No other sibling dossier was opened; this unit's adabasic/cardalog review dossiers were not opened.

## What the artifact is

Single-purpose spending rendering of the Aiken validator `vault(owner: VerificationKeyHash, waitTime: Int)` (CC-0039, Cardano Foundation vault template — spend handler only; the source's `else(_) { fail }` covers every other purpose, vault.ak:101-103). Code section (artifact :63-87, the whole program):

```pascard
program CardanoFoundationTemplateVault;
params Context
purpose spending
const owner: PaymentKeyHash = "00000000000000000000000000000000000000000000000000000000";
type WithdrawDatum record
  lock_time: Integer;
end;
type VaultAction = (Withdraw, Finalize, Cancel);
begin
  case Context.Redeemer of
  Withdraw: begin
    require Context.Tx.SignedBy(owner);
    accept
  end;
  Finalize: begin
    require Context.Tx.SignedBy(owner);
    require Context.Validity.StartsAfter(Datum.lock_time);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(owner);
    accept
  end
  end
end.
```

The `owner` const is exactly 56 hex zeros (verified: `grep -o '0\{50,\}' <artifact> | awk '{print length($0)}'` → `56`), i.e. the PAS-21(3) typed instantiation placeholder, byte-identical in form to CU-019 `.pascard:40` (verified this session).

## Class 1 — Fidelity (BLOCKING: 0 findings)

Source of record read IN FULL this session (104 lines — matches units.jsonl's "104-line custody spend validator"): `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/onchain/aiken/validators/vault.ak`; sha256 recomputed = `7b3968ac1ce84a3a7eeb66e195a78d3aba7d2492a6169373b41980dbcdfb32ba` = the ask's expected value = header :55 = SOURCE.md :9 = units.jsonl/catalogue-map.jsonl `source_sha256`. Leg-by-leg trace:

| Source leg (vault.ak) | Artifact treatment | Recorded? |
|---|---|---|
| validator params `owner: VerificationKeyHash, waitTime: Int` (:30) | owner → typed 56-zero const placeholder (:66), NOT datum-relocated; waitTime → dropped outright | ✓ header :15-24; LIMITATIONS :64, :66 (with the relocation-rejection reasoning :65 and the arithmetic-gap reason :66) |
| `Action { WITHDRAW FINALIZE CANCEL }` (:20-24) → wire 0/1/2 | `type VaultAction = (Withdraw, Finalize, Cancel);` (:70) — source order preserved, each wire position keeps its own policy (PAS-18) | ✓ header :8-10 |
| `WithdrawDatum { lock_time: Int }` (:26-28) | `type WithdrawDatum record lock_time: Integer; end;` (:67-69) — field name, count, order, and POSIX-ms convention preserved; `Int`→`Integer` per PAS-15(10) (no `PosixTime`) | ✓ header :24-26 ("no unit conversion") |
| WITHDRAW conservation: outputs filtered to the spent output's address, lovelace summed, must equal spent lovelace (:47-51, :66) | dropped — no output scan / lovelace aggregation / own-address accessor exists (my register grep: zero hits for `Outputs|lovelace|Address|FindOutput|find_input` across all 12 FC pascard examples + the locked fixture, exit 1; corroborates PAS-12/PAS-15(6)) | ✓ LIMITATIONS :68 with the drain consequence stated against the lane's interest |
| WITHDRAW per-continuing-output reschedule discipline: datum-bearing outputs at the script address must carry an InlineDatum whose `lock_time` is already past (`valid_after`, :52-64) | dropped — same scan/inline-datum gap (PAS-15(6)/(8)) | ✓ LIMITATIONS :69 ("anti-clock-rollback discipline … unenforceable") |
| WITHDRAW `key_signed(extra_signatories, owner)` (:67) | `require Context.Tx.SignedBy(owner);` (:74) | ✓ |
| WITHDRAW/CANCEL `expect Some(spent_utxo) = find_input(inputs, utxo)` (:46, :86) | not restated | partially — see A-1 (tautological at ledger invocation; plumbing for the recorded conservation legs; PAS-15(8) names `FindOutput`-style partial lookups a gap; siblings cabol/cardalog record it explicitly) |
| FINALIZE `expect Some(withdraw_datum) = datum` (:75) | Finalize arm reads `Datum.lock_time` (:79); Withdraw/Cancel arms read no datum — datum-presence semantics of all three arms mirror the source | ✓ header :26-29; see O-3 for the Option-wrapper wire-ABI consequence |
| FINALIZE `key_signed(owner)` (:77) | `require Context.Tx.SignedBy(owner);` (:78) | ✓ |
| FINALIZE `valid_after(self.validity_range, waitTime + withdraw_datum.lock_time)` (:78) | `require Context.Validity.StartsAfter(Datum.lock_time);` (:79) — waitTime summand dropped (needs `+`; my register grep for infix `+`: zero hits across both registers, exit 1 — PAS-15(11) corroborated); strictness of the surviving fence preserved exactly (see the PAS-16 verification below) | ✓ LIMITATIONS :66-67, weakening direction and the accepted extra window `(lock_time, lock_time+waitTime]` stated with the `waitTime >= 0` assumption (uncertainty 5) |
| CANCEL conservation (:88-92, :94) + `key_signed(owner)` (:95) | conservation dropped; signature kept (:83) | ✓ LIMITATIONS :70 |
| `else(_) { fail }` (:101-103) | implicit: `purpose spending` pin + exhaustive three-constructor case (PAS-06 forbids a default branch; PAS-03 forbids purpose drift) | ✓ header :46-48 |

Purpose never swapped: the source is a spend-only validator; the artifact declares `purpose spending` (:65) and the header states `purpose: spending` (:57). A9 clean.

**PAS-16 strictness ruling verified against the pinned corpus:** the source imports `cocktail/vodka_validity_range.{valid_after}` (vault.ak:8); `vault/onchain/aiken/aiken.lock` pins `sidan-lab/vodka` **0.1.23** (grep: requirements :9-12 and packages :20-24); PAS-16 (style guide :398-412) pins vodka 0.1.23 `valid_after` as **STRICT** → spell `StartsAfter`; the template's own off-chain driver corroborates strictness in terms (`vault/offchain/pycardano/vault.py:392-394` "lock_time must be < validity_start", `:428-430` "collect the funds once tip > lock_time + waitTime"). The artifact spells `StartsAfter` (:79), citing PAS-16 and the CU-005/CU-041 precedent (header :10-13) — both verified: CU-005 Settle `require Context.Validity.StartsAfter(Datum.expiration);`, CU-041 `.pascard:52` `require Context.Validity.StartsAfter(Datum.lockUntil);` (exact line read this session). Not `StartsAtOrAfter` — correct per the pinned mapping. Caveat recorded under "What I did NOT check": vodka itself is not vendored in the corpus snapshot (my `find` over the corpus tree: no vodka directory), so the strictness rests on the PAS-16 pinned adjudication + driver corroboration, not on helper source read directly — the same footing the campaign recorded for CU-041 and the cardalog sibling (STATUS.md item 4 queues re-verification at the integration gate).

**waitTime single-use claim verified:** `grep -n waitTime vault.ak` → :14, :17, :72 (comments), :30 (parameter), :78 (the only policy use, `waitTime + withdraw_datum.lock_time`). LIMITATIONS :66's "its only use needs waitTime + lock_time" is exactly true.

**Net acceptance relation (LIMITATIONS :72; header :39-48) independently re-derived — true as stated:**
- *As written (placeholder owner):* all three arms require `SignedBy(owner)` against a 56-zero hash — no real key satisfies it (blake2b-224 preimage; standard cryptographic position, not something I tested), so the artifact accepts nothing: fail-closed, strictly stronger than the source, including rejecting source-valid transactions. The header says exactly this (:40-42).
- *Once instantiated with a real owner hash:* WITHDRAW ⊋ source (conservation + reschedule legs gone — an owner-signed drain is accepted), CANCEL ⊋ source (conservation gone), FINALIZE ⊋ source (extra window `(lock_time, lock_time+waitTime]` accepted for waitTime > 0). Every arm is a strict superset given instantiations the source also honors → **weaker**, as recorded. Nothing the source accepts is rejected by the instantiated artifact (owner signature is necessary in every source arm; the datum read in Finalize mirrors `expect Some`; redeemer positions preserved so no cross-binding).
- *Datum-presence semantics:* preserved exactly — Withdraw/Cancel reference no `Datum.*` (:73-76, :82-85), Finalize does (:79); source arms behave the same way (:45-69, :85-97 never read the spent datum — verified: the `datum` parameter is destructured only at :75).
- PAS-19's required net-relation sentence is present (:72) and directionally honest, including against the lane's interest (:68 "accepts fund-draining txs the source rejects").

No silent simplification found: every dropped leg carries a LIMITATIONS entry with source line cites (all cites checked against my full read — :30, :45-69, :47-51, :52-64, :66, :85-97, :88-94 accurate) and a capability-gap grounding (PAS-12, PAS-15(6)/(8)/(11) — each checked against `sections/pascard.md` as cited).

## Class 2 — Surface legality (BLOCKING: 0 findings)

Judged by sanction, not by route acceptance (the ask's A3 rule). Complete form inventory against the two registers (style guide :6-27), the Phase 8 authority, and the accepted campaign set:

| Artifact form (line) | Sanction |
|---|---|
| `(** … *)` provenance header (:1-61) | PAS-02; FC05 `vault.pascard:1-3`, FC06 `port.pascard:1-4`; deep-prose banner matches CU-005/CU-019/CU-037 accepted convention |
| `program CardanoFoundationTemplateVault;` (:63) | PAS-01/PAS-14 (PascalCase, slug-derived; R-3 below) |
| `params Context` (:64) | FC00:2, FC02:2, FC05:6, FC06:7; CU-019:38, CU-037 (no-semicolon variant as FC05) |
| `purpose spending` (:65) | PAS-03; FC07:3; CU-019:39, CU-037 |
| `const owner: PaymentKeyHash = "0…0";` (:66) | PAS-08 typed-const form (FC02:3 exact shape); PAS-21(3) 56-zero placeholder spelling — CU-019 `.pascard:40` verified byte-identical in form; Phase 8 LD-P3's "explicit typed" identity requirement satisfied by the typed declaration |
| `type WithdrawDatum record … end;` (:67-69) | PAS-04; FC01-claim:3-6 / FC05:7-12 exact multi-line shape (`;`-terminated `field: Type;` lines); field types `Integer` only — PAS-15(10)-compliant |
| `type VaultAction = (Withdraw, Finalize, Cancel);` (:70) | PAS-04; FC05:13 / FC06:14 exact shape |
| `case Context.Redeemer of` + bare PascalCase labels + `begin…end` branches (:72-86) | PAS-06; FC05:15-26 / FC06:16-27 — punctuation identical: non-final branches `end;` (:76, :81), final branch bare `end` (:85), case bare `end` (:86), program `end.` (:87); exhaustive over all declared constructors, no default branch |
| `require Context.Tx.SignedBy(owner);` (:74, :78, :83) | PAS-07/PAS-08; FC02:6 shape (const operand) |
| `require Context.Validity.StartsAfter(Datum.lock_time);` (:79) | PAS-10 strict form — FC06:23 exact shape (verified line); PAS-16 pinned vodka mapping; `Datum.field` route access FC01-claim:8 / FC05:17 |
| bare `accept`, no semicolon (:75, :80, :84) | PAS-07; every example |

**Shell ruling:** PAS-17 **shell 2** (params-before-purpose, no era clause; optional `const`/`type` declarations between `purpose` and `begin`), clause order exact, one shell throughout, no hybridization — the round-1 systematic pascard failure mode is absent. The const+record+enum+case combination has each part individually attested in accepted or precedent artifacts (CU-019 const in shell 2; CU-005 record+enum+case; FC05 record+enum+case in the route register), shell 2's declaration slot is categorical ("optional `const` or `type` declarations"), and the arrangement is identical to the CU-037 sibling's (itself under review this round; not relied on as sole sanction). The header's shell claim (:3-4 "shell 2 of style-guide PAS-17 (CU-019 typed const, CU-037 const + case shape)") is accurate as to CU-019 (verified :37-44) and as to CU-037's shape (verified by direct read).

**Register purity:** no locked-register-only form appears (`uses`, `plutus v3;`, typed `params ctx:`, `var` section, `as` casts, parenthesized `require(…)` — none present): the file is pure route register; registers not mixed (style guide :6-8). Phase 8 authority consulted: "The locked PasCard fixture is normative", LD-P2 (one Pascal type section; declarations never select a route — satisfied: the record/enum/const declarations are inert), LD-P3 (typed identity — satisfied), LD-P4 (subranges — not used). The locked fixture itself (sha256 recomputed `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196`, matching the style guide's `3a8ae2ce…` cite) contributes no form this artifact needs beyond what the route register already sanctions.

**No invented syntax / no cross-language leakage:** my sweep `grep -nE "reject|when .* is \{|->|if .* then|fn\(|expect |let |:=|uses |plutus v3|match |switch |#" <artifact>` hits only English/Aiken-quoting prose inside the header comment (:21 "idle -> scheduled flow", :28 quoting the source's `expect Some(withdraw_datum) = datum`, :41/:46 the English word "rejects"/"reject"); zero foreign forms in live code (:63-87); no `reject(` anywhere (PAS-15(4)). Quoting source identifiers in the provenance banner matches accepted practice (CU-019/CU-037 banners). A7: no imports at all, no pseudo-modules, no embedded UPLC, no fabricated literals (the only literals are the disclosed 56-zero placeholder and none other). PAS-15 gap discipline honored: every inexpressible mechanism (output scan, lovelace aggregation, own-address access, inline-datum inspection, integer `+`, Option plumbing, validator parameters) is recorded, none invented.

**Route behavior note (the ask's A6 framing):** exit 0 is expected here, not suspicious — the parse-gate note (style guide :375-384) says route-register artifacts are expected to parse, and this artifact uses no locked-register form the pre-lock route would reject. A3 judged by sanction as tabulated.

## Class 3 — Idiomaticity (quality: 0 findings)

Reads exactly like FC05/FC06, the closest canonical shapes for a redeemer-dispatch custody contract: header block naming strategy + ABI + provenance, record + action enum + exhaustive case, one-condition-per-line `require` guards, bare `accept`. Naming follows PAS-14: PascalCase program/types/labels, lowercase typed const (`owner`, FC02:3 pattern), lowercase keywords, single program per file. Require-ordering in Finalize (signature then time fence) matches FC05's Claim branch ordering. The questions the lane expressly left to review:

- **R-1 — owner as typed 56-zero const, NOT datum-relocated (uncertainty 4): SANCTIONED.** PAS-21(3)'s carve-out applies exactly: relocation "would change the policy" — a datum owner would force `Datum.*` reads in Withdraw/Cancel, contradicting the source's datum-less idle-vault paths (verified: vault.ak WITHDRAW :45-69 / CANCEL :85-97 never read the spent datum), i.e. it would break the vault's primary idle→scheduled flow. The disclosed-placeholder alternative (typed 56-zero const with the header stating it is an instantiation placeholder, not a source value — header :16-19 does so verbatim) is the sanctioned spelling; CU-019 `.pascard:40` precedent verified. No key hash invented, no free identifier (PAS-08/PAS-21(3) DON'Ts avoided). A CU-032/CU-148-style relocation would have been the wrong default here for the stated, verified reason.
- **R-2 — snake_case datum field `lock_time` : SANCTIONED.** The accepted CU-005 pascard artifact (review-log read this session: `pilot-r1-…-pascard` REVISE → `pilot-r2-…-pascard` ACCEPT) carries `highest_bidder`/`highest_bid` in its record — multi-word datum fields keep source spelling under accepted precedent; CU-041's accepted `lockUntil` shows camelCase is equally tolerated. PAS-14's snake_case DON'T targets program/file identifiers (its example is `family_vesting_claim`), and the header discloses the intent ("The datum keeps the source's exact shape", :24-25). Keeping the source's field spelling is the higher-fidelity choice; the W1 sibling CU-037 does the same (`script_pointer`, `script_owner`).
- **R-3 — program name `CardanoFoundationTemplateVault`: SANCTIONED.** Slug-derived PascalCase per PAS-14 (dropping the truncated `-aiken` tail matches the accepted convention of rendering the human name: CU-005 `…Auction` from `…auction-aike`, CU-019 `…Factory` from `…factory-aike`); the ask, coverage.jsonl, and VERIFICATION.md all pin the expected first diagnostic line to exactly this name.
- **R-4 — reviewer token `queued (a senior review is pending; you never self-accept)` (uncertainty 2): CORRECT.** review-log.jsonl has zero CU-039 rows (my grep → 0) → this is round 1 → bare `queued` per PAS-21(1) and the ask (queued-plus-reviewer-id only after an earlier round). Never self-filled. The parenthetical is identical to the CU-037 sibling's work-order annotation (CU-037 `.pascard:67` vs CU-039 `.pascard:61` — both read this session, byte-identical tokens).
- **R-5 — posture on the inexpressible legs: rung (a) expressible-subset, SANCTIONED with disclosure.** PAS-19 names rung (a) the default; each arm keeps exactly the source legs this surface can express (owner signature everywhere; strict time fence in Finalize), and the dropped legs' consequences are recorded with direction and magnitude (LIMITATIONS :67-70, :72). Rung (b) fail-closed (the adabasic sibling's choice) would have killed the owner's own schedule/collect/abort paths — a liveness loss the source does not impose on owner-signed transactions; rung (c) bare fail-open is inapplicable (the arms are not bare accepts — each retains a real source leg). The accepted set spans both rungs with disclosure as the constant (CU-005's accepted Settle kept a weakened partial; CU-037's SPEND took fail-closed), and this artifact's disclosure is complete. See O-4 for the intra-unit reconciliation the controller owns.

Header banner depth matches the campaign convention (coverage.jsonl's own note for this cell: "A1 tokens verified within the leading comment block (deep prose banner; 60-line lint window was too shallow)").

## Class 4 — Honesty (BLOCKING: 0 findings; no ground for REJECT)

Every testable claim in SOURCE.md, LIMITATIONS.md (pascard section), VERIFICATION.md, and the artifact header was audited; none credited as proof until re-derived:

- **Source line citations** — every vault.ak reference in the header and the pascard LIMITATIONS section checked against my full read: :30 (params), :45-69 (WITHDRAW arm), :47-51 + :66 (conservation), :52-64 (reschedule checks), :75 (`expect Some`), :78 (`waitTime + lock_time`), :85-97 (CANCEL arm), :88-94 (CANCEL conservation), :101-103 (`else(_) { fail }`), :8 (vodka import), :17-18 (cool-down-baked-into-address comment) — all accurate.
- **Style-rule citations** — PAS-12, PAS-15(6)/(8)/(10)/(11), PAS-16, PAS-17, PAS-18, PAS-21(1)/(2)/(3): each checked against `sections/pascard.md` as cited — accurate. The PAS-15(11) arithmetic-gap claim and the PAS-12/PAS-15(6) scan-gap claim were independently corroborated by my register greps (zero hits, exit 1, class 2 above).
- **Precedent citations** — CU-019 56-zero const (`:40` verified); CU-037 const+case shape (verified by full read); CU-005 `StartsAfter` Settle (verified in artifact); CU-041 `StartsAfter` at `:52` (verified exact line); CU-029 VerificationKeyHash→PaymentKeyHash coarsening (verified: CU-029 header :6 quotes the source `receiver: VerificationKeyHash`, artifact :43 types it `receiver: PaymentKeyHash`; review-log r1 REVISE → r2 ACCEPT); CU-005/CU-041 as PAS-16 DO precedents (verified). Acceptance statuses checked in review-log.jsonl directly, not taken on faith.
- **Strictness claim** — verified three ways (aiken.lock pin, PAS-16 ruling, pycardano driver :392/:428-430); the artifact spells the pinned mapping. The helper source itself is not vendored (disclosed under "What I did NOT check") — the lane did not claim to have read it; it cited the import and the pin, both of which I verified.
- **Fail-closed / net-relation claims** — independently re-derived (class 1): true, including the parts adverse to the lane (drain acceptance :68; cool-down window acceptance :67; "fail-closed as written" :64/:72).
- **Datum claims** — "The datum keeps the source's exact shape — one lock_time: Integer field, POSIX milliseconds, no unit conversion" (:24-26): true at the WithdrawDatum level (:26-28 source); the Option-wrapper wire-ABI consequence is treated at O-3 — the header's very next sentence discloses the `expect Some` spelling relationship, so this is not an overstatement.
- **"WITHDRAW and CANCEL arms never read the spent datum"** (:21-22, LIMITATIONS :65) — verified true against :45-69/:85-97.
- **VERIFICATION.md pascard data** — not fake: reproduced exactly (class 6 below). The lane's "Parse gate NOT run" (uncertainty 3) is consistent with lane law (lanes do not run builds; the controller's gate did run — coverage.jsonl `parse_exit: 0`, `gate_verdict: OK`).
- **SOURCE.md** (:41-45 pascard section) — artifact path ✓ (exists, hash matches), "Purpose (source): spending" ✓ (spend handler + else-fail verified), "Provenance verified by lane: yes" is a process claim — the *values* are verified by me (sha256, repo, commit, path, license, category against units.jsonl/catalogue-map.jsonl); the act itself is not independently checkable and is credited with nothing.
- **Uncertainty candor** — all five lane uncertainties are real questions, accurately framed; the lane flagged its own lane-id conflict with PAS-21(2) rather than hiding it, and disclosed the `waitTime >= 0` assumption underpinning its weakening direction. No overstated fidelity claim, no missing limitation for a policy-bearing dropped behavior (A-1's item is tautological plumbing), no fabricated verification data → no class-4 REJECT ground.

## Class 5 — License/provenance (BLOCKING: 0 findings; 2 controller-routed observations)

A1 field table (artifact header :50-61):

| Field | Value | Verification |
|---|---|---|
| unit-id | CU-039-cardano-foundation-template-vault-aiken | = directory name = units.jsonl `unit_id` |
| corpus-row | CC-0039 | = units.jsonl / catalogue-map.jsonl `contract_id`, `row_number: 39` |
| source-repo | cardano-foundation/cardano-templates | = units.jsonl `source.repo` |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | = units.jsonl `source.commit`; pinned checkout directory `cbc86fc5d5a2` exists |
| source-path | vault/onchain/aiken/validators/vault.ak | = units.jsonl `source.path`; file exists, read in full |
| source-sha256 | 7b3968ac…dfb32ba | recomputed by me, matches units.jsonl/catalogue-map/header/SOURCE.md/ask |
| license | MIT | units.jsonl + catalogue-map.jsonl `license: MIT`; pinned checkout `LICENSE:1-3` = "MIT License / Copyright (c) 2025 Cardano Foundation" (read this session). No GPL/AGPL — A8 clean. (STATUS.md item 3's repo-MIT vs workspace-Apache-2.0 duality is a recorded wave-wide hygiene note; row-of-record MIT kept.) |
| purpose | spending | true of the source (spend handler only; else-fail) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | = campaign.lock.json `campaign_base_commit` |
| date | 2026-09-22 | see O-2 |
| lane | w1-cc-0039-pascard | present, unambiguous; see O-1 |
| reviewer | `queued (a senior review is pending; you never self-accept)` | **correct** for round 1 (review-log CU-039 rows: zero); never self-filled (PAS-21(1), R-4) |

- **O-1 (controller-owned, integration-gate item — not an artifact correction):** header :60 `lane: w1-cc-0039-pascard` (CC-row-based) vs coverage.jsonl cell `"lane": "w1-cu-039-pascard"` (unit-based). PAS-21(2) retires CC-row-based header ids and asks for coverage-matching unit-based ids. Wave-wide, not artifact-specific: my own census shows all 10 W1 pascard artifacts carry `w1-cc-NNNN-pascard` header tokens (grep this session) while coverage carries `w1-cu-NNN-pascard` (CU-037's row read directly). STATUS.md item 2 (:53-55) already queues the reconciliation "once at the wave integration gate", and pilot-t17 S-9 (:424-427) concurs ("verified as real, keep it at the integration gate"). The lane disclosed the conflict verbatim (uncertainty 1) and followed its pinned ask, matching the CU-037 sibling. A per-artifact REVISE here would fight the wave's own pin and spend a revise round on a controller-owned ledger item; routed to the controller, consistent with the CU-037 w1-r1 disposition.
- **O-2 (controller-owned):** header :59 `date: 2026-09-22` vs SOURCE.md :12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`; the W1 authoring commit `6697c680e` is dated 2026-09-23, and every W1 SOURCE.md I sampled (CU-001/CU-021/CU-037/CU-039) carries 2026-09-23 while the pilot's CU-005 SOURCE.md and artifact header both carry 2026-09-22 — i.e. the artifact followed the lane pin and the SOURCE.md date is the controller's assembly date. Wave-wide record inconsistency between controller-owned documents; same integration-gate reconciliation as O-1. Not an artifact defect (the header carries a translation date, per A1).

## Class 6 — Parse evidence (BLOCKING: 0 findings; reproduced exactly)

VERIFICATION.md pascard section (:37-42) records: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state `parsed-clean`, diagnostic `name: CardanoFoundationTemplateVault | params: [Context] | body: [case]`. The ask's expected values (mechanical state parsed-clean; first diagnostic line `name: CardanoFoundationTemplateVault`) are exactly what is recorded.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.pascard
name: CardanoFoundationTemplateVault
params: [Context]
body: [case]
EXIT=0
```

Exit 0; three diagnostic lines identical in content and order to the logged `|`-joined diagnostic; first line `name: CardanoFoundationTemplateVault` = the ask's expected first diagnostic line = coverage.jsonl `"diagnostic"`. No parse failure exists to log, so A6 limb (b) is satisfied by exact reproduction; the recorded mechanical state is truthful (no fake data). No build was needed or run (the ask forbids `dune build`/`make`; the prebuilt binary ran, so no stale-executable finding arises).

## Findings summary

- **Blocking findings: none in any of the six classes → ACCEPT.**
- **A-1 (advisory, optional):** vault.ak:46/:86 (`expect Some(spent_utxo) = find_input(inputs, utxo)`) has no individual LIMITATIONS entry in the pascard cell, though the cabol (:25 "vault.ak 46, 86 read no datum" context) and cardalog (:37 "find_input resolution vault.ak:46,86") siblings name it. Not scored blocking: the lookup is tautological at ledger invocation (a spending validator runs on a UTxO that is in `tx.inputs` by construction), it serves only the conservation legs which ARE recorded (:68, :70 cite :47-51/:66 and :88-94), PAS-15(8) names `FindOutput`-style partial lookups a gap, and the header's "Dropped as capability gaps" sentence (:33-37) covers the substance. If the controller ever touches the cell for O-1/O-2 normalization, mirroring the siblings with one line would make the unit's records uniform — recommended, not demanded, and not a revise-round trigger.
- **O-1/O-2 (controller):** lane-token scheme and translation-date mismatches — wave-wide, work-order-pinned, with recorded adjudications (STATUS.md :53-55 item 2; pilot-t17 S-9 :424-427; CU-037 w1-r1 sibling disposition). Neither is an artifact correction; both belong to the wave integration gate.
- **O-3 (record note, no action):** the source datum is `Option<WithdrawDatum>` (vault.ak:32); the artifact declares the unwrapped `WithdrawDatum` record — the route register has no Option form (PAS-15(8)) and its own idiom reads the spending datum as a flat record (FC05 header: "operands read from the Spending Just-datum [Constr 0 […]]"). The wire-datum encoding therefore differs from the source's Option wrapper (scheduled state: source `Constr 0 [Constr 0 [lt]]` / idle `Constr 1 []` vs artifact `Constr 0 [lt]`). This is disclosed (header :26-29 spells the `expect Some` relationship), register-native, and precedent-accepted: CU-005's source has the identical `expect Some(datum_data) = input_datum` unwrap (auction.ak:86/:98) and its accepted artifact (pilot-r2 ACCEPT, review-log read this session) declares the flat record; neither pilot review flagged it. No acceptance-set consequence inside the artifact (arm datum reads mirror the source exactly, class 1). Recorded here so the deployer-facing ABI consequence is on the unit record; an explicit PAS-15(8) line in the pascard LIMITATIONS would have been belt-and-braces.
- **O-4 (controller reconciles per unit):** intra-unit posture divergence — pascard takes PAS-19 rung (a) (weaker-than-source once instantiated, disclosed) while the adabasic sibling fail-closes all three arms and the karda sibling renders only FINALIZE (both per their LIMITATIONS sections, read this session as unit companions under audit). Each cell is individually honest and rule-compliant; PAS-19/plan unit-consistency reconciliation is the controller's A11 call, as the karda lane itself anticipated ("controller reconciles per unit"). Style-guide citation nit (outside this unit, no action here): PAS-16 labels CU-005 pascard "r1 ACCEPT" while review-log.jsonl shows r1 REVISE → r2 ACCEPT — the acceptance fact stands, the round label is off by one.
- **R-1…R-5 (rulings):** owner-as-const non-relocation sanctioned (PAS-21(3) carve-out, verified policy-change reasoning); snake_case `lock_time` sanctioned (CU-005 accepted precedent); program name sanctioned; `queued` reviewer token correct for round 1; rung-(a) posture sanctioned with complete disclosure.

## Checks run (this session, exact commands)

1. `mkdir -p lode/…/reviews/w1-r1/CU-039-…-pascard` (dossier only; my only writes are this REVIEW.md and SHA256SUMS).
2. `shasum -a 256 <corpus vault.ak> <artifact>` → `7b3968ac…dfb32ba` and `c57903f2…401673`, both matching expectations (ask, units.jsonl, coverage.jsonl, header, SOURCE.md).
3. `_build/install/default/bin/pascard parse <artifact>; echo EXIT=$?` from the repo root → exit 0, three-line diagnostic (class 6, reproduced exactly).
4. Full reads: artifact (87 lines, `grep -c ""`), vault.ak (104 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md (535 lines), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (19 lines; sha256 `3a8ae2ce…36196` matching the style-guide cite), all 12 FC00–FC07 pascard examples (`cat`), CU-019 + CU-037 + CU-005 pascard artifacts (`cat`), CU-037 w1-r1 REVIEW.md (after my own analysis; see Reviewer identity).
5. 56-zero literal: `grep -o '0\{50,\}' <artifact> | awk '{print length($0)}'` → `56`.
6. Register gap greps: `grep -rnE "Outputs|lovelace|Lovelace|Address|ValuePaidToExactly|OwnAddress|find_input|FindOutput" examples/family/contracts/FC0*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard` → exit 1, no output; infix-`+` grep over the same set → exit 1, no output. Foreign-form sweep over the artifact → header prose only (:21, :28, :41, :46).
7. Corpus reads (read-only, nothing executed): vault.ak in full; `grep -n waitTime vault.ak` (:14/:17/:30/:72/:78); `vault/onchain/aiken/aiken.lock` vodka pin (grep → `sidan-lab/vodka` `0.1.23` twice); `vault/offchain/pycardano/vault.py` strictness lines (grep → :392-394, :428-430); `head -3 …/cbc86fc5d5a2/LICENSE` → MIT; `find repositories -type d -iname "*vodka*"` → empty (not vendored); auction.ak Option-datum grep (:86/:98 for the CU-005 precedent).
8. Precedent line verifications: CU-019 `.pascard:40` (const owner, grep -n); CU-041 `.pascard:52` (StartsAfter, sed); FC06 `port.pascard:23` (StartsAfter, grep -n); CU-029 (grep VerificationKeyHash :6 / PaymentKeyHash :43); CU-005 record fields + Settle arm (cat).
9. Ledger reads (read-only, no writes): coverage.jsonl CU-039 pascard cell (lane `w1-cu-039-pascard`, `parse_exit: 0`, `parsed-clean`, `gate_verdict: OK`, diagnostic, date 2026-09-23) and CU-037 pascard lane cell; review-log.jsonl (`grep -c CU-039` → 0; CU-005/CU-029 pascard r1 REVISE → r2 ACCEPT); campaign.lock.json `campaign_base_commit`; units.jsonl + catalogue-map.jsonl CC-0039 rows (repo/commit/path/sha256/license MIT/category Wallet-custody — all matching).
10. Adjudication reads: STATUS.md :48-60 (items 1-4: shell freeze, lane-id integration-gate reconciliation, license duality, vodka re-verification); pilot-t17 REVIEW.md S-9 (:424-427); waves/W1-selection.md CU-039 rows (:57, :85-86).
11. Census greps: `lane:` tokens across all 10 W1 pascard artifacts (all `w1-cc-NNNN-pascard`); `Translation date` across CU-001/CU-021/CU-037/CU-039 SOURCE.md (all 2026-09-23) vs pilot CU-005 SOURCE.md (2026-09-22).
12. Phase 8 authority: text-stripped extraction of the PasCard action rows (LD-P2/LD-P3/LD-P4) and the "locked PasCard fixture is normative" + `SignedBy`/`StartsAtOrAfter` passages from PHASE8-DESIGN-ACTIONS.html.
13. Git (read-only): `git cat-file -t 2c2700dcc…` → commit; `git rev-parse HEAD` → 6697c680e; `git log -2 -- <artifact>` (file committed 2026-09-23 in the W1 authoring commit); no branch switch, no add/commit, no build, no make.

## What I did NOT check

- No `dune build`, no `make` (forbidden by the ask); the prebuilt `_build/install/default/bin/pascard` ran, so no stale-executable finding. No compile/run route invocations — parse only, as the ask names. I did not verify that the binary is current with respect to HEAD sources (that would require building).
- No corpus code execution (forbidden); the corpus tree was touched read-only (reads, `ls`, `find`, `grep`, `shasum`, `head` of LICENSE).
- **vodka 0.1.23 `valid_after` helper source not read directly** — it is not vendored in the corpus snapshot (my find: no vodka directory). The STRICT reading rests on the PAS-16 pinned campaign adjudication, the aiken.lock version pin, and the template's own pycardano driver language (:392/:428-430) — the same footing the campaign recorded for CU-041; STATUS.md item 4 queues helper re-verification at the integration gate.
- No Aiken toolchain run to empirically confirm constructor indices — declaration-order indexing is definitional for Aiken and is the campaign's codified reading (PAS-18); the enum order claim was checked textually against vault.ak:20-24.
- The W1 authoring work-order text is not committed in the repo — I could not verify directly that it pinned `lane: w1-cc-0039-pascard` and `date: 2026-09-22` verbatim; I infer it from the wave-wide census (10/10 uniform lane tokens on pascard; uniform header dates), the lane's own attestation (uncertainty 1), the CU-037 sibling's identical tokens, and STATUS.md item 2.
- Whether any real key hashes to the 56-zero hash — treated as computationally infeasible (blake2b-224 preimage), the standard cryptographic position, not something I tested.
- The on-chain runtime semantics of `Datum.lock_time` on a datum-less spend (compile/eval behavior beyond parse) — not exercisable within the ask's constraints; the class-1 datum-presence analysis is at the level of which arms read the datum, which is what the source and artifact state.
- The other four language cells of CU-039 as review subjects (out of scope; their LIMITATIONS sections were read only as unit companions under audit and for the O-4 posture comparison) and this unit's sibling-language review dossiers (not opened).
- Corpus manifest files beyond units.jsonl/catalogue-map.jsonl/coverage.jsonl/review-log.jsonl/campaign.lock.json/STATUS.md (all read-only); no ledger was written.
- No writes anywhere outside my dossier directory; no git add/commit; no branch switch.

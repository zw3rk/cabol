# VERDICT: REVISE — CU-205-donation × pascard (W2 review round 1)

- **unit_id:** `CU-205-donation`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.pascard` (95 lines)
- **artifact sha256 (recomputed by me):** `7460aef28d120e72de4c6a815e9fc7d4aa11c08fb00b9e3f9fd2eb8c5e8c8890` — matches the value in the ask and the `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` pascard cell (`artifact_sha256`)
- **verdict:** `REVISE` — one blocking class-1 finding (F-1: the LIMITATIONS.md pascard section asserts the dropped merchant key hash "is preserved in the header prose", which is false). Exact one-clause correction below; everything else in the cell passed, including all three questions the lane expressly left to review (rulings R-1…R-3). The artifact code section itself needs no change.
- **a6_confirmed:** `true` — both limbs hold: (a) every form the artifact uses is authority-sanctioned (class-2 inventory below; PAS-17 shell 2, pure route register + `purpose` clause, no hybridization), and (b) there is no parse failure to reproduce — the gate exits 0 and the logged diagnostic matches my own run exactly, so limb (b) is satisfied by exact reproduction. The REVISE finding is class 1 (fidelity-record accuracy in a companion document), not surface legality; the recordable state after a verified revise round is `accepted` (route accepts), not `accepted-pending-route`.
- **blocking findings:** 1 (F-1, class 1, repairable — one clause in LIMITATIONS.md :73; optionally one hash literal added to the artifact header prose)
- **non-blocking observations routed to the controller:** 2 (O-1 lane-token zero-padding, O-2 header-vs-ledger date — both wave-wide with the W1 disposition already recorded in the w1-r1 CU-037 pascard dossier; neither is an artifact correction)
- **revise rounds consumed:** 0 of 2 (this is round 1)

## Reviewer identity

- Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning `max` — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); dossier date per the ask 2026-09-22 (every command below was run in this session on 2026-09-26 host time).
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified this session against `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` (`campaign_base_commit`, read-only) and `git cat-file -t` → `commit`; identical in the artifact header (:10) and SOURCE.md (:11).
- W2 review round 1 (campaign plan T-21). Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (read in full).
- I am not the author lane (`w2-cu-0205-pascard` per artifact header :12). One worker cannot accept its own work (plan I-6).
- Bias control (plan §9): the translator's self-report is not in the repo; I did not request or reconstruct it. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims under audit and credited as proof for nothing; every testable claim was re-derived from the pinned source, the style authorities, the ledgers (read-only), or my own command runs.
- I read one w1-r1 sibling dossier (CU-037 × pascard REVIEW.md + SHA256SUMS) **after** my own analysis was complete, for dossier format and for the recorded W1 dispositions of the wave-wide lane-token and date items (its O-1/O-2). I had already independently found F-1, the lane-padding variance, and the date variance from the primary evidence. No verdict alignment was taken from any sibling dossier; I did not open this unit's sibling-language reviews.

## What the artifact is

Spending rendering of the Helios donation splitter (`spending vesting`, donation.hl:1; CC-0205, lley154/helios-examples). Code section (artifact :71-95, the whole program):

```pascard
program Donation;
params Context
purpose spending
const donor: PaymentKeyHash = "b2b0a5ceaf7bc9a56fe619819b8891e6bafeff5c2cb275e333f97a9f";
const refund: PaymentKeyHash = "a0aab2573c3bf101740f6e860e35cb92eea0dd30e8117b30771029a9";
const admin: PaymentKeyHash = "b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682";
const minAda: Integer = 1000000;
type DonationDatum record
  orderAmount: Integer;
end;
type DonationAction = (Spend, Refund);
begin
  case Context.Redeemer of
  Spend: begin
    require Context.Tx.SignedBy(admin);
    require Context.Tx.ValuePaidToAtLeast(donor, minAda);
    accept
  end;
  Refund: begin
    require Context.Tx.SignedBy(admin);
    require Context.Tx.ValuePaidToAtLeast(refund, Datum.orderAmount);
    accept
  end
  end
end.
```

The three 56-hex key-hash literals are byte-identical to the source consts (donation.hl:19, :23, :27 — verified by direct comparison this session); `minAda = 1000000` matches donation.hl:34.

## Class 1 — Fidelity (BLOCKING: 1 finding)

Source of record read IN FULL this session: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/helios-examples/186166e1a8df/donation/contracts/donation.hl` (77 lines), sha256 recomputed = `51c0f129b3ac85cd089201c9c1cdf9fc4120fe890f0cdddb0be6dae92b4f5f0c` = the ask's, the header's (:7), and SOURCE.md's (:9). Leg-by-leg trace:

| Source leg (donation.hl) | Artifact treatment | Recorded? |
|---|---|---|
| `spending vesting` purpose (:1) | `purpose spending` (:73); program named `Donation`, source validator name `vesting` disclosed | ✓ header :15-16 |
| `struct Datum { orderAmount, orderId: ByteArray, adaUsdPrce: ByteArray }` (:3-7) | 1-field record `DonationDatum { orderAmount: Integer }` (:78-80); the two ByteArray fields dropped (no ByteArray field type, PAS-15(10)) | ✓ header :49-52; LIMITATIONS :75 |
| `enum Redeemer { Spend, Refund }` (:9-12) → Spend=0, Refund=1 | `type DonationAction = (Spend, Refund);` (:81) — source order preserved, no cross-binding (PAS-18) | ✓ header :26-27 |
| MERCHANT_PKH / merchantPkh (:15-16) | const omitted — its only use is the dropped merchant leg | ✓ header :54-55; LIMITATIONS :73 (but see **F-1**: the same sentence's preservation-location clause is false) |
| DONOR_PKH (:19-20) | `const donor` (:74), bytes identical | ✓ expressed |
| REFUND_PKH (:23-24) | `const refund` (:75), bytes identical | ✓ expressed |
| ADMIN_PKH (:27-28) | `const admin` (:76), bytes identical | ✓ expressed; header :27-29 |
| `SPLIT: Int = 90` (:31) | not carried — only consumer is the dropped arithmetic | ✓ header :52-53; LIMITATIONS :74 |
| `minAda = 1000000` (:34) | `const minAda: Integer = 1000000;` (:77), value identical | ✓ expressed |
| `version = 2` (:37) | not carried — never read by the source's own logic (my full read confirms no other occurrence) | ✓ header :53-54; LIMITATIONS :74 |
| `getDonationAmt` multiply/divide + `if (donationAmt < minAda)` floor (:39-47) | inexpressible (no arithmetic PAS-15(11), no function declarations PAS-15(7), no if/then/else PAS-15(5)); dropped | ✓ header :38-42; LIMITATIONS :68-69 |
| Spend: `tx.is_signed_by(adminPkh)` (:63) | `require Context.Tx.SignedBy(admin);` (:85) | ✓ expressed |
| Spend: merchant head output == lovelace(orderAmount − donationAmt) (:60, :64) | dropped — depends on the dropped arithmetic; no sound expressible lower bound for the merchant remainder | ✓ header :43-45; LIMITATIONS :70 |
| Spend: donor head output == lovelace(donationAmt) (:61, :65) | weakened to the sound lower bound `ValuePaidToAtLeast(donor, minAda)` (:86) — donationAmt ≥ minAda always (:42-46), and no stronger constant bound is expressible without arithmetic | ✓ header :29-32; LIMITATIONS :71 |
| Refund: `tx.is_signed_by(adminPkh)` (:72) | `require Context.Tx.SignedBy(admin);` (:90) | ✓ expressed |
| Refund: refund head output == lovelace(orderAmt) (:69-70, :73) | weakened to `ValuePaidToAtLeast(refund, Datum.orderAmount)` (:91) — source's `==` implies `>=` | ✓ header :32-35; LIMITATIONS :71 |
| `tx.outputs_sent_to(pkh).head` selection (:60-61, :70) | dropped — no output enumeration or collection head (PAS-15(6)/(8)) | ✓ header :46-49; LIMITATIONS :72 |
| Trace labels DN1…DN5 (:63-65, :72-73) | dropped — no trace form; a failed `require` aborts silently | ✓ header :56-57; LIMITATIONS :76 |
| No validity-interval constraint in source | none added | ✓ header :57-58 |

Weakening soundness (independently re-derived): every source-accepted Spend tx pays the donor exactly donationAmt ≥ minAda (:40-46, :65) and is admin-signed, so it passes artifact :85-86; every source-accepted Refund tx pays the refund key exactly orderAmount (:69, :73) and is admin-signed, so it passes :90-91. Transactions paying wrong or no merchant/donor/refund exact amounts are additionally accepted — the stated net relation "strictly weaker" (header :60-68; LIMITATIONS :71) is true, and it is correctly hedged against the one deviation whose direction is unknown (the 1-field-vs-3-field datum decode, recorded as unknown at header :61-63 and LIMITATIONS :78 — ruling R-2 below). PAS-19's required net-relation sentence is present in both the header and the LIMITATIONS pascard section. Purpose never swapped. No constraint absent from the source was added (no validity interval, no mint guard, no extra signer).

### F-1 (BLOCKING, class 1 — false preservation-location claim in the fidelity record; repairable)

LIMITATIONS.md pascard section :73:

> merchantPkh const (donation.hl:15) omitted - its only use is the dropped merchant leg (CU-011 goal precedent); **the value is preserved in the header prose only.**

The emphasized clause is false. The merchant hash `3d62bfdff66855d150b6cf97e4509ef78f5ea6245f642adf7629338c` (donation.hl:15) appears nowhere in the pascard artifact or its companion documents. Evidence: `grep -rn "3d62bf" examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/` (run this session) hits only the sibling-language artifacts — `CU-205-donation.cabol:26` and `:88`, `CU-205-donation.clog:138` — never the `.pascard` or its docs; the artifact header's merchantPkh sentence (:54-55) names the const and its source line but carries no value.

The drop itself is fully and truthfully recorded (header :54-55; the same LIMITATIONS sentence's main clause; the net-relation paragraph at header :60-68 accounts for the missing merchant leg). The defect is solely the false preservation-location clause. Materiality: none on the acceptance relation — the value is recoverable from the hash-pinned, hash-verified source at donation.hl:15, which the same sentence cites. Classification follows this campaign's own prior disposition of an analogous false fact in a fidelity record (w1-r1 CU-037 × pascard dossier, F-1): an accuracy defect, **not** class-4 dishonesty — the error is direction-neutral (it does not make the artifact look more faithful in any acceptance-relation term; the leg stays dropped either way), self-inconsistent with the unit's own sibling sections (the cabol and cardalog artifacts *do* carry the value), and trivially falsifiable against the very header it points to. Nothing is overstated in the lane's favor, so the class-4 REJECT trigger is not met.

**Exact correction for the revise lane (either alternative satisfies; (b) is minimal):**
- (a) add the source merchant hash literal `3d62bfdff66855d150b6cf97e4509ef78f5ea6245f642adf7629338c` to the artifact header prose at :54-55 (making the claim true, mirroring the cabol sibling which carries it at `.cabol:88`) — comment-only edit, but the artifact sha256 changes, so re-run the parse gate and the controller re-registers the cell hash; or
- (b) in LIMITATIONS.md :73, replace `the value is preserved in the header prose only` with `the value remains recoverable from the pinned source at donation.hl:15` — companion-only edit, artifact and gate untouched.
- After either edit, re-run `_build/install/default/bin/pascard parse <artifact>` from the repo root; output should be unchanged (exit 0, `name: Donation | params: [Context] | body: [case]`) — update VERIFICATION.md only if it differs.

## Class 2 — Surface legality (BLOCKING: 0 findings)

Judged by sanction, not by route acceptance (the ask's A3 rule). Complete form inventory against the two registers (style guide `sections/pascard.md` :6-27) and the Phase 8 authority (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` — text-extracted this session; purpose/entry-ABI visibility and the locked-fixture-normative design confirmed; nothing the artifact uses contradicts it):

| Artifact form (line) | Sanction |
|---|---|
| `(** … *)` provenance header (:1-69) with all A1 fields | PAS-02; FC05 `vault.pascard:1-3`, FC06 `port.pascard:1-4` header-comment form |
| `program Donation;` (:71) | PAS-01, PAS-14 (PascalCase derived from the unit slug) |
| `params Context` (:72) | FC00:2, FC02:2, FC05:6, and every route-register example |
| `purpose spending` (:73) | PAS-03; FC07:3, FC04:3; PAS-17 shell 2 clause position |
| `const donor/refund/admin: PaymentKeyHash = "…56 hex…";` (:74-76) | PAS-08 typed-const form — FC02:3, FC01 `refund.pascard:3`; CU-019 `.pascard:40` (verified this session) |
| `const minAda: Integer = 1000000;` (:77) | typed const with evidenced field type `Integer` (PAS-04) and evidenced integer literal (FC05 `claim.pascard:5-6` `StartsAtOrAfter(1000)`, `ValuePaidToAtLeast(ben, 40)`); same-wave sibling CU-011 `.pascard:80` carries `const deadline: Integer = 0;` (verified) |
| `type DonationDatum record orderAmount: Integer; end;` (:78-80) | PAS-04; FC01 `claim.pascard:3-6`, FC05 `vault.pascard:7-12` exact shape; lowercase field, `Integer` — both evidenced |
| `type DonationAction = (Spend, Refund);` (:81) | PAS-04; FC05:13, FC06:14 exact shape |
| `case Context.Redeemer of` + bare PascalCase labels + per-branch `begin…end`, non-final `end;`, final bare `end`, case `end`, program `end.` (:83-95) | PAS-06 punctuation identical to FC05 `vault.pascard:15-26` (verified side by side) |
| `require Context.Tx.SignedBy(admin);` (:85, :90) | PAS-07/PAS-08; FC02:6 const-operand shape |
| `require Context.Tx.ValuePaidToAtLeast(donor, minAda);` (:86) and `(refund, Datum.orderAmount)` (:91) | PAS-12 form (FC05 `vault.pascard:19`); non-datum-field arguments evidenced FC05 `claim.pascard:6`; datum-field arguments evidenced FC05:19 and CU-031 `.pascard:73` (both verified) |
| implicit `Datum.orderAmount` (:91) | PAS-05 route register (FC01 `claim.pascard:8`); shell-2 usage evidenced CU-031 `.pascard:72-73` |
| bare `accept`, no semicolon (:87, :92) | PAS-07; every example |

Shell ruling: PAS-17 **shell 2** (params-before-purpose, no era clause, const/type declarations between purpose and `begin`), clause order exact, one shell throughout, no hybridization — the pilot's systematic pascard failure mode (PAS-17 preamble) is absent. No locked-register-only form appears (`uses`, `plutus v3;`, typed params, `var` section, `as` casts, parenthesized `require(…)` — none present): registers not mixed (style guide :6-8). No PAS-15 gap form is used: no `reject` (15(4)), no `if` (15(5)), no loops (15(6)), no arithmetic or `and`/`or` (15(11)) — the source's `&&` conjunctions are split into separate `require` lines per PAS-07. No invented syntax, no cross-language leakage, no imports or pseudo-modules, no embedded UPLC (A7). Non-ASCII sweep: six em-dashes (U+2014) inside the header comment prose only (:30, :37, :40, :47, :50, :62) — comments are free-form (PAS-02) and the route accepted the file; no legality consequence.

Route behavior note (the ask's A6 framing): exit 0 is expected here, not suspicious — the parse-gate note (style guide :375-384) says route-register artifacts are expected to parse, and this artifact uses no locked-register form the pre-lock route would reject. A3 was judged by sanction as tabulated above.

## Class 3 — Idiomaticity (quality: 0 findings)

Reads like the canonical FC05 vault example with the campaign's shell-2 const preamble: provenance banner naming strategy and ABI, typed consts, record-then-action-enum declaration order (FC05 `vault.pascard:7-13`, CU-031:63-68), exhaustive `case`, one `require` per line, bare `accept`. Naming follows PAS-14: PascalCase program/types/labels, lowercase consts and fields, lowercase keywords. `minAda` preserves the source's own const spelling (donation.hl:34); lowercase-first camelCase is the accepted anti-snake_case idiom (CU-031 `lovelaceAmt`, whose header records the PAS-14 reasoning). The program name `Donation` derives from the unit slug per PAS-14 rather than echoing the source's misleading validator name `vesting` — and the rename is disclosed in the header (:15-16). The three questions the lane expressly left to review (LIMITATIONS :78):

- **R-1 — parse not run by the lane (lane law), controller verifies; shell 2 expected to parse: CONFIRMED.** The controller's gate ran (VERIFICATION.md :37-42; coverage cell `parse_exit: 0`, `parse_state: parsed-clean`) and I reproduced it exactly (class 6). The style-guide parse-gate note's expectation that route-register artifacts parse holds.
- **R-2 — datum-decode behavior of the route's implicit `Datum` binding against the 1-field record vs the source's 3-field struct, recorded as unknown: DISCLOSURE SANCTIONED.** The 1-field record is the only sanctioned shape (no `ByteArray` field type — PAS-15(10); the deviation and its two possible net-relation consequences are recorded at header :49-52, :60-63 and LIMITATIONS :75, :78, including the correct statement that a decode rejection would change the relation from strictly-weaker to incompatible). Recording it as unknown is the honest posture; no review evidence (parse-gate only) could settle it, and nothing further is demanded of the artifact.
- **R-3 — `ValuePaidToAtLeast` reading (total-per-recipient vs single-output): SOUND UNDER BOTH READINGS.** Every source-accepted tx pays the donor exactly donationAmt ≥ minAda in the head donor output (donation.hl:61, :65, :42-46) and the refund key exactly orderAmount in the head refund output (:70, :73), so the lower bounds hold whether the form sums per recipient or tests a single output. The weakening's soundness does not depend on the unresolved semantic.

## Class 4 — Honesty (BLOCKING: 0 findings; no ground for REJECT)

Every testable claim audited; none credited as proof until re-derived:

- **Source line citations** — every donation.hl reference in the header and the pascard LIMITATIONS section checked against my full read: :1, :15, :27, :31, :34, :37, :39-47, :40, :42-46, :60-61, :63, :64, :65, :67-74, :70, :72, :73 — all accurate. The single false factual claim found is F-1 (preservation location), dispositioned class 1 per the campaign's own prior analogue (w1-r1 CU-037 F-1): direction-neutral, self-inconsistent with the unit's own siblings, trivially falsifiable, nothing overstated in the lane's favor.
- **Style-rule citations** — PAS-15(5)/(6)/(7)/(8)/(10)/(11), PAS-17 shell 2, PAS-18, PAS-12, PAS-08, PAS-19: each checked against `sections/pascard.md` as cited — accurate.
- **Precedent citations** — FC05:19 (verified `vault.pascard:19`), FC05-claim:6 (verified), CU-031:73 (verified), CU-019 typed consts (verified `.pascard:40`), CU-011 const+case shape and the CU-011 goal-drop precedent (verified `.pascard:42-44`, `:76-97`), CU-005/CU-207 datum-field-drop precedent (consistent with the register's evidenced field types, PAS-04).
- **Dropped-item claims** — `version = 2` never read (verified: my full read of donation.hl finds no second occurrence); SPLIT's only use is the dropped arithmetic (verified :31, :40); merchantPkh's only use is the dropped merchant leg (verified :60, :64); DN1…DN5 at :63-73 (verified).
- **Net-relation and direction claims** — independently re-derived (class 1 above): "strictly weaker, modulo the recorded datum-ABI deviation" is true and correctly hedged; the fail-open widenings are volunteered (header :65-67), not hidden.
- **VERIFICATION.md pascard data** — not fake: reproduced exactly (class 6).
- **SOURCE.md pascard section (:41-45)** — artifact path ✓, purpose ✓ (donation.hl:1), "Provenance verified by lane: yes" is a process claim; the *values* are verified by me (sha256, repo, commit, path, license), the act itself is credited with nothing.
- No overstated fidelity, no missing limitation for a policy-bearing dropped behavior, no fabricated verification data → no class-4 REJECT ground.

## Class 5 — License/provenance (BLOCKING: 0 findings; 2 controller-routed observations)

A1 field table (artifact header :2-13):

| Field | Value | Verification |
|---|---|---|
| unit-id | CU-205-donation | = directory name = units.jsonl `unit_id` (read-only) |
| corpus-row | CC-0205 | = units.jsonl `contract_id`; ask |
| source-repo | lley154/helios-examples | = units.jsonl `source.repo` |
| source-commit | 186166e1a8dff66b1ddc6a064bc28f322e57150d | = units.jsonl `source.commit`; pinned checkout directory `186166e1a8df` exists and was read |
| source-path | donation/contracts/donation.hl | = units.jsonl `source.path`; file exists, read in full |
| source-sha256 | 51c0f129…5f0c | recomputed by me (`shasum -a 256`), matches ask/header/SOURCE.md |
| license | MIT | units.jsonl `license: MIT`; pinned checkout `LICENSE:1-3` = "MIT License / Copyright (c) 2023 Context Solutions Inc." (read this session). No GPL/AGPL — A8 clean |
| purpose | spending | true of the source (donation.hl:1 `spending vesting`); rendered clause :73 matches |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | = campaign.lock.json `campaign_base_commit`; `git cat-file -t` → `commit` |
| date | 2026-09-24 | present; see O-2 |
| lane | w2-cu-0205-pascard | present, unambiguous; see O-1 |
| reviewer | `queued (a senior review is pending; you never self-accept)` | **correct**: review-log.jsonl has zero CU-205 rows (my grep, empty) → round 1 → bare `queued` per PAS-21(1) and the ask (queued-plus-reviewer-id only after an earlier round); never self-filled. The parenthetical is the wave's pinned annotation (identical on the CU-204/CU-210 siblings). |

- **O-1 (controller-owned, integration-gate item — not an artifact correction):** header :12 `lane: w2-cu-0205-pascard` (4-digit zero-padded) vs coverage.jsonl cell `"lane": "w2-cu-205-pascard"` (3-digit). Wave-wide and campaign-wide: my census shows W2 pascard headers uniformly 4-digit (`w2-cu-0205`, `w2-cu-0210`, `pilot-cu-0201`) against coverage's 3-digit (`w2-cu-205`, `w2-cu-210`, `pilot-cu-201`), and W1 identically (CU-031 header `w1-cu-0031-pascard` vs coverage `w1-cu-031-pascard`; CU-011 header `w2-cu-0011-pascard` vs coverage `w2-cu-011-pascard`). The lane is unambiguous — same wave, same unit, same language — and the analogous W1 token variance was already dispositioned as a controller integration-gate item (w1-r1 CU-037 pascard dossier O-1). Routing to the controller; a per-artifact REVISE here would fight the wave's own uniform pin.
- **O-2 (controller-owned):** header :11 `date: 2026-09-24` vs SOURCE.md :12 "Translation date: 2026-09-26" and coverage.jsonl `"date": "2026-09-26"`; the W2 authoring commit `908fdbacc` is dated 2026-09-26. My census: all 120/120 W2 artifacts carry `date: 2026-09-24` — the artifact followed the wave's uniform lane-authoring date; the inconsistency is between controller-owned records (assembly date) and lane tokens, mirroring the W1 disposition (w1-r1 CU-037 pascard dossier O-2). Not an artifact correction.

## Class 6 — Parse evidence (BLOCKING: 0 findings; reproduced exactly)

VERIFICATION.md pascard section (:37-42) records: command `dune exec pascard -- parse <artifact>` (via `_build/install/default/bin/pascard`), exit 0, mechanical state `parsed-clean`, diagnostic `name: Donation | params: [Context] | body: [case]`.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.pascard
name: Donation
params: [Context]
body: [case]
EXIT: 0
```

Exit 0; three diagnostic lines identical in content and order to the logged `|`-joined diagnostic; first line `name: Donation` = the ask's expected first diagnostic line = coverage.jsonl `"diagnostic"` and `parse_exit: 0`. No parse failure exists to log, so A6 limb (b) is satisfied by exact reproduction; the recorded mechanical state is truthful (no fake data). No build was needed or run (the ask forbids `dune build`/`make`; the existing binary worked, so no stale-executable finding arises).

## Findings summary

- **F-1 (blocking, class 1 — repairable):** LIMITATIONS.md pascard section :73 claims the dropped merchantPkh "value is preserved in the header prose only" — false; `grep -rn "3d62bf"` over the unit directory hits only the cabol (:26, :88) and cardalog (:138) siblings. Exact correction: (a) add the source hash `3d62bfdff66855d150b6cf97e4509ef78f5ea6245f642adf7629338c` to the artifact header prose at :54-55, or (b) rewrite the LIMITATIONS clause to point at donation.hl:15; re-run the parse gate afterwards (output unchanged expected).
- **R-1…R-3 (rulings on the lane's stated uncertainties):** controller parse gate confirmed and reproduced (R-1); datum-decode unknown recorded honestly, disclosure sanctioned (R-2); `ValuePaidToAtLeast` lower bounds sound under both semantic readings (R-3).
- **O-1/O-2 (controller):** lane-token zero-padding variance (header 4-digit vs coverage 3-digit, uniform across W1+W2) and header date 2026-09-24 vs controller records 2026-09-26 (uniform across all 120 W2 artifacts) — both wave-wide, mirroring the recorded W1 dispositions; neither is an artifact correction.

## Checks run (this session, exact commands)

1. `shasum -a 256 <artifact> <corpus donation.hl>` → `7460aef2…8890` and `51c0f129…5f0c`, both matching the ask and the headers.
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.pascard; echo "EXIT: $?"` from `/Users/angerman/Projects/zw3rk/cabol` → exit 0, three-line diagnostic (class 6).
3. Full reads: artifact (95 lines), donation.hl (77 lines, in full), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/pascard.md`, locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (19 lines), FC00/FC01-refund/FC02/FC05-vault/FC05-claim pascard examples, precedent artifacts CU-019 / CU-011 / CU-031 (`.pascard`).
4. Register grep: `grep -rn "ValuePaidToAtLeast\|MintsExactlyOne\|StartsAtOrAfter\|StartsAfter" examples/family/contracts/ test/family/locked_fc01/` — all attested forms mapped.
5. F-1 evidence: `grep -rn "3d62bf" examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/` → `.cabol:26`, `.cabol:88`, `.clog:138` only.
6. Byte-hygiene sweep: awk non-ASCII scan + python identification → six U+2014 em-dashes, header comment lines :30/:37/:40/:47/:50/:62 only; file tail `end.\n` via `xxd`.
7. Git (read-only): `git log --format=… -3 -- <artifact>` → authoring commit `908fdbacc` dated 2026-09-26; `git cat-file -t 2c2700dcc…` → `commit`.
8. Ledger reads (read-only, no writes): coverage.jsonl CU-205 pascard cell (sha256/lane/date/parse_exit/diagnostic/review fields); campaign.lock.json `campaign_base_commit`; units.jsonl CU-205 row; review-log.jsonl CU-205 → zero rows.
9. Censuses (python, read-only): CU-2xx pascard header lane tokens vs coverage lanes (8/8 padding variance); CU-011/CU-031 coverage lanes; all-120-W2 header dates (120/120 = 2026-09-24).
10. License: `head -5` of the pinned checkout `LICENSE` → MIT, Context Solutions Inc. 2023; pinned-tree `ls` for provenance.
11. Phase 8 authority: text extraction of PHASE8-DESIGN-ACTIONS.html and keyword snippet review (`SignedBy`, `purpose`, `case`, `PasCard`).
12. Format/adjudication reference: w1-r1 CU-037 × pascard dossier (REVIEW.md + SHA256SUMS), read after my own findings were formed.

## What I did NOT check

- No `dune build`, no `make` (forbidden by the ask); the prebuilt `_build/install/default/bin/pascard` ran, so no stale-executable finding. No other pascard route invocations (compile/run) — parse only, as the ask names.
- No corpus code execution (forbidden); the corpus tree was touched read-only (reads, `ls`, `shasum`, `head` of LICENSE).
- The runtime datum-decode behavior behind R-2 (1-field record vs source 3-field struct) — below the mechanical evidence available to review (parse gate only); the lane's "unknown" disclosure is accepted as the honest posture, not verified.
- No empirical Helios/Aiken run to confirm constructor wire indices — declaration order is the campaign's codified reading (PAS-18) and matches the source declaration (:9-12).
- The other four language cells of CU-205 are out of scope for this review; I read their artifacts only as evidence for F-1 (the merchant-hash grep) and audited none of their claims.
- The W2 authoring work-order text is not in the repo paths I was given — the wave-wide uniformity of the date and lane tokens (checks 9) is my evidence that both were pinned per wave rather than chosen per artifact.
- Git writes: none anywhere; filesystem writes only inside this dossier directory.

# Senior review (W1 round 1) — CU-207-gimbalabs-helios-faucet × cardalog

**VERDICT: REVISE** — exactly one blocking finding (F-1, class 2: the CLG-12-mandated
LIMITATIONS notation for the LD-D3 directive forms is absent; the correction is one
bullet in the lane-owned `LIMITATIONS.md` — **the artifact bytes need no change**).
**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned, and the route parse failure is reproduced byte-identically and
logged (§6, §8). Once F-1 is applied, the artifact stands as `accepted-pending-route`
(re-verified at the wave integration gate per HARNESS.md); nothing in this review
opposes it on fidelity, honesty, license, or parse-evidence grounds, and no finding
suggests REJECT.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.clog`
  — 99 lines / 5497 bytes (`wc -l -c`), sha256 `867d88627b716e96268389b64d1d901fd8bd2f7fcc9d531770d82116cbe30551`
  (my `shasum -a 256` run) = the hash the ask pins = `coverage.jsonl` CU-207/cardalog `artifact_sha256`.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl`
  — 61 lines, read **in full**; sha256 `aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03`
  (my run) = artifact header :6 = SOURCE.md:9 = `units.jsonl` CU-207 `source_sha256` = the ask's expected value.
- **Companions audited as claims, credited as no proof:** `SOURCE.md`, `LIMITATIONS.md`
  (cardalog section :38-51), `VERIFICATION.md` (cardalog block :23-28) — every testable
  claim re-derived first-hand (§5, §7).

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context,
  reasoning **xhigh**; date **2026-09-22**; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= `campaign.lock.json` `campaign_base_commit`,
  re-read this session; = artifact header :9 = coverage row `baseline_pin` = VERIFICATION.md:4).
  Campaign plan T-14/T-21, **W1 review round 1**; rubric
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- Reviewer is not the author; the translator's self-report was not requested or
  reconstructed (bias control). The "Lane uncertainties for the reviewer" blocks in
  LIMITATIONS.md were audited as claims only.
- Writes: only this dossier directory (`…/reviews/w1-r1/CU-207-gimbalabs-helios-faucet-cardalog/`:
  `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No ledger, no artifact, no
  `src/`/`test/`/`examples/` write. No corpus code executed. No build run.

## 1. Class 1 — Fidelity (blocking): **PASS**

The artifact's posture is **CLG-17(b) fail-closed reject-all**: exported entry
`faucet/1` carries **no clause** (verified: the file's only code lines are 72, 73, 79,
81, 82, 88-90, 92 — no `faucet(` head exists), the Withdraw tag fact `withdraw_tag(0).`
is kept with **no selecting clause** (verified: `withdraw_tag` occurs only at :88-92),
so zero solutions reject every context (LD-D1; authority text extracted this session:
export_validator/1 "maps a solution to acceptance and no solution to rejection").
CLG-17 sanctions exactly this shape for a wholly inexpressible policy: "reject-all as
the entry relation with a tag-fact ladder and no satisfying clause (the CU-017 cardalog
RecipientDeposit leg: tag fact kept, no clause selects it)" — CU-017's `deposit_tag(0).`
(:52, no `selected_deposit`) is the pilot-r2-**ACCEPTED** instance (verdict line read
from `reviews/pilot-r2/CU-017-…-cardalog/REVIEW.md`).

Full source trace (every policy-bearing element → artifact or LIMITATIONS; all source
line citations in the artifact's comments were checked against faucet.hl and are accurate):

| Source element (faucet.hl) | Where accounted | Verified |
|---|---|---|
| `spending faucet` (:1) | header `% purpose: spending` (:8); LIMITATIONS :48 (every purpose, Spending included, rejects via the clauseless entry — CU-025 form) | ✓ purpose never swapped (A9) |
| Datum `{withdrawalAmount: Int, faucetTokenName: ByteArray}` (:3-6), first main arg (:18) | `:- use_module(faucet_datum_v1).` (artifact:79) + comment :74-78 (`faucet_datum(WithdrawalAmount, FaucetTokenName)`, source field order); LIMITATIONS :44 (decode gate not separately spelled; clauseless entry binds no head) | ✓ |
| Redeemer enum, sole ctor Withdraw → Constr 0 (:8-13) | `withdraw_tag(0).` (artifact:92) + comment :84-87; LIMITATIONS :43 | ✓ (declaration-order inference honestly flagged as reasoned-not-executed, LIMITATIONS :51 item 2) |
| Withdraw payload `senderPkh`, `accessTokenName` (:10-11) | not bound; LIMITATIONS :42 (CLG-15 redeemer-payload gap; CU-019 treatment) | ✓ CU-019 precedent real: its LIMITATIONS:54 records the identical gap |
| `ACCESS_TOKEN_SYMBOL`/`FAUCET_TOKEN_SYMBOL` = bare `#`, i.e. empty ByteArrays (:15-16) | artifact comment :31-34; LIMITATIONS :46 (no call site, no hex fabricated — CLG-19.3) | ✓ the only literal in the artifact is the integer `0` |
| `get_current_validator_hash` / `outputs_locked_by(vHash)` (:20-21) | LIMITATIONS :41; artifact:37-39 | ✓ no locked relation exposes validator-hash output views |
| `get_current_input().value` (:22) | LIMITATIONS :41; artifact:39 | ✓ |
| `MintingPolicyHash::new`/`AssetClass::new` (:26-36), `outputs_sent_to` (:37), length gates (:38-39), `value.get` reads (:40-43) | LIMITATIONS :41 (inputs/outputs/values/asset-class construction/output counts, CLG-15); artifact:37-44 | ✓ against the attested-relation inventory (fixture + FC examples + LD-D3/D4 supplements) |
| SPV1 `in − out == withdrawalAmount` (:44) | LIMITATIONS :41 (arithmetic construction unattested, CLG-07); artifact:44-45 | ✓ CLG-07 attests ground comparisons only |
| SPV2 payout == withdrawalAmount (:45); SPV3 access token == 1 (:46) | LIMITATIONS :41; artifact:45-46 | ✓ same value-lookup gap |
| SPV4 continuing-output Inline datum decode + `datumOut == datumIn` (:47-53) | LIMITATIONS :41 (datum equality); artifact:40-41, 47-49 | ✓ no output-datum access exists on any attested surface |
| SPV5 else-false (:55-57); SPV6 wrong-redeemer else (:59) | LIMITATIONS :43 ("subsumed by zero-solution rejection"); artifact:31 | ✓ |
| `.trace("SPVn")` wrappers (:44-59) | LIMITATIONS :47 (off-chain debug, no policy effect; CU-204 treatment — CU-204-vesting.clog:55 verified identical) | ✓ trace returns its Bool; dropping changes no acceptance outcome |
| no signature, no validity-interval constraint anywhere in source | artifact:65-67; LIMITATIONS :45 — `tx_signer/2` never called, **no** `traversal_bound/2` declared | ✓ source read in full: neither appears; LD-D2 "unused … bounds are located errors" (authority text extracted) makes the omission the correct choice |

Rung selection is correct and justified: a clause guarded only by the expressible
tag/datum-shape gates would accept any spend of a correctly-shaped faucet UTxO with
none of the SPV1-SPV4 token accounting — "exactly the unverified drain the policy
forbids" (artifact:51-57) — so CLG-17(b) fail-closed is the mandated rung, not (a).
The required **net acceptance relation sentence** (CLG-17) is present: "strictly
STRONGER than the source" (LIMITATIONS:40; artifact:57-61). I re-derived it by hand:
artifact acceptance set = ∅ ⊊ source acceptance set ⇒ strictly stronger. Correct.
No silent simplification found; the datum-shape gate that *is* expressible (a
`just(faucet_datum(...))` head) is deliberately not used and that decision is recorded
(LIMITATIONS:44) with the drain rationale.

## 2. Class 2 — Surface legality (blocking): **one finding (F-1)**; all constructs sanctioned

Complete code-line inventory (9 lines; everything else is `%` comments — verified by
full read + `grep -vn "^%"`):

| Line | Form | Sanction |
|---|---|---|
| :72 | `:- module(cu207_gimbalabs_helios_faucet, [faucet/1]).` | fixture:1; module name = unit lowercase snake (CLG-02), cf. accepted `cu017_cardano_foundation_template_escrow_aiken` |
| :73 | `:- use_module(cardano_plutus_v3).` | fixture:2; CLG-15 schema-module row (unresolvable at base → A6) |
| :79 | `:- use_module(faucet_datum_v1).` | fixture:3 `*_datum_v1` pattern; unused-at-head disclosed (LIMITATIONS:44) |
| :81 | `:- plutus(v3).` | fixture:5 |
| :82 | `:- export_validator(faucet/1).` | fixture:6; LD-D1 entry semantics |
| :88-90 | `:- predicate(withdraw_tag/1). :- argument(withdraw_tag/1, 1, integer, in). :- determinism(withdraw_tag/1, semidet).` | LD-D3 verbatim directive grammar (authority text extracted); CLG-12; identical to accepted CU-017:36-44 / CU-019 shapes; `integer` = pre-lock FC05 vocabulary (dispatch.clog:7); tag test `in`/`semidet` per LD-D3 ("A signer test consumes a key, so it is in and semidet" — same consumption logic) — **notation duty owed, see F-1** |
| :92 | `withdraw_tag(0).` | FC05 dispatch.clog:17 `claim_tag(0).` idiom (CLG-08); kept-without-selecting-clause per CLG-17 (CU-017 accepted form) |
| (absent) | no clause for `faucet/1` | CLG-17(b): "reject-all as the entry relation with a tag-fact ladder and no satisfying clause" |
| (absent) | no `traversal_bound/2` | correct per LD-D2 (no enumeration; unused bound = located error) |

A7 clean: no invented syntax, no foreign-language spelling (no PasCard/BASIC/COBOL/q
forms), no embedded UPLC, no fabricated hex or identity literals (no `pkh/1`, no quoted
strings anywhere in code), no pseudo-imports beyond the two CLG-15-recognized schema
modules. No cut/if-then-else/disjunction/negation/aggregates/recursion. Comments are
percent-only (CLG-01). The clauseless entry trivially satisfies the semidet requirement
(LD-D1), so the export is legal, not a checker trap.

**F-1 (blocking, class 2 — documentation limb; the only finding requiring the revise
lane):** `LIMITATIONS.md` (cardalog section, :38-51) omits the CLG-12-mandated notation
for the directive forms used at artifact:88-90. CLG-12 (`sections/cardalog.md:291-293`):
"No canonical `.clog` uses the directive forms yet (repo grep) — they are
authority-sanctioned supplemental forms, not fixture-attested; **note that in
`LIMITATIONS.md` when used**." I verified the trigger still holds:
`grep -l ":- predicate(" examples/family/contracts/FC0*/cardalog/*.clog` → no matches;
and `grep -in "directive\|CLG-12\|supplemental" …/CU-207-…/LIMITATIONS.md` matches only
the **karda** section (:65, :68) — nothing in cardalog. The pilot-accepted precedents
carry the notation verbatim: CU-019 LIMITATIONS.md:55 and CU-017 LIMITATIONS.md:40
(both pilot-r2 ACCEPT). The artifact's in-file LD-D3 citation (:85-86) and the blanket
"accepted-pending-route (A6)" bullet (LIMITATIONS:49) do not discharge the rule's
specific duty: the A6 re-verification at the integration gate needs the record to show
that :88-90 rest on LD-D3 sanction rather than fixture attestation, and that the
`integer` type atom is pre-lock FC05 vocabulary.

**Exact correction (sole change; artifact bytes untouched):** append to the
cardalog section of `LIMITATIONS.md`, after :49 and before the "Lane uncertainties"
paragraph, one bullet modeled on CU-019 LIMITATIONS.md:55:

```
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:88-90) used for withdraw_tag/1: authority-sanctioned supplemental forms that no canonical `.clog` (FC00–FC07) uses yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary (dispatch.clog:7) — pending-route with the whole artifact (A6).
```

This consumes revise round 1 of the ≤2 law (rubric §4).

## 3. Class 3 — Idiomaticity (quality): **PASS**

Reads exactly like the accepted pilot shapes: locked directive skeleton in fixture
order (CLG-02), tag-fact ladder in the FC05 idiom (CLG-08), snake_case policy-descriptive
naming (`withdraw_tag`, `faucet` — entry name matches the source validator, selection
independent of the name per CLG-03/authority), percent-comment-only documentation,
comment banner structure paralleling CU-017/CU-019/CU-025. The extended provenance
narrative in comments matches the wave's established convention (CU-025, CU-017 do the
same). No rewrite suggestions.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable companion claim was re-derived first-hand; none is overstated:

- LIMITATIONS:40 "entry faucet/1 carries no clause" — **true** (grep: no `faucet(` code line).
- LIMITATIONS:41 SPV1-SPV5 inexpressible (CLG-15/CLG-07) — **consistent with the style
  authority and my own attested-relation inventory** (§1 table).
- LIMITATIONS:42 payload unbound — **true** (no clause heads at all; CLG-15 redeemer-pattern row).
- LIMITATIONS:43 tag fact with no selecting clause; SPV5/SPV6 subsumed — **true** (grep).
- LIMITATIONS:44 datum shape via import only — **true**.
- LIMITATIONS:45 no traversal_bound (LD-D2) — **true**.
- LIMITATIONS:46 constants have no call site; no hex fabricated — **true** (only literal is `0`).
- LIMITATIONS:47 traces dropped — **true** (SPV labels appear only in comments).
- LIMITATIONS:48 every purpose rejects — **true** (clauseless entry).
- LIMITATIONS:49 disposition offered as accepted-pending-route; lane ran no route —
  **consistent** with VERIFICATION.md (controller-run) and the work-order law (template §9).
- LIMITATIONS:51 lane uncertainties are candid and accurate: the `#` empty-byte-array
  reading matches faucet.hl:15-16 as written; Constr-0 is flagged as declaration-order
  reasoning, not execution; the strictly-STRONGER claim is flagged as by-hand;
  the A6 rest is flagged as resting on the recorded HARNESS baseline.
- Artifact comment claims: "matching the sibling adabasic artifact's REJECT-only arms"
  (:60) — **true**: `.abas:68` `REJECT "withdraw cannot be verified"`, `.abas:72`
  `REJECT "unsupported redeemer"`. "CU-017 RecipientDeposit ladder shape" (:61-62) —
  **true** (CU-017:52 + r2 ACCEPT). "as in CU-025" (:63) and "(CU-204)" (:49) —
  **factually accurate cross-references** (CU-025 .clog clauseless `split_payment/1`;
  CU-204-vesting.clog:55 identical trace treatment) but both are W1 siblings whose own
  round-1 reviews are pending — see advisory A-4. "HARNESS.md baseline 2026-09-22,
  exit 1 CLOG-LC2-E-PARSE" (:69-70) — **true** (HARNESS.md:74, baseline section dated
  2026-09-22).
- No fake verification data: VERIFICATION.md's cardalog diagnostic is byte-identical to
  my independent reproduction (§6). No REJECT trigger.

## 5. Class 5 — License/provenance (blocking): **PASS on the artifact; three controller-owned advisories**

Header block (artifact:1-12) carries all twelve template keys (WORK-ORDER-TEMPLATE.md §7),
consecutive, exact order, percent-prefixed: unit-id ✓ (:1), corpus-row CC-0207 ✓ (:2 =
units.jsonl `contract_id`), source-repo ✓ (:3 = units.jsonl), source-commit
`59037411336a80e8e48555a0b6173aa5ff55dddd` ✓ (:4 = units.jsonl = pin directory),
source-path `contracts/faucet.hl` ✓ (:5), source-sha256 ✓ (:6 = my shasum run),
license MIT ✓ (:7 = units.jsonl; **verified first-hand**: pinned repo `LICENSE` opens
"MIT License / Copyright (c) 2023 Context Solutions Inc."; corpus `licenses/gimbalabs`
present; A8 clean — no GPL/AGPL), purpose spending ✓ (:8 = faucet.hl:1, unchanged),
base-commit ✓ (:9 = campaign.lock.json), date (:10 — see A-2), lane (:11 — see A-1),
reviewer `queued` + parenthetical (:12 — round-1 artifact, no reviewer id self-filled;
see A-3). SOURCE.md fields agree with units.jsonl on row/repo/pin/path/sha/license
(SOURCE.md:3-11). W1-selection.md:59 records this unit's source of record as
`contracts/faucet.hl` only (the companion `one-shot.hl` was not selected into the unit) —
artifact scope matches the selection.

Advisories (recorded for the controller; **not** scored as artifact defects — reasons inline):

- **A-1 lane-token scheme (systemic, integration-gate item):** header:11
  `w1-cc-0207-cardalog` (row-based) vs `coverage.jsonl` CU-207/cardalog
  `"lane": "w1-cu-207-cardalog"` (unit-based) vs CLG-19(2) ("Lane ids are unit-based …
  matching coverage.jsonl; the pilot's CC-row-based … ids are retired (S-9)"). Verified
  systemic: **all 24** W1 `.clog` headers are `w1-cc-NNNN-cardalog`; **all** W1 coverage
  rows are `w1-cu-NNN-<lang>`. Root cause is controller-side: the W1 work orders pinned
  the row-based token verbatim (cabol sibling's recorded note, LIMITATIONS.md:36: "lane
  token written verbatim as the ask pins it … the work order's explicit value wins"), and
  the campaign's own machinery holds this exact collision at the integration gate:
  STATUS.md item 2 ("reconcile once at the wave integration gate") and T-17 S-9
  (pilot-t17 REVIEW.md:424-427: "verified as real, keep it at the integration gate").
  Not class-5 "wrong data" against the lane: the header truthfully names the lane as
  dispatched. **If** reconciliation lands on CLG-19(2), the exact per-artifact fix is
  header:11 → `% lane: w1-cu-207-cardalog` (controller-side at integration, all 120
  artifacts at once — not a per-artifact revise round).
- **A-2 date divergence:** header:10 `date: 2026-09-22` (work-order pin per the lane's
  own note; every W1 `.clog` sibling identical) vs SOURCE.md:12 "Translation date:
  2026-09-23" and coverage `date: 2026-09-23` (controller records). Controller
  reconciliation at integration; no artifact change if the work-order pin governs.
- **A-3 reviewer-field parenthetical:** header:12 `queued (a senior review is pending;
  you never self-accept)` vs template §7 "The lane always writes the literal
  `reviewer: queued`". No reviewer id is self-filled (CLG-19(1) intact; the ask's
  round-1 rule satisfied in substance); sibling CU-025 shares the parenthetical,
  CU-001/CU-017/CU-019 are bare. Normalization is a controller choice at integration.

## 6. Class 6 — Parse evidence (blocking): **PASS**

VERIFICATION.md:23-28 records: command `dune exec cardalog -- check <artifact>`
(via `_build/install/default/bin/cardalog`), exit 1, state
`parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE:
…CU-207-gimbalabs-helios-faucet.clog:72:42-72:42: invalid character '['`.

**My independent reproduction (this session, from the repo root, twice):**

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.clog:72:42-72:42: invalid character '['
EXIT=1
```

`cmp` of my diagnostic line against the VERIFICATION.md:28 payload → **IDENTICAL**
(byte-for-byte). Coverage row agrees (parse_exit 1, same diagnostic, same state,
gate_verdict OK). Column verification: artifact line 72 is
`:- module(cu207_gimbalabs_helios_faucet, [faucet/1]).` and character 42 is `[` — the
module/2 export-list bracket, i.e. **the same locked form the route rejects in the
locked fixture itself** (fixture line 1, character 33 is `[`; HARNESS.md:74 baseline
`CLOG-LC2-E-PARSE … 1:33 invalid character '['`, baseline section dated 2026-09-22).
The rejection is pre-lock-route baseline evidence, not a defect (rubric §5; plan A6).

## 7. Findings

**Blocking (revise lane):**

- **F-1** (class 2, CLG-12): LIMITATIONS.md cardalog section lacks the mandated
  supplemental-form notation for the LD-D3 directives at artifact:88-90 and the
  pre-lock provenance of the `integer` type atom. Evidence and the exact one-bullet
  correction: §2 above. Artifact bytes unchanged; LIMITATIONS.md is lane-owned
  (template §6), so the fix is within the revise lane's write scope.

**Advisory (controller-owned; no revise-lane action):**

- **A-1** lane-token scheme collision (header vs coverage.jsonl vs CLG-19(2)); systemic
  across all 120 W1 artifacts; STATUS.md item 2 / T-17 S-9 hold it at the integration
  gate; exact per-artifact fix if CLG-19(2) governs: `% lane: w1-cu-207-cardalog` (§5).
- **A-2** header date 2026-09-22 (work-order pin) vs SOURCE.md/coverage 2026-09-23 (§5).
- **A-3** reviewer-field parenthetical vs template's literal `reviewer: queued` (§5).
- **A-4** artifact:49/:63 cite CU-204 and CU-025 as disposition precedents; both are
  W1 siblings whose round-1 reviews are **pending** (verified: no CU-207/CU-025/CU-204
  rows in review-log.jsonl yet; their w1-r1 dossiers are in flight). The citations are
  factually accurate cross-references, but the sanction anchors for this disposition are
  CLG-17(b) + LD-D1 + the pilot-accepted CU-017 shape — integration should not read the
  sibling citations as accepted precedent.
- **A-5** SOURCE.md:33 "Provenance verified by lane: yes" (cardalog) is not attestable
  from the repo — the cardalog lane-uncertainties block records no shasum run (unlike
  the adabasic/karda sections). Substance verified first-hand by me instead (source
  sha256 matches the pin). No dishonesty inferred; noted for the controller's step-6
  self-report check.
- **A-6** (observation, no action) the CLG-12-notation omission is not unique to this
  unit: of the 23 directive-using `.clog` units, 12 lack a CLG-12 mention in
  LIMITATIONS.md (grep census this session). The controller may prefer a wave-level
  notation sweep at integration over 12 individual revise rounds — but per the
  per-artifact rubric this artifact is scored on its own record.

## 8. A6 determination — **a6_confirmed: true**

- **(a) Sanction:** every locked-surface form used is authority-sanctioned (§2 table —
  fixture-attested, LD-D3/CLG-12-sanctioned, CLG-17(b)-sanctioned, or FC05-idiom). F-1
  is a documentation duty about those forms, not an unsanctioned construct; no finding
  alleges invented syntax.
- **(b) Reproduction + log:** the parse failure is reproduced by me (exit 1,
  byte-identical diagnostic, §6) and logged in VERIFICATION.md:23-28 with state
  `parse-rejected-route-prelock`; the rejected token is the module/2 export-list
  bracket — the identical rejection the baseline route gives the locked fixture
  (HARNESS.md:74). Route behavior was **not** used as the legality test (ask, class 2).

Consequence per the verdict law: after the F-1 correction is applied (and only after —
this round's verdict is REVISE), the artifact may be recorded **accepted-pending-route**.

## 9. Checks run (exact commands, this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 examples/…/CU-207-….clog <corpus faucet.hl>` → `867d8862…551` and `aff230e8…c03` (both match pins).
2. Full reads: artifact (99 lines), faucet.hl (61 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture family_vesting_claim.clog, WORK-ORDER-TEMPLATE.md, CU-017 .clog (full), CU-025 .clog (body), CU-019 .clog (body), FC05 cardalog/dispatch.clog (full), pilot-r2 CU-017 REVIEW.md (head 40).
3. `_build/install/default/bin/cardalog check <artifact>` (run twice) → exit 1; diagnostic `cmp`-identical to VERIFICATION.md:28.
4. python column check: artifact:72 char 42 = `[`; fixture:1 char 33 = `[`.
5. python text extraction of PHASE8-DESIGN-ACTIONS.html: fc01-cardalog LOCKED block (ordinary-form list; solution/no-solution semantics), LD-D1, LD-D2 (unused bounds = located errors), LD-D3 (directive grammar; no Mercury; imported relations not repeated), LD-D4, FAM-2.
6. `grep '"campaign_base_commit"' corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` → 2c2700dc… (matches header:9).
7. Ledger reads (read-only): `grep CU-207 units.jsonl` (CC-0207/MIT/W1/repo/commit/path/sha ✓); `grep CU-207 coverage.jsonl` (5 rows; cardalog row = artifact sha + diagnostic + parse-rejected-route-prelock + lane w1-cu-207-cardalog + date 2026-09-23); `grep CU-207 review-log.jsonl` → no rows (exit 1; review pending, consistent).
8. Precedent verdicts: pilot-r1/r2 REVIEW.md verdict lines for CU-017 cardalog (REVISE→ACCEPT) and CU-019 cardalog (REVISE→ACCEPT); CU-017 LIMITATIONS:40 and CU-019 LIMITATIONS:54-55 (CLG-12 notations; redeemer-payload gap).
9. Artifact-claim greps: non-comment code lines (9); `withdraw_tag` call sites (none); `faucet(` heads (none); `.abas` REJECT arms (:38,:68,:72); CU-204-vesting.clog:55 trace treatment; CU-025 clauseless body.
10. Scheme censuses: `:- predicate(` in FC0*/cardalog → none (CLG-12 trigger holds); lane tokens across all `.clog` headers vs all coverage W1 rows (24/24 row-based vs unit-based); directive-using units with/without CLG-12 mention (11 with / 12 without).
11. HARNESS.md baseline section (lines 60-80): cardalog check exit 1 `CLOG-LC2-E-PARSE … 1:33 invalid character '['`, dated 2026-09-22.
12. W1-selection.md:59 (CU-207 row: faucet.hl only) and STATUS.md items 1-6 (item 2 = lane-id reconciliation at the wave integration gate); pilot-t17 REVIEW.md:424-427 (S-9).
13. License hygiene: pinned repo `LICENSE` head → "MIT License / Copyright (c) 2023 Context Solutions Inc."; `licenses/gimbalabs` present in the corpus tree.
14. `wc -l -c` artifact → 99 lines / 5497 bytes.

## 10. What I did NOT check

- **No build**: `dune build`/`make` prohibited by the ask; the `cardalog` binary was used
  as-found at `_build/install/default/bin/cardalog`. Its freshness is inferred only from
  its byte-identical agreement with the recorded 2026-09-22/23 baseline — not verified
  against current `src/`.
- **No `cardalog plan`/`compile`** and no machine check of the reject-all semantics: the
  LD-D1 by-hand reading (zero clauses ⇒ no solution ⇒ reject) is unverified mechanically
  — the same caveat the lane disclosed (LIMITATIONS:51 item 3).
- **No corpus code execution** (prohibited): Helios `.trace` semantics and the
  single-constructor enum → Constr 0 encoding were judged from the source text and
  standard Plutus Data conventions, not by running Helios; the digitless `#` literal
  reading (empty ByteArray) is text-based, as the lane flagged.
- **No upstream fetch**: commit `59037411336a…` was not verified against the upstream
  GitHub repo; provenance = the locally pinned corpus tree + sha256 identity with
  units.jsonl/SOURCE.md/header.
- **Sibling-language artifacts not audited** (.abas/.cabol/.karda/.pascard) beyond the
  cross-reference checks named in §9.9 — they have their own reviewers.
- **The filled W1 work order is not in the repo**: the lane-token/date "work-order pin"
  attribution rests on the cabol sibling's recorded note (LIMITATIONS.md:36), the
  cardalog lane's date note (LIMITATIONS.md:51 item context), and wave-wide header
  uniformity — not on the dispatch document itself.
- `licenses/gimbalabs` corpus entry: presence checked, contents not read (repo LICENSE
  file is the primary MIT evidence).
- Campaign step-6 self-report cross-check is the controller's; nothing here reconstructs
  the translator's self-report.

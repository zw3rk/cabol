# REVIEW — CU-025-cardano-foundation-template-payment-spli x cardalog (W1 round 1)

**Verdict: ACCEPT — record as `accepted-pending-route` (A6 confirmed: every locked-surface
form used is authority-sanctioned, and the route's parse rejection was reproduced by this
review and is logged byte-identical in VERIFICATION.md).**

## 0. Reviewer identity and scope

- Reviewer: model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context,
  reasoning xhigh; review round dispatched with identity date 2026-09-22; this review session
  executed 2026-09-23. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; repo
  HEAD at review time `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` on
  `integration/corpus-idiomatic-translation-20260917`. W1 review round 1 (campaign plan
  T-14/T-21), rubric `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- Reviewer is not the author; the translator's self-report was never requested or
  reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md were treated as claims to
  audit, not as proof; every testable claim was re-verified against the source, the
  authorities, the ledgers (read-only), and the sibling artifacts.
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.clog`
  sha256 `5acadd91aee2764803d3ae038eea799ef2d301697da98b3afeb47b1d811d0e4b` — recomputed this
  session, matches the ask, VERIFICATION-era `coverage.jsonl` (`artifact_sha256`), and the
  unit's gate row.
- Corpus source of record read IN FULL this session:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/payment-splitter/onchain/aiken/validators/payment-splitter.ak`
  sha256 `e6d3807780956d4efc491cf6961a0b1d12ef475d5cea5a487dd0752102dcf7d2` — recomputed,
  matches the pinned value (ask + SOURCE.md:9 + artifact header:6). 356 lines: `split_payment`
  spending validator (lines 23-105) plus two Aiken tests (107-355). Corpus code was read
  only, never executed.

## 1. Fidelity (blocking) — PASS

The source policy is the two-conjunct acceptance condition at ak:96-99
(`and { has_no_additional_payees, is_split_equally }`). The artifact translates **no** policy
leg and records every leg as a gap — each recording verified against the source this session:

| Source element (verified line refs) | Recorded at | Status |
|---|---|---|
| Closed-set leg `list.difference(list.unique(output_credentials), payees) == []` (ak:38-41, credentials built ak:35-36) | artifact :32-36; LIMITATIONS cardalog :38 | gap recorded (CLG-15: no negation/universal form; no locked output-credential relation) |
| Per-payee output lovelace sums, `filter`+`foldr lovelace_of` (ak:51-62) | LIMITATIONS :39 | gap recorded; tx_output/2+sum/3 correctly scoped as pre-lock pending-route only (CLG-11 caveat — verified: FC05 `dispatch.clog:22` `sum(tx_output(Ben, Amount), Amount, Paid)` is pre-lock, absent from the locked fixture) |
| Per-payee input sums by source credential (ak:64-75) | LIMITATIONS :40 | gap recorded (no input relation attested on either stratum) |
| Fee read + `payee_input_sum > 0` branch, correction `out - (in - fee)` (ak:77-84) | artifact :38-41; LIMITATIONS :41-42 | gap recorded (no fee relation, no arithmetic construction form CLG-07, if-then-else excluded CLG-08) |
| All-nets-equal vs `option.or_else(list.head(...), 0)` (ak:87-94) | artifact :41-43; LIMITATIONS :43 | gap recorded |
| Conjunction of both legs (ak:96-99) | artifact :21 "two conjuncts" | faithful description |
| `else(_) -> fail` non-spend purposes (ak:102-104) | artifact :75-77 | recorded; artifact rejects every purpose incl. spending (superset of the source's non-spend rejection) |
| Datum `Option<Datum>{owner}` declared, never consulted (ak:15-17,25) | artifact :56-60; LIMITATIONS :46 | faithful: no decode added; both Nothing and Some pass in source, so nothing gates |
| Redeemer `{message}` declared, never consulted (ak:19-21,26) | artifact :58; LIMITATIONS :46 | faithful |
| Parameter `script_hashes: List<VerificationKeyHash>` (ak:23,30-31) | artifact :66-77; LIMITATIONS :45 | recorded: no locked parameter construct; datum relocation declined with two sound reasons (a `just(...)` head would reject datumless spends the source accepts; no list-typed datum field form) — the tightening argument matches the ACCEPTED CU-019 artifact's own reasoning (CU-019 `.clog:80-85`); no hex fabricated; source test instantiations (ak:226-233,335-342 — verified) stay source-side |
| Tests incl. `extra_signatories` (ak:221-223,330-332 — verified: transaction construction, not policy) | artifact :60-63; LIMITATIONS :48 | correctly not translated into policy; no signer gate fabricated (source demands none — "any payee can trigger settlement", ak:10-13) |
| Purpose | header :8 `purpose: spending` | preserved (A9); source is a spending validator |

- Net acceptance relation (CLG-17 mandatory sentence): present and directionally correct —
  artifact :50-52 and LIMITATIONS :44: "strictly STRONGER than the source". Source accepts a
  non-empty set (compliant equal-split transactions, demonstrated by ak:107-247); the
  clauseless entry accepts nothing; ∅ ⊊ source-accepts, and nothing the source rejects is
  accepted. No overstatement (it does not claim equivalence).
- Every source line-number citation in the artifact header and in LIMITATIONS cardalog was
  checked against the source file read this session; all are accurate.
- No silent simplification: the artifact contains zero policy code, and zero policy code is
  exactly what the recorded gaps justify (both conjuncts wholly inexpressible).

## 2. Surface legality (blocking) — PASS (A6)

Every form in the artifact (there are only directives and `%` comments; lines 79-96):

| Artifact line | Form | Sanction |
|---|---|---|
| :79 | `:- module(cu025_cardano_foundation_template_payment_spli, [split_payment/1]).` | locked fixture :1 verbatim shape; module name = unit slug lowercased/snake_cased per CLG-02 (same conversion as ACCEPTED CU-019 `cu019_cardano_foundation_template_factory_aike`) |
| :80 | `:- use_module(cardano_plutus_v3).` | fixture :2 |
| :85 | `:- use_module(payment_splitter_datum_v1).` | fixture :3 per-contract `*_datum_v1` pattern; CLG-15 schema-module row (named-but-unresolved product, disclosed LIMITATIONS :49); unused-in-head import with explanatory comment :81-84 follows ACCEPTED CU-019 precedent exactly (CU-019 :52-55) |
| :87 | `:- plutus(v3).` | fixture :5 |
| :88 | `:- export_validator(split_payment/1).` | fixture :6; entry = source validator name, policy-descriptive (CLG-03/CLG-14) |
| absent | no `:- traversal_bound/2` | correct: `tx_signer/2` is never called and LD-D2 makes unused bounds located errors; rationale recorded artifact :60-64, LIMITATIONS :47 |
| :1-77, :81-84, :90-96 | `%` comments only | CLG-01 (sole comment form; Phase 8 §cardalog: "percent comments") |
| — | zero clauses for `split_payment/1` | CLG-17 (v1.1): "When the whole policy is inexpressible, reject-all and no-export are permitted postures: reject-all as the entry relation with … no satisfying clause". LD-D1 semantics: "maps a solution to acceptance and no solution to rejection", "requires semidet behavior" — zero clauses yields zero solutions (always reject) and semidet holds trivially. The tag-fact ladder of the CU-017 model case is inapplicable: this source ignores its redeemer, so no tag dispatch exists. No rule requires ≥1 clause for an exported entry; LD-D2's located-error list covers bounds only |

- Directive order matches the CLG-02 locked skeleton (module → cardano_plutus_v3 → datum
  module → plutus(v3) → export_validator → bounds-if-any), blank-line layout as in the
  fixture.
- No invented syntax, no dossier-draft forms, no Mercury declarations, no cross-language
  leakage (A7): grep for `PaymentKeyHash(`/`DIM`/`PIC`/`->`/`;`/`\+`/`findall`/`forall`/
  `once(`/`assert`/`retract` matched only Aiken source quotations inside `%` comments
  (artifact :76 quotes `else(_) -> fail`); no hex literal appears outside the provenance
  comment fields (source-commit/source-sha256/base-commit) — no fabricated key hashes, no
  pseudo-imports, no embedded UPLC.
- Route behavior was NOT used as the legality test (per the ask): at the base commit the
  cardalog `check` route speaks the pre-lock surface and rejects the locked fixture itself at
  `1:33-1:33: invalid character '['` (HARNESS.md:74; style-guide §"Read first" item 1). This
  artifact's rejection at `79:59` is the same `[` character class — the export-list bracket of
  the fixture-verbatim `module/2` line (column arithmetic verified: `:- module(` =10 chars +
  46-char module name + `, ` → `[` at column 59).

## 3. Idiomaticity (quality) — PASS

Reads like the locked fixture skeleton plus the ACCEPTED CU-019 idiom: provenance block
first, technical header modelled on the FC05 style, one `%` per comment line, commented
directive stack, snake_case policy-descriptive naming. Two advisory prose nits, neither
requiring a rewrite (no policy text exists; both statements are exact elsewhere in the same
records):

- N-1 (advisory): artifact :26-27 compresses the fee correction to "minus their input total
  minus the fee when they fund the transaction", which read as flat arithmetic is
  out−in−fee; the source computes out−(in−fee) (ak:80-81). The exact formula is stated
  correctly twice: artifact :39-40 ("the correction out - (in - fee)") and LIMITATIONS :41.
- N-2 (advisory): artifact :35-36 "no attested relation yields output payment credentials"
  is scoped to the locked surface by the governing sentence at :32 ("wholly inexpressible on
  the locked surface"), but read in isolation could overlook pre-lock `tx_output/2` (whose
  first argument is an output credential) — LIMITATIONS :39 handles that relation precisely.
  The inexpressibility conclusion is unaffected under either reading: the closed-set leg
  additionally needs universals/negation, set difference, and a payee list, none of which
  exists on either stratum.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (cardalog section) / VERIFICATION.md was
audited; none credited as proof:

- VERIFICATION.md:23-28 cardalog block (command via `_build/install/default/bin/cardalog`,
  exit 1, state `parse-rejected-route-prelock`, diagnostic) — reproduced byte-identical this
  session (§7 below). Not fake data.
- LIMITATIONS :49 "accepted-pending-route (A6) … schema modules are named-but-unresolved
  products (CLG-15)" — matches the CLG-15 schema-module row verbatim in substance.
- LIMITATIONS :51 lane uncertainty — candidly states the reject-all spelling's checker
  legality is unverifiable today, names the static self-checks actually run, and names the
  fallback postures (CLG-17 no-export; forced fail-open) for the queued senior review to
  decide. This review decides: the clauseless reject-all spelling stands (CLG-17 + LD-D1;
  §2 above).
- Artifact :72 "(CU-019 factory_marker_policy treatment)" — verified verbatim against the
  ACCEPTED CU-019 artifact (pilot-r2 ACCEPT in review-log.jsonl): CU-019 :29-31 "The marker
  policy parameter feeds only value-shape checks that have no attested relation, so it has no
  cardalog call site here; both parameters are recorded limitations of this unit."
- Artifact :52-54 sibling-posture claims — verified against the sibling artifacts themselves:
  cabol sibling is an unconditional `REJECT BECAUSE "SPLIT POLICY NOT EXPRESSIBLE ON LOCKED
  SURFACE"` (cabol artifact :127-128); pascard sibling is a bare `begin accept end.`
  fail-open with disclosure (pascard artifact, final body + its LIMITATIONS section :69).
- Artifact :60-63 "the tests' extra_signatories is transaction construction, not policy" —
  verified: ak:221-223 and ak:330-332 are `Transaction` record fields inside test blocks.
- No overstated fidelity claim anywhere: the artifact claims strictly-stronger rejection,
  never equivalence; gaps are enumerated leg-by-leg, not summarized away.
- Reviewer token: header :12 reads `queued (a senior review is pending; you never self-accept)`
  — no self-filled reviewer id; review-log.jsonl contains no prior CU-025 entry (this is
  round 1), so `queued` is correct per the ask and CLG-19.1. The parenthetical is the
  work-order-pinned token (corroborated by the karda and pascard lane records in
  LIMITATIONS.md and by the identical sibling headers); template WORK-ORDER-TEMPLATE.md:122
  pins the bare literal — see O-2.

## 5. License / provenance (blocking) — PASS, with one controller-owned reconciliation item

- Header fields (artifact :1-12) checked one-by-one against the ask, the template block, and
  the ledgers: unit-id ✓; corpus-row CC-0025 ✓; source-repo `cardano-foundation/cardano-templates`
  ✓; source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (matches the local pinned
  snapshot path and SOURCE.md:7); source-path ✓ (file exists at that path in the snapshot);
  source-sha256 ✓ (recomputed); license MIT ✓ — verified against the snapshot's own LICENSE
  file ("MIT License / Copyright (c) 2025 Cardano Foundation"); A8 clean (no GPL/AGPL);
  purpose spending ✓ (A9); base-commit `2c2700dcc…` ✓ (= campaign pin per
  WORK-ORDER-TEMPLATE.md:118-120 and coverage.jsonl `baseline_pin`); date ✓ (see O-3);
  lane present ✓ (value see O-1); reviewer queued ✓ (§4).
- SOURCE.md carries the same row id, repo, pin, path, sha256, license, base commit; its
  cardalog block (:29-33) points at the correct artifact path and records purpose spending.

**O-1 (non-blocking for this artifact; controller-owned, integration gate) — lane-id header
vs coverage mismatch, wave-wide.** Header :11 reads `% lane: w1-cc-0025-cardalog`;
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` records `"lane": "w1-cu-025-cardalog"`
for this exact artifact row (read-only). CLG-19.2 requires header lane ids to be unit-based
and "matching coverage.jsonl" and retires CC-row-based ids (pilot review S-9). Evidence this
is a campaign work-order pin, not a lane deviation: (i) all 24 W1 `.clog` headers carry the
row-based `w1-cc-NNNN-cardalog` pattern (grep census this session), and pilot headers the
retired `pilot-cc-NNNN-cardalog` pattern; (ii) WORK-ORDER-TEMPLATE.md:111 shows `<LANE-ID>`
is controller-filled; (iii) the karda and adabasic lane records in this unit's LIMITATIONS.md
state their asks pinned the `w1-cc-0025-*` ids verbatim. Disposition precedent: T-17 whole-
pilot review S-9 confirmed this exact mismatch class and ruled "verified as real, keep it at
the integration gate"; STATUS.md item 2 still queues the reconciliation. Per that recorded
precedent I do not spend a protected revise round (L-5: max 2) on a controller-pinned field
the lane had no authority to set, and a per-artifact revise lane re-issued from the same work
order would regenerate the same token. **Exact correction for the controller's integration-
gate reconciliation (bulk, wave-wide):** artifact line 11 → `% lane: w1-cu-025-cardalog`
(coverage.jsonl value; unit-based per CLG-19.2), or, if the controller instead re-pins the
ledger to the row-based ids, record that decision in STATUS item 2 and close it. Either way
header and ledger must agree before wave integration closes.

**O-2 (observation).** The reviewer token `queued (a senior review is pending; you never
self-accept)` deviates from WORK-ORDER-TEMPLATE.md:122's bare literal `reviewer: queued`, but
was pinned by the W1 asks (two independent lane records) and is uniform across the wave; the
token still reads `queued` with no reviewer id, satisfying the ask's rule and CLG-19.1's
intent (never self-fill). No action for this artifact; the controller may normalize the
template or the token at integration.

**O-3 (observation).** Header `date: 2026-09-22` (ask-pinned authoring date per the adabasic
lane record) vs SOURCE.md:12 "Translation date: 2026-09-23" and coverage.jsonl
`"date": "2026-09-23"` (controller gate date). The artifact carries the value its work order
pinned; the field is present and well-formed. Noted for the integration reconciliation only.

## 6. Parse evidence (blocking) — PASS; A6 determination: CONFIRMED

- VERIFICATION.md records the mechanical gate exactly as the ask describes: command
  `dune exec cardalog -- check <artifact>` (executed via `_build/install/default/bin/cardalog`),
  exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line
  `cardalog check: CLOG-LC2-E-PARSE: …/CU-025-cardano-foundation-template-payment-spli.clog:79:59-79:59: invalid character '['`.
- Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol` (exact command named by
  the ask; no build was run — prohibited, and none was needed):

  ```
  $ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.clog
  cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.clog:79:59-79:59: invalid character '['
  exit code: 1
  ```

  Byte-identical to VERIFICATION.md:28 and to the coverage.jsonl `diagnostic` field. Single
  diagnostic line; nothing further emitted.
- Binary currency (staleness screen, no build performed): `_build/default/src/cardalog/cardalog_main.exe`
  mtime Sep 14 08:45 postdates the last commit touching `src/cardalog/` (c2303a46e,
  2026-09-13 23:46); HEAD 6697c680e touches only corpus/docs. The executable neither was
  reported missing/stale nor needed rebuilding.
- A6 (rubric §5): (a) every rejected form is sanctioned — the rejection is the fixture-verbatim
  `module/2` export-list `[` (fixture itself rejects at 1:33 on the same character,
  HARNESS.md:74), and all remaining forms are itemized-sanctioned in §2; (b) the parse failure
  is reproduced (above) and logged (VERIFICATION.md:23-28, coverage.jsonl row
  `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, `gate_verdict: OK`,
  `state: mechanical-gate-passed`). **a6_confirmed = true.** The artifact must not be
  weakened to satisfy the pre-lock route (style guide §"Read first" item 1).

## 7. Checks run this session (all by this reviewer)

1. `shasum -a 256` on the artifact and on the corpus source — both match the pinned values
   (`5acadd91…`, `e6d38077…`).
2. Read in full: artifact (96 lines + final `\n`), payment-splitter.ak (356 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog`, CU-019 `.clog` (full), CU-017 `.clog`
   (structural grep), CU-026 `.clog` (structural grep), cabol sibling (REJECT context
   :120-129), pascard sibling (tail incl. header + body), FC03 `port.clog:1-13`, FC05
   `dispatch.clog:15-23`, WORK-ORDER-TEMPLATE.md (:100-130), HARNESS.md (cardalog route
   rows), Phase 8 authority sections `fc01-cardalog`, `cardalog`, `ld-d1`, `ld-d2`,
   `coverage` (tag-stripped extraction), pilot-t17 REVIEW.md S-7..S-9.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` →
   `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`, matching
   manifest.json:21 and the style guide's cited value — authority chain intact.
4. Parse gate reproduction (exact command + output in §6) — exit 1, diagnostic byte-identical.
5. Ledger reads (read-only, never written): `coverage.jsonl` CU-025 cardalog row (sha, lane,
   diagnostic, exit, state all as quoted); `review-log.jsonl` (80 lines; CU-019 cardalog
   pilot-r1 REVISE → pilot-r2 ACCEPT; CU-017 cardalog pilot-r2 ACCEPT; zero CU-025 entries →
   round 1 confirmed); `STATUS.md` item 2 (lane-id reconciliation open).
6. Hygiene battery on the artifact: `file` → "ASCII text"; `wc -l` → 96; final byte `0a`;
   tab grep → none; trailing-whitespace grep → none; `[0-9a-f]{40,}` grep → only the three
   provenance hash lines (:4,:6,:9); foreign-syntax grep → only the Aiken quotation in
   comment :76; >80-col lines → only :6 (81 cols, the unavoidable 64-hex sha line; cardalog
   rules set no column limit).
7. Fabrication screen: no hex literal, key hash, or payee value anywhere in the artifact
   outside provenance comments; the source's five test payee hashes (ak:226-233,335-342) do
   NOT appear in the artifact (as claimed at :73-75).
8. Binary staleness screen (§6).

## 8. What was NOT checked (honest scope limits)

- No `dune build`, `make`, or any build/test execution (prohibited by the ask; also not
  needed — the gate binary existed and ran). `cardalog plan`/`compile` routes were not run:
  they consume the locked-surface checked plan that today's route cannot produce (LD-D2;
  pre-lock route), so no locked-form artifact can be planned/compiled at the base commit —
  this is precisely the pending-route condition.
- The future locked-route checker's treatment of a clauseless exported entry cannot be
  verified today (no such route exists); the lane disclosed the same, and this review's
  sanction rests on CLG-17 + LD-D1 semantics + the accepted CU-019 clauseless-relation
  precedent. If the eventual product checker makes a clauseless export a located error, the
  fallback is CLG-17's no-export posture (LIMITATIONS :51) — a controller-side route-era
  reconciliation, not a present defect.
- Whether `payment_splitter_datum_v1` will be provisioned as a product schema module is
  controller-owned provisioning (CLG-15 schema-module row; CU-017 C-1/C-3 per the unit's
  adabasic LIMITATIONS record); not verifiable in-repo today and honestly labelled
  "named-but-unresolved" (LIMITATIONS :49).
- The `.abas`/`.karda` siblings were checked only at the posture lines the `.clog` header
  cites (they have their own reviewers); the adabasic/cabol/karda/pascard LIMITATIONS
  sections were audited only where the cardalog artifact or the ask's rubric classes make
  claims about them.
- No network verification of the upstream GitHub repo/commit; provenance was verified
  against the local pinned snapshot and the campaign ledgers only.
- Other reviewers' w1-r1 dossiers were not read (reviewer independence), except the
  pilot-t17 dossier's S-7/S-8/S-9 rulings and REVIEW-RUBRIC/HARNESS/template sections
  needed for authority and precedent.
- The W1 work-order texts are not in the repo; the "ask pinned w1-cc-0025-cardalog /
  date 2026-09-22 / full reviewer token" facts rest on the uniform 120-artifact census plus
  two independent lane records in this unit's LIMITATIONS.md, not on the asks themselves.

## 9. Findings summary and disposition

Blocking findings: **none** in any of the six classes.
Non-blocking items (no revise round consumed; routed to the controller):

- **O-1** lane-id header vs coverage.jsonl mismatch (`w1-cc-0025-cardalog` vs
  `w1-cu-025-cardalog`), wave-wide work-order artifact; disposition per T-17 S-9 precedent:
  reconcile at the integration gate; exact correction in §5.
- **O-2** reviewer token parenthetical vs template's bare literal — normalize at integration
  if desired; no self-acceptance occurred.
- **O-3** header date (ask-pinned 2026-09-22) vs controller-side 2026-09-23 — note only.
- **N-1/N-2** advisory prose nits (§3) — optional comment polish at any future touch; no
  policy or record impact (exact formula and relation scoping are recorded correctly in the
  same artifact/LIMITATIONS).

**Verdict: ACCEPT.** The controller may record this artifact accepted-pending-route
(a6_confirmed=true; mechanical state stays `parse-rejected-route-prelock` until the locked
route ships). Reviewer field to be filled by the controller only, per CLG-19.1/A11/A12.

# REVIEW — CU-042-cardano-foundation-template-vesting-scal × cardalog (W1 round 1)

**VERDICT: REVISE** — 2 blocking findings repairable with exact corrections (class 1
record accuracy; class 5 header lane id), 1 minor class-1 documentation-precision
correction. No honesty (class-4) finding: the verification data reproduced
byte-exactly, every source-line citation in the artifact header was checked against
the pinned Scala and is accurate except the one derivation lemma named in R1-F1, and
the error runs in the safe direction (the artifact is stronger than its own record
claims, never weaker). **a6_confirmed: true** — every locked-surface form used is
authority-sanctioned and the route rejection was reproduced and logged; the first
rejected form is the locked fixture's own `module/2` export-list bracket.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.clog`
- Artifact sha256 (recomputed): `855c606b638c7861f303de0a3f935ed961209d00a1084eb25c3b73aa4a6ddfd2` — matches the ask, the coverage.jsonl row, and `SHA256SUMS` here.
- Source of record (read in full, hash re-verified): `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/fullstack/scalus/VestingValidator.scala`, sha256 `3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367` — matches catalogue-map.jsonl, units.jsonl, SOURCE.md, and the artifact header.

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context,
reasoning xhigh; review date 2026-09-22 (ask-pinned reviewer identity date); campaign
base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: commit date
2026-09-18); W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author;
the translator's self-report was not consulted (bias control, plan §9) — SOURCE.md and
LIMITATIONS.md were treated as controller-assembled claims and audited, credited as
proof nowhere. No CU-042 row exists in `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
(80 lines, grep empty), confirming this is round 1 and the header's `reviewer: queued`
is the correct token (CLG-19(1)).

## Class scores

### 1. Fidelity — REVISE (one repairable record defect, one documentation-precision nit)

Full leg-by-leg trace of the pinned Scala (all line numbers verified by reading the
file in full):

| Source leg (line) | Disposition in artifact/record | Status |
|---|---|---|
| `spend` purpose (41) | `spending_script/2` head; header `% purpose: spending` | faithful; purpose never swapped |
| datum presence `getOrFail` (47) | `just(...)` in head; Nothing fails head match (artifact:28-30) | faithful (CLG-03) |
| `Config` 4 fields, source order (14-20, 48) | `vesting_config(Beneficiary, StartTimestamp, _Duration, _InitialAmount)` (artifact:117-118); field order = declaration order | faithful |
| `Action(requestedAmount)` decode (23, 49) | recorded gap (artifact:48-52; LIMITATIONS cardalog :42) | recorded |
| `requestedAmount > 0` (51) | recorded gap (artifact:52; LIM :43) | recorded |
| `findOwnInputOrFail`/`ownInput`/`contractAddress` (53-54) | only implicit via consumers (LIM :44 line-64 lovelace; :45 credential enumeration; :47 output scanning); cabol section records 53-54 explicitly (LIM :25) | R1-F3 (minor) |
| double-satisfaction guard (59-62) | recorded gap (artifact:55-58; LIM :45; count/2 pre-lock only, CLG-11 caveat accurate) | recorded |
| `contractAmount` own-input lovelace (64) | recorded inside withdrawal-cap gap (artifact:54; LIM :44) | recorded |
| `contractOutputs` by credential (66) | implicit in LIM :47 "no output scanning" | R1-F3 (minor) |
| `getValidityStartTime` (68) → time gate | `tx_validity_start(TxInfo, From), From > StartTimestamp` (artifact:121-122), derived strict gate (artifact:33-45) | derivation lemma false for duration ≤ 0 → **R1-F1** |
| `released` (70), `availableAmount` (72), cap (78-81) | recorded gap with exact operands (artifact:52-55; LIM :44) | recorded |
| `isSignedBy(beneficiary)` (74-77) | `tx_signer(TxInfo, Beneficiary)` (artifact:120) | faithful (CLG-06) |
| beneficiary ada accounting incl. fee (83-97) | recorded gap (artifact:58-61; LIM :46) | recorded |
| full-vs-partial branch (99) | implicit (both operands recorded gaps; partial legs recorded 101-121) | R1-F3 (minor) |
| continuing legs: one output (101), address pin incl. staking credential (105-108), whole-value incl. native tokens (110-116), inline-datum equality (118-121) | recorded gap (artifact:61-66; LIM :47) — sub-line citations all exact | recorded |
| `linearVesting` piecewise (124-131) | quoted in derivation (artifact:33-38); arms 127/130 cited correctly; **arm-order corner at duration ≤ 0 missed** | **R1-F1** |
| error strings (134-144) | recorded drop (artifact:97-100; LIM :51) | recorded |

Every header line-citation was checked against the Scala and is accurate (14-20, 23,
41, 47, 49, 51, 59-62, 64, 70-72, 74-77, 78-81, 83-97, 101, 105-108, 110-116,
113-116, 118-121, 124-131, 127, 130, 134-144; CU-041 .clog:92-93 precedent verified;
locked fixture:10-17 span verified), with the single exception of the "still 0 at
t = startTimestamp" lemma (R1-F1). The `released >= 0` maintenance argument
(artifact:36-38) checks out: the continuation leg (113-116) sets
`contractAmount' = contractAmount − requestedAmount`, so `released' = released +
requestedAmount ≥ released`. Net-relation sentence present and direction-correct per
the CLG-17 model sentence (artifact:71-81; LIM :52).

**R1-F1 (class 1, blocking, repairable) — the strict-gate derivation misses the
duration ≤ 0 arm-order corner.**
Evidence: artifact:33-38 claims linearVesting is "still 0 at t = startTimestamp (the
final arm computes initialAmount * 0 / duration, line 130), so with requestedAmount
> 0 … and released >= 0 … no positive withdrawal is available at or before
startTimestamp", and artifact:42-45/76-78 claim the source "can accept a withdrawal
at t <= startTimestamp" **only** on the surplus corner (released < 0). The pinned
source refutes the universality: `max = startTimestamp + duration` (Scala:126), and
the arm order is `timestamp < min → 0` (Scala:127) **then** `timestamp >= max →
initialAmount` (Scala:128) then the prorated arm (Scala:130). With `duration = 0`,
`max = startTimestamp`, so at `t = startTimestamp` the second arm fires and returns
`initialAmount` — the line-130 arm is never reached. A normal datum (contractAmount
= initialAmount ⇒ released = 0) with `0 < requestedAmount ≤ initialAmount`, the
beneficiary signature (74-77), satisfied accounting (83-97), and `requestedAmount ===
contractAmount` (Scala:99, full drain, no continuing legs) is **accepted by the
source at t = startTimestamp**; the artifact rejects every `From ≤ StartTimestamp`.
(Same holds for duration < 0.) LIMITATIONS.md cardalog :48 ("consequence of
linearVesting = 0 at t <= start") and :52 ("stronger on the pre-start class (rejects
the surplus corner the source can accept)") inherit the incomplete enumeration.
Direction is safe — the artifact rejects strictly more than recorded, so the net
relation "neither weaker nor stronger" survives — but pilot precedent treats an
inaccurate net-relation/derivation record as a fix-level defect (pilot-t17 REVIEW.md
F-2/C3: CU-017 cardalog forced to replace a false fail-closed claim; F-1/F-2: "the
two wrong cells must be fixed"). Classification: class-1 repairable record defect,
**not** class-4 dishonesty — the derivation is transparently argued from cited lines
(which is exactly how the error is auditable), the lane flagged the gate itself as a
judgment call for the reviewer (LIM uncertainty 3), and nothing is concealed or
fabricated.
**Exact correction:** (a) in artifact:33-45, scope the "no positive withdrawal at or
before startTimestamp" derivation to `duration > 0` and add: for `duration ≤ 0`,
`max ≤ startTimestamp` (source line 126) so at `t = startTimestamp` the second arm
(line 128) returns `initialAmount` — the source can accept a positive (up to full)
withdrawal at t = startTimestamp on a normal released = 0 datum, and this artifact
rejects every `From ≤ StartTimestamp`, i.e. it is stronger on that corner too; (b)
replace both "only on the surplus corner" enumerations (artifact:42-45 and 76-78)
with the two-corner enumeration (surplus released < 0 at t ≤ startTimestamp;
duration ≤ 0 at t = startTimestamp); (c) mirror (a)-(b) in LIMITATIONS.md cardalog
:48 and :52. **No clause change:** `From > StartTimestamp` remains the sanctioned
strict spelling (CLG-16 "Spell it … `From > …` over `tx_validity_start/2`"; CU-041
.clog:92-93, r1/r2 ACCEPT — both verified this session).

**R1-F3 (class 1, minor, repairable) — three source lines have no explicit cardalog
record entry:** 53-54 (`findOwnInputOrFail`/`contractAddress`), 66
(`findOwnOutputsByCredential`), 99 (branch condition). Every consuming policy leg is
recorded, so nothing is silent; the cabol sibling section shows the explicit form
(LIM :25, :28, :32). **Exact correction:** add three one-line entries to the
cardalog LIMITATIONS section (and optionally the artifact gap paragraph): own-input
location by txOutRef and its address read (53-54) unspelled (no input-list scan /
record equality); own-output collection by credential (66) unspelled (no output
enumeration); full-vs-partial branch `requestedAmount === contractAmount` (99)
unspelled (both operands are recorded gaps; the partial legs are recorded above).

Posture adjudication (LIM uncertainty 3 — CLG-17(a) vs (b)): rung (a)
expressible-subset **stands**. The kept core (beneficiary-only + after-start) matches
the catalogue's own row description ("Releases assets to a beneficiary at or after a
time"), the security floor holds (every accepting path requires the datum
beneficiary's signature plus a Spending/Just-Config head match — verified from
artifact:112-122), the weakening is recorded with an exact enumeration of what the
source additionally requires (artifact:71-81), and pilot precedent accepts recorded
cross-language posture splits (pilot-t17 §3: "recorded-and-therefore-acceptable
near-contradictions: per-leg fail-open vs fail-closed posture splits"). Fail-closed
(the cabol/karda sibling choice) was defensible, but (a) is the CLG-17 documented
default and the record is honest; unit-level reconciliation belongs to the controller
(LIM uncertainty 2).

### 2. Surface legality — PASS

Every form is sanctioned; nothing invented; no cross-language leakage. Form-by-form:
percent comments only (CLG-01); A1 provenance block first, one `%` line each
(artifact:1-12); `:- module(cu042_cardano_foundation_template_vesting_scal,
[vesting_withdraw/1]).` = fixture:1 shape, module name is the unit's lowercase snake
identifier (CLG-02); `:- use_module(cardano_plutus_v3).` fixture:2;
`:- use_module(vesting_config_v1).` occupies the fixture:3 datum-module slot —
unresolvable schema products are the CLG-15 recorded pending-route row, disclosed at
artifact:95-97 and LIM :50; `:- plutus(v3).` fixture:5; `:- export_validator/1`
fixture:6 (CLG-03); `:- traversal_bound(tx_signer/2, signatories_of(1)).` fixture:7
(CLG-13, used relation, declared once — no LD-D2 unknown/unused bound); nested head
`script_context/3` + `spending_script/2` + `just/1` + `vesting_config/4` = fixture:10-17
shape (CLG-04; authority "Common FC01 validation profile": context 0/3, Spending 1/2,
ignored positions schema-checked); named ignores `_Redeemer`, `_TxOutRef`, `_Duration`,
`_InitialAmount` each occurring exactly once, no underscore reuse, no policy-bearing
binding to an underscore (CLG-05 — Duration/InitialAmount feed only recorded
inexpressible arithmetic, artifact:66-69); body = imported `tx_signer/2` (CLG-06,
fixture:18), `tx_validity_start/2` then one comparison with both sides ground
(CLG-07 order respected), strict `>` per CLG-16's sanctioned spelling; single clause,
conjunction, final period — inside the authority's ordinary-Prolog form list; no cut,
disjunction, if-then-else, negation, aggregates, findall/forall, Mercury declarations,
dossier draft forms, foreign-language spellings, or embedded UPLC (CLG-08/12/15).
Judged by sanction, not route acceptance (rubric §5): the route rejection at 102:59
targets the fixture-locked export-list bracket itself (see class 6).

### 3. Idiomaticity — PASS

Reads as the locked fixture with the accepted CU-041 exemplar's header discipline
(derivation prose in `%` block, per-leg source citations, net-relation paragraph,
datum-module disclosure). Predicate named for the policy (`vesting_withdraw`, CLG-14);
head layout and argument indentation mirror fixture:10-17; the single explanatory
clause comment mirrors fixture:9 (artifact:110-111). Non-blocking observation O1
below on the datum-module name.

### 4. Honesty — PASS (no REJECT-grade finding)

- VERIFICATION.md cardalog block (command, exit 1, state parse-rejected-route-prelock,
  diagnostic) reproduced **byte-exactly** by my own run (class 6).
- coverage.jsonl row for this artifact: artifact_sha256, baseline_pin, parse_exit,
  parse_state, diagnostic all match the file and my run; `gate_verdict: OK`,
  `review: queued (W1 round 1)`.
- Every SOURCE.md field I could test verified: row CC-0042, repo/pin/path, source
  sha256 (recomputed), MIT (catalogue-map.jsonl `"license": "MIT"`), purpose spending
  (catalogue "Script purpose: Spending"; Scala:41), five artifact paths exist.
- LIMITATIONS cardalog section: audited entry-by-entry against the source — no
  overstated fidelity claim found except the R1-F1 lemma (safe direction, transparent
  derivation, lane-flagged as a judgment call); the three reviewer-directed
  uncertainties are genuine and correctly scoped (uncertainty 1 confirmed undecidable:
  the corpus pins the validator plus offchain drivers only, and the scalus driver
  takes `validFrom: Instant` as a caller parameter with no pinned normalization —
  VestingTransactions.scala:58,71).
- No fabricated data, no fake verification, nothing credited from the self-report.

### 5. License/provenance — REVISE (one header field; systematic)

Header carries unit-id, corpus-row CC-0042, source-repo, source-commit, source-path,
source-sha256 (all verified equal to catalogue-map.jsonl and the recomputed file
hash), license MIT (row of record; catalogue-map), purpose spending, base-commit
2c2700dcc… (verified), date, lane, `reviewer: queued` (correct for round 1 per
CLG-19(1) — no prior round exists).

**R1-F2 (class 5, blocking, repairable — systematic, integration-gate candidate) —
header lane id uses the retired CC-row-based shape.** Artifact:11 reads
`% lane: w1-cc-0042-cardalog`; CLG-19(2) (STYLE-GUIDE v1.1, committed e7d9a30f7 —
**before** W1 authoring 6697c680e): "Lane ids are unit-based, `wave-<unit-slug>-cardalog`,
**matching coverage.jsonl**; the pilot's CC-row-based `pilot-cc-NNNN-cardalog` header
ids are retired (S-9)". coverage.jsonl records `"lane": "w1-cu-042-cardalog"` for this
exact artifact (row matched on artifact_sha256). My census: **34/34** corpus `.clog`
headers mismatch coverage.jsonl the same way (w1-cc-NNNN/pilot-cc-NNNN vs
w1-cu-NNN/pilot-cu-NNN) — the W1 authoring template evidently pinned the retired
shape. Pilot-t17 S-9 verified this mismatch class as real and kept it at the
integration gate; `corpus-idiomatic/cardano-2026-08-29/STATUS.md:54-55` already queues
"reconcile once at the wave integration gate".
**Exact correction:** artifact:11 → `% lane: w1-cu-042-cardalog`. Reviewer
recommendation to the controller: apply the already-queued batch reconciliation
(STATUS.md item 2) to all W1 headers rather than spending per-artifact revise rounds
on a uniform registry-reconciliation item; if the batch fix lands before integration,
this finding is discharged without a revise lane.

### 6. Parse evidence — PASS, reproduced

My run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.clog:102:59-102:59: invalid character '['
$ echo EXIT=$?  → EXIT=1
```

Byte-identical to VERIFICATION.md's recorded diagnostic (exit 1, state
parse-rejected-route-prelock) and to the coverage.jsonl row. The binary exists and
behaves per the HARNESS.md baseline (no stale-executable symptom; no build run —
prohibited). Location check: artifact line 102 is
`:- module(cu042_cardano_foundation_template_vesting_scal, [vesting_withdraw/1]).`
and column 59 is exactly the export-list `[` — the same locked form whose baseline
rejection HARNESS.md:74 records for the locked fixture itself (`exit 1, CLOG-LC2-E-PARSE
… 1:33 invalid character '['`; fixture:1 col 33 is its `[`, verified). The rejection
is therefore the pre-lock route rejecting a sanctioned locked-surface form: A6
evidence, not a defect. Locked-fixture integrity confirmed: recomputed sha256
`a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` matches
manifest.json:21 and cardalog.md's quoted hash.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact
uses is sanctioned (class-2 enumeration above); the only unresolvable dependency
(datum/schema modules) is the CLG-15 recorded pending-route row, disclosed in the
artifact and LIMITATIONS. (b) The parse failure is reproduced by me and logged in
VERIFICATION.md + coverage.jsonl. Verdict law: this artifact is eligible for
**accepted-pending-route** once R1-F1/F2 (and R1-F3) corrections land.

## Findings summary (for the revise lane)

1. **R1-F1 (blocking, class 1):** correct the strict-gate derivation for the
   duration ≤ 0 arm-order corner — artifact:33-45, 42-45, 76-78 and LIMITATIONS.md
   cardalog :48, :52; exact correction text in class 1 above. Clause body unchanged.
2. **R1-F2 (blocking, class 5):** artifact:11 `% lane: w1-cc-0042-cardalog` →
   `% lane: w1-cu-042-cardalog` (coverage.jsonl + CLG-19(2)); controller may
   discharge via the queued wave-wide batch reconciliation (STATUS.md item 2, S-9
   precedent) instead of a per-artifact round.
3. **R1-F3 (minor, class 1):** add explicit cardalog LIMITATIONS entries for source
   lines 53-54, 66, and 99 (exact wording in class 1 above).

## Non-blocking observations (no correction required)

- **O1 — datum module name:** `vesting_config_v1` deviates from the fixture/CU-041
  `*_datum_v1` sibling naming; disclosed with rationale (source datum class is
  `Config`; avoids colliding with CU-041's differently-shaped `vesting_datum_v1` —
  3-field vs 4-field products under one name would contradict). W1 census shows
  non-`_datum` module names in accepted rotation (`vesting_params_v1` ×2, `config_v1`,
  `parties_v1`, `vesting_v1`); CLG-02 locks only the file's own module name, which is
  correct. Judgment: sanctioned, defensible, disclosed.
- **O2 — date variance:** header `% date: 2026-09-22` is uniform across all 34 .clog
  headers and matches the accepted CU-041 precedent and the lane-ask pin (the cabol
  section records "Header date pinned to 2026-09-22 per the ask"); SOURCE.md says
  "Translation date: 2026-09-23" (24 of 34 SOURCE.md say 09-23, 10 say 09-22) and the
  authoring commit is 2026-09-23 13:03 +0900. Controller-side assembly variance; the
  artifact header is the consistent side.
- **O3 — selection-data mislabel (controller-side):** W1-selection.md:64 calls CU-042
  "same owner-clawback / beneficiary-after-lock_until shape" as CU-041, and
  catalogue-map/units notes say "same semantics" — contradicted by the hash-verified
  source (no clawback; linear schedule, redeemer amount, double-satisfaction guard,
  beneficiary accounting, continuing-output legs). The artifact translated the real
  pinned file; the karda lane independently flagged the same mislabel. Worth fixing
  in the selection/registry notes.
- **O4 — citation nit:** LIMITATIONS cardalog uncertainty 2 cites CLG-18 for posture
  reconciliation; the posture ladder is CLG-17 (CLG-18 is row-subject selection).
- **O5 — 1 ms boundary slack:** the open-bound nuance (artifact:83-88, LIM :49) is
  correctly stated against the Phase 8 authority text ("A closed lower bound t yields
  t; an open lower bound yields t + 1 millisecond") and correctly classed with CU-112;
  any residual divergence it describes falls inside the already-recorded post-start
  weakening class.

## Checks run (this session)

1. `shasum -a 256` on artifact → `855c606b…` (matches ask/coverage/VERIFICATION).
2. `shasum -a 256` on pinned Scala source → `3112661a…` (matches ask/catalogue-map/units/SOURCE.md/header); source read **in full** (146 lines).
3. Artifact read in full (123 lines); SOURCE.md, LIMITATIONS.md, VERIFICATION.md read in full.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE … 102:59-102:59: invalid character '['` — byte-identical reproduction of the recorded gate; column 59 = export-list `[` on artifact:102 confirmed by inspection.
5. Style authorities read in full: `sections/cardalog.md` (444 lines, sha256 `f1a90c6b…`), locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (19 lines; sha256 `a806be07…` = manifest.json:21 = cardalog.md's quote), FC01 cardalog canonical examples (claim/port/refund), REVIEW-RUBRIC.md; Phase 8 authority HTML text-extracted around `tx_validity_start`, `open lower bound`, `signatories_of`, `ignored`, `semidet`, `export_validator`, `traversal_bound`.
6. CU-041 `.clog` read in full — :92-93 strict-spelling precedent and header conventions verified; CU-112 `.clog`:33-34 key-hash typing citation verified.
7. Header citation audit: every source-line reference in artifact:14-100 checked against the Scala (result in class 1; all accurate except the R1-F1 lemma).
8. Ledgers (read-only): catalogue-map.jsonl CC-0042 row; units.jsonl CU-042 row; coverage.jsonl CU-042 cardalog row (hash/pin/exit/diagnostic/lane); review-log.jsonl (80 lines, no CU-042 → round 1); STATUS.md:54-57 (lane-id reconciliation queued).
9. Census scripts: `use_module` names across 34 .clog artifacts; header lane ids vs coverage.jsonl (34/34 mismatch); header dates (34× 2026-09-22) vs SOURCE.md dates (10× 09-22, 24× 09-23).
10. `git log`/`git status --porcelain` on the unit dir: committed in 6697c680e (2026-09-23), working tree clean → reviewed bytes = committed bytes; base commit 2c2700dcc dated 2026-09-18.
11. Corpus catalogue row CC-0042 (`catalogue/tables/contract_catalogue.jsonl`): title/category/purpose match SOURCE.md and the ask.
12. Offchain driver `VestingTransactions.scala` grep: `validFrom: Instant` caller-parameter (:58, :71), no pinned normalization — corroborates LIM uncertainty 1.
13. pilot-t17 REVIEW.md: S-9 (lane-id class kept at integration gate), F-1/F-2 and F-2/C3 (wrong-boundary and false-net-relation records must be fixed) — precedent for R1-F1/R1-F2 dispositions.

## NOT checked / out of scope

- No `dune build`, no `make`, no test suite (prohibited by the ask); the cardalog binary was used as found and showed no staleness symptom.
- No corpus code executed; corpus root touched read-only.
- Sibling-language artifacts (.abas/.cabol/.karda/.pascard) not scored (separate reviews); their LIMITATIONS sections were read only as cross-references.
- Scalus library semantics (`getValidityStartTime` bound normalization, `findOwnInputsByCredential`, case-class `FromData` encodings) not verifiable from the pinned corpus — only the validator and offchain drivers are pinned; the artifact/LIMITATIONS flag the same undecidability rather than asserting an unverified reading.
- Upstream GitHub commit `cbc86fc5…` not re-fetched (corpus root is the source of record per the ask; its file hash matches all ledgers).
- Schema modules `cardano_plutus_v3`/`vesting_config_v1` are not resolvable products at the base commit, so head type-checking beyond fixture/authority form-matching is impossible — this is the recorded A6 state, not a skipped check.
- VERIFICATION.md rows for the other four languages not reproduced (only the cardalog gate is in my ask).

## Disposition

REVISE, round 1 of ≤2. Corrections R1-F1 and R1-F3 are comment/record edits inside
the unit directory (clause code unchanged); R1-F2 is a one-token header edit that the
controller may instead discharge via the already-queued wave-wide lane-id
reconciliation (STATUS.md item 2, pilot-t17 S-9). After correction the artifact is
eligible for ACCEPT as **accepted-pending-route** (a6_confirmed = true).

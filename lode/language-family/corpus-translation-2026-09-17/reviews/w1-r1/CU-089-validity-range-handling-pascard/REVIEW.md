# REVIEW — CU-089-validity-range-handling × pascard (W1 round 1)

**VERDICT: ACCEPT** (a6_confirmed: true — every form authority-sanctioned; the
route itself accepts the artifact, so this records as plain `accepted`, not
`accepted-pending-route`). Five non-blocking findings (F-1…F-5) are referred to
the controller's integration-gate reconciliation; none is an artifact defect
requiring a revise round.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh; review date 2026-09-22 (per review ask; host date at
  execution was 2026-09-23).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Round: W1 review round 1 (campaign plan T-14/T-21). Reviewer ≠ author; the
  translator's self-report was not in the repo, was not requested, and was not
  reconstructed. SOURCE.md/LIMITATIONS.md were treated as controller-assembled
  claims: every testable claim was independently verified; none was credited
  as proof.

## Artifact and digests (all recomputed by the reviewer)

| File | sha256 | Status |
|---|---|---|
| `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.pascard` | `ec5ef3543a1bdba2d62a4fab5eb49007d402ad4edd7e2469363601b550408aa5` | matches ask + coverage.jsonl `artifact_sha256` |
| corpus source `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/validity-range-normalization.ak` | `6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9` | matches ask, artifact header :48, SOURCE.md :9, units.jsonl `source_sha256` |
| `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | matches campaign.lock.json `phase8_authority_digest` |
| locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` | matches campaign.lock.json `locked_fixture_digests` |

Command: `shasum -a 256 <artifact> <corpus source>` — both outputs equal the
expected values above.

## Class 1 — Fidelity (blocking): PASS

Source read IN FULL (77 lines). Every policy-bearing element is either carried
or recorded as a gap; nothing is silently simplified; no purpose swap is
possible (source declares none); nothing fabricated.

- **Datatype carried exactly.** Source `NormalizedTimeRange` (`validity-range-normalization.ak:16-22`)
  declares five variants in order ClosedRange, FromNegInf, ToPosInf, Always,
  InvalidRange. Artifact :58 `type NormalizedTimeRange = (ClosedRange,
  FromNegInf, ToPosInf, Always, InvalidRange);` — same five, same order, so the
  header's tag-mirror claim (artifact :5-8: constructor order is wire position
  on this surface, mirroring Aiken tags 0-4) is accurate against both the
  source declaration order and PAS-18's order-is-wire-position convention. No
  constructor dropped or reordered (PAS-18 satisfied).
- **Payload fields not carried — recorded.** Source payloads `lower/upper: Int`
  (:17-19) are undeclarable in a bare enum: PAS-15(3) (constructor payloads are
  a locked-surface gap). Recorded at LIMITATIONS pascard :69 and artifact
  header :18-21.
- **Classifier not carried — recorded, and I verified the vocabulary claim
  myself.** `normalize_time_range` (:25-60) destructures `bound_type` /
  `is_inclusive` on both bounds (:28-39) and dispatches on
  (NegativeInfinity/Finite/PositiveInfinity) pairs (:40-59). My grep over the
  full register set (`examples/family/contracts/FC0*/pascard/*.pascard` +
  `test/family/locked_fc01/family_vesting_claim.pascard`) shows the only
  validity-interval vocabulary is `StartsAtOrAfter` (fixture :18; FC01
  claim/port :9; FC05 claim :5, vault :18) and `StartsAfter` (FC06 :23), all
  against an explicit datum/literal time; there is no bound-type, inclusivity,
  or upper-bound read anywhere. This confirms LIMITATIONS :70 and artifact
  header :22-27 verbatim.
- **Branching gap recorded:** when-arm selection and the `if lower >= upper`
  re-check need `if/else` — PAS-15(5), LIMITATIONS :71. Correct citation.
- **Arithmetic gap recorded:** `resolve_lower`/`resolve_upper` ±1 (:62-76) and
  comparing two derived bounds need arithmetic — PAS-15(11), LIMITATIONS :72,
  whose qualifier "(only >= evidenced, never on two context-derived bounds)"
  is exact: the register's sole `>=` is `CountUnique(...) >= 2` (FC03 :6),
  against a literal.
- **Function-form gap recorded:** private helpers and value
  construction/return — PAS-15(7), LIMITATIONS :73. Correct.
- **Imports recorded as plumbing:** `use aiken/interval` / `use
  cardano/transaction` (:11-12) untranslated — LIMITATIONS :77, header :31-32;
  the CU-084 precedent cited is real (CU-084 LIMITATIONS :58 records the same
  treatment for that source's use-imports; CU-084 is the same repo and pinned
  commit — verified in its header).
- **Phase-1-duplicated check recorded:** source :47-49 ("This check is
  performed by Cardano's first phase of validation…") → LIMITATIONS :76.
- **Purpose never swapped (A9):** the source contains no validator and no
  script purpose (full read: one `pub type` + three functions). Header :50
  records `purpose: none (library module — no validator or script purpose in
  source; no purpose clause written)`. PAS-20 subject-choice disclosure is
  present and accurate (header :15-18: rendered as one entry program, no
  library/module form per PAS-15(1), "no alternative on-chain policy leg
  exists to prefer or drop" — true against the source).
- **No fabrication:** the artifact body is `accept` alone; no datum, signer,
  deadline, amount, hash, or mint logic was added where the source has none —
  matching the header's own statement (:13-15).
- **Posture ruling (PAS-19: "review sets the posture"): PAS-19(c) confirmed.**
  The bare accept (artifact :60) is the documented fail-open rung: the source
  module defines no acceptance relation at all (it is total — the classifier
  returns a value for every range and aborts for none), PasCard has no reject
  statement (PAS-15(4)) and no not-exported posture, and any `require` guard
  would fabricate policy absent from the source. CU-084 (same repo/commit,
  pilot-accepted, the case codified inside PAS-19(c) itself) is a strictly
  stronger precedent: there a real spend validator's rejection became a bare
  accept; here there is no validator to weaken. The only check-like content in
  the source (`lower >= upper` → InvalidRange) is, per the source's own comment
  (:47-48), already performed by Cardano phase-1 validation, and is
  inexpressible regardless. The net acceptance relation is stated exactly as
  PAS-19 demands (LIMITATIONS :75; header :34-41): "neither stronger nor
  weaker against the module itself, strictly weaker against" a hypothetical
  consumer validator that would reject an InvalidRange classification. That
  sentence is logically correct. Recorded deviation, not a silence.

## Class 2 — Surface legality (blocking): PASS

Judged by sanction, not by route acceptance (per the review ask).

- **Shell = PAS-17 shell 1 exactly (clauseless route register):**
  `program ValidityRangeHandling;` :56 / `params Context` :57 / `type A = (…);`
  :58 / `begin … end.` :59-61. No era clause, no purpose clause, no hybrid —
  the pilot's systematic round-1 failure mode (shell hybridization, 8 of 9
  pascard REVISEs per PAS-17's preamble) is absent. Clause order exact.
- **Every form register-attested:** program shell = FC00
  (`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`,
  PAS-01); bare enum `type X = (…);` = FC05 vault :13 / FC06 port :14
  (PAS-04); `(** … *)` provenance header = PAS-02 with all plan §8-A1 fields;
  final bare `accept` with no semicolon = PAS-07 / FC00.
- **Route-parseability of shell-1 + enum is pilot-attested:** CU-017 pascard
  (clauseless shell with `type EscrowAction = (Cancel, Complete);`) has
  coverage.jsonl `parse_exit 0, parse_state parsed-clean, state accepted,
  review "ACCEPT (pilot round 2 …)"`.
- **Phase 8 authority:** digest verified against campaign.lock.json; its
  PasCard section sanctions a Pascal type section where "Record, variant,
  enum, subrange, and array declarations" live and "A declaration changes a
  type environment only. It does not select another parser or route" —
  consistent with an enum declaration that does not perturb routing.
- **No invented syntax, no cross-language leakage:** the code section contains
  only PasCard tokens; no Aiken (`when … is {`, `->`, `pub`, `use`), no other
  family-language forms; header comments are plain prose in the sanctioned
  `(** … *)` form.
- Exit 0 on today's route is the *expected* result for a route-register shell
  (style-guide parse-gate note: "Route-register artifacts (PAS-01 minimal
  shell + FC00–FC07 forms) are expected to parse"), so the clean parse is
  evidence of register-conformance here, not of old-register smuggling: every
  form above is independently sanctioned.

## Class 3 — Idiomaticity (quality): PASS

- **PAS-14 naming:** program name `ValidityRangeHandling` is the unit slug in
  PascalCase; type and constructor names PascalCase preserving the source's
  own names; keywords lowercase; no snake_case/kebab-case identifiers; no
  hash literals to malform. Matches the VERIFICATION first diagnostic
  (`name: ValidityRangeHandling`).
- **Layout:** enum between `params` and `begin` exactly as FC06 port
  (:6-15); two-space-indented body statement as FC00.
- **Ruling on the never-dispatched enum (LIMITATIONS uncertainty 2): keep
  it.** It is legal (shell 1's optional `type A = (…);` slot), and it carries
  the only declarable fragment of the module's public API — the five-class
  taxonomy in source order, which is also the tag-order mirror. Omission would
  reduce the artifact to an FC00 rename and erase the last traceable link to
  the source's declaration order. No rewrite requested.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md (pascard section :41-45) and LIMITATIONS.md
(pascard section :66-80) was audited against reality; all held (per-class
evidence above). Specifically:

- SOURCE.md's "Source has NO script purpose… no validator, datum, redeemer,
  signer, deadline, or amounts" — verified by full source read.
- SOURCE.md's "Closest precedent CU-084 (same repo/commit), which could pin
  spending from its source's own docs — this source pins nothing" — verified:
  CU-084 header shows the same repo + commit `dab059406035…`, purpose
  `spending` backed by its source's own "primarily meant to be used in your
  spending validator" quotation.
- SOURCE.md karda section's cross-citation "(CU-089...pascard:50)" — artifact
  line 50 is indeed the purpose line.
- LIMITATIONS' PAS-15 item numbers (1, 3, 5, 7, 11) all map correctly to the
  style-guide list; the register-vocabulary claims were re-derived by my own
  greps, not trusted.
- **VERIFICATION.md pascard entry matches my independent reproduction
  byte-for-byte** (exit 0; `name: ValidityRangeHandling` / `params: [Context]`
  / `body: [accept]`). No fake verification data.
- The five disclosed "Lane uncertainties" are genuine, correctly framed, and
  none masks a defect (rulings below). The date and lane-id irregularities
  were self-disclosed (uncertainties 4-5) rather than hidden — the opposite of
  a honesty failure.

No overstated fidelity claim, no missing limitation, no fabricated evidence →
no REJECT/REVISE trigger.

## Class 5 — License/provenance (blocking): PASS (2 non-blocking observations)

All A1 header fields present (artifact :43-54) and independently verified:

| Field | Value | Verified against |
|---|---|---|
| unit-id | CU-089-validity-range-handling | units.jsonl `unit_id` |
| corpus-row | CC-0089 | units.jsonl `contract_id` |
| source-repo | Anastasia-Labs/aiken-design-patterns | units.jsonl `source.repo` |
| source-commit | dab059406035ed30a9464211822b1e5520d21cfc | units.jsonl `source.commit` |
| source-path | lib/aiken-design-patterns/validity-range-normalization.ak | units.jsonl `source.path` |
| source-sha256 | 6d8e3379…c5a9 | my own `shasum -a 256` of the local corpus file |
| license | MIT | units.jsonl `license` (A8 clean: no GPL/AGPL) |
| purpose | none (library module …) | source read (no purpose exists) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | campaign.lock.json `campaign_base_commit` |
| date | 2026-09-22 | work-order-pinned; wave-consistent (see F-2) |
| lane | w1-cc-0089-pascard | present; scheme deviates (see F-1) |
| reviewer | queued | correct for round 1 — PAS-21(1) and the work-order template ("The lane always writes the literal `reviewer: queued`"); this artifact has had no earlier review round, so bare `queued` is the required value |

SOURCE.md carries the same provenance set (:3-12) plus category/wave
("Validity interval / W0-candidate" = units.jsonl `category`/`wave`; the W1
assignment matches W1-selection.md :65 row 10 with its "Non-W1 tag justified"
note, and :108 "CU-089 is a pure library module, not a spend validator").

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

- **My reproduction (the exact command the ask names, run from
  `/Users/angerman/Projects/zw3rk/cabol`):**

  ```
  $ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.pascard
  name: ValidityRangeHandling
  params: [Context]
  body: [accept]
  EXIT=0
  ```

  This matches VERIFICATION.md pascard (command via
  `_build/install/default/bin/pascard`, exit 0, mechanical state
  `parsed-clean`, diagnostic `name: ValidityRangeHandling | params: [Context] |
  body: [accept]`) and coverage.jsonl (`parse_exit 0`, `parsed-clean`,
  diagnostic `name: ValidityRangeHandling`, `gate_verdict OK`, `state
  mechanical-gate-passed`, `baseline_pin 2c2700dcc…`).
- **A5:** parse run + exit recorded at the baseline pin — satisfied (recorded
  by the W1 authoring gate; reproduced now).
- **A6 determination: `a6_confirmed = true`.** (a) Every form the artifact
  uses is authority-sanctioned (Class 2 evidence: PAS-01/PAS-02/PAS-04/PAS-07/
  PAS-17-shell-1, FC00/FC05/FC06 attestation, Phase 8 type-section sanction,
  CU-017 shell-1+enum precedent); (b) there is no parse failure to reproduce —
  the route accepts this route-register artifact, which is the expected
  outcome per the parse-gate note. Because the route accepts, the correct
  recorded state is plain **accepted** (the `accepted-pending-route` state
  applies only where the route rejects sanctioned locked forms).
- Instrument note: see F-4 (exe provenance) — non-blocking, wave-wide.

## Findings (all non-blocking; none consumes a revise round)

- **F-1 (class 5, integration-gate reconciliation). Lane-id scheme mismatch.**
  Artifact :53 `lane: w1-cc-0089-pascard` vs coverage.jsonl `"lane":
  "w1-cu-089-pascard"` for this exact artifact, vs PAS-21(2) ("Lane ids are
  unit-based… matching coverage.jsonl; the pilot's CC-row-based
  `pilot-cc-NNNN-pascard` header ids are retired (S-9)"). Evidence this is a
  wave-level work-order pin, not a lane choice: all 20 W1 pascard artifact
  headers I sampled carry `w1-cc-NNNN-pascard` (grep `lane: w1-` over
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-*/*.pascard`: CU-001, 021,
  022, 025, 026, 030, 031, 037, 038, 039, 040, 042, 061, 086, 089, 111, 117,
  144, 154, 164); the work-order template's header block has a
  controller-filled `<LANE-ID>` slot; the lane disclosed the deviation
  (LIMITATIONS uncertainty 5). Precedent: pilot-t17 REVIEW.md :424-427 (S-9)
  faced the identical header-vs-coverage scheme mismatch and ruled it an
  integration-gate reconciliation item, not a per-artifact REVISE (§9 there
  overturns no accepted verdict). **Exact correction for the wave-wide sweep:
  rewrite artifact :53 to `lane: w1-cu-089-pascard`** (coverage.jsonl's
  spelling); apply uniformly across W1 pascard.
- **F-2 (class 5, controller reconciliation). Date-field inconsistency
  between controller-owned records.** Artifact :52 `date: 2026-09-22`
  (work-order-pinned; wave-consistent — CU-021 and CU-086 pascard headers also
  `2026-09-22`; pilot CU-084 likewise) vs SOURCE.md :12 "Translation date:
  2026-09-23" and coverage.jsonl `date: 2026-09-23` (gate date). Disclosed by
  the lane (uncertainty 4). Both sides of the discrepancy are
  controller-supplied values; the artifact matches its wave. Reconcile in the
  unit docs at integration; no artifact change demanded.
- **F-3 (class 3/5, canonicalization). Library-row purpose token.** Artifact
  :50 `purpose: none (library module — no validator or script purpose in
  source; no purpose clause written)` is the first purpose-less spelling in
  pascard (CU-084's library-ish source still pinned `spending` from its own
  docs). Ruling: honest and accepted — inventing a purpose would violate A9.
  Sibling languages spell it differently (cabol `none (pure library; spending
  wrapper disclosed)`; karda `none (library module -- …)`; adabasic `none
  (pure library module; …)`). Recommend the controller pin one canonical
  library-row purpose token per unit (PAS-20 consistency clause) at
  integration.
- **F-4 (class 6, wave-wide instrument note). Parse-exe provenance vs the
  baseline pin.** `_build/default/src/pascard/pascard_main.exe` was built
  2026-09-14 08:44, before the base commit's date (2026-09-18 20:58).
  `src/pascard` itself is unchanged across that window (last commit touching
  it: `2a52e488c`, 2026-09-13 23:49, verified ancestor of
  `2c2700dcc`), but 8 commits between the exe build and the pin touch shared
  `src/` modules (`src/parser` ×4 files, `src/preprocessor`, `src/lsp`,
  `src/validation`, `src/uplc`, `src/cli_support.ml{,i}`, `src/cabol.ml`,
  `src/batch_compile.ml` — `git log --oneline 2a52e488c..2c2700dcc -- src/`).
  The exe is therefore not provably a base-pin build. Mitigations: the
  campaign's own recorded gates (VERIFICATION.md, coverage.jsonl) ran the
  identical binary (lane law L-4 forbids builds; my ask forbids them too), my
  reproduction matches the recorded evidence exactly, and the artifact's
  shell-1 forms parse under both the pin-era and current source states of
  `src/pascard`. Non-blocking for this artifact (the instrument is not the
  lane's or the artifact's property); flagged so the integration gate can
  re-run A5 on a pin-built binary if the controller wants that guarantee.
- **F-5 (unit-level note, controller reconciliation). Cross-language posture
  divergence within CU-089.** pascard bare-accept fail-open (ruled PAS-19(c)
  above) vs adabasic/cabol reject-all fail-closed vs cardalog lower-bound
  probe vs karda no-export posture — each recorded in its own LIMITATIONS
  section with a net-acceptance sentence. Per PAS-19 the posture is
  reviewer-set per language; the pascard posture is confirmed here. Whether
  the unit should tell one posture story across languages is the controller's
  reconciliation (the cardalog lane cites CLG-18 for its side); it is not a
  defect of this artifact, and pascard's fail-open is the only posture with a
  same-repo accepted precedent (CU-084) plus no reject statement on the
  surface (PAS-15(4)).

## Rulings on the lane's disclosed uncertainties (LIMITATIONS pascard :80)

1. Purpose token spelling → accepted as written; canonicalization recommended
   wave-wide (F-3).
2. Declared-but-never-dispatched enum → **keep** (Class 3 ruling; legal,
   load-bearing for tag order, better than an FC00 rename).
3. Parse expectation → confirmed: shell 1 parses clean; exit 0 reproduced.
4. Date 2026-09-22 vs host date → non-blocking (F-2).
5. Lane id taken from the work order → non-blocking (F-1), with the exact
   correction specified for the integration sweep.

## Checks run (this session)

1. `shasum -a 256` on the artifact and the local corpus source file → both
   match expected digests (table above).
2. Full read: artifact (61 lines), corpus source (77 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md,
   locked fixture `family_vesting_claim.pascard`, FC00/FC05-vault/FC06-port
   pascard examples, CU-084 pascard artifact.
3. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.pascard`
   → exit 0; output `name: ValidityRangeHandling / params: [Context] / body:
   [accept]` (verbatim in Class 6).
4. Register greps: `Validity|StartsA|>=` and `upper|Ends|Before|bound` across
   `examples/family/contracts/FC0*/pascard/*.pascard` + locked fixture → the
   vocabulary inventory cited in Class 1.
5. Ledger reads (read-only): units.jsonl + catalogue-map.jsonl CC-0089 rows;
   coverage.jsonl CU-089 pascard row, CU-017 pascard row, CU-089 adabasic/
   cabol rows; campaign.lock.json full dump; W1-selection.md :65, :100-110.
6. `shasum -a 256` on PHASE8-DESIGN-ACTIONS.html → matches campaign.lock
   `phase8_authority_digest`; text extraction of its PasCard/type-section/enum
   passages.
7. Sibling-convention survey: `grep -E "lane: w1-"` over all corpus pascard
   artifacts (20 hits, all `w1-cc-NNNN-pascard`); CU-021/CU-086 header
   date/lane/reviewer fields.
8. pilot-t17 REVIEW.md :410-431 (S-6…S-9 rulings) for the lane-id precedent.
9. Git provenance of the gate instrument: `git log -1 --format=%ci` for the
   base commit; `git merge-base --is-ancestor 2a52e488c 2c2700dcc`;
   `git log --since/-- src/pascard`; `git log --oneline 2a52e488c..2c2700dcc
   -- src/`; `git diff --stat` subdirectory summary; exe/symlink mtimes.
10. WORK-ORDER-TEMPLATE.md :95-125 (header slot spec: `<LANE-ID>`,
    `<YYYY-MM-DD>`, literal `reviewer: queued` law).

## Checks NOT run

- No `dune build`, no `make`, no rebuild of the parse executable (forbidden by
  the ask and by lane law L-4); the existing `_build/install/default/bin/pascard`
  was used, and it did not report itself missing or stale (F-4 records the
  provenance nuance found by git inspection instead).
- No corpus code executed (law) — the `.ak` source was read only.
- The filled W1 pascard work order is not in the repo, so the lane's "taken
  verbatim from the ask" claims for lane-id and date could not be verified
  against the ask itself; they are corroborated by wave-wide sibling
  uniformity and the template's controller-filled slots.
- Sibling-language artifacts (.abas/.cabol/.karda/.clog) were not reviewed
  (out of scope; their posture rulings belong to their own reviewers) beyond
  reading their LIMITATIONS/SOURCE/coverage entries where they bear on this
  artifact's claims or on unit-level reconciliation (F-5).
- No runtime/backend check of the enum's compiled ABI; the wire-position claim
  was judged against PAS-18's declared-order convention, not execution.
- review-log.jsonl and STATUS.md were not modified (law); no campaign ledger
  was written.

## Law compliance

Writes by this reviewer: only `REVIEW.md` and `SHA256SUMS` inside
`lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-089-validity-range-handling-pascard/`.
No branch switch; no git writes; no edits to src/, test/, Makefile, examples/,
ledgers, or any migration dossier; corpus root untouched (read-only); artifact
and unit files unmodified.

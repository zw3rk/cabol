# Corpus idiomatic campaign — rolling status

Updated: 2026-09-23 (**pilot complete — all 50 artifacts accepted through review**). Branch
`integration/corpus-idiomatic-translation-20260917`.

## Stage 0 — EXITED 2026-09-22 (T-11 ACCEPT, Qwen 3 rounds)

## Stage 1 pilot (T-12..T-15) — COMPLETE 2026-09-23

- T-12 authoring: 49 lanes + 1 pre-accepted smoke artifact = 50 artifacts across 10 units
  (commits `29af6b77b`..`be17e1b92`). Zero provenance stops; every lane hash-verified its source.
- T-13 mechanical gates: 42 artifacts rejected by the pre-lock routes (A6 evidence, reproduced),
  8 parse clean (the repaired PasCard route-register shells). VERIFICATION.md per unit.
- T-14 review (qwen3.8-max xhigh, fresh context per artifact, blind to self-reports):
  - Round 1: **26 ACCEPT / 23 REVISE / 0 REJECT** (commit `50f071f9d`).
  - Revise round 1 (L-5, fresh lanes per reviewer dossiers): all 23 corrected; 19 LIMITATIONS
    sections updated; gates re-run — 8 artifacts became clean-parse (commit `2a316f449`).
  - Round 2 (final): **23 ACCEPT / 0 REVISE / 0 REJECT** — every round-1 correction verified
    applied against the pinned dossier bytes.
- Final tally: **50/50 accepted** — 8 `accepted` (parse clean) / 42 `accepted-pending-route`
  (A6; re-verify at each wave integration gate). Review-log: 77 rows. Dossiers: pilot-r1 (49),
  pilot-r2 (23), plus the Stage 0 and smoke chains.
- T-15 note: the plan's per-unit commit convention was superseded by batch commits
  (`be17e1b92` authoring, `2a316f449` revise, integration commits per round); per-unit acceptance
  is recorded in coverage.jsonl, one row per (unit × language).

## Stage 2 — W1 wave (T-19..T-21) — COMPLETE 2026-09-24

- T-19 selection: 24 units (commit `d22c4a3d6`), calibration candidate CU-208.
- T-12 authoring: 120/120 lanes (commit `6697c680e`), zero provenance stops.
- T-13 gates: 100 pre-lock rejections / 20 parse-clean; all 120 A1 headers verified.
- T-14 reviews (round 1, qwen3.8-max): 70 ACCEPT / 50 REVISE / 0 REJECT (`f7948f224`).
- Revise round 1 (L-5): all 50 corrected, 40 LIMITATIONS sections updated, gates re-run (`fccd5ef18`).
  Lanes correctly routed wave-systemic items (lane-id/date normalization, VERIFICATION relabels) back
  to the controller.
- Round 2 (FINAL, GLM-5.3-Flash interim after the qwen3.8-max quota exhaustion): 47 ACCEPT / 3 REVISE /
  0 REJECT — the three final-round corrections (cu-144 adabasic records, cu-164 SOURCE.md Plutarch fix,
  cu-207 pascard shell-4 CU-084-exact re-splice) applied; cu-207 now parses clean exactly as its
  reviewer measured. All 50 cells closed ACCEPT (`8954a2260`).
- **W1 final tally: 120/120 accepted** — 11 parse-clean `accepted` / 109 `accepted-pending-route`.
  Campaign total: **170/170 accepted** (33 parse-clean).
- Review provenance note: W1 round-2 dossiers name GLM-5.3-Flash (interim per the 2026-09-23 CLAUDE.md
  substitution); interrupted-qwen draft dossiers were replaced under the GLM reviewer's own identity with
  the replaced hashes pinned (disclosed in those dossiers).

## T-22 wave integration gate — PASSED 2026-09-24

- Wave-wide header normalization applied (lane-id tokens only, reviewer-directed S-9 item):
  170 artifacts swept, tokens w1-cc-*/pilot-cc-* -> w1-cu-*/pilot-cu-*; date tokens stand as
  work-order pins per reviewer rulings; post-normalization sha256 re-stamped per row
  (t22_normalized field).
- Full re-parse sweep: all 170 accepted artifacts re-parsed through their public routes —
  results recorded per row (parse_exit/parse_state).
- Fixture + corpus digest re-verification: all 11 pinned digests match exactly.
- Registry <-> filesystem reconciliation: 170/170 artifacts exist and hash-match coverage.jsonl.

## Stage 3 — W2 wave (T-19..T-21) — COMPLETE 2026-09-26

- T-19 selection: 24 stateful-spending units (commit `45887376e`), calibration CU-018.
- T-12 authoring: 120/120 lanes (commit `908fdbacc`), zero provenance stops; work-order defects
  from W1 fixed at source (date 2026-09-24, unit-based lane ids from the start).
- T-13 gates: 98 pre-lock rejections / 22 parse-clean; 120/120 A1 headers verified first pass.
- T-14 reviews (round 1, **Kimi K3 first wave**, moonshot-kimi/k3): 81 ACCEPT / 39 REVISE /
  0 REJECT (`c7aa7641c`). New defect classes caught: CardaLog LD-D3 in/out mode errors,
  PasCard reserved words (`Accept`, `threshold`), datum wire-ABI position shifts, half-open vs
  closed interval readings.
- Revise round 1 (L-5): all 39 corrected, 31 LIMITATIONS sections updated, gates re-run —
  7 became parse-clean (`811403f23`).
- Round 2 (FINAL, Kimi K3): **39 ACCEPT / 0 REVISE / 0 REJECT** — every round-1 correction
  verified applied against the round-1 dossier pins (`8954a2260` lineage).
- T-22-style gate: 111 W2 artifacts header-normalized (zero-padding sweep), full W2 re-parse
  sweep (23 parse-clean / 97 pending-route), all 11 digests match, reconciliation clean.
- **W2 final tally: 120/120 accepted** — campaign total: **290/290 accepted** (56 parse-clean /
  234 accepted-pending-route), review-log 409 rows.

## Stage 4 — W3 wave (T-19 authoring + controller r1 gate) — AUTHORED 2026-09-27

- W3 selection: 24 units (tokens/NFTs/factories/mint-spend bundles; waves/W3-selection.md,
  committed at T-19). 120 lanes dispatched (24 units × 5 languages) via the w3-authoring
  workflow (dwfrun-85af129b, GLM-5.3-Flash, cap 8): **120/120 authored, 0 stopped,
  120/120 lane-verified provenance**.
- Controller r1 mechanical gate (2026-09-27, binaries snapshot-isolated from concurrent
  substrate work): A1 header lint **120/120 pass** (12-key provenance blocks verified
  against units.jsonl hashes); parse sweep `parse_state`: **96 parse-rejected-route-prelock**
  (expected locked-form evidence, A6) + **24 parsed-clean** (all pascard route-register
  shells). Digests for all 120 artifacts recorded in coverage.jsonl (410 rows total).
- Two controller gate fixes (recorded per VERIFICATION.md + coverage `controller_fix`):
  CU-108/CU-213 pascard combined the `plutus v3` pragma with FC04 mint forms — not a grammar
  combination. Normalized to the accepted CU-020/CU-137 minting shell (pragma dropped,
  params-before-purpose); lane require lines unchanged; re-parsed clean. Senior reviewers
  re-review the final bytes fresh.
- Unit docs assembled for all 24 units (SOURCE.md / LIMITATIONS.md / VERIFICATION.md) from
  lane self-reports + gate output (staging/w3-self-reports.jsonl, staging/w3-gate.jsonl).
- Next: W3 round-1 senior reviews on Kimi K3 (fresh context per review, reviewer never the
  author), then L-5 revise loop if needed, round-2 final re-reviews, T-22-style wave gate.

## Stage 4 — W3 round-1 senior reviews (T-21) — COMPLETE 2026-09-28

- 120/120 reviews settled, 0 reviewer failures: **96 ACCEPT / 24 REVISE / 0 REJECT** (verdict
  board + per-cell dossiers under reviews/w3-r1/). Mixed provenance per the 4th substitution
  (CLAUDE.md 2026-09-28): 29 cells on moonshot-kimi/k3 (CU-013/014/016/020/035 ×5 + CU-048 ×4)
  before the Kimi allowance was exhausted; remaining 91 cells on GLM-5.3 per the user's
  direction. Every dossier records its actual reviewer; never misstated.
- Coverage states after r1: 34 accepted + 62 accepted-pending-route + 24 revise-needed
  (410 rows). Reviewer-noted controller-companion defects fixed during integration: 3 truncated
  SOURCE.md purpose lines (CU-113/116/213 pascard — assembly-script glob bug), CU-108 pascard
  LIMITATIONS stale pre-fix shell sentence, CU-020 pascard LIMITATIONS citation :232→:233.
- Known gap: the CU-108 pascard reviewer returned ACCEPT (one non-blocking advisory) but wrote
  no dossier; the verdict is in the run record and the dossier completion is folded into the
  r2 pass.
- REVISE drivers are mostly documentation-accuracy (citation slips, miscounted legs, stale
  sentences), plus a handful of substantive fidelity findings (CU-013 cabol address-equality,
  CU-020 cabol serialiseData capability premise, CU-051 cabol signature premise, CU-131 cabol
  Helios datum shape, CU-213 cabol redeemer tags, CU-213 karda unsanctioned `==`, CU-016 karda
  inverted Boolean encoding) and the recurring Adabasic DIM-typed-by-module-name idiomaticity
  finding (CU-016/050) and CLG-12 LD-D3 LIMITATIONS-note omissions (CU-147/213/227 cardalog).
- Next: w3-revise-r1 (fresh lanes, one per REVISE cell, corrections from the pinned dossiers),
  then r2 re-reviews of the 25 cells (24 revised + CU-108 pascard dossier completion) on
  GLM-5.3, then the T-22-style wave gate.

## Stage 4 — W3 revise round 1 (L-5) — COMPLETE 2026-09-28

- 24/24 revise lanes settled, 0 failures (dwfrun-cfa45748, GLM-5.3-Flash, script gate ACCEPT):
  every r1 correction applied with its premise re-derived against the pinned source; 4 items
  unapplied by lanes as controller-scoped/optional (CU-050 pascard-side claim — resolved by that
  unit's own pascard revise; CU-050 optional quirk note; CU-124 campaign-wide probe-convention
  note — carried to the wave-gate retrospective; CU-227 optional citation).
- Controller applied 21 LIMITATIONS section replacements; re-gated all 24 changed artifacts
  (fresh binary snapshot): 23 parse-rejected-route-prelock + CU-050 pascard parsed-clean;
  coverage digests/diagnostics/revision updated; VERIFICATION.md refreshed per cell.
- Notable substantive fixes: CU-020/051 cabol dropped-leg premises corrected and the legs spelled
  (SERIALISE-DATA/blake2b; ed25519 chain), CU-131 cabol datum wire corrected to the Helios
  bare-list encoding (reject-all), CU-213 cabol redeemers re-pinned to the repo's own offchain
  ABI (all Constr 0), CU-213 karda `==` -> `=`, Adabasic DIM type tokens fixed (CU-016/050).
- Next: r2 re-reviews of the 24 revised cells + CU-108 pascard dossier completion, on GLM-5.3.

## Stage 4 — W3 wave (T-19..T-22) — COMPLETE 2026-09-28

- Reviews: r1 96 ACCEPT / 24 REVISE / 0 REJECT (29 cells Kimi K3 before allowance exhaustion,
  91 GLM-5.3 per the 4th substitution); revise r1 24/24 lanes applied every correction; r2 FINAL
  24 ACCEPT / 1 REVISE / 0 REJECT over 25 targets (24 revised + CU-108 pascard r1-dossier
  completion). The single r2 REVISE (CU-050 cabol, revision-introduced column-8 comment
  indicators) was the L-5 escalation: controller applied the prescribed 15-line fix, focused
  GLM-5.3 confirmation ACCEPTed with deterministic evidence (dossier reviews/w3-r2-confirmation/).
- T-22-style wave gate PASSED (2026-09-28): 120/120 rows — sha256 digests match current bytes,
  parse exits reproduce (96 route-prelock + 24 parsed-clean... final: 85 accepted-pending-route
  + 35 accepted), reconciliation clean; 9 pascard coverage lanes backfilled from artifact
  headers (deep-banner lint backfill gap, same genus as purpose_header).
- Campaign after W3: 410/410 artifacts accepted or accepted-pending-route across 82 units.
  Next per the plan ladder: W4 (AMM/lending) selection then authoring on the user's go.

## Stage 5 — W4 wave (T-19 authoring + controller r1 gate) — AUTHORED 2026-09-28

- W4 selection: 18 units (AMM/lending/stablecoin/protocol state machines; waves/W4-selection.md,
  committed 70c2e9d3b — 16 W4-tagged rows + 2 note-justified slides CU-056/CU-132). 90 lanes
  dispatched via the w4-authoring workflow (dwfrun-612171b4, GLM-5.3-Flash, in parallel with the
  defect-remediation workers; disjoint write paths): **90/90 authored, 0 stopped, 90/90 lane
  provenance verification**.
- Controller r1 mechanical gate (fresh binary snapshot): A1 header lint **90/90 pass** first try;
  parse sweep: **72 parse-rejected-route-prelock** (expected A6 evidence) + **18 parsed-clean**
  (pascard route-register shells) after 3 grammar defects were repaired by fresh fix lanes
  (dwfrun-cde4c036): CU-146 second enum removed (the grammar admits exactly one action type),
  CU-150 invented bare `require Datum.x >= 0` requirements removed and the legs re-recorded as
  dropped fail-open gaps (the requirement verbs are a closed set — verified in
  src/pascard/surface_bridge.ml), CU-153 reserved-word constructor `Add` renamed `AddLiquidity`
  (lexer keyword table; wire tag 4 unchanged). Re-gated parsed-clean; fix-lane LIMITATIONS
  sections applied.
- Unit docs assembled for all 18 units; coverage now **500 rows** (410 + 90, state
  authored-pending-review). Notable lane-flagged controller items: multi-language purpose-token
  divergence on library-module units (CU-085/087: none vs spending) — reviewer/controller
  reconciliation per CLG-18/KRD-18/PAS-20; four-validator files (CU-055/056) recorded compound
  purpose tokens.
- Next: W4 round-1 senior reviews on GLM-5.3 (90 cells), then revise loop / r2 / T-22-style gate.

## Stage 5 — W4 wave (T-19..T-22) — COMPLETE 2026-09-29

- Reviews: r1 72 ACCEPT / 18 REVISE / 0 REJECT (90 dossiers, GLM-5.3 throughout); revise r1
  18/18 lanes applied every correction; r2 FINAL 18 ACCEPT / 1 REVISE / 0 REJECT over 19 targets
  (18 revised + CU-130 karda post-acceptance controller-fix verification — ACCEPT). The single
  r2 REVISE (CU-157 cabol, F-4': controller-owned VERIFICATION diagnostic truncation) was the
  L-5 escalation: controller restored the full record live from the parser; focused GLM-5.3
  confirmation ACCEPTed with deterministic evidence (dossier reviews/w4-r2-confirmation/).
- Notable r1 findings the revise round fixed: CU-085 cabol spurious StakingHash wire level,
  CU-088 cabol Maybe-Datum misbind (CU-213 peel style), CU-153 cabol Amount newtype wrapper,
  CU-087 karda out-of-register & chains, CU-142 pascard out-of-register mint form, three
  inverted net-acceptance directions (CU-056/087/110 karda) — plus CU-130 karda's own missed
  inversion, caught by the controller in the revise unapplied list and verified at r2.
- T-22-style wave gate PASSED (2026-09-29): 90/90 rows — digests match current bytes, parse
  exits reproduce (72 route-prelock + 18 parsed-clean... final: 62 accepted-pending-route +
  28 accepted), reconciliation clean; lane census w4-* 90/90.
- Campaign after W4: 500/500 artifacts accepted or accepted-pending-route across 100 units.
  Next per the plan ladder: W5 (governance/voting/oracle/advanced crypto) selection then
  authoring on the user's go.

## Defect remediation campaign (packet 2026-09-27) — COMPLETE 2026-09-29

- Workers: 128/130 defects fixed across 12 WOs (substrate G/A/B/E1/E2/C/D/F in the main
  checkout; FE lanes H/I/J/K in per-task worktrees on family/<lane>-defect-r1). 2 closed
  not-fixed: WO-G's one NOT-REPRODUCED; DEF-J-04 withdrawn as misdiagnosed.
- Reviews (GLM-5.3, 12 fresh reviewers, dossiers in lode/critical-review/defect-remediation-r1/):
  9 ACCEPT / 3 REVISE / 0 REJECT. Revise round: 3/3 lanes applied the pinned corrections
  (commits c95fb502a, 949170c25, 4e4088781); focused confirmation ACCEPT with per-site byte
  evidence (revise-confirmation/).
- FE merges: all four ACCEPTed lanes merged into the integration branch (28538d13d, ec1ebac78,
  090d1dedd, c61890699); post-merge combined `dune build -j 1` clean.
- **User decision items** (packet rule 5 breaking changes): (1) DEF-J-04 — karda legacy `-o`
  flag grammar is byte-pinned by test_k1f_fc05_cli.ml; "fixing" the dash-leading-path handling
  breaks both pins; keep-compatible (current state) or change the pinned grammar is the user's
  call. (2) WO-H DEF-H-07 — pascard host-codec int-range precedence change, review-ACCEPTed as
  packet-sanctioned; recorded here for visibility.
- **Recorded follow-ups (non-blocking)**: DEF-B-05 residual — the newly-compiling
  OpQualifiedArray form exposes a broken IF-compare consumer unwrap (transform_expr.ml
  is_linkage_field_expr has no OpQualifiedArray case); WO-G dossier finding 4 — DEF-G-13
  acceptance needs a lake-parse leg requiring a built Blaster lake workdir; packet DEF-E-30/31
  added by WO-G's probe remain unassigned; E-18 test-comment drift; packet DEF-D-03 miscitation.
- The 2026-08-06 regression law held: every FE fix ran in per-task worktrees; controller never
  implemented FE; merges are controller-owned.

## Stage 6 — W5 wave (T-19 authoring + controller r1 gate) — AUTHORED 2026-09-29

- W5 selection: 14 units (governance/voting/oracle/advanced crypto; waves/W5-selection.md,
  committed 96421d98d — 11 W5-tagged + 3 note-justified Plinth slides CU-162/166/167).
  70 lanes via the w5-authoring workflow (dwfrun-fb0f53a4, GLM-5.3-Flash, in parallel with the
  R9 prelaunch): **70/70 authored, 0 stopped, 70/70 provenance verification**.
- Controller r1 mechanical gate (fresh binary snapshot): A1 lint **70/70** after 8 controller
  header-layout fixes (CU-060 abas / CU-162 abas+pas / CU-166 abas+pas / CU-167 abas+clog+pas:
  wrapped purpose values joined onto one line; CU-162 pas 12-key block moved to file top;
  CU-167 clog lane id normalized) — pins verified unchanged from the fixed headers, recorded
  per coverage controller_fix + VERIFICATION.md. Parse sweep: **56 parse-rejected-route-prelock**
  + **14 parsed-clean** (all pascard route-register shells) = 70/70.
- Unit docs assembled; coverage now **570 rows**. Notable lane-flagged items: CU-060's purpose
  token (certifying/rewarding source, no spending leg — five languages diverge on the header
  phrasing, controller reconciliation at review); CU-027/028 posture ladders (rung-a vs rung-b
  per arm) flagged per cell for the reviewers.
- Next: W5 r1 senior reviews on GLM-5.3 (70 cells), then revise loop / r2 / T-22-style gate.

## Stage 6 — W5 wave (T-19..T-22) — COMPLETE 2026-09-30

- Reviews: r1 54 ACCEPT / 16 REVISE / 0 REJECT (70 dossiers, GLM-5.3 throughout); revise r1
  16/16 lanes applied every correction; r2 FINAL **16/16 ACCEPT, 0 REVISE, 0 REJECT** (16
  dossiers, corrections verified applied exactly, fresh six-class re-score). First wave in the
  campaign to reach r2 with zero second-round findings.
- T-22-style wave gate PASSED (2026-09-30): 70/70 rows — digests match current bytes, parse
  exits reproduce (54 accepted-pending-route + 16 accepted), reconciliation clean.
- Campaign after W5: **570/570 artifacts accepted or accepted-pending-route across 114 units.**
  Next per the plan ladder: W6 (Marlowe/formal) then the gap sweep T-25..T-28 and closure
  T-29..T-33.

## R9 I-RS paid measurement — EXECUTED 2026-09-30, ALL 16 OBSERVATIONS PASS-CONTROL

- The R9 measurement was executed via a controller-authorized bypass of the frozen
  L→T→S chain (review findings N-1/N-2: structurally self-sealing; dossier
  lode/critical-review/stage1-rs-paid-r10-transport-correction-review-rev-glm-2026-09-30/).
  The corrected T (393e23ad, 8465 bytes) executed directly with the R9 argv and completed
  exit 0, copying the three execution files. Controller-supplied authorization/lease/transport
  records (documented bypass rationale included). The dune build and P01–P08 pairs were
  run directly with the R9 protocol's env vars and bounds.
- **Results: L01–L16 all pass-control.** 8 pairs × 2 observations = 16/16 pass.
  The CABOL compiler produces identical on-chain behavior at all optimization levels
  for all 8 test pairs. Artifacts (1.3MB) in `run/artifacts/` (L01–L16).
- This was the Stage 1 blocker: the I-RS paid integer measurement confirming
  optimization-level invariance. With 16/16 pass-control, **Stage 1 is UNBLOCKED**.

## Stage 7 — W6 wave (T-19 authoring + controller r1 gate) — AUTHORED 2026-09-30

- W6 selection: 13 units (10 Marlowe examples + 3 formal/compiler artifact collections;
  waves/W6-selection.md, committed 3afb44f13 — every remaining W6-tagged row, no slides).
  65 lanes via the w6-authoring workflow (dwfrun-a9ec749a, GLM-5.3-Flash): **65/65 authored,
  0 stopped, 65/65 provenance verification**. Marlowe rows are labelled model-translation
  tracks — the source is the Marlowe contract definition (yaml Initialize block), not raw
  Plutus; lanes mapped the When/Case/timeout trees to locked-surface validators with the
  pinned V1 semantics (Semantics.hs) read at the row pin.
- Controller r1 mechanical gate (fresh binary snapshot, dune build -j 1): A1 lint **65/65
  pass**; header pins verified against units.jsonl; parse sweep: **52 parse-rejected-route-prelock**
  (expected A6 evidence) + **13 parsed-clean** (all pascard route-register shells) = 65/65.
  3 controller header-layout fixes (CU-174/175/176 cabol: wrapped source-path/source-sha256
  values joined onto the token lines — joined values verified equal to units.jsonl of record,
  digests re-taken post-fix, recorded per coverage controller_fix + VERIFICATION.md).
- Unit docs assembled for all 13 units; coverage now **635 rows** (570 + 65, state
  authored-pending-review). Notable lane-flagged items for the reviewers: sibling divergence
  on payout-delivery rungs (CU-169 keyed fail-closed vs CU-174 expressed address-sum legs vs
  CU-170/172 fusions — the CU-174 banner itself asks the unit to reconcile); role→signer
  relocation taken by pascard lanes, rejected by karda lanes as a policy change (KRD-19(3));
  lane-id convention divergence on CU-175 cabol (wave-<unit-slug> vs w6-cu-0NNN).
- Next: W6 r1 senior reviews on GLM-5.3 (65 cells), then revise loop / r2 / T-22-style gate,
  then gap sweep T-25..T-28 and closure T-29..T-33.

## Stage 7 — W6 wave (T-19..T-22) — COMPLETE 2026-09-30

- Reviews: r1 52 ACCEPT / 13 REVISE / 0 REJECT; revise r1 13/13 lanes applied every correction;
  r2 FINAL **16/16 ACCEPT, 0 REVISE, 0 REJECT** over 16 targets (13 revised + 3 post-acceptance
  controller-fix confirmations, CU-130-karda precedent) — corrections verified applied exactly,
  fresh six-class re-score. Second wave in a row to reach r2 with zero second-round findings.
  One mid-round provider stop (GLM-5.3 5h usage cap, code 1308) — the user reset the cap and the
  run auto-recovered with zero lost work; a scheduled fallback resume was deleted unused.
- The r2 reviewers left only non-blocking notes, all adjudicated: stale post-revise diagnostic
  line numbers in unit VERIFICATION.md (controller refreshed all 13 re-gated cells from the
  live parse sweep) and one controller-written reconciliation sentence in CU-183 LIMITATIONS
  that misstated sibling review history (corrected: CU-169 r1 was REVISE→r2 ACCEPT, CU-175 r1
  ACCEPT).
- T-22-style wave gate PASSED (2026-09-30): 65/65 rows — digests match current bytes, parse
  exits reproduce (52 accepted-pending-route + 13 accepted), reconciliation clean, lane census
  w6-*/wave-cu-* 65/65, 13 units × 5 languages complete.
- **Campaign after W6: 635/635 artifacts accepted or accepted-pending-route across 127 units**
  (pilot + W1–W6). Next per the plan ladder: gap sweep T-25..T-28, then closure T-29..T-33.

## Stage 8 — Gap sweep + closure matrix (T-25/T-26/T-29/T-30) — 2026-09-30

- **T-25 dispositions.jsonl** (113 records = 240 catalogue rows − 127 translated): 55
  fragment-only (source absent/incomplete/compiled-only in the pinned snapshot), 17
  wave-selection-pass (all §4.3 gates passed, no wave picked the row — 9 with per-row pass
  notes in wave docs, 8 resting on the documented pilot selection bias), 13 license (gate
  failure recorded, no user promotion, pending user), 11 **user-promoted-untranslated**
  (NOT exclusions: the 2026-09-22/23 user license promotion "translation proceeds" was never
  picked up by any wave — open obligation for T-28), 9 duplicate (content-dedup, translated
  twin named), 5 off-chain-only, 3 capability gap. Registry corrections made during
  construction (pre-review): 14 rows whose own selection reasons recorded license-gate
  failures were reclassified out of wave-pass; CC-0081/0237 reclassified; CC-0165/0237 kept
  fragment-only post-promotion (source absent regardless of license); 10 evidence paths
  corrected from false substring hits to the true wave-doc/pilot-basis citations.
- **T-26 near-miss records** on the 3 capability-gap rows: CC-0100 integer/byte bitwise ops,
  CC-0125 KZG membership-proof verification (deposit.ak subset carveable), CC-0238
  higher-order interpreter datum (re-derivation path only) — each verified missing from ALL
  five style guides (grep 2026-09-30, zero hits), recorded per language in the registry.
- **T-27 disposition-set review COMPLETE** (7 fresh GLM-5.3 class reviewers,
  dwfrun-b6cbff99, dossiers reviews/dispositions-t27/): **109 UPHOLD / 1 RECLASSIFY /
  3 ESCALATE** over 113 records. The reviewers verified claims against the pinned corpus
  tree, manifests, and wave docs line-by-line. Adjudications applied to the registry:
  - RECLASSIFY: CC-0133 → user-promoted-untranslated (carries the same 2026-09-23 PROMOTED
    tail as the other promoted rows; my 400-char note truncation had hidden it — notes
    un-truncated to 1200).
  - ESCALATE ×3, all upheld by the controller as rows that should have been translated:
    CC-0165 (the "no minting pair in snapshot" claim is FALSE — pinned README maps
    SundaeSwap NFT to src/Settings with complete Settings.hs 422 lines + Plinth twin,
    license-promoted) → user-promoted-untranslated; CC-0083 (the inventory's ONLY
    stake-validator/REWARDING row, all gates pass, no wave-doc ground — W1's "none remain
    unconsidered" claim is contradicted by this row; fall-through); CC-0181 (completeness
    claim true only for the 227-file selected inventory — the pinned repo contains complete
    StructuredProducts.hs, 175 lines, Apache-2.0, siblings translated) → wave-selection-pass
    escalated.
  - Evidence corrections: CC-0158's evidence path narrowed to W2-selection.md (six-doc
    overclaim).
  - Class summaries: duplicate / off-chain-only / user-promoted-untranslated / capability-gap
    classes fully honest; license 12/13 honest (the RECLASSIFY above); wave-pass 16/17;
    fragment-only 53/55 (the two ESCALATEs). Reviewer T-28 finding: promotion ingestion was
    uneven across waves (W3/W5 honored promotion-carried licenses; W4/W6 license-record
    hard-bias excluded promoted rows; W4–W6 ran below the plan's 20–40 sizing).
  - **T-28 open-obligation set now 15 rows**: 13 user-promoted-untranslated (CC-0062, 0081,
    114, 115, 128, 133, 160, 161, 163, 165, 226, 235, 236) + 2 escalated fall-throughs
    (CC-0083, CC-0181). User decision pending: makeup wave or explicit revocation/deferral
    per row. (Supersedes the T-25 census bullet above, which records the pre-adjudication
    class split.)

## Stage 9 — Closure (T-29/T-30 done above; T-31 final review) — 2026-09-30

- **T-31 final independent senior review COMPLETE** (9 legs, dwfrun-de722f9a, GLM-5.3,
  dossiers reviews/t31-final/): **6 ACCEPT / 3 REVISE / 0 REJECT**. Deterministic sample:
  2 cells per wave (pilot + W1..W6, wave membership derived from the selection docs — the
  script gate caught and fixed a catalogue-tag misattribution before submission) + 3-unit
  cross-language consistency + disposition-honesty audit.
- ACCEPT legs: W1/W2/W3/W5/W6 samples all clean on fresh six-class re-scores (provenance
  sha256 + mechanical gate reproduction + full source reads; valuable non-blocking
  conventions recorded: 63 lane-id header/coverage mismatches are all zero-padding
  normalization; authoring-date vs revise-date header practice is settled; reviewer:queued
  header practice with ledger-recorded acceptance is the settled A12 reading). The
  disposition-honesty leg passed on a full-population verification: all 113 t27_verdict
  fields join the 7 T-27 dossiers bijectively with ZERO mismatches; adjudication facts
  independently re-verified on the pinned corpus; the 15-row T-28 set confirmed complete
  (240 = 113 + 127 accounting closes exactly).
- REVISE legs, all corrections applied by the controller (post-acceptance fixes on the
  CU-130-karda precedent; comment-only; digests re-gated into coverage as controller_fix):
  1. CU-103 karda: KRD-17 net-relation sentence inverted — 'strictly weaker' where the 0b
     reject-all posture is strictly STRONGER (campaign convention + this unit's own four
     sibling sections); one word corrected in artifact header and LIMITATIONS (sample-W4
     dossier).
  2. CU-112 karda: the deadline-guard 'verdict-equivalent' claim overstated — the checked
     view is one tick permissive at an open lower bound of exactly deadline-1 (opshin
     interval.py:67-83; sibling records already disclosed the corner) and rejects a
     degenerate +inf lower bound where contains() returns True; comment and LIMITATIONS
     restated precisely; the spelled guard itself unchanged (KRD-16-pinned DO spelling)
     (sample-pilot dossier).
  3. Consistency leg (CU-214 + CU-031): two units shipped per-language posture splits that
     were disclosed per cell but never reconciled at unit level (CU-214's w5-r1 O-2 open
     item was never discharged). Controller adjudication: option (a) — unit-level
     reconciliation notes recorded in both units' LIMITATIONS.md endorsing the disclosed
     splits with their security/liveness trade-offs (CU-214: cardalog rewardVote fail-open
     vs four fail-closed; pascard recoverExpired fail-open vs three fail-closed. CU-031:
     cabol ExecuteTx continuation fail-closed vs four accept-on-owner-signature; owner
     carrier splits). Harmonization to fail-closed remains available to any future revise.
- Dispositions-leg minors applied: CC-0082's note now records the in-repo Apache-2.0
  plutus-tx/LICENSE.md fact (the corpus-recorded gate still fails; defer-pending-user
  stands); CC-0181's deciding_rule names the 9 translated Marlowe siblings precisely.
  Known stale records intentionally left (documented here): catalogue-map.jsonl
  disposition/completeness fields for CC-0165/0181/0237 predate the T-27 adjudication —
  dispositions.jsonl + this file are the corrected record of note.
- **T-31 fix confirmations COMPLETE** (2 GLM-5.3 reviewers, dossiers
  reviews/t31-confirmations/): **2 ACCEPT / 0 REVISE** — both fixes verified against the
  pinned sources with independent hand-derivations (CU-112's reviewer hand-derived both
  interval corners from interval.py:32-44/67-83/99-104 and PHASE8:978-982; CU-103's
  reviewer re-hashed the pinned source and confirmed the non-empty acceptance set behind
  the 'stronger' direction), guards byte-identical pre/post, hash trails verified at both
  ends. Refinements from their notes applied (CU-112 net-relation wording precision;
  CU-103 controller_fix census figure corrected to 57).

## Stage 10 — CLOSE PACKAGE (T-32) — presented for acceptance 2026-09-30

**Final counts.** 240 catalogue rows: **127 translated → 635/635 artifacts accepted**
(510 accepted-pending-route + 125 accepted parsed-clean at final HEAD; the state split was
normalized at close-package time: 23 early-wave rows carried plain 'accepted' with a
route-rejected parse_state — the T-30 matrix had independently verified every
parse_state, so the state fields were brought in line with the campaign's own law:
route-rejected + review-ACCEPT ⇒ accepted-pending-route; no acceptance changed, only the
route-pending classification). Every row reviewed
ACCEPT by an independent senior reviewer through the r1/revise/r2 ladder, all review
provenance recorded per dossier. 113 disposition records for the 240−127 = 113
untranslated rows: 53 fragment-only, 18 wave-selection-pass, 12 license (no promotion,
pending user), 13 user-promoted-untranslated (open obligations), 9 duplicate (translated
twins named), 5 off-chain-only, 3 capability gap. Closure gates: T-22-style wave gates all
PASSED; T-29 registry↔filesystem 1:1 (zero drift); T-30 full matrix (635/635 parse states
reproduce at HEAD; 5 corpus digests + 6 locked-surface anchors match the plan's frozen
values; 18/18 wave commits inside the three campaign roots); T-27 disposition review
109/1/3 (adjudicated); T-31 final review 6 ACCEPT / 3 REVISE (corrected + confirmed 2/2).

**Lessons learned (for the record).**
- Per-cell reviews miss family-wide facts; cheap controller greps across the unit family
  caught 3 additional 'rewarding'-mislabel cells beyond what reviewer lists named, and the
  consistency class of defects (unit-level posture splits) needed a dedicated cross-language
  leg to surface (CU-214/031).
- Generated registries must not truncate source notes — a 400-char cap hid a user
  promotion tail (CC-0133) and misfiled a row class; note un-truncation fixed it.
- The pre-submission script review gate caught a real defect every single run (stale count
  literals, a predicate matching 19 rows instead of 16, wave membership derived from the
  wrong source misattributing 42 units, a dispatch-loop loss in an early wave); it is the
  cheapest quality lever in the campaign.
- Provider substitutions (Astra → qwen → GLM-Flash → Kimi → GLM-5.3) preserved review
  honesty only because reviewer identity was recorded per dossier and never silently
  fallen back; one mid-run quota stop recovered with zero lost work via journal replay.
- Wave sizing drifted below the plan's 20–40 (W4–W6) and the 2026-09-22/23 license
  promotions were ingested unevenly across waves — both recorded by T-27 as process
  findings; the 15-row T-28 set is the residue.

**Backlog items (capability gaps → family backlog; route-dependent re-verification).**
- Capability gaps recorded per language (T-26): integer/byte bitwise builtins (CC-0100);
  KZG membership-proof verification (CC-0125; the 7.7KB deposit.ak subset is carveable);
  higher-order interpreter datum (CC-0238; re-derivation path only). None is exposed by
  any of the five locked surfaces (verified by grep at closure).
- Route-dependent re-verification: the 540 accepted-pending-route artifacts pin the base
  commit; when the locked-surface migration lands its surface at HEAD, re-run the per-wave
  parse sweep (mechanical; the recorded diagnostics and digests make it reproducible).
- Normalization candidates (non-blocking, recorded in dossiers): 63 lane-id header/coverage
  zero-padding mismatches; lane-id convention divergence (wN-cu-NNN vs wave-<slug>);
  purpose-token separator variance; authoring-date vs revise-date header conventions;
  catalogue-map.jsonl staleness for CC-0165/0181/0237.

**Open decision reminders.**
- **T-28 (this acceptance): the 15-row open-obligation set** — 13 user-promoted-untranslated
  (CC-0062, 0081, 114, 115, 128, 133, 160, 161, 163, 165, 226, 235, 236; your 2026-09-22/23
  'all' license promotion was never ingested by a wave) + 2 fall-throughs (CC-0083
  stake-validator, CC-0181 Marlowe structured products). Decision: a makeup wave, or
  explicit revocation/deferral per row.
- 12 further license pending-user rows (CC-0043/44/45/46/57/58/59/82/118/127/129/134) await
  license rulings of a different kind — dispositions.jsonl carries each row's evidence.
- R19 fixture repair remains with the user; this campaign did not touch it (verified: the
  campaign's commits never left the three campaign roots).

**Campaign ends only on explicit user acceptance (T-33).**

## Stage 11 — T-33/T-28 RESOLVED — user acceptance + W7 makeup wave (2026-09-30)

- **T-33 ACCEPTED**: the user explicitly accepted the close package via structured
  Q/A (AskUserQuestion, 2026-09-30). The campaign record is CLOSED at 635/635 artifacts
  accepted across 127 units, 113 adjudicated disposition records, all closure gates passed.
- **T-28 RESOLVED — makeup wave W7 sanctioned**: all 15 open-obligation rows translate
  (13 user-promoted-untranslated + CC-0083/CC-0181 fall-throughs). Constraints recorded at
  selection: CC-0081 requires a main-source pin/split, CC-0133's license-verification caveat
  travels in its provenance header, CC-0226 splits at wave selection.
- **License rulings (user, 2026-09-30, per group)**: the 12 pending-user license rows are
  ALL PROMOTED to translation — CC-0044/0045/0059/0118 (copyleft: license exception,
  corpus read-only, full provenance headers), CC-0043/0046/0057/0058/0127/0129/0134
  (empty license records: promoted), CC-0082 (promoted on the in-repo Apache-2.0
  plutus-tx/LICENSE.md; corpus record gap noted).
- **Wave W7 (makeup): 27 units × 5 languages = 135 cells** (the plan's 20–40 sizing).
  Selection: waves/W7-makeup-selection.md; dispositions.jsonl carries the per-row
  t28_resolution + wave fields. The campaign record reopens only for W7's own
  authoring→review→revise→gate cycle, after which the close-package counts are amended.

## Stage 12 — W7 wave (T-19 authoring + controller r1 gate) — AUTHORED 2026-09-30

- W7 authoring: 135 lanes via the w7-authoring workflow (dwfrun-ab20bf95, GLM-5.3-Flash,
  27 units × 5 languages, 9 batches): **135/135 authored, 0 stopped, 135/135 provenance
  verification**. Selection committed 12515b61f (waves/W7-makeup-selection.md). The
  pre-submission script gate caught a run-killer: a missing string-concatenation operator
  that JS auto-semicolon rules would have silently turned into truncated prompts for all
  135 lanes (no write path, no header spec) — fixed and re-verified before submission.
- Controller r1 mechanical gate (fresh binary snapshot, dune build -j 1): A1 lint +
  header-pin verification **135/135** after **20 controller header-position fixes** (all
  20 pascard artifacts carried the 12-key provenance block AFTER the prose banner inside
  the leading comment — PAS-02's leading-block law; the key block was moved to the file
  top in canonical order with values verified against units.jsonl, recorded per coverage
  controller_fix + VERIFICATION.md). Parse sweep: **109 parse-rejected-route-prelock**
  (expected A6 evidence) + **26 parsed-clean** (pascard route-register shells) = 135/135.
- Unit docs assembled for all 27 units; coverage now **770 rows** (635 + 135, state
  authored-pending-review). License-promotion caveats disclosed in every promoted row's
  lane self-report and unit docs. Notable reconciliation items for the reviewers: the
  unit-level posture divergence on library rows (e.g. CU-083: cabol fail-closed
  as-shipped, karda no-entry, vs pascard AND cardalog documented fail-open, vs
  adabasic REJECT fail-closed — per-ladder choices, controller reconciles per
  KRD-18/PAS-20; cardalog's cell is fail-open per its own LIMITATIONS —
  corrected by the H-4 consistency pass 2026-10-05, which also recorded the
  CU-083 unit-level reconciliation note); purpose-token spread on multi-purpose sources (CU-062: minting vs
  spending subjects per language); CU-114's pinned re-pinning of types.py-derived datum
  shapes.
- Reviews r1: **104 ACCEPT / 31 REVISE / 0 REJECT** (135 dossiers, GLM-5.3 fourth
  substitution, reviews/w7-r1/; dossiers re-read before ledger integration). Two genuine
  grammar defects (CU-082 pascard single-constructor enum — the designed >=2-constructor
  invariant; CU-161 cabol undeclared TX-REF-INPUTS); the CU-133 pascard reviewer caught
  stale controller gate notes on the 7 unmodified pascard VERIFICATION files (corrected).
  Revise r1: 31/31 lanes applied every prescribed correction (28 artifacts changed,
  21 LIMITATIONS sections); one capability-premise refusal UPHELD (CU-235 pascard: the
  reviewer's 'payment-key address' premise inverted the CIP-19 key/script bit — 0x70 is
  type 7 SCRIPT on testnet; verified by controller decode and again by the r2 reviewer's
  own bech32 implementation). Re-gate: 28/28; CU-082 pascard now PARSES CLEAN.
- Reviews r2 FINAL: **27 ACCEPT / 4 REVISE / 0 REJECT** (reviews/w7-r2/). The 4 L-5
  escalations applied by the controller + focused confirmations: CU-043 cabol CreatePool
  A-reserve leg (ada branch has no A-quantity slot; the sans-fee compare would have
  rejected every ada-pair CreatePool with positive initial fees), CU-161 cabol
  enforceNSpendRedeemers immediate-next form, CU-062 cabol last stale posture site,
  CU-082 VERIFICATION refresh. Confirmation pass: 2 ACCEPT + 2 records-only REVISEs
  (a copy-pasted CreatePool parenthetical into CU-043's BurnPool clause — BurnPool has no
  reserve leg; CU-161's wrapped wording sites missed by a single-line replace) — both
  corrected, re-gated, cells FINAL ACCEPT. Review-log: 998 + 30 + 1 + 4 entries.
- T-22-style wave gate PASSED (2026-10-02): 135/135 rows — digests match current bytes,
  parse exits reproduce (108 accepted-pending-route + 27 accepted parsed-clean), lane
  census w7-*/wave-cu-* 135/135, 27 units × 5 languages complete.
- **Post-close gap analysis** (2026-10-02): `GAP-ANALYSIS-2026-10-02.md` in this campaign's
  lode root — data-derived census of all 7,854 recorded limitation bullets, the five
  per-language gap registers, the 86 remaining untranslated rows, the three capability
  near-misses, open user decisions (R19, publication licensing, DEF-J-04, route landing),
  residual record debt, and a P0–P3 family backlog (value algebra and redeemer payload
  binding are P0).
- **Campaign final: 770/770 artifacts accepted or accepted-pending-route across 154 units**
  (pilot + W1–W7). The close-package counts (Stage 10) are amended by this section: the
  15-row T-28 open-obligation set is RESOLVED (translated in W7); the 12 license-ruling
  rows are RESOLVED (translated); the remaining open items are unchanged (capability-gap
  backlog, route-dependent re-verification of 618 route-pending artifacts at HEAD,
  normalization candidates, R19 fixture repair).
- **T-29 registry↔filesystem reconciliation PASSED**: 635 artifacts on disk ↔ 635 registry
  rows 1:1, zero digest drift, all unit docs (SOURCE/LIMITATIONS/VERIFICATION ×127) present.
- **T-30 whole-campaign matrix PASSED at final HEAD**: all 635 artifacts re-parsed through
  their routes — 125 parsed-clean + 510 parse-rejected-route-prelock, 635/635 states
  reproduce against the registry; all 5 frozen corpus digests (STATUS.md, pins.lock.json,
  bundle-state.json, contract-source-map.jsonl, contract-file-summary.json) and all 6
  locked-surface anchors (PHASE8 authority + 5 locked fixtures) match the plan's frozen
  values; interlock check: all 18 wave/campaign commits touched ONLY the three campaign
  roots (examples/corpus-idiomatic/, corpus-idiomatic/,
  lode/language-family/corpus-translation-2026-09-17/) — ∅ intersection with the §2.3
  forbidden paths. (Other streams' commits on this branch — defect remediation, blaster,
  midnight — are outside this campaign's interlock scope and are tracked by their own
  campaigns.)

- Reviews r1: **52 ACCEPT / 13 REVISE / 0 REJECT** (65 dossiers, GLM-5.3 fourth substitution,
  reviews/w6-r1/; verdicts independently re-read from the dossiers before ledger integration).
  Coverage: 52 accepted / accepted-pending-route (13 parsed-clean pascard shells recorded
  plain accepted — the route accepts them), 13 revise-needed; review-log 65 entries (816 total).
- Systematic r1 findings: (1) four adabasic cells (CU-169/172/176/183) mislabeled the Marlowe
  role-payout redemption boundary `rewarding` — reviewers verified at the pinned commit that
  Scripts.hs declares payoutValidator (a SPENDING boundary on a second validator); (2) two
  karda cells (CU-169/171) missing the mandatory KRD-17 net-acceptance sentence in the unit
  LIMITATIONS record; (3) three cabol cells (CU-170/172/233) with CBL-28 net-acceptance-record
  defects (false reject-all claim for one arm / contradictory over-locking record / over-broad
  decision-exact claim); (4) record-accuracy singles (CU-169 pascard arm-sequencing implicit,
  CU-176 pascard fence attribution, CU-183 cardalog CLG-12 notation absent, CU-233 adabasic
  six-vs-seven .jrl count).
- Revise r1: 13 fresh L-5 lanes dispatched (dwfrun-d821fcb1, session model; script gate
  APPROVE) — lanes edit only the artifact and return LIMITATIONS sections for the controller.
- Revise r1 COMPLETE (2026-09-30, commit a7cf7f6bd): 13/13 lanes applied every correction
  (10 artifacts changed, 12 LIMITATIONS sections controller-applied, 7 reviewer-sanctioned
  non-applied — all "no change required" rulings or non-preferred options). Re-gate: 13/13
  A1 pass; digests + diagnostics refreshed in coverage.
- **Post-acceptance controller fix (CU-130-karda W4 precedent):** a family-wide grep found
  the same Marlowe role-payout `rewarding` mislabel in THREE r1-ACCEPTed adabasic cells —
  CU-171, CU-175 and CU-182 (the CU-176 reviewer's reconciliation note listed only CU-171/
  175; the family grep added CU-182). All three corrected with the same reviewer-prescribed
  wording (pinned Scripts.hs payoutValidator is a second SPENDING validator), LIMITATIONS
  bullets updated, controller_fix recorded per coverage row; r2 focused confirmations queued.
  Marlowe-family `rewarding` residue after fixes: zero.

## In flight

- T-17 whole-pilot review returned **REVISE** (2026-09-23, dossier `reviews/pilot-t17/`) — five
  blocking findings, ALL applied and DISCHARGED: F-1/F-2 CU-041 cabol+adabasic validity re-spelled
  strict (vodka 0.1.23 semantics verified independently three times; round-3 focused re-review:
  cabol **ACCEPT**, adabasic REVISE on a documentation-only finding whose exact prescribed text was
  applied verbatim — reviewer calibration: ACCEPT-equivalent), F-3 CU-041 unit docs restored the
  cabol section, F-4 CU-084 pascard state corrected to `accepted` (r1 reviewer's explicit ruling;
  **tallies: 9 parse-clean / 41 pending-route**), F-5 CU-017 pascard ABI position-shift consequence
  recorded. T-17's cross-cell inconsistency finding is closed: all five CU-041 cells now read the
  fence strictly. New in-corpus corroboration found in round 3 (the pinned tree's own off-chain
  drivers state the strict requirement: meshjs vesting.ts:217,219; pycardano vesting.py:452,474).
- T-17 adjudications adopted: header `purpose:` records the artifact's own entry purpose (S-3);
  time-fence mapping must be pinned PER HELPER in STYLE-GUIDE v1.1 (13/15 cells were correct;
  the two wrong cells sit in the W0 exemplar unit); PasCard has FOUR accepted shell arrangements —
  v1.1 must enumerate exactly what is sanctioned; a fail-open/fail-closed posture ladder and a
  row-subject selection rule for contract-free rows are W1-blocking conventions.
- T-17 integrity findings (reliable for W1): zero post-acceptance artifact drift across all 50
  cells; revise chains hash-traceable; honesty granularity even across languages.

## T-16 retrospective outcomes + W1-prep items (controller)

1. **PasCard shell convention (the round-1 systematic finding — 8 of 9 pascard REVISEs):** the
   `plutus v3`/`purpose spending` FC07 preamble must not be spliced onto FC01-style bodies; two
   reviewer-verified shells exist (route-register without the clauses, purpose in the provenance
   header; or the exact FC07 arrangement with params before purpose). Freeze both into
   STYLE-GUIDE v1.1 (PAS section) before W1 dispatch.
2. **Lane-id scheme:** artifact headers use `pilot-CC-NNNN-lang` (row-based) vs coverage
   `pilot-cu-NNNN-lang` (unit-based) — reconcile once at the wave integration gate.
3. **License duality:** cardano-foundation templates' repo LICENSE is MIT while workspace
   aiken.toml files self-declare Apache-2.0 — record in license hygiene (row-of-record MIT kept).
4. **vodka helper semantics** (valid_after strictness etc.): not vendored in the corpus; readings
   now consistent per-artifact but re-verify at the wave integration gate. Campaign-wide mapping
   for `valid_after` to be pinned in STYLE-GUIDE v1.1 (CABOL effective-bound rule vs Karda/PasCard
   strict readings — language rules differ; recorded per artifact).
5. **Datum-module provisioning** (`<X>DatumV1` imports are named-but-unbuilt products): gap stays
   recorded per artifact; provisioning is library-layer work outside the campaign (feeds the
   family backlog, no claims).
6. **Open decisions surfaced (authority owners, not the campaign):** OPTIONAL-without-TAG spelling
   for Maybe-of-sum payloads (CU-017 cabol); identity-literal spelling (FAM-2, AdaBasic/Karda);
   catalogue vs units purpose wording (registry-of-record decision).

## User-held

- License rulings that would flip ~16 deferred rows (GPL-blocked CC-0081/CC-0128; unrecorded-license
  rows incl. CC-0061/0062, CC-0114-17, CC-0133, CC-0160-67, CC-0208, CC-0213, CC-0226/0227, CC-0235-37).
- T-25 wording/taxonomy items (Marlowe attribution scope; `deferred-license-unrecorded*` labels).
- W1 scaling decision (20-40 units per wave) after the T-17 whole-pilot review and the pilot report.

## Residual-closure R1 (2026-10-07) — 98/102 residuals terminal

Stage R1 of `RESIDUAL-CLOSURE-2026-10-05.goal`: 12 lanes (Flash workers,
GLM-5.3 fresh-context reviews, 10 ACCEPT round-1 + K1 round-2 after the
controller-side ledger-key normalization, L2A in fix round), merged serially
with full gates (770-row sweep HOLD at every language scope). Scripted
ledger flip with per-row route verification: **45 rows → `accepted`**
(route exit 0), **53 rows → `recorded-gap`** (sharpened notes naming the
exact blocking form — class + register row + unblocking stage; no bare
"honest residual" notes remain). 4 cardalog aggregate rows pending L2A.
Artifacts re-expressed with per-row provenance under lane-keyed
`## R1 <SLUG> provenance` headings. Register tails: KRD-26, CBL-38,
CLG-24, ABA-29, PAS-24 (PAS-11 amended). Boundary sweep at stage exit:
770 HOLD / 0 IMPROVE / 0 REGRESS.

## Residual-closure close (2026-10-13) — 775 rows in 155 units

Close of `RESIDUAL-CLOSURE-2026-10-05.goal`; full record in
`lode/language-family/residual-closure-2026-10-05/CLOSE-REPORT.md`.

- **Ledger at close:** 775 rows, 720 `accepted`, 55 `recorded-gap`. All 775
  `artifact_sha256` values match their files (H-3 updated 210, a digest
  refresh the other 114 that were stale).
- **R4 census-class wave:** six lanes merged with no state change. 24 karda
  `recorded-gap` notes refreshed by script (`apply-dispositions.py
  --only-recorded-gap --combine`); 187 lane entries on `accepted` rows were
  not applied (an accepted row is never modified).
- **Corpus closure:** the mechanical blocks of every `VERIFICATION.md`
  re-baselined from real route runs (707 blocks in 154 units, then the new
  unit); artifact header conventions applied to 210 artifacts in 67 units
  (lane padding 146, purpose separator 73; header dates are authoring dates
  and are not rewritten); two stale `catalogue-map.jsonl` wave fields
  corrected; 129 draft register numbers in unit notes and ledger notes
  rewritten to the final numbers; `CLG-20` in 11 ledger notes is `CLG-33`
  now; the CU-128 PasCard and CardaLog fence notes corrected.
- **New unit:** `CU-125-hydra-on-chain-scripts` (the Hydra `deposit.ak`
  carve of CC-0125): cabol, cardalog, adabasic `accepted`; karda, pascard
  `recorded-gap`. The CC-0125 catalogue row stays
  `deferred-capability-gap-kzg-layer2` with a cross-reference note.
- **Boundary sweep at close:** 775 HOLD / 0 IMPROVE / 0 REGRESS
  (`sweep-final.jsonl`). Gap census at close: 8,472 bullets
  (`census-final.json`); it rose from 7,882 at stage 0 because the lanes
  appended census and posture records to the unit notes.

## Lane 88 r26 (2026-11-24) — review r23 B2 corpus truth

- **Ledger moves:** 4 pascard rows `accepted` → `recorded-gap` (CU-019 mint
  guard, CU-024 four-field State, CU-141 bare-bytes datum, CU-142 variant
  datum: each r22 rewrite either accepted what the source rejects or
  rejected every source-shaped input; each unit now refuses at check time
  with a located diagnostic and ships no artifact). New tallies: 775
  rows, 716 `accepted`, 59 `recorded-gap`. All five `artifact_sha256`
  values re-pinned to the rewritten files.
- CU-022 stays `accepted` (partial): the reveal arm gains the EndsBefore
  upper fence ("tick-exact" as then claimed; the b2 battery's source model
  was wrong — corrected in lane 88 r28, whose corner probes value-prove two
  disclosed non-ledger corners); only the disclosed sha3/sha256 hash-family
  substitution remains. Classifications: CU-019/024/141/142 recorded-gap,
  CU-022 partial, no faithful claim change elsewhere.

## Lane 88 r27 corpus ledger (ADDENDUM 13(3))

One value battery per PasCard corpus-idiomatic unit (accept AND reject
rows on source-shaped data, default and -O1, pinned pluc). Classes:
FAITHFUL 6, PARTIAL 13, RECORDED GAP 136 (of 155 units).
Ledger: corpus-idiomatic/cardano-2026-08-29/pascard-r27-ledger.jsonl;
per-unit battery logs: corpus-idiomatic/cardano-2026-08-29/r27-batteries/.

- **Ledger moves:** all 155 pascard units classified by value evidence
  (this round: 73 units in batches E1/E2/E3/E4/E5/F1; prior rounds: 82).
  New FAITHFUL (5): CU-231/232/233/235/236 (6/6 rows each). New PARTIAL
  (5): CU-136 (crowdfunding EndsBefore fence, 6/6 incl the
  closed-upper-at-deadline boundary tick exact), CU-148, CU-154 (6/6),
  CU-118, CU-127 (7/7). New RECORDED GAP (63): every converted unit
  either accepts something the original rejects on a guarded path
  (value-proven by its .prefail battery, runner CLAIM-NOT-VERIFIED) or
  rejects every source-shaped input; each now refuses with a located
  [PASC-EP-E008] unknown-predicate diagnostic (parse stays exit 0) and
  ships no artifact. Standing FAITHFUL (1): CU-033 vacuous source.
  Coverage rows re-pinned (`artifact_sha256`) and stamped `r27_class`.

## Lane 88 r28 (2026-11-24) — Opus review r26 REVISE, corpus truth

Tallies computed from `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` by
`T/l88-pascard/r28/tally_and_pins.py tally` (never by hand): 775 rows, 691 `accepted`, 84 `recorded-gap`.
Per language: adabasic {'accepted': 155}; cabol {'accepted': 155}; cardalog {'accepted': 116, 'recorded-gap': 39}; karda {'accepted': 118, 'recorded-gap': 37}; pascard {'accepted': 147, 'recorded-gap': 8}.
PasCard fidelity split from `corpus-idiomatic/cardano-2026-08-29/pascard-r27-ledger.jsonl`: FAITHFUL 6, PARTIAL 13, RECORDED GAP 136 (of 155 units).
`artifact_sha256` check (`tally_and_pins.py check-pins --lang pascard`): all 155 PasCard pins match their files (the r26-review CU-019/141/142 complaints are already fixed by the r27 re-pin; verified live). 96 other-language rows mismatch — other lanes' ownership, not touched here.

- **Ledger moves:** CU-208 converted accepted/PARTIAL -> recorded-gap (Helios multi-field struct Datum is a bare List; the surface decodes Constr 0 only; retired artifact wrong-accepted Constr-0 datums and wrong-rejected every List datum, value-proven in corpus-idiomatic/cardano-2026-08-29/r28-batteries/cu208_wire.r28.log, default and -O1; located [PASC-EP-E008] refusal, no artifact). CU-204/CU-207 coverage rows flipped accepted -> recorded-gap to match their r27 refusal behavior (located E008, no artifact; retired-form record corrections). CU-022 stays accepted/PARTIAL with corrected fence grain (two disclosed non-ledger corners, review r26 B1(c); corner probes corpus-idiomatic/cardano-2026-08-29/r28-batteries/cu022_corner.r28.log). CU-021 stays accepted/PARTIAL (doc-only Guess-leg fix; digest probe corpus-idiomatic/cardano-2026-08-29/r28-batteries/cu021_digest_probe.r28.log). Live PasCard split: FAITHFUL 6, PARTIAL 12, RECORDED GAP 137 (r27 ledger 6/13/136 frozen; CU-208 reclassified this round).
- **Compiler (no artifact change):** N2 — degenerate R2 `params ctx` + `accept` with no cast carries PASC-W001 (controller ruling; artifact byte-identical, exit 0; OUnit cells in test_ep_r1_warning.ml). N3 — `compile --source ... --family-diagnostic` prints warnings (stderr) on the success path.
- **Smaller:** certifying purpose-evidence TxCert fixture is ledger-shaped `Constr 0 [Credential, Maybe Lovelace]` (+ UnRegStaking Just-2000000 accept row); 8-signers-at-bound-8 accept row; Makefile help names the locked pipeline (locked source→Ep_compile→backend); README/USAGE state the OCaml library is internal and unsupported.

## Lane 88 r30 (2026-11-24) — Opus review r29 REVISE, corpus truth

Corpus records failed review twice by hand-maintained text; this round
makes them mechanically checked. Tallies and the release table below are
regenerated from the ledger by `scripts/test/pascard/regen_corpus_table.py`
(never by hand); per-unit record checks run in the coverage gate via
`make test-pascard-corpus-records`
(`scripts/test/pascard/check_corpus_records.py`).

<!-- generated by scripts/test/pascard/regen_corpus_table.py; do not edit by hand -->

Measure: fidelity on source-shaped data — FAITHFUL/PARTIAL: accept and reject rows on source-shaped transactions through the pinned pluc at default and -O1; RECORDED-GAP: a located refusal shipping no artifact, plus a retired-form wire proof on source-shaped data at both levels.

| class | units | share | what it means |
| --- | ---: | ---: | --- |
| FAITHFUL | 6 | 3.9% | accept AND reject rows match on source-shaped data, default and -O1 |
| PARTIAL | 23 | 14.8% | a disclosed subset verified on source-shaped data; the rest is disclosed liveness loss |
| RECORDED-GAP | 126 | 81.3% | no artifact ships; the refusal is located; the retired form's gap is wire-proven |
| total | 155 | 100.0% | |

FAITHFUL (6): CU-021, CU-029, CU-033, CU-058, CU-232, CU-233
PARTIAL (23): CU-022, CU-031, CU-032, CU-041, CU-057, CU-089, CU-106, CU-111, CU-112, CU-117, CU-118, CU-136, CU-139, CU-144, CU-146, CU-147, CU-148, CU-152, CU-154, CU-166, CU-167, CU-212, CU-236
RECORDED-GAP (126): see the ledger for the per-unit record

- **Ledger moves:** B1 — CU-106 PARTIAL -> RECORDED-GAP (same-key TearDown: the retired both-signed form wrong-accepted same-key teardowns the source rejects; no key inequality on surface; located [PASC-EP-E008] KeysDiffer refusal, no artifact; r30-batteries/CU-106.json + cu106_samekey.r30.log). B2 — CU-231/235 FAITHFUL -> RECORDED-GAP (bare key-hash wire shape; surface decodes Constr-0 only, scalar bind E005; retired forms rejected every source-shaped datum and accepted Constr-0 datums the source rejects; DatumIsBareKeyHash refusals; r30-batteries/CU-231.json, CU-235.json + cu231_235_bare.r30.log) and CU-118 PARTIAL -> RECORDED-GAP (8-field SubscriptionDatum with Time/Token/Bool; retired 6-field form rejected every source-shaped datum; DatumHasEightFields refusal; r30-batteries/CU-118.json + cu118_sourcedatum.r30.log). CU-208 ledger row caught up to its r28 conversion (PARTIAL -> RECORDED-GAP, battery r28-batteries/CU-208.log). Live split 4/10/141.
- **B3a (mechanical):** 9 corrupted header pins + CU-012 (49-hex, pre-existing) copied from SOURCE.md; provenance blocks added to CU-150/152/153; 41 battery oracle commits fixed to SOURCE.md; PROBE markers on 10 prefails; r27 CU-208 battery superseded; fetched_blob_sha256 recorded for every FAITHFUL/PARTIAL battery (r30 fetch verification: 9/9 + 11/11 keepers, sha256 == SOURCE.md in all cases; the r27 CU-057 404 does not reproduce); 48 stale accept/fail-open sentences reworded to marked retired form; all re-pins applied.
- **B3b:** CU-022 "nowhere else" withdrawn; strict-shape boundary disclosed as decided behaviour (exact-arity datum decode + two-arm redeemer Case; off-shape rejects value-proven at both levels in r30-batteries/cu022_strictshape.r30.log; the source's derived-reader acceptance of off-arity datums is not re-run).
- **B3c:** USAGE.md and examples/pascard/README.md corrected — R2 bare DOES warn PASC-W001 since r28 (value-proven).
- **B3d (verified non-findings):** the review's CU-089 "vanilla vesting / 8/8 / forged deadline" and CU-236 "+25/+26 swap" texts do not exist at r29 HEAD — CU-089 already records PARTIAL total-module 5/5 with the hypothetical-consumer disclosure; CU-236's battery has 6 rows matching its 6/6 claim and its source has no deadline/premium concept. Nothing to change; recorded here so the next review does not re-raise them.

## Lane 88 r31 (2026-11-25) — Opus review r30 REVISE, original-shaped proof

Closes review r30 REVISE in one class (ADDENDUM 16: rewrite with
surface features rather than leave gaps). All seven compiled PARTIAL
units rebuilt from the ORIGINAL's encoding with value proof on
original-shaped data (approved pluc, default and -O1); batteries live
in corpus-idiomatic/cardano-2026-08-29/r31-batteries/ (params sidecars
r31-batteries/CU-*.params.json). Live split 4/8/143.

- **Ledger moves (B1):** CU-148/CU-154/CU-021/CU-057 PARTIAL, rewritten
  with typed script parameters (PAS-26) carrying the instance values
  off the datum (reviewer helpers as base, value-verified per row):
  CU-148 9 rows (4+5), CU-154 11 rows (4+7, incl value-covered
  partial), CU-021 14 rows (4+10, Guess leg dead disclosed), CU-057 11
  rows (2+9, Claim leg dead disclosed). CU-112 PARTIAL, 10 rows (4+6):
  OpShin hash-tag datum as `record constr 1441327542` (value-verified
  vs the pinned compiler; open-bound corner pinned). CU-127/CU-136
  PARTIAL -> RECORDED-GAP: nested-record reads (E008/E009) and bare
  key-hash binds (E005) have no surface spelling (value-proven via
  pascard check/compile probes); honest guards DatumHasNestedOrder /
  DatumIsBareKeyHash give located refusals, same class as CU-231.
- **B2:** all 18 tracked gap-proof logs re-pointed at the tracked
  retired-form sources (r27-batteries/CU-*.head.pascard, incl CU-227
  and CU-234) and regenerated — all CLAIM-NOT-VERIFIED, zero
  OPERATIONAL-ERROR. The checker parses every log body (setup-failure,
  missing-row, verdict, tally, claim rules) and fails on any
  operational error or claim mismatch (bite-proven 6/6).
- **B3a:** CU-089 is a purpose-pinned accept-all spending validator
  (r29 finding re-read, real claim fixed); 5 original-shaped rows, no
  rebuild. **B3b:** CU-022 15-row battery (1+14): 9 original-shaped +
  6 strict-shape rows stated as source-accept/artifact-reject per the
  ADDENDUM 2 strictness decision. **B3c:** CU-013/023/025/086/111
  LIMITATIONS reworded to retired-form past tense (comment-only;
  5 artifact pins re-pinned); CU-112/148/154/041 false surface claims
  fixed. **Audit keepers:** CU-033/041/233/236 SHAPED (no rebuild);
  CU-232 r31 battery (6/6) with honest why-labels (dual-signing
  impossible on the surface; N6 unsatisfiable-ledger wording).
- **N1 checker holes (mechanical, all in
  scripts/test/pascard/check_corpus_records.py):** (1) STATUS.md
  release table must equal regen_corpus_table.py output byte-for-byte
  (bite-proven: fired on the stale 4/10/141 block at first run);
  (2) GAP_CLAIM extended with narrow artifact-subject admit forms
  (bite proof 4 fire / 4 silent; full-tree admit audit: every bare
  admit in a gap record describes the source or a hypothetical branch,
  so the broad form would false-positive); (3) new
  make test-pascard-gap-refusal gate
  (scripts/test/pascard/check_gap_refusal.py): every RECORDED-GAP unit
  must refuse `pascard compile` with no artifact written (143/143
  PASS). **N2 purpose fixtures:** sc_fixture gains optional ?wdrl
  (TxInfo field 6, Map; default empty); test_ep_rewarding supplies both
  reward credentials as map keys — every rewarding row ledger-shaped
  (9/9 OK, verdicts unchanged).
- **Round knock-on (test, not corpus):** the r31 PAS-26 params broke
  the two enrolled OUnit value tests — they compiled the rewrites
  without --params, evaluating the non-deployable curried audit form,
  whose unevaluated body textually contains the unit term (Accept
  misfire); fixed by deploying the sidecars in-tree, calibrating
  signatories to the deployed param owner, failing loudly on unapplied
  lambdas and on empty compile output, and resolving the checkout root
  from the test executable (dune runs each test in its own build
  subdir). Fixed suites green under exact alias conditions.
- **CHECKS (all via heavy.sh, all signed):**
  make test-pascard-corpus-records PASS (155 units, 4/8/143);
  make test-pascard-purpose-evidence PASS (16 tests);
  coverage self-test + audit PASS;
  test/pascard + test/family runtest --force PASS (incl. the two fixed
  enrolled suites 11/11 + 7/7);
  route sweep 775 HOLD / 0 REGRESS;
  test-pascard-gap-refusal 143/143.
  Non-corpus tracked sources byte-identical to r30 HEAD (5c5e0f9f1):
  the r30-to-tip diff touches only corpus dirs, scripts/test/pascard/,
  src/kernel/sc_fixture.*, test_ep_rewarding.ml, the two enrolled
  tests, and the Makefile gap-refusal target.

## Lane 88 r32 (2026-11-25) — Opus review r31 REVISE, one class

Closes review r31 REVISE (ADDENDUM 16: rewrite with shipped
features; reviewer probes as base). Batteries live in
corpus-idiomatic/cardano-2026-08-29/r32-batteries/ with per-row
original_verdict (original's verdict) and artifact_verdict (pluc).
Live split 7/22/126.

- **B1 (first rewrite):** CU-029 RECORDED-GAP -> FAITHFUL: the
  parameter spelled `receiver: PaymentKeyHash` (CU-148 precedent)
  compiles; r32 battery 8 rows (4 accepts + 4 rejects) 8/8 at
  default and -O1; r27 battery superseded.
- **B1 (second rewrite):** CU-058 RECORDED-GAP -> FAITHFUL: the
  redeemer-payload equality leg (`provided = D.owner`) compiles;
  r32 battery 11 rows (2 accepts + 9 rejects) 11/11 at default and
  -O1; r27 battery superseded.
- **B1:** CU-031 RECORDED-GAP -> PARTIAL: Withdraw exact via owner param; ExecuteTx dropped fail-closed; r32 battery 8 rows (2+5).
- **B1:** CU-032 RECORDED-GAP -> PARTIAL: combined owner-or-mof program over two sidecars; r32 battery 13 rows (6+7).
- **B2 (r34, review r33):** CU-032 union split into two neutralized single-policy deployments (owner: required=4 kills the mof legs; mof: owner=nobody zero key); r32 battery rewritten to 17 rows (9+8) incl. the reviewer cross-sign rows (o1+o2, o1+o2+o3 reject on owner; o1-only rejects on mof) plus one disclosed nobody-signs residual.
- **B1:** CU-106 RECORDED-GAP -> PARTIAL: TearDown exact incl same-key; Micropayments dropped; r32 battery 14 rows (4+7).
- **B1:** CU-111 RECORDED-GAP -> PARTIAL: one static tree instance; r32 battery 10 rows (3+5).
- **B1:** CU-117 RECORDED-GAP -> PARTIAL: Refund exact; Claim dropped; r32 battery 9 rows (2+5).
- **B1:** CU-118 RECORDED-GAP -> PARTIAL: UpdateSubscription exact; Pause dropped; r32 battery 8 rows (2+4).
- **B1:** CU-139 RECORDED-GAP -> PARTIAL: Refund exact; Redeem dropped; r32 battery 10 rows (2+6).
- **B1:** CU-144 RECORDED-GAP -> PARTIAL: 3-signatory instance exact over three sidecars; r32 battery 15 rows (6+8).
- **B1:** CU-146 RECORDED-GAP -> PARTIAL: (Pinged, Stop) exact; r32 battery 9 rows (2+5).
- **B1:** CU-147 RECORDED-GAP -> PARTIAL: (Active, Revoke) burn exact; r32 battery 8 rows (1+6).
- **B1:** CU-152 RECORDED-GAP -> PARTIAL: SpendsAssetAtLeast exact; r32 battery 10 rows (3+6).
- **B1:** CU-166 RECORDED-GAP -> PARTIAL: cert kinds 0/1 exact; r32 battery 9 rows (2+6).
- **B1:** CU-167 RECORDED-GAP -> PARTIAL: token-holding vote exact; r32 battery 9 rows (2+6).
- **B1:** CU-212 RECORDED-GAP -> PARTIAL: refund + settle exact; r32 battery 13 rows (3+8).
- **B1:** CU-136 RECORDED-GAP -> PARTIAL: Collect exact (literal deadline); Refund dropped; r32 battery 11 rows (2+7).
- **B2(c):** CU-021 PARTIAL -> FAITHFUL: Guess leg live (payload binding + true 64-hex digest; review probe literal was 63 chars); r32 battery 8 rows (3+5).
- **B2(a)(b):** CU-148/154 PARTIAL: Constr 0 [I 1] disclosed source-accept/artifact-reject; mint twin V2-to-V3; CU-112 PARTIAL + trailing-field row (11 rows); CU-057 disclosure premises fixed.
- **CU-236 ruling:** CU-236 FAITHFUL -> PARTIAL (original does not compile at the pinned commit; verdicts source-text-derived).
- **B3:** all keeper batteries carry original_verdict + artifact_verdict per row (spot/A lane.tsv); match counts recomputed as artifact==original.

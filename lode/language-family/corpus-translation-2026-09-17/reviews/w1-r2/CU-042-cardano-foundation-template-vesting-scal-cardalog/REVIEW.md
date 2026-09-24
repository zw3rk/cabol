# REVIEW — CU-042-cardano-foundation-template-vesting-scal × cardalog (W1 round 2, FINAL)

**VERDICT: ACCEPT** — all three round-1 corrections (R1-F1, R1-F2, R1-F3) verified
applied exactly against the round-1 dossier's pinned bytes; the six rubric classes
re-scored with zero findings. **a6_confirmed: true** — every locked-surface form the
artifact uses is authority-sanctioned and the route rejection was reproduced and
logged. Controller disposition per the verdict law: **accepted-pending-route**
(a6_confirmed + route rejects; mechanical state parse-rejected-route-prelock).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.clog`
- Artifact sha256 (recomputed this session): `b06186cf139ac041c9b62293e720289890d754c3c10d77ccbf789e45dbd648e2`
  — matches the ask, `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:108`
  (`artifact_sha256`), and `SHA256SUMS` here.
- Source of record (read **in full** — 146 lines — and hash re-verified this session):
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/fullstack/scalus/VestingValidator.scala`,
  sha256 `3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367` — matches
  the ask, catalogue-map.jsonl:42, units.jsonl:37, SOURCE.md:9, and artifact header:6.

## Dossier-provenance disclosure (this directory)

A REVIEW.md + SHA256SUMS pair already existed in this dossier directory when this
review started (written 2026-09-24 00:17, before this ask): a prior round-2 review
of this same artifact whose header named **qwen3.8-max** as the reviewer model. The
qwen3.8-max quota was exhausted 2026-09-23 (resets 2026-10-04) and this dispatch
window's mandated reviewer is GLM-5.3-Flash (interim, per the user's 2026-09-23
directive; campaign law: "never misstate reviewer provenance"). This file replaces
it; it is **my** review, formed only from checks I ran in this session. The
superseded pair is overwritten in place (the ask permits exactly REVIEW.md and
SHA256SUMS here; no archive copy was left to avoid publishing a mis-attributed
review). Its verdict (ACCEPT, a6_confirmed true) is noted only as a replaced-file
fact — no weight was placed on it in forming mine.

## Reviewer identity

Model GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session
model), fresh context; review date 2026-09-22 (ask-pinned reviewer identity date);
campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present:
`git log -1 2c2700dcc` → 2026-09-18 20:58:26 +0900). W1 RE-REVIEW round 2 (campaign
plan T-21/L-5, FINAL revise round) after controller-applied revise-round-1
corrections (commit fccd5ef18). Per the user's 2026-09-23 directive this is the
interim review provider while the qwen3.8-max quota is exhausted; the campaign
plan's own §7 originally specified exactly this GLM pairing (glm-5.3-flash workers,
GLM-5.3 senior reviewers), so same-family review is the plan's original design.
Reviewer is not the author; the translator's self-report was not requested,
consulted, or reconstructed (bias control, plan §9) — SOURCE.md and LIMITATIONS.md
were treated as controller-assembled claims and audited against reality, credited
as proof nowhere. Round-1 dossier read for its pinned hashes and findings:
`reviews/w1-r1/CU-042-cardano-foundation-template-vesting-scal-cardalog/REVIEW.md`
+ `SHA256SUMS`. `review-log.jsonl` (200 lines) records exactly one prior CU-042 ×
cardalog entry — line 138: `w1-r1-…-cardalog`, verdict REVISE, reviewer qwen3.8-max
— and no w1-r2 row yet (this verdict is the row's input), confirming the artifact
has been through exactly one earlier review round.

## Round-1 correction verification (byte-exact)

The round-1 dossier pinned the reviewed artifact bytes as sha256
`855c606b638c7861f303de0a3f935ed961209d00a1084eb25c3b73aa4a6ddfd2` (w1-r1
SHA256SUMS line 4). Verified this session:

```
$ git show 6697c680e:examples/…/CU-042-….clog | shasum -a 256
855c606b638c7861f303de0a3f935ed961209d00a1084eb25c3b73aa4a6ddfd2  -   (authoring commit = round-1 reviewed bytes)
$ git show fccd5ef18:examples/…/CU-042-….clog | shasum -a 256
b06186cf139ac041c9b62293e720289890d754c3c10d77ccbf789e45dbd648e2  -   (revise commit = current bytes)
$ git log --follow --format="%h %s" -- <artifact>
fccd5ef18 corpus-idiomatic: W1 revise round 1 (L-5) — …
6697c680e corpus-idiomatic: W1 authoring (T-19/T-12) — …
$ git status --porcelain examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/
(empty — working tree clean; reviewed bytes = committed bytes)
```

`git diff 6697c680e HEAD -- <unit dir>` touches exactly the artifact, LIMITATIONS.md,
and VERIFICATION.md in this language's scope (plus the sibling `.abas`, out of
scope; SOURCE.md, `.cabol`, `.karda`, `.pascard` unchanged). Hunk-by-hunk against
the three round-1 findings:

1. **R1-F1 (blocking, class 1) — APPLIED EXACTLY.**
   (a) Artifact:33-38 now scopes the "no positive withdrawal at or before
   startTimestamp" derivation to `for duration > 0`; artifact:39-46 adds the
   duration ≤ 0 arm-order corner ("max = startTimestamp + duration (line 126) is
   <= startTimestamp, so at t = startTimestamp the second arm (timestamp >= max,
   line 128) returns initialAmount and the line-130 arm is never reached … the
   source can accept a positive (up to full) withdrawal at t = startTimestamp …
   it is stronger on that corner too"). (b) Both "only on the surplus corner"
   enumerations replaced by the two-corner enumeration: artifact:49-56 (caveat) and
   artifact:94-98 (net-relation paragraph: "the source can accept at
   t <= startTimestamp only on the two corners above (surplus released < 0 at
   t <= startTimestamp; duration <= 0 at t = startTimestamp)"). (c) Mirrored in
   LIMITATIONS.md cardalog :52 (derived-gate entry, both corners) and :56
   (net-relation entry). **Accuracy re-verified against the pinned Scala arm by
   arm:** `min` (Scala:125), `max = startTimestamp + duration` (Scala:126), arm
   order `< min → 0` (Scala:127), `>= max → initialAmount` (Scala:128), prorated
   `initialAmount * (t − startTimestamp) / duration` (Scala:130). For duration > 0
   at t = startTimestamp the final arm computes `initialAmount * 0 / duration = 0`,
   so with requestedAmount > 0 (Scala:51) and released ≥ 0,
   `requestedAmount ≤ linearVesting − released` fails — derivation sound. For
   duration ≤ 0, max ≤ startTimestamp, so at t = startTimestamp arm 2 fires and
   returns initialAmount; on a normal released = 0 datum a full drain
   (requestedAmount === contractAmount, Scala:99 → no continuing legs) with the
   signature (Scala:74-77) and accounting (Scala:83-97) satisfied is genuinely
   source-accepted at t = startTimestamp while this artifact rejects every
   `From ≤ StartTimestamp` — the revised record is now a complete, correct
   enumeration. `released ≥ 0` is maintained by the continuation leg (Scala:113-116
   pins `contractOutput.value === ownInput.value − lovelace(requestedAmount)`, so
   released' = released + requestedAmount). Clause body unchanged:
   `From > StartTimestamp` stands (CLG-16 sanctioned spelling; CU-041
   `.clog:92-93` re-verified this session: `tx_validity_start(TxInfo, From),` /
   `From > LockUntil.`).
2. **R1-F2 (blocking, class 5) — APPLIED EXACTLY.** Artifact:11 now reads
   `% lane: w1-cu-042-cardalog` (was `w1-cc-0042-cardalog`), matching
   coverage.jsonl:108's `lane` field for this artifact and CLG-19(2).
3. **R1-F3 (minor, class 1) — APPLIED EXACTLY.** LIMITATIONS.md cardalog gains the
   three explicit entries at :49 (own-input location by txOutRef + address read,
   lines 53-54), :50 (own-output collection by credential, line 66), :51
   (full-vs-partial branch `requestedAmount === contractAmount`, line 99) — the
   exact wording the round-1 dossier prescribed — mirrored in the artifact gap
   paragraph at artifact:77-84. All three source citations verified against the
   Scala.

No other content changes: every other hunk in the diff is context. The clause
(module directive through final period) is byte-identical to the round-1-reviewed
bytes. VERIFICATION.md was regenerated (date line and the cardalog diagnostic line
102:59 → 121:59, tracking the header growth — correct, see class 6).

## Class scores

### 1. Fidelity — PASS

Leg-by-leg re-trace of the pinned Scala against artifact + LIMITATIONS (source line
numbers re-verified by reading the file in full): spend purpose (Scala:41) →
`spending_script/2` head + `% purpose: spending` (never swapped); datum presence
getOrFail (47) → `just(...)` head, Nothing fails the head match (CLG-03); Config 4
fields in source declaration order (14-20) → `vesting_config(Beneficiary,
StartTimestamp, _Duration, _InitialAmount)` (artifact:136-137); Action decode
(23, 49), requestedAmount > 0 (51), own-input location (53-54), double-satisfaction
guard (59-62), contractAmount lovelace (64), own-outputs collection (66),
released/availableAmount + cap (70-72, 78-81), beneficiary ada accounting (83-97),
full-vs-partial branch (99), continuing legs (101, 105-108, 110-116, 118-121),
linearVesting (124-131), error strings (134-144) — each either expressed or recorded
as an expressibility gap with an exact citation (artifact:27-87; LIMITATIONS cardalog
:43-56). The revised derivation lemma (artifact:33-56) is accurate for both duration
signs (proved above); the net acceptance relation "neither weaker nor stronger"
(artifact:89-100, LIMITATIONS :56) is direction-correct with the two-corner
enumeration: weaker on the post-start class (no amount cap / single-input guard /
beneficiary accounting / continuation pins), stronger on the pre-start class (the
two source-accepted corners rejected). No silent simplification; no policy-bearing
binding to an underscore (_Duration/_InitialAmount feed only the recorded
inexpressible arithmetic, artifact:84-87).

### 2. Surface legality — PASS

Form-by-form, judged by sanction (rubric §5), not route acceptance: percent comments
only (CLG-01); provenance block first, one `%` line each (artifact:1-12);
`:- module(cu042_cardano_foundation_template_vesting_scal, [vesting_withdraw/1]).` =
fixture:1 shape, module name = the unit's lowercase snake identifier (CLG-02);
`:- use_module(cardano_plutus_v3).` fixture:2; `:- use_module(vesting_config_v1).`
occupies the fixture:3 datum-module slot — unresolvable schema products are the
CLG-15 recorded pending-route row, disclosed at artifact:109-119 and LIMITATIONS :54;
`:- plutus(v3).` fixture:5; `:- export_validator(vesting_withdraw/1).` fixture:6
(CLG-03); `:- traversal_bound(tx_signer/2, signatories_of(1)).` fixture:7 (CLG-13 —
the used relation, declared once; authority: unknown/duplicate/unused/contradictory
bounds are located errors); nested head `script_context/3` + `spending_script/2` +
`just/1` + `vesting_config/4` = fixture:10-17 shape (CLG-04; authority "Common FC01
validation profile": context tag 0/arity 3, Spending 1/2, any Data as the unused
redeemer, ignored positions checked completely); named ignores `_Redeemer`,
`_TxOutRef`, `_Duration`, `_InitialAmount` each occurring exactly once, no
underscore reuse (CLG-05); body = imported `tx_signer/2` (CLG-06, fixture:18),
`tx_validity_start/2` read then one comparison with both sides ground (CLG-07
order), strict `>` — the CLG-16 sanctioned spelling for a strict source fence;
single clause, conjunction, final period — inside the authority's ordinary-Prolog
form list. No cut, disjunction, if-then-else, negation, aggregates, findall/forall,
Mercury declarations, dossier draft forms, foreign-language spellings, or embedded
UPLC (CLG-08/12/15). Phase 8 authority re-extracted this session confirms each form
(locked CardaLog fixture block; "tx_validity_start/2 … the same closed t and open
t + 1 rules"; "A closed lower bound t yields t; an open lower bound yields
t + 1 millisecond").

### 3. Idiomaticity — PASS

Reads as the locked fixture with the accepted CU-041 exemplar's header discipline
(derivation prose in the `%` block, per-leg source citations, net-relation
paragraph, datum-module disclosure, LD-D1 boundary note). Predicate named for the
policy (`vesting_withdraw`, CLG-14); head layout and argument indentation mirror
fixture:10-17; the single explanatory clause comment (artifact:129-130) mirrors
fixture:9. No non-idiomatic-but-legal construct requiring a rewrite.

### 4. Honesty — PASS (audited; companion claims credited as proof nowhere)

- VERIFICATION.md cardalog block (command `dune exec cardalog -- check`, exit 1,
  mechanical state parse-rejected-route-prelock, diagnostic at 121:59) reproduced
  **byte-exactly** by my own run this session (class 6 below).
- coverage.jsonl:108 for this artifact (matched on artifact path): artifact_sha256
  `b06186cf…`, baseline_pin `2c2700dcc…`, lane `w1-cu-042-cardalog`, parse_exit 1,
  parse_state parse-rejected-route-prelock, diagnostic — all match the file and my
  run; `revision: w1-r1-revise (2026-09-23)`; `review: REVISE (W1 round 1) —
  corrections applied; round-2 re-review queued`.
- SOURCE.md fields tested: row CC-0042, repo/pin/path, source sha256 (recomputed),
  license MIT (catalogue-map.jsonl:42 `"license": "MIT"`), purpose spending
  (corpus catalogue row CC-0042 "Script purpose: Spending"; Scala:41) — all verified.
- LIMITATIONS cardalog re-audited entry-by-entry (:43-56): every gap record tracks a
  real source leg; the two round-1 record defects are fixed; the four
  reviewer-directed uncertainties remain genuine and correctly scoped (uncertainty 1
  — getValidityStartTime bound normalization — is indeed undecidable from the pinned
  corpus: only the validator and offchain drivers are pinned there).
- No fabricated data, no overstated fidelity, nothing credited from the self-report.

### 5. License/provenance — PASS

Header (artifact:1-12) carries: unit-id, corpus-row CC-0042, source-repo
cardano-foundation/cardano-templates, source-commit cbc86fc5…, source-path,
source-sha256 (recomputed; equal to catalogue-map.jsonl:42 / units.jsonl:37 /
SOURCE.md:9), license MIT, purpose spending, base-commit 2c2700dcc… (verified
present), date 2026-09-22, lane, reviewer token. **R1-F2 discharged:**
`% lane: w1-cu-042-cardalog` now matches coverage.jsonl:108 (CLG-19(2)). **Reviewer
token `queued (a senior review is pending)` is the correct state:** per CLG-19(1)
the field is written `queued` by lanes and filled ONLY by the controller after
ACCEPT (A11/A12), never self-filled; round 1 ended REVISE, so the artifact has not
been accepted and must not carry a reviewer id — a revise lane writing one would
have violated the law. MIT is the row-of-record license; no GPL/AGPL concern.

### 6. Parse evidence — PASS, reproduced this session

My run from `/Users/angerman/Projects/zw3rk/cabol` (no build performed; binary used
as found at `_build/install/default/bin/cardalog`, a symlink to
`../../../default/src/cardalog/cardalog_main.exe`, present):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.clog:121:59-121:59: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md's regenerated cardalog block (exit 1, state
parse-rejected-route-prelock, diagnostic 121:59) and to coverage.jsonl:108.
Location check: artifact line 121 is the module directive
`:- module(cu042_cardano_foundation_template_vesting_scal, [vesting_withdraw/1]).`
and column 59 is exactly the export-list `[` (verified with
`awk 'NR==121' … | cut -c55-63` → `al, [vest`). The binary tracks the moved line
(round-1 file: 102:59; revised file: 121:59) — no stale-executable symptom.
HARNESS.md:74 records the same baseline rejection for the locked fixture itself
(`exit 1, CLOG-LC2-E-PARSE … 1:33 invalid character '['`; fixture sha256
re-verified `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` =
cardalog.md's quote and manifest pin). The rejection is the pre-lock route rejecting
a sanctioned locked-surface form: A6 evidence, not a defect.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the
artifact uses is sanctioned by the locked fixture / Phase 8 authority / style guide
(class-2 enumeration); the only unresolvable dependency (schema/datum modules) is
the CLG-15 recorded pending-route row, disclosed in the artifact header and
LIMITATIONS. (b) The parse failure was reproduced by me and is logged in
VERIFICATION.md and coverage.jsonl. Nothing unsanctioned caused the rejection; the
artifact was not weakened to satisfy the pre-lock route.

## Findings summary

None. All three round-1 findings (R1-F1, R1-F2, R1-F3) are discharged exactly; no
new blocking or quality finding in this final round.

## Non-blocking observations (no correction required; carried from round 1 where noted)

- **O4 (carried):** LIMITATIONS cardalog uncertainty 2 cites CLG-18 for posture
  reconciliation; the posture ladder is CLG-17 (CLG-18 is row-subject selection,
  which does carry controller reconciliation across a unit's languages). Citation
  nit only; round 1 classed it non-blocking and required no fix.
- **O2 (carried):** header `% date: 2026-09-22` (ask-pinned, uniform across the
  wave) vs SOURCE.md "Translation date: 2026-09-23" — controller-side assembly
  variance, not an artifact defect.
- **O3 (carried, controller-side):** units.jsonl:37 note ("PILOT-SUITABLE: Scalus
  twin of CC-0041, same semantics…") and W1-selection.md call CU-042 the Scalus
  twin of CC-0041 with the same semantics — contradicted by the hash-verified
  source (no clawback; linear schedule, redeemer amount, double-satisfaction guard,
  beneficiary accounting, continuing-output legs). The artifact translated the real
  pinned file; the registry notes remain the controller's to fix.
- **Replaced dossier files:** this directory previously held a round-2 REVIEW.md/
  SHA256SUMS naming qwen3.8-max as reviewer (quota-exhausted provider for this
  window) — replaced by this pair; see the provenance disclosure above.

## Checks run (this session)

1. `shasum -a 256` artifact → `b06186cf…` (matches ask, coverage.jsonl:108, VERIFICATION.md).
2. `shasum -a 256` pinned Scala → `3112661a…` (matches ask/catalogue-map.jsonl:42/units.jsonl:37/SOURCE.md:9/header); source read **in full** (146 lines).
3. Artifact read in full (142 lines); SOURCE.md, LIMITATIONS.md, VERIFICATION.md read in full.
4. Round-1 correction audit: `git show 6697c680e:<artifact> | shasum -a 256` = round-1 pin `855c606b…`; `git show fccd5ef18:<artifact> | shasum -a 256` = current `b06186cf…`; `git log --follow` = exactly the two expected commits; `git diff 6697c680e HEAD -- <unit dir>` read hunk-by-hunk against R1-F1/F2/F3; `git status --porcelain <unit dir>` empty.
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE … 121:59-121:59: invalid character '['` — byte-identical reproduction of the recorded gate; `awk 'NR==121' … | cut -c55-63` confirms col 59 = the export-list `[`.
6. Authorities: `sections/cardalog.md` read in full (sha256 `f1a90c6b…`, unchanged from round 1); locked fixture re-hashed `a806be07…` (= cardalog.md quote + manifest pin); REVIEW-RUBRIC.md re-hashed `cf881b7a…` (unchanged); Phase 8 authority text-extracted around tx_validity_start / open lower bound / signatories_of / semidet / export_validator / traversal_bound / ordinary-Prolog-form / FC01 validation profile; canonical FC00–FC07 directories present; FC01 claim.clog read.
7. Ledgers (read-only): review-log.jsonl (200 lines; CU-042×cardalog w1-r1 REVISE row at :138, reviewer qwen3.8-max; no w1-r2 row yet); coverage.jsonl:108 (hash/lane/exit/diagnostic/revision all match); catalogue-map.jsonl:42 (license MIT, category, title); units.jsonl:37; corpus catalogue row CC-0042 (purpose Spending) read from the corpus root.
8. CU-041 `.clog`:92-93 strict-spelling precedent re-verified.
9. Revised derivation re-proved against Scala:124-131 arm-by-arm (both duration signs) and the released ≥ 0 invariant against Scala:113-116; header-citation sample re-checked against the in-full-read Scala.
10. `git diff --stat 6697c680e HEAD -- <unit dir>`: scope = .clog + LIMITATIONS.md + VERIFICATION.md (+ sibling .abas, out of scope); SOURCE.md unchanged. `git log -1 2c2700dcc` verifies the base commit (2026-09-18).

## NOT checked / out of scope

- No `dune build`, no `make`, no test suite (prohibited by the ask); the cardalog binary was used as found and tracked the revised file's line numbers (no staleness symptom), but its build freshness was not independently verified.
- No corpus code executed; corpus root touched read-only.
- Sibling-language artifacts (.abas/.cabol/.karda/.pascard) not scored (separate reviews); the `.abas` diff was seen only as an out-of-scope change notice.
- Scalus library semantics (getValidityStartTime bound normalization, findOwnInputsByCredential, case-class FromData encodings) not verifiable from the pinned corpus — the artifact/LIMITATIONS flag the same undecidability rather than asserting an unverified reading.
- Upstream GitHub commit `cbc86fc5…` not re-fetched (corpus root is the source of record per the ask; its file hash matches all ledgers).
- VERIFICATION.md rows for the other four languages not reproduced (only the cardalog gate is in my ask).
- Phase 8 authority read via targeted text extraction, not cover-to-cover.

## Disposition

ACCEPT, round 2 (final; the ≤2-revise-rounds law is satisfied with one revise round
used). The controller records the artifact as **accepted-pending-route**
(a6_confirmed = true; the route exits 1 at the base-commit pin on the fixture-locked
export-list bracket). Clause code is unchanged from the round-1-reviewed bytes; all
corrections were record/header edits, exactly as the round-1 dossier prescribed.

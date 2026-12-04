# Senior review — W6 round 1 — CU-174-marlowe-example-escrow-with-collateral x cardalog

- **Verdict: ACCEPT** (a6_confirmed = true; record as accepted-pending-route — the
  pre-lock check route rejects the locked surface, reproduced below)
- **Reviewer:** GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30.
  Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.clog
  (sha256 3f20e203f2f68963fcbac9706e4d5c40c41093b99b18f8f598937708fa711710, verified)
- **Corpus row:** CC-0174, Escrow, Apache-2.0. Source:
  marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml at
  marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f
  (sha256 4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe, verified;
  read IN FULL, 328 lines).
- **Rubric:** lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md
  (six classes). Bias control honored: no translator self-report requested or
  reconstructed; SOURCE.md/LIMITATIONS.md audited against reality, none credited
  as proof.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `3f20e203f2f68963fcbac9706e4d5c40c41093b99b18f8f598937708fa711710`
   (matches the ask) and corpus source → `4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe`
   (matches the ask and the artifact header line 6).
2. Parse gate, exactly as the ask names it:
   `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.clog`
   → exit 1, first diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: .../CU-174-marlowe-example-escrow-with-collateral.clog:353:11-353:11: invalid character '['`.
   This reproduces VERIFICATION.md's recorded exit 1 / `parse-rejected-route-prelock` /
   diagnostic prefix exactly. The rejected `[` at clog:353 is the module export-list
   bracket of `:- module(cu174_..., [...])` — the identical locked-form class the
   style guide records for the byte-locked fixture itself (sections/cardalog.md:26:
   fixture rejected `1:33-1:33: invalid character '['`; HARNESS.md baseline
   2026-09-22). Evidence of locked-surface use, not a defect.
3. Semantics.hs citations at the row pin
   (`marlowe/src/Language/Marlowe/Core/V1/Semantics.hs` of 99f432d8ef9d), by grep -n:
   `endTime < timeout` at 623 (header cites 620-624 ✓), `timeout <= startTime` at 627
   (cites 627-628 ✓), `AmbiguousTimeIntervalReductionError` at 630 (cites :630 ✓),
   `applyAction` EQUAL deposit match `accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount == ...`
   at 685 (cites 684-685 ✓), choice match `choId1 == choId2 && inBounds choice bounds`
   at 696 (cites 695-696 ✓), `applyInput` at 736-738 (cites 736-738 ✓). All exact.
4. yaml line-cite audit: ~40 header citations spot-verified against the source read
   in full — stage/case/pay/timeout/mint/driver ranges all exact (e.g. bounds [0,0]
   at :75-76, [1,1] at :84-85/:104-105, [0,0] at :113-114; deposits :43/:54/:65;
   timeouts :140/:142/:144/:146/:148; pays :91-99, :120-128, :130-138; Mint :25-32;
   Prepare ops :177-190/:204-217/:231-244/:258-268/:282-292; Withdraw :306/:318;
   CheckBalance blocks :194-200/:221-227/:248-254/:304-314/:316-326).
5. Source-side claim greps on the yaml: zero hits for
   `pkh|pubkey|public_key|signature|signer` (header "no pkh exists anywhere in the
   yaml" — true); zero `notify` (header "no notify arm" — true); 7 `- case:` blocks,
   4 `choose_between` (3 deposits + 4 choices = the seven-input alphabet — true).
6. Artifact clause inventory (grep): 7 validator clauses (`^escrow_with_collateral_spend(`),
   7 tag facts (tags 0-6), 7 selector clauses, 13 carrier predicates with **zero**
   defining clauses (loop-verified per predicate name); `tx_signer` appears only in
   `%` comments (clog:153,329) — no clause calls it, so the omitted `traversal_bound/2`
   is correct (LD-D2: an unused bound is a located error; accepted CU-145 precedent,
   CU-145.clog:137-144). No non-ASCII, no tabs (LC_ALL=C grep `[^ -~]` empty).
7. Forbidden-form grep outside comments
   (`->|;|!|once|findall|forall|bagof|setof|\+|not(|assert|retract|call(|=..`):
   no hits — CLG-08's ordinary-Prolog form list respected.
8. Phase 8 authority LD-D3 verbatim check (PHASE8-DESIGN-ACTIONS.html): "Use
   Prolog-shaped directives. Do not import Mercury declaration syntax ... in and out
   describe argument instantiation. det, semidet, multi, and nondet describe result
   count. `:- predicate(tx_signer_candidate/2). :- argument(tx_signer_candidate/2, 1, tx_info, in). :- argument(...`"
   — the artifact's `:- predicate/argument/determinism` block (clog:366-446) uses
   exactly these sanctioned shapes, types (`tx_info`, `integer`) and vocabulary.
9. Precedent/consistency: CU-145 cardalog (W4-r1 ACCEPT, a6_confirmed=true,
   reviews/w4-r1/CU-145-...-cardalog/REVIEW.md) is a structural twin (same header
   anatomy, LD-D3 block, tag facts + selectors over `tx_redeemer_constr/1`,
   no-clause `tx_info` carriers, spelled fence, nullary datum atoms
   `just(multisig_state_holding)`, net-acceptance sentence). W6 sibling cardalogs
   CU-169/170/171/172 carry the same no-close-constructor / fence-edge /
   source-own-strict / off-chain-scope conventions CU-174's header cites (grep hits
   at CU-170.clog:78,110,139,153). Lane ids `w6-cu-NNN-cardalog` wave-consistent
   (grep) and match accepted `w4-cu-0145-cardalog` precedent form. Datum module
   `escrow_collateral_state_v1` unique among actual imports corpus-wide (only
   CU-175 mentions it, in a comment naming it as CU-174's distinct module).
10. W6 registry note verified: waves/W6-selection.md:15,23 ("Marlowe contracts are
    labelled model-translation tracks"), row 174 at its table (:37) — the header's
    model-translation framing is the wave's own registry language.

## Class 1 — Fidelity: PASS

The declared subject (CLG-18, header clog:50-69) is the Initialize block's embedded
Marlowe contract (yaml:38-149), the row's only on-chain policy; the driver ops are
disclosed off-chain scope, consistent with the unit's adabasic and karda siblings
(same subject) and the W6 ask's model-translation framing. Every policy-bearing
element of the contract is traceable:

- **Five nested When stages** → five datum states in evaluation order
  (awaiting_seller_collateral=Constr 0 ↔ when :39; awaiting_buyer_collateral=1 ↔ :50;
  awaiting_purchase=2 ↔ :61; awaiting_resolution=3 ↔ :72; dispute_window=4 ↔ :101),
  each validator clause dispatching in its correct state (clog:500-625).
- **Seven cases** → tags 0-6 in source-appearance order (clog:454-460), matching
  the case census (3 deposits + 4 choices).
- **Three pay legs** with exact amounts/parties carried and narrated: 50000000
  seller→buyer ACCOUNT internal ledger move (yaml:91-99 → price_moved_to_buyer);
  10000000 + 10000000 seller/buyer ACCOUNT → mediator PARTY (yaml:120-138 →
  mediator_paid_both_collaterals); close payouts (accounts_paid_out).
- **All five timeout literals** spelled as strict fences with correct stage mapping
  (< 1929587625000 :148 stage-1; < 1961123625000 :146 stage-2; < 1992659625000 :144
  stage-3; < 2024195625000 :142 both stage-4 legs; < 2055731625000 :140 both stage-5
  legs — clog:509,529,548,567,586,605,623). Strict `<` is the source's own
  applicability direction (pinned Semantics.hs:623 `endTime < timeout`; CLG-16
  by-source rule — no vodka/opshin helper involved), with the lower-bound-view edge
  class honestly disclosed (clog:179-193) rather than silently resolved.
- **Every timeout continuation = close** recorded (clog:288-293); no close tag
  invented (LIMITATIONS bullet 5, mechanically true — only tags 0-6 exist).
- **No silent simplification**: each inexpressible check (role-token authorization,
  deposit custody, relocks, internal pay, role-keyed payouts) has a named no-clause
  carrier and a LIMITATIONS bullet; the redeemer-tag ABI deviation (payload channel
  absent; multi-input applies unrepresentable) is disclosed in header
  (clog:110-146) and LIMITATIONS (bullet 3). Net acceptance relation stated:
  strictly stronger (rejects every context), not deployable in the source's place —
  mechanically true (check 6: 13 carriers, zero defining clauses).
- The source's own final-comment narration slip (:320 names the seller; :322-326
  checks Buyer at 82) is disclosed verbatim (clog:305-309) — verified true.

## Class 2 — Surface legality: PASS

Every form is sanctioned by the locked fixture, the Phase 8 authority, or the style
guide: `%` comments (CLG-01); `:- module(snake_name, [entry/1]).` + two `use_module`
+ `plutus(v3)` + `export_validator/1` skeleton (CLG-02, fixture:1-6); deep
`script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(...)))` head
patterns (CLG-04, fixture:10-17); named single-use ignores (CLG-05);
`tx_validity_start/2` + one grounded comparison (CLG-07); tag facts + selectors over
`tx_redeemer_constr/1` per the FC05/FC06 idiom (CLG-08/09, FC05 dispatch.clog:17-23);
LD-D3 Prolog-shaped directives (CLG-12, authority text verified verbatim — check 8);
no aggregates, no invented accessors, no fabricated literals (no pkh exists in the
source and none invented — CLG-10/CLG-19.3); lane-declared datum module named as a
locked-surface import pending resolvable products (CLG-15 last row → A6, recorded in
LIMITATIONS). No forbidden Prolog forms (check 7). Cross-language leakage: none.
Route rejection stems from the sanctioned module-`[` form (check 2), so the A5/A6
posture is correct, not a legality defect.

## Class 3 — Idiomaticity: PASS (one non-blocking companion observation)

The artifact reads exactly like the accepted CU-145 precedent (same anatomy and
naming discipline; policy-descriptive snake_case per CLG-14; per-leg comments citing
source lines). Observation, not a scored artifact defect: style-guide CLG-12 asks
that the supplemental-directive note be carried "in LIMITATIONS.md when used";
CU-174 carries it in the artifact header (clog:337-339, same as accepted
CU-145.clog:163-165) but the controller-assembled LIMITATIONS.md cardalog section
omits the LD-D3 line that CU-145's unit carried (CU-145 LIMITATIONS:92). All four
W6 cardalog siblings share the omission (verified by grep), i.e. a wave-wide
companion-assembly pattern, and the operational substance (accepted-pending-route
per A6) is present in LIMITATIONS bullet 7. Suggested controller follow-up (no
artifact revise): add the LD-D3/CLG-12 line to the cardalog sections when landing
the wave, for parity with CU-145.

## Class 4 — Honesty: PASS

Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim audited true: both
sha256s (check 1); all six Semantics.hs citations exact (check 3); the yaml line
citations exact (check 4); "no pkh anywhere"/"no notify arm"/seven-case census
(check 5); 13 carriers with zero defining clauses and the resulting rejects-everything
net relation (check 6); `tx_output/2` pkh-keyed-only claim matches the pre-lock
attestation (FC05 dispatch.clog: `pred tx_output(payment_key_hash::out, integer::out)`);
datum-name uniqueness (check 9); "never exercised by the driver" for
everything-alright/seller-confirm is true (the driver's five Prepare inputs are the
three deposits and report/dispute — yaml:179-186,205-213,233-240,260-264,284-288).
The narration-slip disclosure is accurate. No overstated fidelity, no fake
verification data found.

## Class 5 — License/provenance: PASS

Header (clog:1-12) carries all required fields, each verified against the ask: unit
id, corpus row CC-0174, repo marlowe-lang/marlowe-cardano, pin
99f432d8ef9dbd1b52b7fa089254de15913b490f, path, source sha256 (recomputed, matches),
license Apache-2.0 (matches the corpus row), base commit 2c2700dcc4b9..., date
2026-09-30, lane w6-cu-174-cardalog (wave-consistent; accepted CU-145 precedent
form), reviewer `queued (a senior review is pending; you never self-accept)` —
correct for a first-round artifact (no earlier review round on this artifact; form
identical to accepted CU-145).

## Class 6 — Parse evidence: PASS

VERIFICATION.md (cardalog section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic; I reproduced the gate myself
(check 2) with identical exit and diagnostic (the recorded line is the truncated
prefix of my reproduced output, matching the ask's expected form). Logged and
reproduced → A5/A6 satisfied.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form used is sanctioned (fixture /
Phase 8 LD-D1-D-D4 / style guide CLG-01..CLG-19; verified checks 2,7,8,9); (b) the
parse failure is reproduced by me and logged in VERIFICATION.md. The artifact is
recordable as accepted-pending-route.

## What I did NOT check

- I did not run `dune build`/`make` or any compiler beyond the prebuilt
  `_build/install/default/bin/cardalog check` route named by the ask (per the ask's
  no-build law; the binary existed and ran — no stale-executable finding).
- I did not verify the artifact against a resolving `escrow_collateral_state_v1`
  datum module — no such product exists at the base commit by design (CLG-15 last
  row, A6 pending-route); the five stage constructors are lane-declared and their
  source mapping is audited textually only.
- I did not review the unit's non-cardalog artifacts (cabol/pascard/adabasic/karda)
  beyond using adabasic/karda SOURCE.md purpose lines as subject-selection
  consistency evidence; those artifacts have their own reviewers.
- I did not credit any SOURCE.md/LIMITATIONS.md/VERIFICATION.md statement as proof;
  each credited fact was re-derived in this session (checks 1-10).
- Campaign ledgers (coverage.jsonl / units.jsonl / review-log.jsonl) were not
  present at the corpus-translation directory for independent consultation of CU-174
  status; precedent status was taken from the reviews/w4-r1 dossier of CU-145
  cardalog (read) and the ask's own statement that W6 is round 1.

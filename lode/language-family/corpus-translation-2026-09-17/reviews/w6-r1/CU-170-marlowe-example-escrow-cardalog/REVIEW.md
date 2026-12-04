# Senior review — W6 round 1 — CU-170-marlowe-example-escrow x cardalog

- **Verdict: ACCEPT** (a6_confirmed = true; record as accepted-pending-route — the
  pre-lock check route rejects the locked `module/2` export-list form, reproduced
  and logged below)
- **Reviewer:** GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
  Date 2026-09-30. Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  W6 review round 1 (campaign plan T-21).
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.clog
- **Corpus row:** CC-0170 (Marlowe example — Escrow), Apache-2.0, repo
  marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  path marlowe-cli/test/inline/role-based/cli/escrow.yaml
- **Rubric:** lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md
  (six classes). Bias control honored: no translator self-report requested or
  reconstructed; the unit's SOURCE.md/LIMITATIONS.md claims were audited against
  reality and none was credited as proof.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `d74f2ca206e349caf845817db86cb61305237cebc19ca8f78adb5afedfbba91e`
   (matches the ask). `shasum -a 256` corpus source →
   `5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc` (matches the
   ask and the artifact header line 6). Source read IN FULL (232 lines); artifact
   read IN FULL (557 lines).
2. `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.clog`
   → exit 1, first diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.clog:286:41-286:41: invalid character '['`
   — matches VERIFICATION.md's recorded exit/mechanical state/diagnostic
   (`286:41-286:41: inva…` truncation) exactly. Line 286 col 41 is the `[` of the
   locked `:- module(cu170_marlowe_example_escrow, [escrow_spend/1]).` export
   list — the identical rejection class the locked fixture itself takes
   (`test/family/locked_fc01/family_vesting_claim.clog:1` has the same form;
   HARNESS.md baseline 2026-09-22 records the fixture's own `1:33 … invalid
   character '['`). No dune build or make was run (ask forbids); the existing
   binary ran as-is.
3. Marlowe V1 semantics citations verified read-only in the pinned repo
   (`marlowe/src/Language/Marlowe/Core/V1/Semantics.hs` at 99f432d8ef9d):
   `:623 if endTime < timeout` (artifact cites :620-625 — When gate holds cases
   applicable), `:627 if timeout <= startTime` (cites :627-629 — continuation
   replaces cases), `:630` AmbiguousTimeIntervalReductionError, `:733
   applyCases _ _ _ [] = ApplyNoMatchError`, `:737-738 applyInput … (When cases
   _ _) … / applyInput _ _ _ _ = ApplyNoMatchError`, `:290 | ApplyNoMatchError`.
   All exact.
4. Source line citations spot-checked exhaustively against escrow.yaml (see
   fidelity below); `grep -c notify` on the yaml → 0 (no Notify case exists, so
   the artifact's seven-input alphabet — 1 deposit + 6 choices — is complete).
5. Forbidden-form sweep: `grep -nE '(->|;|!|findall|forall|bagof|setof|\\\+|not\(|assert|retract|call\(|=\.\.|/\*|#)'`
   over the artifact with `%`-comment lines excluded → no hits in code. Only `%`
   comments are used (CLG-01).
6. Precedent/status checks: `% lane:` lines compared across accepted cardalog
   artifacts (CU-145 w4, CU-204 w1, CU-212 w2, CU-214 w5) → `w6-cu-170-cardalog`
   matches the realized campaign convention; `% reviewer: queued (…)` matches the
   accepted-artifact convention verbatim and is correct for a round-1 artifact
   (no earlier review round). CU-145 cardalog review verdict confirmed ACCEPT
   (reviews/w4-r1/CU-145-…-cardalog/REVIEW.md:3-4) — its clauseless-carrier /
   tag-directive / no-traversal_bound conventions are the accepted precedent this
   artifact extends. Datum-module name uniqueness: `grep -rn escrow_state_v1
   examples/corpus-idiomatic/` → only CU-170 declares/uses it (three other W6
   headers mention it only in their own name-distinctness notes). Cross-sibling
   claim: the unit's pascard header (pascard artifact :30-40) pins the identical
   flat source-appearance input enumeration — the cardalog header's "the same
   enumeration the unit's pascard sibling pins" is true.

## Class 1 — Fidelity (blocking): PASS

The source's on-chain subject is the Initialize `when` block (escrow.yaml:40-136);
the driver ops are off-chain choreography. Per the ask's W6 note, fidelity is
judged against the pinned Marlowe V1 semantics and the unit's declared CLG-18
subject selection — both honored:

- **All seven input cases present with correct owners and stage assignment.**
  Deposit Constr 0 (yaml :42-50, Buyer→Seller account), everything-is-alright
  Constr 1 (:53-61, Buyer, [0,0] → close), report-problem Constr 2 (:62-70,
  Buyer, [1,1] → internal pay :71-79 → stage 3), seller confirm Constr 3
  (:82-90, Seller, [1,1] → close), dispute Constr 4 (:91-99, Seller, [0,0] →
  stage 4), dismiss-claim Constr 5 (:101-108, Mediator, [0,0] → pay buyer
  account → seller party :109-119 → close), mediator confirm Constr 6
  (:120-128, Mediator, [1,1] → close). Artifact clauses at .clog:434-557 map
  each tag to its own stage datum (awaiting_deposit / awaiting_resolution /
  dispute_window / arbitration), matching the four nested whens (yaml :41, :52,
  :81, :100). The two same-named "Confirm problem" choices get owner-prefixed
  predicates and distinct tags, disclosed (.clog:101-104).
- **All four timeout literals exact and correctly assigned per stage.**
  The yaml's nesting closes inside-out: when#4 timeout :129 (2024195625000),
  when#3 :131 (1992659625000), when#2 :133 (1961123625000), when#1 :135
  (1929587625000); the artifact's fences are From < 1929587625000 (deposit,
  .clog:443), From < 1961123625000 (both stage-2 legs, :462/:481), From <
  1992659625000 (both stage-3 legs, :500/:518), From < 2024195625000 (both
  stage-4 legs, :537/:555). Every timeout_continuation is close (yaml
  :130/:132/:134/:136) and no accepting close clause or close tag is invented
  (.clog:233-242) — the yaml pins no redeemer form for a timeout close (no op
  exercises one; the two Prepare ops are :164-177 and :191-202).
- **Custody-flow reasoning is correct per Marlowe semantics.** Close refunds
  accounts to owners: everything-is-alright closes with the price in the seller
  account → `seller_account_paid_out` (.clog:185-186, driver :221-223 cited);
  seller-confirm and mediator-confirm close with the price in the buyer account
  (moved by report-problem's internal pay) → shared `buyer_account_paid_out`
  (.clog:204-206, :230-231); dismiss-claim pays the buyer account to the seller
  party in the applying tx → `seller_party_paid_price` (.clog:221-222).
- **Fence direction is the source's own**, per the When gate verified at
  Semantics.hs:623/:627 (cases applicable while endTime < timeout), spelled over
  the attested lower-bound view tx_validity_start/2 with the interval-edge
  residual (endTime vs startTime) disclosed rather than silently resolved
  (.clog:144-156) — the CU-204 source-own-strict precedent class.
- **No silent simplification.** Role-token custody authorization, deposit/output
  value reads (the 50000000 ada amount and "" "" token pair are recorded as
  constants in the header, .clog:20-21, :167-168), redeemer payload channel,
  own-output relock, and the payout-script distribution all ride declared
  clauseless carriers (.clog:299-379) — every gap has a named carrier and a
  header record. Purpose stays spending; the Mint op's delegation to the CLI's
  one-time mint (no policy content in the yaml) and the payout script's
  out-of-row checks are disclosed subject selections (.clog:44-57), consistent
  with all five siblings per SOURCE.md and the pascard header read this session.

## Class 2 — Surface legality (blocking): PASS

Every form is sanctioned; A6 governs the route rejection.

- Locked-fixture forms: `module/2` with export list (.clog:286, fixture:1),
  `use_module(cardano_plutus_v3)` (:287, fixture:2), per-contract datum module
  `use_module(escrow_state_v1)` (:288, fixture:3 pattern `vesting_datum_v1`),
  `plutus(v3)` (:290, fixture:5), `export_validator(escrow_spend/1)` (:291,
  fixture:6), deep head pattern `script_context(TxInfo, _Redeemer,
  spending_script(_TxOutRef, just(…)))` (:434-439 etc., fixture:10-17), named
  underscore ignores used once per clause (CLG-05), `tx_validity_start/2` +
  one grounded comparison (:442-443, fixture:19-20, CLG-07).
- Authority-sanctioned supplemental: LD-D3 Prolog-shaped `:- predicate/argument/
  determinism` declarations (:299-379) — CLG-12 supplemental, noted in the header
  (.clog:274-275); pre-lock-attested FC05/FC06 dispatch idiom `tx_redeemer_constr/1`
  + tag facts (:388-422, CLG-08/CLG-09, pending-route per CLG-15).
- `traversal_bound/2` omitted with recorded LD-D2 reasoning (no tx_signer/2 goal
  exists; an unused bound is a located error) — the accepted CU-145 precedent's
  exact posture (CU-145 LIMITATIONS cardalog section, read this session).
- Datum module is a lane-declared product module pending resolvable schema
  products — exactly CLG-15's product-schema-modules row → A6.
- No invented syntax, no Mercury forms, no cross-language leakage, no
  `/* */`/`#` comments; forbidden-form grep clean (check 5).

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical dispatch family: locked skeleton, policy-descriptive
snake_case naming (`escrow_spend`, `selected_dismiss_claim`,
`arbitration_stage_relocked`), one clause per case, tag facts, header
provenance block first with the FC05-style technical explanation (CLG-01/02/14).
Lane id `w6-cu-170-cardalog` and reviewer line match the accepted-artifact
conventions verbatim (check 6). No non-idiomatic-but-legal construct found.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited true: source sha256 (check 1), all yaml line
citations (spot-checked exhaustively — e.g. :46-48 "" token pair, :55-56/:64-65/
:84-85/:93-94/:103-104/:122-123 singleton bounds, :25-32 mint, :38 roleCurrency,
:174-177/:198-201 prepare offsets, :140-146/:181-187/:205-219/:221-231 balance
narrations), all Semantics.hs citations (check 3), the "two Prepare ops each
carry exactly one input" claim (yaml :165-173, :192-197), the pascard-sibling
enumeration claim (check 6), datum-module uniqueness (check 6), and the
mechanical fail-closed/net-relation claim — verified: each of the seven clause
bodies ends in at least one carrier goal (.clog:444-445, :463-464, :482-483,
:501-502, :519-520, :538-539, :556-557) and no carrier has defining clauses, so
`escrow_spend/1` has no solutions for any context; "stronger than the source…
rejects every context including every context the source accepts" is accurate,
and LIMITATIONS.md cardalog states the net relation per CLG-17. The one
disclosure-placement nit is recorded below as non-blocking.

## Class 5 — License/provenance (blocking): PASS

Header block complete and correct: unit id (.clog:1), corpus row CC-0170 (:2),
repo (:3), pinned commit (:4), source path (:5), source sha256 verified (:6),
license Apache-2.0 (:7), purpose spending (:8), base commit 2c2700dcc4b… (:9),
date 2026-09-30 (:10), lane (:11), reviewer `queued (…)` (:12) — correct for a
round-1 artifact that has not been through an earlier review round, matching the
accepted convention verbatim. SOURCE.md carries the same fields.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the cardalog command, exit 1, mechanical state
parse-rejected-route-prelock, and the diagnostic; reproduced this session with
identical exit and diagnostic (check 2). The rejection is the locked `module/2`
export-list `[` — the same class the locked fixture itself takes at 1:33
(HARNESS.md baseline) — so it is evidence of the locked surface, not a defect.

## A6 determination

a6_confirmed = **true**: every locked-surface form the artifact uses is
authority-sanctioned (locked fixture, LD-D3/CLG-12, FC05/FC06 idiom per CLG-08/
09/15), and the parse failure is reproduced and logged (check 2). The artifact
is `accepted-pending-route`.

## Non-blocking observations (no action required on the artifact)

1. CLG-12 asks that the LD-D3 directive-form usage be noted "in LIMITATIONS.md
   when used"; the note lives in the artifact header (.clog:274-275) while the
   controller-assembled LIMITATIONS.md cardalog section defers to the header
   ("Gaps recorded in the header per CLG-15"). The accepted CU-145 precedent
   carried the equivalent detail inside LIMITATIONS.md itself. Substance is
   fully disclosed and findable; recorded here for the controller's mirroring,
   not scored.
2. The artifact anchors several conventions on the same-wave CU-169 cardalog
   (.clog:66, :139, :153), which is itself still in W6 review — not yet an
   accepted precedent. Independently verified here that every one of those
   conventions (stage datum, declined tx_signer relocation, omitted
   traversal_bound, fence-edge disclosure) is sanctioned by the accepted CU-145
   precedent, the style guide, and the locked fixture, so the CU-169 anchoring
   adds no unsupported weight.

## What I did NOT check

- I did not run dune build, make, or any compiler beyond the existing
  `_build/install/default/bin/cardalog` binary (ask forbids builds; the binary
  ran as-is and the named check was executed at full scale).
- I did not review the unit's four sibling artifacts (cabol/pascard/karda/
  adabasic) except where the cardalog header makes cross-sibling claims, which
  I verified (pascard enumeration; SOURCE.md subject consistency). Their
  reviews are separate asks.
- I did not execute any corpus code, and I did not read or reconstruct the
  translator's self-report (bias control); SOURCE.md/LIMITATIONS.md were audited
  as controller assemblies, credited as proof for nothing.
- I did not verify the W6-selection registry (waves/W6-selection.md) itself;
  the ask supplied the row assignment.
- The resolvability of `cardano_plutus_v3`/`escrow_state_v1` as product schema
  modules is not testable at this base commit (CLG-15 records them as pending);
  no attempt was made to resolve them.

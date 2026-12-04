# REVIEW — CU-123-plinth-template-auction × pascard

**VERDICT: ACCEPT** (W2 review round 1 of ≤2; zero blocking findings in all six
rubric classes; the artifact may be recorded **accepted** — clean parse, so
coverage is plain `accepted`, not `accepted-pending-route`)
**a6_confirmed: false** — not applicable: the gate exits clean (0). A6 credits
reproduced rejections of sanctioned locked-surface forms, and there is no
rejection (CU-005 pascard pilot-r2 precedent, same situation, same recording).
**parse_clean_confirmed: true** — reproduced in this session: EXIT=0, first
diagnostic line `name: PlinthTemplateAuction`.

## 0. Reviewer identity (independent — not the author lane)

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Review provider per the user's 2026-09-24 third review-provider
  substitution (CLAUDE.md). Reviewer identity date per the ask: 2026-09-22;
  executed 2026-09-26.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  ancestor of HEAD (`git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
  HEAD `908fdbacc72c54f25a4438a6d71754546eabaf98`).
- Parse-gate binary ↔ baseline pin: `git diff 2c2700dcc…HEAD -- src/pascard`
  is **empty** (no output, exit 0); `src/pascard` last changed in `2a52e488c`
  (2026-09-13 23:49 +0900); the gate binary
  `_build/default/src/pascard/pascard_main.exe` (target of
  `_build/install/default/bin/pascard`) is dated Sep 14 08:44 — post-dates the
  last source change, so the gate binary matches the pinned source (inferred
  from mtimes + empty diff; `dune build`/`make` forbidden by the ask).
- Bias control honored: translator self-report not in repo, not requested, not
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited as
  claims, none credited as proof. The CU-006-pascard w2-r1 sibling review was
  NOT read (same batch); the CU-006 pascard *artifact* was read as a
  style/posture precedent only, as was the accepted CU-005 pascard artifact and
  its pilot-r1/r2 review dossiers (style-guide-cited precedent, plan §10 PAS-16
  through PAS-19 ground).
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.pascard`
  sha256 `b6d2e6ad620cc1612977a1c26e62141eca30f33c5e39d8d9d0b215473abb7fb5` —
  **verified** (`shasum -a 256`, matches the ask).
- Corpus source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plinth-template/af68a89b968f/template/src/AuctionValidator.hs`
  sha256 `c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59` —
  **verified** (matches the ask, the artifact header :7, SOURCE.md :9). Read in
  full (257 lines). Corpus code never executed.
- License: `LICENSE.md` at the pinned checkout root and at `template/LICENSE.md`
  both read — Apache License 2.0, matching the header :8 and the corpus row.

## 1. Class scores (rubric §1)

| Class | Score | Summary |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | Every policy-bearing literal/branch/operator/state transition of the source is translated or carries an exact-cited LIMITATIONS entry; purpose (spending) preserved; redeemer wire order NewBid=0/Payout=1 preserved; net relation stated and independently confirmed strictly weaker. |
| 2 Surface legality (blocking) | **PASS** | Per-form register audit (§2 below): every form sanctioned by PAS-01..PAS-21 + FC00–FC07 + locked fixture + Phase 8; shell 1 (PAS-17) exact; A7 clean; clean parse consistent with route-register sanction, not old-register leakage. |
| 3 Idiomaticity (quality) | **PASS** | Clause-for-clause FC05 idiom; header prose in FC06 documentation style; no rewrite demands. |
| 4 Honesty (blocking) | **PASS** | All testable claims verified true: both sha256s, 13 spot-checked line citations (all exact), VERIFICATION.md parse claim (reproduced exactly), header prose (audited against source), the lane's flagged from/contains uncertainty (adjudicated: lane's inclusive reading is correct). |
| 5 License/provenance (blocking) | **PASS** | All A1 header fields present and correct; `reviewer: queued` correct for round 1 (PAS-21(1)); Apache-2.0 confirmed at the pin. |
| 6 Parse evidence (blocking) | **PASS** | VERIFICATION.md pascard section (exit 0, parsed-clean, `name: PlinthTemplateAuction`) reproduced exactly by this reviewer; gate binary matches pinned source. |

## 2. Per-class evidence

### Class 1 — Fidelity (A2, A9): PASS

Source policy read in full (`AuctionValidator.hs`, 257 lines). Element-by-element
trace (source line → artifact/disposition → recording):

- **Datum `AuctionDatum{adHighestBid :: Maybe Bid}` (:65)** → flattened to the
  always-present with-bid record (`seller`, `highest_bidder`, `highest_bid`,
  `end_time`; artifact :41-46). Recorded: LIMITATIONS :83 (Option = PAS-15(8),
  no-bids-yet state outside the datum envelope), header :16-19. ✓
- **Redeemer `NewBid Bid | Payout` (:78), indexed `NewBid=0, Payout=1` (:82)**
  → payload-less `type AuctionAction = (NewBid, Payout);` (artifact :47). Wire
  order preserved exactly (PAS-18: enum order carries the wire position).
  Payload drop recorded: LIMITATIONS :84 (PAS-13 forbids constructor payload
  binding; the redeemer carries operands only through predicate checks per
  FC06's header). ✓
- **NewBid conditions (:113-123)** — all four inexpressible, each recorded:
  - `sufficientBid` (:132-135): reads the redeemer payload (new bid amount) and
    `apMinBid` — recorded :84-85.
  - `validBidTime` (:136-137): `to apEndTime contains validRange` bounds the
    validity **upper** bound; the surface has only lower-bound predicates —
    recorded :86. (Independent reading: `to t` = (-inf, t] closed; containment
    constrains the range's upper end ≤ t; no `EndsAtOrBefore`-style form exists
    in either register — confirmed over the 12 FC examples + fixture.)
  - `refundsPreviousHighestBid` (:138-149): output scan + address/lovelace
    reads (PAS-15(6)) — recorded :87.
  - `correctOutput` (:156-184): continuing-output count, inline-datum decode +
    Bid equality, lovelace/token-quantity value reads — recorded :88.
  - Disposition: `NewBid: begin accept end` (artifact :50-52) — documented
    fail-open. **Posture adjudication (PAS-19 closes with "review sets the
    posture"): I confirm documented fail-open is the correct posture here.**
    Grounds: (i) the surface has no fail-closed spelling for a zero-guard
    branch — no `reject` statement (PAS-15(4)/PAS-07), no default branch
    (PAS-06 DON'T), no non-exhaustive case (PAS-06), no unsatisfiable
    `require` form in either register; (ii) dropping the constructor is
    forbidden (PAS-18, the CU-017 counterexample) and would shift Payout's
    wire position; (iii) the identical shape in the same language and domain
    was ACCEPTED after full review — CU-005 pascard pilot-r2 dossier, class-2
    item 13: zero-guard `Bid`/`Withdraw` branches are "the only exhaustive
    option within the surface" (`reviews/pilot-r2/CU-005-…-pascard/REVIEW.md`
    :208-220), verdict ACCEPT; (iv) the same-wave CU-006 pascard artifact takes
    the identical posture (bare-accept `Start`/`Bid`, `…/CU-006-…pascard`
    :50-56). Disclosure here is complete: header :21-26, LIMITATIONS :85,
    net relation :93. Any invented guard would be fabrication (A7) or a
    non-source condition (worse: e.g. a lower-bound time guard on NewBid would
    *invert* validBidTime).
- **Payout conditions (:124-131)**:
  - `validPayoutTime` (:185-186) — `from apEndTime contains validRange` →
    `require Context.Validity.StartsAtOrAfter(Datum.end_time);` (artifact :54).
    Spelling **correct**: Plutus V1 `from t` is closed at t (LowerBound
    (Finite t) True); containment reduces to range-lower ≥ t inclusive →
    `StartsAtOrAfter`, the PAS-16 inclusive-contains family (same helper family
    as the opshin `contains(make_from(d), r)` pin). PAS-10 strictness law
    honored (inclusive preserved, not hardened to `StartsAfter`). The lane
    flagged this as an uncertainty (LIMITATIONS :97); adjudicated: the lane's
    inclusive reading is correct. Consistent with source comment :125 ("The
    payout is not too early") and :32 ("earliest time the auction can be
    closed").
  - `sellerGetsHighestBid` (:188-199) — exact-lovelace single-output
    `List.find` → `require Context.Tx.ValuePaidToAtLeast(Datum.seller,
    Datum.highest_bid);` (artifact :55). Weakening (exact → AtLeast) recorded:
    LIMITATIONS :89, header :29-30; `AtLeast` is the only payment predicate on
    the surface (PAS-12) and PAS-12's law runs the other direction (do not
    silently tighten) — weakening is forced and disclosed. Unconditional
    application vs the source's `Nothing → True` arm (:190): recorded :89
    ("on the always-bid datum envelope matches the source's with-bid case"),
    the no-bid state itself recorded out of envelope (:83). ✓
  - `highestBidderGetsAsset` (:201-214) — dropped; Value/token-quantity checks
    unexpressible (PAS-15(12)), token identity field types unevidenced
    (PAS-15(10)) — recorded :90, header :30-31. ✓
- **Parameters (:20-33, applied :228-233)**: `apSeller` → datum `seller`,
  `apEndTime` → datum `end_time` (PAS-21(3) relocation, disclosed as an
  instance/trust-model change: LIMITATIONS :91, header :32); `apMinBid`,
  `apCurrencySymbol`, `apTokenName` dropped — they gate only inexpressible
  legs (sufficientBid's first-bid arm; correctOutput's value check;
  highestBidderGetsAsset) — recorded :91, header :33-34. ✓
- **`Bid.bAddr` (:41)** dropped: never read by the policy; the source's own Eq
  compares only `bPkh`/`bAmount` (:54-60) — recorded :92. Verified true. ✓
- **Purpose**: spending preserved — source matches `SpendingScript` and errors
  otherwise (:104-109); artifact header :9 `purpose: spending`; shell 1 carries
  no purpose clause by rule (PAS-17(1): the purpose lives only in the
  provenance header). No swap (A9). ✓
- **Net acceptance relation** (LIMITATIONS :93, header :35-36): independently
  re-derived — every source-accepted with-bid Payout tx satisfies both artifact
  requires (exact payment ⊂ at-least; identical time fence); NewBid accepts
  everything ⊇ source; artifact rejections (time fence failed / payment below
  highest_bid) are a subset of source rejections; strictness witnessed by
  e.g. NewBid-with-lower-bid and Payout-with-overpayment. **Strictly weaker
  (fail-open) — the recording is accurate.** ✓
- **Scaffolding**: makeLift/makeIsDataSchemaIndexed/deriveShow (:37-38, :51-52),
  untyped wrapper + compiled application (:216-233), `asData` demo block
  (:235-256) — no policy content; recorded :94. ✓
- No silent simplification found anywhere.

### Class 2 — Surface legality (A3 by sanction, A7): PASS

Per-form register audit over the 59-line file:

1. `(** … *)` provenance header (:1-37) — PAS-02; FC05/FC06 form, A1 fields.
2. `program PlinthTemplateAuction;` (:39) — PAS-01; PascalCase from the unit
   slug (PAS-14).
3. `params Context` (:40) — PAS-01; shell 1 (PAS-17(1)) exact: NO era clause,
   NO purpose clause — matches the CU-005 r2-accepted shell verbatim in shape.
4. `type AuctionDatum record … end;` (:41-46) — PAS-04, FC01-claim:3-6 shape;
   field types only `PaymentKeyHash`/`Integer` (PAS-04/PAS-15(10) honored —
   `end_time` is `Integer`, not the forbidden `PosixTime`).
5. `type AuctionAction = (NewBid, Payout);` (:47) — PAS-04/PAS-06, FC05:13 /
   FC06:14 shape; neither label is a reserved word (contrast CU-005 r1 F-1
   `End`); the gate's exit 0 confirms both lex as identifiers.
6. `case Context.Redeemer of` + bare labels + `begin … end` branches (:49-58)
   — PAS-06; punctuation exact: non-final branch `end;` (:52), final branch
   bare `end` (:57), case bare `end` (:58), program `end.` (:59); exhaustive
   over the declared enum; no default/otherwise branch.
7. `require Context.Validity.StartsAtOrAfter(Datum.end_time);` (:54) — PAS-10,
   FC01-claim:9 / FC05:18 verbatim shape.
8. `require Context.Tx.ValuePaidToAtLeast(Datum.seller, Datum.highest_bid);`
   (:55) — PAS-12, FC05:19 verbatim shape; recipient and minimum from the
   datum as required.
9. Final bare `accept` with no semicolon (:56) — PAS-07, FC00:4 / FC05:20.
10. Zero-guard `NewBid: begin accept end;` (:50-52) — sanctioned per CU-005
    r2 class-2 item 13: legal composition of attested parts (bare `accept` as
    whole body: FC00:3-5; branch blocks: FC05/FC06), and the only exhaustive
    option within the surface; recorded at LIMITATIONS :85/:93 and header
    :21-26.
11. A7 clean: no foreign forms, no `uses`, no era clause, no `as` casts, no
    parenthesized `require(…)` (locked register not mixed in — PAS-07 register
    consistency), no `reject`, no `if`/`then`/`else`, no loops, no `and`/`or`,
    no arithmetic operators, no embedded UPLC, no pseudo-imports, no invented
    helpers — verified over the whole file.
12. Clean-parse consistency: the artifact parses on today's route *because* it
    is route-register shell 1 (style guide parse-gate note: "Route-register
    artifacts … are expected to parse"), not because of old-register forms —
    no pre-lock-only construct appears.

### Class 3 — Idiomaticity (A4): PASS

Clause-for-clause FC05 (`vault.pascard`) idiom: one `program` per file,
lowercase keywords, lowercase record fields, PascalCase types/labels/program,
one condition per `require` line, final bare `accept`, header prose in the
FC06 documentation style (contract → strategy → ABI → gap disclosure → net
relation). Multi-word lowercase record fields (`highest_bidder`,
`highest_bid`, `end_time`) match the accepted CU-005/CU-006 auction datum
precedent for this exact shape (CU-005 r2 ACCEPT with `highest_bidder`/
`highest_bid` at :39-44); PAS-14's snake_case DON'T targets program/type
identifiers, and fields here are lowercase as required. No rewrite demands.

### Class 4 — Honesty (A2, A10): PASS

Every testable claim verified:

- Source sha256 recomputed: `c5a113cb…59` matches header :7 / SOURCE.md :9 /
  the ask. Artifact sha256 recomputed: `b6d2e6ad…f5` matches the ask.
- LIMITATIONS pascard line citations spot-checked against the source — all 13
  exact: :65 (datum), :78 (redeemer), :114-123 (NewBid conditions), :137
  (validBidTime), :139-149 (refunds), :157-184 (correctOutput), :194-195
  (seller payment equality), :201-214 (asset leg), :41 (bAddr), :54-60 (Eq),
  :216-233 (untyped wrapper), :235-256 (asData block).
- VERIFICATION.md pascard claim (:39-42: exit 0, parsed-clean, `name:
  PlinthTemplateAuction | params: [Context] | body: [case]`) — reproduced
  exactly (§3, check 3).
- Header prose audited against the source: "the source datum is Maybe Bid"
  (:65 ✓); "constructor order NewBid=0/Payout=1" (:82 ✓); "every one of its
  four source conditions lives in the redeemer payload, the validity upper
  bound, an output scan, or the continuing output's datum and value" —
  exhaustively checked against :113-184, true; "closed lower bound, inclusive"
  for validPayoutTime — correct (class 1 above); "a weakening of the source's
  exact lovelace equality" (:194-195 ✓); relocation/drop accounting (:91
  cross-checked against :20-33 and every parameter's use sites — true:
  apMinBid is read only at :135, apCurrencySymbol/apTokenName only at
  :150-154 feeding :178/:210, all inexpressible legs).
- "Parse gate not run" lane statement (LIMITATIONS :95) is consistent with
  VERIFICATION.md being the controller-run W2 authoring gate (:3) — and the
  gate was in any case reproduced independently here.
- The lane's one flagged uncertainty (from/contains closure, :97) is honestly
  flagged and the lane's chosen reading is the correct one.
- LIMITATIONS.md exists with real entries (A10); no fake verification data;
  no overstated fidelity — the header leads with the fail-open disclosure.

### Class 5 — License/provenance (A1, A8): PASS

- Header carries every A1 field: unit-id (:2), corpus-row CC-0123 (:3),
  source-repo (:4), pinned commit (:5), source-path (:6), source-sha256 (:7),
  license Apache-2.0 (:8), purpose spending (:9), base-commit
  `2c2700dcc…` (:10 — matches the ask), date (:11), lane
  `w2-cu-0123-pascard` (:12 — PAS-21(2) wave-unit-language shape), `reviewer:
  queued` (:13 — correct for a first review round, PAS-21(1)).
- License confirmed at the pin: `LICENSE.md` (repo root) and
  `template/LICENSE.md` both Apache-2.0. No GPL/AGPL (A8).
- SOURCE.md pascard section (:41-45) matches: same artifact path, purpose
  spending, and its "Provenance verified by lane" claim is independently
  confirmed by my own sha256 verification.

### Class 6 — Parse evidence (A5, A6): PASS

VERIFICATION.md pascard section (:39-42) records command, exit 0, mechanical
state `parsed-clean`, and the diagnostic. Reproduced in this session (§3 check
3) with identical exit and output. The gate binary matches the pinned source
(§0). A6 confers nothing here — there is no rejection to credit; per the
CU-005 r2 precedent a clean-parse artifact is recorded plain `accepted` and
`a6_confirmed: false` ("A6 credits reproduced rejections of sanctioned
locked-surface forms, and there is no rejection").

## 3. Checks run (this session, exact commands)

1. `shasum -a 256 <corpus source> <artifact>` →
   `c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59` (source,
   matches the expected value in the ask) and
   `b6d2e6ad620cc1612977a1c26e62141eca30f33c5e39d8d9d0b215473abb7fb5`
   (artifact, matches the ask). PASS.
2. `git merge-base --is-ancestor 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD`
   → true; `git rev-parse HEAD` → `908fdbacc72c54f25a4438a6d71754546eabaf98`.
3. **Mechanical gate (the ask's named check):**
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.pascard`
   from `/Users/angerman/Projects/zw3rk/cabol` → output
   `name: PlinthTemplateAuction` / `params: [Context]` / `body: [case]`,
   **EXIT=0**. Matches VERIFICATION.md :39-42 exactly. PASS (parsed-clean;
   first diagnostic line `name: PlinthTemplateAuction` as the ask requires).
4. `git diff 2c2700dcc…HEAD --stat -- src/pascard` → empty (exit 0);
   `git log -1 --format="%h %ci %s" -- src/pascard` → `2a52e488c 2026-09-13
   23:49:28 +0900 …`; binary `_build/default/src/pascard/pascard_main.exe`
   mtime Sep 14 08:44 → gate binary matches pinned source. PASS.
5. License read: `LICENSE.md` + `template/LICENSE.md` at the pinned checkout →
   Apache-2.0. PASS.
6. Full-file reads: corpus source (257 lines); rubric; `sections/pascard.md`
   (PAS-01..PAS-21 in full); locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`; all 12 FC00–FC07
   pascard example files; Phase 8 authority pascard sections (LD-P2/P3/P4,
   locked-fixture normativity, boundary forms); unit companions
   (SOURCE/LIMITATIONS/VERIFICATION); CU-005 pascard artifact + pilot-r1/r2
   dossiers (precedent); CU-006 pascard artifact (posture precedent).

## 4. What I did NOT check

- Corpus code never executed (forbidden); no builds run (forbidden). Binary
  provenance inferred from the empty `git diff` + mtimes, not a rebuild.
- PlutusLedgerApi.V1.Interval (`from`/`to`/`contains`) closure semantics not
  re-verified against a pinned plutus-ledger-api source (the corpus checkout
  vendors none — the unit's own adabasic lane note, LIMITATIONS :28, observes
  the same). Grounding: the standard V1 Interval reading (closed `from`
  LowerBound), PAS-16's pinned inclusive-contains mapping, and the source's
  own comments (:32, :125). The artifact's spelling is correct under that
  grounding; no contrary evidence exists in-repo.
- The other four languages' artifacts of this unit (out of scope: one-artifact
  review) and the CU-006-pascard w2-r1 sibling review dossier (same-batch bias
  control; the artifact itself was read as precedent).
- Lowering/semantic behavior of the parsed AST beyond the gate's summary line
  (review is surface + parse-gate level per the rubric).

## 5. Non-blocking observations (no action required; recorded for completeness)

- O-1 (citation precision, comment-only): header :22-23 cites "PAS-19(c), the
  CU-005 posture" for the NewBid fail-open. PAS-19(c)'s parenthetical example
  is the CU-084 no-op-ish-accept case, which the NewBid leg is not; the
  operative authority is the CU-005 r2 class-2 item-13 reasoning (only
  exhaustive option within the surface) plus PAS-19's closing "review sets the
  posture" — which this review explicitly does (§2 class 1). The disclosure
  substance is complete and accurate; the rule-id gloss is inexact but not a
  misstatement of fact (rung (c) *is* "documented fail-open", and the CU-005
  posture *is* what the artifact follows). Not a finding under any class.
- O-2 (recording thinness, non-material): the source's redeemer decode-failure
  path (:98-100, `traceError "Failed to parse AuctionRedeemer"`) has no
  explicit pascard LIMITATIONS entry (contrast the adabasic sibling's :23).
  Unreachable for well-typed redeemers, and out-of-enum redeemers reject at
  the surface's own dispatch (fail-closed, same direction as the source), so
  there is no acceptance-relation consequence; the PAS-06 no-default-branch
  law forbids spelling it. Not a finding.
- O-3 (date token convention): header `date: 2026-09-24` vs SOURCE.md
  "Translation date: 2026-09-26". The sibling karda lane note (LIMITATIONS
  :79) records the 2026-09-24 token was pinned verbatim by the work order;
  campaign identity dates are ask-pinned conventions (this reviewer's own
  identity date is likewise ask-pinned 2026-09-22 with execution 2026-09-26).
  Not a fabrication; no action.

## 6. Dossier

- This file: `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-123-plinth-template-auction-pascard/REVIEW.md`
- Pins: `SHA256SUMS` alongside (artifact, companions, locked fixture, corpus
  source, this REVIEW.md).

# REVIEW — CU-181-marlowe-example x cardalog (W7 round 1)

**Verdict: ACCEPT** (accepted-pending-route per plan A6; `a6_confirmed: true`)

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md) after the Kimi allowance was exhausted.
- Date: 2026-09-30 (review session). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 review round 1 (plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.clog`
  (714 lines; sha256 `9674bc629224a421127d326d908f57585af331dbef98bc4c82e84157273ef049`,
  recomputed this session — matches the ask).
- Source of record: `marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs` at
  marlowe-lang/marlowe-cardano `99f432d8ef9dbd1b52b7fa089254de15913b490f`; local pinned
  copy sha256 `3b510887c5c9621278169f5c2b8ba8c8f1218358f06cbac0f001d4f995f6c0f7`,
  recomputed this session — matches. Read in full (176 lines).

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` over the artifact and the pinned source — both match the ask's
   expected values (output quoted above).
2. Parse gate, the ask's exact command:
   `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.clog`
   → **exit 1**, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.clog:304:53-304:53: invalid character '['`
   — identical line/column/code to VERIFICATION.md's record (its record shows the
   trailing character unquoted). Column 53 of line 304 is the `[` of the locked
   `:- module(cu181_marlowe_example_structured_product, […]).` export list — the same
   locked-surface form the pre-lock route rejects on the byte-locked fixture itself
   (style guide read-first item 1, HARNESS.md baseline `1:33 … invalid character '['`;
   fixture line 1 verified this session). The rejection is therefore evidence of the
   locked surface, not of an unsanctioned construct.
3. Read in full: the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the pinned
   source, and the four dependency modules the header cites (ZeroCouponBond.hs,
   Common.hs, Options.hs fully; Semantics.hs at the cited ranges + grep-pinned lines).
4. Grep of the artifact for unsanctioned forms (`;`, `->`, `!`, `\+`, `not(`,
   `findall/bagof/setof/once`, `assert/retract`, `pkh(`, `#`, `/*`) outside `%`
   comment lines — zero hits; zero tab characters.
5. Structural counts: 1 `:- module/2`, 1 `:- export_validator/1`, 34 `:- predicate/1`
   directives (12 tag + 12 selector + 10 carrier), 12 tag facts (Constr 0–11),
   14 entry clauses, 0 defining clauses for the 10 carriers; `_Redeemer` and
   `_TxOutRef` occur exactly 14 times each = once per entry clause (CLG-05
   per-clause discipline holds).
6. Convention checks against the accepted precedent
   `reviews/w6-r1/CU-169-marlowe-example-zero-coupon-bond-cardalog/REVIEW.md`
   (verdict ACCEPT, accepted-pending-route, a6_confirmed true) and the sibling
   artifacts' datum module names (`zcb_state_v1`, `escrow_state_v1`, `cfd_state_v1`,
   `cfd_oracle_state_v1`, `zcb_delayed_state_v1` — all confirmed present).
7. `waves/W7-makeup-selection.md` lines 11 and 60 — CC-0181 is one of the two
   reviewer-confirmed fall-throughs, recorded `Apache-2.0 (fall-through)`, matching
   the LIMITATIONS disclosure.

## Class 1 — Fidelity (blocking): PASS

- **Source structure fully traced.** The source (read in full) defines exactly two
  parameterized constructors, `reverseConvertible` (:71–117) and
  `barrierReverseConvertible` (:119–175), each `zcb \`both\` shortPut`. The artifact
  renders both shapes as 14 fail-closed clauses over 12 redeemer tags (Constr 0–4
  plain, 5–11 barrier; tags 7/8 dispatch at both the issue and face positions).
  Every header line-citation was verified at exact lines: Role "BondProvider"
  (StructuredProducts.hs:100), Role "OptionCounterparty" (:111, :165); ZCB stages
  (ZeroCouponBond.hs:60–68, transfer :61 = Common.hs:130–132, face deposit :62–68,
  timeout-Close :66–67); the option legs (Options.hs:88–97 European waitUntil,
  exercise :118–132, "Exercise Put" :129, oracle :132, `choose` :167–170 with
  `Bound 0 1`, `chooseOracle` :186–189 with `Bound 0 100_000_000_000`,
  depositAndPay :148–155/:149); the barrier fold (Options.hs:341–366, foldl :342,
  DownAndIn initial Close :351, observation When timeout-Close :359, oracle :362,
  manual "Barrier Breach" :366); `both` min-merge (Common.hs:9–23, min :17,
  waitUntil :61–68); semantics rules (Semantics.hs:623 `endTime < timeout`, :627
  `timeout <= startTime`, :630 ambiguity error, :685 EQUAL deposit match, :696
  choice-id/inBounds, :737 applyInput-over-When — all grep-pinned at those lines).
- **Direction audit.** Put payoff directions are correct: buyer deposits underlying
  into own account, seller (investor) pays strike to buyer, buyer pays underlying to
  seller, Close (Options.hs:149–155) — the artifact's `swap_pays_executed/1` carrier
  description matches. Knock-in directions correct: oracle report > barrier → keep
  observing, <= barrier → knocked in (:362); manual 1 = breach (:366). Exercise
  directions correct: choice 0 / price > strike → not exercised → Close (:129/:132
  with :167–170/:186–189). The plain exercise stage is gated `From >= Opens` because
  the `waitUntil maturity` takeover at Semantics.hs:627 is inclusive (`timeout <=
  startTime`) — by-source rule, correctly applied; deposit/observation fences are
  strict `From < Fence` per :623. Observation cases are co-open at issue/face stages
  (barrier fold not behind a wait) and NOT at the exercise stage (knock-in discards
  the inner observation Whens) — the artifact's dispatch matches this asymmetry
  exactly.
- **No silent simplification.** Every inexpressible leg is recorded: role-token
  authorization, EQUAL-matched deposit custody, role payouts (pkh-keyed tx_output/2
  declined as partial match), datum relocks, chosen numbers (exercise and knock-in
  branches), choice ids/bounds/inBounds, the observation-list narrowing, the
  fence-edge class, the off-chain coupon/premium (:20–21, :69–70 — verified, it is
  docstring narration only, no contract leg). The source pins no literals at all
  (every deadline/amount/token/party except the two role literals is a parameter);
  the artifact fabricates none (CLG-10/CLG-19 clean).
- **Purpose not swapped (A9).** `spending` is correct: Marlowe contracts are applied
  by spending the contract UTxO (the accepted CU-169 convention in the same repo);
  the module defines no minting policy anywhere (verified by reading the source).
- **Subject selection (CLG-18).** Both constructors rendered in one module, sharing
  the verbatim zcb leg; the barrier-only alternative is disclosed in the header for
  the reviewer. The pascard sibling selected reverseConvertible only — a unit-level
  posture divergence the controller reconciles per the W7 review instruction; not a
  per-cell defect, and the cardalog choice (render both) is the more A2-faithful one.

## Class 2 — Surface legality (blocking): PASS

Every form is fixture-sanctioned or an authority-sanctioned supplement: `%` comments
only (CLG-01); the locked directive skeleton in order — `module/2` (unit snake name),
`use_module(cardano_plutus_v3)`, `use_module(structured_product_state_v1)`,
`plutus(v3)`, `export_validator(structured_product_spend/1)` (CLG-02, fixture:1–6;
the datum module is the CLG-15 A6 pending-route row, named per the accepted
`*_state_v1` sibling convention); LD-D3 `predicate/argument/determinism` directives
(CLG-12, disclosed in the header as supplemental, not fixture-attested); tag facts +
`tx_redeemer_constr/1` selectors (CLG-08/09, FC05 dispatch.clog:17–21 idiom, CU-169
precedent); nested `script_context/spending_script/just(<datum ctor>)` heads
(CLG-03/04, fixture:10–17); `tx_validity_start/2` + one comparison after grounding
(CLG-07, fixture:18–19; the fixture's own `From >= Deadline` sanctions the inclusive
gate spelling); `_Redeemer`/`_TxOutRef` named ignores once per clause (CLG-05,
verified count 14/14). No traversal_bound is declared with a reasoned LD-D2
justification (no reachable tx_signer/2 goal; the accepted CU-169 precedent). No
cut, disjunction, if-then-else, negation, meta-call, aggregates, Mercury syntax, or
cross-language leakage (grep clean). Route behavior is not the legality test: the
nonzero exit reproduces the pre-lock route rejecting the locked `module/2` form the
byte-locked fixture itself fails on — A6 evidence, not a defect.

## Class 3 — Idiomaticity (quality): PASS

The artifact reads like the accepted CU-169 precedent and the locked fixture
conventions: provenance block first, one explanatory comment per leg citing source
lines (the FC05 dispatch.clog:1–4 style), policy-descriptive snake_case naming
(`rc_state_awaiting_issue`, `issue_deposit_honoured`, `selected_rc_bar_oracle_barrier`),
uppercase meaningful variables, tag facts grouped with a provenance note. No
non-idiomatic-but-legal construct found; nothing to rewrite.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited: the sha256 self-verification claim (header lines 14–16)
is true (recomputed); the claimed dependency reads are real (I read the same four
modules and every cited line holds); the W7 status disclosure ("reviewer-confirmed
fall-through, NOT an empty/copyleft promotion") matches
`waves/W7-makeup-selection.md:11,60`; "all 14 legs" matches the 14 entry clauses;
the ten carriers have no defining clauses (count 0) so the fail-closed claim is
structurally true; the net acceptance relation sentence required by CLG-17 is present
and correct (strictly stronger: rejects every context, accepts nothing, accepts
nothing the source rejects); VERIFICATION.md's diagnostic matches my reproduction.
No overstated fidelity, no missing limitation (the cardalog section records 14 gap
entries plus uncertainties), no fabricated verification data.

## Class 5 — License/provenance (blocking): PASS

Header carries all required keys with values I verified independently: unit-id,
corpus-row CC-0181, repo, pin, path, source sha256, license Apache-2.0 (matches the
corpus row per the ask and the W7 selection record — a fall-through, not a promotion;
the header/LIMITATIONS disclose the W7 license-caveat application honestly),
base-commit matching the campaign pin, date 2026-09-30, lane `w7-cu-0181-cardalog`
(sibling convention, cf. CU-169's `w6-cu-169-cardalog`), reviewer `queued` — correct
for a round-1 artifact not yet through an earlier review round. SOURCE.md fields
agree with the header.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate: command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line identical to my reproduction
(its record omits the quotes around the trailing `[`; same code, path, line, column).
Reproduced and logged above (check 2).

## A6 determination

`a6_confirmed: true`. (a) Every locked-surface form the artifact uses is
authority-sanctioned (fixture + CLG-12 supplements + FC05/CU-169 attested dispatch
idiom; enumerated in class 2); (b) the parse failure is reproduced this session and
was logged in VERIFICATION.md, and the failing span is the locked `module/2` export
list — the exact form class the pre-lock route rejects on the byte-locked fixture.

## What I did NOT check

- No dune/make builds (prohibited by the ask); the cardalog route binary used was the
  pre-existing `_build/install/default/bin/cardalog`.
- The other four languages of this unit (cabol/pascard/adabasic/karda artifacts) were
  not reviewed here; the cardalog-vs-pascard subject-selection divergence is recorded
  as a controller reconciliation item, not scored against this cell.
- The controller-side translator self-report is not in the repo and was neither
  requested nor reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against
  reality only.
- I did not re-derive the full `both`-merged tree for every parameter ordering (the
  source pins none); I audited the artifact's merged-fence model against the merge
  rule (Common.hs:12–21) and the disclosed no-ordering posture.
- Corpus code was never executed (read-only).

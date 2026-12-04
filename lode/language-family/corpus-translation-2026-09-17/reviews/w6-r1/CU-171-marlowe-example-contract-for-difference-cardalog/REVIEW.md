# REVIEW — CU-171-marlowe-example-contract-for-difference x cardalog (W6 round 1)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the route rejects)
- **Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md); date 2026-09-30.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present:
  `git log --oneline -1 2c2700dc…` → "review(stage0): accept finite R4 exit correction").
- **Campaign plan:** T-21 W6 review round 1. Rubric:
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (sha256
  cf881b7a…, recorded in SHA256SUMS).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.clog`
  — sha256 `1e5b77cd36a3518767309d54d13ae4c750a49533336207a51fb6a64de1598280`,
  recomputed this session, matches the ask and coverage.jsonl:585.
- **Corpus source of record:** repo `marlowe-lang/marlowe-cardano`, commit
  `99f432d8ef9dbd1b52b7fa089254de15913b490f`, path
  `marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml` — read in full this
  session; sha256 recomputed `d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b`,
  matches the ask's expected hash.

Bias control honored: the translator's self-report was not requested or reconstructed; the
controller-assembled SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited claim-by-claim
against reality and credited as proof of nothing — every load-bearing fact below was
re-derived in this session.

---

## Six rubric classes

### 1. Fidelity — PASS (no blocking finding)

Every policy-bearing literal, branch, operator and state transition of the source
Initialize block (yaml:41-182) is either spelled in the artifact or recorded as a gap with
an accurate source citation. Checked item by item:

- **All six timeout constants** appear in the clauses/gates, each cited to its source line:
  `From < 1929587625000` (.clog:437, stage-1 timeout yaml:181), `From < 1961123625000`
  (:457, yaml:179), `From >= 1645590825000` (:480, stage-3 wait yaml:64) and
  `From < 2024195625000` (:481, stage-4 timeout yaml:177), `From >= 1645590885000` (:504,
  stage-5 wait yaml:77) and `From < 2087267625000` (:505, stage-6 timeout yaml:175). All
  six constants match the yaml exactly (verified against the source read).
- **Two margin deposits** (party 20000000 of ada `"" ""` into its own role account
  yaml:42-50; counterparty 30000000 yaml:53-61): amounts, token pair and accounts recorded
  in the header (:23-26, :211-212, :223-224) and carried by the no-clause carriers — gap
  disclosed, not silenced.
- **Two oracle choices** ("Price in first window" yaml:67-74, "Price in second window"
  yaml:80-87, owner OracleRoleToken, bounds [0, 1000000000]): recorded in the header
  (:28-32, :121-124, :229-243); the chosen number's unverifiability (no redeemer payload
  channel, CLG-15) is disclosed, and the scenario prices 10000000/25000000 (yaml:270/:294)
  are correctly treated as driver test inputs, not contract constants, and not
  instantiated.
- **Settlement** (gt/lt compares yaml:89-99/:132-142, let-bound differences :101-112/:144-155,
  min caps 30000000/20000000 :114-121/:158-164, loser-pays role-account transfers
  :122-130/:165-173, equal-prices close :174): recorded unexpressible-end-to-end in the
  header (:250-273) with the exact source structure — judged on the recording per the
  rubric; the recording is accurate.
- **Timeout-close path** (all four stage timeout continuations are `close`, yaml:175-182):
  recorded (:275-280); no close tag invented.
- **State model**: the four input-reachable stages as Constr 0-3 in evaluation order is
  grounded in the pinned semantics — I verified `MarloweData = MarloweData { marloweParams,
  marloweState, marloweContract }` with the comment "content of a contract's /Datum/" at
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs:420-425` of the pinned commit, and
  `applyCases _ _ _ [] = ApplyNoMatchError` at :733 / `applyInput` at :737-738, confirming
  that inputs at the two `when []` waits (yaml:63-64, :76-77) cannot match — rendering them
  as window-open gates rather than constructors is the correct reading.
- **Time-gate directions**: verified against the pinned `Semantics.hs` — `endTime <
  timeout → NotReduced` (:623) supports the strict upper fences; `timeout <= startTime →
  reduce to continuation` (:627) supports the INCLUSIVE window-open gates (`From >= …`);
  `AmbiguousTimeIntervalReductionError` (:630) is the disclosed residual edge class. The
  second-price leg's single gate `From >= 1645590885000` correctly subsumes the first
  window (1645590825000 < 1645590885000, both waits on the path) — the header says so and
  the arithmetic holds.
- **Deposit/choice matching**: `applyAction` EQUAL-match on account/party/token/amount at
  Semantics.hs:685 and `choId1 == choId2 && inBounds` at :696 — both citations verified at
  the pin; the partial-pay `min balance amountToPay` / `ReducePartialPay` at :601-612
  verified (header :258-260 cites it accurately).
- **No pkh anywhere in the yaml** (header :104-105, load-bearing for declining
  tx_signer/2): verified — `grep -n -i "pkh|pubkey|key_hash|signature" <yaml>` → no matches
  (exit 1). CLG-19.3 honored: nothing fabricated, no trust-model change smuggled in.
- **Purpose** is spending and preserved (A9): the four Prepare+AutoRun applies
  (yaml:210-223/:225, :237-250/:252, :264-274/:276, :288-298/:300) spend the contract
  UTxO; the Mint op delegates to the CLI's one-time mint (no policy logic in the yaml) —
  no minting leg, correctly.
- **Subject selection** (CLG-18, W6 model-translation track per the ask): the embedded
  Marlowe contract is the on-chain policy; the driver ops are disclosed as off-chain with
  line cites (wallets :5-21, mint :25-32, applies, withdrawals :312-314/:325-327,
  CheckBalance narrations :188-206, :229-233, :256-260, :280-284, :304-308, :317-321,
  :330-334 — all spot-checked against the yaml). Fidelity judged against the pinned
  Marlowe V1 semantics as the ask directs, not against a direct-Plutus-port expectation.
- **Net acceptance relation**: "stronger than the source — every clause rides at least one
  no-clause carrier, so no admissible context yields a solution" — verified by
  construction: all four clause bodies terminate in carriers declared via directives with
  no defining clauses (.clog:367-390 declarations; no clauses exist for any of the eight
  carriers), so no clause can succeed. CLG-17(b) fail-closed with the net-relation
  sentence present (header :294-307).

Non-blocking nit N1 (cosmetic, comment-level): two header cites of the Prepare inputs are
one line short — "the party margin :212-218" spans yaml:212-219 and "the counterparty
margin :239-245" spans yaml:239-246 (the trailing `role_token:` line of each
`into_account`). The identified content (which input each Prepare carries) is correct; no
policy misstatement.

### 2. Surface legality — PASS (A3 by sanction; no invented syntax, no leakage)

Inventory of every code construct (code lines = 131 after stripping `%` comments) against
the locked fixture, the Phase 8 authority and the style guide:

- `:- module(Name, [PI]).` / `:- use_module(cardano_plutus_v3).` / per-contract
  `use_module(cfd_state_v1).` / `:- plutus(v3).` / `:- export_validator(…/1).` —
  fixture:1-6 skeleton exactly (test/family/locked_fc01/family_vesting_claim.clog);
  module name `cu171_marlowe_example_contract_for_difference` follows the accepted
  convention (`cu145_…` CU-145:173, `cu204_vesting` CU-204:67).
- `:- predicate/1` + `:- argument/3` + `:- determinism/2` directives — LD-D3
  authority-sanctioned supplemental forms (the directive strings appear in
  PHASE8-DESIGN-ACTIONS.html; grep count 8); identical shape and `integer`/`tx_info`
  argument types as the ACCEPTED W4 precedent CU-145:189-226.
- Tag facts + `selected_*` over `tx_redeemer_constr/1` — the FC05/FC06 pre-lock idiom
  (examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21),
  pending-route per CLG-09, disclosed in the header.
- Nested head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
  just(<datum constr>)))` — CLG-03/CLG-04 fixture form; bare 0-ary datum constructor as
  in accepted CU-145 (`just(multisig_state_holding)`); `_Redeemer`/`_TxOutRef` named
  ignores per CLG-05.
- `tx_validity_start(TxInfo, From)` + one comparison per bound — CLG-07; `>=` is
  fixture-attested (family_vesting_claim.clog:20), `<` has an ACCEPT precedent
  (CU-204-vesting.clog:114, coverage.jsonl:138 "ACCEPT (W1 round 1)").
- No `traversal_bound/2` — correct, not an omission: no enumeration is walked (no
  tx_signer/2 goal exists) and an unused bound is a located error (LD-D2 via CLG-13);
  recorded in the header (:309-318) and LIMITATIONS.
- Banned-construct sweep on code lines (cut `!`, `->`, `;`, `\+`, `not(`, `findall`,
  `once(`, `forall`, `bagof`, `setof`, Mercury `::`/`is nondet`, `/* */`, `#`, tabs):
  **zero matches** (`grep -v '^[[:space:]]*%' <artifact> | grep -n '<pattern>'` → exit 1).
- Datum module `cfd_state_v1` is lane-declared pending resolvable schema products —
  exactly the CLG-15 product-schema row → A6 accepted-pending-route applies; disclosed in
  header and LIMITATIONS.

No cross-language leakage (no PasCard/BASIC/COBOL/q spellings), no dossier-draft forms,
no pseudo-imports, no embedded UPLC (A7).

### 3. Idiomaticity — PASS (two non-blocking observations)

The artifact reads like the campaign's accepted cardalog idiom: provenance block first
(CLG-01, percent comments only — verified no other comment form), locked directive order
(CLG-02), tag-fact dispatch (CLG-08), policy-descriptive snake_case naming with
meaningful uppercase variables (CLG-14), per-leg comments citing source lines. It is
squarely within CU-145 (ACCEPT W4) / CU-204 (ACCEPT W1) conventions; no deviation from an
accepted precedent without recorded justification was found. Observations, neither
revise-worthy:

- **N2**: CLG-12 asks the LD-D3 supplemental-form note to live "in LIMITATIONS.md when
  used"; the accepted CU-145 put it there (CU-145 LIMITATIONS.md:92), while this unit
  carries it in the artifact header (.clog:318-324). The placement deviation is itself
  recorded with a justification (LIMITATIONS cardalog section: the lane was confined to
  one artifact file and the gap census/A6 notes "live in the header per the CU-169/CU-170
  cardalog convention"; the controller-assembled LIMITATIONS.md points at the header), so
  the record is complete and findable. Substance satisfied.
- **N1** (from class 1): the two one-line-short comment cites.

### 4. Honesty — PASS (every testable claim audited; none overstated)

Audited SOURCE.md (cardalog section), LIMITATIONS.md (cardalog section incl. lane
uncertainties) and VERIFICATION.md against reality:

- "textual paren balance 101/101 and 4 entry clauses" — **reproduced**: 131 code lines
  after comment strip, `(` count 101, `)` count 101 (python3 count on the stripped file);
  `grep -c '^contract_for_difference_spend('` → 4.
- "forbidden-construct grep (none), percent-comment sweep (clean)" — **reproduced**
  (code-line banned-token grep exit 1; no non-`%` comment forms).
- "shasum -a 256 source verification (matches d0df1d14…)" — **reproduced** (see header of
  this review).
- "`<` via CU-204 (W1 ACCEPT), `>=` via the locked fixture" — **verified**:
  coverage.jsonl:138 CU-204 cardalog "ACCEPT (W1 round 1)", and CU-204-vesting.clog:114
  `From < Deadline`; fixture:20 `From >= Deadline`. (The also-cited `>`/CU-166 chain is
  unused by this artifact — `<` and `>=` only — so I did not chase CU-166.)
- "units.jsonl reason 'W6 model-translation track', W6-selection.md 'the source is the
  Marlowe contract definition, not raw Plutus'" — **verified**: units.jsonl:110 reason
  ends "…on-chain; W6 model-translation track"; waves/W6-selection.md:25 "the source is
  the Marlowe contract definition, not raw Plutus".
- Cross-language claims read from siblings — **verified**: adabasic "the artifact accepts
  nothing" at .abas:124-125; pascard net-relation section at .pascard:135-150 recording
  "weaker, with one incommensurable axis"; pascard pins the same input enumeration
  (.pascard:36-37 order and :163 `type ContractForDifferenceInput = (PartyMarginDeposit,
  CounterpartyMarginDeposit, FirstPriceReport, SecondPriceReport)`); pascard spells the
  same window subsumption (.pascard:97-98, 1645590825000 < 1645590885000).
- The artifact header's line-number citations into the yaml: spot-checked ~30 of them;
  all correct except the two end-line nits (N1). All eight Semantics.hs citations
  (:601-612, :623, :627, :630, :685, :696, :733, :737-738) verified at the pinned commit,
  plus the MarloweData datum premise at :420-425.
- No fake verification data: the VERIFICATION.md cardalog entry reproduces exactly (class
  6 below); the lane's "NOT run" statements are consistent with the controller-owned run
  recorded in VERIFICATION.md.
- The net-relation claim ("rejects every context") is true by construction (class 1), so
  the fail-closed posture is not overstated — unlike the pilot-t17 case that forced the
  CLG-17 net-relation rule, the sentence here is accurate.

### 5. License/provenance — PASS (A1 complete, A8 clean)

Header (.clog:1-13) carries: unit-id, corpus-row CC-0171, source-repo, source-commit,
source-path, source-sha256 (with in-session recomputation note, reproduced true),
license Apache-2.0, purpose spending, base-commit (exists in git), date 2026-09-30, lane
`w6-cu-171-cardalog` (matches coverage.jsonl:585 exactly), reviewer `queued` — correct for
a round-1 artifact per CLG-19.1 and the ask (queued-plus-reviewer-id is for artifacts
already through an earlier round). SOURCE.md mirrors the same fields. Apache-2.0 is
permissive; units.jsonl:110 records the license basis (LICENSE+COPYING+NOTICE) — no
GPL/AGPL hygiene issue.

### 6. Parse evidence — PASS (reproduced and logged)

VERIFICATION.md (cardalog section) records: command `cardalog check <artifact>` (via
`_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: /Users/…/CU-171-marlowe-example-contract-for-d`.

Reproduced myself this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.clog:330:58-330:58: invalid character '['
EXIT=1
```

Same command against the locked fixture:
`cardalog check: CLOG-LC2-E-PARSE: …/family_vesting_claim.clog:1:33-1:33: invalid character '['`,
EXIT=1 — i.e. the route's rejection is the documented pre-lock baseline (style guide
read-first item 1, HARNESS.md 2026-09-22) rejecting the locked `module/2` export-list `[`
(the artifact's flagged span 330:58 is the `[` of `[contract_for_difference_spend/1]`,
the fixture's 1:33 the `[` of `[claim/1]`). Evidence, not a defect.

**A6 determination: a6_confirmed = true** — (a) every locked-surface form the artifact
uses is sanctioned (fixture, Phase 8 LD-D3, style guide, accepted precedents CU-145/CU-204
— itemized in class 2), and (b) the parse failure is reproduced (above) and logged in
VERIFICATION.md. The artifact does not parse clean, so the old-register concern does not
arise; A3 was judged by sanction.

---

## Checks run (this session)

1. `shasum -a 256` on the artifact → `1e5b77cd…8280` (matches ask + coverage.jsonl:585).
2. `shasum -a 256` on the pinned corpus yaml → `d0df1d14…f2e1b` (matches ask) — source
   read in full (336 lines).
3. `_build/install/default/bin/cardalog check <artifact>` from repo root → exit 1,
   `CLOG-LC2-E-PARSE … :330:58-330:58: invalid character '['` (VERIFICATION.md entry
   reproduced).
4. Same command on `test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
   `1:33-1:33: invalid character '['` (pre-lock route baseline confirmed; fixture sha256
   a806be07… matches the style guide's stated hash).
5. Banned-construct grep on the 131 code lines (comment lines stripped) → zero matches.
6. Code-line paren balance (python3) → 101/101; entry-clause count → 4; percent-comment
   sweep → clean (LIMITATIONS claims reproduced).
7. `grep -n -i "pkh|pubkey|key_hash|signature"` on the yaml → no matches.
8. Read Semantics.hs at the pinned commit (marlowe/src/Language/Marlowe/Core/V1/Semantics.hs)
   lines 419-430, 595-649, 680-744 — all eight cited line spans verified.
9. coverage.jsonl rows 136-140 (CU-204), 471-475 (CU-145), 581-585 (CU-171) and
   units.jsonl:110 — read (read-only).
10. CU-204-vesting.clog (`From <` at :114) and CU-145 .clog (directives :189-226, heads
    :255-300) and CU-145 LIMITATIONS.md:92 — read as precedents.
11. Sibling cross-references: .abas:120-131, .pascard:30-43, 82-103, 133-152, 160-177 — read.
12. `git log --oneline -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → commit present.

## What I did NOT check

- No `dune build`/`make` (prohibited by the ask); the pre-built
  `_build/install/default/bin/cardalog` ran fine, so no stale-executable finding arises.
- The other four languages' VERIFICATION.md entries and artifacts (cabol/pascard/
  adabasic/karda) — out of scope for this per-artifact review; only the cross-references
  the cardalog header makes into the .abas/.pascard siblings were audited.
- The CU-166 `>` precedent chain (unused by this artifact) and the CU-123/CU-135/
  CU-142/CU-112 declined-partial/dead-const/one-tick precedents cited in prose — not
  load-bearing for any spelled form here (only `<` and `>=` are spelled, both verified);
  the precedent names were accepted on the campaign-record citations.
- The CU-169/CU-170 same-wave siblings' contents (unreviewed, hence not precedent); only
  their existence and the convention claims about them were taken from the unit's own
  records.
- Corpus code was never executed; the corpus tree was only read.
- I did not re-derive the Marlowe timeout/interval semantics beyond the cited spans
  (whole-file reading of Semantics.hs was not needed for the cited-line verification).

## Findings summary

- **Blocking: none.**
- N1 (non-blocking, cosmetic): header comment cites ":212-218"/":239-245" for the two
  Prepare margin inputs are one line short (yaml:212-219, :239-246).
- N2 (non-blocking, recorded): CLG-12's LD-D3 supplemental-form note lives in the
  artifact header rather than the LIMITATIONS.md cardalog section, with the placement
  justified in the unit record (one-artifact-file lane bound; CU-169/CU-170 convention);
  accepted precedent CU-145 had it in LIMITATIONS.md.
- N3 (observation for the controller, not an artifact defect): sibling lane-id shapes are
  inconsistent across this unit (w6-cu-0171-cabol / wave-cu-0171-pascard /
  w6-cu-0171-adabasic / w6-cu-171-karda / w6-cu-171-cardalog); the cardalog lane id
  matches its own coverage.jsonl row exactly.

**Verdict: ACCEPT** — record as accepted-pending-route (a6_confirmed, route rejects).

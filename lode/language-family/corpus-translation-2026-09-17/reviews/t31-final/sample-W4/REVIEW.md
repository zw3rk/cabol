# T-31 final closure spot-audit — sample W4 (CU-145 × cardalog, CU-103 × karda)

**Sample verdict: REVISE** — CU-145 × cardalog holds in all six classes (ACCEPT);
CU-103 × karda carries one repairable class-1 finding (inverted direction word in
the mandatory KRD-17 net-acceptance-relation sentence). No honesty, legality,
idiomaticity, license, or parse-evidence defect in either cell; no fabricated
evidence found.

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md). Date 2026-09-30. Campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; review executed at working-tree HEAD
  (integration/corpus-idiomatic-translation-20260917) with the HEAD binaries per
  the task instruction (T-30 verified parse-state reproduction at HEAD).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdicts ACCEPT | REVISE | REJECT). Style authorities:
  `sections/cardalog.md` (CLG-01..CLG-19), `sections/karda.md` (KRD-01..KRD-19),
  locked fixtures `test/family/locked_fc01/family_vesting_claim.{clog,karda}`,
  Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`.
- Bias control: SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited as
  controller-assembled claims, none credited as proof. Prior W4-r1 verdicts read
  for record only after my own scoring was formed; the earlier ACCEPTs did not
  carry. No campaign ledger was modified; no artifact under
  `examples/corpus-idiomatic/` was touched.

---

## Cell 1 — CU-145-plutus-apps-use-case-multisig-state-mach × cardalog: **ACCEPT**

### Provenance (verified)

- Artifact sha256 `1085c9045bc9aa72252eb9621b904ef17fe03f246bbc71abaf3fe430fab74250`
  (shasum -a 256, matches the ask).
- Source sha256 `880bd40f879da21d39881f5ff9152ff61f2f462a7ed75d74673b54a9e6c76b85`
  over `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/MultiSigStateMachine.hs`
  (matches the ask's source of record and the artifact header line 6).

### Mechanical gate (reproduced)

`_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.clog`
→ exit 1, `cardalog check: CLOG-LC2-E-PARSE: …clog:173:59-173:59: invalid character '['`.
Matches VERIFICATION.md (cardalog section: exit 1, parse-rejected-route-prelock,
diagnostic prefix identical) and the ask's state of record. Line 173 col 59 is
the `[` of the `module/2` export list — a locked-fixture form: the fixture's own
first line is `:- module(family_vesting_claim, [claim/1]).` and I reproduced the
route rejecting the fixture itself with the same diagnostic class
(`family_vesting_claim.clog:1:33-1:33: invalid character '['`, exit 1; fixture
sha256 a806be07… verified against manifest). A6(a)+(b) both hold.

### Six classes, scored afresh

1. **Fidelity — pass.** Source read in full (283 lines). All four Input legs
   present with tags in unstableMakeIsData declaration order (source 114-129/282;
   ProposePayment=0, AddSignature=1, Cancel=2, Pay=3 — artifact facts lines
   229-232 match). Payment Constr 0 field order (71-78/277) and MSState
   Holding/CollectingSignatures/Finished = 0/1/2 (95-105/279) match the head
   patterns (lines 257-330). Holding head on ProposePayment (source 197),
   CollectingSignatures heads on the other three (205/214/222) — correct. Cancel's
   `ValidityInterval.from deadline` fence (215) spelled `tx_validity_start(TxInfo,
   From), From >= Deadline` (306-307) per the inclusive family pinned for this
   exact helper at CU-138 (`CU-138-…escrow.clog:212-214`, identical spelling) and
   CLG-16. Pay's upper-bound fence (225-227) deliberately carried, not
   approximated with the lower-bound view — correct under CLG-15/CLG-07 (only
   tx_validity_start/2 is locked). Every inexpressible guard is carried by a named
   clauseless carrier mapping 1:1 to its source guard (isValidProposal 164-165 →
   proposal_within_locked_value; isSignatory+not containsPk+mustBeSignedBy
   153-159/206-207 → signature_addition_authorised; Holding relock 217-221 →
   collecting_state_relocked; proposalAccepted 176-179 →
   proposal_acceptance_count_met; the three Pay constraints 225-235 →
   pay_settlement_honoured). Header claims audited and held: the vestigial-helper
   claim ("no call sites, grepped") reproduced by my repo-wide grep
   (proposalExpired/valuePreserved/valuePaid appear only at their definitions;
   the test module uses only exported names); the "no reachable tx_signer/2 goal"
   claim verified (mustBeSignedBy occurs only at source 207, redeemer-borne key;
   the Pay transition 222-237 states no signer constraint). Params
   non-relocation reasoned and disclosed (trust-model change, CU-144 precedent).
   No source literal exists to drop or invert.
2. **Surface legality — pass.** Directive skeleton exactly the fixture's
   (CLG-02; module name = unit snake id; cardano_plutus_v3 then datum module then
   plutus(v3) then export_validator). traversal_bound omitted with LD-D2
   justification (no enumeration walked — no tx_signer goal exists). Head form
   per CLG-04/fixture; named ignores per CLG-05 (each `_Foo` used once per
   clause); tag-fact + selected_* dispatch per CLG-08/FC05; LD-D3 Prolog-shaped
   directives per CLG-12 with the supplemental-not-fixture-attested status noted
   in LIMITATIONS; datum module import per the CLG-15 product-schema row
   (accepted-pending-route). No cut/ITE/disjunction/negation/aggregate/dossier
   form anywhere in the artifact.
3. **Idiomaticity — pass.** Reads like the locked fixture composed with the
   FC05/FC06 dispatch idiom and the accepted CU-142/CU-138 shells (verified
   side-by-side: identical carrier framing, integer/out argument declarations,
   lane and reviewer header conventions).
4. **Honesty — pass.** Net-relation sentence (header lines 115-124; LIMITATIONS
   line 79) claims "stronger than the source" — verified true (every clause body
   contains at least one clauseless carrier call, so no clause can succeed; the
   validator rejects every context; nothing is accepted where the source rejects)
   and consistent with all five language sections of this unit. No overstatement,
   no missing limitation, no unverifiable claim left untested.
5. **License/provenance — pass.** Complete A1 header block (unit, row, repo,
   commit, path, sha256, Apache-2.0 matching corpus row CC-0145, purpose
   spending, base commit, date, lane w4-cu-0145-cardalog matching the accepted
   W4 convention, reviewer queued per CLG-19.1). Apache-2.0 is permissive; no
   GPL/AGPL issue.
6. **Parse evidence — pass.** VERIFICATION.md records command, exit 1, state
   parse-rejected-route-prelock, diagnostic; reproduced by me exactly (above).

---

## Cell 2 — CU-103-opshin-example-liquidity-pool × karda: **REVISE** (one class-1 finding)

### Provenance (verified)

- Artifact sha256 `93a934b5ae18696d6603d1393221ff367e693a7359157fc0fe989e260d637d2f`
  (matches the ask).
- Source sha256 `5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9`
  over `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/liquidity_pool.py`
  (matches the ask and the header line 6).

### Mechanical gate (reproduced)

`_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.karda`
→ exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
Matches VERIFICATION.md (karda section) and the ask's state of record byte for
byte. Line 1 col 1 is the `/` of the slash-comment provenance header — a
locked-fixture form (KRD-02; fixture line 1 is a `/` comment): I reproduced the
route rejecting the locked fixture itself with the identical diagnostic (exit 1;
fixture sha256 ad279f33… verified). A6(a)+(b) both hold.

### Six classes, scored afresh

1. **Fidelity — one repairable finding (F-1 below); all policy content otherwise
   faithful.** Source read in full (643 lines). Every header/obligation citation
   audited and accurate: PoolState 182-187 (CONSTR 0, four fields in source
   order), ImmutablePoolParams 164-169 (four token fields),
   UpgradeablePoolParams 173-178, PoolAction 323 with SwapAsset 288-294 /
   AddLiquidity 298-303 / RemoveLiquidity 307-312 / PoolUpgrade 316-320,
   validator 610-643 with get_spending_purpose 604-607 called at 615,
   check_integrity 617-619, own-input recovery + out_ref assert 620-623, own
   output by index 625, license gate 333-345 (input-by-index 339-341, expiry
   big-endian from name bytes 16:32 via 326-330), check_change_liquidity
   348-437 (sign pins 364/383, x-y-k 362/381, mint-exactly-n 35-43 called
   404-409, value-coverage 24-32 + 411-424, address 427-429, datum 430-437),
   check_swap 440-524 (positive amount 454, branch 462/476, deposit/payout
   formulas 462-489, mint-exactly-nothing 46-55 called 491-496, 498-511,
   513-516, 517-524), check_upgrade 527-595 (no-LP-mint 537-542, dummy tally
   203-221 with comment at 213 returning all-Nothing PoolUpgradeParams 191-200
   with proposal_id = last_applied + 1, integrity check 553, old_pool_nft
   555-562, params 564-578, address 579-584, datum 585-592, value 593-595).
   External std citations verified in the pinned repo: prelude.py Token
   (policy-id/token-name pair, 17-23), std/fractions.py Fraction
   (numerator/denominator, 31-34), std/integrity.py check_integrity (shape-check
   docstring, 8-16), std/math.py unsigned_int_from_bytes_big (big-endian
   unsigned, 18-24). "No signer check on any arm" verified (grep for
   signator/signature/stake over the source: zero hits). The 0b reject-all
   posture is sound and correctly derived: the redeemer is boundary-invisible
   (KRD-15(4)/(6)), no arm's decisive operands are reachable from [tx;datum]
   (mint view, input/output/value traversal, output datums, byte decode,
   upper-bound validity — all unsanctioned per KRD-15(5)/(6), CU-089 precedent),
   and no surrogate rule is stated. The single defect is the direction word in
   the mandatory net-relation disclosure — F-1 below.
2. **Surface legality — pass.** Byte scan: pure ASCII, no tabs, no CR. Exactly 9
   non-comment code lines (130, 135, 166, 167, 173-176, 179), each the fixture's
   form: two-name `imports:` line, `[tx;datum]` policy lambda ending in the
   Boolean atom `0b`, `spendingValidator[PoolStateV1.PoolState; poolLogic]`
   combinator, `exportValidator` registration — the complete KRD-03 skeleton, one
   layer only (KRD-01: no percent comments, no pre-lock preamble, no on-Tag
   dispatch, no dot paths, no dossier algebra). `0b` as a whole-policy reject is
   KRD-17's sanctioned reject-all rung (the KRD-15(8) "confirm with review"
   reservation for constant-Boolean policies is hereby confirmed by this review
   for the reject-all direction). External PoolStateV1 datum module per the
   adjudicated campaign convention (not in-repo — verified; disclosed in
   LIMITATIONS as the module-record/nested-constrType adjudication item).
3. **Idiomaticity — pass.** Structure mirrors the fixture (comment header →
   imports → commented policy → combinator → export); poolLogic/compiledValidator
   lowerCamelCase (KRD-11); obligation comments inside the policy body follow the
   accepted CU-019 factoryLogic idiom; lane id w4-cu-0103-karda matches the
   campaign-wide wave convention.
4. **Honesty — pass.** No overstated fidelity claim, no missing limitation, no
   fake verification data. The facts inside the disputed sentence are accurate
   and complete ("the artifact admits no spend, while the source admits licensed,
   correctly balanced … spends") — the defect is the direction token, scored
   under class 1 as the A2 traceability record (see F-1). Both sha256 claims
   re-hashed by me; the route-not-run lane statement is consistent with the
   controller-run gate, which I reproduced independently.
5. **License/provenance — pass.** Complete A1 header block (unit, row CC-0103,
   repo, commit 870817746fec…, path, sha256 verified, MIT matching the corpus
   row, purpose spending, base commit, date, lane, reviewer queued per
   KRD-19(1)). MIT is permissive; no hygiene issue.
6. **Parse evidence — pass.** VERIFICATION.md records command, exit 1, state
   parse-rejected-route-prelock, diagnostic; reproduced by me byte-identically
   (above). This is the documented HARNESS baseline behavior (the route rejects
   the locked fixture itself).

### Finding F-1 (class 1, repairable) — inverted direction in the mandatory net-relation sentence

**Where:** artifact header lines 107-110 ("Net acceptance relation: strictly
weaker than the source -- the artifact admits no spend, while the source admits
licensed, correctly balanced add-liquidity, remove-liquidity, swap, and upgrade
spends over a pool UTxO") and LIMITATIONS.md karda section line 71 (same
sentence).

**Why it is a finding:** the artifact accepts a strict SUBSET of the source's
acceptance set (it admits no spend at all). Under the campaign's operative
vocabulary a less-restrictive check is "weaker" — pilot-t17 REVIEW.md:93
("`>=` ⇔ F ≥ t, one tick weaker than vodka's F > t") — so a reject-all artifact
is strictly **stronger**. The campaign's own records apply exactly this
convention to this exact posture: ~20 karda cells label reject-all "strictly
stronger" (grep survey over examples/corpus-idiomatic/cardano-2026-08-29, e.g.
CU-006/010/013/021/024/025/030/037/039/040/042/048/050/053/055/056); CU-020
karda uses "strictly weaker" correctly for an accept-superset policy (its body
ends `1b`: "Every transaction the source accepts is accepted here"); CU-145
karda — same wave, same language, same 0b posture — records "net acceptance
relation strictly stronger — the artifact rejects every transaction"
(LIMITATIONS line 63); and this unit's own four sibling sections (cabol line 20,
pascard line 37, adabasic line 47, cardalog line 78) all say "strictly stronger"
for the same total rejection. Read with the campaign vocabulary, "strictly
weaker" asserts a fail-open posture (accepts transactions the source rejects) —
the exact opposite of this maximally fail-closed artifact. The campaign treats a
mislabeled net-relation claim as revise-forcing, not an observation: pilot-t17
§5 records r1 forcing cardalog CU-017 to replace a false "fail-closed" claim
with the exact net relation. The W4-r1 reviewer for this cell noticed the
sibling split but adjudicated karda's "weaker" as correct under an
acceptance-set reading ("acceptance set strictly smaller"); that reading is not
the campaign's, and at closure it leaves one unit file telling two direction
stories and the karda lane contradicting itself across two same-wave cells —
corrupting exactly the cross-cell comparison the KRD-17/CLG-17 sentence exists
to support. No w4-r2 or T-27 disposition ever adjudicated the wording (checked:
reviews/w4-r2/ contains only cabol and pascard entries for CU-103;
dispositions-t27 mentions CU-103 only in a license census).

**Exact correction (one word, two locations; no retranslation, no posture
change — the 0b posture itself is correct and is hereby confirmed):**

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.karda`
  line 107: "strictly weaker" → "strictly stronger" (the justification clause
  lines 108-110 is factually correct and stays unchanged).
- `examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/LIMITATIONS.md`
  karda section line 71: same one-word change.

Sanctioned form appealed to: KRD-17 (mandatory net-relation sentence, weaker /
stronger / neither), the campaign's operative usage (pilot-t17 REVIEW.md:93,
§5), and the unit's four sibling sections.

### Non-blocking observations (recorded, no artifact change requested)

- **O-A** (wording, header line 94): "the only sanctioned time view is the
  effective finite lower bound tx[`validity;`from]" undercounts the also-
  documented raw-interval view `tx[`validity]` (CU-089 header lines 40-41
  document both). The operative conclusion stands: artifact code cannot
  destructure the raw interval (KRD-04 — constrTag/constrFields are
  library-only), so before_ext's upper-bound comparison remains inexpressible.
  Same slack class as W4-r1's O2; still non-blocking.
- **O-B** (citation slack, header line 75): "before_ext 259-269" — the function
  is defined at 264-269 (259-261 is entirely_before). The cited range contains
  the function; immaterial (W4-r1 O1, unchanged).

---

## Checks run (all executed in this review, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` over both artifacts, both corpus sources, and both locked
   fixtures — all match the ask / manifest (see SHA256SUMS).
2. `_build/install/default/bin/cardalog check <CU-145 artifact>` → exit 1,
   CLOG-LC2-E-PARSE 173:59 invalid character '[' (matches record).
3. `_build/install/default/bin/karda check <CU-103 artifact>` → exit 1,
   `line 1, column 1: unexpected character` (matches record).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, CLOG-LC2-E-PARSE 1:33 invalid character '[' — the locked fixture
   rejects on the same form the artifact uses (A6(a) for CU-145).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, `line 1, column 1: unexpected character` (A6(a) for CU-103).
6. Read both corpus sources in full (MultiSigStateMachine.hs 283 lines;
   liquidity_pool.py 643 lines); audited every line-range citation in both
   artifact headers.
7. Repo-wide grep in the pinned plutus-apps copy for
   proposalExpired/valuePreserved/valuePaid (only definitions match; test module
   uses only exported names) and for mustBeSignedBy (source line 207 only);
   grep over liquidity_pool.py for signator/signature/stake (zero hits).
8. Read the four cited opshin std files at the pinned lines (prelude.py,
   std/fractions.py, std/integrity.py, std/math.py) — all citations accurate.
9. Read CU-138 and CU-142 cardalog precedents (helper-family mapping; carrier
   framing; lane/reviewer conventions) and CU-020/CU-089 karda precedents
   (correct "weaker" usage; documented validity views).
10. Convention surveys: net-relation direction words across all karda artifacts
    (grep), the pilot-t17 review (lines 93, 250-270), w4-r1 CU-103 karda REVIEW,
    w4-r2 and dispositions-t27 listings for any later adjudication (none for
    karda CU-103).
11. Byte scan of the CU-103 artifact (pure ASCII, no tabs/CR) and complete
    9-line code enumeration; grep for PoolStateV1 in src/ and test/ (absent,
    external by convention).

## What I did not check

- No dune build or make was run (forbidden); the existing _build/install
  binaries were used as-is and produced the documented diagnostics (not stale
  for this purpose).
- Full checker/compile semantics beyond the parse gate — impossible by design in
  the A6 pre-lock regime; module resolution (multisig_state_v1 / PoolStateV1) is
  unreachable mechanically and was judged by convention + disclosure.
- No corpus code was executed; corpus tree treated read-only.
- Campaign ledgers (coverage.jsonl, review-log.jsonl, etc.) were not read as
  proof of acceptance; the ask's stated "accepted" status was taken as context
  only and both cells were re-scored from scratch.

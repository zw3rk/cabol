# VERDICT: REVISE — CU-176-marlowe-example-cfd-with-oracle × adabasic (W6 round 1)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-30.
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches
  `.abas:9`, VERIFICATION.md:4).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.abas`
  (sha256 `796817d36566d4729739a7b7bff23bff00a70fbccd56f481201a13f468a84798`, verified this session).
- **Verdict law applied:** one blocking class-5 finding (F-1) → REVISE with exact
  corrections. No class-4 (honesty) fabrication found: every other testable claim in
  SOURCE.md / LIMITATIONS.md / the artifact banner that I could check verified true
  (≈35 source-line and semantics-module citations checked, all accurate but F-1).
  `a6_confirmed` = **true** (all locked-surface forms authority-sanctioned; parse
  failure reproduced and logged — see Checks).

## Findings

### F-1 (class 5, blocking) — the role-payout redemption boundary is mislabeled `rewarding`; at the pin it is a SPENDING boundary on a second validator

The artifact and LIMITATIONS state the test's `Withdraw` redemptions run at the
rewarding script purpose, in three places:

- `.abas:8` — "the role-payout redemption boundary is rewarding and the role-token
  mint is minting -- both recorded gaps"
- `.abas:63-66` — "The role-payout redemptions (the test's Withdraw operations,
  :323,:335) run on the rewarding role-payout validator and are a recorded
  non-spending-purpose gap (ABA-20), as is the role-token mint (:25-32)."
- `LIMITATIONS.md:38` (adabasic section) — "Role-payout redemptions (rewarding) and
  role-token mint (minting) are non-spending purposes — recorded gaps (ABA-20),
  disclosed in the purpose header."

Reality at the pinned repo (`99f432d8ef9d…`, verified this session by direct read):

- `marlowe/src/Language/Marlowe/Scripts.hs:12-14` — `payoutValidator ::
  PlutusScript PlutusScriptV2` (precompiled `scripts/marlowe-rolepayout.plutus`);
  same file also `marloweValidator` and `openRolesValidator`, all V2.
- `marlowe/test/response-to-audit-report.md:2071-2090` — `rolePayoutValidator =
  mkTypedValidator @TypedRolePayoutValidator … wrap =
  Scripts.mkUntypedValidator @(CurrencySymbol, TokenName) @()` with
  `mkRolePayoutValidator (currency, role) _ ctx = Val.singleton currency role 1
  \`Val.leq\` valueSpent (scriptContextTxInfo ctx)`.

`mkTypedValidator`/`mkUntypedValidator` builds a **spending** validator (datum
`(CurrencySymbol, TokenName)`, redeemer `()`), and the body checks `valueSpent` —
the redemption spends the payout UTxO. No reward script exists in the Marlowe
setup at this pin. The gap itself (the payout redemptions are outside this
single-validator spending stand-in) is a legitimate recorded limitation; only the
purpose **label** is false. The minting half of the sentence is correct (the
`Mint` operation at yaml `:25-32` is a minting-policy boundary).

This is the same fact pattern as CU-169's w6-r1 finding F-1 (class 5, blocking)
in `reviews/w6-r1/CU-169-marlowe-example-zero-coupon-bond-adabasic/REVIEW.md`;
I re-derived the facts from the pinned repo myself rather than crediting that
review.

**Exact corrections (fresh revise lane):**

1. `.abas:8` — reword and wrap, e.g.
   `' purpose: spending (the Marlowe input-application boundary;` /
   `' the test's Withdraw redemptions spend a second PlutusV2` /
   `' role-payout validator and the role-token mint is minting --` /
   `' both outside this stand-in, recorded gaps)`.
2. `.abas:63-66` — replace "run on the rewarding role-payout validator and are a
   recorded non-spending-purpose gap (ABA-20)" with the factually correct form:
   the Withdraw redemptions (`:323,:335`) **spend** the role-payout PlutusV2
   validator (`Scripts.hs:12-14`; typed as a spending validator in
   `marlowe/test/response-to-audit-report.md:2071-2090`), a second spending
   boundary outside this single-validator stand-in — recorded gap (ABA-20
   capability gap, not a purpose gap); the role-token mint (`:25-32`) stays a
   minting-purpose gap.
3. `LIMITATIONS.md:38` — same rewording (second spending-validator gap, not
   "rewarding").
4. Controller reconciliation note: the identical mislabel survives in already-
   reviewed W6 adabasic siblings — CU-171 `.abas:56` + its LIMITATIONS:37
   (ACCEPTED in w6-r1), CU-172 `.abas` (2 occurrences), CU-175 `.abas` (2
   occurrences, ACCEPTED in w6-r1); CU-169 was REVISE'd for it; CU-170/CU-174
   are clean. Recording this verdict without reconciling those leaves the unit
   family telling two stories about the same pinned fact.

### F-2 (class 3, idiomaticity — ride-along on the same line as F-1) — 206-character purpose header line

`.abas:8` is 206 characters. Every prior-wave accepted adabasic artifact keeps the
`' purpose:` line at 19–61 characters (measured this session: CU-005/017/041/112/
145/146/148 = 19; CU-142 = 61), and the artifact's own banner wraps at ≤76
(`.abas:14-173`). No ABA rule fixes comment width, so this is legal, but it
deviates from the accepted campaign convention without recorded justification.
The F-1 reword must re-wrap this line anyway (≤ ~76); alternatively use the short
`' purpose: spending` form of CU-170/CU-171 and move the boundary clauses into the
banner.

## Checks run (all this session, from the repo root)

1. `shasum -a 256` artifact → `796817d36566d4729739a7b7bff23bff00a70fbccd56f481201a13f468a84798` (matches ask).
2. `shasum -a 256` corpus source (on-disk pin dir is the short form
   `99f432d8ef9d`, not the full hash as a path component; file identical) →
   `b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956` (matches
   ask, `.abas:6`, SOURCE.md:9). Source read in full (345 lines).
3. Parse gate reproduced:
   `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.abas`
   → exit **1**, diagnostic
   `…CU-176-marlowe-example-cfd-with-oracle.abas:176:1: [ABAS-E2101] TARGET requires a dotted target name`.
   VERIFICATION.md:27-30 records exit 1, mechanical state
   `parse-rejected-route-prelock`, first diagnostic line
   `…:176:1: [ABAS-E2101] TARGET requires` — matches (its truncation is a
   first-line record). Line 176 is `TARGET PlutusV3`, the locked spelling
   (fixture `family_vesting_claim.abas:2`; ABA-03), rejected by the pre-lock
   route — the expected A6 evidence, not a defect.
4. Surface-legality sweep: every non-blank line of the artifact matches a
   fixture/LD-A4 shape (`CONTRACT`/`TARGET PlutusV3`/`VALIDATOR`/`SPENDING
   CONTEXT Ctx`/`SELECT CASE REDEEMER`/`CASE <PascalCase>`/`REJECT "…"`/
   `CASE ELSE`/`END SELECT`/`END VALIDATOR`/`END CONTRACT`/`'` comments); the
   only 4 non-matching lines are blank separators (13/174/177/180); no tabs; no
   `USES`/`DIM`/`REQUIRE`/`ACCEPT`/pre-lock forms (the only keyword mentions are
   inside comments at :106,:142); clean `END CONTRACT` tail. Constructor-label
   `CASE` shape with no datum matches accepted prior-wave precedent CU-142
   (w4-r1 ACCEPT) `SELECT CASE REDEEMER / CASE MintToken / CASE Guess / CASE
   ELSE`; statement layout byte-matches accepted CU-017 (pilot) and LD-A4's
   supplemental example; indentation 4-per-level (ABA-18).
5. Fidelity trace: all three Lets (100000000/20000000/30000000), six timeout
   constants (1929587625000 :190, 1961123625000 :188, 1645590825000 :75,
   2024195625000 :186, 1645590885000 :88, 2087267625000 :184), both choices
   ("ADA/USD"/"USD/ADA", Oracle role, bounds [0,100000000000]), the settlement
   algebra (×÷1000000000000, three-way gt/lt/tie, min caps 30000000/20000000,
   account-to-account pays, close), the scenario prices 1200000/700000 and the
   derived 84000000 / min(16000000,30000000)=16000000 / 36 / 14 balances are
   present in the artifact banner with source line cites that I verified line by
   line against the yaml; the scenario arithmetic recomputed and correct.
   Inexpressible legs all recorded (LIMITATIONS adabasic bullets 2-6); net
   acceptance relation "strictly stronger, rejects strictly more" is true and
   stated in both the artifact (:160-173) and LIMITATIONS — ABA-22 reject-all
   posture per accepted CU-145 precedent.
6. Pinned-semantics citation audit (read directly at the pin): Types.hs
   :122-127 (Party), :140 (AccountId = Party), :143 (Timeout = POSIXTime),
   :158 (Accounts), :162 (ChoiceId), :237 (Bound inclusive), :337-340
   (InputContent), :494-495 (inBounds inclusive); Scripts/Types.hs :84-90
   (MarloweTxInput; `type MarloweInput = [MarloweTxInput]` at :85), :105
   (constructor indices 0/1); Semantics.hs :474-480 (mul; div-by-0 → 0,
   quotientInteger), :481-489 (ChoiceValue default 0), :492-500 (UseValue
   default 0), :519-520 (ValueGT/ValueLT), :576-581 (giveMoney), :594-598
   (refundOne on Close), :599-616 (Pay partial-pay cap), :620-629 (When gate:
   end<timeout wait / timeout≤start reduce / inside → ambiguity), :631-648 (Let),
   :684-694 (deposit exact match), :695-705 (choice match + bounds),
   :733,:736-738,:793 (When-only apply, ApplyAllNoMatchError) — **all accurate**.
7. Claim spot-audits: "contract defines no Notify action" — `grep -ci notify` on
   the yaml = 0, true; "no PaymentKeyHash appears anywhere in the row" — the only
   `address` match is prose in a scenario Comment (yaml:195), true; "no corpus
   artifact compares ValidityStart against a literal" — grep over all
   `examples/corpus-idiomatic/**/**.abas` found zero literal comparisons, true;
   "reject-message texts reuse CU-171's leg-level texts" — all four REJECT
   strings byte-identical to CU-171, true; "byte-matching CU-171's code block" —
   statement lines byte-identical (only CONTRACT/VALIDATOR names and comment
   line-cites differ, correctly re-cited to this source).
8. Header/provenance: unit-id, corpus-row CC-0176, repo, full pin, path,
   sha256, Apache-2.0 (permissive — no A8 issue), base commit, date 2026-09-30,
   lane `w6-cu-0176-adabasic` (matches the W4 convention `w4-cu-0142-adabasic`),
   `reviewer: queued` — correct for a round-1 artifact never through an earlier
   review. SOURCE.md carries the same fields.

## What I did NOT check

- The four sibling-language artifacts of this unit (cabol/pascard/karda/cardalog)
  — out of scope for this review; their own dossiers cover them. The
  cross-language subject-selection consistency (ABA-23) is the controller's
  per-unit reconciliation; all five declare the same spending-stand-in subject
  per SOURCE.md.
- Semantic behavior of the artifact under execution — no route exists at this
  commit (the locked surface is pre-lock); the parse gate is the only mechanical
  evidence, per A5/A6.
- The Marlowe Playground / Isabelle semantics beyond the pinned Haskell modules
  cited above; I audited only the citations the artifact makes.
- CU-171/CU-175/CU-172's w6-r1 acceptance dossiers were read only for the
  `rewarding` reconciliation note (F-1.4); their verdicts are not re-litigated
  here and were not credited as proof of any claim in this artifact.
- The translator's self-report (not in the repo; not requested; not
  reconstructed) — SOURCE.md/LIMITATIONS.md claims were audited against reality
  only.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form in the artifact is
fixture/Phase-8-authority/style-guide sanctioned (check 4); (b) the parse failure
is reproduced (check 3) and logged in VERIFICATION.md. When F-1/F-2 are corrected
in a revise round, the artifact is eligible for accepted-pending-route.

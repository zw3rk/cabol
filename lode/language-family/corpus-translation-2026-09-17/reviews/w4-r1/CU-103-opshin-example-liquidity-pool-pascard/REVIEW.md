# REVIEW (W4 round 1) — CU-103-opshin-example-liquidity-pool x pascard

**VERDICT: REVISE** (one finding; **a6_confirmed: true**) — the artifact code itself is
sanctioned, precedent-consistent and mechanically clean, and the fail-closed posture is
endorsed, but the artifact header and LIMITATIONS.md carry one demonstrably false claim
about source semantics (the `:593-595` "dead code" reading), which must be corrected
before acceptance. The finding is an honest misreading, not fabricated evidence — no
REJECT trigger (overstated artifact fidelity / missing limitation / fake verification
data) fires: the dropped leg is separately and correctly recorded under the right rule
id, and every claim about the artifact's own behavior (accepts nothing, strictly
stronger, disclosed total liveness loss) is true and verified. The correction is
prose-only; no PasCard statement needs to change.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.pascard`
- Artifact sha256: `dafa34dee89fcc3ef179a0e0b5e258bb070492bcc8ba31b55297d0b00f9263eb` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0103 (OpShin example — Liquidity pool, AMM / DEX, MIT) — re-verified this session by grepping `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout (row: "Canonical use case": "AMM / DEX", "Script purpose": "Spending", "Contract / example": "OpShin example — Liquidity pool")
- Corpus source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/liquidity_pool.py`, sha256 `5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9` — re-verified this session with `shasum -a 256`, matches the header/SOURCE.md pin; **read in full (643 lines)**
- License: MIT — verified this session at the pinned checkout: `…/870817746fec/LICENSE.txt` opens "Copyright (c) 2022 Niels Mündler / Permission is hereby granted, free of charge…" (MIT text)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the working-tree pascard parser is the baseline parser

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 direction after the Kimi allowance was
exhausted (fourth substitution, CLAUDE.md); date 2026-09-28; W4 review round 1 (campaign
plan T-21). Reviewer is not the author lane; the translator's self-report was never seen
or requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md claims
were audited against reality; none were credited as proof. One audited claim was
falsified (F-1 below).

## Class 1 — Fidelity (blocking): one defective recording (F-1); otherwise PASS

The source (read in full) is a Spending validator (`get_spending_purpose`,
liquidity_pool.py:598-607, called :615) over datum `PoolState` (:181-187) with redeemer
union `PoolAction` (:323; CONSTR_IDs SwapAsset=1 :289, AddLiquidity=2 :299,
RemoveLiquidity=3 :308, PoolUpgrade=4 :317) dispatching four legs (:626-643). I traced
every policy-bearing leg to a recording:

- License gate `check_valid_license_present` (:333-345, applied to the three
  liquidity/swap branches but not the upgrade branch, :626-641) — recorded
  (LIMITATIONS.md pascard § line 27; the three-vs-one selectivity is stated in both
  header :59-61 and limitations). The blocking analysis is right: input-by-index,
  token-name byte slice `[16:32]` (:330), big-endian decode, and a whole-range-strictly-
  before upper-bound predicate (`before_ext` :264-269) have no form in either register
  (PAS-10 evidences lower-bound `StartsAtOrAfter`/`StartsAfter` only).
- x-y-k add/remove math with LP mint/burn quantities (`check_change_liquidity`
  :348-437, including the strict positivity asserts :364/:383) — recorded, ranges cited
  (LIMITATIONS line 28); only `>=` is evidenced (PAS-15(11)) and the amounts are
  redeemer payload fields with no constructor-payload access (PAS-15(3)), so the range
  citation covers the positivity checks.
- Fee-charged constant-product swap pricing (`check_swap` :440-511, including
  `delta_token > 0` :454 and the address/datum restatements :513-524) — recorded
  (LIMITATIONS line 29; the :427-429/:513-516 address equalities fall inside the two
  function-range citations, and the header :26-27 records the output-index access gap).
- Mint checks `check_mint_exactly_n_with_name` / `check_mint_exactly_nothing`
  (:35-55) — recorded with the correct non-reuse judgment (LIMITATIONS line 30):
  `MintsExactlyOne`/`AuthoritySpent` would fabricate quantity/reference conditions the
  source never states — this mirrors the accepted CU-104 wording verbatim in substance
  (CU-104 LIMITATIONS pascard §: "MintsExactlyOne() would fabricate a one-shot quantity
  condition the source never states").
- Multi-asset Value algebra (:24-32, :58-134) — recorded (LIMITATIONS line 31,
  PAS-15(12)).
- Upgrade leg tally read, integrity check, Option dispatch, address and datum
  restatements (:527-592) — recorded (LIMITATIONS lines 32-33), including that
  `winning_tally_result` (:203-221) is the source's own shipped dummy (:213 "Dummy
  implementation, replace with actual tally logic") — verified against the source.
- Redeemer ABI: all four constructors kept in source CONSTR_ID order
  `(SwapAsset, AddLiquidity, RemoveLiquidity, PoolUpgrade)` (.pascard:134); the
  uniform −1 wire shift (surface binds the first declared constructor to Constr 0,
  PAS-18; the source has no Constr 0 redeemer) and the fail-closed direction of every
  mismatched landing, including source `PoolUpgrade(4)` matching no branch, are recorded
  in both header (:28-44) and LIMITATIONS line 35. I verified each CONSTR_ID against the
  source lines cited above. Keeping CONSTR_ID (wire) order rather than the cosmetic
  Union-declaration order (:323) is the fidelity-optimal choice — it makes the shift
  uniform instead of a permutation — and matches the accepted CU-106 precedent
  (CU-106 .pascard:28-30: "keeps both source constructors in CONSTR_ID order").
- Datum: `PoolState` not declared — justified (nested Token/Fraction/PolicyId/
  Union[TxOutRef,Nothing] fields are non-declarable, PAS-15(3)/(8)/(10); the two Integer
  fields feed no expressible guard) and consistent with the CU-106/CU-107 record
  convention (CU-106 declares its record because TearDown dereferences four fields;
  CU-103 dereferences none). The uncariied `own_datum_unsafe`+`check_integrity`
  rejection (:618-619) is honestly recorded as not carried (header :53-56) — immaterial
  since the artifact accepts nothing.
- Purpose preserved (A9): `purpose spending` (.pascard:132) against the source's
  only reachable purpose; the dead `get_minting_purpose` helper (:598-601, never
  called) is recorded as such (header :19-22, LIMITATIONS line 39).
- Own-input/purpose match (:620-623) recorded as the spending boundary's structural
  own-input reading, citing the accepted CU-112 precedent (CU-112 .pascard:6-9 uses the
  same reading); output selection by index (:625) recorded as unreachable
  (header :22-27).
- Assert message strings, opshin imports, helper functions, `EMPTY_*` constants —
  recorded as dropped plumbing (header :87-92, LIMITATIONS lines 27-39, PAS-15(7)).

The single defect is F-1 below: one of these recordings states a false premise about
the source. The drop it annotates is, however, independently and correctly recorded
(the value-algebra bullet, LIMITATIONS line 31, names `check_greater_or_equal_value`
and cites PAS-15(12)), so no policy leg is silently simplified.

## Class 2 — Surface legality (blocking): PASS

PAS-17 shell 2, exact clause order: `program OpshinExampleLiquidityPool;` /
`params Context` / `purpose spending` / `const nobody: PaymentKeyHash = "<56 zeros>";` /
`type PoolAction = (…);` / `begin … end.` (.pascard:130-154) — the same arrangement as
the accepted CU-106 precedent (CU-106 .pascard:109-120, const before type). Every form
is in a sanctioned register: program shell (PAS-01), purpose clause (PAS-03),
typed-hex const signer (PAS-08, FC02:3 form), action enum (PAS-04, FC05:13 / FC06:14),
`case Context.Redeemer of` with bare labels and `begin…end` branches (PAS-06,
FC05:15-26), `require Context.Tx.SignedBy(nobody);` + final bare `accept` (PAS-07,
FC05:17-24). Branch punctuation verified against FC05 vault.pascard:21-27 line by line
(non-final `end;`, final bare `end`, case bare `end`, program `end.`). No era clause, no
`uses`, no locked-register-only forms — a pure route-register file, so the clean parse
is the register-expected outcome, and A3 was judged by sanction, not by route
acceptance. Mechanical scan of the code body (.pascard:129-154) for forbidden
constructs (`reject`, `if/then/else`, `while`, `for`, `unit`, `interface`,
`implementation`, `data `, `Option`, `PosixTime`, ` div `, ` mod `, ` and `, ` or `):
none. Hygiene: no tabs, no CR bytes, no non-ASCII. Phase 8 authority grepped for
pascard-specific rules (23 mentions; "PasCard uses ordered checked casts" etc.) —
nothing bearing on the route-register forms used here. The FC04 minting note in the
review task is not applicable: this is a spending artifact using no FC04 forms.

## Class 3 — Idiomaticity (quality): PASS

The artifact is a faithful application of the accepted CU-106 mechanism (const
`nobody` + action enum + case dispatch + per-branch `require Context.Tx.SignedBy(nobody);
accept`) to a four-constructor union — byte-shape consistent with the W2 precedent the
header cites. Program name derived from the unit slug per PAS-14 (CU-106/CU-112
pattern); type name `PoolAction` kept from the source; lowercase const `nobody`. The
posture judgment (fail-closed, PAS-19(b), over documented fail-open PAS-19(c)) is
**endorsed by this review**, as the guide requires review to set posture: every branch
authorizes pool-value movement or a governed parameter rewrite, so PAS-19(c)'s
"no-op-ish source leg" restriction bars bare-accept, and the CU-106 fail-closed
mechanism is the in-precedent spelling. The lane's uncertainty note flagging the
same-day W4 siblings' divergent fail-open choice (CU-056/CU-088) was handled correctly:
those sit outside the accepted precedent set, and CU-103 follows the accepted
CU-106/PAS-19(b) line — no unjustified deviation from accepted precedent exists here.
Non-blocking advisory (no revise demanded): LIMITATIONS line 27 cites
"PAS-15(6)/(10)/(11)" for the byte-slice/big-endian absence; PAS-15 has no byte-ops
item, and the golden law's "or which new one" route covers it — a loose citation, not a
false surface claim (I verified neither register has any byte-slice/decode form).

## Class 4 — Honesty (blocking): ONE FINDING (F-1) — REVISE, not REJECT

**F-1 (the revise driver).** The artifact header (.pascard:92-96) states: "Source quirk
recorded: the upgrade leg's value-non-decrease check is dead code in the source itself -
the `assert` keyword is missing, leaving a tuple expression (:593-595) - so the source
enforces no such constraint there, and none is added." LIMITATIONS.md (pascard §,
line 37) repeats it: "Source quirk preserved: the upgrade leg's value-non-decrease
check is dead code in the source itself (missing assert, tuple expression, :593-595);
nothing added in its place." **This is false.** At liquidity_pool.py:593-595 the
statement `check_greater_or_equal_value(own_output.value,
own_input_info.resolved.value), "Value must not decrease in upgrade"` is an expression
statement: the call **executes**, and the callee's body (:28-32) is
`assert a.get(policy_id, …).get(token_name, 0) >= amount` per token of `b` — so the
source **does** enforce output-value ≥ input-value per input token on the upgrade leg;
the missing `assert` kills only the outer message wrapper. Verified mechanically this
session with `python3` (my own 15-line probe replicating the statement shape with an
asserting callee — corpus code was not executed): insufficient value →
`AssertionError raised -> the callee assert FIRED (check enforced)`; sufficient value →
passes silently. (Amusingly, had `assert` been present, `assert None, msg` would always
fail — the shipped form is the operative one.) Impact on this artifact: none — the
upgrade branch fails closed regardless, the check has no surface form (recorded under
PAS-15(12)), and "strictly stronger / accepts nothing" remains true. But the false
source-semantics claim cannot ship in a disclosure record that downstream migration
work treats as ground truth: a future surface with value algebra reading "the source
enforces no such constraint there" would omit a live check. Classification: a
limitations entry justifying a drop with a false premise — not one of the rubric's
mandatory-REJECT triggers (the artifact's own fidelity is not overstated — the note
understates the source; the drop is not missing — it is twice recorded, once
correctly; no verification datum is fabricated), and the lane's uncertainty note ("read
as dead code per actual source behavior") shows a genuine misreading, not deceit.
→ REVISE with the exact correction below.

**Exact correction for the revise lane (prose-only; no PasCard statement changes):**
rewrite .pascard:92-96 and LIMITATIONS.md line 37 to state — at :593-595 the missing
`assert` removes only the outer message wrapper; the call is live, and
`check_greater_or_equal_value`'s internal per-token asserts (source :30-32) enforce
output-value ≥ input-value on the upgrade leg (had `assert` been present, the call's
`None` result would make the upgrade always fail); the check remains inexpressible here
(PAS-15(12)) and the branch still fails closed, so the artifact is unchanged.

All other auditable claims passed: source sha256 (re-verified), CONSTR_ID pins :289/:299/
:308/:317 (re-verified), the dummy tally :203-221/:213 (re-verified), license-gate
selectivity :626-641 (re-verified), the upgrade-demo docstrings :1-4/:613 (re-verified),
"source pins no signer, deadline, or literal" (re-verified — the source contains no
signer/deadline/literal policy), net acceptance "strictly stronger, accepts nothing"
(true — every branch requires the 56-zero `nobody` signature, which no real key
satisfies, per the CU-106 mechanism).

## Class 5 — License/provenance (blocking): PASS

Header (.pascard:116-127) and SOURCE.md carry row id CC-0103, repo OpShin/opshin, pin
870817746fec…, path, source sha256, license MIT, base commit 2c2700dcc…, date
2026-09-28, lane `w4-cu-0103-pascard`. Lane id matches the uniform W4 convention
(verified: all 8 W4 pascard artifacts use `w4-cu-NNNN-pascard`; W3 uses
`w3-cu-NNNN-pascard`). Reviewer field reads `queued (a senior review is pending; you
never self-accept)` — correct for a round-1 artifact per the review task and PAS-21(1).
MIT verified at the pinned checkout (LICENSE.txt). No GPL/AGPL hygiene issue.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard §) records: exit 0, mechanical state parsed-clean, first
diagnostic line `name: OpshinExampleLiquidityPool`. **Reproduced this session** from
`/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.pascard
name: OpshinExampleLiquidityPool
params: [Context]
body: [case]
EXIT=0
```

Exit and first diagnostic line match the record exactly. No parse failure to log, so
the A6 failure-reproduction conjunct is vacuous; the sanction conjunct is satisfied
(class 2 above). `dune build` / `make` were not run (forbidden by the ask); the
prebuilt `_build/install/default/bin/pascard` was used as the ask directs, and
`git log 2c2700dcc..HEAD -- src/pascard` confirms it is the baseline parser.

## A6 determination

**a6_confirmed: true.** Every form the artifact uses is authority-sanctioned (judged
against the locked fixture, the FC00–FC07 route register, the style guide's PAS-01…PAS-
21, and the Phase 8 authority — class 2 evidence), and the artifact parses clean (exit
0, reproduced and recorded), which is the expected route outcome for a pure
route-register artifact. No accepted-pending-route accommodation is needed.

## Checks run (all this session)

1. `shasum -a 256` on the artifact and the corpus source — both match the pins
   (dafa34de…, 5cb8cace…).
2. Full read of the corpus source (643 lines) and the artifact (154 lines).
3. `_build/install/default/bin/pascard parse <artifact>` — exit 0, diagnostic matches
   VERIFICATION.md (output above).
4. `python3` semantics probe of the `:593-595` statement shape (own snippet, not corpus
   code) — callee assert fires; F-1 established.
5. Hygiene scans: tabs / CR / non-ASCII (none); code-body forbidden-construct grep
   (none).
6. Lane-convention grep across all W3/W4 pascard artifacts — uniform `w4-cu-NNNN-pascard`.
7. `git log --oneline 2c2700dcc..HEAD -- src/pascard` — empty (baseline parser).
8. Catalogue grep CC-0103 — row fields match (AMM / DEX, Spending, MIT).
9. LICENSE.txt read at the pinned checkout — MIT.
10. Precedent reads: CU-106, CU-112, CU-104 artifacts/LIMITATIONS in full or in
    section; FC05 vault.pascard in full; W4-selection.md (no per-artifact shell pin —
    PAS-17 governs, and shell 2 is the CU-106 sibling shape); Phase 8 HTML grepped for
    pascard rules.

## What I did NOT check

- The other four lanes' artifacts and their LIMITATIONS/VERIFICATION entries (each
  gets its own per-artifact review; only the pascard row of VERIFICATION.md concerns
  this review).
- Any campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — not read, not touched.
- No dune/make builds (forbidden); no corpus code executed (the python3 probe was my
  own snippet).
- The compiled/runtime behavior of an unmatched Constr-4 redeemer (parse-only gate;
  the claim "matches no branch and rejects" is endorsed on the accepted CU-106
  precedent's identical reasoning — a non-match cannot accept).
- The FC00–FC07 set beyond FC05 (read in full) and the guide's grep-verified register
  inventory; the locked fixture was checked via the style guide's citation and the
  prior dossier's hash pin, not re-hashed by me beyond SHA256SUMS below.
- The W4 siblings CU-056/CU-088 posture choice — outside this artifact's scope; only
  CU-103's own posture was judged (endorsed, class 3).

## Verdict

**REVISE** — apply F-1's exact correction (rewrite .pascard:92-96 and LIMITATIONS.md
pascard line 37; artifact statements unchanged), then this artifact is ACCEPT-ready in
all six classes on my evidence. a6_confirmed: true.

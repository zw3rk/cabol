# REVIEW (W4 round 2 — FINAL) — CU-103-opshin-example-liquidity-pool x pascard

**VERDICT: ACCEPT** — **a6_confirmed: true**. The single round-1 finding (F-1, the false
":593-595 dead code" source-semantics claim) is corrected exactly in both places it
appeared, with no PasCard statement changed, exactly as the round-1 correction demanded;
the correction's semantics were re-established by my own probe this session. Re-scored
afresh under all six rubric classes with fresh eyes, the artifact has zero blocking
findings: every policy-bearing leg of the source is traced to a recording I verified
against the pinned source line by line, every surface form is authority-sanctioned
(PAS-17 shell 2; FC05-exact case punctuation), the provenance block is complete and
true, and the parse gate reproduces exactly (exit 0, first diagnostic
`name: OpshinExampleLiquidityPool`). One non-blocking advisory carried over from round 1
(a loose rule-number citation inside LIMITATIONS prose whose substance I verified true).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.pascard`
- Artifact sha256: `a271732190d408d60964c96e7b92bfc43f681ba22c512e7ba0f511631fc98572` (matches the ask's pin; verified this session with `shasum -a 256`). Differs from the round-1 hash `dafa34de…` exactly as expected: the revision touched the header quirk text and grew the file from 154 to 158 lines; the code body (shell + case) is shape-identical to the round-1-verified body.
- Corpus source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/liquidity_pool.py`, sha256 `5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9` — re-verified this session with `shasum -a 256`, matches header/SOURCE.md pin; **read in full (644 lines)**.
- Corpus row: CC-0103 — re-verified this session by grepping `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout: `{"ID": "CC-0103", … "Contract / example": "OpShin example — Liquidity pool", "Canonical use case": "AMM / DEX", "Script purpose": "Spending", …}`.
- License: MIT — verified this session at the pinned checkout: `…/870817746fec/LICENSE.txt` opens "Copyright (c) 2022 Niels Mündler / Permission is hereby granted, free of charge…" (MIT text).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the prebuilt `_build/install/default/bin/pascard` used for the gate is the baseline parser.

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 direction after the Kimi allowance was
exhausted (fourth substitution, CLAUDE.md); date 2026-09-28; campaign plan T-21/L-5, W4
review round 2 (final). Reviewer is not the author lane; the translator's and reviser's
self-reports were never seen, requested, or reconstructed (bias control, plan §9; the
round-1 REVIEW.md — the controller-supplied correction carrier named by the ask — was
read for the exact corrections only). SOURCE.md / LIMITATIONS.md / VERIFICATION.md are
controller-assembled; every claim in them I could test was audited against reality and
none was credited as proof.

## Round-1 corrections verified

Round 1 had exactly one finding (F-1) with one exact correction. Verification on the
current bytes:

- **F-1 (applied-exactly).** Demanded rewrite of the false "dead code at :593-595"
  claim in `.pascard:92-96` and `LIMITATIONS.md` pascard § line 37, prose-only, no
  PasCard statement changes. Current artifact header :92-100 now states verbatim
  substance: "at :593-595 the missing `assert` removes only the outer message wrapper -
  the call is live, and check_greater_or_equal_value's internal per-token asserts
  (source :30-32) enforce output-value >= input-value on the upgrade leg (had `assert`
  been present, the call's None result would make the upgrade always fail). The check
  remains inexpressible here (PAS-15(12)) and the branch still fails closed, so the
  artifact is unchanged." — all six elements of the demanded rewrite present, tail
  clause verbatim. LIMITATIONS.md pascard § line 38 carries the same statement with one
  trivial tail-clause synonym ("so nothing is added in its place" for "so the artifact
  is unchanged") — same substance. No PasCard statement changed: the code body
  (:pascard:134-158) is byte-shape identical to the round-1-verified CU-106-mechanism
  body (shell 2 + four-branch case). Additionally LIMITATIONS.md line 42 honestly
  records the correction history ("was initially read as dead code - corrected in
  review round 1"). **Semantics re-established by me this session** with my own
  python3 probe of the statement shape (my snippet, not corpus code): callee assert
  fires on insufficient value ("AssertionError raised -> callee assert FIRED (check
  enforced)"), passes silently on sufficient value, and the counterfactual
  `assert <None>, msg` always fails — the corrected claim is true. A unit-wide grep
  for residual "dead code" claims found none in the pascard records (the .cabol:27
  hit is the cabol lane's true claim about the genuinely dead `get_minting_purpose`
  :598-601).

## Class 1 — Fidelity (blocking): PASS

Source read in full; every policy-bearing leg traced to a recording, and every
recording's cited source range re-verified this session:

- Spending purpose preserved (A9): `purpose spending` (.pascard:136) against the
  source's only reachable purpose — `get_spending_purpose` :604-607 (isinstance-
  Spending asserts), called :615; the dead `get_minting_purpose` helper :598-601 is
  never called (grep this session: exactly one occurrence, the definition) and is
  recorded as dead (header :19-22, LIMITATIONS :40).
- License gate `check_valid_license_present` :333-345 — input-by-index read :339,
  first-token-name enumeration :341, expiry decode `license_name[16:32]` big-endian
  :326-330, strict-before upper-bound predicate `before_ext` :264-269 — all verified;
  recorded (header :59-67, LIMITATIONS :28) with the correct three-vs-one selectivity
  (applied to Add/Remove :627-632 and Swap :634-639, not the upgrade branch :640-641 —
  verified in the source dispatch). The blocking analysis is right: I grepped both
  registers for any byte/slice/decode form — none exists.
- x-y-k add/remove math with LP mint/burn quantities (`check_change_liquidity`
  :348-437) incl. the positivity asserts :364 (`delta_token_a > 0`) and :383
  (`delta_liquidity_token < 0`) — recorded (header :67-69, LIMITATIONS :29).
- Fee-charged constant-product swap pricing (`check_swap` :440-511) incl. `delta_token
  > 0` :454 and the address/datum restatements :513-524 — recorded (LIMITATIONS :30,
  :34).
- Mint checks `check_mint_exactly_n_with_name` / `check_mint_exactly_nothing` :35-55 —
  recorded (LIMITATIONS :31) with the correct non-reuse judgment: reusing
  `MintsExactlyOne`/`AuthoritySpent` would fabricate quantity/reference conditions the
  source never states — in substance the accepted CU-104 wording (CU-104 LIMITATIONS
  pascard §, read this session: "MintsExactlyOne() would fabricate a one-shot quantity
  condition the source never states; AuthoritySpent pins a concrete (txid,index)
  reference the source never pins"). This artifact uses neither minting form — the
  FC04 minting-shell restriction is not applicable (spending artifact).
- Multi-asset Value algebra :24-32, :58-134 — recorded (LIMITATIONS :32, PAS-15(12)).
- Upgrade leg `check_upgrade` :527-592: mint-nothing check :538-542, tally read
  :544-550, `check_integrity` :553, Option dispatch over old_pool_nft/new_pool_params/
  new_pool_address :556-583, address restatement :584, datum reconstruction :585-592,
  and the value-non-decrease check :593-595 — all recorded (header :80-87, LIMITATIONS
  :33-34), with the :593-595 semantics now recorded CORRECTLY (F-1 correction above).
  `winning_tally_result` :203-221 is the source's own shipped dummy (:213 "Dummy
  implementation, replace with actual tally logic") — verified.
- Interval helpers :224-284: only `before_ext` is live (used :343, inside the dropped
  license gate); `entirely_after`/`entirely_before`/`after_ext`/`ext_after_ext` are
  defined but never called (grep this session) — so the "library plumbing whose every
  use sits in the dropped legs" recording (header :87-89) is accurate.
- Redeemer ABI: all four constructors kept in source CONSTR_ID order
  `(SwapAsset, AddLiquidity, RemoveLiquidity, PoolUpgrade)` (.pascard:138) — verified
  against :289/:299/:308/:317 (CONSTR_ID 1/2/3/4; no source Constr-0 redeemer); the
  uniform −1 wire shift (PAS-18: declared order is wire position) and the fail-closed
  direction of every mismatched landing (source SwapAsset(1)→AddLiquidity branch,
  AddLiquidity(2)→RemoveLiquidity branch, RemoveLiquidity(3)→PoolUpgrade branch,
  PoolUpgrade(4)→no branch, mirroring the source's own `assert False` :642-643) are
  recorded (header :28-44, LIMITATIONS :36). Keeping CONSTR_ID order over the cosmetic
  Union-declaration order (:323) is fidelity-optimal (uniform shift, not a permutation)
  and matches the accepted CU-106 precedent (CU-106 header :28-30, read this session:
  "keeps both source constructors in CONSTR_ID order").
- Datum: `PoolState` :181-187 not declared — justified (nested records :163-178 hold
  Token quadruples, a Fraction fee, a PolicyId, and `Union[TxOutRef, Nothing]` —
  non-declarable PAS-15(3)/(8)/(10); the two Integer fields feed no expressible guard)
  and consistent with the CU-106/CU-107 record convention (CU-106 declares its record
  and TearDown dereferences four fields — verified in the CU-106 body this session;
  CU-107 declares `NftMarketplaceDatum` — verified at CU-107 .pascard:98; CU-103
  dereferences none). The `own_datum_unsafe`+`check_integrity` rejection :618-619 not
  carried is honestly recorded (header :53-56) — immaterial since the artifact accepts
  nothing.
- Own-input/purpose match :620-623 recorded as the boundary's structural own-input
  reading citing the accepted CU-112 precedent (CU-112 header :6-9, read this session:
  "own_spent_utxo + resolve_datum_unsafe … become the purpose spending clause and the
  implicit spending Datum binding"); output selection by index :625 recorded as
  unreachable (header :22-27).
- Assert message strings, opshin imports :6-9, helper functions, EMPTY_* constants —
  recorded as dropped plumbing (header :87-92, LIMITATIONS :40, PAS-15(7)).
- Net acceptance relation stated (header :111-118, LIMITATIONS :37): strictly
  stronger — the artifact accepts nothing (every branch requires the 56-zero `nobody`
  signature, which no real key satisfies, per the accepted CU-106 mechanism), and the
  total liveness loss is disclosed. Logically sound and consistent with PAS-19's
  mandatory net-relation sentence.

No policy-bearing literal, branch, operator, or state transition of the source is
missing, altered, or inverted without a recording; no silent simplification found.

## Class 2 — Surface legality (blocking): PASS

PAS-17 shell 2, exact clause order (.pascard:134-138): `program
OpshinExampleLiquidityPool;` / `params Context` / `purpose spending` /
`const nobody: PaymentKeyHash = "<56 zeros>";` / `type PoolAction = (…);` /
`begin … end.` — the arrangement of the PAS-17(2) DO examples (CU-019/CU-029/CU-041/
CU-112) and byte-shape identical to the accepted CU-106 sibling body (read this
session, const before type, same spelling). The const hex is exactly 56 zeros (measured
this session: 56 chars), the PAS-21(3)/CU-019 exact placeholder form. Every form is in
the route register: program shell (PAS-01, FC00), purpose clause (PAS-03, FC07:3),
typed-hex const signer (PAS-08, FC02:3/FC01-refund:3), action enum (PAS-04,
FC05:13/FC06:14), `case Context.Redeemer of` with bare labels and `begin…end` branches
(PAS-06), `require Context.Tx.SignedBy(nobody);` + final bare `accept` (PAS-07). Branch
punctuation verified line by line against FC05 vault.pascard (read in full this
session): non-final `end;` ×3, final branch bare `end`, case bare `end`, program
`end.` — exact match. No era clause, no `uses`, no locked-register-only forms, no
minting teaching forms — a pure route-register file, so the clean parse is the
register-expected outcome and A3 was judged by sanction, not route acceptance.
Mechanical scan of the code body (.pascard:134-158) for forbidden constructs (`reject`,
`if/then/else`, `while`, `for`, `unit`, `interface`, `implementation`, `data`,
`Option`, `PosixTime`, ` div `, ` mod `, ` and `, ` or `): none. Hygiene: 0 tabs,
0 CR bytes, no non-ASCII (BSD-grep scan this session), file ends `end.\n`. Phase 8
authority (`PHASE8-DESIGN-ACTIONS.html`, grepped this session for pascard mentions:
checked casts / Pascal type section / locked fixture design) — nothing bearing on the
forms used here (no casts, no records in this artifact). Locked fixture re-hashed:
`3a8ae2ce…` matches the style guide pin.

## Class 3 — Idiomaticity (quality): PASS

Faithful application of the accepted CU-106 mechanism (const `nobody` + action enum +
case dispatch + per-branch `require Context.Tx.SignedBy(nobody); accept`) to a
four-constructor union — the CU-106 body read this session is the identical shape.
Program name derived from the unit slug per PAS-14 (CU-106 `OpshinExampleMicropayments`
/ CU-112 `OpshinExampleVesting` / this `OpshinExampleLiquidityPool` — consistent);
type name `PoolAction` kept from the source; lowercase const `nobody`. Posture judgment
(fail-closed PAS-19(b) over documented fail-open PAS-19(c)) **endorsed by this
review**, as the guide requires review to set posture: every branch authorizes
pool-value movement or a governed parameter rewrite, so PAS-19(c)'s "no-op-ish source
leg" restriction bars bare-accept, and the CU-106 fail-closed mechanism is the
in-precedent spelling. Non-blocking advisory carried from round 1 (no revise demanded,
consistent with round 1's treatment): LIMITATIONS :28 cites "PAS-10, PAS-15(6)/(10)/
(11)" for the byte-slice/big-endian absence — PAS-15 has no byte-ops item; a loose
citation, not a false surface claim (I verified this session that neither register has
any byte/slice/decode form, so the recorded substance is true; the golden law's "or
which new one" route covers the gap).

## Class 4 — Honesty (blocking): PASS

Every auditable claim re-tested this session: source sha256 (re-verified), CONSTR_ID
pins :289/:299/:308/:317 (re-verified), the corrected :593-595 semantics (my own
python3 probe — the check IS live; the parenthetical counterfactual is true), the dummy
tally :203-221/:213 (re-verified), license-gate selectivity :626-641 (re-verified),
the upgrade-demo docstrings :1-4/:613 (re-verified), "source pins no signer, deadline,
or literal" (re-verified — source grep shows no signer/pubkey/hash mention; the only
grep hit for "sign" is inside `unsigned_int_from_bytes_big`), dead `get_minting_purpose`
(grep: one occurrence, the definition), interval-helper plumbing claim (grep: only
`before_ext` used, inside the dropped gate), net acceptance "strictly stronger /
accepts nothing" (true — every branch requires the 56-zero signature). The F-1 false
claim is gone from every pascard record; LIMITATIONS :42 discloses the round-1
misreading and its correction honestly. No overstated fidelity, no missing limitation,
no fabricated verification datum.

## Class 5 — License/provenance (blocking): PASS

Header (.pascard:120-131) and SOURCE.md carry row id CC-0103 (catalogue row verified),
repo OpShin/opshin, pin 870817746fecf13ac7d0bdea99ff3f35702c38ae, path, source sha256,
license MIT (LICENSE.txt verified at the pinned checkout), base commit 2c2700dcc…,
date 2026-09-28, lane `w4-cu-0103-pascard` (matches the uniform wave-prefixed
convention — spot-checked across the corpus tree this session). Reviewer field reads
`queued (a senior review is pending; you never self-accept)` — correct for an
unaccepted artifact per the ask and PAS-21(1); the ledger records this review. No
GPL/AGPL hygiene issue.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard §) records: exit 0, mechanical state parsed-clean (re-gated
post w4-r1-revise 2026-09-28), first diagnostic line `name: OpshinExampleLiquidityPool`.
**Reproduced this session** from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.pascard
name: OpshinExampleLiquidityPool
params: [Context]
body: [case]
EXIT=0
```

Exit and first diagnostic line match the record exactly. No parse failure to log, so
the A6 failure-reproduction conjunct is vacuous; the sanction conjunct is satisfied
(class 2). `dune build` / `make` were not run (forbidden by the ask); the prebuilt
`_build/install/default/bin/pascard` was used as the ask directs, and
`git log 2c2700dcc..HEAD -- src/pascard` (empty) confirms it is the baseline parser.

## A6 determination

**a6_confirmed: true.** Every locked-surface form the artifact uses is
authority-sanctioned (judged against the locked fixture — re-hashed to the guide's
pin — the FC00–FC07 route register, PAS-01…PAS-21, and the Phase 8 authority; class 2
evidence), and the artifact parses clean (exit 0, reproduced and recorded), the
expected route outcome for a pure route-register artifact. No
accepted-pending-route accommodation is needed; this is a plain accept.

## Checks run (all this session)

1. `shasum -a 256` on the artifact (`a2717321…` — matches the ask's pin) and the
   corpus source (`5cb8cace…` — matches the header/SOURCE.md pin); plus the locked
   fixture (`3a8ae2ce…` — matches the style-guide pin), FC05 vault, the three unit
   companions, and the round-1 REVIEW.md (see SHA256SUMS).
2. Full read of the corpus source (644 lines), the artifact (158 lines), the round-1
   REVIEW.md, LIMITATIONS.md, SOURCE.md, VERIFICATION.md, the pascard style guide
   (535 lines), the locked fixture, and FC05 vault.pascard.
3. `_build/install/default/bin/pascard parse <artifact>` — exit 0, diagnostic matches
   VERIFICATION.md (output above).
4. `python3` semantics probe of the `:593-595` statement shape (my own snippet, not
   corpus code) — callee assert fires; counterfactual `assert None` always fails;
   F-1's corrected claim verified.
5. Hygiene scans: tabs (0), CR (0), non-ASCII (none; BSD-compatible grep); code-body
   forbidden-construct grep (none); const hex length (56).
6. Source greps: `get_minting_purpose` (1 occurrence = definition, dead),
   `get_spending_purpose` (:604 defined, :615 called), interval-helper uses (only
   `before_ext` :343), signer/pubkey literals (none).
7. Unit-wide "dead code" grep — no residual false claim in pascard records.
8. Register grep for byte/slice/decode forms in fixture + all FC examples — none
   (substance of the license-gap citation confirmed).
9. `git log --oneline 2c2700dcc..HEAD -- src/pascard` — empty (baseline parser).
10. Catalogue grep CC-0103 (row fields match); LICENSE.txt read at the pinned checkout
    (MIT).
11. Precedent reads this session: CU-106 artifact body + header, CU-112 artifact body +
    header, CU-104 LIMITATIONS pascard §, CU-107 record declaration (:98).
12. Lane-id spot-check across the corpus tree (uniform wave-prefixed convention).
13. Phase 8 HTML grep for pascard rules (nothing bearing on the forms used).

## What I did NOT check

- The other four lanes' artifacts and their LIMITATIONS/VERIFICATION entries — each
  gets its own per-artifact review; only the pascard row of VERIFICATION.md concerns
  this review. (In passing: the adabasic § of LIMITATIONS.md :58 carries its own
  :593-595 wording ("bare assert, no effect") that the adabasic reviewer should audit;
  it is outside this artifact's scope and does not affect this verdict.)
- Any campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — not read, not touched.
- No dune/make builds (forbidden); no corpus code executed (the python3 probe was my
  own snippet).
- The compiled/runtime behavior of an unmatched Constr-4 redeemer (parse-only gate);
  the "matches no branch and rejects" claim is endorsed on the accepted CU-106/CU-017
  precedent reasoning (PAS-18: a non-match cannot accept) — not executed.
- The FC00–FC07 set beyond FC05 (read in full), FC00/FC02/FC04/FC06/FC07 forms via
  the style guide's verbatim citations, and the fixture; the guide's grep-verified
  register inventory was relied on for the remaining examples.
- The W4 siblings CU-056/CU-088 posture choice — outside this artifact's scope; only
  CU-103's own posture was judged (endorsed, class 3).
- The campaign base commit's parser binary beyond the git-log emptiness check (the
  ask forbids builds; the prebuilt install binary was used as directed).

## Verdict

**ACCEPT** (final at this round, per L-5). Zero blocking findings across all six
classes; the round-1 correction is applied exactly; a6_confirmed: true.

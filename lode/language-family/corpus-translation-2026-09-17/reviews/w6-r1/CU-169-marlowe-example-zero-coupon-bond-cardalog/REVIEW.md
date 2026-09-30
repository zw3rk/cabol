# REVIEW — CU-169-marlowe-example-zero-coupon-bond x cardalog

**Verdict: ACCEPT** (accepted-pending-route per plan A6; `a6_confirmed: true`)

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- W6 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.clog`
  — sha256 `2a85cb04e7c66e00e325b6c39e52c1f4ebeb7a5706e12d231b83148efe03224c`,
  recomputed this session (matches the ask's expected hash).
- Corpus source of record: `marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml`
  at `marlowe-lang/marlowe-cardano` pin `99f432d8ef9dbd1b52b7fa089254de15913b490f`,
  read in full this session; sha256 recomputed:
  `f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a` (matches
  SOURCE.md, the artifact header line 6, and the ask's expected hash).

Zero blocking findings across the six rubric classes; three non-blocking
observations recorded below (O-1..O-3).

---

## 1. Fidelity (blocking) — PASS

W6 row-subject framing (per the ask): the source is a Marlowe contract
definition (yaml `Initialize` source block), judged against the pinned Marlowe
V1 semantics and the unit's declared subject selection, not a direct
Plutus-port shape.

- **Subject selection (CLG-18)**: the header (artifact lines 34-45) selects the
  embedded Marlowe contract (yaml 33-83) as the on-chain policy and lists the
  dropped driver ops with line citations I verified in the yaml: wallet
  creation (yaml 7-15), role mint (19-25), Prepare/AutoRun applies (105-120,
  160-175), payout withdrawals (140, 198), CheckBalance narrations (89-214).
  All cited lines exist and carry the claimed content.
- **Policy-bearing literals — every one traced**:
  - loan principal `50000000` (yaml 38) — artifact header lines 19-21, 72-73, 98;
  - interest `3000000` and repayment sum `Add 50000000 3000000 = 53000000`
    (yaml 59-61, 68-70) — header lines 23-26; the resolved sum is independently
    confirmed by the driver's own Prepare op `that_deposits: 53000000` at yaml
    line 164 (verified);
  - outer timeout `1929587625000` (yaml 82) — fence at artifact line 247;
  - inner timeout `1961123625000` (yaml 80) — fence at artifact line 266;
  - both `timeout_continuation: close` (yaml 81, 83) — recorded in the header's
    timeout-close paragraph (lines 132-139) with no accepting clause — verified,
    no third clause exists;
  - role identities LenderRoleToken/BorrowerRoleToken and RoleTokenCurrency
    (yaml 19-25, 31, and every party field) — header lines 29-32, 90-93, 113-115;
  - `minLovelace: 2000000` (yaml 30) — header line 126; narration quotes at
    yaml 87 and 177 verified verbatim/faithful.
- **Branches/state transitions**: both deposit legs (yaml 35-54, 56-79) appear
  as the two clauses (artifact 238-249, 257-268) over the two-stage model datum
  (`zcb_state_awaiting_loan` = Constr 0, `zcb_state_awaiting_repayment` =
  Constr 1, evaluation order matching the nested When structure); the close
  continuation is covered by the recorded timeout-close posture. The redeemer
  model encoding (Constr 0 = loan apply, Constr 1 = repayment apply, in driver
  apply order per yaml 105-118/160-173) is disclosed as a model encoding, not
  passed off as the source's wire form (header lines 69-79).
- **Fence direction checked against the pinned Marlowe V1 semantics**: I read
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs` at the row pin, `When`
  reduction rule (sed 600-640): case applies only when `endTime < timeout`;
  `timeout <= startTime` reduces to the timeout continuation; between the edges
  is an ambiguity error. The artifact spells `From < Timeout` over
  `tx_validity_start/2` (the attested effective LOWER bound) — this is exactly
  the lower-edge half of the source rule (if `From >= Timeout` the case is
  gone), and the upper-edge requirement plus the ambiguity-error band is
  explicitly disclosed rather than silently resolved (header lines 141-149).
  Both legs fail closed via clauseless carriers regardless, so the net
  acceptance relation (reject everything) is unaffected by the edge choice.
- **No silent simplification**: the four gap classes (role-token custody
  authorization; deposit value custody via input/own-output reads; role payout
  — `tx_output/2` is pkh-keyed, amount-only partial match declined; continuation
  relock) are enumerated per leg in the header (lines 89-119) with the
  precedent citations verified: CU-212's header does carry the numbered gap
  census (its items 2-3: input reads at `.clog:85-87`, own-output value at
  `:88-89`), and CU-145's header records the same gap family; CU-123/CU-135
  declined-partial precedent cited as in CU-145's accepted header.
- **Purpose preserved**: spending, structurally stated in the head
  (`spending_script(_TxOutRef, just(...))`, artifact 242-243, 261-262) and
  justified against the driver's applies (header 47-50). No minting leg is
  invented for the role-token Mint op — the yaml defines no minting policy
  (verified: the Mint op at 19-25 is CLI delegation only).
- **CLG-17 net acceptance relation sentence**: present and correct (header
  151-159; LIMITATIONS cardalog section line 64): every clause body contains at
  least one declared carrier with no defining clauses (verified by reading the
  whole artifact — `lender_deposit_honoured/1`, `loan_paid_to_borrower/1`,
  `borrower_deposit_honoured/1`, `repayment_paid_to_lender/1` have directives
  at 200-211 and no clauses), so no admissible context yields a solution:
  "stronger than the source" is accurate, and "nothing is accepted where the
  source rejects" holds vacuously. The fail-closed posture (CLG-17(b)) is
  justified by the custody-drain argument (header 121-130) grounded in the
  yaml's minLovelace and the driver narration at 87/177 — both verified.

## 2. Surface legality (blocking) — PASS

Every construct is sanctioned; A3 judged by sanction, not route acceptance:

- `:- module(cu169_marlowe_example_zero_coupon_bond, [zero_coupon_bond_spend/1]).`
  (175) — fixture form (`test/family/locked_fc01/family_vesting_claim.clog:1`);
  module name = lowercase snake of the unit id, matching accepted CU-145's
  `cu145_plutus_apps_use_case_multisig_state_mach` (`.clog:173`).
- `:- use_module(cardano_plutus_v3).` / `:- use_module(zcb_state_v1).` (176-177)
  — fixture pattern (lines 2-3); the per-contract datum module is the CLG-15
  last-row case (locked-surface import, not a resolvable product at base
  commit) → A6 pending-route, disclosed in header (lines 166-169) and
  LIMITATIONS (line 68).
- `:- plutus(v3).` / `:- export_validator(zero_coupon_bond_spend/1).` (179-180)
  — fixture lines 5-6.
- No `traversal_bound/2` — justified: no reachable `tx_signer/2` goal exists
  anywhere in the artifact (grep: the only relations called are
  `tx_redeemer_constr/1`, `tx_validity_start/2`, the tag facts and selectors,
  and the four carriers); an unused bound is a located error (LD-D2). Same
  posture as accepted CU-145 (header lines 137-144, clause bodies 257-330).
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` directives (188-211) —
  LD-D3 authority-sanctioned supplemental forms; exact shapes match the
  authority's own examples (PHASE8-DESIGN-ACTIONS.html: `argument(tx_signer_candidate/2, 1, tx_info, in)`,
  `determinism(..., semidet)`) and accepted CU-145 (`.clog:189-227`). The
  `integer` tag type is pre-lock attested (`FC05 .../dispatch.clog:6`
  `pred tx_redeemer_constr(integer::out)`).
- Tag facts + selectors over `tx_redeemer_constr/1` (217-226) — the FC05
  pre-lock idiom (`dispatch.clog:17-21`) verbatim in structure; disclosed as
  pending-route (CLG-15) in header and LIMITATIONS.
- Two entry clauses with 0-ary datum constructors — accepted CU-145 precedent
  (four clauses, `multisig_state_holding` 0-ary at `.clog:262`); alternative
  clauses are ordinary Prolog (CLG-08, LD-D1).
- `From < 1929587625000` / `From < 1961123625000` (247, 266) — strict `<` on a
  grounded validity-start variable; CLG-07 ordering respected (relation call
  before comparison); `<` attested by accepted CU-204 (`.clog:113-114` Cancel
  leg `From < Deadline`) and CLG-16's valid_before mirror.
- No cut, `;`, `->`, `once/1`, `findall/3`, `forall/2`, negation, assert/retract,
  meta-call, Mercury `pred ... is ...` lines, or foreign markers: a grep over
  the artifact for all of these returned matches only inside `%` comment lines
  (lines 12-235 are header/comments; code begins at 175 — every match shown was
  comment text). No cross-language leakage (no PasCard/BASIC/COBOL/q forms).

## 3. Idiomaticity (quality) — PASS

The artifact mirrors the accepted CU-145 W4 precedent shape almost exactly
(header structure and field order, directive block with the same
comment, tag facts, selector bodies, per-clause source-line comments, skeleton
notes paragraph) and the FC05 tag idiom; naming is policy-descriptive snake_case
(`zero_coupon_bond_spend`, `selected_lender_deposit`,
`lender_deposit_honoured`) with uppercase meaningful variables (`TxInfo`,
`From`, `Action`) and fixture-style named ignores (`_Redeemer`, `_TxOutRef`).
`Action` bound once per clause matches FC05's `fc05_claim(Paid, Lower) :-
selected_claim(Action), ...` idiom. No rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited:

- Both sha256s recomputed and match (see checks below).
- All yaml line-number citations in the header checked against the file read in
  full — 19-25, 27, 30, 31, 33-83, 35-43, 45-53, 54-55, 56-66, 57-66, 67-78,
  79, 80-81, 82-83, 87, 105-120, 107-109, 115-118, 140, 160-175, 162-164,
  170-173, 177, 198, 89-214: all correct (O-3 below notes one narration-quote
  line attribution).
- "no pkh exists anywhere in the yaml" (header 66-67): verified — every party
  field is `role_token`; no key-hash fields exist.
- "the driver applies exactly one deposit input per apply" (header 70-72):
  verified — each Prepare op has a single-element `inputs` list (yaml 106-114,
  161-169).
- LIMITATIONS cardalog section (lines 63-70): each claim verified against the
  artifact (fail-closed carriers clauseless; four gapped checks; timeout-close
  no accepting clause; tx_signer/traversal_bound omission; datum module +
  tx_redeemer_constr pending-route). Nothing overstated; nothing missing that
  the header does not itself record (O-2 below).
- VERIFICATION.md: command/exit/mechanical state recorded; reproduced by me
  (O-1 below on the diagnostic's truncation). No fabricated data found.
- The lane's "parse NOT run by this lane" statement is consistent with the
  campaign lane law quoted in LIMITATIONS; the controller-run gate is what I
  reproduced.

## 5. License/provenance (blocking) — PASS

Header (artifact lines 1-12) carries: unit id, corpus row CC-0169, repo
`marlowe-lang/marlowe-cardano`, pin `99f432d8ef9d…`, path
`marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml`, source sha256
(verified), license Apache-2.0 (matches the corpus row per the ask),
base-commit `2c2700dcc…` (matches the campaign base), date 2026-09-30, lane
`w6-cu-169-cardalog` (W-wave prefix convention as in accepted CU-145's
`w4-cu-0145-cardalog`), reviewer `queued` — correct for a round-1 artifact per
the ask and CLG-19.1 (queued-plus-reviewer-id only after an earlier round);
identical reviewer-line form to accepted CU-145. SOURCE.md repeats the same
fields consistently.

## 6. Parse evidence (blocking) — PASS

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`, no build
performed (the binary already existed):

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.clog:175:51-175:51: invalid character '['
EXIT=1
```

Exit 1, error class `CLOG-LC2-E-PARSE`, rejection point 175:51 = the `[` of the
module export list on the module line — the same locked-surface form class the
byte-locked fixture itself triggers (style guide read-first item 1, HARNESS
baseline 2026-09-22: fixture rejected `1:33 … invalid character '['`). This is
locked-surface evidence, not an unsanctioned construct. VERIFICATION.md records
the same command form (via `_build/install/default/bin/cardalog`), exit 1, and
mechanical state `parse-rejected-route-prelock`, matching the ask's declared
gate expectation.

**A6 determination: confirmed.** (a) Every locked-surface form used is
authority-sanctioned (fixture + LD-D3 supplemental + pre-lock-attested
pending-route forms, each disclosed); (b) the parse failure is reproduced (my
run above) and logged in VERIFICATION.md. The artifact qualifies for
`accepted-pending-route`.

---

## Non-blocking observations (no rubric class violated; recorded for the controller)

- **O-1 (parse-evidence completeness nit)**: VERIFICATION.md's cardalog
  diagnostic stops at the artifact path, omitting the location/message span; my
  reproduction yields `…clog:175:51-175:51: invalid character '['`. The record
  still carries command + exit + error class and matches the ask's declared
  expected first-diagnostic form, and the accepted CU-145 precedent's own
  record is also truncated (it stops mid-word at `inval`,
  CU-145 VERIFICATION.md). Convention-family consistent; no correction
  required for ACCEPT.
- **O-2 (documentation placement nit)**: CLG-12 asks that the LD-D3 directive
  forms be noted "in LIMITATIONS.md when used". The note is present in the
  artifact header (lines 165-167: "authority-sanctioned supplemental, not
  fixture-attested") and the cardalog LIMITATIONS section names the other two
  pending-route items (datum module, `tx_redeemer_constr/1`) but not the LD-D3
  forms sentence that CU-145's LIMITATIONS included. The disclosure exists in
  the artifact itself; sanction does not hinge on placement.
- **O-3 (citation precision nit)**: header line 38 cites the payout withdrawals
  as `(140: "redeems the 50 ADA from the payout script"; 198: "redeems the
  53 ADA")` — lines 140/198 are the `Withdraw:` op lines (correct ops), while
  the quoted narration sits on comment lines 138 and 196. Non-policy-bearing;
  content verified at both places.

## Checks run (this session)

1. `shasum -a 256 <artifact .clog>` → `2a85cb04e7c66e00e325b6c39e52c1f4ebeb7a5706e12d231b83148efe03224c` (matches ask).
2. `shasum -a 256 <corpus repo>/…/zero-coupon-bond.yaml` → `f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a` (matches SOURCE.md, artifact header, ask).
3. Full read of the corpus yaml (216 lines) and the artifact (269 lines) and all three companions.
4. `_build/install/default/bin/cardalog check <artifact>` from the repo root → exit 1, `CLOG-LC2-E-PARSE: …:175:51-175:51: invalid character '['`.
5. Grep of the artifact for unsanctioned/foreign forms (`!`, `->`, `;`, `once(`, `findall`, `forall`, `bagof`, `setof`, `not(`, `\+`, `assert`, `retract`, `call(`, `PIC`, `DIM`, `PaymentKeyHash`, `#`, `/*`) → matches only on `%` comment lines.
6. Read of the pinned `Language/Marlowe/Core/V1/Semantics.hs` When rule (lines ~619-633) to judge the fence direction.
7. Read of the locked fixture, FC05 `dispatch.clog`, FC06 `refund.clog`; reads of accepted precedents CU-145 (artifact + LIMITATIONS + VERIFICATION cardalog sections), CU-204 (fence lines), CU-212 (gap census lines); grep of PHASE8-DESIGN-ACTIONS.html for LD-D3 directive examples.

## What I did NOT check

- I did not run `dune build`/`make` or rebuild any parser binary (forbidden by
  the ask); the `cardalog` binary was used as found under `_build/install/default/bin/`.
- I did not review the sibling-language artifacts of CU-169 (cabol/pascard/
  adabasic/karda) — out of scope for this per-artifact review; cross-language
  subject-selection reconciliation is the controller's (the unit's five lanes
  all select the embedded contract as the on-chain subject, per their header
  purposes in SOURCE.md).
- I did not verify the translator's self-report (not in the repo; bias control)
  — SOURCE.md/LIMITATIONS.md claims were audited against the artifact and
  corpus source only, and none was credited as proof.
- I did not touch any campaign ledger, STATUS, coverage, or migration file.
- Marlowe semantics citations given by the *sibling* lanes (Semantics.hs:620-630
  etc.) were spot-verified only at the When rule; the deposit/pay rule line
  numbers cited in other languages' sections were not exhaustively re-checked
  (they do not bear on the cardalog verdict).

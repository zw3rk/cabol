# Senior review — CU-048-nebula × pascard (W3 round 1)

**Verdict: ACCEPT** — zero findings in all six rubric classes; a6_confirmed = true
(route-register forms only, every form authority-sanctioned; parse gate reproduced
clean, exit 0).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
- **Date:** 2026-09-27 (review session 2026-09-28).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified in
  artifact header, line 10).
- **Reviewer never the author:** this agent instance authored nothing in
  CU-048-nebula; the translator's self-report is not in the repo and was neither
  requested nor reconstructed. SOURCE.md/LIMITATIONS.md claims were audited against
  reality and none credited as proof.

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.pascard`
(125 lines), sha256
`646558195215bd4f308f346e2be164e60190cd5e948ef77b5c31e5e136309b4a` — matches the
ask's expected hash exactly (command and output below).

Corpus source of record:
`.../repositories/spacebudz/nebula/4226eae252f3/contract/src/nebula/validators/nebula.ak`
read IN FULL (57 lines), sha256
`090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae` — matches the
ask's expected hash. Helper modules cited by the header were read in full and
audited line-by-line: `lib/nebula/types.ak` (85 lines), `lib/nebula/utils.ak`
(224 lines), `lib/nebula/validation.ak` (391 lines), `lib/nebula/constants.ak`
(25 lines).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing literal, branch, operator and state transition of
`nebula.ak` is either traceable in the artifact or recorded in LIMITATIONS.md
(pascard section). Audited element by element:

- **Dispatch structure.** Source three-way `when action is` over TradeAction
  (nebula.ak:20-55) → artifact `case Context.Redeemer of` with branches
  Sell/Buy/Cancel in source constructor order (`.pascard:110,112-123`);
  `type TradeAction = (Sell, Buy, Cancel);` (`.pascard:110`) preserves the source
  declaration order Sell/Buy/Cancel of types.ak:76-80 — PAS-18 satisfied, no
  constructor dropped or reordered, no wire-position shift.
- **Sell arm** (nebula.ak:21-31): `expect Bid(d datum)`, `accepted_lovelace =
  value.lovelace_of(own_input.output.value)`, `paid_fee`, `paid_protocol &&
  paid_buyer`. Artifact: bare `accept` (`.pascard:113-115`). All four legs are
  below the surface and each is individually recorded in LIMITATIONS.md:21-26
  (own-input value read inside the Sell entry; royalty fee trail with the
  `accepted_lovelace * 10 / fee_recipient.fee` formula — verified verbatim at
  validation.ak:28 with min/max clamping via `adjust_lower_bound`/
  `adjust_upper_bound` (validation.ak:30-33, utils.ak:153-187); paid_buyer
  validation.ak:168-258; paid_protocol validation.ak:57-74). The fail-open
  posture is recorded in the header (`.pascard:48-52`) with the rationale
  "adding any require would change, not translate, the policy" and the net
  relation "Sell strictly weaker" (LIMITATIONS.md:21). Posture judgment below
  (observation O-3): acceptable under PAS-19 as applied by the accepted
  CU-047-Buy precedent (verified: `CU-047-jpg-store-contracts-v3.pascard:88-90`
  is the identical `Buy: begin accept end;` with the identical header
  rationale at CU-047 `.pascard:49-51`).
- **Buy arm** (nebula.ak:32-47): translated leg is
  `require Context.Tx.ValuePaidToAtLeast(Datum.owner, Datum.requested_lovelace);`
  (`.pascard:117`). Source counterpart `paid_seller`
  (validation.ak:332-341) is `value.lovelace_of(value_paid_to_with_datum(tx,
  listing_details.owner, payment_datum)) >= remaining_lovelace`. `AtLeast` keeps
  the source's `>=` (no exact-equality tightening, PAS-12; CU-105 precedent
  verified at `CU-105-opshin-example-marketplace.pascard:85`). The amount
  substitution remaining_lovelace→requested_lovelace is recorded
  (LIMITATIONS.md:27) with the correct direction: remaining = requested − fees
  ≤ requested, so the artifact's leg is strictly stronger; net Buy relation
  "neither weaker nor stronger" (stronger on the amount, weaker on every
  dropped conjunct) — logically verified. Dropped conjuncts each recorded:
  fee trail, private_listing (Option<Address>, arms unsplittable without
  if/else — PAS-15(5)/(8), script-owner arm an input scan PAS-15(6)),
  paid_protocol (LIMITATIONS.md:22,24,25).
- **Cancel arm** (nebula.ak:48-54): `tx_signed_by_address(tx, owner)` →
  `require Context.Tx.SignedBy(Datum.owner);` (`.pascard:121`). The source's
  VerificationKeyCredential arm is `list.has(tx.extra_signatories, keyhash)` —
  verified verbatim at utils.ak:45-46 (the header's "utils.ak:46" cite is exact).
  The ScriptCredential arm (`signed_with_input`, utils.ak:51-66) is dropped and
  recorded (LIMITATIONS.md:30) with the correct net relation: matches the key
  arm, strictly stronger over the source's full owner domain.
- **Datum ABI.** Two-variant TradeDatum (types.ak:71-74) flattens to one record
  keeping `owner` (field 0 in both ListingDetails types.ak:17 and BiddingDetails
  types.ak:23) and `requested_lovelace` (ListingDetails field 1, types.ak:18) in
  source field order (`.pascard:106-109`); drops `private_listing`
  (types.ak:19) and `requested_option` (types.ak:24) — recorded
  (LIMITATIONS.md:28) including the decode echo (Buy's Integer read at field 1
  fails on a source-shaped Bid datum). Address→PaymentKeyHash coarsening
  recorded with the wire-schema consequence (LIMITATIONS.md:29).
- **Validator parameters** `protocol_key: Option<PublicKeyHash>` /
  `royalty_token: RoyaltyToken` (nebula.ak:11-12): recorded in header, not
  relocated, not instantiated, no literal fabricated (LIMITATIONS.md:31;
  artifact contains zero const literals — verified by reading all 125 lines).
  Consistent with accepted CU-047 (`.pascard:67-76`, same recording pattern).
- **CIP-0067/0068 constants** recorded byte-exact in the header
  (`.pascard:87-89`): label_length 4, label_100 000643b0, label_500 001f4d70,
  label_600 00258a50, type_key 74797065, traits_key 747261697473 — all six
  verified against constants.ak:2-8,23-25 character-for-character.
- **No time/mint constraint** in the source (verified by reading nebula.ak in
  full — no validity-range or mint reference) and none added (artifact contains
  no Validity/Mint form). Recorded at LIMITATIONS.md:34.
- **Purpose** spending preserved (source `validator spend(...)` nebula.ak:10,
  `expect Spend` at utils.ak:15; artifact `purpose spending` `.pascard:105` and
  header `purpose: spending` `.pascard:9`). A9 satisfied.
- **Header source-line citations all resolve:** nebula.ak:20-55 ✓,
  nebula.ak:16-18 ✓ (PaymentDatum construction), types.ak:16-25,57-84 ✓,
  utils.ak:14-66,91-107 ✓, validation.ak:18-55,76-102,168-258,332-341 ✓,
  constants.ak:1-25 ✓.

## Class 2 — Surface legality (blocking): PASS

Every construct is sanctioned; no invented syntax; no cross-language leakage.
Form-by-form against the two registers:

- `(** … *)` provenance header — PAS-02 (FC05/FC06 form; FC06
  `port.pascard:1-4` sets the shape).
- Shell = PAS-17 **shell 2** exactly: `program Nebula;` / `params Context` /
  `purpose spending` / `type … record … end;` + `type A = (…);` / `begin … end.`
  (`.pascard:103-111,125`) — the pinned CU-105/CU-019/CU-029/CU-041/CU-112
  shape; verified against accepted `CU-105-opshin-example-marketplace.pascard:73-81`
  clause-for-clause. No era clause, no hybridization.
- `type TradeDatum record owner: PaymentKeyHash; requested_lovelace: Integer;
  end;` — PAS-04, verbatim the FC01-claim shape
  (`FC01-vesting/pascard/claim.pascard:3-6`); field types PaymentKeyHash and
  Integer are the only evidenced field types (PAS-04 DON'T respected).
- `type TradeAction = (Sell, Buy, Cancel);` — PAS-04 action-enum form
  (FC05 `vault.pascard:13`, FC06 `port.pascard:14`).
- `case Context.Redeemer of` with bare labels and `begin … end` branches —
  PAS-06; punctuation identical to FC05 `vault.pascard:15-26`: non-final
  branches close `end;` (`.pascard:115,119`), final branch bare `end`
  (`.pascard:123`), case closes bare `end` (`.pascard:124`), program `end.`
  (`.pascard:125`). Exhaustive over the declared enum, no default branch.
- `require Context.Tx.ValuePaidToAtLeast(Datum.owner, Datum.requested_lovelace);`
  — PAS-12 (FC05 `vault.pascard:19` verbatim idiom; recipient and minimum both
  from the datum).
- `require Context.Tx.SignedBy(Datum.owner);` — PAS-08 (FC01
  `claim.pascard:8` verbatim idiom; signer named via a datum field, not a free
  identifier).
- Bare `accept` with no semicolon at each branch end — PAS-07.
- Absence scans (grep-equivalent by full read): no `reject(`, no `if/then/else`,
  no loops, no arithmetic operators, no compound `and`/`or` conditions, no
  `Option`/`Some`, no `uses`, no `plutus v3`, no `var`/`as` locked-register
  plumbing mixed in, no Aiken `when … is`/`expect`/`->`, no `data variant`,
  no embedded UPLC, no pseudo-imports. W3 minting-route trap N/A: the artifact
  uses no `MintsExactlyOne`/`AuthoritySpent` form and composes no v3 pragma.
- The artifact parses clean on today's route (class 6) — consistent with
  route-register-only forms; A3 judged by sanction and every form is sanctioned.
- Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`) checked for pascard-relevant
  sanctions (text-extracted and read around all 31 PasCard mentions): LD-P2
  "One Pascal type section; declarations never select a route" — satisfied (one
  type block, sequential declarations, no route-selection spelling); LD-P3
  "PaymentKeyHash values use an explicit typed constructor" — not applicable,
  the artifact carries no PaymentKeyHash literal (no consts at all; the
  `owner: PaymentKeyHash` datum field declaration matches the locked fixture's
  own `beneficiary: PaymentKeyHash` record shape); LD-P4 inclusive subranges —
  unused. The locked boundary (uses/plutus v3/params ctx/two checked `as`
  casts) is the locked-register form; this artifact correctly does not mix it
  into a route-register shell (no hybridization, PAS-17). The corpus style
  guide sanctions both registers, and every form here sits in the route
  register with accepted W1/W2 campaign precedents.

## Class 3 — Idiomaticity (quality): PASS, no findings

Reads like the canonical FC05 vault / CU-105 marketplace artifacts: PascalCase
program name derived from the unit slug (CU-048-nebula → `Nebula`, PAS-14);
PascalCase type names; lowercase record fields; one condition per line; final
bare accept per branch; header carries the FC06-style strategy + datum-ABI
narrative. No non-idiomatic-but-legal constructs found; no campaign-convention
deviation without justification (see O-1/O-2 for the two near-deviations, both
disclosed and both matching accepted precedent).

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was
audited; none overstated, none fabricated:

- VERIFICATION.md pascard block (exit 0, parsed-clean, diagnostic
  `name: Nebula`) reproduced exactly — see class 6 command and output.
- All corpus line citations verified against the actual files (listed in
  class 1). The constants record is byte-exact.
- Net-relation sentences (PAS-19 requirement) present and logically correct
  for all three branches (LIMITATIONS.md:21,27,30; header `.pascard:89-94`).
- The W3-selection scope claim verified verbatim:
  `waves/W3-selection.md:95` does bundle "nebula.ak + oneshot.ak + 11.5KB
  validation lib; split names nebula.ak main", and translating only the pinned
  source-path is the correct scope for this unit (the ask's source of record
  is nebula.ak).
- Lane uncertainties honestly flag the semantic readings that are not
  mechanically proven (SignedBy ≈ `list.has(extra_signatories)`; the
  re-spelled-ABI framing of the acceptance relation; decode behavior).
- SOURCE.md "Provenance verified by lane: yes" is corroborated: the
  source-sha256 in the header matches the actual nebula.ak hash (verified
  twice, see SHA256SUMS).

## Class 5 — License/provenance (blocking): PASS

Header (`.pascard:1-13`) carries every A1 field: unit-id CU-048-nebula,
corpus-row CC-0048, source-repo spacebudz/nebula, source-commit
4226eae252f35288e2f082ebff72e1573f72f7e1, source-path
contract/src/nebula/validators/nebula.ak, source-sha256 (verified match),
license MIT (verified against the corpus repo's LICENSE file, which reads
"MIT License"), base-commit 2c2700dcc…, date 2026-09-27, lane
w3-cu-0048-pascard, reviewer `queued`-with-disclaimer. MIT is permissive —
no GPL/AGPL hygiene issue (A8). The reviewer field's leading token is
`queued`; the parenthetical disclaims self-acceptance and is verbatim the
accepted W2 CU-105 form (`CU-105….pascard:13`) — this is a round-1 artifact,
so no reviewer id is expected and none is filled (PAS-21(1) respected).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate for pascard: command
`dune exec pascard -- parse <artifact>` (via `_build/install/default/bin/pascard`),
exit 0, mechanical state parsed-clean, first diagnostic line `name: Nebula`.
I reproduced it myself:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.pascard
name: Nebula
params: [Context]
body: [case]
EXIT=0
```

Run from `/Users/angerman/Projects/zw3rk/cabol`. Exit 0 and first diagnostic
line `name: Nebula` — the recorded data is genuine and matches exactly.

**A6 determination: a6_confirmed = true.** Every form the artifact uses is
authority-sanctioned (route register: FC01/FC05/FC06 idiom + PAS-17 shell 2,
per class 2), and there is no parse failure to reproduce — the artifact parses
clean on today's route, which is the expected behavior for route-register
forms (style-guide parse-gate note). The route accepts, so this is a plain
ACCEPT, not accepted-pending-route.

## Checks run (all executed in this session)

1. `shasum -a 256` on the artifact, the corpus source, and the locked fixture —
   artifact `64655819…309b4a` (matches ask), source `090b3485…38ae` (matches
   ask), fixture `3a8ae2ce…6196` (matches style-guide pin).
2. `_build/install/default/bin/pascard parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.pascard`
   from `/Users/angerman/Projects/zw3rk/cabol` — exit 0, `name: Nebula`.
3. Full reads with line-level citation audit: nebula.ak, types.ak, utils.ak,
   validation.ak, constants.ak (corpus root, read-only).
4. Full reads: artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. Style-authority reads: `sections/pascard.md` (all rules PAS-01..PAS-21),
   locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard`,
   `FC01-vesting/pascard/claim.pascard`, `FC05-vault-claim-cancel/pascard/vault.pascard`.
6. Precedent reads: `CU-047-jpg-store-contracts-v3.pascard`,
   `CU-105-opshin-example-marketplace.pascard` (fail-open and shell-2/
   ValuePaidToAtLeast/Address-coarsening precedents all verified real and as
   described).
7. `grep -n "CC-0048\|CU-048\|nebula" waves/W3-selection.md` — row 20 verified
   (MIT, pinned path, bundled-lib row-note).
8. `head -5` of the corpus repo LICENSE — MIT confirmed.
9. `shasum -a 256` of the three companions for SHA256SUMS (below).
10. `shasum -a 256` of `sections/pascard.md`, `REVIEW-RUBRIC.md`, and
    `PHASE8-DESIGN-ACTIONS.html` — all three match the pre-seeded dossier
    SHA256SUMS (lines 7-9); all 9 lines of that file are now verified by my
    own computation, so the file was left as found.
11. Phase 8 authority text extraction (python3 re/html over
    `PHASE8-DESIGN-ACTIONS.html`) with all PasCard-mention contexts read —
    LD-P2/LD-P3/LD-P4 and the locked-boundary lock check, see class 2.

## What I did NOT check

- The four sibling-language artifacts of CU-048 (cabol/abas/karda/clog) —
  outside this review's scope (one artifact per review).
- Anything beyond the parse gate on the mechanical route (no compile/execute;
  the ask names only `pascard parse`, and I ran exactly that).
- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — deliberately not opened, both
  because they are read-only to me and to avoid anchoring the verdict on
  recorded status rather than evidence.
- The controller's "120/120 provenance_ok" claim in SOURCE.md — a campaign-
  ledger statistic; this unit's own provenance was verified independently.
- The translator's self-report — not in the repo; not requested; not
  reconstructed.
- Decode/codegen semantics of `Datum`/`SignedBy`/`ValuePaidToAtLeast` beyond
  the recorded readings — no mechanical oracle was run; the artifact's
  readings are disclosed as semantic readings in LIMITATIONS.md uncertainties
  and are consistent with the accepted CU-047/CU-105 precedents.

## Non-blocking observations (explicitly not findings)

- **O-1 (reviewer field).** `.pascard:13` reads
  `queued (a senior review is pending; you never self-accept)` — leading token
  `queued`, parenthetical a non-self-acceptance gloss, verbatim the accepted
  CU-105 W2 form. Round-1 artifact ⇒ `queued` is the correct register; no
  reviewer id is filled. No action.
- **O-2 (lane id).** `w3-cu-0048-pascard` vs PAS-21(2)'s literal
  `wave-<unit-slug>-pascard` spelling — disclosed in LIMITATIONS.md:36, matches
  the controller's pinned ask token and the accepted W2 convention
  (`w2-cu-047-pascard`, `w2-cu-105-pascard`). No action.
- **O-3 (Sell fail-open posture).** PAS-19(c) read strictly names "no-op-ish
  accept" sources; the Sell source leg is a real conjunctive check. But the
  style guide's own rung-(c) precedent (CU-084: a source that "rejects when
  the mint check fails" rendered as bare accept) and the accepted CU-047-Buy
  precedent establish the campaign's operative reading: bare accept when
  nothing of the leg is expressible and this surface has no reject statement
  (PAS-15(4)) — any added require would fabricate policy. Header + LIMITATIONS
  record it with the net relation. Judged acceptable; also the only direction
  consistent with campaign precedent — a fail-closed Sell would require an
  unsatisfiable require, i.e. invented policy, which PAS-19/plan §3 forbid.
  Noted for the controller: the cardalog sibling took fail-closed and flags
  the cross-language divergence (LIMITATIONS.md:88) — a per-unit controller
  reconciliation item, not a defect of this artifact.

## Verdict

**ACCEPT.** The artifact may be recorded accepted (plain ACCEPT; the route
accepts it, so accepted-pending-route does not arise). a6_confirmed = true.

# REVIEW — CU-172-marlowe-example-atomic-swap × pascard (W6 review round 1, campaign plan T-21)

**VERDICT: ACCEPT** — a6_confirmed: **true** (every form authority-sanctioned; parse-clean
reproduced and logged exactly). Because the route accepts the artifact (parse exit 0,
reproduced by me), this is a plain `accepted` record, not `accepted-pending-route`.
Zero blocking findings in all six rubric classes; two non-blocking idiomaticity
observations recorded below for the controller.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md) after the Kimi allowance was exhausted; date
  2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W6 round 1.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.pascard`
  (191 lines; sha256 `3c12762effad805ff79008edad31735e038f23a23c56ddf070b2b74e818be23c`,
  verified by me — check 1 below).
- **Corpus source of record:** `marlowe-lang/marlowe-cardano` @ `99f432d8ef9dbd1b52b7fa089254de15913b490f`,
  `marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml` (187 lines; sha256
  `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b`, verified by me —
  check 2 below; read in full).
- **Bias control:** the translator's self-report is not in the repo and was not requested
  or reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality and
  none credited as proof.

---

## 1. Fidelity (blocking) — PASS

W6 row-shape note honored: the corpus source is a marlowe-cli test-driver yaml whose only
on-chain content is the Marlowe contract inlined in the `Initialize` source block
(yaml:36-89); fidelity was judged against that contract under the pinned Marlowe V1
semantics the artifact cites (all citations re-verified by me — §"Honesty" check 8) and
the declared PAS-20 subject selection.

Every policy-bearing element of the source traced:

| Source element (yaml line, verified by me) | Artifact trace |
|---|---|
| Deposit 1: party/into_account role `Ada provider`, `multiply: 1000000 times: 30` (:37-47, values :40-42) | `AdaProviderDeposit` arm, `require Context.Tx.SignedBy(Datum.adaProvider);` (`.pascard:179-182`); amount leg = const `adaAmount = 30000000` (:170); exact-amount/into-account legs fail-open — disclosed (header :114-118, LIMITATIONS.md:23) |
| Deposit 2: role `Other provider`, 25 ADA, own account (:50-60, values :53-55) | `OtherProviderDeposit` arm (:183-188); const `otherAmount = 25000000` (:171); value legs fail-open — disclosed via the net-relation "deposit-less applications the source rejects are accepted here" (header :151-159) and the state-threading gap (header :134-143, LIMITATIONS.md:24) |
| Pay 1: 30 ADA from Ada provider's account to Other provider (:62-72) | `require Context.Tx.ValuePaidToAtLeast(Datum.otherProvider, adaAmount);` (:185) — first, source order; at-least widening recorded, never tightened (header :119-132) |
| Pay 2: 25 ADA from Other provider's account to Ada provider (:74-84) | `require Context.Tx.ValuePaidToAtLeast(Datum.adaProvider, otherAmount);` (:186) — second, source order |
| `close` (:85) + close-payout distribution/Withdraw (:165-185) | Dropped as disclosed gap (4) (header :144-149, LIMITATIONS.md:25) |
| Outer fence `timeout: 1929587625000` → close (:88-89); inner fence `1961123625000` → close (:86-87) | Dropped as capability gaps with exact literals recorded in header :66-80 and LIMITATIONS.md:22; the PAS-16 inversion argument is correct — I verified Semantics.hs: the arm needs `endTime < timeout` (strict upper bound) and only lower-bound `StartsAfter`/`StartsAtOrAfter` are evidenced (style guide PAS-16; confirmed by the accepted CU-138 review's own register sweep, `reviews/w2-r1/CU-138-...-pascard/REVIEW.md:64,142-145`) |
| `of_token` ADA `''`/`''` (:43-45, :56-58) | Implicit, disclosed (header :90-92) |
| Role-token authorization (Mint :21-27, parties :39/:52) | Relocated to datum key hashes in source role appearance order (`.pascard:172-175`), disclosed as an incommensurable trust-model change (header :82-92, LIMITATIONS.md:26) — matches PAS-21(3) |
| Driver operations (testName, CreateWallet/Fund/Mint/AutoRun/CheckBalance/Prepare/Withdraw, :3-31, :91-185) | Dropped per PAS-20/PAS-15(14), disclosed (header :19-36, :147-149) — subject selection consistent across the unit's five languages per SOURCE.md |

Both folded literals verified exact: 1000000×30 = 30000000 and 1000000×25 = 25000000
(`Types.hs` MulValue FromJSON `multiply`/`times` verified — check 8; the driver's own
Prepare states `that_deposits: 30000000` at :115 and `25000000` at :142 — verified).
The redeemer ABI (2 constructors in when-tree arm order, an artifact-side ABI for
Marlowe's dynamic input list) follows PAS-18 and is fully disclosed (header :38-47);
the contract genuinely declares no other input constructor — I read the whole when-tree
(:36-89): only the two IDeposit cases exist. Net acceptance relation (weaker in
time/state/deposit legs, stronger on swap-arm tx shape, incommensurable on
authorization) — each direction independently confirmed against the semantics I read
(exact-match deposit apply at `Semantics.hs:684-685`; `min balance amountToPay` partial
pay; `endTime < timeout` fence). No silent simplification found; purpose `spending`
preserved (A9).

## 2. Surface legality (blocking) — PASS (A3 judged by sanction, and the route also accepts)

Every construct sanctioned by the style guide's two registers and accepted precedent:

- PAS-17 **shell 2** clause order exact: `program` / `params Context` / `purpose spending`
  / consts / types / `begin … end.` (`.pascard:167-190`). The consts+record+enum arrangement
  in shell 2 is the **accepted CU-205 shape verbatim** (`CU-205-donation.pascard:70-90`,
  W2-r2 ACCEPT): `const … : Integer = …;` (CU-205:73 `const minAda: Integer = 1000000;`),
  record then action enum.
- `params Context` (FC05:6), `purpose spending` (FC07:3, PAS-03), record type (FC01
  claim:3-6), constructor enum (FC05:13), `case Context.Redeemer of` bare-label dispatch
  (FC05:15-26, PAS-06) with exact punctuation — non-final branch `end;` (:182), final
  branch bare `end` (:188), case bare `end` (:189), program `end.` (:190).
- `Context.Tx.SignedBy(Datum.f)` (FC01 claim:8, PAS-05/08 route register);
  `Context.Tx.ValuePaidToAtLeast(party, amount)` (FC05:19, PAS-12) — the const amount
  operand is accepted precedent (CU-205:74 `ValuePaidToAtLeast(donor, minAda)`, W2-r2
  ACCEPT, its review sanctioning "const/field arguments").
- One condition per `require` line, final bare `accept` (PAS-07). No `and`/`or`, no
  arithmetic, no if/loops/reject, no invented accessor, no cross-language leakage, no
  second `program` (PAS-01).

## 3. Idiomaticity (quality) — PASS, two non-blocking observations

Reads like FC05-vault / CU-205: consts → record → enum → guarded arms, one require per
line. Program name `MarloweExampleAtomicSwap` derived from the unit slug (PAS-14);
PascalCase types, lowercase fields/consts/keywords.

1. **(non-blocking) Lane id `wave-cu-0172-pascard`** (`.pascard:12`) deviates from the
   campaign-wide accepted convention `wN-cu-NNN-pascard`, which I surveyed across every
   accepted artifact: `w1-cu-0001-pascard` (CU-001), `w2-cu-205-pascard` (CU-205),
   `w3-cu-092-pascard` (CU-092), `w4-cu-0142-pascard` (CU-142), `w5-cu-0162-pascard`,
   and even same-wave `w6-cu-169-pascard`/`w6-cu-234-pascard`. Mitigations: PAS-21(2)'s
   literal text is `wave-<unit-slug>-pascard` (so the `wave-` prefix has style-guide
   cover and the id is unit-based), the pilot used 4-digit padding
   (`pilot-cu-0005-pascard`, CU-005), and LIMITATIONS.md:29 records the uncertainty
   honestly ("follows the CU-170/171 zero-padded pattern; no coverage.jsonl exists in
   the campaign dir to confirm" — true: no coverage.jsonl exists in the campaign dir).
   The controller may normalize to `w6-cu-172-pascard` at recording; not a REVISE
   trigger — the field is present, unit-derived, and matches the style guide's stated
   form.
2. **(non-blocking) Enum type name suffix** `AtomicSwapInput` (`.pascard:176`) where
   every exemplar/accepted artifact names its dispatch enum `…Action` (FC05
   `RecoveryAction`, FC06 `HashlockAction`, CU-205 `DonationAction`, CU-005
   `AuctionAction`). Descriptive and PascalCase (PAS-14 does not pin a suffix), and the
   `Input` framing is grounded in the disclosed Marlowe input-ABI reading. Cosmetic.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header audited:

- **check 8 (semantics citations)** — all six verified accurate at the pinned repo:
  `Semantics.hs:684-685` is exactly the IDeposit exact-match
  (`accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount == evalValue …`);
  `:607-612` covers `paidAmount = min balance amountToPay` + `ReducePartialPay`;
  `:623-629` covers `endTime < timeout` → `NotReduced`, `timeout <= startTime` →
  timeout continuation, straddling → `AmbiguousTimeIntervalReductionError`;
  `Safety/Transaction.hs:147-156` role payment → `payoutAddress` with
  `(rolesCurrency, role)` datum; `:167-171` role input → one `(rolesCurrency, role)`
  token; `Types.hs:608-610` `MulValue <$> multiply <*> times`.
- **Yaml line citations** — every one I checked is accurate (:37-47, :50-60, :40-42,
  :53-55, :62-72, :74-84, :85, :86-87, :88-89, :21-27, :39, :52, :43-45, :56-58, :5-19,
  :115, :142, :165-185, :36-89, :91-185; ":3-31" bundles the `operations:` block through
  the Initialize op header — no policy content misstated).
- **LIMITATIONS pascard section** matches the artifact body arm-for-arm; the net
  acceptance relation is stated and correct (PAS-19); LIMITATIONS.md exists (A10) even
  though every gap is already in the header.
- **No fabricated verification**: VERIFICATION.md's pascard record matches my own
  independent run exactly (check 6). No overstated fidelity found anywhere.

## 5. License/provenance (blocking) — PASS

Header (`.pascard:1-13`) carries every A1 field: unit-id, corpus-row CC-0172, repo,
pin `99f432d8ef9d…`, path, source-sha256 (verified), license Apache-2.0 (matches the
row; permissive — no A8 hygiene issue), purpose spending, base commit `2c2700d…`,
date 2026-09-30, lane, `reviewer: queued` — correct for a round-1 artifact that has not
been through an earlier review round (PAS-21(1)). SOURCE.md agrees.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md:16-21 records command, exit 0, mechanical state `parsed-clean`, first
diagnostic `name: MarloweExampleAtomicSwap`. I reproduced the gate myself (check 6):
same exit, same first diagnostic line. No unlogged failures. A5 satisfied.

---

## Checks run (all executed this session)

1. `shasum -a 256 …/CU-172-marlowe-example-atomic-swap.pascard` →
   `3c12762effad805ff79008edad31735e038f23a23c56ddf070b2b74e818be23c` (matches the ask).
2. `shasum -a 256 …/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml` →
   `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b` (matches the row).
3. Read the corpus yaml in full (187 lines) and traced every policy element (§1 table).
4. Read the artifact in full (191 lines); compared each form against the locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, FC01-claim, FC05-vault, and
   the PAS-01..PAS-21 rules.
5. Verified accepted-precedent verdicts and forms: CU-138 (W2-r1 ACCEPT; upper-bound
   fence fail-open + register sweep), CU-142 (W4-r2 ACCEPT; unused params not carried as
   dead datum fields), CU-205 (W2-r2 ACCEPT; shell-2 consts+record+enum, const-argument
   ValuePaidToAtLeast), CU-092 (W3-r1 ACCEPT; one-validator-per-file) — by reading the
   review dossiers and artifact bodies.
6. `_build/install/default/bin/pascard parse …/CU-172-marlowe-example-atomic-swap.pascard`
   (from repo root) → output `name: MarloweExampleAtomicSwap` / `params: [Context]` /
   `body: [case]`, **exit 0** — matches VERIFICATION.md exactly.
7. Lane-id convention survey: `grep -h '^   lane:'` over all corpus-idiomatic pascard
   artifacts → W1-W6 accepted convention `wN-cu-NNN-pascard`; `wave-cu-0NNN-pascard`
   appears only in the unreviewed W6 Marlowe subgroup.
8. Read the cited Marlowe semantics blocks at the pinned repo (Semantics.hs ~600-635,
   ~678-690; Safety/Transaction.hs 145-172; Types.hs 605-612) — all six citations
   accurate (§4).
9. Grep of `PHASE8-DESIGN-ACTIONS.html` for the artifact's surface forms → only prose
   `SignedBy` mentions; the file carries no pascard syntax register, so sanction was
   judged via the style guide's two registers as PAS instructs.

## What I did NOT check

- The four sibling-language artifacts of this unit (cabol/adabasic/karda/cardalog):
  out of scope for this per-artifact pascard review; their VERIFICATION.md records were
  not re-run.
- Any check/compile route beyond the `parse` command the ask names; no dune build or
  make was run (per instructions).
- Campaign ledgers: `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md` do not exist in the campaign
  directory (verified by listing) — no ledger reconciliation was possible; none needed
  for this verdict.
- The translator's self-report (bias control — not in repo, not requested).
- Marlowe semantics beyond the cited regions (I read each cited block plus surrounding
  context, ~40 lines per region).
- The corpus catalogue's own CC-0172 row fields beyond the data supplied in the ask
  (repo/pin/path/sha all independently verified against the local corpus checkout).

## A6 determination

True: every locked-surface form the artifact uses is authority-sanctioned (style-guide
registers + accepted precedent, §2), and the mechanical gate was reproduced by me and
logged in VERIFICATION.md (exit 0 / parsed-clean, §6). Since the route accepts, record
as plain `accepted`.

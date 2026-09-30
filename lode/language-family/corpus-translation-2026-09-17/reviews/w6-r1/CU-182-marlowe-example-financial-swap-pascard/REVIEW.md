# Senior review — CU-182-marlowe-example-financial-swap x pascard (W6 round 1)

**VERDICT: ACCEPT** (a6_confirmed = true; parses clean on today's route, so this is a
plain ACCEPT, not accepted-pending-route)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-30.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches the
  artifact header's `base-commit` field).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.pascard`
  (sha256 32b31ee4ff1e87921f28f305c84cb6a7df9560f88e98efa82ccff2e0fc8f5f2e —
  verified by shasum this session, matches the ask).
- Corpus source: `marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml`
  @ marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f, read in
  full this session; sha256 verified = 01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b
  (matches the corpus row and the artifact header).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; plan §9 bias control — translator self-report neither requested nor
  consulted; SOURCE.md/LIMITATIONS.md audited as controller-assembled claims, none
  credited as proof).

## Findings

None in any of the six classes. Verdict ACCEPT per rubric §2 ("zero findings in all
six classes").

## Class-by-class evidence

### 1. Fidelity (blocking) — PASS

Source of record read in full (`swap-of-ada-for-ada.yaml`, 186 lines). Subject
selection per PAS-20: the row's only on-chain policy is the Marlowe contract
inlined in the Initialize source block (yaml:36-89, verified); the surrounding
CreateWallet/Fund/Mint/Prepare/AutoRun/CheckBalance/Withdraw operations
(yaml:3-31, :91-185, verified) are test-driver effects — consistent with the
unit's other languages per SOURCE.md.

- Amounts: `adaAmount = 30000000` and `otherAmount = 25000000` are the correct
  folds of the source's `multiply: 1000000 / times: 30` (yaml:41-42) and
  `times: 25` (yaml:54-55); the driver's own Prepare states the folds
  (`that_deposits: 30000000` yaml:115, `25000000` yaml:142 — both verified).
  No surface arithmetic written (PAS-15(11) respected); the fold is a literal.
- Pay legs and direction: source pays 30 ADA from Ada provider's account to
  Other provider (yaml:62-72) then 25 ADA from Other provider's account to Ada
  provider (yaml:74-84), then `close` (yaml:85). Artifact demands
  `ValuePaidToAtLeast(Datum.otherProvider, adaAmount)` then
  `ValuePaidToAtLeast(Datum.adaProvider, otherAmount)` (artifact:199-200) —
  correct amounts, payees, and source order.
- Redeemer ABI: the contract's only two consumable inputs are the two Deposit
  cases (yaml:37-47, :50-60; no IChoice/INotify arms exist in the yaml —
  verified), declared in source-appearance order (artifact:190) — PAS-18
  satisfied, nothing dropped. The Marlowe redeemer being a dynamic input list is
  disclosed as an artifact-side ABI in the header (artifact:46-55).
- Time fences: outer 1929587625000 (yaml:88-89) and inner 1961123625000
  (yaml:86-87), both `timeout_continuation: close` — dropped and recorded in
  LIMITATIONS.md (pascard section, item 1) with accurate grounding: I read
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs` at the pinned repo —
  line 623 is `if endTime < timeout` (arm appliable only while interval end is
  strictly before timeout) and line 627 is `if timeout <= startTime` (timeout
  continuation), exactly as cited. Only lower-bound validity views exist on this
  surface (grep of `examples/family/contracts` pascard: `StartsAfter` FC06:23,
  `StartsAtOrAfter` FC01:9/FC05:18 — no upper-bound view), so the
  direction-inversion argument for not spelling the fences is correct.
- Deposit-arm exact-amount/into-account legs fail-open — recorded (LIMITATIONS
  item 3); Semantics.hs:684-685 verified to be the `applyAction` IDeposit EQUAL
  match (`amount == evalValue env state val` plus account/party/token equality).
- State threading gap (arms fireable out of order, swap arm fireable without
  the outer deposit or the 30 ADA held; source's second pay is
  `min balance amountToPay` = ReducePartialPay) — recorded (LIMITATIONS item 2);
  Semantics.hs:607-612 verified to be exactly that `min balance amountToPay` /
  ReducePartialPay block.
- Authorization: role-token presentation → datum-named PaymentKeyHash signature
  recorded as an incommensurable trust-model change (LIMITATIONS item 5); no key
  literals invented (roles are datum fields, artifact:187-188; the source fixes
  no keys — wallets created at test time, yaml:5-19). Transaction.hs:167-171
  (role-party input carries one (rolesCurrency, role) token) and :147-156
  (role payout settles at payoutAddress with (rolesCurrency, role) datum)
  verified as cited.
- Payout-timing deviation (both counterparty payments demanded in the
  input-applying tx; source pays via the payout validator + driver Withdraws,
  yaml:165-185) — recorded (LIMITATIONS item 4), AtLeast kept as a recorded
  widening, never tightened to equality.
- Role Mint (yaml:21-27), close-payout distribution, ADA token identity
  (currency_symbol ''/token_name '') — all recorded (LIMITATIONS items 6-7).
- Net acceptance relation stated per PAS-19: "neither weaker nor stronger in
  general" with the weaker/stronger/incommensurable decomposition (LIMITATIONS
  item 8, header artifact:163-178).

No silent simplification found: every dropped or widened leg I could identify in
the source has a corresponding LIMITATIONS entry.

### 2. Surface legality (blocking) — PASS

The file is PAS-17 shell 2 exactly: `program N;` / `params Context` /
`purpose spending` / consts / types / `begin … end.` (artifact:181-204) — same
clause order as the accepted CU-019 artifact
(`CU-019-cardano-foundation-template-factory-aike/...pascard:36-45`). Every
construct is in a sanctioned register:

- `(** … *)` provenance header (PAS-02, FC06 form).
- `type … record … end;` (PAS-04, FC01-claim:3-6 form) and
  `type FinancialSwapInput = (…);` action enum (PAS-04, FC05:13/FC06:14 form).
- `const adaAmount: Integer = 30000000;` typed scalar consts — accepted
  outside-W6 precedent CU-205-donation:77 (`const minAda: Integer = 1000000;`),
  and CU-205:73-80 is an exact structural match for this file's arrangement
  (consts then record then enum then begin).
- `case Context.Redeemer of` dispatch with bare constructor labels and FC05
  punctuation (artifact:192-204: non-final branch `end;` :196, final branch bare
  `end` :202, case bare `end` :203, program `end.` :204) — PAS-06.
- `Context.Tx.SignedBy(Datum.adaProvider)` (PAS-08, FC01:8 form);
  `Context.Tx.ValuePaidToAtLeast(…, const)` (PAS-12, FC05:19 form; const operand
  has accepted precedent CU-205:86 `ValuePaidToAtLeast(donor, minAda)`).
- No invented or dossier-only syntax: no `unit`/`validator`/`data variant`, no
  `if/then/else`, no loops, no `reject`, no compound conditions, no arithmetic
  operators, no `PosixTime`, no cross-language leakage (checked by reading the
  whole 204-line artifact).
- Naming per PAS-14: PascalCase program/type/constructor names, lowercase
  fields and consts, lowercase keywords; `FinancialSwapInput` matches the
  accepted `XxxInput` redeemer-enum convention (CU-142:127, CU-143:131,
  CU-145:152, CU-146:91 — all outside W6).
- Artifact is pure printable ASCII (checked: `LC_ALL=C grep -n '[^ -~]'` on the
  artifact returned no matches).

Route acceptance is not the legality test, but note the artifact parses clean
because shell 2 is a route-register shell — expected per the style guide's
parse-gate note ("Route-register artifacts … are expected to parse"), not a sign
of old-register forms.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical FC05/FC06 shape and like accepted corpus artifacts
(CU-205 is structurally identical: consts + record + enum + case dispatch with
SignedBy and ValuePaidToAtLeast guards). Program name derived from the unit slug
in PascalCase (`MarloweExampleFinancialSwap`, PAS-14). No non-idiomatic-but-legal
constructs found; no rewrite suggestions.

### 4. Honesty (blocking) — PASS

Every SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim I could test, tested:

- Source sha256 claim: verified by running `shasum -a 256` on the pinned yaml
  myself (output matches).
- All yaml line citations in the header checked against my full read:
  :36-89 (Initialize contract), :37-47/:50-60 (cases), :62-72/:74-84 (pays),
  :85 (close), :86-87/:88-89 (fences), :21-27 (Mint), :3-31/:91-185 (driver),
  :40-42/:53-55 (folds), :43-45/:56-58 (ADA token), :115/:142 (Prepare folds),
  :39/:52 (role appearance order), :5-19 (wallet creation) — all accurate.
- All Marlowe semantics citations verified at the pinned repo:
  `Semantics.hs:623` (`if endTime < timeout`), `:627` (`if timeout <= startTime`),
  `:607-612` (`min balance amountToPay`, ReducePartialPay), `:684-685`
  (applyAction IDeposit EQUAL match), `:474` (`MulValue lhs rhs -> eval lhs * eval rhs`),
  `Semantics/Types.hs:608-610` (MulValue parsed from "multiply"/"times"),
  `Analysis/Safety/Transaction.hs:147-156` (role payout at payoutAddress with
  (rolesCurrency, role) datum), `:167-171` (role-party input carries one
  (rolesCurrency, role) token) — all accurate, none fabricated.
- Twin-row disclosure verified: the CU-172 pascard header pins the identical
  repo/commit/path/sha256 (read this session). The disclosure in this artifact's
  header (artifact:18-24) is factually correct.
- LIMITATIONS pascard section mirrors the header's disclosures one-for-one; no
  overstatement of fidelity found; net-relation wording present per PAS-19.
- VERIFICATION.md parse data reproduced exactly (see class 6).

### 5. License/provenance (blocking) — PASS

Header (artifact:1-13) carries all plan §8-A1 fields, each verified correct:
unit-id CU-182-marlowe-example-financial-swap; corpus-row CC-0182; repo
marlowe-lang/marlowe-cardano; pin 99f432d8ef9dbd1b52b7fa089254de15913b490f;
path marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml; source
sha256 (matches my shasum); license Apache-2.0 (permissive — no A8 GPL/AGPL
issue, matches the corpus row); base-commit matches the campaign pin; date
2026-09-30; lane `wave-cu-0182-pascard` (unit-based per PAS-21(2)); `reviewer:
queued` — correct for a first-round artifact (not yet through an earlier round).
Purpose `spending` matches the subject (a Marlowe contract validator) per PAS-03.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the pascard gate: exit 0, mechanical state parsed-clean,
diagnostic `name: MarloweExampleFinancialSwap`. I reproduced it myself:

```
$ _build/install/default/bin/pascard parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.pascard
name: MarloweExampleFinancialSwap
params: [Context]
body: [case]
EXIT=0
```

Exit 0 and first diagnostic line match VERIFICATION.md exactly.

### A6 determination

a6_confirmed = true: every locked-surface form the artifact uses is
authority-sanctioned (verified against the locked fixture
`test/family/locked_fc01/family_vesting_claim.pascard`, the FC00-FC07 canonical
examples, the pascard style guide PAS-01..PAS-21, and accepted outside-W6
precedents CU-019/CU-205/CU-142/CU-143/CU-145/CU-146), and the parse run is
reproduced (no failure to log — the artifact parses clean, and that fact plus
the diagnostic is logged in VERIFICATION.md and matches my run). Since the route
accepts the artifact, the verdict is a plain ACCEPT, not accepted-pending-route.

## Checks run (all this session)

1. `shasum -a 256` on the artifact — 32b31ee4ff1e87921f28f305c84cb6a7df9560f88e98efa82ccff2e0fc8f5f2e (matches ask).
2. `shasum -a 256` on the pinned corpus yaml — 01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b (matches corpus row and header).
3. Full read of the pinned yaml (186 lines).
4. Full read of the artifact (204 lines).
5. Full reads of SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
6. `_build/install/default/bin/pascard parse <artifact>` from the repo root — exit 0, `name: MarloweExampleFinancialSwap`.
7. Full reads of the locked fixture and FC05 vault example; grep of validity views across `examples/family/contracts` (only StartsAfter/StartsAtOrAfter exist — confirms the time-fence capability gap).
8. Grep of corpus pascard artifacts for `const .*: Integer`, `ValuePaidToAtLeast`, `type .*Input = (` precedents (CU-205, CU-011, CU-142/143/145/146 — outside-W6 accepted units).
9. Read of CU-019 (shell-2 clause order) and CU-205 (const+record+enum arrangement; const operand of ValuePaidToAtLeast).
10. sed reads of the cited line ranges in `Semantics.hs`, `Semantics/Types.hs`, `Analysis/Safety/Transaction.hs` at the pinned corpus repo (read-only; corpus code never executed).
11. Read of CU-172 pascard header (twin-row disclosure fact-check).
12. `LC_ALL=C grep '[^ -~]'` on the artifact — no non-ASCII bytes.
13. Read of the REVIEW-RUBRIC.md and the pascard style guide (sections/pascard.md); grep of the Phase 8 authority (PHASE8-DESIGN-ACTIONS.html) for pascard-relevant content (locked FC01 fixture normative; LD-P2/P3/P4 — nothing contradicting the artifact's forms).

## Not checked

- The other four languages' artifacts in this unit (cabol/abas/karda/clog) —
  out of scope for this per-language review.
- Whether the campaign controller has reconciled the CC-0172/CC-0182 twin-row
  join — that is controller-level per the disclosures; I verified only that the
  twin-row fact is true and disclosed.
- The translator's self-report (plan §9 bias control — deliberately not
  requested, not seen, not reconstructed).
- `dune build` / `make` (forbidden by the ask); the parse binary used was the
  pre-existing `_build/install/default/bin/pascard`, which existed and ran.
- Deep semantic proof that ValuePaidToAtLeast's route implementation matches
  the FC05 semantics (the route's product behavior is not the legality test per
  the ask; sanction and parse evidence are).
- The W6 sibling artifacts' own review outcomes (CU-170/171/172/174/175/176 are
  reviewer-queued; cited only as siblings, never as accepted precedent — every
  precedent I relied on is an outside-W6 accepted unit or an FC example).

## Non-blocking observations (not findings)

- The two time fences and the whole driver script mean this artifact, like the
  unit's other languages, is a partial-policy stand-in; the disclosures are
  unusually complete and every citation in them checks out.
- The twin-row situation (CC-0172 and CC-0182 pinning the same file) is real
  and disclosed in both the header and LIMITATIONS; how the catalogue joins the
  two rows is the controller's reconciliation, flagged here for the record.

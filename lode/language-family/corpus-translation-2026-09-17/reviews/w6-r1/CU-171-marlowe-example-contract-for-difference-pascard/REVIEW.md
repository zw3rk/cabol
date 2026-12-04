# Senior review — CU-171-marlowe-example-contract-for-difference × pascard (W6 round 1)

**Verdict: ACCEPT** (zero blocking findings across the six rubric classes; a6_confirmed = true — route-clean, every form authority-sanctioned)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.pascard`
- sha256 verified this session: `42a307a0bd8c5bba7c0ca03094245b3d3eff4937586046613a8c7c88b13871b5` (matches the ask)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30; W6 review round 1 (campaign plan T-21); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Bias control: translator self-report neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md audited claim-by-claim against reality, none credited as proof.

## Class 1 — Fidelity (blocking): PASS

Subject selection (PAS-20) is correct and disclosed: the row is a marlowe-cli driver
script; the only on-chain policy it contains is the Marlowe CFD contract inlined in the
`Initialize.source` block (`contract-for-differences.yaml:41-182`, read in full this
session). Every policy-bearing element of that contract is either rendered or recorded:

| Source element | Artifact / record |
|---|---|
| Party margin deposit 20000000 lovelace (yaml:42-50) | `PartyMarginDeposit` arm, `SignedBy(Datum.party)` (artifact:166-169); exact-amount + into-account legs dropped, recorded (LIMITATIONS.md:19, header:99-103) |
| Counterparty margin 30000000 (yaml:53-61) | `CounterpartyMarginDeposit` arm, `SignedBy(Datum.counterparty)` (artifact:170-173); same record |
| First window-open wait, timeout 1645590825000 (yaml:63-65) | `StartsAtOrAfter(firstWindowOpens)` on `FirstPriceReport` (artifact:176) — **inclusive direction verified correct** against `Semantics.hs:627` (`timeout <= startTime`) read by me at the pin |
| First oracle choice, bounds 0..1000000000, owner OracleRoleToken (yaml:67-75) | `SignedBy(Datum.oracle)` (artifact:175); bounds/chosen value uncarried, recorded (LIMITATIONS.md:21, header:42-48) |
| Second window-open wait 1645590885000 (yaml:76-78) | `StartsAtOrAfter(secondWindowOpens)` on `SecondPriceReport` (artifact:181); subsumption claim `1645590825000 < 1645590885000` verified (both waits gate the path to choice 2; the later dominates) |
| Settlement: gt/lt price comparison, let-bound differences, min caps 30000000/20000000, loser-to-winner pays, else close (yaml:89-174) | dropped, recorded in full with exact lines (LIMITATIONS.md:22, header:114-121); the "no payment check could carry them" claim is sound — the winner AND the amount are both functions of the uncarried prices (the equal-price path pays 0), and PAS-13's evidenced redeemer predicates (Sha256, Message) provide no numeric channel |
| Four upper-bound arm fences 1929587625000/1961123625000/2024195625000/2087267625000 (yaml:175-182) | dropped, recorded with values and lines (LIMITATIONS.md:20, header:105-113); "only lower-bound validity views evidenced" corroborated by accepted CU-138's identical finding and the style guide's evidenced forms (`StartsAtOrAfter`/`StartsAfter` only) |
| Role tokens → datum PaymentKeyHash relocation | disclosed as an incommensurable trust-model change (PAS-21(3)), header:73-80, LIMITATIONS.md:26 |
| Driver ops, balances, scenario prices 10000000/25000000 (yaml:270, :294) | excluded as harness effects (PAS-15(14)), recorded with lines |
| Payout-validator Withdrawals (yaml:312-326) | recorded untranslated (PAS-01) |

No silent simplification found; purpose not swapped (spending kept; subject consistent
across the unit per SOURCE.md). Net acceptance relation stated per PAS-19 in both header
(:135-150: "weaker, with one incommensurable axis") and LIMITATIONS.md:26. The
"weaken nothing the source allows" claim for the window gates checks out: a
source-appliable choice requires the `when []` reduction, i.e. interval start ≥ window
timeout (Semantics.hs:627) — exactly `StartsAtOrAfter`; straddling intervals fail both.

## Class 2 — Surface legality (blocking): PASS

Form-by-form sanction audit (the artifact parses clean, so A3 is judged by sanction,
not route acceptance, per the ask):

- PAS-17 shell 2, exact clause order `program / params Context / purpose spending / const×2 / type record / type enum / begin … end.` (artifact:153-163) — pinned by PAS-17 DO examples CU-019/029/041/112 (all accepted, coverage.jsonl) and identical to accepted CU-205:71-82; `params`-then-`purpose` also in FC04:2-3.
- `const firstWindowOpens: Integer = 1645590825000;` (artifact:156-157) — typed constants are Phase 8 sanctioned ("typed constants … keep their Pascal roles", PHASE8-DESIGN-ACTIONS.html PasCard actions); typed const form FC01-refund:3; Integer const accepted at CU-205:77 and CU-011:80.
- `require Context.Validity.StartsAtOrAfter(firstWindowOpens);` (artifact:176,181) — `Context.Validity.StartsAtOrAfter(<Integer>)` is FC05:18; const argument accepted at CU-011:88 (`StartsAfter(deadline)`), CU-019 (SignedBy(const)), CU-205:86 (ValuePaidToAtLeast(donor, minAda)).
- Record with PaymentKeyHash fields (artifact:158-162) — FC01:3-6, FC05:7-12. Action enum (artifact:163) — FC05:13, FC06:14.
- `case Context.Redeemer of` dispatch, bare labels, `begin…end` branches, `end;`/bare `end`/case `end`/`end.` punctuation (artifact:165-185) — PAS-06/FC05:15-26 exact.
- `require Context.Tx.SignedBy(Datum.party)` (artifact:167,171,175,180) — FC01:8/FC05:17.
- Greps: zero tabs; banned tokens (`if/then/else/and/or/reject/for/while/function/procedure/uses/plutus/interface/Option/PosixTime/match/switch`) appear only inside the `(** *)` provenance comment, never in the code body (lines 153-185); no arithmetic operators in code; no cross-language leakage; no invented syntax; no PaymentKeyHash literals at all (LD-P3 not engaged).

## Class 3 — Idiomaticity (quality): PASS

Reads like the closest accepted precedent (CU-205) and FC05: same clause order, branch
shape (guards then bare `accept`), PAS-14 naming throughout — PascalCase
program/types/constructor labels (`MarloweExampleContractForDifference`,
`ContractForDifferenceDatum`, `PartyMarginDeposit`…), lowercase fields and consts
(`party`, `firstWindowOpens`). Const-vs-datum-field choice for the window literals is
the faithful one (source bakes the timeouts as contract literals, not parameters) and
follows the accepted CU-011 source-literal→const precedent; CU-149's datum-field gates
derive from a parameterized source — no inconsistency. No non-idiomatic-but-legal
construct found.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md audited true:

- Source sha256 `d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b` — reproduced by me (`shasum -a 256`, matches the pin).
- All ~25 yaml line citations in header and LIMITATIONS verified against the full source read (e.g. :42-50, :53-61, :64, :67-75, :77, :80-87, :89-99, :101-112, :114-130, :132-142, :144-155, :157-173, :174-182, :25-32, :270, :294, :312-326, :3-32, :184-334) — all exact.
- All 8 Semantics.hs citations verified exact at the pinned repo copy (`marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`): :620 `When _ timeout cont ->`, :623 `endTime < timeout`, :627 `timeout <= startTime`, :630 `AmbiguousTimeIntervalReductionError`, :607 `min balance amountToPay`, :612 `ReducePartialPay`, :685 deposit EQUAL match, :696 choice-id + inBounds match. The lane's disclosed same-repo sibling read (outside the row hash) is accurate, and the inclusive-lower-bound reading it asked the reviewer to confirm is correct.
- VERIFICATION.md pascard record (exit 0, parsed-clean, diagnostic `name: MarloweExampleContractForDifference`) — reproduced exactly by me.
- Precedent characterizations accurate: CU-205 const form, CU-138 "no upper-bound Validity predicate is evidenced … Redeem residual is fail-open in time" (CU-138 header:33-36), CU-142 state-threading/GameParam drops — all accepted artifacts (coverage.jsonl) saying what this header claims.
- The lane honestly labeled its unrun parse gate as "expectation, not a run result" (LIMITATIONS.md:28) — the controller then ran it and my reproduction agrees.

## Class 5 — License/provenance (blocking): PASS

Header (artifact:1-13) carries every A1 field with correct values: unit-id, corpus-row
CC-0171, repo marlowe-lang/marlowe-cardano, pin 99f432d8ef9dbd1b52b7fa089254de15913b490f,
path, source sha256 (verified), license Apache-2.0 (matches corpus row and
waves/W6-selection.md:35), purpose spending, base-commit 2c2700dcc…, date 2026-09-30,
lane, reviewer `queued` — correct for a round-1 artifact (first review; the
queued-plus-reviewer-id form is for artifacts already through an earlier round).
Lane id `wave-cu-0171-pascard` matches coverage.jsonl's lane field verbatim (the rule's
own reconciliation target, PAS-21(2)); noted below as a non-blocking observation.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate; reproduced by me from the repo root:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.pascard
name: MarloweExampleContractForDifference
params: [Context]
body: [case]
EXIT=0
```

Exit 0, first diagnostic `name: MarloweExampleContractForDifference` — exact match with
VERIFICATION.md. Parsed-clean is the expected outcome for a route-register (shell 2,
no era clause) artifact per the style-guide parse-gate note.

## A6 determination

a6_confirmed = **true**. Every form the artifact uses is authority-sanctioned (locked
fixture + FC00–FC07 + PAS-17/04/06/07/08/10/14 + Phase 8 typed-constants ruling +
accepted campaign precedent CU-011/CU-019/CU-205), and the parse outcome (clean, no
failure) is reproduced and logged above. The artifact is route-clean, not
accepted-pending-route.

## Non-blocking observations (no revise demanded)

1. Lane id `wave-cu-0171-pascard` spells the short CC-row form rather than PAS-21(2)'s
   literal `wave-<unit-slug>-pascard`; it matches coverage.jsonl verbatim, the lane
   itself flagged it for controller normalization (LIMITATIONS.md:28), and accepted
   prior waves used yet another spelling (`w1-cu-204-pascard` etc., coverage.jsonl).
   A ledger-normalization action, not an artifact defect.
2. The header leans on W6 sibling CU-170 ("the CU-170 arrangement", "the CU-170 Deposit
   precedent") which is itself still queued — but every borrowed convention is
   independently sanctioned by accepted non-W6 precedent (CU-205 arrangement/const,
   CU-011 const time gate, CU-138 fail-open time, CU-142 state threading), so no
   load-bearing dependence on unreviewed work exists.

## Checks run (this session)

1. `shasum -a 256` artifact → `42a307a0…71b5` (matches ask).
2. `shasum -a 256` source yaml → `d0df1d14…f2e1b` (matches pin).
3. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, `name: MarloweExampleContractForDifference` (reproduces VERIFICATION.md).
4. Full read of `contract-for-differences.yaml` (336 lines); ~25 line-cites verified.
5. Read `Semantics.hs` at the pin, lines 600-700: all 8 cited lines verified exact; inclusive-lower-bound reading confirmed.
6. Greps on the artifact: tabs (0), banned tokens (comment prose only), arithmetic (comment prose only).
7. Read-only `coverage.jsonl` consult: CU-005/017/019/029/041/112 (pilot), CU-011/138/149/204/205 (W1-W2), CU-142 (W4) pascard rows all `accepted`; CU-171 pascard `authored-pending-review`, lane `wave-cu-0171-pascard`, diagnostic matches.
8. Reads: locked fixture `family_vesting_claim.pascard`; FC01 claim+refund, FC04, FC05 vault, FC06, FC07; CU-205, CU-011, CU-149, CU-138, CU-142 artifacts; PHASE8-DESIGN-ACTIONS.html PasCard sections; `waves/W6-selection.md:35`.
9. SOURCE.md, LIMITATIONS.md, VERIFICATION.md full reads (claim-by-claim audit above).

## Not checked

- The unit's non-pascard siblings (.cabol/.abas/.karda/.clog) — outside this per-artifact review's scope.
- Lane-internal process claims ("each lane re-verified independently (5/5 provenance_ok)") — process statements, not artifact properties; the substantive provenance they guard was independently verified by me instead.
- Any route behavior beyond the `parse` gate (no execution/validation semantics were run; corpus code never executed).
- `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl` — not consulted; coverage.jsonl plus direct file reads sufficed.

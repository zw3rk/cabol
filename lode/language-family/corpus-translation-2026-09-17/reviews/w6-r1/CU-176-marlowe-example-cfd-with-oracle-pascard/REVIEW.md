# REVIEW — CU-176-marlowe-example-cfd-with-oracle x pascard (W6 round 1)

**Verdict: REVISE** (one finding, exact correction below; no code change required)

- unit: CU-176-marlowe-example-cfd-with-oracle
- language: pascard
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.pascard`
- reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md),
  after the Kimi allowance was exhausted; date 2026-09-30; W6 review round 1 (campaign plan T-21);
  campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- a6_confirmed: **true** (see §6).

---

## 1. Fidelity (blocking) — PASS, with one record-accuracy defect scored under honesty/provenance (F-1)

Source read IN FULL (345 lines, sha verified): `marlowe-cli/test/inline/role-based/cli/contract-for-differences-with-oracle.yaml`
at pin 99f432d8ef9d. Subject selection (PAS-20): the row's on-chain policy is the Marlowe CFD
contract inlined in the Initialize `source:` block (:41-191); the driver operations (:3-32,
:193-343) are harness effects. Same subject across the unit's five languages per SOURCE.md
purpose lines. Consistent with the ask's W6 model-translation-track framing.

Verified policy-bearing content of the expressible subset:

- Window-open literals: `firstWindowOpens = 1645590825000` = yaml :75; `secondWindowOpens =
  1645590885000` = yaml :88 — exact, as typed consts.
- Inclusive lower-bound direction: `StartsAtOrAfter` is correct for the two `when []` waits.
  Verified at the pinned `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`: :623
  (`if endTime < timeout` → NotReduced), :627 (`if timeout <= startTime` → reduce to
  timeout_continuation), :630 (`AmbiguousTimeIntervalReductionError`). Since endTime ≥ startTime
  always, the source's wait-reduction condition is equivalent to startTime ≥ timeout — the
  artifact's gate is exactly the source's own lower gate; the header's "weaken nothing the
  source allows" claim is sound.
- Second-window subsumption claim (1645590825000 < 1645590885000, both waits on the source path
  to the second choice): verified sound.
- Redeemer ABI: four constructors in when-arm order (PartyMarginDeposit, CounterpartyMarginDeposit,
  FirstPriceReport, SecondPriceReport) — PAS-18 preserved; verified the contract has exactly four
  input-consuming cases (Deposit :51-60, Deposit :63-72, Choice :78-85, Choice :91-98) and NO
  INotify arms (the `when: []` blocks at :74 and :87 have zero cases), so no constructor was
  dropped. Choice names distinct (ADA/USD :83, USD/ADA :95) — no disambiguation needed, as the
  header states.
- SignedBy owners per arm match the source's role owners (party :53, counterparty :65, oracle :85).
- All Semantics.hs citations verified by direct read: :620-630, :623, :627, :630, :607
  (`paidAmount = min balance amountToPay`), :612 (`ReducePartialPay`), :631-632 (Let evaluated at
  reduction), :685 (IDeposit EQUAL-amount match line: `if accId1 == accId2 && party1 == party2 &&
  tok1 == tok2 && amount == evalValue env state val`), :696 (`if choId1 == choId2 && inBounds
  choice bounds`).
- Header line citations spot-checked and correct: margins/notional (:41-48), deposits (:51-60,
  :63-72), choice windows (:74-85, :87-98), revaluation let (:100-116), three-way branch (:118-122
  gt, :151-155 lt, :183 else close), decrease/increase lets and min caps (:124-129, :132-140,
  :157-162, :165-173), loser-to-winner pays (:131-149, :164-182), role-token mint (:25-32),
  wallets (:5-21), Withdraw (:323-335), scenario quotes 1200000/:281 and 700000/:305, ADA token
  identity ''/'' at :57-58, :69-70, :142-143, :175-176.
- Dropped legs all recorded (header gaps 1-5 + LIMITATIONS.md pascard §): four upper fences
  (values/lines correct — see F-1 for the stage labels), settlement arithmetic/branch/min/pays,
  deposit EQUAL+into-account legs, state threading, payout-validator/Withdraw, driver ops and
  scenario numbers. No silent simplification found. Net acceptance relation ("weaker, with one
  incommensurable axis": role-token possession vs datum-named key signature) is accurately
  stated per PAS-19.

## 2. Surface legality (blocking) — PASS

Every form is register-sanctioned; nothing invented; no cross-language leakage:

- Shell = PAS-17 shell 2 exactly (program / params Context / purpose spending / consts / type
  record / type enum / begin…end.), no era clause, no `uses` — the CU-019/CU-029/CU-041/CU-112
  shell-2 arrangement, byte-pattern matching accepted CU-205 (`.pascard:71-82`).
- `const firstWindowOpens: Integer = …;` — typed Integer const, accepted precedent CU-205
  `.pascard:77` (`const minAda: Integer = 1000000;`), PAS-08/PAS-14.
- `type … record … end;` (PAS-04, FC01:3-6), `type … = (…);` action enum (FC05:13, FC06:14).
- `case Context.Redeemer of` bare-label dispatch with `begin…end` branches (PAS-06, FC05:15-26);
  punctuation exact: non-final branches `end;`, final branch bare `end`, case bare `end`,
  program `end.` — matches FC05 `vault.pascard:15-27` read directly.
- `require Context.Tx.SignedBy(Datum.party);` (PAS-08 route register, FC01-claim:8; implicit
  `Datum.<field>` as in accepted CU-205 `.pascard:91`).
- `require Context.Validity.StartsAtOrAfter(firstWindowOpens);` (PAS-10; accepted CU-138
  `.pascard:65`, CU-149 `.pascard:96,101`). Const-in-argument position precedented by accepted
  CU-205 `.pascard:86` (`ValuePaidToAtLeast(donor, minAda)`). The specific composition
  `StartsAtOrAfter(<const>)` first appears in the W6 Marlowe siblings (grep across all pascard
  artifacts: only CU-171/CU-176) — recorded and justified in-header ("the CU-205 minAda const
  form"; the timeouts are contract-fixed literals, not per-instance datum), so it is a sanctioned
  composition, not a deviation-without-justification. Not a finding; noted for the record.
- No `if`, no loops, no `and/or`, no `reject`, no arithmetic, no second program (PAS-15 clean).

## 3. Idiomaticity (quality) — PASS

Naming per PAS-14 (PascalCase program/types, lowercase fields/consts, lowercase keywords);
program name derived from the unit slug (`MarloweExampleCfdWithOracle`, PAS-14, CU-171 pattern);
layout and guard style match FC05/FC06 and the accepted CU-205 body; single-require arm
precedented (FC05 Cancel:22-24). Reads like the canonical examples.

## 4. Honesty (blocking) — one finding (F-1), repairable record inaccuracy; NOT fabrication → REVISE, not REJECT

**F-1 (the review's only finding).** The header's gap (1) misattributes three of the four
dropped upper-bound fences to the wrong source when-blocks, and LIMITATIONS.md:29 simultaneously
claims the wording was "tightened vs CU-171's header (each fence cited with the when-block it
closes)" — a precision claim the header does not deliver.

Mechanical evidence (indent-ownership mapping run over the yaml; a timeout at indent N belongs to
the `when:` at indent N):

| timeout | lines | owning when-block (verified) | header says | verdict |
|---|---|---|---|---|
| 1929587625000 | :190-191 | party-margin deposit when :50 (indent 12) | "closing the first wait" | WRONG — per the header's own "Time legs" paragraph, "the two `when []` time-waits" are :74-75 and :87-88; the first wait's timeout IS 1645590825000 (= firstWindowOpens) |
| 1961123625000 | :188-189 | counterparty-margin deposit when :62 (indent 16) | "closing the ADA/USD choice stage" | WRONG — no reading rescues this; the ADA/USD choice stage is the when at :77 |
| 2024195625000 | :186-187 | ADA/USD choice when :77 (indent 22) | "closing the second wait" | WRONG — the second wait (:87-88) has timeout 1645590885000 |
| 2087267625000 | :184-185 | USD/ADA choice when :90 (indent 28) | "closing the USD/ADA choice stage" | correct |

CU-171 (same-wave anchor) groups the same four values correctly ("deposit windows 1929587625000
and 1961123625000, choice-stage fences 2024195625000 and 2087267625000",
`CU-171-…pascard:106-108`); CU-176's finer per-fence version introduced the errors. Materiality:
the four VALUES and line ranges are correct everywhere (header gap (1) and LIMITATIONS.md:21),
the drop-all-four decision and the net-acceptance claim are unaffected, and the canonical gap
register (LIMITATIONS.md:21) carries no stage labels — so this is a provenance-record accuracy
defect, not a policy defect and not fabricated evidence (hence REVISE, not REJECT). A future
auditor (or a later surface able to express upper fences) reading the header would attach the
wrong fence to the wrong arm, so it must be fixed in the permanent record.

**Exact correction for the revise lane** (comment-only, no code change) — in
`CU-176-…pascard` gap (1), replace the four parentheticals with the verified attributions,
e.g.:

```
1929587625000 (:190-191, closing the party-margin deposit when :50),
1961123625000 (:188-189, closing the counterparty-margin deposit when :62),
2024195625000 (:186-187, closing the ADA/USD choice when :77) and
2087267625000 (:184-185, closing the USD/ADA choice when :90)
```

(or adopt CU-171's correct two-group wording). Controller note: LIMITATIONS.md:29's "tightened …
each fence cited with the when-block it closes" sentence is controller-assembled from the lane
self-report and is falsified by the header as shipped; drop or correct it when reconciling.

All other auditable claims in SOURCE.md/LIMITATIONS.md/VERIFICATION.md tested TRUE, including:
source sha256 (recomputed by me), every Semantics.hs citation (read at the pin), every yaml line
citation listed in §1, the "no INotify arms"/"distinct choice names" claims, the shell-2/era-less
claim, the "parse gate NOT run by lane" disclosure, and the CU-171 same-wave/queued status
(review-log.jsonl has no CU-171 entries — the artifact does not misrepresent an unreviewed
sibling as accepted).

## 5. License/provenance (blocking) — PASS

Header carries all A1 fields with correct values: unit-id, corpus-row CC-0176 (present in
`waves/W6-selection.md:39`, Apache-2.0), repo/pin/path (path matches the local pinned file
read in full), source-sha256 (recomputed: b9d709dd…ce956 ✓), license Apache-2.0 (permissive; no
A8 issue), purpose spending, base-commit 2c2700dcc…, date 2026-09-30, lane
`wave-cu-0176-pascard` (PAS-21(2) format). `reviewer: queued` is correct for a first-round
artifact. Header form is `(** … *)` per PAS-02.

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

Reproduced myself, exactly as the ask names it, from /Users/angerman/Projects/zw3rk/cabol:

```
_build/install/default/bin/pascard parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.pascard
→ name: MarloweExampleCfdWithOracle
  params: [Context]
  body: [case]
EXIT=0
```

Matches VERIFICATION.md's pascard entry (exit 0, parsed-clean, first diagnostic line
`name: MarloweExampleCfdWithOracle`) — honest verification data. There is no parse failure to
log: the artifact is route-register (no era clause) and the route accepts it. A6: every form is
authority-sanctioned (§2) and the gate is reproduced and consistent — a6_confirmed true. On a
REVISE-return, this remains a plain accept-track artifact (the route accepts it), not
accepted-pending-route.

---

## Checks run (all executed this session)

1. `shasum -a 256` artifact → d8259257a4ab3799c306f185bbf8ebd1ffecaa4d35844a04436cce76b9a29ebd (matches ask).
2. `shasum -a 256` pinned source yaml → b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956 (matches ask/header/SOURCE.md).
3. Read the corpus source yaml in full (345 lines).
4. Parse gate reproduction (command + output in §6).
5. Read pinned `Semantics.hs` :600-635 and :678-700; verified all cited lines (:620-630, :623, :627, :630, :607, :612, :631-632, :685, :696).
6. Python indent-ownership mapping of all six timeouts to their when-blocks in the yaml (mechanical).
7. Read locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` and canonical `FC05-vault-claim-cancel/pascard/vault.pascard` in full.
8. Read precedents CU-205 pascard (full), CU-171 pascard (full); grep of `StartsAtOrAfter(`/`StartsAfter(`/const forms across all corpus-idiomatic pascard artifacts; targeted reads of CU-138/CU-142/CU-149 pascard lines.
9. review-log.jsonl (read-only): CU-138 pascard ACCEPT (2026-09-26, W2 r1); CU-205 pascard ACCEPT (2026-09-26, W2 revised); CU-142 pascard ACCEPT (2026-09-28, W4 revised); no CU-171/CU-176 entries; 574/574 historical ACCEPTs carry zero minor findings (ACCEPT = zero findings is the campaign's practiced standard).
10. `grep` W6-selection.md → CC-0176 row present (Apache-2.0).
11. File hygiene: ASCII, zero CR bytes; lines >80 cols only in the provenance header and the 4-constructor enum declaration (no pascard width rule exists; same-wave anchor CU-171 identical).

## What I did NOT check

- No dune build, no make, no other language routes (forbidden by the ask; the unit's four
  sibling-language artifacts are separate review cells).
- No corpus code executed (read-only).
- Upstream repo/commit existence beyond the local pinned checkout (whose sha256 matches the ask;
  no network fetch performed).
- coverage.jsonl / units.jsonl / campaign.lock.json not located in this tree (only
  review-log.jsonl found at `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`, read-only);
  accepted-status claims in this review rest on that file.
- CU-142's and CU-170's internal header texts were not read; their ACCEPT status (CU-142) is from
  the review log, and CU-170 is same-wave unreviewed (disclosed as such by the artifact).
- The Marlowe role-payout-validator architecture claim is taken from the artifact's disclosure
  plus the driver's `Withdraw:` ops; I did not read the Marlowe runtime code to confirm it
  independently.
- The translator's self-report was not requested and not reconstructed (bias control, plan §9);
  SOURCE.md/LIMITATIONS.md claims were audited against reality only.

## Verdict

**REVISE** — one finding (F-1): fix the three wrong fence→stage parentheticals in the provenance
header gap (1) (comment-only; exact replacement text supplied above); no code change, no policy
change. Everything else — fidelity of the expressible subset, surface legality, idiomaticity,
license/provenance completeness, and parse evidence — verified clean. a6_confirmed true. Within
the ≤2-revise-rounds law (this is round 1).

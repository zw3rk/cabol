# Senior review — CU-175-marlowe-example-guaranteed-coupon-bond × karda (W6 round 1)

**Verdict: ACCEPT** — record **accepted-pending-route** (a6_confirmed = true and the
current route rejects the locked surface; rubric §5 / verdict law). Zero blocking
findings in all six rubric classes. Two non-blocking notes recorded below (N-1, N-2);
neither requires a revise round.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
  Review date 2026-09-30. Reviewer is not the author lane.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdicts ACCEPT | REVISE | REJECT).
- **Bias control:** the translator's self-report was not in the repo and was not
  requested or reconstructed. SOURCE.md / LIMITATIONS.md were audited as
  controller-assembled claims, none credited as proof; every load-bearing claim was
  re-derived from the artifact, the corpus source, the pinned repo copy, the style
  authorities, or a command run in this session.

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.karda`
(255 lines; sha256 verified below). Corpus source of record:
`marlowe-cli/test/inline/role-based/cli/coupon-bond-guaranteed.yaml` at
marlowe-lang/marlowe-cardano pin 99f432d8ef9dbd1b52b7fa089254de15913b490f, read in
full this session (343 lines, sha256 verified below).

## Class 1 — Fidelity (blocking): PASS

W6 model-translation track: the corpus row is a Marlowe CLI driver yaml whose on-chain
subject is the contract AST embedded in the `Initialize` block, applied by the pinned
Marlowe V1 semantics. Fidelity was judged against that pinned semantics and the unit's
declared subject selection, per the ask.

Every policy-bearing literal, branch, operator, timeout, party and token of the
on-chain subject is traceable in the artifact, and every inexpressible leg is recorded
in `LIMITATIONS.md` (karda section) with the net acceptance relation stated — no silent
simplification found:

- **Let bindings:** Principal 50000000 (yaml:31-32), Interest 4000000 (yaml:34-35) —
  artifact lines 25-27. ✓
- **Guarantee deposit** `add Principal (multiply Interest 3)` = 62000000 into the
  Lender role account before 1929587625000 (yaml:41-47, 51-52, 176) — artifact lines
  27-30, 80-82, 224-226. The 3× multiplier operator is carried. ✓
- **Lender deposit** Principal 50000000 into the Borrower role account before
  1961123625000 (yaml:55-64, 158), principal then paid from the Borrower account to
  Party Borrower role (yaml:66-75) — artifact lines 30-31, 82-86, 227-229. ✓
- **Lending timeout continuation:** refund of Principal plus three interests to the
  Guarantor role plus close (yaml:158-175) — artifact lines 37-39, 87-91, 229-230. ✓
- **Coupon 1 / coupon 2:** Interest 4000000 each by the Borrower role into the Lender
  account before 1992659625000 / 2024195625000 (yaml:78-87, 101-110, 156, 154), each
  paid from the Lender account to the Guarantor role (yaml:89-98, 112-121) — artifact
  lines 31-33, 91-98, 230-233. ✓
- **Final installment:** `add Principal Interest` = 54000000 before 2055731625000
  (yaml:124-136, 152), paid to the Guarantor role, then close (yaml:138-150, 151) —
  artifact lines 33-35, 98-104, 234-237. ✓
- **Remaining timeout closes** at 2055731625000 / 2024195625000 / 1992659625000 /
  1929587625000 (yaml:152-153, 154-155, 156-157, 176-177) — artifact lines 109-115. ✓
- **Parties are all role tokens** (all 15 party/account sites enumerated at artifact
  lines 42-45 spot-checked against the yaml) and **ada is `''`/`''`** (artifact lines
  39-42; six of the seven identical token sites listed, yaml:48-50, 60-62, 83-85,
  106-108, 132-134, 167-169 — the seventh, yaml:143-145, is the same literal and the
  header claims no exhaustivity). ✓
- **Happy-path Close arithmetic re-derived independently:** Lender account holds the
  untouched 62M guarantee at the final Close (62M in; 4M+4M+54M out through it, net
  zero); `refundOne` returns it; scenario checkpoint Lender 22 ADA (yaml:239-243) +
  62 = 84 ADA (yaml:330-334). Artifact lines 104-109 state exactly this, and
  LIMITATIONS.md line 55 honestly discloses it as narrative (machinery + scenario
  balances), not a policy leg. ✓
- **Driver/off-chain content** (wallets, role-token mint as a minting purpose,
  AutoRun/Prepare builders, Withdraw role-payout redemptions, CheckBalance assertions)
  is recorded as having no on-chain representation, with rule ids (artifact lines
  203-215; LIMITATIONS.md lines 49, 53). Purpose not swapped: spending is the
  expressed purpose; mint/withdrawal purposes are recorded gaps (KRD-15(2)),
  matching the CU-084/CU-201 and CU-138/142/145 precedent postures. ✓

**Semantics citations verified against the pinned repo copy** (read-only,
`.../99f432d8ef9d/marlowe/src/...`, exact line checks by `sed -n`): Semantics.hs:420-425
+ 422-424 (MarloweData record and doc comment "a content of a contract's /Datum/"),
:430 (MarloweParams rolesCurrency), :1039 (`makeIsDataIndexed ''MarloweData
[('MarloweData, 0)]` — the claimed ToData tag 0), :492 (evalValue UseValue), :527-539
(refundOne), :594 (`Close -> case refundOne (accounts state) of`), :623 (`if endTime <
timeout`), :627 (`if timeout <= startTime`), :630 (AmbiguousTimeIntervalReductionError),
:631-639 (Let/boundValues insertion), :657-674 (reduceContractUntilQuiescent), :683-694
with the equality conjunction at :685 (`accId1 == accId2 && party1 == party2 && tok1 ==
tok2 && amount == evalValue env state val`), :720-733 (applyCases, first match wins);
Types.hs (at `Core/V1/Semantics/Types.hs`): :121-126 (Party = Address | Role
TokenName), :170 (Token CurrencySymbol TokenName), :198/:207 (Constant/UseValue),
:298-305 (Contract AST Close/Pay/If/When/Let/Assert), :309-316 (State record),
:337-341 (InputContent IDeposit/IChoice/INotify), :1118 (InputContent ToData tags);
Safety/Transaction.hs (at `Analysis/Safety/Transaction.hs`): :147-155 (Party (Role
role) payments → payoutAddress outputs), :167-171 (roles of the roles currency,
:171), :241-247 (inputsRequiredRoles). All verified present and correctly
characterized. (Nit N-2 below on one range end.)

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is the locked fixture's form
(`test/family/locked_fc01/family_vesting_claim.karda`, sha256-verified exemplar per
style guide):

- Slash `/` comments only (213 header/body comment lines; grep found no `%`
  comments, no `plutus: v3` preamble, no `ctx:` narrowing, no `on Tag:` dispatch, no
  `cast`/`constrTag`/`unwrapJust`, no dossier algebra, no `SIGNER-COUNT`, no
  `require_always`) — KRD-01/KRD-02. ✓
- `imports:`PlutusV3`MarloweDataV1;` (artifact:217) is the fixture's import form
  (fixture:2) — KRD-03(1). The lane-named datum module (not present in any installed
  set in-repo) with its `constrType` shape declared in the header (tag 0, fields
  marloweParams/marloweState/marloweContract in source field order) is the exact
  convention of the prior-wave ACCEPTed precedents CU-135 (`AuctionStateV1`),
  CU-138 (`EscrowDatumV1`), CU-142 (`GameStateV1`), CU-145 (`MSStateV1`) — none of
  which resolve in-repo either (grep of `src/` and `test/family/` found none, nor the
  fixture's own `VestingDatumV1`). KRD-14 sanctions the module/import/qualified-type
  form; the Phase 8 authority fixes the `constrType` grammar (tag + ordered field
  dictionary, verified in PHASE8-DESIGN-ACTIONS.html). ✓
- Policy lambda `guaranteedCouponBondLogic:{[tx;datum] ... 0b };` (artifact:223-244)
  is the fixture's lambda shape (fixture:3-7) with a Boolean atom result — KRD-03(2),
  KRD-07, KRD-12; lowerCamelCase naming — KRD-11. ✓
- The constant `0b` (no `require` guards) is the KRD-17(b) reject-all posture for a
  wholly inexpressible policy ("reject-all as a policy lambda that never admits"),
  and is the case KRD-15(8) reserves for review confirmation: confirmed here, with
  prior-wave acceptance precedent — the W2-r1 CU-135 karda review explicitly
  accepted "a fail-closed (constant `0b`) spending" artifact, and CU-142/CU-145
  (W4-r1) accepted the identical body shape (`...Logic:{[tx;datum] ... 0b };`). ✓
- `compiledValidator:PlutusV3.spendingValidator[ MarloweDataV1.MarloweData;
  guaranteedCouponBondLogic ];` (artifact:248-251) — fixture:10-13 form, spending
  purpose fixed at the call site (LD-K3), required-Just datum, qualified datum type.
  ✓
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (artifact:254) —
  fixture:16 form, explicit entry selection — KRD-03(4)/KRD-05. ✓
- No redeemer dispatch (KRD-15(4) avoided), no ledger traversal views (KRD-15(5)),
  no minting combinator invented (KRD-15(2)), no identity literals (KRD-12), and the
  source's validator parameter (MarloweParams roles currency) is neither fabricated
  nor left an unresolved symbol — explicitly reasoned and recorded as a gap
  (artifact:192-201, KRD-19(3)). ✓

Route behavior is not the legality test (ask §2): at the base commit the route speaks
the pre-lock surface and rejects the locked fixture itself (reproduced below).

## Class 3 — Idiomaticity (quality): PASS

The artifact reads like the locked fixture scaled to this row and like the accepted
same-family precedents: provenance slash-header → mapping comments → `imports:` →
"Pure business logic receives checked TxInfo and MarloweData values." policy lambda
with in-body source-arm comment → "The combinator fixes purpose (spending), raw ABI,
datum presence, and datum type." (fixture:9 verbatim form) → "Entry selection is
explicit; the binding name has no special meaning." (fixture:15 form). The per-arm
body comment (artifact:224-242) follows CU-145's accepted idiom of restating each
source arm with its amounts, roles and timeouts before the fail-closed admission.
Lane id `w6-cu-175-karda` matches the accepted convention (`w2-cu-135-karda`,
`w4-cu-0145-karda` — unit-based, pilot CC-row ids retired, KRD-19(2)). No deviation
from an accepted precedent without recorded justification. No class-3 findings.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md (karda-relevant)
was audited:

- Provenance: repo, pin, path, sha256, license, base commit, date all verified by my
  own `shasum`/reads (source sha256 `4ee19fab...b05d7` reproduced; artifact sha256
  `a6ad0ccf...60016` reproduced; Apache-2.0 confirmed — the pinned repo's LICENSE is
  the Apache License text). ✓
- LIMITATIONS karda section: reject-all posture with net relation "strictly stronger
  ... accepts nothing the source accepts" — consistent with the constant `0b` body and
  the artifact's own net-relation sentence (artifact:169-171); KRD-17's mandatory net
  relation sentence is present in both places. Five deposit arms and five timeout
  continuations — correct count against the source (five When nodes). The
  PubKeyHash/POSIXTime-only attestation claim matches KRD-14's authority-quoted
  constrType example. The KRD rule-id citations (KRD-12, KRD-15(1)(2)(4), KRD-17(b),
  KRD-19(3)) each correspond to a real gap the artifact actually has. ✓
- The happy-path Close narrative is disclosed as non-policy (LIMITATIONS:55) and I
  independently verified its arithmetic and its machinery citations
  (Semantics.hs:594; scenario balances yaml:239-243 → 330-334). ✓
- VERIFICATION.md karda entry (exit 1, mechanical state parse-rejected-route-prelock,
  first diagnostic "karda syntax line 1, column 1-line 1, column 1: unexpected
  character") — reproduced exactly by my own run of the named command (below). Not
  fabricated. ✓
- The lane honestly discloses that base-commit/date were taken from same-wave
  siblings rather than git (git forbidden to lanes); I verified the base commit
  equals the campaign pin of record and that CU-169/170/172 karda headers carry the
  same values. ✓

Non-blocking notes (no revise round required):

- **N-1 (stale lane note, no acceptance impact):** LIMITATIONS.md:55 says "CU-174 has
  no karda artifact yet" — as of review time CU-174 does have one
  (`CU-174-...-escrow-with-collateral.karda`, mtime Sep 30 16:19, five minutes before
  this artifact's 16:24), so the note was at best true only mid-lane and is now
  stale. It is a lane-uncertainty remark about a cross-unit reconciliation that
  KRD-18 assigns to the controller, not a fidelity or verification claim; recorded
  here so the controller can perform the CU-174×CU-175 Marlowe-collateral
  reconciliation the lane could not.
- **N-2 (citation range nit):** artifact line 57 cites "Semantics.hs:737-738" for
  "only a When accepts inputs"; the cited fact sits at :735-737
  (`applyInput _ _ _ _ = ApplyNoMatchError` is line 737). The range includes 737 and
  the characterization is correct — no misstatement, no action required.

## Class 5 — License/provenance (blocking): PASS

Header (artifact:1-12) carries all required fields with values I verified
independently: unit-id, corpus-row CC-0175, source-repo, source-commit, source-path,
source-sha256, license Apache-2.0, purpose spending, base-commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-30, lane w6-cu-175-karda,
reviewer `queued` — correct for a round-1 artifact never through an earlier review
round (KRD-19(1); the ask's reviewer-field law). No GPL/AGPL hygiene issue
(Apache-2.0 row). ✓

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

Command run this session, from `/Users/angerman/Projects/zw3rk/cabol` (the ask's
exact command; one earlier attempt failed with exit 127 only because my shell's
working directory had drifted — re-run from the repo root succeeded):

```
$ _build/install/default/bin/karda check \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.karda
EXIT=1
karda syntax line 1, column 1-line 1, column 1: unexpected character
```

This matches VERIFICATION.md's karda entry (exit 1,
parse-rejected-route-prelock, same first diagnostic) exactly. Control run on the
locked fixture itself:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
EXIT=1
karda syntax line 1, column 1-line 1, column 1: unexpected character
```

— identical failure on the authority exemplar, confirming the rejection is the
pre-lock route rejecting the locked `/`-comment surface per se (style guide
§Verification note, HARNESS.md §Baseline route evidence), i.e. evidence, not a
defect. **A6 determination:** every locked-surface form the artifact uses is
authority-sanctioned (class 2 above) AND the parse failure is reproduced and logged —
`a6_confirmed = true`, so the artifact is **accepted-pending-route**.

## Checks run (this session)

1. `shasum -a 256` on the artifact → `a6ad0ccf0a9788714db95934af79f89eaf5c1a5f12ea498f862f7c9c4e160016` (matches the ask).
2. `shasum -a 256` on the corpus source yaml → `4ee19fab42b15681e85e2164d5d3d13c66bb9f9891ec1732403edc86eb3b05d7` (matches the row pin); read the file in full (343 lines).
3. Full read of the artifact (255 lines) and full read of SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `sed -n` line-range extraction against the pinned repo copy for every Semantics.hs / Types.hs / Safety/Transaction.hs citation in the artifact header (all listed in class 1; all verified).
5. yaml line-citation audit: every yaml:N-N range the artifact cites was checked against the full source read (all verified; nit N-2).
6. `grep -n 'imports:'` on CU-135/138/142/145 precedent artifacts; verdict extraction from their prior-wave review dossiers (`reviews/w2-r1/CU-135-...-karda/REVIEW.md` ACCEPT; `w2-r2/CU-138-...-karda` ACCEPT; `w4-r1/CU-142-...-karda` ACCEPT; `w4-r1/CU-145-...-karda` ACCEPT — all accepted-pending-route).
7. `grep -rn` for `MarloweDataV1`, `AuctionStateV1`, `EscrowDatumV1`, `GameStateV1`, `MSStateV1`, `VestingDatumV1` across `src/` and `test/family/` (none resolve in-repo; precedent-consistent), plus Phase 8 authority text extraction for the constrType/module/export grammar.
8. Forbidden-form grep on the artifact (class 2 list) — none found.
9. `_build/install/default/bin/karda check <artifact>` from the repo root → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
10. Control: `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic.
11. Happy-path balance re-derivation from the scenario's own checkpoints (22+62=84 etc.).
12. `ls -l` timestamp comparison CU-174×CU-175 karda artifacts (note N-1); lane-id comparison against accepted precedents; LICENSE Apache text check in the pinned repo.

## What I did NOT check

- The other four language artifacts of this unit (cabol/pascard/adabasic/cardalog)
  and their VERIFICATION.md entries — out of scope for this karda review; their gate
  claims are untested by me.
- Whether `_build/install/default/bin/karda` was built at the base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (building is forbidden to me); I ran the
  ask's named command as-is. The reproduced diagnostic equals the HARNESS.md-recorded
  baseline behavior, which is the operative evidence.
- Whether `MarloweDataV1` (or any precedent datum module) resolves in a deployed
  module set — no resolution mechanism is visible in-repo for even the fixture's
  `VestingDatumV1`; legality was judged by sanction (KRD-14 + Phase 8 authority) and
  prior-wave accepted precedent, not by route resolution.
- The same-wave W6 siblings' review outcomes (CU-169/170/171/172 reviews exist in
  `reviews/w6-r1/` but are contemporaneous, not prior-wave precedent; I read only
  CU-169's artifact text for convention comparison, no verdicts audited).
- The translator's self-report (not in the repo; not requested or reconstructed —
  bias control).
- No corpus code was executed; no campaign ledger, locked-surface dossier, src/,
  test/, Makefile, examples/ content, or the artifact itself was modified. My only
  writes are this REVIEW.md and SHA256SUMS in this dossier.

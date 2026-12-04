# REVIEW — CU-172-marlowe-example-atomic-swap × karda (W6 round 1)

**Verdict: ACCEPT** (recordable as accepted-pending-route: a6_confirmed = true and the
base-commit route rejects the locked surface, reproduced below)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.karda`
- sha256 verified this session: `3ba58834501b9d1ef7a2b52cfc2e6e7b49524577f9aff586fa7147b495b033e6` (matches ask)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted; date 2026-09-30; campaign base
  commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
  Bias control observed: the translator's self-report was not requested; SOURCE.md /
  LIMITATIONS.md claims were audited against reality and credited as proof of nothing —
  every credited fact below was re-established by my own reads/runs.

## Six-class scoring

### 1. Fidelity (blocking) — PASS

I read the pinned corpus source in full:
`…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml`
(sha256 `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b`, matches the row
pin — my own `shasum -a 256`). The on-chain subject selection (the Initialize contract AST,
yaml:35-89, with the driver choreography dropped and disclosed) is the KRD-18/W6-conformant
choice, disclosed in the artifact header (`.karda:14-35, 163-174`) and LIMITATIONS.md.

Every policy-bearing literal of that subject is traceable in the artifact:

| Source fact (yaml line, my read) | Artifact record |
|---|---|
| Ada provider deposits 30 ADA = multiply 1000000 × times 30 (yaml:41-42) | `.karda:25-26, 67-69, 183-185` (30000000 lovelace) |
| Other provider deposits 25 ADA (yaml:53-55) | `.karda:29, 70-72, 185-186` (25000000 lovelace) |
| Inner timeout 1961123625000 → close (yaml:86-87) | `.karda:73, 78, 186` |
| Outer timeout 1929587625000 → close (yaml:88-89) | `.karda:69, 78-80, 184` |
| Pay 30 ADA Ada-provider account → Role "Other provider" (yaml:62-72) | `.karda:30-32, 74-75, 187-188` |
| Pay 25 ADA Other-provider account → Role "Ada provider" (yaml:74-84) | `.karda:32-33, 76-77, 188-189` |
| Close after settlement (yaml:85) | `.karda:33, 77, 189` |
| Deposits into depositor's own role account (yaml:46-47, 59-60) | `.karda:34-35, 68, 71-72` |
| All parties are role tokens, none a payment key (yaml:38-39, 51-52, 70-72, 82-84) | `.karda:35-38, 120-123` |
| ADA = empty currency symbol + empty token name (yaml:43-45, 56-58, 65-67, 77-79) | `.karda:26-28` |

No silent simplification: every inexpressible mechanism (input dispatch, both time-fence
directions, role-token custody, exact-match deposits, account updates, cross-pays, payouts,
re-lock, state threading) is recorded in the header (`.karda:97-127`) with a corresponding
LIMITATIONS.md karda entry (LIMITATIONS.md:46-53), posture KRD-17(b) fail-closed, and the net
acceptance relation stated verbatim (`.karda:129-131`; LIMITATIONS.md:53). Purpose not
swapped: `purpose: spending` (`.karda:8`) matches the Marlowe spending validator subject.

Semantics citations audited at the pin (my own reads of the pinned repo copy):
`Semantics.hs` MarloweData record 420-424 (doc comment 419) and MarloweParams:430 ✓;
`makeIsDataIndexed ''MarloweData [('MarloweData, 0)]` at 1039 ✓; `applyAction` exact
equality `accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount == evalValue …`
at 683-694 ✓; `applyCases` first-match at 720-733 with `ApplyNoMatchError` on `[]` ✓;
`applyInput … (When cases _ _)` / `ApplyNoMatchError` at 737-738 ✓; `if endTime < timeout`
at 623, `if timeout <= startTime` at 627, `AmbiguousTimeIntervalReductionError` at 629-630 ✓;
`refundOne` at 527-539 and `Close -> case refundOne` at 594 ✓;
`reduceContractUntilQuiescent` at 657-658 ✓. `Core/V1/Semantics/Types.hs`:
`Party = Address … | Role TokenName` 121-126 ✓; `Token = Token CurrencySymbol TokenName`
170 ✓; Contract AST Close/Pay/If/When/Let/Assert 298-304 ✓; State record
accounts/choices/boundValues/minTime 310-315 ✓; `InputContent = IDeposit|IChoice|INotify`
337-340 ✓; `makeIsDataIndexed ''InputContent [('IDeposit,0),('IChoice,1),('INotify,2)]`
at 1118 ✓. `Analysis/Safety/Transaction.hs`: role-payout `makePayment` branch 147-153 ✓;
`findRole` role collection 167-170 ✓; `inputsRequiredRoles` 241-246 ✓.

### 2. Surface legality (blocking) — PASS

Every code (non-comment) line maps onto the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` (sha256 re-verified this session:
`ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`, matches the style-guide
pin):

- `.karda:176` `imports:`PlutusV3`MarloweDataV1;` — fixture:2 form (KRD-03(1), KRD-14).
- `.karda:182/195/196` `atomicSwapLogic:{[tx;datum] … 0b };` — fixture:3-7 lambda form;
  `0b` final Boolean atom is authority-sanctioned ("Thus 0b rejects and 1b becomes the
  required V3 Unit success", PHASE8-DESIGN-ACTIONS.html, extracted this session) and is the
  KRD-17 reject-all posture.
- `.karda:200-203` `compiledValidator:PlutusV3.spendingValidator[MarloweDataV1.MarloweData; atomicSwapLogic];`
  — fixture:10-13 form, qualified datum reference (KRD-14).
- `.karda:206` `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` — fixture:16
  (KRD-05).

No invented syntax, no pre-lock layer mixing (no percent comments, no `plutus: v3`, no
`on Tag:`, no `ctx: ScriptContext`, no inline datum declaration — KRD-01/02/13/14), no
cross-language leakage. KRD-15(8)'s "confirm with review" flag on constant-Boolean
unconditional policies is hereby confirmed for the reject-all direction: KRD-17 explicitly
permits "reject-all as a policy lambda that never admits", and accepted precedent CU-145
(W4, `.karda:195-219`) has the identical `0b` body with export registration. The referenced
datum module `MarloweDataV1` ships no file — exactly like the fixture's `VestingDatumV1`
(no decl anywhere in the repo; only the authority's `.q` design fragment) and accepted
CU-145's `MSStateV1`: datum modules are lane-owned library products (authority: "Freeze the
contracts and language-lane owners for every locked import … Pin module search order"),
and the module's intended constrType content is fully specified in the artifact header
(`.karda:133-150`). Per the rubric's A6 note, route behavior is not the legality test; the
route's line-1 rejection is the pre-lock baseline, not a defect.

### 3. Idiomaticity (quality) — PASS

The artifact reads like the locked fixture and like the accepted same-family precedent
CU-145 (read in full this session): identical four-part skeleton, same comment-block
conventions, same datum-module/validator-parameter/net-relation paragraphs, lowerCamelCase
`atomicSwapLogic` (KRD-11), guard-free reject-all body consistent with KRD-07's Boolean-atom
termination. No deviation from an accepted precedent without recorded justification; the one
convention extension (citing same-wave siblings CU-169/170 as "precedent") is itself
disclosed and justified in LIMITATIONS.md:57. Non-blocking observations below (N-1, N-2).

### 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md/LIMITATIONS.md (karda sections) and the artifact
header against reality: provenance sha256 (re-verified, matches), "purpose (header):
spending" (matches `.karda:8`), reviewer field `queued` correct for round 1 (KRD-19(1)),
"Syntax-route check not run" by the lane consistent with VERIFICATION.md recording the
controller-run gate, and every LIMITATIONS karda entry has a matching in-artifact record
(audit table in class 1). "All line citations were verified by direct reads of the pinned
source files" (LIMITATIONS.md:57) — I re-verified all 13 citation sites across
Semantics.hs / Types.hs / Safety/Transaction.hs and every yaml line cite; all accurate in
substance (two ranges are off by one line at a boundary — see N-2; nothing misrepresented).
The CU-212 citation ("no CU-212-style partial body exists", `.karda:124`) is accurate:
CU-212 karda:39-55 does state expressible signer legs in a partial body, and CU-172 has no
signer leg to state (source parties are role tokens, Types.hs:121-126). No overstated
fidelity, no missing limitation, no fabricated verification data.

### 5. License/provenance (blocking) — PASS

Header (`.karda:1-12`) carries unit id, corpus row CC-0172, repo
marlowe-lang/marlowe-cardano, pin 99f432d8ef9dbd1b52b7fa089254de15913b490f, source path,
source sha256 (re-verified), Apache-2.0 (matches row; permissive — no A8 issue), campaign
base commit, date 2026-09-30, lane `w6-cu-172-karda` (KRD-19(2) unit-based form, same
pattern as accepted `w4-cu-0145-karda`), reviewer `queued` — correct, since this artifact
has not been through an earlier review round. SOURCE.md mirrors all fields.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (karda section) records command `dune exec karda -- check <artifact>` (via
`_build/install/default/bin/karda`), exit 1, mechanical state parse-rejected-route-prelock,
first diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
Reproduced myself this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Identical diagnostic and exit; matches the style guide's baseline-route evidence for the
locked fixture itself.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses — slash comments,
`imports:` line, `{[tx;datum]}` lambda, `0b` Boolean atom, `spendingValidator[…]`,
`exportValidator[…]` — is sanctioned by the locked fixture, the Phase 8 authority, and the
style guide (class 2 above). (b) The parse failure is reproduced by me and logged in
VERIFICATION.md (class 6 above).

## Non-blocking observations (no revise round warranted)

- **N-1 (traceability nicety):** the artifact gives the full repo-relative path only for
  `Semantics.hs` (`.karda:24`); `Types.hs` (actually
  `marlowe/src/Language/Marlowe/Core/V1/Semantics/Types.hs`) and `Safety/Transaction.hs`
  (actually `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs`) appear as short
  names only. Both resolve unambiguously at the pin and every cited line checked out, so
  this is a citation-style note, not a fidelity or honesty break.
- **N-2 (line-range off-by-ones, verified in substance):** "Semantics.hs:420-425" for a
  record declared at 420-424 (doc comment 419); "Types.hs:311-315" for the State record at
  310-315; "Semantics.hs:422-424" for fields at 421-423; "Safety/Transaction.hs:167-170"
  for the role collection whose `roles =` line is 171. Described content is at/adjacent to
  every cited range; nothing misrepresented.
- **N-3 (precedent weighting):** "same-family precedent" lists mix accepted W4 cells
  (CU-135/138/142/145) with same-wave queued siblings (CU-169/170) (`.karda:91`). The
  disclosure in LIMITATIONS.md:57 is accurate; the load-bearing posture is independently
  grounded in accepted CU-145.
- **N-4 (driver config granularity):** Initialize's `minLovelace`/`submitter` fields
  (yaml:32-34) are not individually named; they are creation-transaction configuration, not
  spending policy, and fall under the recorded driver-operations gap (`.karda:163-171`).

## Checks run (this session)

1. `shasum -a 256` on the artifact → `3ba58834…b033e6` (matches ask).
2. `shasum -a 256` on the pinned corpus yaml → `01153ef6…095b` (matches row pin); read the
   yaml in full (187 lines).
3. `_build/install/default/bin/karda check <artifact>` from the repo root → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
4. Read the artifact in full (206 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. Read the rubric, the karda style guide, and the locked fixture in full; `shasum -a 256`
   on the fixture → matches the style-guide pin.
6. Read accepted precedent CU-145 karda in full; grepped CU-212 karda for the partial-body
   citation; listed all corpus-idiomatic karda units.
7. `grep -rn VestingDatumV1` over src/test/examples (fixture-referenced module has no repo
   decl — establishes the external datum-module convention).
8. Verified all cited line ranges in the pinned repo (Semantics.hs ×9 sites,
   Core/V1/Semantics/Types.hs ×6, Analysis/Safety/Transaction.hs ×3) by direct `sed -n`
   reads; verified all yaml line cites against my full read.
9. Extracted the Phase 8 authority text for `0b`/`1b`, `exportValidator`, and the
   VestingDatumV1 module fragment (Python tag-strip over the HTML).

## What I did NOT check

- Did not run `dune build` / `make` (forbidden by the ask); used the prebuilt
  `_build/install/default/bin/karda` exactly as the ask instructed.
- Did not review the unit's other four language artifacts (out of scope: one artifact).
- Did not read Semantics.hs/Types.hs/Transaction.hs in full — only the cited ranges.
- Did not verify accepted status of CU-135/138/142/145 from campaign ledgers (never
  touched); took the ask's statement that pilot + W1-W5 artifacts are accepted precedent.
- Did not directly open the FC00-FC07 karda example files (pre-lock layer, not the
  artifact's target layer; the style guide's quotations of them sufficed for idiom checks).
- Did not test route-level module resolution of `MarloweDataV1` (impossible by design: the
  pre-lock route rejects at line 1 before any module resolution; recorded as expected A6
  evidence, not as an untested defect claim).

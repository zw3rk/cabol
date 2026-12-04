# REVIEW — CU-138-plutus-apps-use-case-escrow × pascard

**VERDICT: ACCEPT** (W2 review round 1 of ≤2; zero blocking findings in all six
rubric classes; the artifact may be recorded **accepted** — clean parse, so
coverage is plain `accepted`, not `accepted-pending-route`).
**a6_confirmed: true** — limb (a): every form the artifact uses is
authority-sanctioned (§3 form-by-form table, each cited to a register precedent
and PAS rule); limb (b) vacuous: there is no parse failure to reproduce or log —
the gate exits 0 both in the controller's recorded run (VERIFICATION.md:37-42)
and in my independent reproduction (§6). The accepted-pending-route caveat
(rubric §5) is not invoked because the route accepts.
**parse_clean_confirmed: true** — reproduced in this session: EXIT=0, first
diagnostic line `name: PlutusAppsUseCaseEscrow` (exact match to the ask's
named expectation and to VERIFICATION.md:42).

## 0. Reviewer identity (independent — not the author lane)

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Review provider per the user's 2026-09-24 third review-provider
  substitution (CLAUDE.md). Reviewer identity date per the ask: 2026-09-22;
  executed 2026-09-26.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  ancestor of HEAD (`git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
  HEAD `908fdbacc72c54f25a4438a6d71754546eabaf98`).
- Parse-gate binary ↔ baseline pin: `git diff --stat 2c2700dcc…HEAD --
  src/pascard` is **empty** (no output) — the pascard route is unchanged since
  the baseline pin; `src/pascard` last changed in `2a52e488c` (2026-09-13
  23:49:28 +0900). `dune build`/`make` forbidden by the ask and none was run;
  the installed gate binary `_build/install/default/bin/pascard` executed the
  reproduction in §6 directly.
- Bias control honored: translator self-report not in repo, not requested, not
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited as
  claims; none credited as proof. Verdict formed from the artifact, the pinned
  corpus source, the vendored Interval.hs, the style authorities, and my own
  reproductions only.

## 1. Provenance verification (independent)

- Artifact sha256: `41e9905f5d12a4daade100c7ba10c4e2dc7a6c60a0874562d823a90f87c1e145`
  — `shasum -a 256` run by me on
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.pascard`;
  exact match to the ask's expected value. Recorded in SHA256SUMS.
- Source sha256: `90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371`
  — `shasum -a 256` run by me on the local pinned source
  `…/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Escrow.hs`;
  exact match to header :7, SOURCE.md:9, and the ask's expected value.
  Recorded in SHA256SUMS.
- Source read IN FULL by me (382 lines). Corpus row CC-0138, category Escrow,
  wave W2 — matches W2-selection.md:83 and the ask.
- License: `head -3` of the pinned repo's `LICENSE` → "Apache License /
  Version 2.0, January 2004". Header :8 and SOURCE.md:10 carry Apache-2.0. ✓
- Base-commit, date, lane, reviewer fields: see §7.

## 2. Class 1 — Fidelity (blocking): PASS

Source policy (`validate`, Escrow.hs:207-215) audited leg by leg against the
artifact (:49-70) and the pascard LIMITATIONS section (LIMITATIONS.md:62-71)
plus the provenance banner (artifact :15-46). Every policy-bearing element is
either translated or recorded — no silent simplification found.

| Source leg (Escrow.hs) | Disposition in artifact | Evidence |
|---|---|---|
| Redeemer enum `Action = Redeem \| Refund` (:175), `unstableMakeIsData` (:182) → Redeem=Constr 0, Refund=Constr 1 | **Translated, order preserved** — `type EscrowAction = (Redeem, Refund);` (:57) | PAS-18 satisfied: constructor order = wire position, both constructors kept; banner :21-22 cites :175 correctly |
| Redeem fence `escrowDeadline \`after\` txInfoValidRange` (:211) — whole validity range strictly before deadline | **Dropped, recorded** — "no upper-bound Validity predicate evidenced … Redeem residual is fail-open in time" (LIMITATIONS.md:64; banner :32-36) | Dropping is a surface-capability gap, not a simplification: register sweep (§5.4) confirms only `StartsAfter`/`StartsAtOrAfter` exist on this surface. Interval derivation verified by me (§8) |
| Redeem `all (meetsTarget …) escrowTargets` (:212) over unbounded list (:147) | **Reduced to one expressible pkh target**, recorded (LIMITATIONS.md:62; banner :24-28) | PAS-15(9) no list types, PAS-15(6) no loops — correctly cited in the entry |
| `meetsTarget` pkh leg `valuePaidTo ptx pkh \`geq\` vl` (:197-198) | **Translated** — `require Context.Tx.ValuePaidToAtLeast(Datum.recipient, Datum.amount);` (:61) | At-least semantics preserved, not tightened (PAS-12); banner :31-33 correctly recounts the source's deliberate excess tolerance (:189-194) |
| `meetsTarget` ScriptTarget leg — singleton `scriptOutputsAt` + `OutputDatumHash` equality + value geq (:199-204) | **Untranslated, recorded capability gap** (LIMITATIONS.md:63; banner :27-30) | No output-datum inspection / script-address value check on this surface; citation :199-204 exact |
| Refund fence `(escrowDeadline - 1) \`before\` txInfoValidRange` (:214) | **Translated exactly** — `require Context.Validity.StartsAtOrAfter(Datum.deadline);` (:65) | Independent re-derivation by me from vendored Interval.hs confirms equality under closure normalization (§8); strictness choice (inclusive → `StartsAtOrAfter`, not `StartsAfter`) correct per PAS-10 |
| Refund `txSignedBy … contributor` (:215) | **Translated** — `require Context.Tx.SignedBy(Datum.contributor);` (:66) | PAS-08 sanctioned form; source datum `PaymentPubKeyHash` (:180) is the contributor |
| Validator parameters `EscrowParams{escrowDeadline, escrowTargets}` (:143-151) via `mkTypedValidatorParam` (:217-222) | **Relocated to datum**, recorded (LIMITATIONS.md:65; banner :21-24) | PAS-21(3) default; trust-model change disclosed in both places |
| Datum ABI: source `PaymentPubKeyHash` (:180) | **Widened to record** `[Constr 0 [contributor, deadline, recipient, amount]]`, recorded (LIMITATIONS.md:66; banner :22-24) | Instance ABI change disclosed |
| `POSIXTime`, `deadline - 1` arithmetic (:214) | Rendered as `Integer`, `-1` folded into the `StartsAtOrAfter` reading, recorded (LIMITATIONS.md:67) | PAS-15(10)/(11) correctly cited |
| Off-chain endpoints/drivers (`escrowContract` :224-236, `pay` :252-270, `redeem` :289-315, `refund` :331-353, `payRedeemRefund` :358-378, `covIdx` :380-381) | **Not translated, recorded** (LIMITATIONS.md:68; banner :44-46) | PAS-15(14) no procedures-as-effects; on-chain scope correct |
| Net acceptance relation | **Stated**: "strictly weaker than the source — Redeem loses the time bound and all but one target; Refund is neither weaker nor stronger" (LIMITATIONS.md:69; banner :41-43) | PAS-19 mandatory net-relation sentence present and accurate (see §8 for the Refund equality proof) |

Purpose: source is a V2 spending validator (`typedValidator` :217-222,
`DatumType Escrow = PaymentPubKeyHash` :180); header :9 `purpose: spending` —
never swapped (A9). ✓

## 3. Class 2 — Surface legality (blocking): PASS

Every form in the artifact traced to sanction (route register FC00–FC07, locked
fixture, Phase 8 authority, style guide). Route acceptance is not the test; the
register citations are.

| Artifact form (line) | Sanction |
|---|---|
| `(** … *)` provenance banner with A1 fields (:1-47) | PAS-02 (FC05:1-3/FC06:1-4 form); WORK-ORDER-TEMPLATE §7 header spec |
| `program PlutusAppsUseCaseEscrow;` (:49) | PAS-01; PascalCase unit-slug name per PAS-14 |
| `params Context` (:50), no era clause, no `purpose` clause (purpose in banner :9 only) | PAS-17 shell 1 (clauseless route register) — exact FC05 arrangement (:5-6), accepted precedents CU-005/CU-017 cited in PAS-17.1 |
| `type EscrowDatum record … end;` fields `PaymentKeyHash`/`Integer` only (:51-56) | PAS-04 (FC01:3-6 form); evidenced field types only; no `PosixTime` (PAS-15(10)) |
| `type EscrowAction = (Redeem, Refund);` (:57) | PAS-04 enum (FC05:13, FC06:14); PAS-18 order preservation |
| `case Context.Redeemer of` + bare labels + `begin…end` branches (:59-69) | PAS-06 (FC05:15-26); exhaustive over the declared enum; no `otherwise` |
| Punctuation: non-final branch `end;` (:63), final branch `end` (:68), case `end` (:69), program `end.` (:70) | PAS-06 exact punctuation rule — matches FC05:21/25/26/27 character-for-character |
| `require Context.Tx.ValuePaidToAtLeast(Datum.recipient, Datum.amount);` (:61) | PAS-12 (FC05:19) |
| `require Context.Validity.StartsAtOrAfter(Datum.deadline);` (:65) | PAS-10 (FC01-claim:9, FC05:18; locked fixture :18) |
| `require Context.Tx.SignedBy(Datum.contributor);` (:66) | PAS-08 route register (FC01:8); signer named via datum field, no free identifiers |
| Implicit single-datum access `Datum.<field>` | PAS-05 route register (FC01:8) |
| `require`-sequence + final bare `accept`, no `;` (:61-62, :65-67) | PAS-07 (FC01:8-10) |
| Absences: no `reject`, no `if`, no loops, no arithmetic/boolean operators, no compound conditions, no invented `uses` modules, no `0x`/snake_case literals | PAS-07/PAS-14/PAS-15 — none present |

No cross-language leakage (no CABOL/AdaBasic/CardaLog/Karda forms). Phase 8
authority (`PHASE8-DESIGN-ACTIONS.html`) sanctions the pascard design level
used here: Pascal declarations, records, blocks, calls; typed `PaymentKeyHash`;
one type section (LD-P2/LD-P3 approvals, extracted text). No invented syntax.

## 4. Class 3 — Idiomaticity (quality): PASS

The artifact reads as an FC05 sibling: datum record + action enum + `case`
dispatch + `require` guards + bare `accept`, with the exact FC05 clause order
and punctuation. Naming follows PAS-14 (PascalCase program/types
`PlutusAppsUseCaseEscrow`/`EscrowDatum`/`EscrowAction`; lowercase fields
`contributor`/`deadline`/`recipient`/`amount`; lowercase keywords). Strictness
preservation per PAS-10 (inclusive fence → `StartsAtOrAfter`; FC06's strict
`StartsAfter` correctly NOT imitated — the source fence is inclusive after
closure normalization, §8). The banner follows the FC05/FC06
strategy-and-ABI convention and records the datum ABI
`[Constr 0 [contributor, deadline, recipient, amount]]` (:22-24). No
non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 5. Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited
against reality:

1. **Source sha256** (SOURCE.md:9, banner :7) — independently recomputed, exact
   match (§1). TRUE.
2. **Escrow.hs line citations** in banner/LIMITATIONS — all verified against the
   pinned source: `Action` at :175 ✓; `valuePaidTo … geq` at :198 ✓;
   ScriptTarget legs at :199-204 ✓; `after` fence at :211 ✓; `before` fence at
   :214 ✓; `txSignedBy` at :215 ✓; `EscrowParams` list at :147 ✓;
   `mkTypedValidatorParam` at :217-222 ✓. TRUE.
3. **Vendored Interval.hs citations** (banner :34-40, LIMITATIONS.md:64) —
   verified against
   `…/repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs`:
   `before` at :425-426 ✓; `after` at :430-431 ✓; `inclusiveLowerBound` cited
   :226-231 — the definition spans :226-232 (the infinity clause is :232; the
   two decisive clauses, closed :228 and open/succ :230, are inside the cited
   range — trivial one-line wobble, not scored); `Ord LowerBound` at :277-279
   ✓; `lowerBound` (closed constructor) at :298-299 ✓. TRUE (one trivial
   citation-range wobble).
4. **"no upper-bound Validity predicate is evidenced on this surface"**
   (LIMITATIONS.md:64) — my own register sweep:
   `grep -rh "Validity\.\|Validity," examples/family/contracts/*/pascard/*.pascard
   test/family/locked_fc01/family_vesting_claim.pascard` returns exactly
   `StartsAfter` (FC06:23) and `StartsAtOrAfter` (FC01:9, FC05:18, fixture :18)
   — both lower-bound views. TRUE.
5. **PAS-15 gap citations** in LIMITATIONS.md:62-68 — (6) loops, (9) list
   types, (10) PosixTime, (11) arithmetic operators, (14)
   procedures-as-effects all correctly invoked per sections/pascard.md:355-368.
   TRUE.
6. **Parse-gate disclosure** — LIMITATIONS.md:71 states the lane did NOT run
   the gate ("the ask forbids running parsers/builds; the controller
   verifies"); VERIFICATION.md (controller, 2026-09-26) records the run that I
   reproduced (§6). Consistent and TRUE.
7. **Net acceptance relation** (LIMITATIONS.md:69, banner :41-43) — "strictly
   weaker": Redeem accepts late redeems and single-target payments the source
   rejects (fail-open legs disclosed); Refund acceptance logic equals the
   source for a fixed datum (§8 proof). The datum-relocation trust-model
   change (contributor/depositor now sets `deadline` per output) is disclosed
   in the immediately preceding entry (LIMITATIONS.md:65) and banner :21-24.
   Note (not scored): the sibling abas entry (LIMITATIONS.md:10) spells out
   the sharper consequence — a self-declared early datum deadline lets a
   contributor refund before the source instance deadline — where the pascard
   entry discloses the same relocation more tersely; the information is
   present and the top-level "strictly weaker" claim is correct. TRUE.
8. **Lane uncertainty note** (LIMITATIONS.md:71) — the disclosed residual
   (raw-bound vs inclusive-lower-bound reading of `StartsAtOrAfter`) is
   correctly characterized: my derivation (§8) shows exact equality under the
   inclusive reading and divergence only for an open lower bound exactly at
   `deadline-1` under a raw reading. Honest disclosure, technically accurate.

No overstated fidelity, no missing limitations, no fake verification data.
LIMITATIONS.md exists with a pascard section (A10). ✓

## 6. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md:37-42 records command, exit 0, mechanical state
`parsed-clean`, diagnostic `name: PlutusAppsUseCaseEscrow | params: [Context]
| body: [case]` at the baseline pin.

My independent reproduction (run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.pascard
name: PlutusAppsUseCaseEscrow
params: [Context]
body: [case]
EXIT: 0
```

Exact match: exit 0, first diagnostic line `name: PlutusAppsUseCaseEscrow` —
the ask's named expectation. Route source unchanged since the pin (§0). A6:
limb (a) every form sanctioned (§3); limb (b) vacuous — no parse failure
exists to reproduce or log. **a6_confirmed: true**; disposition plain
`accepted` (rubric §5 caveat not needed — the route accepts).

## 7. Class 5 — License/provenance (blocking): PASS

Header (:2-13) carries every A1 field, all verified: unit-id
`CU-138-plutus-apps-use-case-escrow` ✓; corpus-row `CC-0138` ✓; source-repo
`IntersectMBO/plutus-apps` ✓; source-commit `dbafa0ff…021a9a` ✓; source-path
✓; source-sha256 ✓ (§1); license `Apache-2.0` ✓ (§1); purpose `spending` ✓;
base-commit `2c2700dcc…` ✓ (ancestor of HEAD, §0); lane `w2-cu-0138-pascard`
✓ — matches the accepted campaign pattern `<wave>-cu-<NNNN>-<lang>` (W1
accepted artifacts: `pilot-cu-0005-pascard`, `pilot-cu-0017-pascard`,
`pilot-cu-0112-pascard`); reviewer `queued` ✓ — correct for a first review
round (PAS-21(1)). SOURCE.md duplicates the provenance and adds per-language
artifact pointers ✓.

**Non-blocking observation (wave-systematic, controller territory):** header
:11 `date: 2026-09-24` vs SOURCE.md:12 `Translation date: 2026-09-26` vs the
authoring commit `908fdbacc` (2026-09-26 13:48:55 +0900). All four W2 units I
sampled (CU-135, CU-138, CU-139, CU-210) carry `date: 2026-09-24` — the wave's
work-order date — while W1 accepted artifacts carried header date == SOURCE.md
date (CU-005/CU-017: 2026-09-22). WORK-ORDER-TEMPLATE:110
(`<C> date: <YYYY-MM-DD>`) does not pin which date the field holds. The value
is inside the true authoring window (WOs 2026-09-24 → commit 2026-09-26) and
every provenance-bearing field is exact, so this is not "missing or wrong
header data" in the rubric's blocking sense; if the controller reads A1's
`date` as the translation-completion date, the fix is a one-line wave-wide
normalization, not a per-artifact revision.

## 8. Reviewer confirmation of the lane's Interval derivation (asked in LIMITATIONS.md:71)

Derived by me from the vendored pinned file (IntersectMBO/plutus c3077e3665ff,
`plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs`):

- `before h (Interval f _) = lowerBound h < f` (:425-426), with
  `lowerBound d = LowerBound (Finite d) True` (:298-300) and `Ord LowerBound`
  comparing `inclusiveLowerBound` (:277-279), where closed bounds map to
  themselves (:228) and open finite bounds map to `succ` (:230).
- Refund: `(deadline-1) \`before\` range` ⟺ `Finite(deadline-1) <
  inclusiveLowerBound f`. Closed `f = Finite v`: ⟺ `v ≥ deadline`. Open
  `f = (Finite v, False)`: ⟺ `deadline-1 < v+1` ⟺ `v+1 ≥ deadline`. Uniformly:
  **effective lower bound F ≥ deadline** — exactly `StartsAtOrAfter(deadline)`
  under PAS-16's inclusive-effective-lower-bound reading. The lane's mapping
  is EXACT for both closed and open finite bounds; the artifact's Refund fence
  is an exact translation. ✓
- Redeem: `after h (Interval _ t) = upperBound h > t` (:430-431) ⟺
  `Finite deadline > inclusiveUpperBound t` ⟺ **effective upper bound U <
  deadline** (strict). The banner's "whole validity range strictly before the
  deadline" (:33-34) is correct. No upper-bound predicate exists on this
  surface (§5.4), so the leg is untranslatable; dropping it with a recorded
  fail-open-in-time entry is the sanctioned PAS-19(a) disposition with the
  direction disclosed. ✓
- Degenerate classes (NegInf lower; empty range with PosInf lower): source
  rejects / accepts respectively where the surface rejects; ledger-impossible
  inputs, immaterial to the net relation (same class the abas entry
  records, LIMITATIONS.md:14).

## 9. Checks run (this session, exact commands)

1. `shasum -a 256 <artifact> <pinned Escrow.hs>` — both exact matches (§1).
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.pascard` (from `/Users/angerman/Projects/zw3rk/cabol`) — exit 0, three-line diagnostic, exact match to VERIFICATION.md (§6).
3. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git rev-parse HEAD` → `908fdbacc…` (§0).
4. `git diff --stat 2c2700dcc…HEAD -- src/pascard` → empty; `git log -1 -- src/pascard` → `2a52e488c` 2026-09-13 (§0).
5. `grep -rh "Validity\.\|Validity," examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard` — register sweep, only `StartsAfter`/`StartsAtOrAfter` (§5.4).
6. `head -3 …/plutus-apps/dbafa0ffdc1b/LICENSE` → Apache License 2.0 (§1).
7. `git log` on the artifact path → authoring commit `908fdbacc` 2026-09-26 13:48:55 +0900 (§7).
8. Header-convention greps across W1 accepted and W2 sibling artifacts (lane ids, header dates) (§7).
9. Phase 8 authority text extraction (`PHASE8-DESIGN-ACTIONS.html`, tags stripped) — pascard design-level sanction (LD-P2/LD-P3) (§3).
10. Read in full: artifact; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; pinned Escrow.hs (382 lines); vendored Interval.hs :215-443; sections/pascard.md (PAS-01..PAS-21); locked fixture `family_vesting_claim.pascard`; FC05 `vault.pascard`; FC06 `port.pascard`; WORK-ORDER-TEMPLATE.md header spec; REVIEW-RUBRIC.md; W2-selection.md CU-138 row.

## 10. What I did NOT check

- I did not run `dune build`/`make` (forbidden by the ask); the prebuilt gate
  binary was present and executed the §6 reproduction directly. Gate-binary ↔
  pinned-source consistency is inferred from the empty `git diff` since the
  pin, not from a rebuild.
- I did not execute or compile any corpus code (read-only audit).
- The unit's four sibling artifacts (.abas/.cabol/.clog/.karda) are out of
  scope — this review covers the pascard artifact only.
- I did not audit campaign ledgers (`campaign.lock.json`, `coverage.jsonl`,
  …) beyond confirming no `units.jsonl`/`coverage.jsonl` resides in the
  campaign directory; the base-commit value was taken from the ask and found
  consistent across header/SOURCE.md/VERIFICATION.md/WORK-ORDER-TEMPLATE.
- I did not verify sibling w2-r1 dossiers' contents.
- Trivial un-scored wobble: banner/LIMITATIONS cite `inclusiveLowerBound` as
  Interval.hs:226-231; the definition's last clause is :232 (§5.3).

## Dossier

`lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-138-plutus-apps-use-case-escrow-pascard/REVIEW.md`
(+ `SHA256SUMS` alongside).

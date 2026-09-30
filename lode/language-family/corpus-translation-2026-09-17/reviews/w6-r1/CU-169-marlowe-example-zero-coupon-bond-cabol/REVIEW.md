# REVIEW — CU-169-marlowe-example-zero-coupon-bond × cabol (W6 round 1)

VERDICT: ACCEPT (accepted-pending-route per A6: a6_confirmed = true and the pre-lock
route rejects on a sanctioned locked-surface form, reproduced below)

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
direction (CLAUDE.md); date 2026-09-30; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan T-21).
Reviewer is not the author lane.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.cabol`
Corpus source of record: `marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml` at
marlowe-lang/marlowe-cardano `99f432d8ef9dbd1b52b7fa089254de15913b490f` (corpus row
CC-0169, Apache-2.0).

## Six scored classes

| # | Class | Result |
|---|---|---|
| 1 | Fidelity (blocking) | PASS — no finding |
| 2 | Surface legality (blocking) | PASS — no finding |
| 3 | Idiomaticity (quality) | PASS — two non-blocking nits (F-7) |
| 4 | Honesty (blocking) | PASS — every testable claim verified; one non-blocking recording observation (F-6) |
| 5 | License/provenance (blocking) | PASS — no finding |
| 6 | Parse evidence (blocking) | PASS — gate reproduced exactly |

## Findings (evidence per finding)

### F-1 — Provenance hashes verified (class 5, PASS)

Command: `shasum -a 256` on both files.

- Artifact → `224c817311c576b7131449a6648fd69d5a2f09183bd64b8b4db864232847dcfa`
  (matches the ask's expected hash).
- Corpus source → `f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a`
  (matches the row's expected hash and the value carried in the artifact header line 6
  and SOURCE.md line 9).

Header block (artifact lines 1–12) is complete: unit-id, corpus-row, source-repo,
source-commit, source-path, source-sha256, license Apache-2.0 (permissive — no A8
hygiene issue), purpose `spending`, base-commit `2c2700dcc…` (verified to exist: `git
log --oneline -1 2c2700dcc` → `2c2700dcc review(stage0): accept finite R4 exit
correction`), date 2026-09-30, lane `w6-cu-0169-cabol` (matches the accepted wave
convention: CU-142 carries `w4-cu-0142-cabol`, CU-136/212 carry `w2-cu-…-cabol`),
reviewer `queued` — correct for a round-1 artifact per the rubric; the parenthetical
suffix is byte-identical to accepted precedent CU-142:12. CBL-04 locked rule honored:
no `SCRIPT-PURPOSE.` on the tagged-LINKAGE artifact; purpose stated in the banner
(line 8) with the TAG 1 declaration (line 309).

### F-2 — Parse gate reproduced exactly (class 6, PASS; A6 basis)

Command (exactly as the ask names it), run from `/Users/angerman/Projects/zw3rk/cabol`:

```
./_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.cabol
```

Output: exit 1; first diagnostic line
`error: [CABOL-SYNTAX-ERROR] /Users/angerman/…/CU-169-marlowe-example-zero-coupon-bond.cabol:285:36`
with `Error: Unknown keyword '0'` pointing at `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`
(artifact line 285). This matches VERIFICATION.md's cabol section (exit 1,
`parse-rejected-route-prelock`, first diagnostic `…cabol:285:` — a faithful prefix of
the line I reproduced). The rejection is on the locked `USAGE DATA TAG 0` form, which is
LOCK-sanctioned (`test/family/locked_fc01/family_vesting_claim.cabol:10`) and gets the
identical rejection class as LOCK itself per the style guide's A6 note (`Unknown keyword
'0'`). Both A6 conditions hold: (a) the rejected form is authority-sanctioned, (b) the
failure is reproduced and logged. No executable build was performed; the pre-existing
`_build/install/default/bin/cabol` symlink was used as-is.

### F-3 — Fidelity complete and grounded (class 1, PASS)

Source read in full (215 lines). Every policy-bearing item traces:

- Literals: principal 50000000 (yaml 38/45/60/69 → artifact 229), interest 3000000
  (yaml 61/70 → artifact 230), repayment 53000000 (yaml 164; also the AddValue fold —
  see below → artifact 231), outer timeout 1929587625000 (yaml 82 → artifact 232
  WS-LEND-BY), inner timeout 1961123625000 (yaml 80 → artifact 233 WS-REPAY-BY), role
  names (yaml 37/53 etc. → artifact 236-237), ADA `Token "" ""` (yaml 39-41 etc. →
  artifact 245-246 `VALUE x""`).
- Operator: the source's only computed value, `add: 50000000 and: 3000000` (yaml 59-61,
  68-70), is folded to the constant 53000000 — verified against the pinned semantics:
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs` (commit 99f432d8ef9d) line ~472
  `AddValue lhs rhs -> eval lhs + eval rhs`. The fold is banner-disclosed (artifact
  lines 20-24), and WS-INTEREST is carried for traceability.
- Branches: both deposit cases, both `timeout_continuation: close` arms, and the
  wrong-state inputs (borrower deposit while awaiting lender, re-lending) all render —
  the wrong-state rejects match the source's NotAppliedAction → transaction error path
  (applyAction, `Semantics.hs:684-693`, verified: equality on accId/party/token/amount).
- State transitions: the two-state model (Constr 0/1 `[minTime]`) with the continuation
  minTime = max(tx-valid-from, state minTime) restatement (artifact 479-489) is
  decision-exact per `fixInterval` (`Semantics.hs:447-463`, verified: `newLow = max low
  curMinTime`, `newState = state{minTime = newLow}`, `IntervalInPastError` when
  `high < curMinTime` — the artifact's state-level guard at 339/359).
- Timing fences: deposit requires the effective interval end strictly before the
  timeout (artifact 392, 519 `IS NOT LESS THAN` on `CALL "tx-valid-to"` — the CU-089/
  CU-136 idiom, verified present in CU-136:205-207), matching `When _ timeout cont`:
  `endTime < timeout → NotReduced; timeout <= startTime → continuation; else
  AmbiguousTimeIntervalReductionError` (Semantics.hs ~618-632, read directly). The
  close fence (artifact 612-616, 632-636) requires `timeout <= max(from, minTime)` —
  the nested two-IF spelling is exact for the max(), and the ambiguous span and the
  pre-timeout useless-transaction error (`TEUselessTransaction`, Semantics.hs ~815-822,
  read directly) both reject, as the banner claims.
- Payment legs: Pay-to-Party leaves the contract's own value unchanged (giveMoney:
  `Party _ -> accounts` unchanged + payment effect, Semantics.hs ~575-582, read
  directly) → the lender arm's lovelace conservation leg (artifact 496-503) and the
  borrower arm's close with no continuation output (artifact 591-595, per Close →
  refundOne on empty accounts, Semantics.hs ~594-601) are exact; the payout *delivery*
  legs (50 ADA to the borrower's role-payout output, 53 ADA to the lender's) are the
  inexpressible part, fail-closed per CBL-28(b) and disclosed (banner lines 156-178,
  LIMITATIONS.md lines 9-11) with the Run.hs grounding verified: role-payout output with
  datum `(rolesCurrency, role)` (Run.hs 763, 779-780) and role-token authorization via
  the CLI's role extraction emitting `singleton(rolesCurrency, role, 1)` (Run.hs
  1068-1076, 1092) — all read directly in the pinned repo.
- Redeemer/input model: Constr 0/1 deposits + Constr 2 empty-input close is disclosed
  as this model's encoding (banner lines 78-92), with IDeposit field order verified at
  `Core/V1/Semantics/Types.hs:338` (`IDeposit AccountId Party Token Integer`) and
  `AccountId = Party` at Types.hs:140; the one-redeemer-per-transaction collapse is
  disclosed with the argument that every source-accepted multi-input tx contains a
  deposit and lands in a keyed-reject arm (banner 180-185) — since both deposit arms
  reject fail-closed, the artifact is strictly stronger, honestly recorded.
- Subject selection: the on-chain subject is the Marlowe semantics spending validator
  (correct for a W6 Marlowe-contract-definition row per the review instructions); the
  compiled validator ships as a precompiled blob (verified: `marlowe/src/Language/
  Marlowe/Scripts.hs:9-10` `readPlutusScript "scripts/marlowe-semantics.plutus"`), so
  rendering from the pinned reference semantics module is the available basis and is
  disclosed as such (banner 46-55, LIMITATIONS 18). The golden-reference shape claim
  (banner 42-44) is verified: `marlowe-test/src/Spec/Marlowe/Semantics/Golden/
  ZeroCouponBond.hs:52-74` is the same tree with different constants, and lines
  108-124 show accounts empty after each step, supporting the pinned-accounts model.
- Off-chain scope: CreateWallet/Mint/AutoRun/Prepare/CheckBalance/Withdraw (yaml
  3-215) are disclosed as scenario plumbing with the role-token mint identified as
  provisioning (banner 57-63) — judged as honest recording of a dual-purpose source.

No silent simplification found: every gap (payout pins, continuation tag, output-probe
narrowing, ADA-only conservation, placeholders, input-list collapse) carries both a
banner record and a LIMITATIONS.md cabol entry.

### F-4 — Surface legality (class 2, PASS)

- LINKAGE skeleton is LOCK-verbatim: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` /
  `02 TX-INFO USAGE DATA TAG 0.` with the 17 TxInfo slots as FILLER + typed
  `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (artifact 285-303 vs LOCK 10-29);
  `02 REDEEMER USAGE DATA.` (artifact 307 vs LOCK 31); `SPENDING-INFO USAGE DATA
  TAG 1` / `SPENDING-REF … TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` /
  `TX-INDEX USAGE INTEGER` (artifact 309-312 vs LOCK 34-37); `USAGE DATA OPTIONAL`
  datum with no TAG stated, dispatching by EVALUATE MATCHING (artifact 317 vs
  CU-142:268, the accepted spelling).
- EVALUATE MATCHING with WHEN CONSTR binds is FC05-canonical
  (`examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:68-88`); nested
  EVALUATE inside WHEN branches, EVALUATE MATCHING on WORKING-STORAGE bind targets,
  empty binds `()` and nominal-width bytestring binds are all CU-142-accepted
  precedent (CU-142:280-302, 424-435; CU-146:222-230) and are flagged for review in
  the artifact's own banner (lines 209-217) exactly as CU-142 did.
- The load-bearing soundness claim behind the nominal `PIC X(15)/X(17)` role binds —
  "the unwrap keeps the full bytestring; the PIC selects the unwrap only — transform
  semantics at the base pin" (banner 214-217) — is TRUE and I verified it at the base
  commit itself: `git show 2c2700dcc:src/cps/transform.ml` → `unwrap_for_bind` picks
  `PUnBData` from the PIC containing 'X' and binds the full unwrapped bytestring with
  no width truncation; `EQUALS-BYTES` maps to `PEqualsByteString` at base
  (`transform_expr.ml:877-878`). So a forged longer role name cannot prefix-match.
- `FUNCTION EQUALS-BYTES(…)` is in the GRAMMAR §6 catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210`) and in accepted precedent
  (CU-040:308+ uses the identical multi-line invocation form).
- Every CALL spelling used is a registered builtin at the base commit (`git show
  2c2700dcc:src/cps/transform.ml` registration table: `value-spent-of-asset`,
  `tx-valid-from`, `tx-valid-to`, `count-tx-inputs-at-script`,
  `count-tx-outputs-at-script`, `sum-input-value-at-script`,
  `sum-output-value-at-script`; `read-output-datum-field-int` implemented at base
  transform.ml:3230). Campaign census: 47 prior uses of `value-spent-of-asset`, 56 of
  `read-output-datum-field-int`.
- Placeholders: `PIC X(28) VALUE SPACES` is the CBL-30(3) CU-084 spelling (CU-142:186
  carries the same); `PIC X(1) VALUE x""` ADA operands are the CU-040/CU-142 idiom.
- Fixed columns (CBL-02) verified mechanically with awk: comment `*` at col 7,
  division/paragraph/01-names at col 8, items and sentences at col 11/12; no
  free-format or tab violations (output of the awk checks inspected).
- No invented syntax, no cross-language leakage, no embedded UPLC, no imports; file is
  self-contained and closed by `END CONTRACT CU-169-MARLOWE-ZERO-COUPON-BOND.`

### F-5 — Honesty audit (class 4, PASS)

Every claim in SOURCE.md/LIMITATIONS.md (cabol sections) and the banner that I could
test was tested and held:

- "Provenance verified by lane: yes" — both hashes verified by me (F-1).
- Parse record (VERIFICATION.md cabol: exit 1, state, diagnostic) — reproduced
  byte-for-byte in shape (F-2).
- "as shipped (28 space bytes) the role probes read 0 and both deposit arms reject
  fail-closed" — verified by reading the legs: `value-spent-of-asset` on SPACES
  returns 0 → `WS-ROLE-QTY IS LESS THAN 1` rejects at artifact 455-456 / 581-583
  (leg 3 in both arms), before any placeholder-dependent census.
- "the close arms are decision-exact even as shipped" — verified: CHECK-S0-TIMEOUT
  and CHECK-S1-TIMEOUT use only WS-FROM/WS-TO/WS-MIN-TIME and the timeout constants
  (no WS-OWN-HASH/WS-ROLE-CURRENCY dependence except the count-zero leg, which reads
  0 for a SPACES hash and passes — exactly as the banner states, artifact 148-154).
- All pinned-repo citations audited and confirmed (F-3), including the line ranges.
- LIMITATIONS.md cabol entries map one-to-one onto banner records and onto the code;
  nothing overstated; the net-relation statement in the banner (lines 192-207:
  close arms "neither weaker nor stronger", deposit arms strictly stronger with
  constants substituted, "never weaker than the source" in every configuration) is
  consistent with the code as I read it.

### F-6 — Non-blocking recording observation (for the controller, not an artifact defect)

LIMITATIONS.md's cabol section carries all per-gap records but does not carry the
explicit one-sentence "Net acceptance relation (CBL-28): …" summary that accepted
precedent CU-142's cabol section carries (CU-142 LIMITATIONS.md:21) and that CBL-28's
DON'T clause asks each language section to state. The full statement is present
verbatim in the artifact banner (lines 192-207), and the lane is barred by its
one-artifact-file law from writing LIMITATIONS.md (the file is controller-assembled),
so the artifact under review is complete and honest; this is a one-line controller
followup when assembling the next LIMITATIONS revision, not grounds for REVISE of the
artifact. Recorded here so it is not lost.

### F-7 — Idiomaticity nits (non-blocking)

- `WS-INTEREST` (artifact 230) is declared and never read by any paragraph; its
  purpose (source-literal traceability of the folded AddValue) is banner-documented
  and matches the unit's pascard convention ("interestAmount carried unread"), but a
  reader must consult the banner to know it is intentional.
- `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (artifact 294) is declared but unused —
  the timing legs go through the CALL probes. CU-089:113 does exactly the same
  (declare + probe), so this is convention-consistent; noting only for completeness.

Neither rises to a REVISE: both are precedented spellings with disclosed intent.

## Checks run (all executed during this review)

1. `shasum -a 256` on the artifact and the corpus source (F-1) — both match.
2. `./_build/install/default/bin/cabol parse <artifact>` from the repo root (F-2) —
   exit 1, diagnostic at line 285 col 36, `Unknown keyword '0'`.
3. Full read of the corpus source yaml (215 lines) and the artifact (643 lines).
4. Full read of SOURCE.md, LIMITATIONS.md, VERIFICATION.md (all five language
   sections; the four non-cabol sections were read for context only).
5. Read of the rubric, the cabol style guide (`sections/cabol.md`), the locked
   fixture `test/family/locked_fc01/family_vesting_claim.cabol`, FC05
   `ref.cabol`, and the FC00–FC07 directory listing.
6. Direct reads at the pinned repo (99f432d8ef9d): Semantics.hs (421-473, 575-632,
   682-695, 756-790, 815-825), Core/V1/Semantics/Types.hs (136-154, 336-358),
   marlowe-cli Run.hs (760-782, 1066-1094), Scripts.hs (1-14), Golden/
   ZeroCouponBond.hs (52-74, 108-124).
7. Base-commit verification via `git show 2c2700dcc…:src/cps/transform.ml`
   (unwrap_for_bind, builtin registration table), `git show …:src/cps/transform_expr.ml`
   (EQUALS-BYTES), and `git log --oneline -1 2c2700dcc`.
8. Precedent greps across `examples/corpus-idiomatic/`: CALL-spelling census,
   FUNCTION EQUALS-BYTES form (CU-040), empty Constr binds (CU-146), lane-id and
   reviewer-token conventions (CU-084/CU-136/CU-142/CU-212), net-relation sentence
   precedent (CU-142 LIMITATIONS.md).
9. awk fixed-column checks on the artifact (CBL-02).
10. Grammar check: `EQUALS-BYTES` in `docs/CABOL - Formal Grammar
    Specification.md:210`.

## What I did NOT check

- Campaign ledger states (units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md, campaign.lock.json, catalogue-map.jsonl) — off-limits to this reviewer;
  consequently the controller's "5/5 provenance_ok" and wave-selection claims in
  SOURCE.md are untested by me (the underlying hashes themselves I did verify).
- The four sibling-language artifacts of this unit (.pascard/.abas/.karda/.clog) and
  their LIMITATIONS sections — separate reviews; read only for context.
- No build of any kind was run (`dune build`/`make` are forbidden to this review);
  the parse gate used the pre-existing `_build/install/default/bin/cabol` binary
  unmodified. No route-acceptance test of locked forms is possible by design (A6).
- Runtime/UPLC execution semantics of the artifact (no compiler route exists for the
  locked surface at the base pin); soundness conclusions rest on the transform source
  read at the base commit (F-4) and the pinned Marlowe semantics, not on execution.
- CBL-27 helper mappings (vodka/opshin) — not applicable: this source has no such
  helper; the time-fence reading here is grounded directly in the pinned Marlowe
  When-reduction code, which I read.

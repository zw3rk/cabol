# W7 r1 senior review — CU-127-muesliswap-order-book-contracts × adabasic

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects)
**A6 confirmed: yes** — every locked-surface form used is authority-sanctioned and the parse
failure is reproduced and logged.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30. W7 review
  round 1 (campaign plan T-21). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.abas`
  (sha256 `51f101a7e53d3dde639485ec6d7dd5e30c4010e3002cb99e46430cb2cd334f23` — verified this
  session, matches the ask and coverage.jsonl).
- **Corpus source of record:** `order-validator/src/Cardano/MuesliSwapOrderValidator/OrderValidator.hs`
  @ `bdd5b2f344697b3d866d12918e1a03c9009bc3e9`, read IN FULL (183 lines); sha256 verified
  `96677cc0436775a2b0c4e9091c75955033b3739784316b6d075daa1e5fc68748` — matches the ask,
  the artifact header (`:6`), and SOURCE.md (`:10`).
- Bias control honored: the translator self-report was never requested; SOURCE.md and
  LIMITATIONS.md were audited claim-by-claim against the source and the artifact, and no
  companion claim was credited as proof of anything I did not independently verify.

## Six rubric classes

### 1. Fidelity — no findings (blocking clear)

Every policy-bearing element of the source is either translated or recorded:

- **CancelOrder** (source `:87-88`, `checkSig` `:148-149` = `txSignedBy info (oCreator order)`):
  translated exactly as `REQUIRE OrderState.Creator IN Ctx.Signers` (artifact `:102`) — the
  pinned mapping (style guide ABA-15: typed membership in `Ctx.Signers`); the key is read from
  the decoded datum, no literal (ABA-16). Followed by explicit `ACCEPT` (`:103`, ABA-05).
- **FullMatch** (source `:89-91` = `correctFull` `:141-146` ∧ `twoParties` `:151-156`): every
  helper it depends on is inexpressible on this surface — output iteration with
  address→pkh projection (`getsValue`/`resolvePubKeyHash` `:108-118`), input scanning with
  datum-hash+address tests (`isOwnScriptInput` `:124-129`, `inputValueFromScript` `:131-136`,
  `ownInValue` `:104-106`, `scriptAddress` `:120-122`), multi-asset value algebra
  (`orderedValue` singleton `:100-102`, `<>`, `geq`), pair counting (`:151-156`) — none
  sanctioned (ABA-08 projections, ABA-13 no loops, ABA-20 table). The arm fails closed
  `REJECT "full match cannot be verified"` (`:113`), posture ladder rung (b) per ABA-22.
  Every named leg and helper appears in the header narrative (artifact `:32-47`) and in
  LIMITATIONS.md adabasic `:36`.
- **1500000-lovelace floor** (source `:144`, `:146`): no constant-literal spelling exists on
  this surface (ABA-20 constants row, FAM-2 open decision); recorded in header (`:53-55`) and
  LIMITATIONS `:37` — correct action, no literal fabricated.
- **Trace strings**: all four preserved verbatim in the header — "signature does not match
  creator in datum" (`:26-27`), "invalid public key hash" (`:37-38`), "expected creator to
  get all of what she ordered" / "only matches of pairs of orders allowed" (`:46-47`),
  matching source `:88`, `:111`, `:90`, `:91`.
- **Datum shape**: source nests `Order` inside `OrderDatum` (`:48-53`, `:72-74`); flattened to
  one DIM record with PascalCase renames — disclosed in the header schema note (`:71-81`) and
  LIMITATIONS `:38`, with the correct shape-only argument (no leg consumes
  BuyCurrency/BuyToken/BuyAmount because FullMatch fails closed; CancelOrder reads Creator
  alone).
- **Purpose**: spending, preserved (source is a typed `OrderScript` validator whose own-input
  reads confirm the spending boundary, `:79-82`, `:104-106`). No source constraint silently
  dropped: the source has no validity-interval constraint and none was added.
- **Net acceptance relation**: "strictly stronger than the source; CancelOrder accepts exactly
  the source's creator-signed cancels; every source-acceptable FullMatch execution is rejected
  here" (artifact `:64-69`) — verified sound against the source semantics (acceptance set is a
  subset; the FullMatch arm accepts nothing).
- **Line citations**: every source line range cited in the header and LIMITATIONS
  (`:48-53`, `:67`, `:72-74`, `:79-82`, `:85-91`, `:100-102`, `:104-106`, `:108-111`,
  `:113-118`, `:124-129`, `:131-136`, `:138-146`, `:141-146`, `:148-149`, `:151-156`) was
  checked against the file and is accurate. Tag claims (CancelOrder = 0, FullMatch = 1,
  artifact `:97`, `:105`) match `unstableMakeIsData` declaration order over
  `data OrderAction = CancelOrder | FullMatch` (source `:67`).

### 2. Surface legality — no findings (blocking clear)

Code census (all 16 non-comment lines, listed by the scan below): `CONTRACT`/`TARGET
PlutusV3`/`USES`/`VALIDATOR`+`SPENDING CONTEXT Ctx`/`DIM … AS … = Ctx.Datum`/`SELECT CASE
REDEEMER`+`CASE`/`CASE ELSE`/`END SELECT`/`REQUIRE … IN Ctx.Signers`/`ACCEPT`/`REJECT "…"`/
`END VALIDATOR`/`END CONTRACT` — every one is the locked fixture's spelling
(`test/family/locked_fc01/family_vesting_claim.abas:1-15`, sha256 verified
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`) or the LD-A4
supplemental form; `SELECT CASE REDEEMER` and `unsupported redeemer` were confirmed present
in the Phase 8 authority HTML itself (grep of
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`).
`USES OrderDatumV1` follows the accepted campaign datum-stand-in convention (CU-017
`USES EscrowDatumV1`, CU-097 `USES SwapDatumV1`). Comments are apostrophe-only (ABA-02);
a python scan found no tabs, no trailing whitespace, no `*>`/`(*…*)`/`{…}`/`//`/`%` markers,
and no pre-lock keywords (`MATCH`, `WHEN`, `WITH`, `TRANSACTION_*`, `FOR EACH`, `CONST`,
`FUNCTION`, value predicates, …). No cross-language leakage. Route behavior was not used as
the legality test (the pre-lock `parse` route rejects the locked `TARGET PlutusV3` spelling —
expected per ABA-03/A6 and reproduced below). W7 context: the license disclosure and subject
selection are handled below; this row's source defines one validator, so no ABA-23
subject-selection question arises, and the unit's five languages all declare purpose
spending (SOURCE.md `:21-45`).

### 3. Idiomaticity — no findings (quality clear)

The artifact reads like its accepted same-language precedents, which I read in full:
CU-017 (pilot, `examples/.../CU-017-cardano-foundation-template-escrow-aiken/CU-017-...abas`)
and CU-097 (W2, `examples/.../CU-097-mesh-swap/CU-097-mesh-swap.abas`, confirmed
`accepted-pending-route | ACCEPT (W2 round 1)` in coverage.jsonl). Shared conventions all
present: same 12-key lowercase-dashed provenance block in the same order; `USES <X>DatumV1`
+ `DIM <Local> AS <X> = Ctx.Datum`; REQUIRE-in-CASE + ACCEPT arm (CU-097 `:74-75` ↔ artifact
`:102-103`); fail-closed `REJECT "<leg> cannot be verified"` idiom (CU-017 `:48,57,63` ↔
artifact `:113`); `CASE ELSE / REJECT "unsupported redeemer"` (CU-017 `:64-65`, CU-097
`:76-78` ↔ artifact `:114-118`); net-relation sentence in the header (CU-097 `:45-49` ↔
artifact `:64-69`); CASE arms in source match order (CancelOrder then FullMatch, source
`:87-91`); four-space indent per level, CASE arms at 8, statements at 12; PascalCase names
`FamilyMuesliSwapOrderBook` / `Order` / `OrderState` / `Ctx` / `Creator` (ABA-17). No
non-idiomatic-but-legal constructs found.

### 4. Honesty — no findings (blocking clear)

Every testable claim in the adabasic sections of SOURCE.md/LIMITATIONS.md was audited:

- "SHA256 of the source was verified this session and matched" (LIMITATIONS `:45`) — I
  verified independently: matches.
- "the artifact uses only fixture/authority-sanctioned forms" (LIMITATIONS `:45`) — confirmed
  by the full code census (no invented syntax anywhere).
- "FullMatch arm fails closed … net relation: strictly stronger than source" (LIMITATIONS
  `:36`) — confirmed against the source semantics.
- "no constant-literal spelling exists (ABA-16/FAM-2)" (LIMITATIONS `:37`) — matches the
  ABA-20 table's constants row (open decision → gap).
- "CASE ELSE … kept for explicit totality per ABA-12/CU-097 precedent" (LIMITATIONS `:40`) —
  CU-097 verified accepted with exactly this arm and this justification.
- Header/LIMITATIONS net-relation and trace-string claims — all verified true (see class 1).
- No overstated fidelity, no missing limitation for any dropped source element, and no
  verification data beyond what the gate actually produced.

### 5. License/provenance — no findings (blocking clear)

Artifact header carries all required fields with correct values (artifact `:1-12`): unit-id
`CU-127-muesliswap-order-book-contracts`, corpus-row `CC-0127`, source-repo, source-commit
`bdd5b2f344697b3d866d12918e1a03c9009bc3e9`, source-path, source-sha256 (verified above),
license `unknown`, base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date `2026-09-30`,
lane `w7-cu-0127-adabasic`, reviewer `queued`, purpose `spending`. The lane spelling is
wave-uniform (every W7 adabasic artifact reads `w7-cu-NNNN-adabasic`) and matches
coverage.jsonl verbatim for this cell. `reviewer: queued` is correct — this is round 1, the
artifact has not been through an earlier review round. License disclosure (the only thing
under review for a W7 user-ruling promotion row): recorded verbatim as `unknown` in the
header and SOURCE.md (`:6` "empty corpus record — user promotion 2026-09-30", `:11`) and
never invented or upgraded — disclosure is proper; the underlying license question was
settled by the user on 2026-09-30 and is not re-litigated here.

### 6. Parse evidence — no findings (blocking clear)

VERIFICATION.md (`:28-33`) records the gate: command, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at `…abas:84:1: [ABAS-E2101]`. I reproduced it
myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.abas
/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.abas:84:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Line 84 of the artifact is `TARGET PlutusV3` — the locked spelling the pre-lock route
rejects ("requires a dotted target name", i.e. the pre-lock `Cardano.PlutusV3`), exactly the
divergence the style guide's surface-baseline caveat documents for this base. Location and
error code match the record. (Non-blocking observation O-1 below on truncation.)

## Non-blocking observations (not rubric defects; no action required for this cell)

1. **O-1 — recorded diagnostic is a fixed-width prefix.** VERIFICATION.md's adabasic
   diagnostic stops at "TARGET requires " (measured 200 chars); the full reproduced line is
   220 chars and starts with the recorded string (verified with python). The truncation
   originates in the controller's gate tooling — coverage.jsonl carries the identical
   200-char string — and the file:line:col and error code are exact. No correction needed.
2. **O-2 — LIMITATIONS trace-string citation range.** LIMITATIONS adabasic `:41` says the
   source trace strings are preserved "(:88-91)"; three of the four live at `:88/:90/:91`,
   and the fourth ("invalid public key hash", source `:111`) is also preserved verbatim in
   the header (`:37-38`) but outside the cited range. The preservation claim is true for all
   four; the range is merely incomplete.
3. **O-3 — unit-level posture reconciliation (controller item, not this cell).** Within this
   unit, the cabol cell renders partial FullMatch legs with disclosed fail-open corners
   (LIMITATIONS cabol `:9-11`) while adabasic (and pascard/karda/cardalog) hold FullMatch
   fail-closed. Per the review instructions this is a unit-level reconciliation item for the
   controller, not a per-cell defect; recording it here so it is not lost.

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact → `51f101a7…334f23` (matches ask + coverage.jsonl).
2. `shasum -a 256` on the pinned corpus source → `96677cc0…c68748` (matches ask + header +
   SOURCE.md).
3. `shasum -a 256` on the locked fixture → `964b9604…f649d9` (matches style-guide pin);
   fixture read in full.
4. Read `OrderValidator.hs` in full (183 lines); verified every source line citation in the
   artifact header and LIMITATIONS.
5. `_build/install/default/bin/adabasic parse <artifact>` from the repo root → exit 1,
   `…abas:84:1: [ABAS-E2101] TARGET requires a dotted target name` (A6 reproduction above).
   No build was run; the binary pre-existed.
6. Read SOURCE.md, VERIFICATION.md, LIMITATIONS.md in full; audited the adabasic claims.
7. Read-only coverage.jsonl lookups: CU-127 adabasic row (lane/state/diagnostic match the
   header and VERIFICATION.md) and CU-097 adabasic row (accepted-pending-route, ACCEPT W2 r1
   — precedent confirmed accepted).
8. Read accepted precedents in full: CU-017 `.abas`, CU-097 `.abas`.
9. Python scan of the artifact: no tabs/trailing whitespace, no foreign comment markers, no
   pre-lock keywords; full census of the 16 code lines (only scan hit was the substring "Or "
   inside `VALIDATOR Order` — false positive).
10. grep of the Phase 8 authority HTML: `SELECT CASE REDEEMER` and `unsupported redeemer`
    present (LD-A4 supplemental form confirmed in the authority itself).

## What I did NOT check

- The four sibling-language artifacts of this unit (cabol/pascard/karda/cardalog) were not
  parsed or reviewed — out of scope for this cell; their gate rows were read in coverage.jsonl
  only as context for O-3.
- The controller's "(snapshot copy)" execution environment for the recorded gate was not
  reconstructed; I ran the live `_build/install/default/bin/adabasic` binary directly instead.
- No claim about the underlying license of MuesliSwapTeam/muesliswap-cardano-contracts was
  investigated (user-settled 2026-09-30; only the disclosure was judged, and it is proper).
- The corpus catalogue row for CC-0127 was not independently opened; the ask's record
  ("license unknown") and the verbatim header/SOURCE.md disclosure were the judged material.
- No dune build or make was run (prohibited); the parse used the pre-existing binary.

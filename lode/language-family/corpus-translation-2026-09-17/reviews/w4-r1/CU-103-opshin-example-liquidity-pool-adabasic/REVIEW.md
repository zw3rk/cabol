# REVIEW — CU-103-opshin-example-liquidity-pool × adabasic (W4 round 1)

**VERDICT: ACCEPT** (recordable `accepted-pending-route`: a6_confirmed = true — every
locked-surface form used is fixture/Phase-8 sanctioned, and the pre-lock parse failure is
reproduced below and logged in the unit's VERIFICATION.md).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.abas` (131 lines, read in full)
- Source: `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/liquidity_pool.py` (643 lines, read in full)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md)
- Date: 2026-09-28 · Campaign base: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` · W4 review round 1 (campaign plan T-21)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes)

## Class 1 — Fidelity (blocking): PASS

The source is a spending validator (`get_spending_purpose` assert, source :604-607 applied at
:615) whose datum is a `PoolState` (:181-188) and whose redeemer is a four-variant
`PoolAction` union (:323; AddLiquidity=2, RemoveLiquidity=3, SwapAsset=1, PoolUpgrade=4 per
:299/:308/:289/:317 — the header's "CONSTR_ID 2, 3, 1, 4" in its listed order is accurate).
Every policy-bearing element traces to the artifact or to a recorded gap:

| Source | Artifact / record |
|---|---|
| Spending-purpose assert (:604-607, :615) | `SPENDING CONTEXT Ctx` (abas:96); mapped per LD-A3 in header abas:37-39 |
| `own_datum_unsafe` + `check_integrity(datum)` (:618-619) | `DIM PoolState AS PoolStateDatum = Ctx.Datum` (abas:100), placed before the dispatch as in the source; CU-112 mapping cited (abas:40-43) |
| Redeemer isinstance ladder (:626-643) | `SELECT CASE REDEEMER` arms in the source's dispatch order (abas:102-129) |
| `assert False, "Unknown redeemer"` (:642-643) | `CASE ELSE REJECT "unsupported redeemer"` (abas:125-128) |
| `check_valid_license_present` (:333-345; applied :627-631 Add/Remove, :634-638 Swap) | Fail-closed rung (b) on each gated arm; every missing capability recorded — input/value access (ABA-08), byte slice 16:32 + big-endian decode, validity-range **upper** bound (full interval unspelled, ABA-20) — LIMITATIONS.md:46, header abas:50-57 |
| `check_change_liquidity` (:348-437; applied :632) | Fail-closed; fraction arithmetic, value add/>= across dicts, exact-LP-mint (:35-43), output address equality, rebuilt-PoolState datum equality all recorded — LIMITATIONS.md:47, header abas:57-61 |
| `check_swap` (:440-524; applied :639) | Fail-closed; fee'd constant-product trade with negative expected changes and no-LP-mint scan (:46-55) recorded — LIMITATIONS.md:48, header abas:61-63 |
| `check_upgrade` (:527-595; applied :641) | Fail-closed; tally input, proposal integrity, union dispatch on the three `PoolUpgradeParams` fields, value/datum continuity recorded (incl. the source's own dummy `winning_tally_result` :203-221) — LIMITATIONS.md:49, header abas:63-66 |
| `check_integrity(redeemer)` (:617) | No equivalent; malformed redeemers reject at the CASE dispatch — recorded, CU-105 precedent (LIMITATIONS.md:51, header abas:44-46) |
| Own-input cross-check (:620-623) and own-output selection (:625) | Unrenderable; `SPENDING CONTEXT` binds the actually-spent UTxO — recorded (LIMITATIONS.md:50, header abas:69-72) |

No expressible leg was silently dropped: the source contains **no** signer check (verified by
grep — auth is the license token and the tally's auth NFT) and its only time logic is
`before_ext` on the validity-range upper bound (:343-345), which the locked surface cannot spell
(ABA-20 last row: LD-A3 names the full interval but fixes no spelling). The artifact therefore
correctly uses neither `Ctx.Signers` nor `Ctx.ValidityStart` — and, importantly, did **not**
render the upper-bound check as a `Ctx.ValidityStart` comparison, which would have been the
wrong bound and fail-open; it fail-closed instead. Purpose preserved (A9: spending, header
abas:8). Net acceptance relation stated in both records: the artifact accepts nothing —
"strictly stronger" (header abas:84-89; LIMITATIONS.md:45) — consistent with the CU-017/CU-105
campaign wording for rung-(b) fail-closed postures (ABA-22(b)).

The source's dead `get_minting_purpose` (:598-601, defined, zero call sites — verified by grep)
carries no policy and needs no rendering; the value/fraction/interval helper algebra
(:24-160) is reachable only through the recorded inexpressible legs.

## Class 2 — Surface legality (blocking): PASS

Every code line was enumerated (grep -nv "^[[:space:]]*'" — 21 code lines, abas:91-131) and
each form is sanctioned:

- `CONTRACT FamilyOpshinLiquidityPool` / `TARGET PlutusV3` / `USES PoolStateDatumV1` — fixture
  `test/family/locked_fc01/family_vesting_claim.abas:1-3` (ABA-01/03/17); the `…V1` module is
  the CU-105-accepted campaign datum-module stand-in (CU-105 `.abas:61` `USES ListingDatumV1`),
  disclosed at abas:74-82 and LIMITATIONS.md:53.
- `VALIDATOR LiquidityPool` + `    SPENDING CONTEXT Ctx` + `    DIM … AS … = Ctx.Datum` —
  fixture :5-7 and LD-A3's checked-meaning table (Phase 8 authority,
  PHASE8-DESIGN-ACTIONS.html §ld-a3).
- `SELECT CASE REDEEMER` / `CASE <variant>` / `CASE ELSE` / `END SELECT` / `REJECT "<msg>"`
  — LD-A4's supplemental example verbatim in shape; `REJECT` with quoted message per ABA-06.
- `END VALIDATOR` / `END CONTRACT` — fixture :14-15.

No invented syntax, no cross-language leakage, no pre-lock forms: a word-bounded scan for
`WITH MATCH WHEN IMPORT CONST FUNCTION PARAMETER WHILE GOTO REM ENUM CHOICE OUTPUT_PAID_TO
SHA2_256_EQ TRANSACTION_SIGNED_BY Cardano MINTING CERTIFYING REWARDING VOTING PROPOSING`
returned hits only inside apostrophe comments (abas:31,43,53,60,64,87 — prose). No minting
forms and no pragma, so the wave-relevant FC04 v3-pragma-plus-mint-forms grammar hazard is
N/A. The FC canonical examples' pre-lock forms (`TARGET Cardano.PlutusV3`, `MATCH/WHEN`,
`TYPE … AS RECORD`, `TRANSACTION_*` — FC00/FC05 `port.abas`) are all absent.

The route's rejection is the A6 caveat, not a defect: the locked fixture itself fails the same
route with the same diagnostic (reproduced below).

## Class 3 — Idiomaticity (quality): PASS (two non-blocking observations)

The artifact is a faithful stylistic continuation of the accepted opshin adabasic line
(CU-112 pilot → CU-105 W2 → CU-107/CU-113 W3): same header block shape, prose policy map,
fail-closed ladder with one message per inexpressible leg ("add liquidity cannot be verified"
abas:109, … "unsupported redeemer" abas:128 — the CU-017 `.abas:48-65` DO ladder and CU-105
`.abas:76-85` messages), rationale comment inside each arm, four-space nesting, PascalCase
names (`FamilyOpshinLiquidityPool`, `LiquidityPool`, `PoolState`, `Ctx`), apostrophe comments
only, one statement per line, no tabs. Lane id `w4-cu-0103-adabasic` (abas:11) continues the
accepted `w2-cu-105-adabasic`/`w3-cu-0107-adabasic` convention (ABA-24(2)).

Observations (no rewrite demanded; neither affects the verdict):

1. **Citation precision (abas:56, LIMITATIONS.md:46):** the absent bytestring slice 16:32 +
   big-endian decode is cited to ABA-16, which governs identity/constant-literal spellings
   (FAM-2 open decision). The on-point citation is ABA-20's gap table (its bytestring-literal
   row points at ABA-16 only for *literal spellings*; byte *operations* have no row, so the
   governing law is ABA-20's "record the gap, never invent"). The substantive claim — no
   byte-op form exists on the locked surface — is correct.
2. **Quirk-note wording (LIMITATIONS.md:56):** ":593-595 attaches its message outside the
   assert call (bare assert, no effect)" — substance right (source :593-595 is
   `check_greater_or_equal_value(…), "Value must not decrease in upgrade"`, a tuple expression
   whose message element is discarded), but "bare assert, no effect" can be misread as "the
   check has no effect", which would be wrong: the call itself still executes and its internal
   asserts enforce. Suggested wording at the next natural touch: "the failure message is a
   dangling tuple element and never reaches the error; the call itself still enforces".
   Immaterial here — the whole PoolUpgrade arm fail-closes either way.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the unit companions was audited; none overstated, none fabricated:

- **Provenance:** `shasum -a 256` of the artifact → `56a764d5ed1b504bb96035ef3b676f5da5d03d997dc4bd2f8fbc28feaed80e94`
  and of the source → `5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9`,
  both matching SOURCE.md:9, the ask, and the artifact header (abas:6). SOURCE.md's fields
  (row CC-0103, repo, pin, path, MIT, base, date, purpose spending) all match reality.
- **Posture claims:** "all four redeemer arms fail closed … accepts nothing" (LIMITATIONS.md:45)
  — verified against abas:103-128 (every arm is a single `REJECT`).
- **"No signer leg exists anywhere in the source … Ctx.Signers/Ctx.ValidityStart are unused"**
  (LIMITATIONS.md:52) — verified both halves: grep of the source finds no
  signatories/signer reference, and the artifact indeed uses neither projection.
- **"PoolUpgrade carries no license gate in the source"** (LIMITATIONS.md:54) — verified:
  `PoolUpgrade` (:315-320) has no `license_input_index` and the validator's upgrade arm
  (:640-641) calls no license check, unlike :627-631/:634-638.
- **Header line citations** (abas:14-89) were checked one-by-one against the source —
  :163-169, :172-179, :181-188, :203-221, :323, :333-345, :348-437, :440-524, :527-595,
  :604-619, :620-625, :626-643 and the CONSTR_ID set all match.
- **Lane self-checks** (LIMITATIONS.md:56): source sha match — re-verified by me; tab scan and
  word-bounded forbidden-construct grep — re-run by me, both clean. The "git status porcelain
  shows only the new dir" claim is no longer re-verifiable (the workspace now holds the whole
  W4 wave) — recorded as not re-verified, not credited.
- **Cross-lane note for the controller (not adabasic-blocking):** the *pascard* section of this
  unit's LIMITATIONS.md (LIMITATIONS.md:37) states the upgrade leg's value-non-decrease check
  is "dead code in the source itself (missing assert, tuple expression, :593-595)". That is
  factually wrong about Python semantics: a tuple expression still evaluates its elements, so
  `check_greater_or_equal_value` runs and its internal asserts fire; only the message is
  ineffective. This belongs to the pascard lane's record and should be corrected there; the
  adabasic section's weaker wording (observation 2 above) is substantively accurate.

## Class 5 — License/provenance (blocking): PASS

Header (abas:1-12) carries all twelve fields — unit id, corpus row, repo, pin, path, source
sha256, license MIT, purpose, base commit, date 2026-09-28, lane, reviewer — all matching the
ask's row data and my verification. `reviewer: queued` is correct: this is the artifact's
first review round (W4 r1), so no reviewer id may appear yet (per the ask's rule; ABA-24(1)
has the controller fill it at acceptance). MIT license, no GPL/AGPL hygiene concern.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md's adabasic entry (command via `_build/install/default/bin/adabasic`, exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic
`…CU-103-…-liquidity-pool.abas:92:1: [ABAS-E2101] TARGET requires a dotted target name`) was
reproduced exactly:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.abas   (cwd: /Users/angerman/Projects/zw3rk/cabol)
examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.abas:92:1: [ABAS-E2101] TARGET requires a dotted target name
exit: 1
```

Line 92 is `TARGET PlutusV3` — the fixture's normative spelling (ABA-03); the pre-lock route
demands the dotted `Cardano.PlutusV3` form. The locked fixture fails identically
(`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted
target name`, exit 1; fixture sha256 re-verified as
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matching the style-guide
pin), proving the rejection is the route's pre-lock behavior, not an artifact defect.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned:
fixture (`CONTRACT`/`TARGET PlutusV3`/`USES …V1`/`VALIDATOR`/`SPENDING CONTEXT`/`DIM … =
Ctx.Datum`/`END VALIDATOR`/`END CONTRACT`) plus LD-A4's supplemental `SELECT CASE
REDEEMER`/`CASE`/`CASE ELSE`/`END SELECT`/`REJECT "…"` — nothing else appears in code. (b) The
parse failure is reproduced above and logged in VERIFICATION.md. Per rubric §5 the artifact
passes as `accepted-pending-route`; per the ask's note, no FC04 mint-shell composition is
present, so the known minting grammar hazard does not apply.

## Checks run (all during this review)

1. `shasum -a 256` — artifact `56a764d5…`, source `5cb8cace…`, fixture `964b9604…` (all match
   their pins).
2. Read source in full (643 lines), artifact in full (131 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, style guide `sections/adabasic.md`, locked fixture, Phase 8 authority
   LD-A3/LD-A4 (PHASE8-DESIGN-ACTIONS.html), FC00/FC05 canonical adabasic examples.
3. Parse gate: `_build/install/default/bin/adabasic parse <artifact>` from
   `/Users/angerman/Projects/zw3rk/cabol` → exit 1, `ABAS-E2101` at 92:1 (matches
   VERIFICATION.md); same command on the locked fixture → identical diagnostic, exit 1.
4. Tab scan (`grep -n "$(printf '\t')"` → none); word-bounded forbidden/pre-lock token scan
   (hits only in comments); code-line enumeration via `grep -nv "^[[:space:]]*'"`.
5. Source greps: `get_minting_purpose` (dead, :598 only), signer/validity references (none
   beyond the license expiry path), policy call sites (:627/:632/:634/:639/:641/:544).
6. Precedent verification: waves/W2-selection.md:78 (CU-105 ∈ W2), waves/W4-selection.md:71
   (CU-103 ∈ W4); accepted-review confirmations — reviews/w2-r1/CU-105-…-adabasic/REVIEW.md:3
   `VERDICT: ACCEPT`, reviews/w3-r1/CU-107-…-adabasic/REVIEW.md:3 and
   reviews/w3-r1/CU-113-…-adabasic/REVIEW.md:3 `VERDICT: ACCEPT`; artifacts read: CU-105,
   CU-017, CU-112, CU-107 (`.abas` files under `examples/corpus-idiomatic/cardano-2026-08-29/`).

## What I did NOT check

- No `dune`/`make` builds (forbidden by the ask); the parse used the pre-built
  `_build/install/default/bin/adabasic` symlink target, which existed and ran.
- The unit's other four language artifacts (out of scope — adabasic cell only).
- The lane's git-scope self-claim (no longer observable; workspace holds the W4 wave).
- Campaign ledgers' live coverage state: `review-log.jsonl` is not present under the campaign
  directory; per-round review dossiers were used for precedent confirmation instead.
- The corpus repo's git history beyond the pinned working-tree file (the file-level sha256 is
  the verification of record and it matches).

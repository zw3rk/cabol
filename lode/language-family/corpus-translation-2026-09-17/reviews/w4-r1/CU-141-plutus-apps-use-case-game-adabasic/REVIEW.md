# Senior review — CU-141-plutus-apps-use-case-game x adabasic (W4 round 1)

- verdict: **ACCEPT** (record **accepted-pending-route**: a6_confirmed is true and the pre-lock route rejects the locked surface)
- reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted
- date: 2026-09-28 (review executed 2026-09-29 session)
- campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes), plan §8 hooks A1–A12

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.abas`
(70 lines, ASCII-only, ends in newline; sha256 verified below).

---

## Checks run (all by me, this review)

1. `shasum -a 256` on the artifact and the corpus source (outputs in SHA256SUMS):
   - artifact = `fd89a155c993506bfc562fa0290f56a2e55ad987a5d5295862accf16bbb88dc0` — matches the ask.
   - source `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Game/Alonzo.hs` = `7f54f265ffa2d2837913421ac50fc6d7699d041064537edcac34962e8dd9e044` — matches the corpus row of record and the artifact header line 6.
2. Read the corpus source `Alonzo.hs` in full (203 lines) and audited every line
   citation the artifact and LIMITATIONS make (all verified — table below).
3. Parse gate reproduced from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.abas`
   → stdout: `examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.abas:60:1: [ABAS-E2101] TARGET requires a dotted target name`,
   **exit=1** — identical (command path aside) to VERIFICATION.md's adabasic entry.
4. Same route on the locked fixture `test/family/locked_fc01/family_vesting_claim.abas`
   → `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`, exit=1
   — the fixture itself fails the same way, so the artifact's rejection is the
   pre-lock-route baseline, not an unsanctioned construct.
5. Forbidden-form grep over the artifact
   (`\*>|%|\{|\}|\(\*|//|GOTO|line numbers|WITH |MATCH |WHEN |FOR EACH|WHILE|CONST |FUNCTION|PARAMETER|TYPE |ENUM|CHOICE|TRANSACTION_|Cardano\.PlutusV3|CONTEXT Ctx AS|IMPORT`)
   → no matches. Statement inventory (non-comment lines): `CONTRACT FamilyPlutusAppsGame` (59),
   `TARGET PlutusV3` (60), `VALIDATOR Guess` (62), `SPENDING CONTEXT Ctx` (63),
   `REJECT "guess cannot be verified"` (68), `END VALIDATOR` (69), `END CONTRACT` (70).
   No trailing whitespace, no tabs (verified with `cat -A`; an earlier BSD-grep `[ \t]` hit was a false positive on lines ending in the letter "t").
6. Style authorities read: `sections/adabasic.md` (ABA-01..ABA-24), the locked
   fixture, Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` LD-A3/LD-A4/FAM-1/FAM-2
   (LD-A3's checked-meaning table and LD-A4's supplemental SELECT CASE example
   extracted in full), FC00–FC07 inventory (FC06 `port.abas:17`
   `REQUIRE SHA2_256_EQ(preimage, hashlock)` confirmed — crypto is pre-lock only).
7. Precedents read: CU-137 `.abas` (same-repo fail-closed REJECT, w3-r1 ACCEPT per
   `reviews/w3-r1/CU-137-plutus-apps-use-case-currency-adabasic/REVIEW.md`), CU-148
   `.abas` (unit-redeemer "needs no CASE"), CU-017 `.abas` (reject-all ladder,
   ABA-22 DO); header-convention sample CU-005/029/041/112/139 `.abas`.
8. Corpus row CC-0141 verified against the corpus catalogue (read-only):
   `catalogue/tables/contract_catalogue.csv` line 142 — "plutus-apps use case — Game",
   canonical use case "State-machine game", Script purpose "Spending",
   repo IntersectMBO/plutus-apps.

## Class 1 — Fidelity (blocking): PASS

The whole on-chain policy of the source is two lines:
`mkValidator _ hs cs _ = isGoodGuess hs cs` (Alonzo.hs:120-121) and
`isGoodGuess (HashedString actual) (ClearString guess') = actual == sha2_256 guess'`
(:123-125) — the artifact records exactly this ("accept iff the datum digest
equals sha2_256 of the redeemer", artifact lines 22-24) and renders it fail-closed
(`REJECT "guess cannot be verified"`, line 68), the highest available rung of the
ABA-22 ladder given that every ingredient of the single policy leg is inexpressible:
sha2_256 (ABA-20 crypto gap — FC06's `SHA2_256_EQ` is pre-lock, verified), byte-string
equality (LD-A3 sanctions only `Ctx.Signers`/`IN` and `Ctx.ValidityStart`/PosixTime
comparisons — verified in the authority's checked-meaning table), redeemer payload
access (LD-A4 sanctions only `SELECT CASE REDEEMER` constructor selection;
`ClearString` is a newtype over `BuiltinByteString`, Alonzo.hs:87-88 — a bare
bytestring Data with no constructor, so no CASE exists to write; CU-148's
"the unit redeemer needs no CASE" precedent extends soundly), datum carrier
(`HashedString` :82-83 is a bare bytestring; a typed `DIM` needs a USES-exported
type per LD-A3; in-file type declarations are pre-lock only per ABA-20).

Every source line citation in the artifact and LIMITATIONS verified against the
file: module doc :21-29, lock endpoint :166-171 with `mustPayToTheScriptWithDatumInTx
(hashString lockArgsSecret)` at :170, `hashString` :135-136, guess endpoint :174-186
with `spendUtxosFromTheScript utxos redeemer` at :183, `clearString` :140-141,
mkValidator :120-121, isGoodGuess :123-125, newtypes :82-90 and ValidatorTypes
:96-99, GameParam :72-77 with the ignores-it note :117-118 and `gameAddress`
:101-103 (101 is the doc comment; the function is :102-103 — accurate),
findSecretWordValue/secretWordValue :189-197, selectList loop :199-202. All correct.

- GameParam non-relocation is correctly grounded and correctly not treated as a
  policy loss: mkValidator's first argument is `_` (:121) and the source's own
  comment (:117-118) says it parameterizes the address only — so ABA-24(3) datum
  relocation has no policy content to preserve; consistent with the unit's other
  four languages (each LIMITATIONS section records the same decision).
- Off-chain endpoints/helpers/datum-extraction/loop are out of artifact scope with
  accurate line cites (campaign convention, CU-137/CU-148 precedent).
- No silent simplification: every inexpressible leg is a recorded gap; nothing is
  accepted unverified ("this validator accepts nothing", artifact line 54).
- Purpose preserved (A9): source is a spending validator (`spendUtxosFromTheScript`
  :183; catalogue row Script purpose "Spending"); artifact `purpose: spending` +
  `SPENDING CONTEXT Ctx`.

## Class 2 — Surface legality (blocking): PASS

Every non-comment form in the artifact is sanctioned: `CONTRACT Family…` (fixture
line 1, ABA-01), `TARGET PlutusV3` (fixture line 2, ABA-03, LD-A3 table — not the
pre-lock `Cardano.PlutusV3`), zero `USES` lines (ABA-01 stars it; accepted CU-137
precedent has none), `VALIDATOR Guess` + indented `SPENDING CONTEXT Ctx` (fixture
lines 5-6, ABA-04), `REJECT "…"` with quoted message (LD-A4 supplemental example
`REJECT "refund is unavailable"`; ABA-06), `END VALIDATOR`/`END CONTRACT` (fixture
lines 14-15). No invented syntax, no cross-language leakage, no pre-lock forms
(check 5 grep clean). The minting-shell concern from the ask does not arise — no
minting forms are used. The parse failure is at `TARGET PlutusV3` (line 60), the
fixture's own spelling, and the fixture fails identically at its line 2 (check 4)
— evidence under A6, not a defect.

## Class 3 — Idiomaticity (quality): PASS (no rewrite suggestions)

Naming follows ABA-17 and the same-repo precedent: `FamilyPlutusAppsGame` matches
`FamilyPlutusAppsCurrency` (CU-137:13); `Guess` is a PascalCase role/action name;
the REJECT message idiom "guess cannot be verified" matches the CU-017 ladder
("…cannot be verified"). Layout: apostrophe comments, one statement per line,
four-space indent (ABA-18); the grounding block between the A1 header and
`CONTRACT` matches accepted CU-017/CU-139 precedent; header keys are the
campaign-wide lowercase spelling used by every accepted artifact sampled
(CU-005/017/029/041/112/137/139/148) — consistent convention, no W4 deviation.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited: both sha256s independently re-hashed (check 1);
all line cites verified (class 1); "crypto predicates are pre-lock only (ABA-20)"
verified against the style guide table and FC06:17; "the fixture and authority
sanction only IN membership and PosixTime comparisons" verified against LD-A3's
checked-meaning table (one pedantic caveat below — the load-bearing claim, no
byte-string equality anywhere, is true); net-acceptance sentence present in
LIMITATIONS.adabasic with the correct direction ("artifact accepts nothing;
source accepts exactly spends whose redeemer hashes to the datum digest -
strictly fewer accepts, fail-closed posture") per ABA-22; VERIFICATION.md's
adabasic entry reproduced byte-for-byte (check 3). The artifact under-claims
rather than over-claims throughout ("a fail-closed record of the owed policy,
not a rewrite of it", line 27-29). No fabricated evidence found.

## Class 5 — License/provenance (blocking): PASS

All twelve A1 header fields present and correct (artifact lines 1-12): unit-id,
corpus-row CC-0141 (matches catalogue csv line 142), source-repo
IntersectMBO/plutus-apps, source-commit dbafa0ffd…, source-path
plutus-use-cases/src/Plutus/Contracts/Game/Alonzo.hs, source-sha256 (verified),
license Apache-2.0 (permissive — matches the corpus row; no A8 GPL/AGPL issue),
purpose spending, base-commit 2c2700dcc… (campaign pin), date 2026-09-28, lane
`w4-cu-0141-adabasic` (wave convention `wN-cu-NNNN-adabasic`, matching
w2-cu-0139/w3-cu-0137), reviewer `queued` — correct: this is round 1, the
artifact has not been through an earlier review round.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command (`dune exec adabasic -- parse <artifact>`,
executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the full first diagnostic line. I reproduced
it exactly with the installed binary (check 3): exit=1, diagnostic
`…CU-141-plutus-apps-use-case-game.abas:60:1: [ABAS-E2101] TARGET requires a
dotted target name`; artifact line 60 is `TARGET PlutusV3`. The rejected form is
the locked fixture's own spelling (check 4). A5/A6 satisfied.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is
sanctioned by the locked fixture and/or the Phase 8 authority (class 2), and
(b) the parse failure is reproduced and logged in VERIFICATION.md (class 6).
Per rubric §5 the artifact is `accepted-pending-route`.

## Non-blocking observations (recorded, no action required)

1. The artifact's parenthetical "the fixture and authority sanction only IN
   membership and PosixTime comparisons" (lines 33-34) is a hair narrower than
   the authority inventory: LD-A4's explicitly-non-FC01 supplemental control-flow
   example shows `IF PAID_AMOUNT >= MINIMUM_PAID THEN ACCEPT END IF`, a numeric
   comparison used to illustrate IF syntax. No byte-string equality exists
   anywhere in the fixture or authority, so the claim that matters is accurate;
   no fidelity or honesty consequence.
2. The source targets ScriptContextV2 ("the Alonzo version", :29, :59) while the
   locked surface offers only `TARGET PlutusV3` (LD-A3). Campaign-wide convention
   (accepted same-repo artifacts CU-137/139/148 render V2 validators the same
   way); the policy ignores the ScriptContext entirely (:121), so no policy
   content turns on the era. The pascard sibling's LIMITATIONS notes the era
   point; the adabasic section does not — consistency-only observation.

## What I did NOT check

- The other four language cells of this unit (cabol/pascard/karda/cardalog
  artifacts and their LIMITATIONS/VERIFICATION entries) — out of scope for this
  per-artifact review. Noted in passing: VERIFICATION.md's cabol diagnostic is
  truncated mid-path ("…CU-141-plutus-apps-use-case-ga"), unaudited here.
- SOURCE.md's whole-wave "90/90 provenance_ok" claim — only this unit's slice
  was verified (both hashes).
- No `check`/lowering/execution route beyond `adabasic parse` was run (the style
  guide names `parse` as this language's route); no dune build or make was run
  (forbidden by the ask); the existing `_build` binary was used as-is.
- The translator self-report was neither requested nor reconstructed (plan §9);
  SOURCE.md/LIMITATIONS.md controller assemblies were audited claim-by-claim and
  credited only where independently verified above.

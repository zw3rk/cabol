# W7 r1 senior review — CU-133-plutus-cardano-samples × adabasic

**Verdict: ACCEPT (accepted-pending-route)**

- **Unit:** CU-133-plutus-cardano-samples (corpus row CC-0133, Example collection)
- **Language:** adabasic (`.abas`)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md),
  after the Kimi allowance was exhausted.
- **Date:** 2026-09-30 (review performed 2026-10-02); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign plan T-21).
- **a6_confirmed:** true (every locked-surface form used is authority-sanctioned; the parse
  failure is reproduced by this reviewer and logged in VERIFICATION.md — see §6).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.abas`
Source of record: `ernius/plutus-cardano-samples` @ `3b5476e45725578622889114e1b36d9a6cf56535`,
`src/MathBounty.hs`, read in full (205 lines).

---

## 0. Hash verification (run this review)

```
$ shasum -a 256 examples/.../CU-133-plutus-cardano-samples.abas
08b602fe5c40010dc9d68760eeff151173a8683b874fd8d7c7ba3a993bf552db   # matches ask
$ shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/ernius/plutus-cardano-samples/3b5476e45725/src/MathBounty.hs
b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78   # matches ask
$ shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9   # matches style guide §1
```

## 1. Fidelity — PASS (no findings)

Source policy inventory (from my full read of `MathBounty.hs`):

| Source element | Evidence | Artifact disposition |
|---|---|---|
| Whole on-chain policy `traceIfFalse "Wrong guess" $ x*x == y` | MathBounty.hs:62 | Inexpressible (no arithmetic, no integer equality, no redeemer value read on the locked surface); fail-closed `REJECT "bounty solution cannot be verified"` (.abas:79); gap recorded in header .abas:26-44 and LIMITATIONS.md adabasic §33-35 |
| Datum `MathBountyDatum { mTarget :: Integer }` | MathBounty.hs:49-52 | `DIM BountyState AS MathBountyDatum = Ctx.Datum` (.abas:70), mirroring the wrapper's datum decode (:84-85); field `Target` named in header .abas:55 |
| Redeemer `Integer` (RedeemerType, :76) + wrapper decode half | MathBounty.hs:76, 84-85 | Gap recorded (.abas:26-33, 57-59; LIMITATIONS.md:33) — no fabricated CASE labels (sound: the sanctioned redeemer access is constructor selection only, ABA-12/ABA-20; a bare Integer has no constructors) |
| Deadline leg (commented out in source) | MathBounty.hs:51, 63-66 | Correctly treated as non-policy; not resurrected, no strengthening added (.abas:46-47; LIMITATIONS.md:36) |
| Off-chain: BountyParams/SolutionParams, schema, bounty/solution endpoints, endpoints loop | MathBounty.hs:100-181 | Untranslated per campaign scope, recorded with line cites (LIMITATIONS.md:37) |
| Emulator trace (target 4, 10_000_000 lovelace, solution 2) | MathBounty.hs:188-204, values :197, :199, :202 | Recorded verbatim (.abas:49-50; LIMITATIONS.md:37) |
| Purpose: spending | MathBounty.hs:56 ("This method is the spending validator") | `purpose: spending` (.abas:8); `SPENDING CONTEXT Ctx` (.abas:66) — preserved, never swapped (A9) |

The fail-closed posture is the correct ABA-22 rung: the source's only leg gates release of
locked funds; accepting any spend would authorize taking the bounty unverified; rung (c)
documented fail-open is reserved for no-op-ish source accepts, which `x*x == y` is not.
The required net-acceptance-relation sentence is present in both records (.abas:39-44;
LIMITATIONS.md:35): artifact accepts nothing, strictly stronger, "must not be deployed in
the source's place". Matches accepted precedent CU-017 (pilot, r1 ACCEPT — decode datum,
reject per inexpressible leg) and W7 siblings CU-081/CU-111/CU-124 (postures verified by
grep this review: CU-111.abas:55, CU-124.abas:46-52).

No policy-bearing literal, branch, or operator of the source is missing without a
LIMITATIONS entry; no silent simplification found.

## 2. Surface legality — PASS (no findings)

Every form in the artifact body maps to the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, sha verified) or the Phase 8
authority via the style guide:

- `CONTRACT FamilyMathBounty` / `END CONTRACT` — fixture:1,15; ABA-01; PascalCase `Family<Unit><Phrase>` per ABA-17
- `TARGET PlutusV3` — fixture:2; ABA-03 locked spelling (NOT the pre-lock dotted `Cardano.PlutusV3`)
- `USES MathBountyDatumV1` — fixture:3 form, one module per line; campaign datum-module stand-in, disclosed in header .abas:52-59 and LIMITATIONS.md:38. Stand-ins are the established corpus-wide convention (40+ artifacts incl. accepted CU-005…CU-105 use `USES <X>DatumV1`); the fixture's own `VestingDatumV1` also resolves nowhere in `src/` at this base (grep run this review: no `DatumV1` in src/adabasic; only the locked_fc01 tests) — "no schema products resolve at this base" is accurate
- `VALIDATOR Solution` + indented `SPENDING CONTEXT Ctx` — fixture:5-6; ABA-04
- apostrophe comments — fixture:9; ABA-02/ABA-18 (no `*>`, no `{…}`, no `REM` misuse)
- `DIM BountyState AS MathBountyDatum = Ctx.Datum` — fixture:7 form; ABA-07
- `REJECT "bounty solution cannot be verified"` — ABA-06 (quoted message; plain form, no `ELSE`, no numeric code)
- `END VALIDATOR` — fixture:14; explicit termination per ABA-05

No `WITH` nesting, no `MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no `CONST`, no invented
syntax, no cross-language leakage, no pre-lock/locked mixing (ABA-19). The
bound-but-unconsumed datum local matches accepted CU-017's shape exactly (decode-then-
reject) and is disclosed (LIMITATIONS.md:38 "Target field has no expressible consumer").

## 3. Idiomaticity — PASS (no findings)

Reads like the fixture and the accepted corpus: four-space indent, one statement per line,
UPPERCASE keywords, PascalCase names (`FamilyMathBounty`, `Solution`, `Ctx`,
`BountyState`), rationale comments ahead of the statements they explain — the CU-017 /
CU-081 house voice. Header provenance keys are lowercase (`unit-id:` …), which deviates
from the ABA-02 sample's Title-Case but is the uniform campaign convention across accepted
waves (CU-017 pilot, CU-105 lane `w2-cu-105-adabasic` checked this review; CU-081 W7) —
ABA-02 itself says the keys are campaign metadata convention, not language syntax. Lane id
`w7-cu-0133-adabasic` is unit-based per ABA-24(2), matching the per-wave prefix pattern.

## 4. Honesty — PASS (no findings)

Every testable SOURCE.md / LIMITATIONS.md / header claim audited:

- Source sha256, pin, path, license, purpose, base commit: re-verified against the pinned file and the ask (§0; SOURCE.md:3-13).
- "integer multiplication and integer equality have no fixture or authority instance… corpus-wide grep found no arithmetic operator in policy code" — independently reproduced: `grep -rn "REQUIRE.*[*+/-]" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` → zero matches; fixture body has only `IN` and `>=`. CU-128 citation accurate (CU-128 .abas:113-116 records "arbitrary integer arithmetic … none sanctioned on this surface (ABA-08, ABA-13, ABA-20)").
- "CU-081 .abas:46-49" citation accurate — CU-081 lines 46-49 contain exactly the Void-redeemer no-casing reasoning invoked.
- CU-111/CU-124 fail-closed/strictly-stronger citations accurate (CU-111.abas:46-55; CU-124.abas:46-52).
- Every source line-cite in the artifact header and LIMITATIONS checked against my full read: :49-52, :51, :56-62, :63-66, :76, :84-85, :100-181, :188-204 — all correct (the :100-181 range starts one line after the address projections :98-99, but every item the records enumerate for that range — params, schema, endpoints, loop — lies inside it; immaterial).
- "no schema products resolve at this base" — verified by grep (§2).
- Lane-uncertainty disclosures (license recorded verbatim under the W7 user-ruling caveat without independent registry check; interpretive choice on omitting SELECT CASE entirely) are candid and correctly framed for the reviewer.
- Net-relation claim verified against both texts: the artifact's body is one unconditional REJECT, hence accepts nothing — strictly stronger than the source, exactly as stated.

## 5. License / provenance — PASS (no findings)

Header block (.abas:1-12) carries all required A1 fields with values matching the ask's
corpus row and my hash checks: unit-id, corpus-row CC-0133, repo, commit, path, source
sha256, license Apache-2.0 (matches the corpus row record given in the ask; the W7
ruling-promotion disclosure is present in LIMITATIONS.md:40-42), purpose spending,
base-commit, date 2026-09-30, lane `w7-cu-0133-adabasic`, reviewer `queued` — correct for
a round-1 artifact never through an earlier review. SOURCE.md is consistent (per-language
artifact paths, purpose spending with the :56 justification on the pascard section).
A8: no GPL/AGPL source; no hygiene issue.

## 6. Parse evidence — PASS (reproduced)

Command run this review, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.abas
/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.abas:62:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT:1
```

Identical exit code and first diagnostic to VERIFICATION.md's adabasic entry (its
diagnostic text is truncated at "dotted target na"; the full line is as above). Line 62 is
`TARGET PlutusV3` — the locked spelling (fixture:2, ABA-03). Control: the same route on
the locked fixture itself fails identically
(`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] …`, exit 1),
proving the rejection is the pre-lock route rejecting a sanctioned locked-surface form —
the A6 situation, not an artifact defect. VERIFICATION.md records command, exit, mechanical
state `parse-rejected-route-prelock`, and diagnostic: A5 satisfied.

**a6_confirmed = true**: (a) every form is fixture/authority/style-guide sanctioned (§2);
(b) failure reproduced by me and logged in VERIFICATION.md.

## 7. Non-blocking observations (for the controller, not this cell)

1. **Unit-level posture divergence (reconciliation item per review law):** the unit's
   pascard artifact accepts any spend (documented fail-open, LIMITATIONS.md pascard §20-23)
   while adabasic/karda/cardalog reject all — the unit tells two policy stories; the
   controller reconciles per unit (ABA-23 near-miss pattern). Not a defect of this cell.
2. The datum local `BountyState` is bound and never consumed — inherent to the disclosed
   policy gap; CU-017-accepted shape.

## 8. Checks run

1. `shasum -a 256` on artifact, pinned source, locked fixture (§0) — all match.
2. Full reads: MathBounty.hs (205 lines), artifact .abas (82 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md,
   test/family/locked_fc01/family_vesting_claim.abas, precedent artifacts CU-017/CU-081
   .abas (full), CU-105 header, CU-111/CU-124/CU-128 grep excerpts.
3. `_build/install/default/bin/adabasic parse <artifact>` from the repo root — exit 1,
   ABAS-E2101 at 62:1 (§6).
4. Same route on the locked fixture — exit 1, same E2101 at 2:1 (§6).
5. `grep -rn "REQUIRE.*[*+/-]" …/*/*.abas` — no arithmetic in any corpus artifact's
   policy code (§4).
6. `grep -rn "DatumV1" src/ test/` — no schema resolution at this base; stand-in
   disclosure accurate (§2).
7. Precedent-citation verification greps for CU-128, CU-111, CU-124, CU-081 (§4).

## 9. What I did NOT check

- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — not read, per the hard law; in particular I did not
  verify whether CC-0133 was among the 2026-09-30 user license-ruling promotions, and did
  not confirm the lane id against coverage.jsonl. The license value matches the ask's
  corpus row record and the promotion disclosure is present, which is what the rubric
  asks me to judge.
- Semantic equivalence or compilation of the artifact (no corpus-code execution; no
  dune build/make permitted). The artifact's own records make no equivalence claim.
- The sibling .cabol/.pascard/.karda/.clog artifacts beyond the greps needed for unit-level
  context (§7) — they are separate cells with their own reviews.
- The Phase 8 authority HTML and phase8-action-ledger.json directly; I relied on the style
  guide's verbatim quotations of LD-A3/LD-A4/FAM-1/FAM-2, which the drift gate
  (check_locked_fc01_sources.py, run 2026-09-22 per the style guide) ties to the fixture.

## 10. Verdict

Zero findings in all six rubric classes. **ACCEPT**, recorded as **accepted-pending-route**
(a6_confirmed true; the pre-lock route rejects the sanctioned locked-surface
`TARGET PlutusV3` spelling, failure reproduced and logged).

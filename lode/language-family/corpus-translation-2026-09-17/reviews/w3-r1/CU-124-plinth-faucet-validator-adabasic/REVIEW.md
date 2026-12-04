# REVIEW — CU-124-plinth-faucet-validator × adabasic (W3 round 1)

**VERDICT: ACCEPT** (accepted-pending-route; a6_confirmed = true)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (CLAUDE.md, packet §2). Date 2026-09-27.
  Campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.abas`
  (sha256 `26efa38c41ed8cc67c2d988cb52dfd52f0465590426e8a6383e6f0f35a2c8bba`, verified).
- **Source of record:** `lley154/cardano-plinth-examples` @ `3ee4607dc51bd63524238d81b42c38cb1d513dbe`,
  `src/FaucetValidator.hs` (sha256 `1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229`,
  verified; read in full, 198 lines).
- **Findings: none in any of the six rubric classes.** The artifact may be
  recorded `accepted-pending-route` (locked-surface forms, route rejects at the
  base pin — reproduced below, A5/A6).

## 1. Fidelity (blocking) — no finding

The source's entire policy is the five-conjunct conjunction at
`FaucetValidator.hs:171-175`. Each leg was audited against the source read:

| Source leg | Source lines | Artifact/LIMITATIONS record |
|---|---|---|
| (1) `inputHasAccessToken` = access symbol ∈ `symbols (valueSpent info)` | :122-126 | artifact `.abas:24-27`, `:38-40`; LIMITATIONS adabasic §43 (no value access, ABA-13/ABA-08) |
| (2) `outputHasAccessToken` = `valueOf (valuePaidTo info (senderPkh red)) accessSym (accessTokenName red) >= 1` | :128-132 | artifact `.abas:27-29`; LIMITATIONS §44 |
| (3) `outputHasFaucetToken` = same payment, faucet sym/datum token name, `>= withdrawalAmount` | :134-135 | artifact `.abas:29-31`; LIMITATIONS §45 |
| (4) `faucetContractGetsRemainingTokens` = own-input faucet balance − withdrawal == continuing-output balance, with `findOwnInput` (`traceError "faucet input missing"` :139) and exactly-one continuing output (`traceError "expected exactly one faucet output"` :146) | :137-157 | artifact `.abas:31-34` (both traceError strings quoted); LIMITATIONS §46-47 |
| (5) `checkDatum` = continuing output's inline datum decodes and equals the spend datum (field-wise Eq :99-101, "Cannot change datum") | :159-169 | artifact `.abas:34-36`; LIMITATIONS §48 |

Both traceError strings are preserved verbatim in the artifact's comments
(`CU-124…abas:31-32`), and "Cannot change datum" at `:36`. The expressible
subset is correctly identified and kept: the source's untyped wrapper requires
a spend datum and `traceError "No datum found"` otherwise (:182-186) — the
artifact's `DIM FaucetState AS FaucetDatum = Ctx.Datum` (`.abas:83`, comment
`:80-83`) is that decode gate, rejecting on missing/malformed datum per
ABA-07; the redeemer's single-constructor shape is kept as the `SELECT CASE`
skeleton with `CASE ELSE` covering the `unsafeFromBuiltinData` decode failure
(:188-190, artifact `:70-72`). No expressible leg was dropped: I verified the
source contains **no** signer or time condition (senderPkh is only a
`valuePaidTo` payee, :129; the source never checks signatures), so the absence
of any `REQUIRE` on `Ctx.Signers`/`Ctx.ValidityStart` is faithful, and no
signer check was fabricated (FAM-2/ABA-15). Posture is ABA-22 rung (b)
fail-closed, matching the source's semantics (accepting would authorize an
unverified distribution). The net acceptance relation claim — "artifact
accepts nothing … strictly stronger on every (datum, redeemer, transaction)
triple" (`.abas:50-53`, LIMITations §42) — is true: both CASE arms REJECT
(`.abas:96,100`), the DIM rejects malformed data, so the artifact's acceptance
set is empty ⊂ the source's. Purpose spending preserved (A9). Parameter
relocation disposition (both lifted CurrencySymbols consumed only by
inexpressible legs, relocate nowhere, no literal spelling exists — ABA-16/
FAM-2) conforms to ABA-24(3)'s escape clause and the accepted CU-207 precedent
(CU-207 LIMITATIONS: "not relocated to the datum per ABA-24(3) — relocation
would change the trust model and no check becomes expressible").

## 2. Surface legality (blocking) — no finding

Every form in the artifact is fixture- or authority-sanctioned:
`CONTRACT`/`TARGET PlutusV3`/`USES <Module>V1` (fixture
`test/family/locked_fc01/family_vesting_claim.abas:1-3`, sha256 re-verified
`964b9604…`, matches style guide §evidence tier 1), `VALIDATOR <Name>` +
`SPENDING CONTEXT Ctx` + 4-space body + `END VALIDATOR` (fixture :5-6,14;
ABA-04), `DIM … AS … = Ctx.Datum` (fixture :7; ABA-07), `SELECT CASE
REDEEMER`/`CASE <label>`/`CASE ELSE`/`END SELECT` and `REJECT "…"` (LD-A4
supplemental form, style guide ABA-06/ABA-12; I grepped the Phase 8 authority
`PHASE8-DESIGN-ACTIONS.html` — `SELECT CASE REDEEMER` and the literal
`unsupported redeemer` are both present). `CASE FaucetRedeemer` names the
source's single record constructor (Haskell type and constructor share the
name, :105-108) — constructor-label matching under the LD-A4 shape, the same
convention as accepted CU-207 (`CASE Withdraw`), CU-123 (`CASE NewBid`/
`CASE Payout`), CU-017. No `WITH`, no `MATCH`, no builtins, no `FOR EACH`,
no `CONST`, no `TYPE`, no foreign syntax (ABA-19 one-surface discipline).
The W3 minting-shell caveat is N/A: the artifact contains no pragma and no
FC04 minting forms. The `USES FaucetDatumV1` campaign datum-module stand-in
follows the fixture's own `USES VestingDatumV1` pattern and the accepted
CU-207/CU-123 convention (no schema registry exists at the base pin — recorded
as a stand-in in the artifact `:60-68` and LIMITATIONS §52).

## 3. Idiomaticity (quality) — no finding

Reads like the canonical family: `CONTRACT FamilyPlinthFaucet` follows
`Family<Unit><Phrase>` (ABA-17; cf. accepted CU-123 `FamilyPlinthAuction`);
`VALIDATOR Faucet` matches accepted CU-207's identical role name; typed local
`FaucetState` matches the CU-207/CU-017 `<X>State` convention; header comment
block, four-space indents, uppercase keywords, one statement per line, REJECT
with quoted message, rationale comment in each arm (ABA-06/ABA-10/ABA-18;
CU-017's accepted "policy each arm owes is stated in its comments" idiom).
The REJECT wording "… cannot be verified on this surface" matches accepted
CU-123 ("new bid cannot be verified on this surface"). Header token list and
order match the campaign-wide accepted convention (CU-017/CU-123/CU-207),
which the CU-207 review round already ruled supersedes ABA-02's CamelCase key
spelling. No deviation from an accepted precedent without justification.

## 4. Honesty (blocking) — no finding

Every testable claim audited: artifact sha256 (`26efa38c…`) and source sha256
(`1155e33a…`) both re-verified and matching header/SOURCE.md; license
Apache-2.0 verified against the pinned repo's `LICENSE.md` (Apache License
Version 2.0 header read); the parse diagnostic in VERIFICATION.md:28
reproduced byte-for-byte by my own run (below); every source line citation in
the artifact's header comments (:82-89, :92-95, :105-108, :117-175, :122-126,
:128-132, :134-135, :137-146, :154-157, :159-169, :99-101, :171-175, :178-190,
:194-197) checked against the source read — all accurate; the expressibility
claims (no value/payment predicates, no own-input/continuing-output access,
no iteration, no datum-of-output/equality, redeemer fields unreadable) each
match the ABA-08/ABA-13/ABA-20 sanction table and the locked surface the
fixture demonstrates; LIMITATIONS.md exists with substantive per-leg entries
and honestly flags its own two uncertainties (CASE-label sanction; the kept
DIM decode leg) for the reviewer — both of which I confirmed resolve in the
artifact's favor on precedent. The net-relation sentence is present and true.
No overstatement, no missing limitation, no fabricated verification data.

## 5. License/provenance (blocking) — no finding

Header (`.abas:1-12`) carries all required fields with correct values:
unit-id, corpus-row CC-0124, source-repo, full 40-hex pin, source-path,
source-sha256 (verified), license Apache-2.0 (verified), purpose spending,
base-commit matching the campaign pin, date 2026-09-27, lane
`w3-cu-0124-adabasic` (consistent w1/w2/w3 convention), `reviewer: queued` —
correct for a round-1 artifact per the ask and ABA-24(1). Apache-2.0 is
permissive; no GPL/AGPL hygiene issue (A8).

## 6. Parse evidence (blocking) — no finding

VERIFICATION.md:23-28 records the adabasic gate (command via
`_build/install/default/bin/adabasic`, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at `75:1`). I reproduced it:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.abas:75:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Line 75 col 1 is the artifact's `TARGET PlutusV3` — the locked-surface
spelling (fixture :2). I also ran the same route on the locked fixture
itself: exit 1, `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires
a dotted target name` — the route rejects the normative fixture at its own
TARGET line, so the artifact's rejection is the documented pre-lock-route
class (A6), not an artifact defect.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form used is sanctioned
(fixture `family_vesting_claim.abas:1-15`, LD-A4 supplemental SELECT-CASE/REJECT
form in the Phase 8 authority, accepted CU-017/CU-123/CU-207 precedents); and
(b) the parse failure is reproduced by me and logged in VERIFICATION.md.
Never-credit condition not triggered: the rejection stems solely from the
sanctioned `TARGET PlutusV3` spelling, as the fixture's own rejection shows.

## Checks run (all this session)

1. `shasum -a 256` artifact → `26efa38c41ed8cc67c2d988cb52dfd52f0465590426e8a6383e6f0f35a2c8bba` (matches ask).
2. `shasum -a 256` corpus source → `1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229` (matches ask, header, SOURCE.md).
3. Read `FaucetValidator.hs` in full (198 lines) — leg-by-leg fidelity audit above.
4. Read the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style guide tier 1); read it in full.
6. `_build/install/default/bin/adabasic parse <artifact>` from `/Users/angerman/Projects/zw3rk/cabol` → exit 1, `[ABAS-E2101]` at 75:1 (above).
7. Same route on the locked fixture → exit 1, `[ABAS-E2101]` at 2:1.
8. Corpus repo license: `LICENSE.md` present, Apache License Version 2.0; `cardano-plinth-examples.cabal:4` `license:` field present.
9. `grep` Phase 8 authority HTML → `SELECT CASE REDEEMER` and `unsupported redeemer` present (LD-A4 sanction confirmed).
10. Read precedents in full: CU-017 `.abas`, CU-123 `.abas`, CU-207 `.abas`; CU-207/CU-123 LIMITATIONS adabasic sections — convention-conformance audit (header tokens, CASE ladder, datum stand-in, reject-all posture + net-relation sentence).
11. Line-citation audit of every `:NN-NN` source reference in the artifact's header comments against the source read.

## Not checked (stated honestly)

- No dune/make invocation (forbidden by the ask); the parse gate ran the
  prebuilt `_build/install/default/bin/adabasic` directly, per the ask's
  exact command. Binary freshness not re-established beyond that.
- The controller's wave-level "120/120 provenance_ok" claim (SOURCE.md:15) is
  not per-artifact testable here; only this cell's provenance was verified.
- Sibling-language cells (cabol/pascard/karda/cardalog) were not scored; their
  LIMITATIONS entries were read only as cross-unit context. Per-unit policy
  reconciliation across languages is the controller's (PAS-20).
- Campaign ledgers (catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) were never opened; the corpus-row facts were
  taken from the ask and verified against the pinned repo itself.
- `FaucetDatumV1` cannot be resolved against a real schema registry (none
  exists at the base pin); its stand-in status is credited on the fixture
  pattern plus the accepted CU-207/CU-123 precedent, as the artifact itself
  discloses (`.abas:60-68`).
- The reviewer-field convention was not cross-checked against review-log.jsonl
  (never touched); `queued` is judged correct from the ask's rule alone.

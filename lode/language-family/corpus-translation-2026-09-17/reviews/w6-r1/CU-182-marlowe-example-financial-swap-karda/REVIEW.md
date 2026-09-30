# REVIEW — CU-182-marlowe-example-financial-swap x karda (W6 round 1)

- **VERDICT: ACCEPT** (recordable as accepted-pending-route: a6_confirmed = true and the
  base-commit route rejects the locked surface — reproduced below, matching
  VERIFICATION.md). Zero blocking findings, zero class-3 findings; two non-blocking
  observations recorded for the controller/integration gate (O-1, O-2).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md), 2026-09-30.
  W6 review round 1 (campaign plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.karda`
  (217 lines; 9 non-comment code lines; sha256
  `d02a98c536f83cb1f37126cbc66a95cf0714c04d94f982d635bf50432b7d2602` — my own
  `shasum -a 256`, matches the ask's pin).
- **Source of record:** marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  `marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml` (187 lines, read in
  full; sha256 `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b` —
  my own `shasum -a 256`, matches the row pin). Note: the ask's local path spelled the
  commit dir in full (`99f432d8ef9dbd1b52b7fa089254de15913b490f`); the corpus copy on
  disk uses the 12-char dir `99f432d8ef9d` — same file, hash-verified.
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes). Bias control observed: the translator's self-report was never requested or
  reconstructed; SOURCE.md/LIMITATIONS.md (controller-assembled) claims were audited
  against reality and credited as proof of nothing — every credited fact below was
  re-established by my own reads/runs.

## Six-class scoring

### 1. Fidelity (blocking) — PASS

I read the pinned yaml in full. The W6 subject selection — the one on-chain subject is
the Marlowe financial-swap contract AST embedded in `Initialize` (yaml:35-89), the driver
choreography (wallets/mint/AutoRun/Prepare/CheckBalance/Withdraw) is off-chain and
dropped-with-disclosure — is the KRD-18/W6-conformant choice, disclosed in the artifact
header (`.karda:14-33, 173-185`) and LIMITATIONS.md karda (LIMITATIONS.md:53). The ask's
W6 caveat (judge against the pinned Marlowe V1 semantics the artifact cites, not against
a direct Plutus-port expectation) applies and is satisfied.

Every policy-bearing literal/branch of the subject is traceable in the artifact, with
yaml line refs I re-checked against my full read:

| Source fact (my read of the yaml) | Artifact record |
|---|---|
| testName "Swap of ADA for ADA" (yaml:1) | `.karda:14-15` |
| Ada provider funded 50 ADA (yaml:7-11), Other provider 40 ADA (yaml:15-19) | `.karda:17-19` (driver, off-chain) |
| Role-token mint, issuer Ada provider, 1 token each (yaml:21-27) | `.karda:18-20, 176-178` |
| Ada provider deposit: 30000000 = multiply 1000000 times 30 (yaml:40-42), ada token as empty cs/tn (yaml:43-45) | `.karda:25-28, 72-73, 194-195` |
| Deposit into depositor's own role account (yaml:46-47, 59-60) | `.karda:34-36, 195-197` |
| Other provider deposit: 25000000 = multiply 1000000 times 25 (yaml:53-55), ada token (yaml:56-58) | `.karda:29-30, 75-76, 196-197` |
| Settlement pay 30 ADA from Ada provider account to Party (Role "Other provider") (yaml:62-72) | `.karda:30-32, 78-79, 198-199` |
| Settlement pay 25 ADA from Other provider account to Party (Role "Ada provider") (yaml:74-84) | `.karda:32-33, 79-81, 199-200` |
| Close after settlement (yaml:85) | `.karda:33, 81, 200` |
| Inner when timeout 1961123625000 → close (yaml:86-87); outer 1929587625000 → close (yaml:88-89) | `.karda:73-74, 77, 82-83, 195-197, 201` |
| All parties role tokens, none a payment key (yaml:38-39, 51-52, 70-72, 82-84) | `.karda:36-38, 127-135` |
| Off-chain steps yaml:91-185 (AutoRun/Prepare/CheckBalance/Withdraw incl. :165, :177) | `.karda:21, 66, 173-185` |

The unenforceability argument is sound and its semantics citations all verify against
the pinned repo (my own `sed -n` reads at `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`
and `…/Core/V1/Semantics/Types.hs`, `…/Language/Marlowe/Analysis/Safety/Transaction.hs`,
`…/Language/Marlowe/Scripts.hs`):

- Fence contradiction: `endTime < timeout` keeps the case choosable (Semantics.hs:623),
  `timeout <= startTime` reduces to the continuation (Semantics.hs:627), a straddling
  interval is `AmbiguousTimeIntervalReductionError` (Semantics.hs:629-630) — exactly as
  narrated at `.karda:103-114`; the upper bound has no documented checked view (only
  `tx[`validity;`from]` is documented — KRD-06/KRD-09), so a redeemer-blind single body
  cannot soundly enforce both arm kinds (the accepted CU-135/CU-145 pattern).
- Deposit exact-match on account/party/token/amount (Semantics.hs:683-694), first-match
  (applyCases, Semantics.hs:720-733), only-When-accepts-inputs (Semantics.hs:736-738) —
  all verified; recorded at `.karda:47-57, 121-126`.
- No-signer leg: `findSignatory` matches only Address-party inputs plus the creator
  (Analysis/Safety/Transaction.hs:208-216, verified), and the yaml uses only
  `role_token` parties (Types.hs:122-127 `Party = Address | Role TokenName`, verified) —
  so "no signer leg exists to state" (`.karda:127-135`) is true.
- Role presence: inputsRequiredRoles (Transaction.hs:241-247, verified) and the deployed
  presence rule in compiled form only (Scripts.hs:9-10 `readPlutusScript
  "scripts/marlowe-semantics.plutus"`, verified) — "unsanctioned traversal" is accurate.
- Role payouts (Transaction.hs:145-156, verified), Close refunds (refundOne
  Semantics.hs:527-539 applied at :594-598, verified), pay machinery (giveMoney :576-581,
  Pay reduce :599-616, verified), reduction/apply pipeline (:657-674, :758-793,
  verified), redeemer = input list (Transaction.hs:144, verified), input ToData tags
  (Types.hs:337-340, :1118, verified).
- Datum mirror: MarloweData record `marloweParams/marloweState/marloweContract` in source
  order (Semantics.hs:420-427, verified), ToData tag 0 (Semantics.hs:1039 `makeIsDataIndexed
  ''MarloweData [('MarloweData, 0)]`, verified), State fields (Types.hs:310-316), Contract
  AST arms (Types.hs:298-305), MarloweParams rolesCurrency (Semantics.hs:429-430) — all
  verified; the mirror description `.karda:142-160` is faithful.
- Net acceptance relation stated at `.karda:138-140` ("strictly stronger — this artifact
  rejects every transaction; it accepts nothing the source accepts and nothing it
  rejects") — the correct direction for reject-all, and the CU-145 wording convention
  (CU-145 `.karda:138-139`, same shape).
- Purpose preserved: `purpose: spending` (`.karda:8`) matches the one on-chain subject
  (the Marlowe semantic spending validator); the mint purpose is recorded as dropped
  (KRD-15(2)) rather than swapped in.

### 2. Surface legality (blocking) — PASS

All 9 non-comment code lines (`.karda:187, 193, 206, 207, 211-214, 217`) are exactly the
locked fixture's forms (`grep -vE '^\s*/|^\s*$'` over the artifact):

1. ``imports:`PlutusV3`MarloweDataV1;`` — fixture `test/family/locked_fc01/family_vesting_claim.karda:2`
   shape (fixture sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
   verified this session against the style-guide pin).
2. `financialSwapLogic:{[tx;datum] … 0b };` — fixture:3-7 lambda shape; lowerCamelCase
   (KRD-11).
3. `compiledValidator:PlutusV3.spendingValidator[MarloweDataV1.MarloweData; financialSwapLogic];`
   — fixture:10-13.
4. `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` — fixture:16 (KRD-05).

The comment-only `0b` body is the KRD-17(b) reject-all posture, sanctioned by the Phase 8
authority (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`,
matches the style-guide pin; my Python tag-strip extraction: "Thus 0b rejects and 1b
becomes the required V3 Unit success"; frozen extension list "module, top-level imports:,
namespace resolution, constrType, cast, spendingValidator, and exportValidator contracts")
and by the accepted CU-145 precedent (identical reject-all skeleton,
`CU-145-…-multisig-state-mach.karda:189-218`, sha256 `208a2973fb05d077a1108792ee1ffb5707cd967c3fb2352d743d8053a6ee3d84`).

Hygiene greps run this session, all zero hits: `%` comments, tab characters, non-ASCII
bytes, `plutus:` preamble, `on Tag`, `ctx`, dot paths (`tx.`/`datum.`), ``cast` `` /
`unwrapJust` / `constrTag` inside artifact code, `SIGNER-COUNT` / `select ` / `lookup[` /
`0v` / `Payout[` / `join` / `align` / `covers`, `require_always`. No invented syntax, no
pseudo-import beyond the O-1 convention below, no embedded UPLC, no cross-language
leakage. No A7 violation.

Route behavior is not the legality test (ask / plan §2.2): the artifact uses only
locked-surface forms and is rejected by the pre-lock route — evidence, not a defect (A6,
reproduced in class 6 below).

### 3. Idiomaticity (quality) — PASS

- Reads exactly like the accepted CU-145 convention (and the same-wave CU-172 karda
  twin): slash-comment narration banner with KRD rule ids cited where used
  (KRD-12, KRD-15(2)/(4)/(5)/(6), KRD-16, KRD-17(b), KRD-19(1)/(3)), fixture-shaped
  code skeleton, net-relation sentence, explicit posture statement.
- Column discipline: only 2 lines exceed col 72 (`.karda:5` source-path 78, `.karda:6`
  source-sha256 81) — pinned header values that cannot wrap; identical class and count
  to accepted CU-145 (its lines 5/6 = 76/81).
- LIMITATIONS.md karda carries the KRD-17-mandatory net-acceptance-relation sentence
  (LIMITATIONS.md:52) and the driver-ops off-chain record (LIMITATIONS.md:53) — the two
  omissions that drove the CU-169/CU-171 REVISE verdicts this round are both cured here.
- Lane id `wave-cu-182-karda` matches KRD-19(2) unit-based format; reviewer field
  `queued` with the never-self-accept note matches KRD-19(1) and is correct for a
  round-1 artifact.

### 4. Honesty (blocking) — PASS

Every SOURCE.md/LIMITATIONS.md karda claim I could test, tested true:

- Source sha256 claim (SOURCE.md:38) — reproduced myself (`shasum -a 256` →
  `01153ef6…2095b`).
- Twin-row claim (LIMITATIONS.md:58: "the sibling CU-172 unit's karda artifact pins the
  identical source path+sha256") — verified: `CU-172-…-atomic-swap.karda:3-6` pins the
  same repo/commit/path/sha256. See O-2.
- Base-commit "carried from the W6 wave convention … not independently verified" — the
  lane honestly disclosed non-verification; I verified the commit exists
  (`git log --oneline -1 2c2700dcc…` → "review(stage0): accept finite R4 exit
  correction").
- "Syntax route not run per the ask's no-parser/no-compiler prohibition" — honest; the
  controller-run VERIFICATION.md gate exists and I reproduced it exactly (class 6).
- "All yaml/Haskell line citations … re-verified" — I spot-verified every yaml line ref
  in the header against my full source read (all correct, including the 43-45/56-58/
  65-67/77-79 token-spelling quad and both timeout positions) and every load-bearing
  Haskell cite by direct `sed -n` reads (all correct; see class 1).
- No overstated fidelity: the artifact claims nothing beyond "the body admits nothing"
  (`.karda:189-192`); every unenforceable leg is enumerated with rule ids
  (`.karda:102-136`); LIMITATIONS.md karda (LIMITATIONS.md:45-58) matches the artifact
  one-to-one, including the datum-field-type and validator-parameter gaps
  (KRD-12/KRD-19(3): nothing relocated, no unresolved symbol, no fabricated literal —
  verified: no identity literal appears anywhere in the artifact).

### 5. License/provenance (blocking) — PASS

Header block `.karda:1-12` carries every A1 field: unit-id, corpus-row CC-0182,
source-repo, full source-commit, source-path, source-sha256, license Apache-2.0 (matches
the corpus row and `waves/W6-selection.md` row 182), purpose spending, base-commit,
date 2026-09-30, lane `wave-cu-182-karda`, reviewer `queued`. Reviewer field is `queued`
(plain) — correct for a first-round artifact per the ask ("queued-plus-reviewer-id only
on artifacts already through an earlier review round"). Apache-2.0 requires no recorded
user decision (A8: no GPL/AGPL source involved).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (karda section, lines 30-35) records the mechanical gate: command
`dune exec karda -- check <artifact>` (executed via `_build/install/default/bin/karda`,
snapshot copy), exit 1, mechanical state `parse-rejected-route-prelock`, first
diagnostic line `karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by me this session, from `/Users/angerman/Projects/zw3rk/cabol`, exactly as
the ask instructed:

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

Exit code, mechanical state and diagnostic all match VERIFICATION.md verbatim. Control:
the locked fixture fails identically under the same binary
(`karda check test/family/locked_fc01/family_vesting_claim.karda` → same diagnostic,
exit 1), and the binary contains zero occurrences of `spendingValidator`/`exportValidator`/
`constrType`/`PlutusV3` strings (`strings … | grep -c` → 0) — the route is pre-lock and
rejects at the `/` comment character of line 1 before any module resolution. This is the
A6 situation, correctly logged.

**A6 determination: a6_confirmed = true** — (a) every locked-surface form the artifact
uses is sanctioned (locked fixture forms verbatim; `0b` reject-all per Phase 8 authority
+ KRD-17(b) + accepted CU-145 precedent; datum-module convention per KRD-14 and the
fixture's own `VestingDatumV1` shape), and (b) the parse failure is reproduced (above)
and logged in VERIFICATION.md.

## Non-blocking observations (for the controller / integration gate)

- **O-1 — MarloweDataV1 module membership (integration-gate item, not a finding).**
  ``imports:`PlutusV3`MarloweDataV1;`` names a module that is not a file in this repo
  (`grep -rln MarloweDataV1` outside W6 artifacts/companions/sibling reviews: no hits in
  src/ or _build) and is not in the Phase 8 authority's frozen import list ("PlutusV3,
  VestingDatumV1, cardano_plutus_v3, and vesting_datum_v1"). Identical disposition to
  accepted CU-145's `MSStateV1` and to the fixture's own `VestingDatumV1` (also not a
  repo file); the route can resolve neither (fails at line 1, no module mechanism in the
  binary). The header describes the mirror's tag/field shape accurately (verified against
  Semantics.hs:420-427/:1039) and the policy reads no datum field, so nothing
  policy-bearing rests on resolution. Membership must be confirmed when the locked route
  lands, at the wave integration gate — same disposition as the CU-169/170/171/174/175/176
  sibling reviews.
- **O-2 — twin-row disclosure lives in LIMITATIONS.md, not the artifact header.** CC-0172
  (CU-172, atomic swap) and CC-0182 pin the identical source file (verified against the
  CU-172 artifact header). The karda artifact cites CU-172 only as "same-family
  precedent" (`.karda:95, 185`) without stating that it translates this very file; the
  twin fact is disclosed accurately in LIMITATIONS.md:58 ("reconciliation is
  controller-level"). Earlier-wave accepted precedent CU-014 karda carried an in-header
  twin note ("deliberate twin of the Aiken CU-013 row", CU-014 `.karda:15`), and this
  unit's cabol/cardalog/pascard siblings disclose in-header per their LIMITATIONS notes.
  Not scored: no rubric class is violated (the limitation is recorded; A1 is complete),
  the same-round twin CU-172 karda was ACCEPTed with the same header shape, and CU-014's
  twinning was a catalogue-declared deliberate pair whereas this one is flagged as a
  discovered reconciliation item. Recommendation: at the next touch of the artifact (or
  in the controller's reconciliation ledger entry), add one slash-comment line naming
  CC-0172/CU-172 as translating the identical pinned file.
- **O-3 — citation shorthand.** The header cites `Safety/Transaction.hs` for the file at
  `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs` (the `Analysis/` segment
  is dropped; Semantics.hs and Types.hs shorthands resolve uniquely). Line numbers all
  verify; no misstatement of content. Cosmetic only.

## Checks run (all this session, from the repo root)

1. `shasum -a 256` on the artifact (`d02a98c5…602`), the pinned yaml (`01153ef6…95b`),
   the locked fixture (`ad279f33…153`), the Phase 8 authority HTML (`454ed2ab…f4`),
   CU-145 karda (`208a2973…d84`), CU-172 karda (`3ba58834…3e6`) — all match their pins.
2. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1,
   column 1-line 1, column 1: unexpected character`; same command on the locked fixture
   → identical result (A6 control).
3. Full read of the 187-line yaml source; every yaml line ref in the artifact header
   checked against it.
4. `sed -n` reads at all cited ranges in the pinned repo: Semantics.hs (420-431, 527-539,
   576-581, 594-598, 599-616, 620-632, 657-660, 683-694, 720-740, 758-760, 791-793,
   1036-1042), Semantics/Types.hs (122-127, 168-172, 298-305, 310-316, 337-340,
   1116-1120), Analysis/Safety/Transaction.hs (144-156, 208-216, 241-247),
   Scripts.hs (9-13).
5. Surface census: `grep -vE '^\s*/|^\s*$'` (9 code lines, all fixture forms) plus the
   hygiene grep battery (all zero), column audit (`awk 'length>72'` → 2 pinned-key
   lines), tab/non-ASCII audits (0).
6. `strings _build/install/default/bin/karda | grep -c 'spendingValidator|…'` → 0 (route
   has no locked-surface implementation; pre-lock rejection confirmed as the A6 cause).
7. `git log --oneline -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (read-only) — commit
   exists.
8. Precedent reads: CU-145 karda (reject-all skeleton), CU-172 karda header (twin pins),
   CU-014 karda header (in-header twin-note convention), sibling w6-r1 karda reviews
   (CU-169/171 REVISE drivers cured here; CU-172/174/175/176 ACCEPT shapes).

## What I did NOT check

- Did not run `dune build` / `make` (forbidden by the ask); used the prebuilt
  `_build/install/default/bin/karda` exactly as the ask instructed.
- Did not review the unit's other four language artifacts (one artifact per ask).
- Did not read Semantics.hs/Types.hs/Transaction.hs in full — only the cited ranges.
- Did not verify accepted status of CU-135/138/142/145/169-176 from campaign ledgers:
  `units.jsonl`, `coverage.jsonl`, `review-log.jsonl` are not present anywhere in the
  repo tree (`find` returned nothing), so "accepted" for CU-145 rests on the ask's
  statement that pilot + W1-W5 artifacts are accepted precedent plus the sibling w6-r1
  REVIEW.md documents — never on a ledger I could read. No ledger was touched.
- Did not test route-level module resolution of `MarloweDataV1` (impossible by design:
  the pre-lock route rejects at line 1 before any module resolution; recorded as O-1).
- Did not open the FC00-FC07 karda example files (pre-lock layer; the style guide's
  quotations sufficed — the artifact's target layer is the locked fixture).
- Did not verify the controller's "5/5 provenance_ok" process claim (SOURCE.md:15) —
  process data, not in the repo; the underlying fact (each lane's hash re-verification)
  was independently re-established by my own `shasum`.

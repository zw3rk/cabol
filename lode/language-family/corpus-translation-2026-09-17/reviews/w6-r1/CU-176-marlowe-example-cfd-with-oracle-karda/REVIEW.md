# REVIEW — CU-176-marlowe-example-cfd-with-oracle × karda (W6 round 1)

- **Verdict: ACCEPT** (recordable as accepted-pending-route: a6_confirmed = true and the
  base-commit route rejects the locked surface, reproduced and logged below). Zero
  blocking findings in all six rubric classes; three non-blocking observations recorded
  at the end (none rises to a REVISE trigger under REVIEW-RUBRIC.md §2).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.karda`
  — sha256 verified this session: `ce5fa475e5123dbb5ed1c9f04c69136a9a603fa14d65170e020641a96123f0bf`
  (matches the ask).

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact → `ce5fa475e5123dbb5ed1c9f04c69136a9a603fa14d65170e020641a96123f0bf` (matches ask).
2. `shasum -a 256` on the corpus source of record
   `…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/contract-for-differences-with-oracle.yaml`
   → `b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956` (matches the
   row's expected sha; note the on-disk repo directory is `99f432d8ef9d`, the first 10
   chars of the pin — the full-commit directory name in the ask does not exist).
3. Read the corpus source in full (344 lines) — yaml arm map, all six timeouts, both
   choice bounds, the settlement tree, and the whole driver/scenario block.
4. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.karda`
   → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
   **exit 1**. Reproduces VERIFICATION.md's karda line exactly.
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → identical diagnostic, exit 1 — the artifact's rejection is the same pre-lock
   route rejection the locked fixture itself takes (baseline evidence, not a defect).
6. Verified every pinned-Marlowe citation in the artifact header against the corpus
   copy (read-only): `Semantics.hs` 420-424 (MarloweData record + fields
   marloweParams/marloweState/marloweContract), 430 (MarloweParams rolesCurrency),
   1039 (`makeIsDataIndexed ''MarloweData [('MarloweData, 0)]` — ToData tag 0), 623
   (`if endTime < timeout`), 627-628 (`if timeout <= startTime` → Reduced), 630
   (`AmbiguousTimeIntervalReductionError`), 631-647 (Let arm), 527-539 (`refundOne`),
   594-598 (Close → refundOne loop), 599-616 (Pay/account-update/partial-pay arm),
   617-619 (If arm), 657-674 (`reduceContractUntilQuiescent`), 684-694 (IDeposit
   applyAction — exact account/party/token/amount equality), 695-705 (IChoice —
   ChoiceId equality + `inBounds`), 720-733 (`applyCases`, first match wins),
   736-738 (`applyInput` — only `When` accepts inputs, `ApplyNoMatchError`
   otherwise); `Types.hs` 122-125 (Party = Address | Role TokenName), 162 (ChoiceId),
   170 (Token CurrencySymbol TokenName), 202-204 (MulValue/DivValue/ChoiceValue),
   207-208 (UseValue/Cond), 225-226 (ValueGT/ValueLT), 237 (Bound), 298-304
   (Contract AST), 311-316 (State), 337-341 (IDeposit/IChoice/INotify), 494-495
   (`inBounds`), 1118 (InputContent ToData tags 0/1/2);
   `Analysis/Safety/Transaction.hs` 147-153 + 155-156 (role payouts to
   payoutAddress), 167-171 (roles collected from inputs, mint must carry them),
   241-247 (`inputsRequiredRoles`). All present and correctly characterized except
   the one off-by-one noted in observation 2.
7. Verified every yaml line-cite in the header against the full source read (lets
   41-48, deposits 51-72, choices 78-98, derivation 100-116, settle 118-183, timeouts
   75/88/184/186/188/190, ada-token spellings at 57-58/68-69/142-143/175-176/227-228/253-254,
   mint 25-32, driver 193-343, balances 203-343) — all correct.
8. Recomputed the scenario arithmetic: 100000000 × 1200000 × 700000 / 1000000000000
   = 84000000 (84 ADA) < 100000000 → decrease 16000000, min(16000000, 30000000) =
   16000000 paid counterparty→party; party redeems 20+16 = 36 ADA, counterparty 30−16
   = 14 ADA, oracle ends 16 — all match the yaml's own balance comments and the
   artifact's trace paragraph.
9. License: `…/99f432d8ef9d/LICENSE` is the Apache License, Version 2.0 — matches the
   row's Apache-2.0 and the artifact header/SOURCE.md.
10. Surface survey: `grep -vn '^\s*/'` on the artifact isolates exactly 8 code lines
    (221, 227, 244, 245, 249, 250, 251, 252, 255 — comment lines excluded); `LC_ALL=C
    grep -c '[^ -~]'` → 0 non-ASCII bytes; module-name convention cross-checked
    against all karda corpus artifacts (every unit declares its own `XxxV1` datum
    module via `imports:` — 59 artifacts use a constant `0b` body, incl. accepted
    W1–W5 ones CU-017/CU-135/CU-138/CU-145); code block byte-compared against sibling
    CU-171 and accepted prior-wave CU-135 shapes.

## Class 1 — Fidelity (blocking): PASS

The source is a marlowe-cli role-based test scenario whose single on-chain subject is
the CFD contract AST inlined in `Initialize` (yaml:41-191) applied by the generic
Marlowe V1 validator — exactly the subject the artifact declares (header lines 21-25,
217-219; KRD-18 disclosure, consistent with the unit's other languages per SOURCE.md).

Every policy-bearing element of the source is traced with correct line cites and
correct values: the three lets (100000000 / 20000000 / 30000000, yaml:41-48), the two
exact-equality margin deposits into own role accounts (yaml:51-72;
Semantics.hs:684-694 equality reading verified), the two bounded oracle choices
("ADA/USD"/"USD/ADA", owner OracleRoleToken, 0..100000000000, yaml:78-98), the
derived value `"ADA asset"×"ADA/USD"×"USD/ADA"/1000000000000` (yaml:100-116), the
three-way settle (decrease pays min(d, 30000000) counterparty→party; increase pays
min(i, 20000000) party→counterparty; equal closes; yaml:118-183), all six timeouts
(1645590825000, 1645590885000, 2087267625000, 2024195625000, 1961123625000,
1929587625000) with their close continuations, the role-token party model
(Types.hs:122-125 — no signature leg exists, verified), and the scenario trace
(arithmetic recomputed, check 8).

The expressible-subset judgment is sound, not silent simplification: no signer leg
exists to spell (parties are role tokens); the input arms need upper-bound choosability
fences (`endTime < timeout`, Semantics.hs:623) while the timeout continuations need
inclusive lower fences (Semantics.hs:627-628), and only the effective lower bound
`tx[`validity;`from]` is a documented checked view (KRD-06/KRD-15(6)); role-token
authorization reads tx value/mint (Safety/Transaction.hs:167-171) — unsanctioned
traversal; there is no redeemer carrier (KRD-15(4)) so one body serves all input arms,
and any admission would authorize state transitions whose outputs/relock the surface
cannot verify. KRD-17(b) fail-closed with the mandatory net-acceptance sentence
("strictly stronger — rejects every transaction") is the correct rung and is stated
both in the header (lines 169-173) and LIMITATIONS.md (karda bullet 1). No purpose
swap, no dual-purpose ambiguity.

## Class 2 — Surface legality (blocking): PASS

The entire code block is locked-fixture-shaped (`grep -vn '^\s*/'` output, check 10):

- `imports:`PlutusV3`MarloweDataV1;` — the fixture:2 form (KRD-03(1)/KRD-14); a
  per-unit datum-module name is the campaign-wide convention (CU-005…CU-225 all do
  this; no `XxxV1` module exists as a repo file anywhere, including the fixture's own
  `VestingDatumV1` — product-state references under A6).
- `contractForDifferenceWithOracleLogic:{[tx;datum] … 0b };` — fixture:3-7 lambda
  shape; `0b` is the authority's rejecting Boolean ("`0b` rejects"), the KRD-17
  reject-all posture, used by 59 corpus artifacts including accepted W1–W5 cells.
- `compiledValidator:PlutusV3.spendingValidator[ MarloweDataV1.MarloweData; … ];` —
  fixture:10-13 with qualified datum reference (KRD-03(3)/KRD-14).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` — fixture:16
  exact (KRD-03(4)/KRD-05).

No percent comments, no pre-lock preamble (`plutus: v3`, `ctx: ScriptContext`,
`on Tag:`), no dossier algebra, no Unicode, no invented syntax, no cross-language
leakage (0 non-ASCII bytes, check 10). Route behavior was not used as the legality
test per the ask; the pre-lock rejection is the A6 evidence, not a defect.

## Class 3 — Idiomaticity (quality): PASS (no findings)

The file reads as the locked layer the style guide mandates (KRD-01): comment →
`imports:` → named policy lambda → combinator → explicit export, identical anatomy to
the fixture and to sibling/accepted artifacts CU-171/CU-172/CU-135 (byte-compared,
check 10). Naming is lowerCamelCase per KRD-11 (`contractForDifferenceWithOracleLogic`,
`compiledValidator`); lane id `w6-cu-176-karda` matches the accepted wave-unit-language
convention (CU-135's `w2-cu-135-karda`); slash comments with q comment rules
respected. The long provenance/mapping header is the established corpus convention
(CU-172 ACCEPT carries the same anatomy).

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md, LIMITATIONS.md, VERIFICATION.md and the
artifact header (bias control: none credited as proof; all re-derived):

- Hash/provenance claims: verified (checks 1, 2, 9).
- The LIMITATIONS karda claim "I re-verified every citation … and used my own verified
  numbers" — independently confirmed: every span listed there (623/627-628/630,
  684-705, 527-539/594-598, Types 122-125/202-204/207-208/225-226/494-495/1118,
  Safety 147-156/167-171/241-247) checks out against the pinned copy (check 6).
- LIMITATIONS carries both items whose absence earned CU-169/CU-171 their REVISEs:
  the KRD-17 net-acceptance-relation sentence (line 45) and the off-chain-driver-ops
  bullet (line 51).
- "The policy reads no datum field" (header line 194): true — the body is the
  constant `0b`.
- "Net acceptance relation … strictly stronger — it rejects every transaction; it
  accepts nothing the source accepts and nothing it rejects" (lines 171-173): true of
  a constant-`0b` policy.
- Validator-parameter disposition (lines 196-206): accurate — the datum mirror carries
  `marloweParams` as a field exactly as the source's own MarloweData does
  (Semantics.hs:422, verified), so nothing is relocated, and the parameter
  application is recorded as a gap per KRD-19(3) with no fabricated literal and no
  unresolved symbol.
- Parse evidence: reproduced exactly (check 4).

No overstated fidelity claim, no missing limitation, no fabricated verification data.

## Class 5 — License / provenance (blocking): PASS

Artifact header (lines 1-12) carries: unit id, corpus row CC-0176, repo
`marlowe-lang/marlowe-cardano`, pin `99f432d8ef9dbd1b52b7fa089254de15913b490f`,
source path, source sha256 `b9d709dd…ce956` (verified), license Apache-2.0 (verified
against the pinned repo's LICENSE), base commit `2c2700dcc…`, date 2026-09-30, lane
`w6-cu-176-karda`, reviewer `queued (a senior review is pending; you never
self-accept)`. This is round 1, so `queued` is the correct reviewer value per the ask
(byte-identical to accepted prior-wave CU-135 and CU-172). SOURCE.md carries the same
provenance block.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda section) records command `dune exec karda -- check <artifact>`
(via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character` — exactly the state law the ask states. I
reproduced it myself (check 4) and confirmed the locked fixture rejects identically
(check 5).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses (8 code
lines) is sanctioned by the locked fixture / Phase 8 authority / style guide (class 2
above); (b) the parse failure is reproduced by me and already logged in
VERIFICATION.md. The artifact is recordable as accepted-pending-route.

## Non-blocking observations (no verdict impact; for the controller's record)

1. **SOURCE.md wording, line 38** — "following the accepted W6 sibling precedent
   (CU-169/170/171/172/174/175)": as of this round, the karda siblings CU-169 and
   CU-171 carry REVISE verdicts (one/two-bullet LIMITATIONS-only corrections; the
   other four are ACCEPT). "Accepted" is loose for 2 of 6. The artifact's own header
   says only "sibling"/"same-family precedent" (lines 131-132, 178), which is
   accurate. Controller-assembled companion imprecision, not a fidelity claim about
   this artifact.
2. **Two loose citation spans in the header comment** (non-policy-bearing): the
   MarloweData record is cited as "Semantics.hs:419-424" (line 66) while the doc
   comment sits at 420 and the declaration at 421-424 (the artifact's own later cite
   "Semantics.hs:421-424" at line 181 is exact); and "Pay/account-update/re-lock
   reduction arms (Semantics.hs:599-616, 617-619)" (lines 160-161) — 599-616 is the
   Pay arm, 617-619 is the If arm (the observation-consuming reduction, adjacent in
   sense but not "account-update/re-lock"). Both referenced spans exist and the
   claims they support (single-constructor datum shape; interpreter machinery is
   unsanctioned) are correct; only the labels are loose.
3. **"Installed module set" phrasing** (header lines 175-177; LIMITATIONS line 52
   "supplied by the installed MarloweDataV1 stand-in"): no `MarloweDataV1` module
   file exists in the repo — nor does the fixture's own `VestingDatumV1` or any other
   corpus artifact's `XxxV1` datum module (verified by tree search). The module set
   is target-product state; the artifact documents the intended `constrType` tag-0
   three-field declaration in the header (faithful to Semantics.hs:421-424, verified)
   rather than shipping a module file, per the single-file lane law. Same posture as
   every accepted karda corpus artifact; recorded here so the acceptance is honest
   about what "installed" currently means.

## What I did NOT check

- I did not run `dune build` / `make` (forbidden by the ask); the `karda` binary at
  `_build/install/default/bin/karda` was used as found.
- I did not execute any corpus code (corpus root read-only; only file reads, greps
  and `sed` line extracts on the pinned repo).
- I did not audit the unit's other four language artifacts (cabol/pascard/adabasic/
  cardalog) beyond the provenance/subject-selection consistency visible in SOURCE.md;
  those have their own reviews.
- I did not verify the `HARNESS.md` baseline record itself (style-guide verification
  note) — I re-ran the route directly instead (checks 4-5).
- I did not check the W6 selection file `waves/W6-selection.md` (not needed for the
  per-artifact verdict; row id and pin verified directly).
- Reviewer-citation spans in SOURCE.md/LIMITATIONS.md for other languages' rule ids
  (PAS-20, ABA-23, CBL-29) were not audited — karda rule ids (KRD-01…KRD-19) were.

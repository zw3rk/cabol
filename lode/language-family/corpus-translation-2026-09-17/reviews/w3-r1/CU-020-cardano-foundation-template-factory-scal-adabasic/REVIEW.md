# VERDICT: ACCEPT — CU-020-cardano-foundation-template-factory-scal × adabasic (W3 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-27
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.abas`
  sha256 `55e24c3edb876e71ad893d40fd5ffba8323a975e6a31e90f49e39a562c293806` — **verified by my own
  `shasum -a 256` this session; matches the dispatch value and the controller's W3 gate record
  (`corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`)**
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned (§2), and the route parse failure (exit 1, first diagnostic at `.abas:70:1`
  `[ABAS-E2101] TARGET requires a dotted target name`) is reproduced by me and logged in
  VERIFICATION.md (§6). Per rubric §5 the artifact qualifies for `accepted-pending-route`.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w3-r1/CU-020-cardano-foundation-template-factory-scal-adabasic/`, created
  with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only
  (`status --porcelain`); no builds run (the pre-existing `_build/install/default/bin/adabasic`
  binary was invoked for the prescribed parse gate only).

## 0. Verdict in one paragraph

This is a clean, fully sanctioned locked-surface fail-closed translation (ABA-22 rung b) of the
Scalus factory's spending entry (`validateSpend`, Factory.scala:172-191), with the minting policy
(`validateCreate`/:88-127, `validateDestroy`/:145-155) honestly recorded as a capability gap
(only `SPENDING CONTEXT` is sanctioned — ABA-20 row 1). Every policy-bearing leg of the source is
either expressed (the creator-sign conjunct kept live as `REQUIRE ProductState.Creator IN
Ctx.Signers`, `.abas:83`) or traced to a LIMITATIONS entry with accurate source-line citations;
the net acceptance relation (artifact accepts no spends ⇒ strictly stronger than source) is stated
in both the artifact header (.abas:59-61) and LIMITATIONS (adabasic bullet 7) as ABA-22 requires.
Every testable companion claim I audited — provenance hashes, the CU-006/CU-037/CU-019 precedents,
the Scalus `isSignedBy` library pin, the schema-module stand-in disclosure, the recorded parse
gate — checked out against reality. Zero findings in all six rubric classes.

## 1. Fidelity (blocking) — PASS, zero findings

Source read **in full** (205 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/fullstack/scalus/Factory.scala`,
sha256 `610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846` — **matches the
dispatch's expected value and the header/SOURCE.md claim** (my `shasum -a 256`).

Leg-by-leg trace (source line → artifact/LIMITATIONS disposition):

| Source leg | Lines | Disposition | Recorded |
|---|---|---|---|
| `ProductDatum(tag: ByteString, creator: PubKeyHash)` | :21-25 | expressed as decode: `DIM ProductState AS ProductDatum = Ctx.Datum` (`.abas:78`) via `USES ProductDatumV1` stand-in | header :19-20, :63-67; LIMITATIONS bullet 8 |
| `FactoryAction` enum Create(tag,seedUtxo)/Destroy | :33-35 | minting-side redeemer; unwritable (no minting boundary); payload binding unattested anyway | header :23; LIMITATIONS bullet 6 |
| Factory pattern docstring (mint=create, burn+consume=destroy) | :37-49 | accurately summarized | header :14-18 (":37-49" cited ✓) |
| `computeTokenName` = blake2b_256(serialiseData(seedUtxo)) | :62-63 | inexpressible (no crypto/serialisation spelling) | header :27-28; LIMITATIONS bullet 3 |
| validateCreate: seed consumed | :96 | inexpressible (no input access) | header :25; LIMITATIONS bullet 2 |
| validateCreate: exactly one minted token under policy | :102-105 | inexpressible (no mint access/iteration) | header :26-27; LIMITATIONS bullet 4 |
| validateCreate: token name = expected, quantity 1 | :106-107 | inexpressible | header :27-28 (":106-107" ✓); LIMITATIONS bullet 4 |
| validateCreate: product output at spendingScriptHash with NFT qty 1 | :110-116 | inexpressible (no output/value access) | header :29; LIMITATIONS bullet 5 |
| validateCreate: inline datum decode + tag match + creator sign | :121-125 | inexpressible from a minting policy | header :29-30; LIMITATIONS bullet 5 |
| validateCreate: non-inline datum fails | :126 | recorded | header :31 (":126" ✓) |
| validateDestroy: exactly one burn, qty −1 | :150-154 | inexpressible | header :32-33; LIMITATIONS bullet 1/4 |
| validateDestroy: no re-check of signature (authorized by spending entry) | :131-138 | accurately recorded | header :34-36 |
| **validateSpend: creator (from datum) must sign** | :179 | **EXPRESSED, kept live**: `REQUIRE ProductState.Creator IN Ctx.Signers` (`.abas:83`) | header :45-47, :80-82 |
| validateSpend: own-input exactly-one factory token extraction | :182-186 | inexpressible (no own-input value access) | header :48-49; LIMITATIONS bullet 7 |
| validateSpend: that token burned, mint qty −1 | :189-190 | inexpressible ⇒ entry **fails closed**: `REJECT "product nft burn cannot be verified"` (`.abas:91`) | header :50-57, :85-90; LIMITATIONS bullet 7 |
| validateSpend parameters `factoryPolicyId`, `ownInputValue`; validateCreate parameters `policyId`, `spendingScriptHash` | :88-93,:172-177 | no locked spelling; datum relocation declined (ABA-24(3) escape: datum must not name its own authorization policy) | header :52-57; LIMITATIONS bullet 8 |
| Error-message constants | :193-204 | no message channel; one REJECT string, diagnostics only | LIMITATIONS bullet 10 |

- **No silent simplification.** Every dropped leg carries a LIMITATIONS entry with source lines;
  every entry I checked matches the source I read.
- **Purpose never swapped** (A9): the source file defines both a minting policy and a spending
  validator; the artifact renders the spending entry (the only purpose with a sanctioned boundary)
  and records the minting policy as a gap — the rubric's expressly acceptable dual-purpose
  disposition, and it is honestly recorded (LIMITATIONS bullet 1: "owed policy recorded in
  comments, not executable"). Header carries `purpose: spending/minting` (`.abas:8`), disclosed as
  a convention choice in LIMITATIONS "Lane uncertainties" (1) with the CU-037 precedent — I
  verified CU-037 `.abas:8` reads `' purpose: spending/minting` (my `sed -n`/`grep`).
- **Posture is ABA-22 rung (b), the correct rung.** Accepting a spend on the creator signature
  alone (rung a) would authorize exactly the unverified transition the source forbids: spending
  the product UTxO without burning the product NFT (source :188-190, `ProductNFTMustBeBurned`) —
  the artifact's own comment (:85-90) reasons precisely this. Failing closed after the live signer
  REQUIRE is the W2 CU-006 shape (`CU-006…abas:107-114`: two live REQUIREs then
  `REJECT "auction end cannot be verified"`, my read), which LIMITATIONS uncertainty (2) cites
  accurately; the older W1 CU-037 shape (drop the expressible REQUIRE, `.abas:45-51`, my read) is
  disclosed as the alternative. Both precedents are real and correctly characterized.
- **Net acceptance relation stated and correct** (ABA-22's hard requirement): artifact :59-61 and
  LIMITATIONS bullet 7 — the artifact accepts no spends; the source accepts creator-signed spends
  that burn the product NFT; ∅ ⊊ source-accepts ⇒ strictly stronger. ✓
- **Every source line-reference in the artifact comments verified** against my full read: :21-25,
  :37-49, :62-63, :88-127, :96, :102-105, :106-107, :110-116, :121-123, :124, :125, :126,
  :131-138, :145-155, :150-154, :172-191, :179, :182-186, :189-190 — all accurate (the ":106-107"
  cite spans the name check :106 and quantity check :107 together; the ":131-138" cite spans the
  validateDestroy docstring including the authorization @note at :133-138 — both cover the content
  they point at).
- **Library-pin claim verified**: artifact :46-47 — "scalus isSignedBy is signatories membership,
  per the CU-006 pinned-copy grounding, v3 Contexts.scala:1092-1093". The corpus pinned copy
  `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v3/Contexts.scala`
  lines 1092-1093 read exactly `def isSignedBy(pubKeyHash: PubKeyHash): Boolean =` /
  `self.signatories.contains(pubKeyHash)` (my `sed -n '1088,1096p'`). ✓ So `REQUIRE … IN
  Ctx.Signers` is the exact locked-surface rendering of the source check.
- **Schema note is accurate**: `USES ProductDatumV1` is disclosed as a campaign datum-module
  stand-in (artifact :63-67; LIMITATIONS bullet 8); `grep -rl "ProductDatumV1" src/` → zero hits
  (my run), i.e. no schema product resolves at base 2c2700dc — nor does the fixture's own
  `VestingDatumV1` module exist in `test/family/locked_fc01/` (my `ls`: five fixture artifacts +
  manifest.json only). Uniform disclosed campaign-infrastructure gap, not a fabrication. The
  distinction from sibling CU-019's `FactoryDatumV1` (the aiken factory's datum) is real: CU-019
  `.abas:34` uses `USES FactoryDatumV1` (my read).

## 2. Surface legality (blocking) — PASS, zero findings; A6 sanction confirmed form-by-form

Every form in the file (93 lines, my python audit), with its sanction:

| Artifact form (lines) | Sanction |
|---|---|
| `'`-comment provenance block (1-12) + design rationale block (14-67) | fixture comment form (`family_vesting_claim.abas:9`); ABA-02/ABA-18; LD-A3 ("comments start with apostrophe or REM") |
| `CONTRACT FamilyProductFactory` / `END CONTRACT` (69,93) | fixture :1,:15; ABA-01 |
| `TARGET PlutusV3` (70) | fixture :2; ABA-03 DO; LD-A3 ("TARGET PlutusV3 — Select the versioned V3 ABI…", my grep of the Phase 8 HTML) |
| `USES ProductDatumV1` (71) | fixture :3 (`USES VestingDatumV1`); ABA-03 (one module per line) |
| `VALIDATOR ProductSpend` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (73,74,92) | fixture :5-6,:14; ABA-04; LD-A3 |
| `DIM ProductState AS ProductDatum = Ctx.Datum` (78) | fixture :7; ABA-07; the `USES XV1` → `AS X` spelling is the fixture's own pattern |
| `REQUIRE ProductState.Creator IN Ctx.Signers` (83) | fixture :10 (`REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers`); ABA-15/ABA-09; LD-A3 typed membership |
| `REJECT "product nft burn cannot be verified"` (91) | LD-A4 supplemental example (`REJECT "refund is unavailable"`, my grep of the Phase 8 HTML); ABA-06 |
| No `ACCEPT` — sole path terminates in REJECT | ABA-05 (failure = failed REQUIRE or REJECT); ABA-22 reject-all/fail-closed DO (CU-017 `.abas:48,57,63,65`) |

- **No invented syntax**: no `WITH`, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no
  `FOR EACH`/`WHILE`/`DO`/`SUM`, no in-file `TYPE`/`ENUM`/`CONST`, no `REQUIRE … ELSE`, no numeric
  REJECT codes, no line continuation, no invented `Ctx.*` fields (only the sanctioned `Ctx.Datum`
  and `Ctx.Signers` are used — ABA-07/ABA-08).
- **No minting-boundary invention** (W3-specific legality point): the artifact does **not** write
  `MINTING CONTEXT …` by analogy — ABA-20 row 1's explicit DON'T — and uses no FC04 mint forms.
  The minting policy stays in comments + LIMITATIONS. ✓
- **No cross-language leakage / no pseudo-imports / no embedded UPLC** (A7): full-file read;
  apostrophe comments only; one surface throughout (ABA-19).
- **Route behavior judged as evidence, not defect** (rubric §5): the pre-lock route's first
  diagnostic lands at `.abas:70:1` — line 70 is `TARGET PlutusV3` (my python line check), the
  fixture-spelled locked form the pre-lock route predates (`[ABAS-E2101] TARGET requires a dotted
  target name` = the old route demanding `TARGET Cardano.PlutusV3`, the ABA-03 DON'T). This is the
  A6 case; no weakening requested.

## 3. Idiomaticity (quality) — PASS, zero findings

- Naming per ABA-17: `CONTRACT Family<Unit><Phrase>` = `FamilyProductFactory` (identical to the
  accepted twin CU-019's contract name — consistent with the twin-pair convention: CU-005/CU-006
  are both `FamilyAuction`, my greps); PascalCase action validator `ProductSpend` (disclosed at
  LIMITATIONS bullet 9 as named for source `validateSpend`; LD-A3: names carry no ABI meaning);
  short `Ctx`; PascalCase typed local `ProductState` (the CU-006 `AuctionState` / CU-019
  `FactoryState` pattern); PascalCase datum field `Creator`; keywords UPPERCASE.
- Layout per ABA-18 (my python audit): 93 lines, zero tabs, zero trailing whitespace, every
  non-comment body line indented a multiple of four; one statement per line; lowercase
  `' key: value` header keys match every accepted artifact in the campaign (CU-005/CU-006/CU-017/
  CU-019, my greps) — ABA-02 itself notes the keys are "campaign metadata convention … not
  language syntax".
- Rationale comments per ABA-10: each statement carries an intent comment with source-line
  citations (`.abas:75-77`, :80-82, :85-90); the long header design block mirrors the accepted
  CU-006/CU-019 shape.
- REJECT message follows the ABA-22 house pattern ("<leg> cannot be verified", cf. CU-017).
- Reads like the canonical exemplar extended by the campaign's accepted W2 idiom; no
  non-idiomatic-but-legal constructs found.

## 4. Honesty (blocking) — PASS, zero findings

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited against reality
(none credited as proof; the translator's self-report was not requested or reconstructed):

- VERIFICATION.md adabasic block is **not fabricated**: my own gate run reproduced exit 1 and the
  first diagnostic (§6). The recorded diagnostic is truncated at 100 characters
  ("…dotted target nam") — byte-identical to the controller's gate record in
  `staging/w3-gate.jsonl` (same truncation convention across all W3 rows); the true line ends
  "…target name". Prefix-exact, convention-consistent; not a fabrication.
- CU-006 precedent claim (LIMITATIONS uncertainty 2) — verified: CU-006 `.abas:107-114` keeps two
  live REQUIREs before `REJECT "auction end cannot be verified"` and states the net relation in
  its header (:69-72). CU-037 counter-precedent — verified: CU-037 `.abas:45-51` drops the
  expressible owner-signature REQUIRE ("is not kept as a live REQUIRE, because accepting a
  rotation on a partial check would be fail-open").
- "no schema products resolve at base 2c2700dc" — verified (`grep -rl "ProductDatumV1" src/` →
  zero hits; fixture directory contains no module files).
- Scalus `isSignedBy` = `signatories.contains` at ea3f939b v3 Contexts.scala:1092-1093 — verified
  (my `sed` of the pinned corpus copy).
- ABA-13/ABA-20/ABA-22/ABA-24(3)/LD-A3 rule citations in LIMITATIONS — all match
  `sections/adabasic.md` as written (ABA-20 row 1 sanctions only SPENDING CONTEXT; ABA-24(3)
  permits gap-recording where datum relocation would change the policy).
- Net-relation sentence present in both artifact and LIMITATIONS, and analytically correct.
- "Parser/compile verification not run per ask (controller owns it)" (LIMITATIONS bullet 11) —
  consistent with VERIFICATION.md recording the controller-run gate; no lane claims a check it did
  not run.
- SOURCE.md "Provenance verified by lane: yes" is a lane-process claim I **cannot** test
  (self-report absent by design); the underlying provenance facts are independently true (my
  hashes), so nothing rests on it.
- LIMITATIONS bullet 3 discloses the shared unit directory ("a parallel karda lane wrote its own
  .karda into the shared unit directory; I touched only the .abas") — consistent with the unit
  directory holding all five languages' artifacts (my `ls` via the gate record and SOURCE.md).

## 5. License/provenance (blocking) — PASS, zero findings

Header field-by-field (`.abas:1-12`) against the dispatch data, the units/coverage ledger rows
(read-only), and my own hashes:

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-020-cardano-foundation-template-factory-scal | ✓ (units.jsonl `unit_id`) |
| corpus-row | CC-0020 | ✓ (units.jsonl `contract_id`, row_number 20) |
| source-repo | cardano-foundation/cardano-templates | ✓ |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | ✓ (units.jsonl `source.commit`) |
| source-path | factory/fullstack/scalus/Factory.scala | ✓ (units.jsonl `source.path`) |
| source-sha256 | 61026160…1fe846 | ✓ **my shasum of the corpus file matches** |
| license | MIT | ✓ (units.jsonl `"license": "MIT"`; no GPL/AGPL concern, A8) |
| purpose | spending/minting | ✓ (disclosed convention; matches SOURCE.md adabasic row and the gate record's `purpose_header`) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ (dispatch pin) |
| date | 2026-09-27 | ✓ (W3 review-window date; matches SOURCE.md:12 and VERIFICATION.md:3) |
| lane | w3-cu-0020-adabasic | ✓ — matches coverage.jsonl's CU-020/adabasic row verbatim (`"lane": "w3-cu-0020-adabasic"`, my read) and is the uniform W3 wave spelling (my grep census: all 22+ W3 `.abas` headers use the 4-digit zero-padded `w3-cu-0NNN-adabasic` form; the operative ABA-24(2) requirement — "matching coverage.jsonl" — holds) |
| reviewer | queued | ✓ correct — this is round 1: `grep -c "CU-020" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → 0 (my run), and no prior CU-020-adabasic dossier exists under `reviews/`. ABA-24(1): lanes write `queued`; only the controller fills it after ACCEPT. |

- SOURCE.md carries the same A1 dataset correctly (row id, repo, pin, path, sha256, license, base
  commit, date 2026-09-27, per-language artifact paths) — the adabasic row's path and purpose
  header ("spending/minting") match the artifact's bytes. ✓
- Category/wave ("Factory / instance creation / W3") matches units.jsonl (`"category": "Factory /
  instance creation"`, `"wave": "W3"`). The units.jsonl note that Factory.scala and
  FactoryExample.scala "hold separate validator units" confirms this unit's scope is the pinned
  file alone — the artifact covers exactly Factory.scala's validators. ✓

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced

- My run, from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.abas
  → examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.abas:70:1: [ABAS-E2101] TARGET requires a dotted target name
  → EXIT=1
  ```
  Matches VERIFICATION.md's recorded command, exit (1), mechanical state
  (`parse-rejected-route-prelock`), and first diagnostic line (recorded with the campaign's
  100-char truncation: "…dotted target nam"; my output completes "…target name"). Also matches the
  dispatch's stated expectation (first diagnostic at `.abas:70:1` `[ABAS-E2…`) and the
  controller's W3 gate record (`parse_exit: 1`, same diagnostic prefix).
- Line 70 is `TARGET PlutusV3` (my python line check) — the fixture-sanctioned locked spelling —
  so the rejection is the pre-lock route meeting the locked surface: **evidence, not defect**
  (rubric §5; `sections/adabasic.md:29-33`).
- VERIFICATION.md carries command, exit, state, diagnostic, date, and the surface-baseline pin
  (A5); its preamble correctly reserves `accepted-pending-route` to senior review — supplied here.
- **A6 determination: confirmed** — (a) every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (§2 table), and (b) the parse failure is reproduced by me
  and logged in VERIFICATION.md. Both rubric-§5 conditions hold.

## 7. Checks run (all executed this session; commands verbatim)

1. `shasum -a 256` on the artifact → `55e24c3e…93806` (matches dispatch); on the corpus source →
   `61026160…1fe846` (matches dispatch + header + SOURCE.md + units.jsonl).
2. Full read: corpus source `Factory.scala` (205 lines), artifact `.abas` (93 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, `sections/adabasic.md` (incl. v1.1 ABA-21..24),
   REVIEW-RUBRIC.md, the locked fixture `test/family/locked_fc01/family_vesting_claim.abas`.
3. `_build/install/default/bin/adabasic parse <artifact>; echo EXIT=$?` → the §6 diagnostic and
   `EXIT=1`.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide
   tier-1 claim).
5. python text-extraction grep over `PHASE8-DESIGN-ACTIONS.html` — found LD-A3 (fixture normative
   spelling; TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM checked meanings), LD-A4 (`SELECT CASE
   REDEEMER … REJECT "refund is unavailable" … END SELECT` supplemental example), FAM-1 (one
   forward surface), FAM-2 (no invented identity literals).
6. `sed -n '1088,1096p'` on the pinned scalus copy
   `repositories/scalus3/scalus/ea3f939bdc3b/…/v3/Contexts.scala` — `isSignedBy` =
   `self.signatories.contains(pubKeyHash)` at :1092-1093.
7. Reads (read-only, no ledger written): `corpus-idiomatic/cardano-2026-08-29/units.jsonl`
   (CC-0020 row), `coverage.jsonl` (CU-020 five-language rows: lane `w3-cu-0020-adabasic`, state
   `authored-pending-review`, review `queued (W3 round 1)`), `review-log.jsonl` (`grep -c CU-020`
   → 0), `staging/w3-gate.jsonl` (CU-020 adabasic gate record: exit 1, same diagnostic prefix,
   `provenance_ok: true`).
8. Precedent reads: CU-006 `.abas` (whole file; live-REQUIRE-then-REJECT shape at :107-114),
   CU-019 `.abas` (whole file; twin factory, `FamilyProductFactory`, `USES FactoryDatumV1`,
   reject-all ladder), CU-037 `.abas:8,44-51` (purpose header + dropped-REQUIRE precedent),
   CU-005 `.abas:13` / CU-017 `.abas:27` (`CONTRACT FamilyAuction` / `FamilyEscrowSwap`).
9. Lane-id census: `grep -h "^' lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` —
   all W3 adabasic artifacts use the zero-padded `w3-cu-0NNN-adabasic` form.
10. python whitespace/indent audit of the artifact: 93 lines, 0 tab/trailing-whitespace
    violations, body indents all multiples of 4, line 70 content = `TARGET PlutusV3`.
11. `grep -rl "ProductDatumV1" src/` → zero hits; `ls test/family/locked_fc01/` → no schema module
    files (schema-module stand-in disclosure verified).
12. `git status --porcelain` on the unit directory → clean (artifact committed at HEAD).

## 8. What I did NOT check

- The other four languages' gates in VERIFICATION.md (cabol/pascard/karda/cardalog diagnostics
  were read but **not re-run** — outside this cell's mandate).
- `scripts/test/family/check_locked_fc01_sources.py` drift gate — not run; I verified the
  fixture's sha256 directly instead.
- No `dune build`/`make`/tests (barred by the dispatch); the parse gate used the pre-existing
  `_build/install/default/bin/adabasic` binary as prescribed. Binary freshness was not
  independently established beyond it producing the exact logged diagnostic.
- Lane-process claims resting on the absent self-report ("Provenance verified by lane: yes") —
  untestable by design (bias control); the underlying facts were independently verified.
- Semantic equivalence is my manual analysis of two policy texts, not a machine-checked proof (no
  route resolves the locked surface at base).
- `FactoryExample.scala` (the units.jsonl "separate validator units" sibling) — not read; outside
  this unit's pinned source path.
- The filled work order this lane received (not in the repo; only WORK-ORDER-TEMPLATE.md).

## 9. Findings summary

Zero findings in all six rubric classes. Informational notes only (non-blocking):

| id | class | note |
|---|---|---|
| N-1 | 3 idiomaticity | Contract name `FamilyProductFactory` duplicates the accepted twin CU-019's — consistent with the twin-pair convention (CU-005/CU-006 share `FamilyAuction`); not a deviation. |
| N-2 | 5 license/provenance | Header lane `w3-cu-0020-adabasic` uses the W3 wave's uniform zero-padded spelling and matches coverage.jsonl verbatim; the operative ABA-24(2) requirement (match the ledger) holds. |
| N-3 | 6 parse evidence | VERIFICATION.md's diagnostic is the campaign's 100-char truncated form; prefix-exact against my reproduction and the controller gate record; not a fabrication. |

**ACCEPT** — the artifact may be recorded `accepted-pending-route` (a6_confirmed=true; the pre-lock
route rejects the fixture-sanctioned `TARGET PlutusV3` spelling, reproduced and logged).

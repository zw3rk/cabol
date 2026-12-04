# VERDICT: ACCEPT — CU-026-cardano-foundation-template-payment-spli × adabasic (W1 review round 1; record as accepted-pending-route, a6_confirmed = true)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- review date (ask-pinned reviewer identity): 2026-09-22; environment clock at run showed 2026-09-23 — recorded honestly, the pinned identity governs this dossier
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in this repo (`git log -1` → `2c2700dcc 2026-09-18 20:58:26 +0900`)
- repo HEAD at review: branch `integration/corpus-idiomatic-translation-20260917`, newest commit `6697c680e` (2026-09-23 13:03:14 +0900, "corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts across 24 units…"); `git diff --stat HEAD -- examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/` → empty (artifact on disk == committed state)
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.abas`, sha256 `9e9cf1716b0eb7ac402afc25c96918a82f88d6a5d902ed4f5f57450101404ba0` — my own `shasum -a 256` run == the ask's pin == coverage.jsonl `artifact_sha256`
- corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala`, read IN FULL (129 lines), never executed; my `shasum -a 256` → `78df1e82aebe708d62f5f7d629bf76c8576ee3d4debc34e94e5e99856b0bbe5f` == the ask's expected sha256 == header :6 == SOURCE.md:9
- round-1 mandate: `grep -c "CU-026" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → `0` (read-only; no prior review of this cell), so header `reviewer: queued` (:12) is the correct token (ABA-24(1); the ask's rule)

## 0. Process disclosures

**Ledger reads (read-only, disclosed per sibling convention).** The ask forbids *touching* the campaign ledgers; I wrote nothing anywhere except this dossier (REVIEW.md + SHA256SUMS). I performed four read-only greps because named checks are impossible without them: `coverage.jsonl` (ABA-24(2) requires the header lane id to be judged "matching coverage.jsonl"; the CU-026 rows carry `lane: w1-cu-026-adabasic`), `catalogue-map.jsonl` (row CC-0026 cross-check for class 5: title/category/license MIT/repo/commit/path/sha256 — all match), `units.jsonl` (CU-026 row: same source pin), `review-log.jsonl` (round-1 mandate check above). `campaign.lock.json` and `STATUS.md` were never opened. No file under `examples/corpus-idiomatic/`, `src/`, `test/`, or the locked-surface migration dossier was modified; no build, no make, no corpus execution.

**Bias control.** The translator's self-report is not in the repo; I did not request or reconstruct it. SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated strictly as claims under audit — every blocking determination below rests on my own reads and runs (source file, artifact bytes, fixture, Phase 8 authority text, style guide, template, my parse reproduction, my hashes). LIMITATIONS.md's "Lane uncertainties" paragraph is a controller-assembled companion text, not credited as proof; where I rely on a disclosure being *honest*, I verified the underlying fact independently (e.g. the date pin against commit 6697c680e's date).

**Sibling-review consultation (disclosed for candor).** After independently finding the lane-id conflict (§6, O-1), I read the same-round sibling dossiers `reviews/w1-r1/CU-025-…-adabasic/REVIEW.md` (grep excerpt + verdict header) and `reviews/w1-r1/CU-001-…-adabasic/REVIEW.md` (verdict header) to calibrate disposition of the wave-wide conflict. Every fact they rely on (wave-uniform `w1-cc-NNNN-adabasic` headers, coverage `w1-cu-NNN-adabasic` values, `date: 2026-09-22` uniformity, work order absent from repo) I verified myself with my own commands before/after; the class verdicts §1–§7 are derived from primary evidence only.

**Parse-gate freshness bound.** The ask forbids building. `_build/install/default/bin/adabasic` is a symlink (Sep 13 23:07) → `_build/default/src/adabasic/adabasic_main.exe` (mtime Sep 14 08:45), which postdates the newest commit touching `src/adabasic` (`git log -1 -- src/adabasic` → `a9e0cadcf 2026-09-13 14:35:54 +0900`); my diagnostic matches the controller's logged one byte-for-byte, and the same binary reproduces the locked fixture's rejection (§7). No stronger freshness guarantee is claimed or possible without a build.

## 1. Class 1 — Fidelity (blocking): PASS

Source = `NaivePaymentSplitterValidator.spend` (Scala:37-128), a SPENDING validator (`spend` entry, Scala:39-45; `DataParameterizedValidator`). The artifact keeps purpose `spending` (header :8; `SPENDING CONTEXT Ctx` :76) — no purpose swap (A9).

The locked surface cannot express any policy leg of this contract (see §3 for the authority grounding), so the artifact takes ABA-22's reject-all posture — one `REJECT "payment split cannot be verified"` (:84) — and the fidelity test is whether every policy-bearing element is *traceable* in the artifact narrative or *recorded* in LIMITATIONS.md. I walked the Scala source line by line against the artifact's narrative (:14-61) and LIMITATIONS adabasic section (:9-18). Every leg checks out:

| Source element (Scala lines, my read) | Artifact narrative | LIMITATIONS |
|---|---|---|
| payees parameter = validator parameter, ByteString→PubKeyHash list (40, 47-49) | :18-19 "fixed payee set given as the validator parameter (lines 47-49)"; relocation disclosed :48-55 | :12 (ABA-24(3) relocation, trust-model change) |
| own-input resolution `findOwnInputOrFail(ownRef)` (51-52) | :21-22 "the own input must be resolvable … (lines 51-77)"; :37-38 "no … own-input resolution" | :9 (no own-input resolution exposed) |
| input classification fold: single payee fee-payer input, second payee input `fail("Already found a fee payer")`, foreign input `fail(...)` (56-73, fails at 62/72) | :20-23 leg (1) "(lines 51-77)" | :10 ("input fold (Scala:56-77) … untranslated") |
| fee payer must exist, `getOrFail("Fee payer not found in inputs")` (75-77) | :18-20 "any payee may trigger settlement by funding the payout and fee from one of their own UTxOs"; leg (1) range 51-77 | :10 (range 56-77 includes 75-77) |
| ADA-only contract inputs `require(value.withoutLovelace.isZero, ...)` (63-71) with the source's own token-pocketing rationale (64-66) | :23-26 leg (2) "(lines 63-71)" — rationale matches the source comment verbatim in substance | :11 |
| outputs fold: pubkey-credential-only outputs `fail("Output to script is not allowed")` (85-87), per-payee AssocMap lovelace sums (79-92) | :26-28 leg (3) "(lines 79-92)" | :10 |
| payee fold: closed payee set (98), fee-payer output = change (99-100), identical split `require(split === value)` (102-106), all-paid `payees.length === nPayed` (109) | :28-30 leg (4) "(lines 94-109)" | :10-11 (exact-split 102-106; all-paid 109) |
| remainder bound `0 <= sumContractInputs - (sumOutput - payeeSumWithChange + split) < nPayed` (110-127, require at 116-119) | :30-33 leg (5) "contract inputs minus (total outputs - change + share), stays in [0, payee count) … at most one lovelace of rounding remainder per payee (lines 110-127)" — algebraically exact against Scala:114-119 | :11 ("0 <= remainder < nPayed (116-119)") |
| single-payee corner `case None =>` skips the remainder check (110-111) | not in the narrative (only leg (5)'s Some-arm) | :18 "Single-payee corner (split=None, Scala:110-111) skips the remainder check in the source; noted for completeness, immaterial under reject-all" — recorded, so traceable per the rubric's "artifact **or** LIMITATIONS.md" test |
| datum `Option[Data]` and redeemer ignored by the source (41-42; no reference in body 47-127 — my full read) | :34-35 "The source ignores its spending datum (an Option) and its redeemer"; :54-55 redeemer stays unreferenced | :13 (datum now required well-formed at the DIM — fail-closed tightening, moot under reject-all) |

Every line-range citation in the narrative and LIMITATIONS is accurate against the source bytes (checked individually above). No policy-bearing literal, branch, operator, or transition is missing, altered, or inverted without a record; nothing is silently simplified.

Deliberate non-substitutions are correctly reasoned, not gaps: the source's payer test is `payees.contains(input.resolved.address.credential)` (Scala:59) — an *input-address* test, not a signature test — so `Ctx.Signers` would be a semantic swap; the artifact says exactly this (:41-43; LIMITATIONS:14) and uses no signer check. No deadline exists in the source; none is invented (no `Ctx.ValidityStart` reference anywhere in the body — my read of :75-85). No identity literal, no fabricated key hash (ABA-16/FAM-2 clean).

Net acceptance relation (ABA-22 mandatory sentence): artifact :57-59 "the artifact accepts strictly fewer spends than the source - it accepts none; the source accepts well-formed equal splits funded by a payee"; LIMITATIONS:9 carries the same sentence. True against the bytes: the body's only statement is an unconditional REJECT.

Variant note: the catalogue row's `notes` field says "translation should pick one (optimized)" while the row's own pinned `source.path` is the naive file; the unit selection resolved this by pinning `PaymentSplitterValidator.scala` (units.jsonl + the ask's source-of-record + my sha256 match), whose only on-chain content is the naive validator. The artifact translates the pinned source in full, labels it "naive variant" (:14-16), and the unit's karda LIMITATIONS:54 records the optimized sibling as not this row's source. No fidelity defect; see O-6.

## 2. Class 2 — Surface legality (blocking): PASS

Complete form inventory (every non-comment form in the artifact), each against its sanction:

| Artifact form (line) | Sanction |
|---|---|
| `'` apostrophe comment lines (:1-12, :14-69, :79-83) | LD-A3: "AdaBasic comments start with apostrophe or REM"; fixture :9; ABA-02/ABA-18 |
| 12-key provenance header, exact order, consecutive, file-initial (:1-12) | WORK-ORDER-TEMPLATE §7 (controller-pinned exact keys/order); matches the pilot-accepted CU-041:1-12 / CU-029:1-12 shape |
| `CONTRACT FamilyPaymentSplit` (:71) | fixture :1; ABA-01/ABA-17 (`Family<Phrase>` PascalCase) |
| `TARGET PlutusV3` (:72) | fixture :2; LD-A3 table row 1; ABA-03 locked spelling (NOT the pre-lock dotted `Cardano.PlutusV3`) |
| `USES PaymentSplitterPayeesV1` (:73) | fixture :3 form; LD-A3 (one module per line); stand-in status disclosed :63-69 + LIMITATIONS:15 — see below |
| `VALIDATOR Split` (:75) | fixture :5; LD-A3 (name has no ABI effect); ABA-04/ABA-17 |
| `SPENDING CONTEXT Ctx` (:76) | fixture :6; LD-A3 (binds ScriptContext, requires Spending ScriptInfo); ABA-04 — purpose matches the source's `spend` |
| `DIM Payees AS PaymentSplitterPayees = Ctx.Datum` (:77) | fixture :7 form; LD-A3 (`DIM … AS … = …` general typed-local; presence+decode required before policy); ABA-07; module→type name pattern (`<X>V1` → `<X>`) as in fixture and CU-029:16,20 |
| `REJECT "payment split cannot be verified"` (:84) | LD-A4 supplemental example `REJECT "refund is unavailable"`; FC05 `port.abas:25` `REJECT "unknown vault action"` (my read); ABA-06 (quoted message); ABA-22 reject-all posture with CU-017 precedent (`.abas:48,57,63,65` — my read: `REJECT "recipient deposit cannot be verified"` etc.) |
| `END VALIDATOR` / `END CONTRACT` (:85-86) | fixture :14-15 |

Negative checks (my full read of all 86 lines): no `WITH` nesting, no `MATCH`/`WHEN`, no `FOR EACH`/`WHILE`/`DO`/`SUM … INTO` (ABA-13: no loop on the locked surface — the source's three folds are gapped, not approximated), no `TRANSACTION_*` builtins, no dotted TARGET, no `CONST`, no in-file `TYPE`, no key-hash/bytestring literal, no `Ctx.` projections beyond `Ctx.Datum` (no invented context fields — ABA-08), no embedded UPLC, no pseudo-imports, no cross-language fragment, no `*>` comment (A7/A3/ABA-19 clean: one surface throughout, no pre-lock mixing). Every path terminates explicitly (single REJECT; no fall-off — ABA-05/LD-A4 "the compiler never manufactures a branch").

`USES` stand-in ruling: ABA-03's DON'T ("importing a module no schema provides") targets silent unresolvable imports. My grep shows **no** schema registry resolves these names at this base — `VestingDatumV1` occurs only inside the locked fixture files themselves (`test/family/locked_fc01/family_vesting_claim.{abas,pascard,karda}`), nowhere in `src/`. The artifact discloses the stand-in status in-file (:63-69 "no schema products resolve at this base") and in LIMITATIONS:15, follows the fixture's module pattern, and matches the pilot-accepted practice (CU-029 `USES SimpleTransferDatumV1`:16; CU-022's disclosed `HtlcConfigV1` "no schema registry at base", its LIMITATIONS:18 — my read). Sanctioned campaign convention, honestly labeled: legal.

Layout hygiene (my runs): 86 lines, `file` → "ASCII text", final byte `0a`, zero tabs, zero trailing whitespace, body statements 4-space indented (:76-77, :84), one statement per line, keywords UPPERCASE (ABA-18 satisfied).

## 3. Class 3 — Idiomaticity (quality): PASS

Reads like the fixture: file-initial provenance, rationale comments in apostrophes, linear validator body, four-space indent, PascalCase names (`FamilyPaymentSplit`, `Split`, `Ctx`, `Payees`, `PaymentSplitterPayees`), uppercase keywords. The reject-all message "... cannot be verified" matches the CU-017 family; the inline comment (:79-83) names the four leg classes the single REJECT covers, per ABA-22's disclosure spirit. Single-REJECT granularity is right here: CU-017's one-message-per-leg ladder applies to *alternative* redeemer legs, while this source's policy is one conjunctive chain on one path with the redeemer ignored (no `SELECT CASE` is owed — nothing dispatches); LIMITATIONS carries one bullet per leg group. The CU-025 sibling review reached the same construction for the same template (its O-3).

Non-blocking naming note (no change demanded): the typed local `Payees` names content rather than following the house `<Role>Datum` pattern (`ClaimDatum` fixture :7, `SplitDatum` CU-025:47, `TransferDatum` CU-029:20). It is a PascalCase typed local per ABA-17 and reads naturally for a payee list; rule-compliant either way.

## 4. Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, none fabricated:

| Claim | My verification |
|---|---|
| header :6 source-sha256 `78df1e82…`; SOURCE.md:9 same | my `shasum -a 256` of the local pinned file → identical |
| artifact sha `9e9cf171…` (ask pin, coverage.jsonl) | my `shasum -a 256` → identical |
| narrative line refs (39-128, 47-49, 51-77, 63-71, 79-92, 94-109, 110-127, 39-45) | each checked against the Scala bytes (§1 table) — all accurate |
| LIMITATIONS:10-11 refs (56-77, 79-92, 94-109, 63-71, 102-106, 109, 116-119) | all accurate (§1 table) |
| LIMITATIONS:9 "accepts none" net relation | body :84 is an unconditional REJECT — true |
| LIMITATIONS:13 "datum now required well-formed at the DIM (LD-A3)" | DIM :77 present; LD-A3 text: "Nothing, a malformed datum … rejects at the DIM statement" — accurate |
| LIMITATIONS:14 payer test is input-address-based | Scala:59 `payees.contains(input.resolved.address.credential)` — true; no signer check anywhere in the artifact |
| LIMITATIONS:15 module distinct from CU-025's | CU-025 `.abas:43` `USES PaymentSplitterDatumV1` vs CU-026 :73 `PaymentSplitterPayeesV1` — true; CU-022 precedent text verified (its LIMITATIONS:18) |
| LIMITATIONS:16 "Parse gate not run by this lane (L-4) … controller owns A5/A6" | template §9: "Lanes do not run builds or parse commands"; VERIFICATION.md is headed as the controller's "W1 authoring gate" record; my reproduction matches its diagnostic byte-for-byte (§7) — no fake lane-run evidence |
| LIMITATIONS:18 date pin "2026-09-22 by the work order although authored 2026-09-23" | authoring commit 6697c680e is dated 2026-09-23; the W1 work order itself is not in the repo (my find/grep), so "by the work order" rests on wave-uniform `date: 2026-09-22` headers (CU-001/021/022/025 — my reads) and this unit's cardalog/karda lane statements; the tension was disclosed, not concealed |
| LIMITATIONS:18 single-payee corner (Scala:110-111) | `case None => // one payee, no split` — accurate |
| LIMITATIONS:18 "Reviewer is literally 'queued'" | header :12 — true; not self-filled |
| SOURCE.md:3-12 row/repo/pin/path/license/base | catalogue-map.jsonl row CC-0026 (read-only grep) and the ask — all agree |

No overstated fidelity claim, no missing limitation, no fabricated verification data found. Class 4 PASS (no REJECT trigger).

## 5. Class 5 — License/provenance (blocking): PASS (with controller-referred O-1/O-2)

- License MIT: verified at the pinned snapshot — `…/cbc86fc5d5a2/LICENSE:1-3` → "MIT License / Copyright (c) 2025 Cardano Foundation" (my read). No GPL/AGPL involvement (A8 clean). Catalogue row CC-0026 and header :7 agree.
- Header :1-12 carries every A1 field the ask requires — row id (`corpus-row: CC-0026`), repo (:3), pin (:4), path (:5), source sha256 (:6, == my hash), license (:7), purpose (:8 `spending`, == source's spend entry, A9), base commit (:9 == ask == template §7 pin), date (:10), lane (:11), reviewer (:12 `queued` — correct: round 1, zero review-log entries). Keys exact, consecutive, correct order per template §7; comment prefix `'` per template/fixture.
- Two token conflicts exist, both controller-created and wave-wide, both handled as observations rather than artifact defects (full evidence at O-1/O-2 in §9): the lane id shape (`w1-cc-0026-adabasic` header vs `w1-cu-026-adabasic` coverage vs ABA-24(2)) and the date token (2026-09-22 header vs 2026-09-23 SOURCE.md/coverage/commit). The artifact cannot simultaneously satisfy the work-order-pinned value and the style-guide shape; a per-artifact REVISE would burn a revise round on a non-lane defect and break wave uniformity. The same-round CU-025 and CU-001 adabasic reviews independently reached the same disposition (read for calibration, §0). Referred to the controller: either bless the `w1-cc-NNNN` wave shape (amending ABA-24(2)/coverage lane fields) or regenerate headers wave-wide.

## 6. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md:9-14 records command (`dune exec adabasic -- parse <artifact>`, executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, and first diagnostic. My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.abas:72:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to VERIFICATION.md:14, to the ask's stated first diagnostic, and to the coverage.jsonl `diagnostic` field. Line 72 is `TARGET PlutusV3` — the *locked* spelling (ABA-03); the pre-lock route demands the dotted `Cardano.PlutusV3`. Control run, same binary: `parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `:2:1: [ABAS-E2101] TARGET requires a dotted target name` — the route rejects the locked fixture itself, so the rejection is route-register evidence, not an artifact defect (ask's A6 rule; style-guide verification protocol). The failure is logged (VERIFICATION.md + coverage.jsonl `parse_state`), so nothing is unlogged. No missing VERIFICATION.md data; the lane-run absence is itself honestly recorded (LIMITATIONS:16) and matches template §9's controller-owns-the-gate law.

## 7. A6 determination

- (a) Every locked-surface form the artifact uses is authority-sanctioned: §2 inventory — each form cites the fixture line, LD-A3/LD-A4 text (my extraction from PHASE8-DESIGN-ACTIONS.html), or an ABA rule; no unsanctioned construct appears anywhere in the 86 lines.
- (b) The parse failure is reproduced by me (§6, exit 1 + byte-identical diagnostic) and logged in VERIFICATION.md:9-14 and coverage.jsonl.

**a6_confirmed = true** → the artifact qualifies for `accepted-pending-route` (rubric §5; plan A6). The artifact must NOT be weakened to satisfy the pre-lock route.

## 8. Checks run (commands, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on: corpus Scala source (→ `78df1e82…` match), artifact (→ `9e9cf171…` match), locked fixture (→ `964b9604…` == the pin recorded in sections/adabasic.md:9).
2. Full reads: Scala source (129 lines), artifact (86 lines), fixture (15 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md (v1.1), WORK-ORDER-TEMPLATE.md; LD-A3/LD-A4/FAM-1/FAM-2 text extracted from PHASE8-DESIGN-ACTIONS.html; FC05 `port.abas:20-30`; CU-017 `.abas:44-66`; CU-025 `.abas:41-54` + header; CU-029 header/USES/DIM; CU-041 header; CU-001/021/022 header lane/date lines; CU-022 LIMITATIONS:7-20.
3. Parse gate: `_build/install/default/bin/adabasic parse <artifact>` → exit 1 + diagnostic above; control: same binary on the locked fixture → exit 1, `:2:1 [ABAS-E2101]`.
4. Hygiene: `wc -l` 86; `file` ASCII text; `tail -c 1 | xxd` → `0a`; awk tab/trailing-ws/non-ASCII scans → no hits; awk indent scan of :75-85 → 4-space body (the two 0-indent hits are the top-level `VALIDATOR` line :75 and the blank line :78 — correct).
5. Ledger read-only greps (disclosed §0): coverage.jsonl CU-026 rows; catalogue-map.jsonl CC-0026; units.jsonl CU-026; `grep -c CU-026 review-log.jsonl` → 0.
6. `git diff --stat HEAD -- <unit dir>` → empty; `git log -1` on base pin 2c2700dcc → exists (2026-09-18); `git show --stat 6697c680e` (authoring commit, 2026-09-23 13:03 +0900); `git log -1 -- src/adabasic` → a9e0cadcf 2026-09-13; exe/symlink mtimes via `ls -la`.
7. `grep -rln VestingDatumV1 src test` → only the three locked-fixture files (no schema registry at base).
8. `head -3` of pinned-snapshot LICENSE → MIT.
9. Corpus code: never executed (law I-5) — read and hashed only.

## 9. Observations (non-blocking; O-1/O-2 controller-owned, wave-wide)

- **O-1 — lane-id shape conflict (controller reconciliation).** Header :11 `lane: w1-cc-0026-adabasic` is CC-row-based, while ABA-24(2) (sections/adabasic.md:402-404) mandates unit-based ids "matching coverage.jsonl", whose lane field for this cell reads `w1-cu-026-adabasic` (my disclosed read). Wave-wide uniform: CU-001 `w1-cc-0001-adabasic`, CU-021 `w1-cc-0021-adabasic`, CU-022 `w1-cc-0022-adabasic`, CU-025 `w1-cc-0025-adabasic` (my reads) with coverage `w1-cu-{001,021,022,025}-adabasic` (my read) — i.e. controller-pinned in the dispatched W1 work orders (the work order itself is not in the repo — my find; corroborated by this unit's cardalog/karda lane statements LIMITATIONS:45,57 "the ask's exact value"). Same disposition as the CU-025/CU-001 sibling reviews: referred to the controller; not a per-artifact REVISE.
- **O-2 — date-token inconsistency (controller reconciliation).** Header :10 `date: 2026-09-22` (work-order-pinned, wave-uniform — my reads) vs SOURCE.md:12 "Translation date: 2026-09-23", coverage date 2026-09-23, authoring commit 6697c680e 2026-09-23. Disclosed by the lane (LIMITATIONS:18). Controller-owned; not a falsified datum.
- **O-3 — lane-id tension unflagged by this lane.** The adabasic LIMITATIONS section does not mention the O-1 conflict, though the same unit's cardalog (:45) and karda (:57) lanes did, and CU-025's adabasic lane did. Nothing is misstated — the header value is accurate as pinned — so this is a disclosure-completeness note for the controller, not a class-4 finding.
- **O-4 — contract/validator names duplicate sibling CU-025** (`FamilyPaymentSplit`/`Split` in both units — my reads of CU-025:41,45). Disclosed by the lane (LIMITATIONS:18 "controller may rename"); validator names carry no ABI meaning (LD-A3). Two distinct units sharing a contract name is a registry/consistency question for the controller.
- **O-5 — unit-level posture divergence (outside this verdict).** Within CU-026, adabasic/cabol/karda fail closed (reject-all), cardalog is clauseless fail-closed, and pascard is a documented fail-OPEN bare accept ("strictly WEAKER than source", LIMITATIONS:61) with its posture ruling explicitly deferred to its own queued review (LIMITATIONS:70,73). Each language's story is individually disclosed; the unit nevertheless tells divergent acceptance stories across languages. Flagged for the controller's unit-level view (pilot-t17 §4b concern); the pascard artifact is not mine to judge.
- **O-6 — catalogue-note vs pinned-path variant tension.** catalogue-map.jsonl CC-0026 `notes` says "translation should pick one (optimized)" while the row's pinned `source.path` is the naive-variant file (which contains only `NaivePaymentSplitterValidator` — my full read). The unit selection pinned the naive file as the source of record (units.jsonl, ask, sha256 match); the artifact translates it completely, labels it "naive variant" (:14-16), and the unit's karda section records the optimized sibling as not translated/not this row's source. Controller may want to reconcile the stale catalogue note; no artifact action.
- **O-7 — narrative vs LIMITATIONS coverage of the 110-111 corner.** The artifact narrative's leg (5) describes only the Some-arm remainder bound; the None-arm (single payee skips the bound) is recorded only in LIMITATIONS:18. Rubric-compliant ("traceable in the artifact **or** recorded in LIMITATIONS.md"); noted so a future reader of the artifact alone sees why the corner is absent.

## 10. What I did NOT check

- No build of any kind (`dune build`, `make`) — prohibited by the ask; the parse-gate freshness bound is §0's mtime/commit argument, nothing stronger.
- No compile/UPLC generation beyond the parse route — the route is pre-lock and rejects the locked surface by design; `accepted-pending-route` is the only meaningful state at this base.
- Schema module resolution at runtime — no schema product exists at this base (§2 grep); nothing to execute.
- The dispatched W1 work-order text — not in the repo; "pinned by the work order" claims are corroborated only by wave-wide uniformity and sibling-lane statements (§4, O-1, O-2).
- Sibling-language artifacts (.cabol/.clog/.karda/.pascard bytes) — outside this per-artifact verdict; I read only their LIMITATIONS/VERIFICATION sections as unit companions and did not hash or parse them.
- catalogue tables under the corpus root beyond the pinned Scala file and LICENSE; corpus manifests (`pins.lock.json` etc.) not re-derived — the ask's provenance was verified against the local snapshot bytes instead.
- STATUS.md and campaign.lock.json — never opened (§0).
- Translator self-report — absent from the repo by design; not requested, not reconstructed (§0 bias control).

## 11. Verdict restatement

**ACCEPT**, to be recorded by the controller as **accepted-pending-route** with **a6_confirmed = true** (rubric §2/§5; A5/A6 satisfied). Zero blocking findings in all six classes; O-1..O-7 are observations, with O-1/O-2 requiring a wave-wide controller ruling and no revise round for this artifact. The artifact must not be weakened to satisfy the pre-lock route.

# VERDICT: REVISE — CU-144-plutus-apps-use-case-multisig × adabasic (W1 re-review round 2 of max 2, FINAL)

- reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan`, Z.AI individual coding plan, the session model), fresh context — interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04 16:00 UTC; after the reset reviews return to Qwen unless the user directs otherwise). Review-round date per dispatch identity: 2026-09-22 (session executed 2026-09-24 host time; stated so the record is exact). Reviewer is not the author (plan I-6/L-5); the translator's self-report is not in the repo, was not requested, and was not reconstructed (plan §9 bias control) — SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as claims and credited as nothing.
- **Dossier provenance note (controller reconciliation required):** this dossier directory already contained `REVIEW.md` (sha256 `5fe9fadad66679019dca096ea52130c14fefc527fdf9df6f21d22e2e013e7400`) and `SHA256SUMS` (sha256 `cced58372bfca67ae211acc23b371a56196f94def7d1f7c4588691cfe019a5bc`), whose header (lines 1-11, the only part I read) stamps "reviewer: qwen3.8-max … session executed 2026-09-24" — i.e. claiming a Qwen execution *after* the recorded 2026-09-23 quota exhaustion, contrary to the workspace law that dossiers from this window name GLM-5.3-Flash and reviewer provenance must never be misstated. Per my dispatch I replaced both files with this review under my identity; the two hashes are pinned in my `SHA256SUMS` as "replaced pre-existing files" so nothing is silently lost. I deliberately did not read the replaced review's findings body; none of its content informs this verdict. The same stamp pattern exists in sibling r2 dossiers from the interrupted batch (e.g. `w1-r2/CU-154-plutus-apps-use-case-vesting-adabasic/REVIEW.md:3`; the live-batch dossiers, e.g. `w1-r2/CU-030-cardano-foundation-template-simple-trans-adabasic/REVIEW.md:10`, correctly name GLM-5.3-Flash).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists (`git show -s --format='%h %ci %s'` → `2c2700dcc 2026-09-18 20:58:26 +0900 review(stage0): accept finite R4 exit correction`, my run). Route-drift check `git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/adabasic` → **empty** (my run), so the parse route I exercised is byte-identical to the base-commit route.
- repo HEAD at review time: `fccd5ef18fd99835c4a56497da0551b9ca217d13` ("corpus-idiomatic: W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run" — my `git rev-parse HEAD`), branch `integration/corpus-idiomatic-translation-20260917`. Unit directory clean (`git status --porcelain examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/` → empty, my run); working-tree artifact bytes = committed bytes at `fccd5ef18` (`git show fccd5ef18:<artifact> | shasum -a 256` → `c9ab91b6…`, my run).
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.abas`, 53 lines + trailing newline, sha256 `c9ab91b6b6241ec99d403981a7a11cf2831673f299936519f1d7381d95bf17cc` — **my own `shasum -a 256`; equals the dispatch value and the re-stamped `coverage.jsonl` row `artifact_sha256`.**
- corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/MultiSig.hs`, read **IN FULL this session** (100 lines by my `wc -l` and Read; prior-round dossiers say "101 lines" — an immaterial counting difference I note for exactness), sha256 `648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6` — **my own `shasum -a 256`; equals the dispatch value, artifact header :6, SOURCE.md:9, and the `units.jsonl`/`catalogue-map.jsonl` CC-0144 rows.** Corpus code never executed; read and hashed only.
- write-set law honored: my only writes are this `REVIEW.md` and `SHA256SUMS` inside my dossier directory. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created, modified, or staged — ledgers were read-only parsed where cited. No `src/`, `test/`, `Makefile`, `examples/` edit, no FAMILY-CONTRACT-COVERAGE.md / LANGUAGE-READINESS.md / locked-surface-migration file touched. The artifact and its unit directory were not modified. No `dune build`, no `make`, no branch switch. Corpus code never executed.

## 0. Round-1 correction verification (the dispatch's FIRST task) — ALL FOUR APPLIED EXACTLY

Round-1 baseline: `reviews/w1-r1/CU-144-plutus-apps-use-case-multisig-adabasic/REVIEW.md` pinned the round-1 artifact at sha256 `9e0a133d07e99414b6eac1e92a45da92465aedade28acfe4c35d9d28771c9e0d`; its own `SHA256SUMS:8` pins the same. My verification that these are the pre-revision bytes: `git show 6697c680e:<artifact> | shasum -a 256` → `9e0a133d…` (the authoring commit). Diff of pinned round-1 bytes → revised bytes (`git diff 6697c680e fccd5ef18 -- <artifact>`), my run:

```diff
-' date: 2026-09-22
-' lane: w1-cc-0144-adabasic
+' date: 2026-09-23
+' lane: w1-cu-144-adabasic
-CONTRACT PlutusAppsMultiSig
+CONTRACT FamilyMultiSig
```

That is the **complete** artifact diff — exactly the three single-token corrections, nothing else. Line 23 remains `TARGET PlutusV3`; lines 25-53 (validator body, rationale comments, REJECT) are untouched; line count unchanged (53).

| Round-1 finding | Ordered correction | Applied? | Evidence (my runs/reads) |
|---|---|---|---|
| F-1 (class 5) lane token | `.abas:11` → `' lane: w1-cu-144-adabasic` | **YES, exact** | artifact :11; equals the `coverage.jsonl` row `"lane": "w1-cu-144-adabasic"` and ABA-24(2)'s unit-based form |
| F-2 (class 5) date | `.abas:10` → `' date: 2026-09-23` | **YES, exact** | artifact :10; equals SOURCE.md:12, VERIFICATION.md:3, coverage row `"date": "2026-09-23"` |
| F-3 (class 3) contract name | `.abas:22` → `CONTRACT FamilyMultiSig` | **YES, exact** | artifact :22; see §3 census |
| correction 4 (companion) | `LIMITATIONS.md:15` updated in place to record the adjudicated re-spell | **YES, exact** | bullet now reads "Contract name `FamilyMultiSig` per round-1 reviewer adjudication (F-3; ABA-17 literal Family shape; CU-112 r1→r2 rename precedent); the CU-148 `PlutusApps*` naming ruling is in conflict and is referred to controller cross-unit reconciliation." — the round-1 suggested text (`git diff 6697c680e fccd5ef18 -- …/LIMITATIONS.md`, my run). SOURCE.md is byte-identical to its r1 pin (`37eb1871…` then and now) — correctly untouched. |

The controller also re-ran and re-stamped the mechanical gate on the corrected bytes (coverage row: `artifact_sha256 = c9ab91b6…`, `parse_exit = 1`, `parse_state = parse-rejected-route-prelock`, `review = REVISE (W1 round 1) — corrections applied; round-2 re-review queued`, `revision = w1-r1-revise (2026-09-23)`), and VERIFICATION.md is re-dated "(regenerated after W1 revise round 1)" (:3). **But the round-1 correction-4 rationale is only partially satisfied in the companion file — see R2-1 (§4).**

## 1. Fidelity (blocking) — PASS, zero findings

Corpus source read in full this session; leg-by-leg trace against the artifact and LIMITATIONS (all line citations verified against my own read of `MultiSig.hs`):

| Source leg | Lines (MultiSig.hs) | Disposition | Recorded |
|---|---|---|---|
| Parameters `MultiSig{signatories :: [PaymentPubKeyHash], minNumSignatures :: Integer}`, `makeLift` | :46-56 (:56) | stay parameters; no consumable relocation (round-1 adjudication upheld: nothing on the locked surface could consume a relocated list or threshold — ABA-08 exposes only `Ctx.Signers`/`Ctx.ValidityStart`) | artifact :15-16, :37-38; LIMITATIONS bullet :11 |
| On-chain rule `present = length (filter (V2.txSignedBy … . unPaymentPubKeyHash) signatories)`; accept ⇔ `present >= minNumSignatures` | :63-65 | inexpressible on locked surface → fail-closed `REJECT` (artifact :51); rule described exactly in rationale :28-34 | LIMITATIONS bullet :9 (cites :62-65 ✓); artifact :36-44 |
| `traceIfFalse "not enough signatures"` | :65 | no trace spelling on locked surface; subsumed by the single REJECT message | LIMITATIONS bullet :14; artifact :32 |
| Datum `()` / redeemer `()` (`ValidatorTypes` instance) | :67-69 | "nothing to decode and no CASE to spell" (artifact :33-34) — accurate; no DIM/SELECT CASE, correctly | artifact :33-34 |
| Off-chain `contract = selectList [lock, unlock] >> contract` (:58-59); `lock` :80-86; `unlock` :90-100 | dropped: client tx-builder code, no on-chain counterpart | LIMITATIONS bullet :13 (cites :80-100 ✓); artifact :18-20 |
| Docstring invariant "should not exceed @length signatories@" | :51-52 | comment-only in the source; no strengthening here | examined, cleared (for a reject-all adabasic artifact no enforcement divergence can exist) |

- **Purpose never swapped (A9):** source is a V2 spending validator (`spendUtxosFromTheScript` :95, `mustPayToTheScriptWithDatumInTx` :83); header `purpose: spending` (:8) = SOURCE.md:20 = catalogue/units rows; single-purpose source, no dual-purpose gap.
- **Inexpressibility is real:** the threshold leg needs list traversal + counting + comparison against a parameter count — no loop (ABA-13, my read: "There is no loop on the locked surface"), context exposes exactly `Ctx.Signers`/`Ctx.ValidityStart` (ABA-08, my read), boolean AND/OR unattested (ABA-20 table row "Boolean `AND`/`OR` combinations (threshold logic) … Gap", my read), and any fixed enumeration would need key-hash literals with no sanctioned spelling (ABA-20 constants row: "Open decision, FAM-2"; ABA-16).
- **Posture is the correct ABA-22 rung (b)** ("When the whole policy is inexpressible, reject-all is a permitted posture" — my read of ABA-22), with the **net acceptance relation stated and directionally correct**: LIMITATIONS :10 "strictly stronger than the source; the artifact rejects every transaction, the source accepts when at least minNumSignatures configured signatories signed" — matches the source I read; artifact :46-50 states the same.
- **No silent simplification:** every dropped leg has a LIMITATIONS entry; every citation I checked lands on the claimed lines.

## 2. Surface legality (blocking) — PASS, zero findings; A6 sanction confirmed form-by-form

Locked fixture `test/family/locked_fc01/family_vesting_claim.abas` read this session (15 lines); sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (my `shasum`). Form inventory with sanction (all rule texts read directly this session):

| Artifact form (lines) | Sanction (my read) |
|---|---|
| `'`-comment provenance block (1-12) + description (14-20) + rationale (28-50) | fixture comment form (:9); ABA-02 ("The only comment forms on the locked surface are apostrophe and `REM`" — LD-A3 as quoted by ABA-02; header keys are "campaign metadata convention … not language syntax") |
| `CONTRACT …` / `END CONTRACT` (22, 53) | fixture :1,:15; ABA-01 skeleton (no `USES` — CU-032 accepted precedent; ABA-24(3) relocation correctly declined and disclosed at LIMITATIONS :11) |
| `TARGET PlutusV3` (23) | fixture :2; ABA-03 DO ("DON'T: the pre-lock spelling `TARGET Cardano.PlutusV3`") |
| `VALIDATOR Unlock` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (25/26/52) | fixture :5-6,:14; ABA-04; four-space indent (my python audit: all statement indents multiples of 4) |
| `REJECT "n-of-m signature threshold cannot be verified on this surface"` (51) | ABA-06 (quoted message, no numeric code, no `REQUIRE … ELSE`; DO form `REJECT "unknown vault action"`, LD-A4 supplemental `REJECT "refund is unavailable"`); ABA-22 rung (b) DO ladder |
| Absent: `USES`, `DIM`, `SELECT CASE`, `REQUIRE`, `ACCEPT` | none needed — unit datum/redeemer, single terminating REJECT (ABA-05; no fall-off) |

- **Mechanical hygiene scan (my python run):** ASCII-only ✓; 53 lines + trailing newline ✓; 0 tabs; 0 trailing-whitespace lines; no forbidden token on any code line — the only fixed-string hits were `'AND'` at :41 (inside an apostrophe comment: "no AND/OR combination") and `'OR '` at :25 (substring of `VALIDATOR `). No `WITH`/`MATCH`/`WHEN`/`TRANSACTION_*`/`FOR EACH`/`WHILE`/`SUM`/`CONST`/`TYPE`/`ENUM`/`IMPORT`/`REQUIRE…ELSE`/`_`-continuation/`OCCURS`/`PERFORM`/`EVALUATE`/`*>`/`HEADER`; no context access at all, so no invented `Ctx.*` field (ABA-08).
- **No cross-language leakage, no pseudo-imports, no embedded UPLC (A7);** the artifact is a locked-surface artifact rejected by the pre-lock route — the expected A6 posture, not an old-register form that parses clean.
- Phase 8 authority: my tag-strip extraction of `PHASE8-DESIGN-ACTIONS.html` confirms the LD-A3/LD-A4 AdaBasic design-action rows exist ("LD-A3 AdaBasic The boundary uses English-like declarations; policy uses typed BASIC expressions", "LD-A4 AdaBasic ELSE is optional; END IF stays mandatory"); the specific comment-form and `REJECT`-example sanction texts I rely on are quoted inside the style guide's ABA-02/ABA-06 entries, which I read directly — tier-1 style guide + fixture are sufficient sanction.

## 3. Idiomaticity (quality) — PASS, zero findings (round-1 F-3 resolved)

- `CONTRACT FamilyMultiSig` (:22) matches ABA-17's literal `Family<Unit><Phrase>` shape (rule text my read: "Name shapes follow the fixture. `CONTRACT Family<Unit><Phrase>` in PascalCase"). **My census runs:** `grep -h "^CONTRACT" examples/family/contracts/FC0*/adabasic/*.abas` → 13/13 `Family*` (including the multisig canonical `FamilyMultisigThreshold`); `grep -h "^CONTRACT" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` → `FamilyMultiSig` is **unique** (no collision), and the only remaining non-`Family` outlier in the corpus is `PlutusAppsPubKey` (CU-148 — the conflict LIMITATIONS :15 refers to controller reconciliation; CU-154 was renamed `FamilyPlutusAppsVesting` in the same sweep, my census).
- REJECT message remains the ABA-22-prescribed CU-017 "cannot be verified" family (round-1 uncertainty 3 upheld); layout/comments match the fixture and the accepted CU-032/CU-017 exemplar voice; keywords UPPERCASE; one statement per line.

## 4. Honesty (blocking) — ONE FINDING (R2-1); everything else true as far as I can test

- **VERIFICATION.md adabasic block (:11-14) is not fabricated:** command target, exit 1, `parse-rejected-route-prelock`, and the first diagnostic line match my independent run **byte-for-byte** (§6) and the coverage row.
- **All source citations verified** against my full read: :62-65 threshold ✓, :80-100 endpoints ✓, :95 `spendUtxosFromTheScript` (SOURCE.md:38) ✓, :67-69 unit datum/redeemer ✓, :65 trace message ✓, :46-56 parameters ✓.
- **Artifact prose checked sentence-by-sentence against the source:** parameterization (:15-16, :37-38), accept-exactly-when (:17, :31-32), `V2.txSignedBy` over `TxInfo.signatories` with `Ctx.Signers` as "that same projection" (ABA-08/LD-A3 ✓), trace (:32), unit datum/redeemer (:33-34), inexpressibility grounds (:36-44 — every clause maps to ABA-13/ABA-08/ABA-20/ABA-16 as read), 1-of-m weakening refusal (:42-44 — a single-datum-key form would accept spends the source rejects for `minNumSignatures ≥ 2`; correct), net relation (:46-50). No overstatement found in the artifact.
- **All round-1 lane uncertainties now adjudicated and recorded:** item 1 (no USES/DIM) upheld — bullet :11; item 2 (name) overruled — bullet :15 records the re-spell; item 3 (message family) upheld. VERIFICATION and coverage rows honest.
- **R2-1 (class-4 residue, blocking under ABA-21's closing law → REVISE with one exact final correction):** `LIMITATIONS.md:18`, item 2 of the "Lane uncertainties for the reviewer:" paragraph, still reads in the present tense: *"Contract name follows the same-repo sibling CU-148 (PlutusAppsPubKey) rather than ABA-17's Family<Unit><Phrase>; reviewer may re-spell to FamilyMultiSig."* The artifact's own bytes (`CONTRACT FamilyMultiSig`, :22) contradict the main clause, and :15 records the supersession. ABA-21's closing law (my read, `sections/adabasic.md`, ABA-21 final sentence): **"When a recorded choice is superseded, update its LIMITATIONS entry in place — a stale justification contradicted by the artifact's own bytes is a review-blocking honesty defect (t17-r3 B-1), even when it under-claims."** Round-1's correction-4 rationale said exactly this: "the revise lane must not leave 'follows sibling CU-148 precedent' standing next to a `Family*` name." The ordered :15 edit was applied, but this second standing instance of the same superseded justification was not touched. The campaign's own round-2 practice enforced the identical rule on the identical paragraph type: CU-154's LIMITATIONS lane-uncertainties paragraph was rewritten in place to record its round-1 adjudication, and its r2 review verified "no standing use of the false citation remains" (`w1-r2/CU-154-…adabasic/REVIEW.md:60`, my grep-read). The residue is **not** fabricated or dishonest evidence — the operative bullets (:9-16) are all true as I tested them, which is why this is not a REJECT under the dispatch's final-round law ("REJECT for fabricated/dishonest evidence or an artifact that still cannot pass") but the exact last-round correction below.

**Exact correction R2-1 (companion file only; the artifact `.abas` bytes are FINAL and must not change):** in `examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/LIMITATIONS.md:18`, replace item 2 in place with the adjudicated record, e.g.:

> 2) Contract name: the round-1 draft followed the same-repo sibling CU-148 (`PlutusAppsPubKey`); round-1 review F-3 overruled that and the artifact now carries `FamilyMultiSig` per ABA-17 (CU-112 r1→r2 rename precedent) — see the bullet above; the CU-148 `PlutusApps*` conflict is referred to controller cross-unit reconciliation.

(A fuller CU-154-style rewrite of the whole paragraph into an adjudication record — noting that round-1 upheld uncertainties 1 and 3 — is equally acceptable; what is not acceptable is any sentence asserting in the present tense that the contract name follows CU-148 rather than ABA-17.) No re-parse gate is required for this correction: the artifact bytes do not change, so the logged parse evidence remains valid; the controller re-stamps the ledger note only.

## 5. License/provenance (blocking) — PASS, zero findings

Header field-by-field (`.abas:1-12`) against dispatch data, ledger rows (my read-only parses), and my own hashes:

| Field | Header value | Verdict |
|---|---|---|
| unit-id / corpus-row | CU-144-plutus-apps-use-case-multisig / CC-0144 | ✓ (`units.jsonl` row; catalogue `contract_id`) |
| source-repo / -commit / -path | IntersectMBO/plutus-apps / dbafa0ff…21a9a / plutus-use-cases/src/Plutus/Contracts/MultiSig.hs | ✓ (ledger rows; snapshot dir `dbafa0ffdc1b`; file exists — my full read) |
| source-sha256 | 648c2e67…baf3a6 | ✓ **my `shasum` matches** header, SOURCE.md:9, both ledger rows, dispatch |
| license | Apache-2.0 | ✓ — snapshot root `LICENSE` opens "Apache License / Version 2.0, January 2004" (my `head -3`); catalogue row `license = Apache-2.0`, `disposition = selected`. Not GPL/AGPL ⇒ A8 needs no user decision |
| purpose | spending | ✓ (A9; §1) |
| base-commit | 2c2700dcc… | ✓ (dispatch pin; commit exists — my `git show -s`; equals coverage `baseline_pin`) |
| date | 2026-09-23 | ✓ (F-2 corrected; = SOURCE.md:12, VERIFICATION.md:3, coverage row) |
| lane | w1-cu-144-adabasic | ✓ (F-1 corrected; ABA-24(2) unit-based form, matches coverage row) |
| reviewer | queued | ✓ **correct for this round** — ABA-24(1) (my read): "written `queued` by lanes and filled ONLY by the controller … after ACCEPT"; ABA-02's template marks the key "`<reviewer id, updated at acceptance>`". The artifact is through round 1 (REVISE) but not ACCEPTed, so `queued` is the honest, authority-conformant state; the round-1 reviewer id lives in the ledger (`review-log.jsonl` `w1-r1-CU-144-…-adabasic REVISE`, my read), which is exactly where the controller records it. Corroborated by campaign-wide practice (my census: `grep -h "^' reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` → **34 × bare `' reviewer: queued`**, no attested alternative spelling) and by sibling r2 rulings (`w1-r2/CU-030-…adabasic/REVIEW.md:223-230`; `w1-r2/CU-089-…adabasic/REVIEW.md:344`). Examined, not a finding. |

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced

My runs from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.abas
→ examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.abas:23:1: [ABAS-E2101] TARGET requires a dotted target name
→ EXIT=1

_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
→ test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
→ FIXTURE_EXIT=1
```

- The artifact diagnostic is **byte-identical** to VERIFICATION.md:14 and to the coverage row (`parse_exit = 1`, `parse-rejected-route-prelock`), and lands on line 23 = `TARGET PlutusV3` (my python line check) — the fixture-spelled locked form (fixture :2).
- The **control run** shows the same pre-lock route rejecting the locked fixture itself with the same diagnostic class at its own TARGET line — the nonzero exit is evidence of locked-surface usage, not an artifact defect (rubric §5). Route drift `2c2700dcc..HEAD -- src/adabasic` → empty (my run): the binary I used speaks the base-commit route.
- Binary freshness: no `dune build`/`make` (barred); `_build/install/default/bin/adabasic` is a symlink to `_build/default/src/adabasic/adabasic_main.exe` (my `ls -la`); it produced the exact logged diagnostic and the documented fixture-baseline behavior — **no stale-executable condition arose**, so no finding is recorded on that account.
- **A6 determination: confirmed (`a6_confirmed = true`)** — (a) every locked-surface form the artifact uses is fixture/Phase-8/style-guide sanctioned (§2), and (b) the parse failure is reproduced by me and logged. After the R2-1 companion edit (artifact bytes unchanged), the artifact is recordable as **accepted-pending-route**.

## 7. Checks run (all executed this session)

1. `shasum -a 256` artifact → `c9ab91b6…` (= dispatch, coverage row); corpus `MultiSig.hs` → `648c2e67…` (= dispatch, header :6, SOURCE.md:9, ledger rows); `wc -l` → 100 lines.
2. Round-1 pin verification: `git show 6697c680e:<artifact> | shasum -a 256` → `9e0a133d…` (= round-1 REVIEW.md :7 and its SHA256SUMS:8); `git show fccd5ef18:<artifact> | shasum -a 256` → `c9ab91b6…` (= working tree); `git diff 6697c680e fccd5ef18 -- <artifact>` → exactly the three token corrections; unit-dir `git diff --stat` r1→r2 (4 files: .abas, .pascard, LIMITATIONS.md, VERIFICATION.md); `git status --porcelain` unit dir → clean.
3. Full reads: corpus `MultiSig.hs` (100 lines), artifact (53), SOURCE.md, LIMITATIONS.md (adabasic section + r1→r2 diff), VERIFICATION.md, locked fixture, REVIEW-RUBRIC.md, w1-r1 REVIEW.md (in full) + its SHA256SUMS (pin lines), style-guide rule texts ABA-01/02/03/06/08/13/16-17/20/21/22/24 (sed/grep extracts) and the ABA-20 gap table.
4. Parse runs: artifact → `23:1 [ABAS-E2101]`, EXIT=1; fixture control → `2:1 [ABAS-E2101]`, FIXTURE_EXIT=1; fixture `shasum` → `964b9604…`.
5. Route/state: `git show -s 2c2700dcc` (2026-09-18); `git rev-parse HEAD` → `fccd5ef18`; `git diff --stat 2c2700dcc..HEAD -- src/adabasic` → empty; `ls -la _build/install/default/bin/adabasic` (symlink; no build run).
6. Naming censuses: `^CONTRACT` over FC00–FC07 adabasic (13/13 `Family*`) and over all corpus `.abas` (`FamilyMultiSig` unique; sole outlier `PlutusAppsPubKey`); `' reviewer:` over all corpus `.abas` (34 × bare `queued`).
7. Python hygiene/legality scan of the artifact (ASCII, tabs, trailing whitespace, indents, line 23/51 content, forbidden-token fixed strings) — CLEAN (two comment/substring false positives explained in §2).
8. Phase 8 `PHASE8-DESIGN-ACTIONS.html` python tag-strip — LD-A3/LD-A4 rows confirmed present.
9. Read-only ledger parses: `coverage.jsonl` .abas row (re-stamped hash/lane/date/gate/revision), `review-log.jsonl` CU-144 rows (w1-r1 REVISE rows; **no w1-r2 row exists yet** — correct pre-verdict state), `units.jsonl` + `catalogue-map.jsonl` CC-0144 rows (license/provenance/wave), snapshot `LICENSE` head.
10. Sibling precedent reads/greps: `w1-r2/CU-030-…adabasic/REVIEW.md` (reviewer-field ruling :223-230), `w1-r2/CU-089-…adabasic/REVIEW.md` (:344), `w1-r2/CU-154-…adabasic/REVIEW.md` (:3, :60, :245), `CU-154…/LIMITATIONS.md` adabasic section (in-place adjudication-rewrite precedent).
11. Pre-existing dossier files hashed before replacement (`5fe9fada…`, `cced5837…`) and pinned in my SHA256SUMS.

## 8. What I did NOT check

- The other four languages' gates in VERIFICATION.md (diagnostics read, not re-run — outside this cell's mandate); the sibling `.pascard` revision's correctness (own reviewer/lane).
- `scripts/test/family/check_locked_fc01_sources.py` drift gate — not run; I hashed the fixture directly.
- No `dune build`/`make`/tests (barred by the dispatch); binary freshness not independently established beyond the exact logged diagnostic plus the documented fixture-baseline behavior.
- Lane-process claims resting on the absent self-report ("Provenance verified by lane: yes"; "ask forbids parsers" as a description of the lane's work order) — untestable by design (bias control); nothing rests on them.
- The body of the replaced pre-existing r2 REVIEW.md (deliberately unread beyond its header — bias control and provenance quarantine; the controller reconciles it).
- Whether the W1 work orders supplied particular tokens (filled work orders are not in the repo).
- Plutus V2 library internals beyond the pinned source text (corpus read as policy text, never executed); semantic equivalence is my manual analysis of two policy texts, not a machine-checked proof.
- Whether any w1-r2 dossier other than the three sampled carries the qwen-stamped provenance pattern (I sampled CU-030/CU-089/CU-154; the controller should sweep the batch — see the provenance note in my header).

## 9. Findings summary

| id | class | severity | summary |
|---|---|---|---|
| R2-1 | 4 honesty (ABA-21 closing law) | blocking → **REVISE**, exact final correction | `LIMITATIONS.md:18` item 2 still asserts in the present tense that the contract name "follows the same-repo sibling CU-148 … rather than ABA-17's Family<Unit><Phrase>" — a superseded justification contradicted by the artifact's own `CONTRACT FamilyMultiSig` bytes (:22) and by :15's adjudication record; round-1 correction-4's rationale ("must not leave … standing next to a `Family*` name") and the CU-154 r2 in-place-rewrite precedent both require it updated in place. Exact replacement text in §4. Companion file only; artifact bytes final; no re-gate needed. |
| N-R2-1 | reviewer provenance (process) | controller note | The pre-existing r2 dossier files in this directory claimed reviewer qwen3.8-max executing 2026-09-24, after the recorded quota exhaustion; I replaced them (hashes pinned in SHA256SUMS) and name GLM-5.3-Flash here per the 2026-09-23 directive. Sibling dossiers from the interrupted batch (CU-154 confirmed) carry the same stamp — controller sweep advised. |
| N-R2-2 | 5 license/provenance | note (examined, cleared) | `' reviewer: queued` (:12) is the correct value pending the controller's post-ACCEPT fill — ABA-24(1)/ABA-02 template, 34× corpus census, sibling r2 rulings. |
| N-R2-3 | naming reconciliation | controller carry-over | CU-148 `PlutusAppsPubKey` remains the corpus' sole non-`Family*` contract name (my census); with CU-144 → `FamilyMultiSig` and CU-154 → `FamilyPlutusAppsVesting`, the cross-unit reconciliation referred to in LIMITATIONS :15 is now a single-unit decision. |

Round-1 corrections F-1/F-2/F-3 + companion bullet: **all applied exactly** (§0). Classes 1, 2, 3, 5, 6: zero findings. Class 4: one residual-staleness finding (R2-1) — repairable by one companion-file sentence; nothing fabricated, nothing dishonest, the artifact itself is correct and final. Per the dispatch's FINAL-round verdict law this is a `REVISE` with a specific exact last-round correction, not a REJECT. **a6_confirmed = true**; once R2-1 is applied, record the artifact as **accepted-pending-route**. Maximum 2 revise rounds (L-5): this is round 2 — after R2-1 lands, the artifact stands accepted-pending-route with no further revise opportunity and no further changes permitted to the `.abas` bytes.

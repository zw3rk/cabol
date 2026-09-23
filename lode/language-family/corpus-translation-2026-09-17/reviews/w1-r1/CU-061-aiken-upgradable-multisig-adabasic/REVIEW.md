# VERDICT: REVISE — CU-061-aiken-upgradable-multisig × adabasic (W1 round 1)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-22 (reviewer identity per dispatch; session executed 2026-09-23 host time)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: `git show -s` → 2026-09-18 20:58:26 +0900)
- repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts across 24 units…"), branch `integration/corpus-idiomatic-translation-20260917`; unit directory clean at HEAD (`git status --porcelain examples/…/CU-061-aiken-upgradable-multisig/` → empty, my run)
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.abas` sha256 `275641e72775e2c5751fffd9c71423a1bb746628ad5f4d350e3fba27e3e18247` — **verified by my own `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl:151 row**
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide sanctioned (§2 table), and the route parse failure is reproduced by me byte-for-byte and logged in VERIFICATION.md (§6). Per rubric §5 the artifact qualifies for `accepted-pending-route` **once the two header corrections below are applied**; the corrections touch only apostrophe comment lines 10–11 (single tokens, line count stays 107, line 77 stays `TARGET PlutusV3`), so this A6 confirmation carries over to the corrected bytes provided the policy body (lines 76–107) is not otherwise changed. The controller must re-run the mechanical gate on the corrected bytes and re-stamp coverage.jsonl with the new artifact sha256.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (`reviews/w1-r1/CU-061-aiken-upgradable-multisig-adabasic/`, created with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or locked-surface-migration file was created, modified, or staged; the artifact was not modified; no corpus code executed (corpus files read and hashed only); git used read-only (`show -s`, `log`, `status --porcelain`, `rev-parse`); no `dune build`/`make` run (the pre-existing `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).

## 0. Verdict in one paragraph

The policy body of this artifact is **correct as written**: a fully sanctioned locked-surface reject-all translation (ABA-22 rung b, the CU-017 DO ladder) of the Aiken upgradable-multisig validator's spending half, with the dual source purpose honestly recorded (spending rendered, minting recorded as a purpose gap — the dispatch's accept-if-honestly-recorded rule is met: I judge the recording, and it is accurate down to line level), every dropped source leg traceable to a LIMITATIONS entry with source citations I verified against my own full reads of `validators/multisig.ak`, `lib/upgradable-multisig/multisig/validation.ak`, `…/utils.ak`, and `…/types.ak`, and a parse gate I reproduced byte-for-byte (exit 1, `77:1 [ABAS-E2101]`). The verdict is REVISE **only** for two class-5 (license/provenance) header-data defects, identical to the campaign-wide pair the sibling CU-038-adabasic round-1 review recorded: the header lane id does not match coverage.jsonl and uses the CC-row-based pattern ABA-24(2) explicitly retires, and the header date contradicts the unit's own SOURCE.md, the ledger row, and the commit/mtime timeline. Both are one-token comment-line edits. No body change is requested; any body "correction" would be wrong.

### Exact corrections (rubric §2: cite the sanctioned form appealed to)

1. `CU-061-aiken-upgradable-multisig.abas:11` — replace `' lane: w1-cc-0061-adabasic` with `' lane: w1-cu-061-adabasic`.
   Authority: ABA-24(2) (`sections/adabasic.md:402-404`: "Lane ids are unit-based, `wave-<unit-slug>-adabasic`, **matching coverage.jsonl**; the pilot's CC-row-based `pilot-cc-NNNN-adabasic` header ids are retired (S-9)"); the coverage.jsonl row for this exact artifact records `"lane": "w1-cu-061-adabasic"` (my read of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:151`).
2. `CU-061-aiken-upgradable-multisig.abas:10` — replace `' date: 2026-09-22` with `' date: 2026-09-23`.
   Authority: the unit's own A1 records disagree with the header — SOURCE.md:12 ("**Translation date:** 2026-09-23") and coverage.jsonl:151 (`"date": "2026-09-23"`); and authoring cannot predate 2026-09-23: the W1-selection commit `d22c4a3d6` that created the unit is dated 2026-09-23 09:36:35 +0900, the artifact file mtime is 2026-09-23 12:30:44 +0900 (`stat -c '%y %n'`, my run), and the W1 authoring commit `6697c680e` is 2026-09-23 13:03:14 +0900 (`git show -s --format='%H %ci %s'`, my run).

Both edits keep the file at 107 lines, so line 77 remains `TARGET PlutusV3` and the logged diagnostic stays representative.

Do NOT change (examined and cleared — resist over-correction in the revise lane):

- Lowercase header key spellings (`unit-id:`, `corpus-row:`, `base-commit:`, `date:`, `lane:`, `purpose: spending/minting`) differ from ABA-02's illustrative template (`Unit-ID:`, `Corpus-Row:`, `Campaign-Base:`, `Translated:`, `Author-Lane:`, `Purpose:`), but ABA-02 itself says "The keys are campaign metadata convention … not language syntax" (`sections/adabasic.md:85-87`), the pilot r1-ACCEPTed artifacts use the identical lowercase spelling (CU-017 `.abas:1-12`, my read), LIMITATIONS:18 discloses the ask-override, and the controller's mechanical A1 gate passed these tokens (coverage.jsonl:151, `gate_verdict: OK`). Established accepted practice; not a finding.
- `USES MultisigDatumV1` stand-in, the `DIM … AS MultisigDatum` spelling, contract/validator names, the four-arm REJECT ladder, and all header/arm prose — sanctioned and accurate (§1–§3).
- The `CASE ELSE` arm — required for SELECT totality on this surface (ABA-12/LD-A4), disclosed as source-unreachable in LIMITATIONS:20 nuance (3) and in the arm comment (`.abas:100-103`).

## 1. Fidelity (blocking) — PASS, zero findings

Sources read **in full** this session (all four files; hashes are my own `shasum -a 256` runs):

- `…/repositories/Anastasia-Labs/aiken-upgradable-multisig/7cfc472dd011/validators/multisig.ak` (41 lines), sha256 `45810b16375f061ce00149257f167bf5de979e09363ea1ef0709d2edf4667667` — **matches the dispatch's expected value, the artifact header (:6), SOURCE.md:9, and the units.jsonl/catalogue-map.jsonl CC-0061 rows**.
- `lib/upgradable-multisig/multisig/validation.ak` (223 lines, sha256 `9b3b1379…`), `lib/upgradable-multisig/multisig/utils.ak` (98 lines, `d6fcc86f…`), `lib/upgradable-multisig/types.ak` (24 lines, `9b6a99de…`) — pinned in SHA256SUMS.

Leg-by-leg trace (source leg → lines → artifact/LIMITATIONS disposition). LIMITATIONS bullet numbers are the adabasic section's own order (LIMITATIONS.md:9-18); "nuance n" cites LIMITATIONS.md:20.

**Mint half — purpose gap (unwritable on this surface):**

| Source leg | Lines | Disposition | Recorded |
|---|---|---|---|
| `mint(r, own_policy, tx)` dispatch InitMultiSig/EndMultiSig | multisig.ak:12-19 | no minting purpose exists on the locked surface (ABA-20 row 1: only `SPENDING CONTEXT` sanctioned); mint executions reject at the purpose boundary | header :48-52; LIMITATIONS bullet 1 |
| Init: seed input at `input_index` | validation.ak:22-23 | inexpressible (no input indexing) | bullet 1; header :26-27 |
| Init: output at `output_index` with `Script(own_policy)` payment credential + inline datum | validation.ak:25-32 | inexpressible (no output access; no own-policy spelling) | bullets 1, 3, 5; header :22-25 |
| Init: token name `blake2b_256(cbor(input_output_ref))` | validation.ak:34 + utils.ak:90-98 | inexpressible (no hash/CBOR primitive, no computed name) | bullet 1; header :15-16, :26-27 |
| Init: mint exactly `[Pair(tkn, 1)]` under own policy | validation.ak:36-37 | inexpressible (no mint introspection) | bullets 1, 4; header :26-28 |
| Init: output holds quantity 1 of the token | validation.ak:38-39 | inexpressible (no value inspection) | bullet 4; header :28 |
| Init: `validate_multisig_datum` (threshold > 0, signers_nr ≥ threshold, all listed signers among signatories) | validation.ak:41-42 + utils.ak:23-54 | inexpressible (no list length, no membership scan over a datum list, no AND) | bullet 2; header :23-25 |
| End: every own-policy token minted at `-1` | validation.ak:52-57 | inexpressible (no mint introspection) | bullets 1, 4; header :28-29 |

**Spend half:**

| Source leg | Lines | Disposition | Recorded |
|---|---|---|---|
| `expect Some(d) = datum_option` | multisig.ak:27 | **expressed**: `DIM MultisigState AS MultisigDatum = Ctx.Datum` (`.abas:82`) — missing/malformed datum rejects at the DIM per ABA-07/LD-A3 | header :71-74; bullet 7 |
| redeemer match Sign/Update/Remove | multisig.ak:28-35 | **expressed** as `SELECT CASE REDEEMER` dispatch (`.abas:84-105`, ABA-12/LD-A4 shape); payloads `input_index`/`output_index` (types.ak:20-24) unbound — bare selection is the only sanctioned shape (ABA-20 row 2) and both payloads feed only gapped index lookups | header :22-46; bullets 3, 4 |
| Sign: `signed_within_threshold(datum, tx.extra_signatories)` | validation.ak:86 + utils.ak:56-81 | inexpressible: no loop, no list count/element access, no AND/OR (ABA-13, ABA-20); signers is a datum list so even 1-of-m cannot be spelled — arm REJECT (`.abas:89`) | bullet 2; header :52-56 |
| Sign: `out_credential == in_credential` | validation.ak:87 | inexpressible (no output access) | bullet 3 |
| Sign: `output_datum == datum` (decoded-record equality) | validation.ak:88-89 | inexpressible | bullet 3; header :32-33 "byte-identical" prose examined — see §4 note N-5 |
| Sign: output single own-policy token qty 1; input qty 1 of that name | validation.ak:91-95 | inexpressible | bullet 4; nuance (1) states the exact in/out asymmetry accurately |
| Sign: `in_funds - out_funds <= spending_limit` on datum fund | validation.ak:96-100 | inexpressible (no value access, no arithmetic) | bullet 4; header :34-35 |
| Update: `signed_within_threshold(datum, …)` over the **current** datum | validation.ak:146 | inexpressible — arm REJECT (`.abas:94`) | bullet 2; header :36 |
| Update: credential keep | validation.ak:147 | inexpressible | bullet 3; header :36-38 |
| Update: `fund_policy_id`/`fund_asset_name` frozen + `validate_multisig_datum(updated_datum, …)` | validation.ak:149-154 | inexpressible | bullets 2, 3; header :38-40 |
| Update: token continuity (out singleton qty 1; in qty 1) | validation.ak:156-160 | inexpressible | bullet 4 |
| Update: tail asset buckets unchanged; first (ada-assumed) amount non-decreasing | validation.ak:162-170 | inexpressible | bullet 4; header :40-41; nuance (2) accurately flags the first-entry-is-ada assumption |
| Remove: input at `input_index` is own UTxO (`own_ref == input_output_ref`, Script credential) | validation.ak:197-206 | inexpressible — arm REJECT (`.abas:99`) | bullets 3, 4; header :42-44 |
| Remove: `signed_within_threshold` | validation.ak:207 | inexpressible | bullet 2 |
| Remove: input holds exactly one own-policy token at qty 1 | validation.ak:209-211 | inexpressible | bullet 4; header :44-45 |
| Remove: mint burns exactly one own-policy token, amount `-1` | validation.ak:213-215 | inexpressible | bullet 4; header :45-46 |
| `else(_) { fail }` catch-all | multisig.ak:38-40 | `CASE ELSE` → `REJECT "unsupported redeemer"` (`.abas:100-104`) keeps the SELECT total; source-unreachable (exhaustive `when`) | nuance (3); header :100-103 comment |

- **No silent simplification.** Every dropped leg has a LIMITATIONS entry whose source citations I checked line-by-line against my own reads (utils.ak:56-81 ✓, validation.ak:91-100 ✓, validation.ak:162-170 ✓, types.ak:7-13 ✓, utils.ak:23-54 ✓). The header prose summaries of all five source arms (:22-46) are accurate, including the three self-flagged nuances.
- **Purpose never swapped** (A9): source is dual-purpose (mint multisig.ak:12-19 + spend :21-36); header carries `purpose: spending/minting` (`.abas:8`), matching SOURCE.md:20 and the units.jsonl CC-0061 note ("mint+spend state machine"). The spending half is rendered — the only sanctioned purpose (ABA-20 row 1) — and the mint half is recorded as a purpose gap "not a posture choice" (LIMITATIONS bullet 1). Per the dispatch rule I judge the recording, not the gap: the recording is complete and exact.
- **Posture is the ABA-22 rung (b) ladder, and rung (b) is the correct rung.** The expressible subset of every spend arm is **empty**: each source conjunct needs input/output indexing, credential/value/mint/datum inspection of outputs, list traversal or counting, or arithmetic — none sanctioned (ABA-08: context exposes only `Ctx.Signers`, `Ctx.ValidityStart`; ABA-13: no loop; ABA-20 table: no AND/OR, no value predicates, no functions). Rung (a) would degenerate to an unconditional ACCEPT, authorizing exactly the "unverified spends and state rotations" the artifact names (`.abas:60-61`); rung (b) fail-closed applies, and "when the whole policy is inexpressible, reject-all is a permitted posture" (ABA-22, `sections/adabasic.md:375-379`). The ladder matches the sanctioned DO exemplar exactly — CU-017 `.abas:48,57,63,65` (my read): one `REJECT "<arm> cannot be verified"` per inexpressible leg plus `CASE ELSE` → `REJECT "unsupported redeemer"`.
- **Net acceptance relation stated and correct** (ABA-22 hard requirement): LIMITATIONS bullet 8 — "strictly stronger than the source — the artifact accepts nothing; the source accepts qualifying init/end mints and sign/update/remove spends" — and header :61-64 to the same effect. ∅ ⊊ source-accepts and nothing source-rejected is accepted ⇒ strictly stronger. ✓
- **Precedent citations verified**: CU-144 fail-closed threshold posture — CU-144 `.abas:51` `REJECT "n-of-m signature threshold cannot be verified on this surface"` (my read); CU-084 own-policy-id gap — CU-084 `.abas:41` "no spelling for the script's own policy id" (my read). Both claims in LIMITATIONS bullets 2/5 are real.

## 2. Surface legality (blocking) — PASS, zero findings; A6 sanction confirmed form-by-form

Every form in the file, with its sanction (fixture = `test/family/locked_fc01/family_vesting_claim.abas`, sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — **re-verified by my own `shasum -a 256`**, matching the style-guide tier-1 claim; Phase 8 = `PHASE8-DESIGN-ACTIONS.html`, sha256 `454ed2ab…` in SHA256SUMS):

| Artifact form (lines) | Sanction |
|---|---|
| `'`-comment provenance block + prose rationale (1-74) | fixture comment form (`family_vesting_claim.abas:9`); ABA-02/ABA-18; LD-A3 ("comments start with apostrophe or REM") |
| `CONTRACT FamilyUpgradableMultisig` / `END CONTRACT` (76, 107) | fixture :1,:15; ABA-01 linear skeleton — order CONTRACT→TARGET→USES→validator→END CONTRACT ✓ |
| `TARGET PlutusV3` (77) | fixture :2; ABA-03 DO (dotted `Cardano.PlutusV3` is the DON'T) |
| `USES MultisigDatumV1` (78) | fixture :3 (`USES VestingDatumV1`); ABA-03 one-module-per-line; stand-in disclosed — see N-3 |
| `VALIDATOR Multisig` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (80, 81, 106) | fixture :5-6,:14; ABA-04; LD-A3 purpose-constrained context line |
| `DIM MultisigState AS MultisigDatum = Ctx.Datum` (82) | fixture :7 (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`); ABA-07; the `USES XV1` → `AS X` spelling is the fixture's own pattern |
| `SELECT CASE REDEEMER` / `CASE Sign` / `CASE Update` / `CASE Remove` / `CASE ELSE` / `END SELECT` (84-105) | LD-A4 supplemental example — my grep of the authority HTML found it verbatim (`SELECT CASE REDEEMER … CASE Else … REJECT "unsupported redeemer" … END SELECT`, PHASE8-DESIGN-ACTIONS.html lines ~753-763 of the text extraction); ABA-12 DO; "SELECT CASE keeps an explicit CASE ELSE when totality requires it" |
| `REJECT "…"` quoted-message ×4, no numeric codes (89, 94, 99, 104) | LD-A4 example; ABA-06 |
| bare `REDEEMER` selection only, no payload binding, no other `Ctx.*` access | ABA-20 row 2 ("Use only the LD-A4 shape"); ABA-08 (neither sanctioned projection is used, correctly — no expressible leg needs them) |

- **No invented syntax** (full-file read): no `WITH`, no `MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no `FOR EACH`/`WHILE`/`DO`/`SUM`, no in-file `TYPE`/`ENUM`/`CONST`, no `REQUIRE … ELSE`, no numeric `REJECT`, no `_` continuation, no invented context fields.
- **No cross-language leakage / no pseudo-imports / no embedded UPLC** (A7): apostrophe comments only; ASCII-only verified mechanically (python `decode('ascii')` + `grep '[^[:print:]]'` → clean); single locked surface throughout (ABA-19).
- **Route behavior judged as evidence, not defect**: the pre-lock route's first diagnostic lands on the fixture-sanctioned `TARGET PlutusV3` (line 77 verified by my python line check) — the rejection stems from the locked spelling the route predates (rubric §5; `sections/adabasic.md:29-33`: at base the route "rejects the locked fixture" itself; HARNESS.md baseline note :58-66). No weakening to the dotted pre-lock spelling is requested (ABA-03 DON'T).

## 3. Idiomaticity (quality) — PASS, zero findings

- Naming per ABA-17: `CONTRACT Family<Unit><Phrase>` = `FamilyUpgradableMultisig`; PascalCase role validator `Multisig`; short `Ctx`; PascalCase typed local `MultisigState`; PascalCase datum-field spellings in the schema note (`Signers`, `Threshold`, `FundPolicyId`, `FundAssetName`, `SpendingLimit`); keywords UPPERCASE.
- Layout per ABA-18 (mechanical audit, python, my run): ASCII-only; **no tabs, no trailing whitespace, every body line indented a multiple of four** (lines 76-107); one statement per line; trailing newline present; 107 lines.
- Reads like the accepted exemplars: same skeleton as the locked fixture, same reject-all ladder idiom as r1-ACCEPTed CU-017 (down to the "<arm> cannot be verified" / "unsupported redeemer" house message pattern that ABA-22's DO prescribes), per-arm source-trace comments citing the Aiken function names (`validate_sign`/`validate_update`/`validate_remove`) in the fixture's rationale-comment spirit (ABA-10).
- The header prose block (:14-74) is dense but is provenance/rationale commentary in the sanctioned comment form, carries the ABA-22 disclosures the rules require, and matches sibling practice (CU-017/CU-038 headers are the same shape); not a finding.

## 4. Honesty (blocking) — PASS, zero blocking findings; notes N-2/N-5

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited against reality (none credited as proof; the translator's self-report is not in the repo and was not requested or reconstructed):

- **VERIFICATION.md adabasic block is not fabricated**: my own gate run reproduced exit 1 and the first diagnostic string byte-for-byte (§6).
- **All source line-citations verified** against my full reads: utils.ak:56-81 (`has_enough_signers`+`signed_within_threshold`), utils.ak:23-54 (`validate_multisig_datum` — signers_nr ≥ threshold ∧ threshold > 0 ∧ all signed, exactly as the header :23-25 describes), validation.ak:91-100, validation.ak:162-170, types.ak:7-13 (schema-note shape matches `MultisigDatum` field-for-field; `PubKeyHash` = blake2b_224 verification-key hash → `PaymentKeyHash` is the locked-surface spelling per ABA-08's `LIST OF PaymentKeyHash`).
- **The three self-flagged fidelity nuances (LIMITATIONS:20) are accurate**: (1) Sign's in/out token asymmetry (output must hold *exactly one* own-policy token at qty 1, validation.ak:91-92; input checked only for qty 1 *of that name*, :94-95) — the nuance states precisely this; (2) Update's first-bucket-is-ada assumption (validation.ak:162-170 destructures the first dict pair with no ada proof) — header :41 says "first (assumed ada)"; (3) `CASE ELSE` unreachable in the source (multisig.ak:28-35 `when` is exhaustive over the three constructors) — arm comment :101-103 says exactly that.
- **Rule citations match** `sections/adabasic.md` as written: ABA-13/ABA-20 (no loop/list/AND-OR), ABA-08 (only `Ctx.Signers`/`Ctx.ValidityStart`), ABA-22 (net relation), ABA-24(1) (`reviewer: queued`).
- **"No schema products resolve at this base"** — verified: `grep -rn "VestingDatumV1\|MultisigDatumV1" src/ test/` → hits only in the locked fixture files themselves, none in `src/` (my run).
- **SOURCE.md adabasic section**: artifact path ✓ (file exists at that exact path, hash matches), purpose "spending/minting" ✓ (source arms), category/wave consistent with units.jsonl CC-0061. "Provenance verified by lane: yes" is a lane-process claim I **cannot** test (self-report absent by design); the underlying provenance facts are independently true (§5), so nothing rests on it.
- **N-2 (minor, non-blocking):** LIMITATIONS bullet 9 says "artifact is accepted-pending-route subject to controller verification". That status is conferred only by senior review (VERIFICATION.md's own preamble :5-7; `sections/adabasic.md:301-308`). The wording is hedged and anticipatory, claims no executed check and no conferred verdict, and the ledger correctly records `state: mechanical-gate-passed`, `review: queued (W1 round 1)` — a phrasing slip, not fake verification data. This review now supplies the actual A6 determination (§0, §6).
- **N-5 (examined, not a finding):** two prose compressions in the header were checked for overstatement and cleared: (a) "byte-identical inline datum" (:32-33, :87-88) for Sign's `output_datum == datum` (validation.ak:88-89) — the source compares decoded records; for this fixed-shape record over ledger-canonical Data the prose is a fair summary, LIMITATIONS bullet 3 says plainly "inline-datum equality", and the arm is REJECT regardless; (b) "the purpose constraint rejects mint executions, mirroring the source's else(_) fail catch-all" (:50-52) — an analogy for fail-closed purpose-boundary behavior, not a claim that the source routes mints to `else(_)`: the same header (:22-29) fully and accurately describes the mint arms, and :62-64 states the source accepts the qualifying mints. No reader can be misled by the unit's records.
- No overstated fidelity claim, no missing limitation, no fake verification data found.

## 5. License/provenance (blocking) — 2 findings (the REVISE drivers)

Header field-by-field (`.abas:1-12`) against the dispatch data, the catalogue/units ledger rows, the pinned snapshot, and my own hashes:

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-061-aiken-upgradable-multisig | ✓ (units.jsonl:135 `unit_id`) |
| corpus-row | CC-0061 | ✓ (dispatch + `contract_id`) |
| source-repo | Anastasia-Labs/aiken-upgradable-multisig | ✓ (ledger + `.corpus-provenance.json` `repository_url`) |
| source-commit | 7cfc472dd01116ad36526ba92ad5d40ff1474458 | ✓ (ledger + `.corpus-provenance.json` `commit_sha`) |
| source-path | validators/multisig.ak | ✓ (ledger `source.path`; file exists there; the boilerplate sibling `always-fails-validator.ak` is correctly not the subject) |
| source-sha256 | 45810b16…f4667667 | ✓ **my `shasum -a 256` of the corpus file matches** header, SOURCE.md:9, ledger, dispatch |
| license | Apache-2.0 | ✓ — `aiken.toml:5` at the pin self-declares `license = "Apache-2.0"` (my grep); no root LICENSE file at the pin (`.corpus-provenance.json` `"license_files": []`, my read); units.jsonl CC-0061 records the full history and the **explicit user license decision promoting the row 2026-09-23** ("directive 'all'"), matching W1-selection.md row #19 ("Promoted 2026-09-23 … Apache-2.0"). A8 clean: not GPL/AGPL, user decision recorded. |
| purpose | spending/minting | ✓ (A9: dual purpose preserved; spend rendered, mint gapped — §1) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ (dispatch pin; commit exists, my `git show -s`) |
| date | 2026-09-22 | **F-2 ✗** (see corrections) |
| lane | w1-cc-0061-adabasic | **F-1 ✗** (see corrections) |
| reviewer | queued | ✓ correct — this is round 1: `grep -c "CU-061" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → **0** (my run), and no prior CU-061-adabasic dossier existed under `reviews/` before I created mine (my `ls`). ABA-24(1): lanes write `queued`; only the controller fills it after ACCEPT. The dispatch's queued-plus-reviewer-id form applies only to artifacts already through an earlier round — not this one. |

- **F-1 (class 5, blocking → REVISE):** header lane `w1-cc-0061-adabasic` ≠ coverage.jsonl:151 `w1-cu-061-adabasic`, and is CC-row-based, the pattern ABA-24(2) retires (S-9). Evidence: `.abas:11`; my grep of the ledger row; `sections/adabasic.md:402-404`.
- **F-2 (class 5, blocking → REVISE):** header date `2026-09-22` contradicts SOURCE.md:12 ("Translation date: 2026-09-23"), coverage.jsonl:151 (`"date": "2026-09-23"`), and the authoring timeline (unit created by `d22c4a3d6` at 2026-09-23 09:36:35 +0900; artifact mtime 2026-09-23 12:30:44 +0900; committed 2026-09-23 13:03:14 +0900). Evidence: `.abas:10`.
- **N-1 (context for the controller, non-blocking for this cell):** both defects are **campaign-wide, not lane-specific**. My own census of all corpus `.abas` headers: every W1 artifact carries `w1-cc-NNNN-<lang>` (CU-001/021/022/025/026/030/031/037/038/039/040/042/061/086/089/111/117/144/154/164 …) while coverage.jsonl records `w1-cu-NNN-<lang>`; pilots show the retired `pilot-cc-0NNN-…` pattern (accepted pre-v1.1, when ABA-24 did not yet exist — ABA-24(2) cites exactly that census as S-9). The sibling review `reviews/w1-r1/CU-038-…-adabasic/REVIEW.md` (F-1/F-2/N-3, its 13-artifact sample explicitly includes CU-061) reached the same determination on the same evidence, and both lanes' LIMITATIONS say the token came from the dispatching ask verbatim (LIMITATIONS.md:18; the cabol section :44 flags it "for controller reconciliation"). The likely cause is the controller-filled `<LANE-ID>`/date in the dispatched work orders (WORK-ORDER-TEMPLATE.md leaves both as placeholders). Remedy choice (per-artifact fresh lanes vs one mechanical sweep + re-gate across W1) belongs to the controller; per L-5 I cannot prescribe resuming this lane, and per the ≤2-rounds law this is round 1.
- SOURCE.md carries the same A1 dataset correctly (row id, repo, pin, path, sha256, license, base commit, date, per-language artifact paths) — no SOURCE.md correction needed; it is the *artifact* that is out of line with it on date and lane.

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced

- My run, from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.abas
  → examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.abas:77:1: [ABAS-E2101] TARGET requires a dotted target name
  → EXIT=1
  ```
  Byte-identical to VERIFICATION.md's recorded command target, exit (1), mechanical state (`parse-rejected-route-prelock`), and first diagnostic line (VERIFICATION.md:11-14). Line 77 is `TARGET PlutusV3` (my python line check) — the fixture-spelled locked form, so the rejection is the pre-lock route meeting the locked surface, which rubric §5 and the dispatch define as **evidence, not a defect**. I did not treat the nonzero exit as a defect and did not demand any weakening.
- VERIFICATION.md carries command, exit, state, diagnostic, date (2026-09-23), and the surface-baseline pin `2c2700dcc…` (A5), plus the mechanical-parse-state-law preamble quoted consistently with HARNESS.md :58-62. Nothing unlogged; no failure hidden.
- **A6 determination: confirmed (a6_confirmed = true)** — (a) every locked-surface form the artifact uses is authority-sanctioned (§2 table), and (b) the parse failure is reproduced by me and logged. Both rubric-§5 conditions hold. With F-1/F-2 applied (comment-line-only), the artifact is recordable as **accepted-pending-route** after the controller re-gates the corrected bytes.

## 7. Checks run (all executed this session; commands verbatim or named)

1. `shasum -a 256` on the artifact and the corpus source `validators/multisig.ak` — both match the dispatch values (`275641e7…`, `45810b16…`).
2. Full reads: `validators/multisig.ak` (41 lines), `lib/upgradable-multisig/multisig/validation.ak` (223), `…/utils.ak` (98), `lib/upgradable-multisig/types.ak` (24), artifact `.abas` (107 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `sections/adabasic.md` (incl. v1.1), REVIEW-RUBRIC.md, locked fixture, CU-017 `.abas` (full), CU-144/CU-084 `.abas` (spot), sibling CU-038-adabasic REVIEW.md + SHA256SUMS (round-consistency reference).
3. `_build/install/default/bin/adabasic parse <artifact>; echo "EXIT=$?"` → diagnostic + `EXIT=1`.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…f649d9` (matches style-guide tier-1 claim).
5. grep over `PHASE8-DESIGN-ACTIONS.html` — found the LD-A4 `SELECT CASE REDEEMER … CASE ELSE REJECT "unsupported redeemer" END SELECT` supplemental example verbatim, the AdaBasic keyword list (CONTRACT/TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM/SELECT CASE/ACCEPT/REJECT), and LD-A3's "locked AdaBasic fixture is the normative spelling".
6. `grep -rn "VestingDatumV1\|MultisigDatumV1" src/ test/` → only fixture-file hits; **no schema product resolves at base**.
7. Read-only ledger reads: `coverage.jsonl:151-155` (all five CU-061 rows), `units.jsonl:135` + `catalogue-map.jsonl:61` (CC-0061 row incl. license history and 2026-09-23 user promotion), `review-log.jsonl` (`grep -c CU-061` → 0). No ledger written.
8. Corpus license evidence at pin: `.corpus-provenance.json` (`license_files: []`, `commit_sha` ✓), `aiken.toml:5` (`license = "Apache-2.0"`), `aiken.toml/aiken.lock` dependency pin `anastasia-labs/aiken-design-patterns v1.2.0` (not vendored in the snapshot — see §8), `ls validators/`.
9. Lane-token census: `grep -rn "lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` (all 30 `.abas` headers).
10. Timeline: `git show -s --format='%H %ci %s'` on `6697c680e`, `d22c4a3d6`, `e7d9a30f7`, `2c2700dcc`; `stat -c '%y %n'` on artifact + SOURCE.md; `git rev-parse HEAD`; `git status --porcelain` on the unit directory (clean).
11. python hygiene/indent audit of the artifact: ASCII-only ✓, 0 tabs, 0 trailing-whitespace lines, body indents all multiples of 4, trailing newline ✓, line count 107, line 77 = `TARGET PlutusV3`, lines 10-11 content confirmed.
12. `shasum -a 256` of SOURCE.md / LIMITATIONS.md / VERIFICATION.md / precedent artifacts / source helper modules / authorities / ledgers — pinned in SHA256SUMS.
13. `ls reviews/ reviews/w1-r1/ | grep CU-061` — no prior CU-061-adabasic review dossier existed (only my newly created one and the sibling -cabol cell).

## 8. What I did NOT check

- The other four languages' gates in VERIFICATION.md (cabol/clog/karda/pascard diagnostics were read but **not re-run** — outside this cell's mandate).
- `scripts/test/family/check_locked_fc01_sources.py` drift gate — not run; I verified the fixture's sha256 directly instead.
- No `dune build`/`make`/tests (barred by the dispatch); the parse gate used the pre-existing `_build/install/default/bin/adabasic` binary as prescribed. Binary freshness was not independently established beyond it producing the exact logged diagnostic — no stale-executable condition arose, so no finding was recorded on that account.
- Lane-process claims resting on the absent self-report ("Provenance verified by lane: yes"; "the unit directory already held the sibling PasCard lane's .pascard artifact when I wrote mine") — untestable by design (bias control); nothing rests on them.
- `singular_utxo_indexer` internals: `anastasia-labs/aiken-design-patterns v1.2.0` is pinned in aiken.toml/aiken.lock but **not vendored** in the snapshot; its spend contract (input at `input_index` resolves `own_ref`, output at `output_index` is the continuation) was read from call sites validation.ak:66-115, 126-186 only — the same caveat the karda lane disclosed. All legs depending on it are inexpressible here, so the adabasic disposition is unaffected.
- Aiken stdlib semantics (`dict.to_pairs`, `list.at`, `and{}` short-circuit sugar, `foldl2`) beyond their visible use — the source was read as policy text, not executed (corpus code is never executed).
- Semantic equivalence is my manual analysis of two policy texts, not a machine-checked proof (no compiler resolves the locked surface at base).
- The filled work order this lane received (not in the repo; only WORK-ORDER-TEMPLATE.md).

## 9. Findings summary

| id | class | severity | summary |
|---|---|---|---|
| F-1 | 5 license/provenance | blocking (REVISE) | header lane `w1-cc-0061-adabasic` ≠ coverage.jsonl:151 `w1-cu-061-adabasic`; CC-row pattern retired by ABA-24(2)/S-9 (`.abas:11`) — correct to `w1-cu-061-adabasic` |
| F-2 | 5 license/provenance | blocking (REVISE) | header date `2026-09-22` contradicts SOURCE.md:12, coverage.jsonl:151, and the commit/mtime timeline (`.abas:10`) — correct to `2026-09-23` |
| N-1 | 5 license/provenance | note | F-1/F-2 are campaign-wide across W1 (my 30-header census + the sibling CU-038-adabasic r1 review's independent sample); controller sweep + re-gate likely more efficient than per-artifact lane dispatches; remedy choice is the controller's |
| N-2 | 4 honesty | note | LIMITATIONS "accepted-pending-route subject to controller verification" phrasing — status is review-conferred (now supplied); hedged, no fake data |
| N-3 | 2 surface legality | note | `USES MultisigDatumV1` resolves to nothing at base (as does the fixture's own `VestingDatumV1`); disclosed stand-in consistent with accepted pilot practice (CU-017 `EscrowDatumV1`) — infrastructure gap, not an artifact defect |
| N-4 | 1 fidelity | note | header :50-52 "mirroring the source's else(_) fail catch-all" is an analogy for purpose-boundary fail-closed behavior; the same header describes the mint arms accurately (:22-29, :62-64) — examined, not misleading |
| N-5 | 4 honesty | note | "byte-identical inline datum" prose for Sign's decoded-record equality (validation.ak:88-89) — fair summary under canonical Data encoding, LIMITATIONS spells it plainly, arm is REJECT regardless — examined, not a finding |

Classes 1, 2, 3, 6: zero findings. Class 4: zero blocking findings. Class 5: F-1, F-2 ⇒ **REVISE** per rubric §2, with the exact two-line correction list in §0 and explicit do-not-change notes so the fresh revise lane cannot over-correct. Maximum 2 revise rounds (L-5): this was round 1. a6_confirmed = true; after the corrections are applied and the mechanical gate re-run on the corrected bytes, the artifact is recordable as **accepted-pending-route**.

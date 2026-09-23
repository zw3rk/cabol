# VERDICT: REVISE — CU-117-vesting-permissioned-oracle × adabasic (W1 round 1)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-22 (reviewer identity per dispatch; session executed 2026-09-23 host time)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic: W1
  authoring (T-19/T-12) — 120 artifacts across 24 units…"), branch
  `integration/corpus-idiomatic-translation-20260917` (my `git rev-parse HEAD`)
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.abas`
  sha256 `628d49841b513e4f74d625e9d8409f3510b6c4b586679277b396fb509792b45f` — **verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row (line 156)**
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned (§2 table), and the route parse failure is reproduced by me byte-for-byte and logged in
  VERIFICATION.md (§6). Per rubric §5 the artifact qualifies for `accepted-pending-route` **once the
  two header corrections below are applied**; both touch only apostrophe comment lines 10–11, so this
  A6 confirmation carries over to the corrected bytes provided the policy body (lines 57–89) is not
  otherwise changed.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w1-r1/CU-117-vesting-permissioned-oracle-adabasic/`, created with `mkdir -p`). No campaign
  ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`), `src/`, `test/`, `Makefile`, `examples/` file, or locked-surface
  migration file was created, modified, or staged; the artifact was not modified; no corpus code
  executed (corpus files read and hashed only); git used read-only (`log`, `rev-parse`, `status`); no
  `dune build`/`make` run (the pre-existing `_build/install/default/bin/adabasic` binary was invoked
  for the prescribed parse gate only).

## 0. Verdict in one paragraph

The policy body of this artifact is **correct as written**: a sanctioned locked-surface translation of
the OpShin `vesting_oracle_fee` spending validator whose Refund arm is fully faithful, whose Claim arm
keeps the two expressible legs (beneficiary signature, inclusive opshin deadline) and then fails closed
on the two inexpressible legs (fee scan, oracle reference-datum condition) per ABA-22 rung (b), with
every dropped leg recorded in LIMITATIONS, every source line-reference in the comments accurate against
my full read of the source, every testable companion claim verified (CU-017 convention, CU-111 lane
series, CU-112 `>=` precedent, opshin `contains`/`make_from` semantics read directly from the corpus's
own vendored opshin pin), and a parse gate I reproduced exactly. The verdict is REVISE **only** for two
class-5 (license/provenance) header-data defects, identical in kind to the campaign-wide pattern the
pilot-t17 review already flagged ("lane-id scheme mismatch confirmed") and the CU-038-adabasic round-1
review corrected: the header lane id does not match coverage.jsonl and uses the CC-row-based pattern
ABA-24(2) retires, and the header date contradicts SOURCE.md, the coverage row, and the commit
timeline. Both are one-token comment-line edits. No body change is requested; any body "correction"
would be wrong.

### Exact corrections (rubric §2: cite the sanctioned form appealed to)

1. `CU-117-vesting-permissioned-oracle.abas:11` — replace
   `' lane: w1-cc-0117-adabasic` with `' lane: w1-cu-117-adabasic`.
   Authority: ABA-24(2) (`sections/adabasic.md:398-404`: "Lane ids are unit-based,
   `wave-<unit-slug>-adabasic`, **matching coverage.jsonl**; the pilot's CC-row-based
   `pilot-cc-NNNN-adabasic` header ids are retired (S-9)"); the coverage.jsonl row for this exact
   artifact records `"lane": "w1-cu-117-adabasic"` (my read of
   `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:156`).
2. `CU-117-vesting-permissioned-oracle.abas:10` — replace
   `' date: 2026-09-22` with `' date: 2026-09-23`.
   Authority: the unit's own A1 records disagree with the header — SOURCE.md:12 ("**Translation
   date:** 2026-09-23") and the coverage.jsonl row (`"date": "2026-09-23"`, line 156); and authoring
   cannot predate 2026-09-23: the W1-selection commit `d22c4a3d6` that created the unit is dated
   2026-09-23 09:36:35 +0900, the artifact file mtime is Sep 23 12:27, and the W1 authoring commit
   `6697c680e` is 2026-09-23 13:03:14 +0900 (`git log --date=iso`, `ls -l`; my runs). The dispatch's
   `date 2026-09-22` is the *reviewer* identity date, not the translation date.

Both edits keep the file at 89 content lines, so line 58 remains `TARGET PlutusV3` and the logged
diagnostic stays representative; the controller should nonetheless re-run the mechanical gate on the
corrected bytes and re-stamp coverage.jsonl with the new artifact sha256.

Do NOT change (examined and cleared — resist over-correction in the revise lane):

- Lowercase header key spellings (`unit-id:`, `base-commit:`, `date:`, `lane:`, `purpose: spending`)
  differ from ABA-02's illustrative template (`Unit-ID:`, `Campaign-Base:`, `Translated:`,
  `Author-Lane:`, `Purpose: SPENDING`), but ABA-02 itself says "The keys are campaign metadata
  convention … not language syntax" (`sections/adabasic.md:85-86`), and the pilot r2-ACCEPTed
  artifacts use the identical lowercase spelling (CU-017 `.abas:1-12`, CU-112 `.abas:1-12`, my reads).
  Established accepted practice; not a finding.
- `USES VestingParamsV1` + `DIM VestingDatum AS VestingParams` (stripped type name) — the fixture's
  own pattern (`USES VestingDatumV1` → `AS VestingDatum`, fixture :3,:7) and the accepted CU-017
  convention (`USES EscrowDatumV1` :29 → `AS EscrowDatum` :35; pilot-r2 ACCEPT, review-log.jsonl:58).
- `CASE ClaimRedeemer` / `CASE RefundRedeemer` labels, the REJECT message wording, the kept-then-
  rejected expressible Claim legs, and the whole SELECT CASE skeleton (§1–§3).

## 1. Fidelity (blocking) — PASS, zero findings

Source read **in full** (95 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-apexpool/opshin-smart-contract-examples/686fa1a8fa2b/vesting_oracle_fee/vesting/contract.py`,
sha256 `d9c5f49170301048149b3e7cae3645645bec76dbc1b0b84f91cd22bf476b6f61` — **matches the dispatch's
expected value, the artifact header (:6), SOURCE.md:9, and the units.jsonl/catalogue-map.jsonl
CC-0117 rows** (my `shasum -a 256` and reads).

Leg-by-leg trace (source line → artifact/LIMITATIONS disposition):

| Source leg | Lines | Disposition | Recorded |
|---|---|---|---|
| `VestingParams` datum (source, beneficiary, fee_address, fee, deadline, limit) | :17-22 | schema stand-in `USES VestingParamsV1` + typed `DIM VestingDatum AS VestingParams = Ctx.Datum` (`.abas:59,65`); missing/malformed datum rejects at the DIM per LD-A3/ABA-07 | header :14-17, :63-64; LIMITATIONS bullet 5 (FeeAddress/Fee/Limit carried but unread) |
| `PublishParams` oracle datum (owner, deadline, info) | :25-36 | no mapping (no USES schema provides it; in-file TYPE is pre-lock, ABA-20); its only consumer is the inexpressible oracle leg | LIMITATIONS bullet 3; header :19-21, :43-46 |
| Redeemer union: ClaimRedeemer CONSTR_ID 0 / RefundRedeemer CONSTR_ID 1 | :39-48, :56, :92 | `SELECT CASE REDEEMER` with `CASE ClaimRedeemer` / `CASE RefundRedeemer` (`.abas:67-68,80`); constr ids are schema-owned, no positional access invented | header :17-19 |
| Claim: `datum.beneficiary in signatories` | :61-63 | **expressible**: `REQUIRE VestingDatum.Beneficiary IN Ctx.Signers` (`.abas:73`), policy order preserved (ABA-10) | header :24-26 |
| Claim: `contains(make_from(deadline), valid_range)` | :64-66 | **expressible**: `REQUIRE Ctx.ValidityStart >= VestingDatum.Deadline` (`.abas:74`) — the ABA-21-pinned INCLUSIVE opshin spelling (see below) | header :27-31; comment :69-72 |
| Claim: fee scan (output address credential-hash match + lovelace ≥ fee) | :70-78 | inexpressible: no output iteration (ABA-13), no output/value context projection (ABA-08), no value predicates (ABA-20); fail closed | LIMITATIONS bullet 1; header :38-42; comment :75-78 |
| Claim: oracle scan (reference input → resolved datum → `info > limit`) | :82-91 | inexpressible: no reference-input access, no PublishParams decode, strict comparison on unreadable fields; fail closed | LIMITATIONS bullet 2; header :43-46 |
| Claim: `REJECT` after expressible legs | — | ABA-22 rung (b): accepting a claim without fee/oracle verification "would pay out an unverified claim" (header :47-48) — correct rung; rung (a) here would be fail-open on value transfer | LIMITATIONS bullets 1-2, 4 |
| Refund: `datum.source in signatories` (no other condition) | :92-93 | **fully expressed**: `REQUIRE VestingDatum.Source IN Ctx.Signers` + `ACCEPT` (`.abas:83-84`); nothing added (source refund has no deadline) and nothing dropped | comment :81-82 |
| Else: `assert False, "Wrong redeemer"` | :94-95 | `CASE ELSE` + `REJECT "unsupported redeemer"` (`.abas:85-86`) — the LD-A4-sanctioned totality arm and house message | header :34-35 |

- **Deadline mapping verified twice.** (i) Authority pin: ABA-21 (`sections/adabasic.md:352-356`)
  pins opshin `contains(make_from(d), r)` as INCLUSIVE — spell `REQUIRE Ctx.ValidityStart >= …` —
  citing CU-112 `.abas:37`; I read CU-112's current artifact: line 37 is exactly
  `REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline`, and CU-112 is pilot-r2 ACCEPT
  (review-log.jsonl:72). (ii) Direct semantics: the corpus vendors opshin itself at
  `repositories/OpShin/opshin/870817746fec/opshin/ledger/interval.py` (the apexpool pin's
  `requirements.txt:1` says `opshin==0.14.0`; the vendored snapshot is the library source I could
  read): `make_from(d)` builds `[d, +∞]` **closed** at d ("including the given time", :99-105) and
  `contains(a, b)` returns True iff b is entirely contained in a (:79-84) — so the source check is
  exactly "the whole validity range lies at or after the deadline", matching the artifact header
  (:28-31) and the `>=` spelling on the effective lower bound F (LD-A3: closed t→t, open t→t+1 ms).
- **Known 1-ms open-bound nuance (context, not a finding):** on the *open* lower-bound class,
  F = L+1 accepts L = d−1 where opshin `contains` rejects (limit comparison fails at d > L). This
  slack is inherent to the ABA-21/LD-A3-effective-bound spelling pinned by the style guide ("pinned
  BY THE HELPER, never re-judged per cell"), was accepted in CU-112's record, is recorded by this
  unit's cardalog sibling (LIMITATIONS cardalog bullet 4), and is inert for ledger-emitted closed
  bounds. The artifact does not need its own re-derivation; noted for completeness.
- **No silent simplification.** Every dropped leg has a LIMITATIONS entry with accurate source lines;
  every line-reference in the artifact's comments (:17-22, :25-36, :39-48, :61-63, :64-66, :70-78,
  :82-91, :93, :94-95) checks out against my full read.
- **Purpose never swapped (A9):** the source defines one `validator(datum, redeemer, context)` — a
  spending validator; header carries `purpose: spending` (`.abas:8`); units.jsonl CC-0117 row has
  `"on_chain": true` with source path `vesting_oracle_fee/vesting/contract.py` (my read, line 141).
- **Row scoping (context):** the pinned repo directory also contains a sibling oracle script
  (`vesting_oracle_fee/oracle/contract.py`, my `find`); the row's source of record is
  `vesting/contract.py` only (dispatch; units.jsonl `source.path`), and W1-selection.md:71 records
  "the oracle publish path … is W5-adjacent and is not what earns the pick". The artifact's subject
  choice is the controller-pinned row subject; no ABA-23 disclosure duty arises (the row has an
  on-chain validator and it is the one translated).
- **Net acceptance relation stated and correct (ABA-22 hard requirement):** LIMITATIONS bullet 4 +
  header :50-55 — "strictly stronger than the source (accepts strictly fewer)". Verified analytically:
  artifact accepts exactly {source-signed refunds}; the source additionally accepts fee-paid,
  oracle-satisfied, deadline-passed, beneficiary-signed claims (a nonempty class), and the artifact's
  Claim arm accepts nothing (unconditional `REJECT` at `.abas:79` after the two REQUIREs). ∅ ⊊
  source-claim-set and refund relations identical ⇒ strictly stronger; the artifact never accepts a
  tx the source rejects ⇒ no fail-open, and value is never stranded (refund path lives).

## 2. Surface legality (blocking) — PASS, zero findings; A6 sanction confirmed form-by-form

Every form in the file, with its sanction:

| Artifact form (lines) | Sanction |
|---|---|
| `'`-comment provenance block + prose rationale (1-55) | fixture comment form (`family_vesting_claim.abas:9`); ABA-02/ABA-18; LD-A3 (my extraction of PHASE8-DESIGN-ACTIONS.html: "AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected") |
| `CONTRACT FamilyVestingOracleFee` / `END CONTRACT` (57,89) | fixture :1,:15; ABA-01; ABA-17 name shape `Family<Unit><Phrase>` (source dir `vesting_oracle_fee`) |
| `TARGET PlutusV3` (58) | fixture :2; ABA-03 DO; LD-A3 table (my extraction): "TARGET PlutusV3 — Select the versioned V3 ABI and standard context interface" |
| `USES VestingParamsV1` (59) | fixture :3 (`USES VestingDatumV1`); ABA-03 one-module-per-line; LD-A3: "USES … Resolve one module and its exported types" |
| `VALIDATOR Vesting` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (61,62,88) | fixture :5-6,:14; ABA-04; LD-A3 (purpose fixed by the SPENDING CONTEXT line; validator name has no ABI effect) |
| `DIM VestingDatum AS VestingParams = Ctx.Datum` (65) | fixture :7 pattern (`DIM ClaimDatum AS VestingDatum = Ctx.Datum` — stripped type name from `…V1` module); ABA-07; LD-A3: "DIM … AS … = … is the general typed-local form"; decode-failure semantics quoted in the comment (:63-64) match LD-A3 verbatim in substance ("Nothing, a malformed datum, an unresolved type … rejects at the DIM statement") |
| `SELECT CASE REDEEMER` / `CASE ClaimRedeemer` / `CASE RefundRedeemer` / `CASE ELSE` / `END SELECT` (67-87) | LD-A4 supplemental example — my extraction of the authority HTML found it verbatim: `SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund REJECT "refund is unavailable" CASE ELSE REJECT "unsupported redeemer" END SELECT`, plus "SELECT CASE keeps an explicit CASE ELSE when totality requires it"; ABA-12. Variant-name CASE labels follow the r2-ACCEPTed CU-017 (labels `CancelTrade`/`CompleteTrade`, my read of CU-017 `.abas:49,58`); bare `REDEEMER` selection only, no payload binding (ABA-20 row 2) |
| `REQUIRE VestingDatum.Beneficiary IN Ctx.Signers` / `…Source IN Ctx.Signers` (73,83) | fixture :10; ABA-15; LD-A3: "IN is the ordinary typed membership operator" |
| `REQUIRE Ctx.ValidityStart >= VestingDatum.Deadline` (74) | fixture :11; ABA-14; ABA-21 opshin pin (§1) |
| `REJECT "claim fee payment and oracle condition cannot be verified"` / `REJECT "unsupported redeemer"` (79,86) | ABA-06 quoted-message form; LD-A4 example messages; ABA-22 "<leg> cannot be verified" house pattern (CU-017 ladder, my read) |
| `ACCEPT` (84) | fixture :13; ABA-05 — every path terminates explicitly (Claim: REJECT; Refund: ACCEPT; ELSE: REJECT) |
| Field access via decoded local (`VestingDatum.Beneficiary/.Deadline/.Source`) | ABA-09; fixture :10-11 |

- **No invented syntax**: no `WITH`, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no
  `FOR EACH`/`WHILE`/`DO`/`SUM`, no in-file `TYPE`/`ENUM`/`CONST`, no `REQUIRE … ELSE`, no numeric
  REJECT, no line continuations, no `Ctx.*` projections beyond the three the fixture itself uses
  (`Datum`, `Signers`, `ValidityStart` — ABA-08). The pre-lock FC forms (FC05 `port.abas`:
  `TARGET Cardano.PlutusV3`, `TYPE … AS CONSTR`, `WITH … MATCH … WHEN AS`, `TRANSACTION_SIGNED_BY`,
  `VALUE_PAID_TO_AT_LEAST`; my read) are all correctly absent — fixture wins over FC where they
  conflict (`sections/adabasic.md:26-27`), and the artifact is single-surface throughout (ABA-19).
- **No cross-language leakage / no pseudo-imports / no embedded UPLC** (A7): full-file read;
  apostrophe comments only; no foreign syntax fragments.
- **`USES VestingParamsV1` stand-in**: `grep -rn "VestingParamsV1" src/` → 0 hits (my run), i.e. no
  schema product resolves it at this base — exactly as LIMITATIONS discloses ("provisioning of that
  schema module at verification is controller-owned"). Same posture as the fixture's own
  `VestingDatumV1` and the r2-ACCEPTed CU-017 `EscrowDatumV1`; a uniform, disclosed campaign
  infrastructure gap, not a fabrication by this lane.
- **Route behavior judged as evidence, not defect**: the pre-lock route's first diagnostic lands on
  the fixture-sanctioned `TARGET PlutusV3` (line 58 = `TARGET PlutusV3`, my python check) — the
  rejection stems from the locked spelling the route predates (rubric §5; `sections/adabasic.md:29-33`:
  at base the route "rejects the locked fixture" itself). No weakening to the dotted pre-lock spelling
  is requested (ABA-03 DON'T forbids it).

## 3. Idiomaticity (quality) — PASS, zero findings

- Naming per ABA-17: `CONTRACT FamilyVestingOracleFee` (Family+phrase, PascalCase); PascalCase role
  validator `Vesting`; short `Ctx`; PascalCase typed local `VestingDatum`; PascalCase datum fields
  (`Beneficiary`, `Deadline`, `Source` — source snake_case correctly uplifted); keywords UPPERCASE.
- Layout per ABA-18: mechanical audit (python, my run) found **no tabs, no trailing whitespace, every
  non-comment statement line indented a multiple of four** across the whole file; one statement per
  line; file ends with a newline; 89 content lines.
- Reads like the locked fixture and the accepted exemplars: same skeleton as
  `family_vesting_claim.abas`, the CU-017 REJECT-ladder idiom, per-arm source-trace comments with
  accurate `contract.py:NN-NN` citations (CU-037/CU-017 house style), and the ABA-22 "<leg> cannot be
  verified" message pattern.
- The single Claim-arm REJECT naming both inexpressible legs (instead of CU-017's one-per-arm) is the
  only shape difference, and it is forced: both legs live in one CASE arm and the first REJECT
  terminates control flow, so two sequential REJECTs are impossible; the message names both legs and
  LIMITATIONS records each separately with its own lines. The lane itself flagged this for the
  reviewer (LIMITATIONS "Lane uncertainties"); I rule it compliant — no rewrite requested.
- The header prose block (:14-55) is dense but is sanctioned-form commentary carrying exactly the
  ABA-21/ABA-22 disclosures the rules require, and matches sibling practice; not a finding.

## 4. Honesty (blocking) — PASS, zero blocking findings; two minor notes

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited (none credited as
proof; the translator's self-report is not in the repo and was not requested or reconstructed):

- VERIFICATION.md adabasic block is **not fabricated**: my own gate run reproduced exit 1, state
  `parse-rejected-route-prelock`, and the first diagnostic string byte-for-byte (§6).
- "Fee payment … the locked surface exposes none of these (ABA-08, ABA-13, ABA-20 value predicates)"
  — verified against `sections/adabasic.md:146-153,208-215,293` and the fixture (no output/value
  projection exists). ✓
- "Oracle condition … no USES schema provides it, and in-file type declarations are pre-lock
  (ABA-20)" — verified: ABA-20 row 4 (`sections/adabasic.md:291`); `grep -rn VestingParamsV1 src/`
  → 0 (a fortiori no PublishParams schema). ✓
- "The USES module name VestingParamsV1 follows the accepted CU-017 convention (EscrowDatumV1)" —
  verified: CU-017 `.abas:29` `USES EscrowDatumV1`, `.abas:35` `DIM EscrowState AS EscrowDatum`;
  CU-017 adabasic final verdict ACCEPT (pilot-r2, review-log.jsonl:58). ✓
- "CU-017's ladder used one REJECT per arm" — verified (CU-017 `.abas:48,57,63,65`). ✓
- "CU-112 precedent" for the `>=` family — verified (CU-112 `.abas:37`; pilot-r2 ACCEPT,
  review-log.jsonl:72). ✓
- "CU-111 uses the same w1-cc-NNNN series" — verified (CU-111 `.abas:11`
  `lane: w1-cc-0111-adabasic`). ✓
- "Datum fields FeeAddress/Fee/Limit are carried by the declared schema but read by no expressible
  statement" — verified: the artifact reads only `.Beneficiary`, `.Deadline`, `.Source`. ✓
- Net-relation sentence present and analytically correct (§1). ✓
- "License unknown — no SPDX identifier claimed" — header :7 and SOURCE.md:10 both say `unknown`;
  units.jsonl CC-0117 `"license": "unknown"`. No overclaim. ✓
- Provenance values (repo, pin, path, sha256, base commit) match the dispatch, the catalogue/units
  rows, and my independent hashes. ✓
- SOURCE.md category/wave ("Vesting / oracle / W1-candidate") matches units.jsonl CC-0117
  (`"category": "Vesting / oracle"`, `"wave": "W1-candidate"`, disposition selected). ✓
- **N-1 (minor, non-blocking):** LIMITATIONS bullet 6 says "expected accepted-pending-route at base
  2c2700dc per HARNESS.md". That status is conferred only by senior review (VERIFICATION.md's own
  preamble; `sections/adabasic.md:305-308`). The wording is hedged and anticipatory ("expected"),
  claims no executed check and no conferred verdict, and the ledger correctly records `state:
  mechanical-gate-passed`, `review: queued (W1 round 1)` — a phrasing slip, not fake verification
  data. This review now supplies the actual A6 determination (§0, §6).
- **N-2 (minor, non-blocking):** "date: 2026-09-22 and lane: w1-cc-0117-adabasic are taken verbatim
  from the ask" — the dispatched authoring ask is not in the repo, so the *provenance* of those
  tokens is untestable by design; the CU-111 sibling carrying the same series is consistent with it.
  Whatever their origin, ABA-24(2) binds the header to coverage.jsonl, so F-1/F-2 stand (§5).
  SOURCE.md "Provenance verified by lane: yes" is likewise an untestable lane-process claim; the
  underlying provenance facts are independently true, so nothing rests on it.

No overstated fidelity claim, no missing limitation, no fake verification data ⇒ no REJECT trigger.

## 5. License/provenance (blocking) — 2 findings (the REVISE drivers)

Header field-by-field (`.abas:1-12`) against the dispatch data, the catalogue/units/coverage rows,
and my own hashes:

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-117-vesting-permissioned-oracle | ✓ |
| corpus-row | CC-0117 | ✓ (dispatch + units.jsonl:141 `contract_id`) |
| source-repo | cardano-apexpool/opshin-smart-contract-examples | ✓ |
| source-commit | 686fa1a8fa2bb895400044f5a03e1df07d7022ce | ✓ (dispatch + units.jsonl `source.commit`) |
| source-path | vesting_oracle_fee/vesting/contract.py | ✓ |
| source-sha256 | d9c5f491…476b6f61 | ✓ **my shasum of the corpus file matches** |
| license | unknown | ✓ — recorded verbatim (dispatch: "license unknown"); A8 satisfied: units.jsonl CC-0117 reason field records "PROMOTED 2026-09-23: explicit user license decision (directive 'all' on the reported ruling list)" (commit `e7d9a30f7`, 2026-09-23 09:12 +0900, "license rulings applied (24 rows promoted per user directive)"; W1-selection.md:36,71,156-157). No GPL/AGPL concern; no SPDX invented. |
| purpose | spending | ✓ (A9; source is a spending validator) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ (dispatch pin; coverage row `baseline_pin`) |
| date | 2026-09-22 | **F-2 ✗** (see corrections) |
| lane | w1-cc-0117-adabasic | **F-1 ✗** (see corrections) |
| reviewer | queued | ✓ correct — this is round 1: `grep -c "CU-117" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → 0, and the only pre-existing CU-117 dossier under `reviews/` is the sibling `w1-r1/CU-117-vesting-permissioned-oracle-cardalog` (my `find`). ABA-24(1): lanes write `queued`; only the controller fills it after ACCEPT. |

- **F-1 (class 5, blocking → REVISE):** header lane `w1-cc-0117-adabasic` ≠ coverage.jsonl
  `w1-cu-117-adabasic`, and is CC-row-based, the pattern ABA-24(2) retires (S-9). Evidence:
  `.abas:11`; coverage.jsonl:156; `sections/adabasic.md:398-404`.
- **F-2 (class 5, blocking → REVISE):** header date `2026-09-22` contradicts SOURCE.md:12
  ("Translation date: 2026-09-23"), the coverage row (`"date": "2026-09-23"`), and the commit
  timeline (unit created by `d22c4a3d6` at 2026-09-23 09:36 +0900; artifact mtime Sep 23 12:27;
  committed by `6697c680e` at 2026-09-23 13:03 +0900). Evidence: `.abas:10`.
- **N-3 (context for the controller, non-blocking for this cell):** both defects are
  **campaign-wide, not lane-specific** — pilot-t17 already recorded "lane-id scheme mismatch
  confirmed" as a systemic finding (review-log.jsonl:78), the CU-111 sibling header carries the same
  `w1-cc-NNNN` / `2026-09-22` pair (my read), and the CU-038-adabasic round-1 review in this same
  w1-r1 series issued the identical two corrections. Remedy choice (per-artifact fresh lanes vs one
  mechanical sweep + re-gate across W1) belongs to the controller; per L-5 I cannot prescribe
  resuming this lane.
- SOURCE.md carries the same A1 dataset correctly (row id, repo, pin, path, sha256, license, base
  commit, date, per-language artifact paths) — no SOURCE.md correction needed beyond noting it is the
  *artifact* that is out of line with it on date. (The SOURCE.md karda section's "Purpose (source)"
  field contains a work-order sentence instead of a purpose token — a karda-cell concern outside this
  review's mandate, noted only so the controller sees it.)

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced

- My run, from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.abas
  → examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.abas:58:1: [ABAS-E2101] TARGET requires a dotted target name
  → EXIT=1
  ```
  Identical to VERIFICATION.md's recorded exit (1), mechanical state
  (`parse-rejected-route-prelock`), and first diagnostic line, and to the coverage.jsonl row's
  `diagnostic`/`parse_exit`/`parse_state`. Line 58 is `TARGET PlutusV3` (my check) — the
  fixture-spelled locked form (fixture :2), so the rejection is the pre-lock route meeting the locked
  surface: **evidence, not a defect** (rubric §5; HARNESS.md "Surface-baseline caveat": at base all
  five routes reject the locked fixture; adabasic's own baseline example is the same `[ABAS-E2101]`
  at `2:1`).
- VERIFICATION.md carries command, exit, state, diagnostic, date (2026-09-23, W1 authoring gate), and
  the surface-baseline pin `2c2700dcc…` (A5). Nothing unlogged; no failure hidden; the file's law
  preamble correctly reserves `accepted-pending-route` to senior review — supplied here.
- **A6 determination: confirmed** — (a) every locked-surface form is sanctioned (§2 table), and
  (b) the parse failure is reproduced by me and logged. Both rubric-§5 conditions hold.

## 7. Checks run (all executed this session; commands verbatim)

1. `shasum -a 256` on the artifact and the corpus source file — both match dispatch values.
2. Full reads: corpus source `contract.py` (95 lines), artifact `.abas` (89 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, `sections/adabasic.md` (incl. v1.1 ABA-21..24),
   REVIEW-RUBRIC.md, HARNESS.md, locked fixture (15 lines).
3. `_build/install/default/bin/adabasic parse <artifact>; echo EXIT=$?` → diagnostic + `EXIT=1`
   (byte-identical to the logged one).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the style-guide
   tier-1 claim).
5. python text extraction + grep over `PHASE8-DESIGN-ACTIONS.html` — found LD-A3 (fixture-normative
   table: TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM semantics, `IN`, `Ctx.ValidityStart` bound
   rules, comments), the LD-A4 `SELECT CASE REDEEMER … CASE ELSE … END SELECT` supplemental example
   verbatim, FAM-1 (one forward surface, no compatibility mode) and FAM-2 (identity literals; open
   AdaBasic spelling decision).
6. Read of the corpus-vendored opshin library
   `repositories/OpShin/opshin/870817746fec/opshin/ledger/interval.py:1-115` — `contains` (:79-84)
   and `make_from` (:99-105, closed at d) semantics directly verified; apexpool pin's
   `vesting_oracle_fee/requirements.txt:1` = `opshin==0.14.0` (noted; the vendored snapshot is the
   readable library source in the corpus).
7. Reads of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (CU-117 rows, all five languages,
   lines 156-160), `units.jsonl:141` + `catalogue-map.jsonl:117` (CC-0117 row), `review-log.jsonl`
   (`grep -c CU-117` → 0; CU-017 r1/r2 rows :11,:58; CU-112 r1/r2 rows :40,:72; pilot-t17 row :78).
   READ-ONLY — no ledger written.
8. Precedent artifact reads: CU-017 `.abas` (header :1-12, USES/DIM :29,:35, ladder :40-70),
   CU-112 `.abas` (header + `:37` the `>=` REQUIRE), CU-111 `.abas` header (lane series),
   FC05 + FC00 adabasic `port.abas` (pre-lock DON'T forms — all absent from the artifact).
9. `grep -rn "VestingParamsV1" src/ | wc -l` → 0 (no schema product resolves at base).
10. python whitespace/indent audit of the artifact: 0 violations; 89 content lines; trailing
    newline; line 58 = `TARGET PlutusV3`; line 74 = the `>=` REQUIRE.
11. `git log --date=iso -1` for `d22c4a3d6` (2026-09-23 09:36:35 +0900), `6697c680e` (2026-09-23
    13:03:14 +0900), `e7d9a30f7` (2026-09-23 09:12:00 +0900); `git rev-parse HEAD`;
    `git status --porcelain` on the unit directory (clean — artifact committed at HEAD);
    `ls -l` artifact mtime (Sep 23 12:27).
12. `grep -n "CU-117"` over `waves/W1-selection.md` (row :71 incl. license-promotion note, :29,:36,
    :156-159).
13. `ls`/`find` of `reviews/` and `reviews/w1-r1/` — no prior CU-117-adabasic review dossier
    (only the sibling cardalog one, another reviewer's cell).
14. `shasum -a 256` of SOURCE.md / LIMITATIONS.md / VERIFICATION.md / contract.py / interval.py /
    fixture / CU-017 / CU-112 / CU-111 artifacts (pinned in SHA256SUMS).

## 8. What I did NOT check

- The other four languages' gates in VERIFICATION.md (cabol/clog/karda/pascard diagnostics were read
  but **not re-run** — outside this cell's mandate).
- `scripts/test/family/check_locked_fc01_sources.py` drift gate — not run; I verified the fixture's
  sha256 directly instead.
- No `dune build`/`make`/tests (barred by the dispatch); the parse gate used the pre-existing
  `_build/install/default/bin/adabasic` binary as prescribed. Binary freshness was not independently
  established beyond it producing the exact logged diagnostic and the HARNESS.md baseline form.
- Whether the corpus's vendored `OpShin/opshin@870817746fec` is byte-identical to the `opshin==0.14.0`
  release the apexpool pin requires — I could not resolve a version tag from the snapshot; the
  interval-helper reading is corroborating evidence for the ABA-21 pin, which is the operative
  authority either way.
- Lane-process claims resting on the absent authoring ask/self-report ("taken verbatim from the ask",
  "Provenance verified by lane: yes") — untestable by design (bias control); flagged in §4 N-2.
- Semantic equivalence is my manual analysis of two policy texts plus a direct read of the opshin
  helper source, not a machine-checked proof (no compiler resolves the locked surface at base).
- The filled work order this lane received (not in the repo; only WORK-ORDER-TEMPLATE.md).

## 9. Findings summary

| id | class | severity | summary |
|---|---|---|---|
| F-1 | 5 license/provenance | blocking (REVISE) | header lane `w1-cc-0117-adabasic` ≠ coverage.jsonl `w1-cu-117-adabasic`; CC-row pattern retired by ABA-24(2)/S-9 (`.abas:11`) |
| F-2 | 5 license/provenance | blocking (REVISE) | header date `2026-09-22` contradicts SOURCE.md:12, coverage row, and the 2026-09-23 commit/mtime timeline (`.abas:10`) |
| N-1 | 4 honesty | note | "expected accepted-pending-route" phrased anticipatorily; status is review-conferred (now supplied); no fake data |
| N-2 | 4 honesty | note | "taken verbatim from the ask" untestable (ask absent); CU-111 sibling consistent with it; F-1/F-2 stand regardless |
| N-3 | 5 license/provenance | note | F-1/F-2 are the campaign-wide W1 pattern (pilot-t17 systemic finding; CU-111/CU-038 identical); controller sweep + re-gate likely more efficient than per-lane dispatches |
| N-4 | 2 surface legality | note | `USES VestingParamsV1` resolves to nothing at base (as does the fixture's own module); disclosed stand-in consistent with accepted pilot practice — infrastructure gap, not an artifact defect |
| N-5 | 1 fidelity | note | the ABA-21-pinned `>=` spelling carries a 1-ms open-lower-bound slack vs opshin `contains` (verified against the corpus's interval.py); inherited from the pinned mapping and CU-112's accepted record, inert for ledger-emitted closed bounds — recorded for completeness, no change requested |

Classes 1, 2, 3, 6: zero findings. Class 4: zero blocking findings. Class 5: F-1, F-2 ⇒
**REVISE** per rubric §2, with the exact two-line correction list in §0 and explicit do-not-change
notes so the fresh lane cannot over-correct. a6_confirmed = true (carries over to the corrected bytes
if the policy body is untouched). Maximum 2 revise rounds (L-5): this was round 1.

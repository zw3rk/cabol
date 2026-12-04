# VERDICT: REVISE — CU-038-cardano-foundation-template-upgradable-p × adabasic (W1 round 1)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-22 (reviewer identity per dispatch; session executed 2026-09-23 host time)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `6697c680e` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120
  artifacts across 24 units, unit docs assembled, mechanical gates run"), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.abas`
  sha256 `9acab2ab32cb275d8e015af4210633cd470af98cc2c32b6f47646f464875b54d` — **verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row**
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned (§2 below), and the route parse failure is reproduced by me and logged in
  VERIFICATION.md (§6 below). Per rubric §5 the artifact qualifies for `accepted-pending-route`
  **once the two header corrections below are applied**; the corrections touch only apostrophe
  comment lines 10–11, so this A6 confirmation carries over to the corrected bytes provided the
  policy body (lines 73–112) is not otherwise changed.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w1-r1/CU-038-cardano-foundation-template-upgradable-p-adabasic/`, created
  with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only
  (`log`, `rev-parse`, `status`); no builds run (the pre-existing `_build/install/default/bin/adabasic`
  binary was invoked for the prescribed parse gate only).

## 0. Verdict in one paragraph

The policy body of this artifact is **correct as written**: a fully sanctioned locked-surface
reject-all translation (ABA-22 rung b) of the Scalus upgradeable-proxy spending validator, with
every dropped source leg traceable and recorded, every source line-reference accurate, every
testable companion claim verified (including the CU-037 precedent and the Scalus `isSignedBy`
pin), and a parse gate I reproduced byte-for-byte. The verdict is REVISE **only** for two
class-5 (license/provenance) header-data defects: the header lane id does not match
coverage.jsonl and uses the CC-row-based pattern ABA-24(2) explicitly retires, and the header
date contradicts the unit's own SOURCE.md and ledger rows. Both are one-token comment-line
edits; both are campaign-wide across W1 (13-artifact sample), so the controller may prefer one
mechanical sweep + re-gate — but per L-5 this artifact's correction goes to a fresh lane with
these notes. No body change is requested; any body "correction" would be wrong.

### Exact corrections (rubric §2: cite the sanctioned form appealed to)

1. `CU-038-cardano-foundation-template-upgradable-p.abas:11` — replace
   `' lane: w1-cc-0038-adabasic` with `' lane: w1-cu-038-adabasic`.
   Authority: ABA-24(2) (`sections/adabasic.md:402-404`: "Lane ids are unit-based,
   `wave-<unit-slug>-adabasic`, **matching coverage.jsonl**; the pilot's CC-row-based
   `pilot-cc-NNNN-adabasic` header ids are retired (S-9)"); the coverage.jsonl row for this exact
   artifact records `"lane": "w1-cu-038-adabasic"` (my read of
   `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`).
2. `CU-038-cardano-foundation-template-upgradable-p.abas:10` — replace
   `' date: 2026-09-22` with `' date: 2026-09-23`.
   Authority: the unit's own A1 records disagree with the header — SOURCE.md:12
   ("**Translation date:** 2026-09-23") and the coverage.jsonl row (`"date": "2026-09-23"`);
   and authoring cannot predate 2026-09-23: the W1-selection commit `d22c4a3d6` that created the
   unit is dated 2026-09-23 09:36:35 +0900, the artifact file mtime is Sep 23 10:45, and the W1
   authoring commit `6697c680e` is 2026-09-23 13:03:14 +0900 (`git log --date=iso`, my run).

Both edits keep the file at 112 lines, so line 74 remains `TARGET PlutusV3` and the logged
diagnostic stays representative; the controller should nonetheless re-run the mechanical gate on
the corrected bytes and re-stamp coverage.jsonl with the new artifact sha256.

Do NOT change (examined and cleared — resist over-correction in the revise lane):

- Lowercase header key spellings (`unit-id:`, `base-commit:`, `date:`, `lane:`, `purpose: spending`)
  differ from ABA-02's illustrative template (`Unit-ID:`, `Campaign-Base:`, `Translated:`,
  `Author-Lane:`, `Purpose: SPENDING`), but ABA-02 itself says "The keys are campaign metadata
  convention … not language syntax", the pilot r1-ACCEPTed artifacts use the identical lowercase
  spelling (CU-017 `.abas:1-12`, CU-005 `.abas:1-12`, my reads), and the controller's mechanical
  A1 gate passed these tokens (coverage.jsonl pascard note). Established accepted practice; not a
  finding.
- `USES ProxyDatumV1` stand-in, `DIM … AS ProxyDatum` spelling, contract/validator names, REJECT
  ladder, and both fail-closed arms — all sanctioned (§1–§3).

## 1. Fidelity (blocking) — PASS, zero findings

Source read **in full** (105 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala`,
sha256 `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` — **matches the
dispatch's expected value and the header/SOURCE.md claim** (my `shasum -a 256`).

Leg-by-leg trace (source line → artifact/LIMITATIONS disposition):

| Source leg | Lines | Disposition | Recorded |
|---|---|---|---|
| `ProxyDatum(logicHash, owner)` decode, `getOrFail`+`to[ProxyDatum]` | :26,:49 | expressed: `DIM ProxyState AS ProxyDatum = Ctx.Datum` (`.abas:82`); missing/malformed datum rejects at the DIM per LD-A3/ABA-07 | header :79-81 |
| Single-proxy-input double-satisfaction guard | :51,:56-59 | inexpressible (no input enumeration); subsumed by reject-all | LIMITATIONS adabasic bullet 3 |
| Continuation output at own address | :61-65 | inexpressible (no output access); fail closed | bullet 4 |
| Continuation inline-datum requirement | :67-69 | inexpressible (no output-datum access); fail closed | bullet 4 |
| Value preservation equality | :71-74 | inexpressible (no value access); fail closed | bullet 5 |
| Call: withdrawal from `ScriptCredential(logicHash)` | :77-80 | inexpressible (no withdrawal access); Call arm REJECT (`.abas:96`) | bullet 2 |
| Call: continuation datum equalities (LogicHashChanged, OwnerChanged) | :83-84 | inexpressible; fail closed | bullet 6 |
| Upgrade: `tx.isSignedBy(d.owner)` | :88 | **expressible** (`REQUIRE ProxyState.Owner IN Ctx.Signers` would be exact) but deliberately not kept live; arm REJECT (`.abas:106`) | bullet 8 + header :46-57 |
| Upgrade: continuation datum equalities (LogicHashMismatch, OwnerChanged) | :91-92 | inexpressible; fail closed | bullet 6 |
| Redeemer payload `newLogicHash` | :31 | unreadable (no payload binding beyond bare SELECT CASE, ABA-20 row 2) | bullet 7 |
| Failure-message strings | :95-104 | reworded as quoted REJECT strings; policy content preserved | bullet 10 |

- **No silent simplification.** Every dropped leg has a LIMITATIONS entry with its source lines;
  every entry I checked matches the source I read.
- **Purpose never swapped** (A9): the source file defines only `ProxyValidator.spend` — a
  spending validator; header carries `purpose: spending` (`.abas:8`); catalogue row CC-0038
  confirms (`units.jsonl`/`catalogue-map.jsonl`: `"on_chain": true`, spending Scalus validator;
  my read). The pattern's stake-side logic script is a separate validator absent from this source
  file; the artifact header (:41-44) correctly describes it as the withdrawal ceremony, not as a
  second purpose to render.
- **Posture is the ABA-22 rung (b) ladder, and rung (b) is the correct rung.** Accepting Upgrade
  on the owner signature alone (rung a, expressible subset) would authorize exactly the
  unverified state transition the source forbids: the owner sweeping the proxy with no
  equal-valued continuation (`ValueMustBePreserved`, source :71-74; the source's own comment
  :53-55 warns value "would be swept off to the attacker"). Accepting Call would spend the proxy
  without the live logic's approval (source :77-80). Both arms therefore fail closed, one REJECT
  message per arm plus totality ELSE — the identical shape ABA-22 sanctions as its DO example
  (CU-017 `.abas:48,57,63,65`, r1 ACCEPT; I read CU-017's ladder myself: `REJECT "recipient
  deposit cannot be verified"` / `"cancel trade cannot be verified"` / `"complete trade cannot be
  verified"` / `"unsupported redeemer"`).
- **Net acceptance relation stated and correct** (ABA-22 requirement): LIMITATIONS bullet 1 —
  "strictly stronger — accepts nothing where the source accepts verified Call and owner-signed
  value-preserving Upgrade spends". ∅ ⊊ source-accepts ⇒ strictly stronger. ✓
- **Dead-REQUIRE omission is reasoned, not lazy**: a `REQUIRE` ahead of an unconditional `REJECT`
  has no runtime effect; the claimed sibling precedent is real — CU-037 `.abas:45-49` (my read):
  "The one conjunct this surface could spell — the old owner's signature … is not kept as a live
  REQUIRE, because accepting a rotation on a partial check would be fail-open; the leg fails
  closed instead." ✓
- **Every source line-reference in the artifact comments verified** against my full read: :26,
  :28-31 (exactly two redeemer variants ✓), :41-105, :49, :51, :56-59, :61-65, :67-69, :71-74,
  :77-80, :83-84, :88, :91-92, :95-104 — all accurate.
- **Library-pin claim verified**: "Scalus isSignedBy is signatories.contains; pinned library copy
  scalus3/scalus ea3f939b, v3 Contexts.scala:1093-1094" — the corpus copy at
  `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v3/Contexts.scala`
  lines 1093-1094 read exactly `def isSignedBy(pubKeyHash: PubKeyHash): Boolean =` /
  `self.signatories.contains(pubKeyHash)` (my `sed -n '1085,1100p'`). ✓
- **ABA-24(3) non-applicability claim verified**: `object ProxyValidator extends Validator` takes
  no typed parameter list beyond `spend(datum, redeemer, tx, ownRef)` (source :41-48) — no
  parameter relocation needed. ✓

## 2. Surface legality (blocking) — PASS, zero findings; A6 sanction confirmed form-by-form

Every form in the file, with its sanction:

| Artifact form (lines) | Sanction |
|---|---|
| `'`-comment provenance block + prose rationale (1-71) | fixture comment form (`family_vesting_claim.abas:9`); ABA-02/ABA-18; LD-A3 ("comments start with apostrophe or REM") |
| `CONTRACT FamilyUpgradableProxy` / `END CONTRACT` (73,112) | fixture :1,:15; ABA-01 |
| `TARGET PlutusV3` (74) | fixture :2; ABA-03 DO; Phase 8 HTML (my grep): "…LOCKED CONTRACT FamilyVestingClaim TARGET PlutusV3…" and "TARGET PlutusV3 selects the versioned ledger ABI" |
| `USES ProxyDatumV1` (75) | fixture :3 (`USES VestingDatumV1`); ABA-03 (one module per line) |
| `VALIDATOR Proxy` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (77,78,111) | fixture :5-6,:14; ABA-04; LD-A3 |
| `DIM ProxyState AS ProxyDatum = Ctx.Datum` (82) | fixture :7 (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`); ABA-07; the `USES XV1` → `AS X` spelling is the fixture's own pattern |
| `SELECT CASE REDEEMER` / `CASE Call` / `CASE Upgrade` / `CASE ELSE` / `END SELECT` (84-110) | Phase 8 LD-A4 supplemental example — my grep of the authority HTML found verbatim: "SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund REJECT \"refund is unavailable\" CASE ELSE REJECT \"unsupported redeemer\" END SELECT"; ABA-12 |
| `REJECT "…"` with quoted message, no numeric codes (96,106,109) | LD-A4 example; ABA-06 |
| bare `REDEEMER` selection only, no payload binding | ABA-20 row 2 ("Use only the LD-A4 shape") |

- **No invented syntax**: no `WITH`, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no `FOR
  EACH`/`WHILE`/`DO`/`SUM`, no in-file `TYPE`/`ENUM`/`CONST`, no `REQUIRE … ELSE`, no numeric
  REJECT, no line continuation, no invented `Ctx.*` fields beyond the two ABA-08-sanctioned
  members (neither is even used, correctly, since no expressible leg needs them).
- **No cross-language leakage / no pseudo-imports / no embedded UPLC** (A7): full-file read;
  apostrophe comments only; no foreign syntax fragments (ABA-19 single-surface ✓).
- **`USES ProxyDatumV1` stand-in**: no schema product in `src/` provides `ProxyDatumV1` — nor
  `VestingDatumV1` (my `grep -rl "VestingDatumV1\|ProxyDatumV1" src/` → zero hits), i.e. **no
  schema product resolves at this base**, exactly as the artifact discloses (`.abas:64-71`) and
  LIMITATIONS records (bullet 9). This is the uniform, disclosed campaign-infrastructure gap
  (pilot r1-ACCEPTed CU-017 uses the same pattern with `EscrowDatumV1`; my census: 25 artifacts
  with USES+DIM, all module stand-ins or fixture module), not a fabrication by this lane.
- **Route behavior judged correctly as evidence, not defect**: the pre-lock route's first
  diagnostic lands on the fixture-sanctioned `TARGET PlutusV3` (line 74 = `TARGET PlutusV3`, my
  check), i.e. the rejection stems from the locked spelling the route predates — the A6 case
  (rubric §5; `sections/adabasic.md:29-33`: at base the route "rejects the locked fixture"
  itself). I did not treat the nonzero exit as a defect, and no weakening to the dotted pre-lock
  spelling is requested (ABA-03 DON'T forbids it).

## 3. Idiomaticity (quality) — PASS, zero findings

- Naming per ABA-17: `CONTRACT Family<Unit><Phrase>` = `FamilyUpgradableProxy`; PascalCase role
  validator `Proxy`; short `Ctx`; PascalCase typed local `ProxyState`; PascalCase datum fields
  referenced in comments (LogicHash, Owner); keywords UPPERCASE.
- Layout per ABA-18: mechanical check (python, my run) found **no tabs, no trailing whitespace,
  every body line indented a multiple of four** across lines 73-112; one statement per line;
  apostrophe comments with rationale + source-line citations in the fixture's spirit (ABA-10).
- Reads like the accepted exemplars: same skeleton as the locked fixture, same REJECT-ladder
  idiom as the r1-ACCEPTed CU-017, per-arm source-trace comments like CU-037. The REJECT
  messages follow the ABA-22 "<arm> cannot be verified" / "unsupported redeemer" house pattern.
- The header prose block (:14-71) is unusually dense, but it is provenance/rationale commentary
  in the sanctioned comment form, carries the ABA-22/ABA-24 disclosures the rules require, and
  matches sibling practice (CU-037's header is the same shape); not a finding.

## 4. Honesty (blocking) — PASS, zero blocking findings; two minor notes

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited (none credited
as proof; the translator's self-report was not in the repo and was not requested):

- VERIFICATION.md adabasic block is **not fabricated**: my own gate run reproduced exit 1 and the
  first diagnostic string byte-for-byte (§6).
- CU-037 precedent claim — verified (CU-037 `.abas:45-49`).
- "sibling CU-037 spells the DIM type AS ProxyDatumV1" — verified (CU-037 `.abas:70`).
- "fixture's USES X…V1 / AS X pattern" — verified (fixture :3,:7).
- Scalus `isSignedBy` = `signatories.contains` at ea3f939b Contexts.scala:1093-1094 — verified.
- ABA-08/ABA-20/ABA-22/ABA-24(3) rule citations — all match `sections/adabasic.md` as written.
- Net-relation sentence present and analytically correct (ABA-22's hard requirement).
- Provenance values (repo, pin, path, sha256, license MIT, base commit) — all match the
  catalogue/units ledger rows and my independent hash of the corpus file.
- SOURCE.md category/wave ("Architecture pattern / W1") — matches units.jsonl CC-0038 row.
- **N-1 (minor, non-blocking):** LIMITATIONS adabasic "Lane uncertainties" says the stripped DIM
  spelling is the "15/17 sibling convention". My final census of all corpus `.abas` files with a
  USES+DIM pair: **24 stripped / 1 full (CU-037) of 25** — the claim's direction holds (stripped
  is the overwhelming convention; CU-037 the sole outlier) but the exact count is not
  reproducible against the committed tree (plausibly a concurrent-write-time count). Hedged
  uncertainty paragraph, substance correct; recorded, not honesty-blocking.
- **N-2 (minor, non-blocking):** LIMITATIONS bullets say "accepted-pending-route pending
  controller verification" / "accepted-pending-route per the style guide's verification
  protocol". That status is conferred only by senior review (VERIFICATION.md's own preamble,
  `sections/adabasic.md:305-308`). The wording is hedged and anticipatory, claims no executed
  check and no conferred verdict, and the ledger correctly records `state:
  mechanical-gate-passed`, `review: queued (W1 round 1)` — a phrasing slip, not fake
  verification data. This review now supplies the actual A6 determination (§0, §6).
- SOURCE.md "Provenance verified by lane: yes" is a lane-process claim I **cannot** test
  (self-report absent by design); the underlying provenance facts are independently true, so
  nothing rests on it.

## 5. License/provenance (blocking) — 2 findings (the REVISE drivers)

Header field-by-field (`.abas:1-12`) against the dispatch data, catalogue/units rows, and my own
hashes:

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-038-cardano-foundation-template-upgradable-p | ✓ |
| corpus-row | CC-0038 | ✓ (matches dispatch + catalogue `contract_id`) |
| source-repo | cardano-foundation/cardano-templates | ✓ |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | ✓ (matches dispatch + catalogue) |
| source-path | upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala | ✓ |
| source-sha256 | 6ea10206…5802f2f | ✓ **my shasum of the corpus file matches** |
| license | MIT | ✓ (catalogue row `"license": "MIT"`; no GPL/AGPL concern, A8) |
| purpose | spending | ✓ (A9; source is spending-only) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ (dispatch pin) |
| date | 2026-09-22 | **F-2 ✗** (see corrections) |
| lane | w1-cc-0038-adabasic | **F-1 ✗** (see corrections) |
| reviewer | queued | ✓ correct — this is round 1: `grep -c "CU-038" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → 0, and no prior CU-038 dossier exists under `reviews/` (my runs). ABA-24(1): lanes write `queued`; only the controller fills it after ACCEPT. |

- **F-1 (class 5, blocking → REVISE):** header lane `w1-cc-0038-adabasic` ≠ coverage.jsonl
  `w1-cu-038-adabasic`, and is CC-row-based, the pattern ABA-24(2) retires (S-9). Evidence:
  `.abas:11`; coverage.jsonl CU-038/adabasic row; `sections/adabasic.md:402-404`.
- **F-2 (class 5, blocking → REVISE):** header date `2026-09-22` contradicts SOURCE.md:12
  ("Translation date: 2026-09-23"), the coverage row (`"date": "2026-09-23"`), and the commit
  timeline (unit created by `d22c4a3d6` at 2026-09-23 09:36 +0900; artifact mtime Sep 23 10:45;
  committed 13:03 +0900). Evidence: `.abas:10`.
- **N-3 (context for the controller, non-blocking for this cell):** both defects are
  **campaign-wide, not lane-specific**. My 13-artifact sample: every W1 `.abas` header carries
  `w1-cc-NNNN-adabasic` vs coverage `w1-cu-NNN-adabasic` and `date: 2026-09-22` vs ledger
  `2026-09-23` (CU-001, CU-022, CU-037, CU-038, CU-040, CU-061, CU-111, CU-144, CU-211); the
  pilot artifacts show the same lane-id pattern (`pilot-cc-0NNN-adabasic` vs `pilot-cu-0NN-adabasic`,
  e.g. CU-005/CU-084/CU-201, accepted pre-v1.1 when ABA-24 did not yet exist — ABA-24(2) cites
  exactly that census as S-9). The likely cause is the controller-filled `<LANE-ID>`/date in the
  dispatched work orders (WORK-ORDER-TEMPLATE.md:110-111 leaves both as placeholders). Remedy
  choice (per-artifact fresh lanes vs one mechanical sweep + re-gate across W1) belongs to the
  controller; per L-5 I cannot prescribe resuming this lane.
- SOURCE.md carries the same A1 dataset correctly (row id, repo, pin, path, sha256, license,
  base commit, date, per-language artifact paths) — no SOURCE.md correction needed beyond noting
  it is the *artifact* that is out of line with it on date.

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced

- My run, from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.abas
  → examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.abas:74:1: [ABAS-E2101] TARGET requires a dotted target name
  → EXIT=1
  ```
  Identical to VERIFICATION.md's recorded exit (1), mechanical state
  (`parse-rejected-route-prelock`), and first diagnostic line. Line 74 is `TARGET PlutusV3`
  (my check) — the fixture-spelled locked form, so the rejection is the pre-lock route meeting
  the locked surface, which rubric §5 and the dispatch define as **evidence, not a defect**.
- VERIFICATION.md carries command, exit, state, diagnostic, date, and the surface-baseline pin
  `2c2700dcc…` (A5). Nothing unlogged; no failure hidden; the file's law preamble correctly
  reserves `accepted-pending-route` to senior review — supplied here.
- **A6 determination: confirmed** — (a) every locked-surface form is sanctioned (§2 table), and
  (b) the parse failure is reproduced by me and logged. Both rubric-§5 conditions hold.

## 7. Checks run (all executed this session; commands verbatim)

1. `shasum -a 256` on the artifact and the corpus source file — both match dispatch values.
2. Full read: corpus source `.scala` (105 lines), artifact `.abas` (112 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, `sections/adabasic.md` (incl. v1.1), REVIEW-RUBRIC.md,
   locked fixture, CU-037 `.abas`, CU-017 `.abas` (header + ladder).
3. `_build/install/default/bin/adabasic parse <artifact>; echo EXIT=$?` → diagnostic + `EXIT=1`.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide tier-1 claim).
5. python text extraction + grep over `PHASE8-DESIGN-ACTIONS.html` — found LD-A3 locked fixture
   text and the LD-A4 `SELECT CASE REDEEMER … CASE ELSE … REJECT "unsupported redeemer" … END
   SELECT` supplemental example verbatim.
6. `sed -n '1085,1100p'` on pinned scalus `ea3f939bdc3b` `v3/Contexts.scala` — `isSignedBy` =
   `signatories.contains` at :1093-1094.
7. Reads of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (CU-038 rows, all five
   languages), `units.jsonl` + `catalogue-map.jsonl` (CC-0038 row), `review-log.jsonl`
   (`grep -c CU-038` → 0). READ-ONLY — no ledger written.
8. Header-vs-coverage census over 13 sampled artifacts (CU-001/005/017/022/029/037/038/040/061/084/111/144/201/211 `.abas`).
9. python whitespace/indent audit of the artifact: 0 violations; line count 112; line 74 content.
10. python USES/DIM spelling census over all corpus `.abas`: 24 stripped / 1 full / 0 other of 25.
11. `git log --date=iso` for `6697c680e`, `d22c4a3d6`, `e7d9a30f7`; `git rev-parse HEAD`;
    `git status --porcelain` on the unit directory (clean — artifact committed at HEAD).
12. `grep -rl "VestingDatumV1\|ProxyDatumV1" src/` → no hits (no schema product resolves at base).
13. `ls` of `reviews/` and `reviews/w1-r1/` — no prior CU-038-adabasic review dossier.
14. `shasum -a 256` of SOURCE.md / LIMITATIONS.md / VERIFICATION.md / CU-037 `.abas` / CU-017
    `.abas` (pinned in SHA256SUMS).

## 8. What I did NOT check

- The other four languages' gates in VERIFICATION.md (cabol/clog/karda/pascard diagnostics were
  read but **not re-run** — outside this cell's mandate).
- `scripts/test/family/check_locked_fc01_sources.py` drift gate — not run; I verified the
  fixture's sha256 directly instead.
- No `dune build`/`make`/tests (barred by the dispatch); the parse gate used the pre-existing
  `_build/install/default/bin/adabasic` binary as prescribed. Binary freshness was not
  independently established beyond it producing the exact logged diagnostic.
- Lane-process claims resting on the absent self-report ("Provenance verified by lane: yes";
  the basis of the 15/17 count) — untestable by design (bias control); flagged where relevant.
- Semantic equivalence is my manual analysis of two policy texts, not a machine-checked proof
  (no compiler resolves the locked surface at base).
- `waves/W1-selection.md` ladder detail — not opened; wave/category taken from the
  catalogue/units ledger rows, which agree with SOURCE.md.
- The filled work order this lane received (not in the repo; only WORK-ORDER-TEMPLATE.md).

## 9. Findings summary

| id | class | severity | summary |
|---|---|---|---|
| F-1 | 5 license/provenance | blocking (REVISE) | header lane `w1-cc-0038-adabasic` ≠ coverage.jsonl `w1-cu-038-adabasic`; CC-row pattern retired by ABA-24(2)/S-9 (`.abas:11`) |
| F-2 | 5 license/provenance | blocking (REVISE) | header date `2026-09-22` contradicts SOURCE.md:12, coverage row, and commit timeline (`.abas:10`) |
| N-1 | 4 honesty | note | "15/17 sibling convention" count not reproducible; actual census 24/25; direction holds |
| N-2 | 4 honesty | note | "accepted-pending-route" phrased as if pending-only-by-controller; status is review-conferred (now supplied); no fake data |
| N-3 | 5 license/provenance | note | F-1/F-2 are campaign-wide across W1 (13-artifact sample); controller sweep + re-gate likely more efficient than 120 lane dispatches |
| N-4 | 2 surface legality | note | `USES ProxyDatumV1` resolves to nothing at base (as does the fixture's own module); disclosed stand-in consistent with accepted pilot practice — infrastructure gap, not an artifact defect |

Classes 1, 2, 3, 6: zero findings. Class 4: zero blocking findings. Class 5: F-1, F-2 ⇒
**REVISE** per rubric §2, with the exact two-line correction list in §0 and explicit
do-not-change notes so the fresh lane cannot over-correct. Maximum 2 revise rounds (L-5): this
was round 1.

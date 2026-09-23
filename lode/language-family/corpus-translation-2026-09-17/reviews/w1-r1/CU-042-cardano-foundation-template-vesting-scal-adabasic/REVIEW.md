# VERDICT: REVISE — CU-042-cardano-foundation-template-vesting-scal × adabasic (W1 round 1)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-22 (reviewer identity per the dispatch; session executed 2026-09-23 host time)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified an
  ancestor of HEAD (`git merge-base --is-ancestor 2c2700dcc… HEAD` → true, my run); HEAD is
  `6697c680e` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts across 24 units…"),
  branch `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.abas`
  sha256 `cdb5b64fa4a38f1e714919686591694c06f22d6eb66a466a8c562c04b87cf6f1` — **verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row**
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned (§2 inventory), and the route parse failure is reproduced by me byte-identically and
  logged in VERIFICATION.md (§6). The two corrections below touch only apostrophe-comment tokens
  on lines 10–11, so the file stays 97 lines, line 68 remains `TARGET PlutusV3`, and this A6
  confirmation carries over to the corrected bytes provided the policy body (:67–97) is unchanged.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w1-r1/CU-042-cardano-foundation-template-vesting-scal-adabasic/`, created
  with `mkdir -p`; it did not exist before this session). No campaign ledger, `src/`, `test/`,
  `Makefile`, `examples/` file, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only (`log`,
  `merge-base`, `status`); no `dune build`/`make` (the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).

## 0. Verdict in one paragraph

The policy body of this artifact is **correct as written**: a fully sanctioned locked-surface
reject-all translation (ABA-22 rung b) of the Scalus linear-vesting spending validator. Every
source leg is traceable or recorded with exact line references (I verified every one against a
full read of the hash-matched source), the reject-all posture is the right rung (the only
expressible leg — the beneficiary signature — bounds no payout, so accepting on it would
authorize exactly the unverified drain the source's `require`s forbid), the net acceptance
relation is stated and analytically true, the two pinned-library boundary groundings verify in
the corpus's own pinned Scalus copy, the no-time-fence decision is analytically sound (the
source's surplus corner genuinely accepts pre-start spends), and the parse gate reproduces
byte-for-byte. The verdict is REVISE **only** for two class-5 (license/provenance) header-data
defects: the header translation date is factually false (it predates the unit's own creation
commit and contradicts the unit's SOURCE.md and ledger rows), and the header lane id does not
match coverage.jsonl and uses the CC-row-based pattern ABA-24(2) explicitly retires. Both are
one-token comment-line edits. Both are campaign-wide across W1 (controller-injected header
tokens), so the controller may prefer one mechanical sweep + re-gate over per-cell fresh lanes —
remedy mechanics are controller-owned; per L-5 I cannot prescribe resuming this lane. No body
change is requested; any body "correction" would be wrong (§0 do-not-change list).

### Exact corrections (rubric §2: cite the source line or sanctioned form appealed to)

1. `CU-042-cardano-foundation-template-vesting-scal.abas:10` — replace
   `' date: 2026-09-22` with `' date: 2026-09-23`.
   Authority: the A1 checklist field is the *translation date* (plan §8 A1, my read of
   `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:271-273`), and the unit's own records
   disagree with the header: SOURCE.md:12 ("**Translation date:** 2026-09-23") and the
   coverage.jsonl row for this exact artifact (`"date": "2026-09-23"`, my read). The header value
   is physically impossible: the unit was created by the W1-selection commit `d22c4a3d6` dated
   **2026-09-23 09:36:35 +0900**, the artifact file mtime is **2026-09-23 11:08:39 +0900**, and
   the W1 authoring commit `6697c680e` is **2026-09-23 13:03:14 +0900** (`git log --date=iso`,
   `stat -c %y`, my runs). (Contrast the pilot units, whose SOURCE.md files also say 2026-09-22
   and whose headers match — CU-041/CU-017 SOURCE.md:12, my reads; the contradiction is
   W1-specific, a stale work-order pin; this unit's own cabol LIMITATIONS discloses "Header date
   pinned to 2026-09-22 per the ask, not today (2026-09-23)".)
2. `CU-042-cardano-foundation-template-vesting-scal.abas:11` — replace
   `' lane: w1-cc-0042-adabasic` with `' lane: w1-cu-042-adabasic`.
   Authority: ABA-24(2) (`sections/adabasic.md:402-404`: "Lane ids are unit-based,
   `wave-<unit-slug>-adabasic`, **matching coverage.jsonl**; the pilot's CC-row-based
   `pilot-cc-NNNN-adabasic` header ids are retired (S-9)"); the coverage.jsonl row for this exact
   artifact records `"lane": "w1-cu-042-adabasic"` (my read of
   `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`).

Both edits are single tokens on comment lines; the file stays 97 lines, line 68 remains
`TARGET PlutusV3`, and the logged diagnostic stays representative. The controller should
nonetheless re-run the mechanical gate on the corrected bytes and re-stamp coverage.jsonl with
the new artifact sha256 (A11).

Optional records-only improvement (non-blocking, N-1 below): add one LIMITATIONS.md adabasic
bullet recording the source error-string collapse (parity with sibling records).

Do NOT change (examined and cleared — resist over-correction in the revise lane):

- The policy body (:67–97) in its entirety: skeleton, `DIM`, `SELECT CASE` ladder, the spelled
  inert `REQUIRE` (:89), both `REJECT` messages, and the comment block (:14–65).
- **The inert REQUIRE before the fail-closed REJECT stays.** The lane's LIMITATIONS flags this as
  a reviewer judgment call against CU-040's comment-only style; my adjudication (§3): it is
  legal, disclosed, semantically inert (every path rejects either way), and it keeps the only
  expressible source leg (:74-77) traceable in code in source order — fidelity-positive. Not a
  finding; no rewrite requested.
- **No time fence is to be added.** The recorded reason is analytically correct (§1): the source
  has no standalone time `require`, and a spelled `Ctx.ValidityStart` comparison would tighten
  without grounding (it would reject the source-accepted surplus-corner pre-start withdrawal).
- `USES ConfigV1` stand-in and the stripped `AS Config` spelling — the fixture's own module does
  not resolve at this base either; disclosed infrastructure gap (§2, N-4), not an artifact defect.
- Lowercase header key spellings (`unit-id:`, `base-commit:`, `date:`, `lane:`, `purpose:
  spending`) — these are the WORK-ORDER-TEMPLATE §7 operative header spec (my read of
  `WORK-ORDER-TEMPLATE.md:100-113`: exactly these twelve keys in this order) and the pilot
  accepted practice (CU-017/CU-005/CU-041 `.abas:1-12`, my reads); ABA-02 itself says the keys
  are "campaign metadata convention … not language syntax". Not a finding.

## 1. Fidelity (blocking) — PASS, zero findings

Source read **in full** (145 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/fullstack/scalus/VestingValidator.scala`,
sha256 `3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367` — **matches the
dispatch's expected value, the artifact header :6, SOURCE.md:9, and the units.jsonl
`source_sha256`** (my `shasum -a 256`).

Leg-by-leg trace (source line → artifact/LIMITATIONS disposition; every line-ref verified):

| Source leg | Lines | Disposition | Recorded |
|---|---|---|---|
| `Config(beneficiary, startTimestamp, duration, initialAmount)` datum | :14-20 | shape documented in header comment; carried by the `DIM` | `.abas:16-18, :60-65`; LIMITATIONS :17 |
| `Action(amount)` redeemer | :23 | constructor discrimination via `SELECT CASE`; amount unreadable (no payload binding, ABA-20 row 2) | `.abas:18-19, :52-57`; LIMITATIONS :10 |
| `spend` entry, datum `getOrFail(DatumNotFound)` + `to[Config]` | :41-48 | expressed: `DIM VestingConfig AS Config = Ctx.Datum` (`.abas:76`); missing/malformed datum rejects at the DIM per LD-A3/ABA-07 | `.abas:73-75`; header :34-35 |
| redeemer decode `to[Action]` — failure on any non-Action data | :49 | expressed: `CASE Action` … `CASE ELSE REJECT "unsupported redeemer"` (`.abas:78-95`) | `.abas:52-57, :91-94` |
| `require(requestedAmount > 0)` | :51 | inexpressible (payload unreadable); rides the rejected remainder | `.abas:29-30, :55-57, :83-85`; LIMITATIONS :10 |
| single-vesting-input double-satisfaction guard (`findOwnInputsByCredential…length === 1`) | :59-62 | inexpressible (no input scanning/list length); fail closed | `.abas:30-31`; LIMITATIONS :12 |
| `contractAmount`, `contractOutputs`, `txEarliestTime`, `released`, `availableAmount` | :64-72 | inexpressible (no input value/lovelace access, no arithmetic) | `.abas:31`; LIMITATIONS :11, :13 |
| `require(isSignedBy(beneficiary))` | :74-77 | **expressible and expressed**: `REQUIRE VestingConfig.Beneficiary IN Ctx.Signers` (`.abas:89`), source order | `.abas:80-82`; LIMITATIONS :18 |
| `require(requestedAmount <= availableAmount)` | :78-81 | inexpressible; fail closed | `.abas:31-32, :84-85`; LIMITATIONS :10 |
| beneficiary ada conservation `adaOut === requested + adaIn − fee` | :83-97 | inexpressible (no output/input scanning, value, or fee access); fail closed | `.abas:31-32`; LIMITATIONS :13 |
| full-vs-partial branch `requestedAmount === contractAmount` | :99 | inexpressible (equality against unavailable amount); inside the rejected remainder | `.abas:32-34`; LIMITATIONS :14 |
| continuing-output legs: exactly one output (:101), address pin (:108), whole-value preservation incl. native tokens (:113-116), inline-datum preservation (:118-121) | :99-121 | inexpressible; fail closed | `.abas:32-34`; LIMITATIONS :14 |
| `linearVesting` piecewise schedule (0 before start; full at/after start+duration; prorated `initial*(t−start)/duration` else) | :124-131 | documented exactly (`.abas:20-24` — "zero before", "full … at or after" matches `< min`/`>= max`); not computed (no arithmetic); no reachable gate | LIMITATIONS :11 |
| error-message inline vals | :134-144 | collapse to two REJECT strings; see N-1 (records parity note, non-blocking) | — |

- **No silent simplification.** Every dropped leg has a LIMITATIONS entry and/or header comment
  with its source lines; every line reference I checked is exact against my full read.
- **Purpose never swapped (A9).** The source defines only `VestingValidator.spend`
  (`object VestingValidator extends Validator`, :39-46); header carries `purpose: spending`
  (`.abas:8`); artifact spells `SPENDING CONTEXT Ctx` (`.abas:72`) and correctly records that
  non-spend purposes reject at the purpose constraint (`.abas:58`; LD-A3: "require the Spending
  ScriptInfo constructor").
- **Posture: ABA-22 rung (b), and rung (b) is the correct rung.** Rung (a) — accepting on the
  expressible subset (signature + constructor discrimination) — would let the beneficiary drain
  the contract at any time for any amount: none of the source's amount legs (:51, :78-81),
  conservation legs (:85-97), or continuation legs (:99-121) is expressible, so an accept would
  authorize precisely the "unverified state transitions" rung (b) exists for. The artifact's own
  comment says exactly this (`.abas:85-88`: "a signature alone would let the beneficiary drain
  the contract ahead of its vesting schedule"). Reject-all is the sanctioned posture when the
  whole policy is inexpressible — the DO precedent is CU-017 (`.abas` ladder: `REJECT "recipient
  deposit cannot be verified"` / `"cancel trade cannot be verified"` / `"complete trade cannot be
  verified"` / `"unsupported redeemer"`; I read CU-017's ladder myself) and the sibling CU-040
  (same wave/language/source-language) uses the same per-arm shape.
- **Net acceptance relation stated and correct (ABA-22 hard requirement).** LIMITATIONS :9 and
  `.abas:38-41`: the artifact accepts no spends; the source accepts correctly-formed vested
  withdrawals; ∅ ⊊ source-accepts ⇒ **strictly stronger**. ✓
- **No-time-fence decision verified analytically.** LIMITATIONS :15 claims spelling a
  `Ctx.ValidityStart` comparison "would tighten without grounding — e.g. it would reject the
  source-accepted withdraw-the-excess-before-start case". True: when `contractAmount >
  initialAmount` (surplus donated to the vesting address), `released = initialAmount −
  contractAmount < 0` (:70), so at `t < start` `availableAmount = 0 − released > 0` (:72, :127)
  and the source can accept a pre-start withdrawal (`requestedAmount > 0` ✓ :51, `<=
  availableAmount` ✓ :79). The source has **no** standalone time `require` — `txEarliestTime`
  (:68) feeds only `linearVesting` (:72) — verified by full read. ABA-21 is not implicated:
  no vodka/opshin/sidan helper exists in this source, and no validity comparison is spelled.
- **Boundary groundings verified against the corpus's pinned Scalus copy**
  (`repositories/scalus3/scalus/ea3f939bdc3b/`, pin confirmed in `manifest/pins.lock.json` GH-0079
  `commit_sha ea3f939bdc3beb9e…` and the checkout's `.corpus-provenance.json`, my reads):
  `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v3/Contexts.scala`
  :1093-1094 = `def isSignedBy(pubKeyHash: PubKeyHash): Boolean =` /
  `self.signatories.contains(pubKeyHash)` (so the beneficiary leg is exactly
  `IN Ctx.Signers` ✓); :1175-1178 = `@deprecated("use validFromOrFail", "1.1.1")` /
  `def getValidityStartTime: BigInt = self.validRange.from.boundType match` / `case
  IntervalBoundType.Finite(t) => t` / `case _ => BigInt(0)` — the missing-lower-bound →
  `BigInt(0)` sentinel claim is exact, and the surface's `Ctx.ValidityStart` rejects
  infinite/malformed bounds instead (LD-A3, my extraction of the Phase 8 HTML: "Infinite and
  malformed lower bounds reject when the property is evaluated") — the LD-A3 strengthening claim
  (`.abas:46-50`, LIMITATIONS :16) is accurate. Minor caveat (non-blocking, §8): the template's
  own `build.sbt:6` pins `scalusVersion = "0.18.2"` while the corpus pin is master@`ea3f939bdc3b`;
  the artifact's claim is explicitly about "the pinned library copy" and is true of it, and the
  pinned copy's deprecation note ("Replaces getValidityStartTime, which returned 0 for an
  unbounded range") independently corroborates the sentinel reading.
- **Datum-shape distinction from sibling CU-041 verified.** CU-041's aiken source
  `vesting/onchain/aiken/validators/vesting.ak:13-20` is `pub type VestingDatum { lock_until:
  Int, owner: ByteArray, beneficiary: ByteArray }` (owner-clawback/lock_until shape, my read),
  genuinely different from this source's 4-field `Config`; the artifact's schema note
  (`.abas:60-65`) and its choice of a distinct module name (`ConfigV1` ≠ `VestingDatumV1`) are
  correct and deliberate. (`beneficiary: PubKeyHash` rendered "PaymentKeyHash" follows the
  family's identity-type convention, FAM-2: "A value used as payment key hash has static type
  PaymentKeyHash".)
- **CASE-label soundness.** The lane hedges that FIELD-ED-constructor `CASE` semantics are
  unattested (LIMITATIONS :21). Correct hedge, and immaterial here: under reject-all, whether
  `CASE Action` matches by tag only or tag+payload, both the matched branch (:90) and `CASE
  ELSE` (:94) reject, so the acceptance relation is identical under every reading. The totality
  claim ("its CASE ELSE rejects every other redeemer as the decode failure does", `.abas:52-57`)
  is faithful to `redeemer.to[Action]` (:49) failing on non-Action data.

## 2. Surface legality (blocking) — PASS, zero findings; A6 sanction confirmed form-by-form

Complete operational inventory (statements only; my python listing, §7 check 9 — 15 operational
lines, :67–97):

| Artifact form (lines) | Sanction |
|---|---|
| `'`-comment provenance block + prose rationale (1-65) | fixture comment form (`family_vesting_claim.abas:9`); ABA-02/ABA-18; LD-A3 ("AdaBasic comments start with apostrophe or REM") — my Phase 8 extraction |
| `CONTRACT FamilyVesting` / `END CONTRACT` (67, 97) | fixture :1,:15; ABA-01 |
| `TARGET PlutusV3` (68) | fixture :2; ABA-03 DO (locked spelling; the DON'T is the dotted pre-lock `Cardano.PlutusV3`); LD-A3 table ("TARGET PlutusV3 — Select the versioned V3 ABI") |
| `USES ConfigV1` (69) | fixture :3 (`USES VestingDatumV1`); ABA-03 (one module per line); LD-A3 ("The grammar accepts one module name per line") |
| `VALIDATOR Vesting` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (71, 72, 96) | fixture :5-6,:14; ABA-04; LD-A3 ("VALIDATOR … Declare one named entry", "SPENDING CONTEXT … require the Spending ScriptInfo constructor") |
| `DIM VestingConfig AS Config = Ctx.Datum` (76) | fixture :7 (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`); ABA-07; LD-A3 ("DIM … AS … = … is the general typed-local form"); the stripped `USES XV1` → `AS X` pairing is the fixture's own pattern and the sibling convention (CU-041 `AS VestingDatum`, CU-040 `AS State`, my reads) |
| `SELECT CASE REDEEMER` / `CASE Action` / `CASE ELSE` / `END SELECT` (78, 79, 91, 95) | Phase 8 LD-A4 supplemental example verbatim ("SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund REJECT … CASE ELSE REJECT \"unsupported redeemer\" END SELECT" — my extraction); ABA-12; explicit `CASE ELSE` kept as LD-A4 requires ("The compiler never manufactures a branch") |
| `REQUIRE VestingConfig.Beneficiary IN Ctx.Signers` (89) | fixture :10 verbatim shape; ABA-15; LD-A3 ("IN is the ordinary typed membership operator"; `Ctx.Signers` is `LIST OF PaymentKeyHash`); identity read from the decoded datum, no literal (ABA-16, FAM-2) |
| `REJECT "withdrawal cannot be verified"` / `REJECT "unsupported redeemer"` (90, 94) | LD-A4 example (second string verbatim); ABA-06 (quoted message, no numeric codes); ABA-22 house pattern ("<leg> cannot be verified", cf. CU-017/CU-040) |
| bare `REDEEMER` selection only — no payload binding anywhere | ABA-20 row 2 ("Use only the LD-A4 shape; otherwise gap") — the gap is recorded, not invented around |

- **No invented syntax**: no `WITH`, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no `FOR
  EACH`/`WHILE`/`DO`/`SUM`, no in-file `TYPE`/`ENUM`/`CONST`, no `REQUIRE … ELSE`, no numeric
  REJECT codes, no line continuations, no `IMPORT`, and no `Ctx.*` members beyond the two
  ABA-08-sanctioned projections (`Ctx.Datum` via the DIM, `Ctx.Signers` at :89; no
  `Ctx.ValidityStart` — correctly absent, §1).
- **No cross-language leakage / no pseudo-imports / no embedded UPLC (A7)**: full-file read;
  apostrophe comments only; single locked surface throughout (ABA-19 ✓ — nothing pre-lock).
- **`USES ConfigV1` stand-in**: no schema product provides `ConfigV1` — nor the fixture's own
  `VestingDatumV1` (my `grep -rl` over `src/` and `test/`: zero hits for `ConfigV1`, zero in
  `src/` for `VestingDatumV1`), i.e. **no schema product resolves at this base**, exactly as the
  artifact discloses (`.abas:60-65`) and LIMITATIONS records (:17). Uniform, disclosed
  campaign-infrastructure gap (accepted siblings use the same pattern: CU-017 `EscrowDatumV1`,
  CU-041 `VestingDatumV1`, CU-040 `StateV1`, CU-039 `WithdrawDatumV1`, CU-038 `ProxyDatumV1`;
  my reads) — not a fabrication by this lane (N-4, non-blocking).
- **Route behavior judged as evidence, not defect**: the pre-lock route's first (and only
  emitted) diagnostic lands on line 68 = `TARGET PlutusV3` (my run + line check) — the
  fixture-sanctioned locked spelling the route predates (`sections/adabasic.md:29-33`: at base
  the route "rejects the locked fixture" itself). Per the dispatch's A6 rule and rubric §5 this
  is exactly the accepted-pending-route situation; no weakening to the dotted pre-lock spelling
  is permitted (ABA-03 DON'T) or requested.

## 3. Idiomaticity (quality) — PASS, zero findings

- **Naming (ABA-17)**: `CONTRACT Family<Unit><Phrase>` → `FamilyVesting` — identical to sibling
  twin CU-041 and consistent with the vault pair (CU-039/CU-040 both `CONTRACT FamilyVault`, my
  reads): the house practice for same-category twins drops the source-language qualifier.
  `VALIDATOR Vesting` — one PascalCase role name (LD-A3: the name carries no ABI meaning);
  matches CU-041's `VALIDATOR Vesting`. Short `Ctx`; PascalCase typed local `VestingConfig`
  (mirrors the source's own `vestingConfig`, :48); PascalCase datum field `Beneficiary`;
  keywords UPPERCASE.
- **Layout (ABA-18)**: mechanical audit (python, my run): 97 lines, **zero** tabs, zero trailing
  whitespace, every operational line indented a multiple of four (validator body 4, SELECT 4,
  CASE 8, case bodies 12 — the CU-017/CU-040 ladder indentation); one statement per line;
  apostrophe comments with rationale + source-line citations in the fixture/ABA-10 spirit.
- **Policy order (ABA-10)**: datum decode → redeemer discrimination → signature leg → fail-closed
  REJECT, matching the source's statement order (:47-49 → :74-77 → the rest).
- **House REJECT idiom**: "withdrawal cannot be verified" follows the ABA-22/CU-017/CU-040
  "<arm> cannot be verified" pattern; "unsupported redeemer" is LD-A4's verbatim string.
- **Adjudication of the lane's recorded style question** (LIMITATIONS :18, :21 — spelled inert
  `REQUIRE` before the fail-closed `REJECT` vs CU-040's comment-only style): I verified
  CU-040's style claim is accurate (its `CASE InitiateWithdrawal` names the owner signature only
  inside the owe-comment — "expressible as `VaultState.Owner IN Ctx.Signers`" — and emits no
  REQUIRE, my read of CU-040 `.abas`), and CU-038's accepted-r1 practice omitted dead REQUIREs
  with a recorded rationale. Both styles are legal; this artifact's choice is **kept**: the
  REQUIRE is the fixture's verbatim spelling, it preserves in-code traceability of the one
  expressible policy leg (A2-positive), it is provably inert (every path rejects), and the
  8-line comment above it (:80-88) forecloses any misreading that it gates an accept. No rewrite
  suggested; a revise lane must not "harmonize" it away.
- The dense header prose block (:14-65) matches sibling practice (CU-040/CU-038/CU-017 headers
  are the same shape) and carries the ABA-22/ABA-24-required disclosures; not a finding.

## 4. Honesty (blocking) — PASS, zero blocking findings; one records-parity note

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited against reality
(none credited as proof; the translator's self-report is not in the repo and was not requested
or reconstructed):

- **VERIFICATION.md adabasic block is not fabricated**: my own gate run reproduced exit 1 and the
  diagnostic string byte-for-byte (§6).
- **All LIMITATIONS adabasic line-refs** (:51, :59-62, :64-72, :70-72, :74-77, :78-81, :85-97,
  :99-121, :124-131, :14-20, :23) — exact against my full source read (§1 table).
- **"artifact accepts no spends"** — verified: zero `ACCEPT` statements; both branches end in
  `REJECT` (my operational-line listing).
- **"requestedAmount > 0 (:51) and the vested-amount bound (:78-81) … ride in the rejected
  remainder"** — true (no payload binding exists; the arm rejects unconditionally).
- **Boundary-strengthening claim (LD-A3 vs `BigInt(0)` sentinel)** — both halves verified
  (§1: Contexts.scala:1175-1178; Phase 8 LD-A3 text).
- **"no schema products resolve at this base"** — verified by my greps (§2).
- **"deliberately distinct from sibling CU-041's VestingDatumV1 (the aiken vesting shape)"** —
  verified (vesting.ak:13-20 vs Config :14-20, §1).
- **"CU-040's comment-only style"** — verified (CU-040 `.abas` `CASE InitiateWithdrawal`, §3).
- **"Parse route … NOT run — prohibited for this lane (controller verifies)"** — consistent with
  the work-order law ("Lanes do not run builds or parse commands", WORK-ORDER-TEMPLATE.md, my
  read) and with VERIFICATION.md's controller-gate framing; no claimed-but-unrun check exists.
- **"Non-spend purposes reject at the SPENDING purpose constraint"** — LD-A3 verbatim support
  ("require the Spending ScriptInfo constructor").
- **SOURCE.md** fields all match the ledgers and my hashes (§5 table); "Provenance verified by
  lane: yes" is a lane-process claim I **cannot** test (self-report absent by design) — the
  underlying provenance facts are independently true, so nothing rests on it.
- **N-1 (minor, non-blocking, records parity):** the adabasic LIMITATIONS section has no explicit
  "source error strings dropped/collapsed" entry, though the unit's cardalog (:51) and pascard
  (:79) sections and the sibling CU-040 adabasic section (:11, "The source's ~30 inline error
  strings collapse to one REJECT message per arm plus owe-comments") each carry one. Nothing is
  hidden — every `require` site whose message disappeared is itself line-enumerated
  (`.abas:29-34`; LIMITATIONS :10-14), the collapse is entailed by the recorded reject-all
  posture, and the CU-038-r1-REVISE treatment ("reworded as quoted REJECT strings; policy
  content preserved") shows the convention. Error strings carry no acceptance semantics, so
  this is not a class-1 omission and not dishonesty; suggested one-line addition in §0 (optional).
- **N-2 (caveat, non-blocking):** the pinned-copy grounding is cited as "pinned library copy
  scalus3/scalus ea3f939bdc3b" and is true of that copy; the template's build pins
  `scalusVersion = "0.18.2"` (build.sbt:6, my read) and the 0.18.2 ↔ ea3f939bdc3b identity is
  not establishable from the corpus (no network fetch; §8). The pinned copy's own deprecation
  note corroborates the sentinel semantics independently. The artifact's phrasing claims exactly
  what I could verify — honest.

## 5. License/provenance (blocking) — 2 findings (the REVISE drivers)

Header field-by-field (`.abas:1-12`) against the dispatch data, the catalogue/units/coverage
rows, the pinned checkout, and my own hashes:

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-042-cardano-foundation-template-vesting-scal | ✓ (dispatch + units.jsonl `unit_id`) |
| corpus-row | CC-0042 | ✓ (dispatch + catalogue `contract_id`) |
| source-repo | cardano-foundation/cardano-templates | ✓ (units.jsonl `source.repo`) |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | ✓ (dispatch + units.jsonl) |
| source-path | vesting/fullstack/scalus/VestingValidator.scala | ✓ (units.jsonl; file exists at that path in the pinned checkout — my read) |
| source-sha256 | 3112661a…79534367 | ✓ **my shasum of the corpus file matches** dispatch, header, SOURCE.md:9, units.jsonl |
| license | MIT | ✓ (units.jsonl/catalogue `"license": "MIT"`; pinned checkout `LICENSE` reads "MIT License / Copyright (c) 2025 Cardano Foundation" — my head; A8 hygiene: no GPL/AGPL, no user decision needed) |
| purpose | spending | ✓ (A9; source is spend-only, §1) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ (dispatch pin; campaign.lock.json `campaign_base_commit`, my read; ancestor of HEAD) |
| date | 2026-09-22 | **F-1 ✗** (§0 correction 1) |
| lane | w1-cc-0042-adabasic | **F-2 ✗** (§0 correction 2) |
| reviewer | queued | ✓ correct — this is round 1: `grep -c CU-042 corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → **0**, and no prior CU-042 dossier existed under `reviews/` (my `ls`; I created this one). ABA-24(1): lanes write `queued`; only the controller fills it after ACCEPT. The dispatch's rule (queued-plus-reviewer-id only after an earlier round) is satisfied by bare `queued`. |

- **F-1 (class 5, blocking → REVISE):** header date `2026-09-22` (`.abas:10`) is false as the A1
  translation date: SOURCE.md:12 says 2026-09-23, the coverage.jsonl row says `"date":
  "2026-09-23"`, and the physical timeline forbids 2026-09-22 (unit created by `d22c4a3d6` at
  2026-09-23 09:36:35 +0900; artifact mtime 2026-09-23 11:08:39 +0900; committed `6697c680e` at
  13:03:14 +0900 — all my runs). Provenance: a stale controller work-order pin (all 34 corpus
  `.abas` headers carry `date: 2026-09-22` — my census; for the pilot units that value matches
  their SOURCE.md files, for W1 it does not), disclosed by this unit's own cabol LIMITATIONS
  ("Header date pinned to 2026-09-22 per the ask, not today (2026-09-23)"). Not covered by any
  adjudication routing it elsewhere (S-9 is lane-id-specific).
- **F-2 (class 5, blocking → REVISE):** header lane `w1-cc-0042-adabasic` (`.abas:11`) ≠
  coverage.jsonl `w1-cu-042-adabasic`, and is CC-row-based — the pattern ABA-24(2) retires
  (S-9 census). Evidence: `.abas:11`; the coverage.jsonl CU-042/adabasic row (my read);
  `sections/adabasic.md:402-404`. Adjudication note: pilot-t17 S-9 (`reviews/pilot-t17/REVIEW.md`,
  my read: "Lane-id scheme mismatch confirmed … keep it at the integration gate") routes the
  *reconciliation work* to the controller and protected already-accepted pilot verdicts (§9
  non-re-litigation); it does not waive ABA-24(2) — the rule enacted **after** S-9, in v1.1
  (commit `e7d9a30f7`, 2026-09-23 09:12 +0900, **before** W1 authoring) — for W1 cells not yet
  recorded accepted. Rubric class 5 scores the artifact's header data ("missing or wrong header
  data → REVISE"), and against the operative rule plus the ledger of record this token is wrong.
  I also record the CU-022 reviewer's observation (my own check of ABA-24(2)'s literal
  `wave-<unit-slug>-adabasic` shape vs the ledger's abbreviated `w1-cu-042-adabasic`): the
  matching-coverage.jsonl clause is the only well-defined test, and the correction above
  satisfies it.
- **N-3 (controller reconciliation, non-blocking for the corrections themselves):** F-1/F-2 are
  **campaign-wide, controller-injected**, not lane-specific: my census of all 34 corpus `.abas`
  headers shows every one cc-based (`w1-cc-NNNN-*` / `pilot-cc-NNNN-*`) with `date: 2026-09-22`
  and `reviewer: queued`, while every coverage.jsonl lane is cu-based; the controller's own
  mechanical gate passed these tokens (`"gate_verdict": "OK"` on this artifact's coverage row);
  WORK-ORDER-TEMPLATE.md leaves `<LANE-ID>`/`<YYYY-MM-DD>` as controller-filled placeholders.
  The round is currently **split on identical facts**: CU-022-adabasic ACCEPT (lane-id referred
  to the integration gate per S-9; date not substantively examined), CU-040-adabasic class-5
  PASS (lane-token conflict recorded as systemic S-1; REVISE driven by a fidelity trace defect),
  CU-038-adabasic REVISE (both tokens blocking). My verdict follows the rubric's class-5 text
  and ABA-24(2); the controller should reconcile the split (and the ABA-24(2)-shape vs
  ledger-shape imprecision) before recording W1 verdicts, and may prefer one mechanical sweep +
  re-gate over per-cell fresh lanes — remedy mechanics are controller-owned; per L-5 the
  correction of this artifact goes to a fresh lane with these notes attached.
- **N-5 (controller metadata, non-blocking, outside this cell):** W1-selection.md:64 and the
  units.jsonl/catalogue notes label CU-042 "Scalus twin of pilot SMOKE CU-041 — same
  owner-clawback / beneficiary-after-`lock_until` shape" / "same semantics from a second
  independent source". That is false of the hash-verified source (linear prorated schedule,
  redeemer amount, double-satisfaction guard, beneficiary accounting, continuation legs; no
  clawback, no `lock_until` — my full read; CU-041's vesting.ak:13-20 is the clawback/lock_until
  shape). The artifact did **not** inherit the error — it translated the actual file and its
  schema note explicitly distinguishes CU-041's shape (`.abas:60-65`). Selection/registry
  metadata correction is controller-owned.
- SOURCE.md otherwise carries the full A1 dataset correctly (row id, repo, pin, path, sha256,
  license, base commit, date 2026-09-23, per-language artifact paths, category/wave matching
  units.jsonl "Time-locked payment"/"W0-candidate" + W1-selection.md row 9) — no SOURCE.md
  correction needed; it is the *artifact header* that is out of line with it.

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced

- My run, from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.abas
  → examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.abas:68:1: [ABAS-E2101] TARGET requires a dotted target name
  → EXIT=1
  ```
  **Byte-identical** to VERIFICATION.md's recorded command target, exit (1), mechanical state
  (`parse-rejected-route-prelock`), and first diagnostic line — including the position the
  dispatch quotes. Line 68 is `TARGET PlutusV3` (my line check) — the fixture-spelled locked
  form, so the rejection is the pre-lock route meeting the locked surface: evidence, not a
  defect (rubric §5; `sections/adabasic.md:29-33`). No weakening requested or permitted.
- Binary present and not stale (no build run — barred): `_build/install/default/bin/adabasic` →
  `_build/default/src/adabasic/adabasic_main.exe`, exe mtime 2026-09-14 08:45; last commit
  touching `src/adabasic` is `a9e0cadcf` (2026-09-13); `git log a9e0cadcf..HEAD -- src/adabasic`
  → 0 commits; `git status --porcelain src/adabasic` → clean (my runs). The executable reflects
  current `src/adabasic`.
- VERIFICATION.md carries command, exit, state, diagnostic, date (2026-09-23), and the
  surface-baseline pin `2c2700dcc…` plus the mechanical-state law preamble (A5); nothing
  unlogged, no failure hidden; the preamble correctly reserves `accepted-pending-route` to
  senior review — supplied here.
- **A6 determination: confirmed (a6_confirmed = true)** — (a) every locked-surface form the
  artifact uses is authority-sanctioned (§2 table), and (b) the parse failure is reproduced by
  me and logged. Both rubric-§5 conditions hold. Because the verdict is REVISE, the cell is not
  recordable now; once corrections 1–2 are applied exactly (comment tokens only, body :67–97
  unchanged) and the controller re-gates, this A6 confirmation carries over and the artifact is
  recordable as **accepted-pending-route** without further review of the unchanged bytes.

## 7. Checks run (all executed this session; commands verbatim or summarized python)

1. `shasum -a 256` on the artifact and the corpus source file — both match the dispatch values.
2. Full reads: corpus source `.scala` (145 lines), artifact `.abas` (97 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, `REVIEW-RUBRIC.md`, `sections/adabasic.md` (incl. v1.1
   ABA-21..24), locked fixture, WORK-ORDER-TEMPLATE.md (header spec + lane laws), plan §8
   A1/A10-A12 excerpt, CU-017 `.abas` (header + full ladder), CU-040 `.abas` (:55-120 +
   LIMITATIONS adabasic), CU-041 `.abas` (:13-58) + `vesting.ak` datum block, CU-022 `.abas`
   (:1-13), w1-r1 reviews for CU-038 (full), CU-022 + CU-040 (targeted greps), pilot-t17
   REVIEW.md §8-§10 (S-1..S-9 + non-re-litigation), t17-r3 CU-041 review header/§0.
3. `_build/install/default/bin/adabasic parse <artifact>; echo EXIT=$?` → diagnostic + `EXIT=1`
   (byte-identical to VERIFICATION.md).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide
   tier-1 claim and campaign.lock.json `locked_fixture_digests`).
5. python HTML→text extraction over `PHASE8-DESIGN-ACTIONS.html` — LD-A3 checked-meaning table
   (TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM, Ctx.Signers/IN, Ctx.ValidityStart bound
   semantics, comment forms) and the LD-A4 `SELECT CASE REDEEMER … CASE ELSE … END SELECT`
   supplemental example found verbatim; FAM-1/FAM-2 text extracted.
6. `sed -n '1080,1200p'` on the pinned scalus `ea3f939bdc3b` `v3/Contexts.scala` — `isSignedBy`
   = `signatories.contains` at :1093-1094; `getValidityStartTime` :1175-1178 with `case _ =>
   BigInt(0)`; deprecation note corroborating the sentinel reading. Pin confirmed via
   `manifest/pins.lock.json` (GH-0079, `commit_sha ea3f939bdc3beb9e…`) and the checkout's
   `.corpus-provenance.json`; template `build.sbt:6` `scalusVersion = "0.18.2"` read.
7. Reads (READ-ONLY, no ledger written) of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   (all five CU-042 rows), `units.jsonl` (CU-042 row), `catalogue-map.jsonl` (CC-0042 row),
   `campaign.lock.json`, `review-log.jsonl` (`grep -c CU-042` → 0), `waves/W1-selection.md`
   (CU-042 rows :64, :86).
8. Header censuses (grep/python): all 34 corpus `.abas` — lane tokens (34/34 cc-based), dates
   (34/34 `2026-09-22`), reviewer (34/34 `queued`); all 34 coverage adabasic rows — lane tokens
   (34/34 cu-based).
9. python whitespace/indent audit of the artifact: 97 lines, 0 tabs, 0 trailing-whitespace, 0
   non-multiple-of-4 indents among operational lines; full operational-line listing (:67-97);
   line 68 content = `TARGET PlutusV3`.
10. `grep -rl 'ConfigV1' src/ test/` → 0 hits; `grep -rl 'VestingDatumV1' src/` → 0 hits
    (no schema product resolves at base).
11. git (read-only): `merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git log -1 --date=iso`
    for `2c2700dcc`, `d22c4a3d6` (2026-09-23 09:36:35 +0900), `e7d9a30f7` (09:12:00),
    `6697c680e` (13:03:14); artifact file history (`git log -- <artifact>` → only `6697c680e`);
    `git status --porcelain` on the unit directory → clean (0 lines); `stat -c %y` artifact
    mtime → 2026-09-23 11:08:39 +0900.
12. Binary freshness: exe mtime 2026-09-14 08:45; `git log a9e0cadcf..HEAD -- src/adabasic` → 0;
    `git status --porcelain src/adabasic` → 0.
13. `head -4` of the pinned checkout `LICENSE` → "MIT License / Copyright (c) 2025 Cardano
    Foundation".
14. `shasum -a 256` of the evidence files pinned in this dossier's `SHA256SUMS`.
15. `ls` of `reviews/` and `reviews/w1-r1/` — no prior CU-042-adabasic dossier existed; mine
    created with `mkdir -p` (only write target, with this file + SHA256SUMS).

## 8. What I did NOT check

- The other four languages' gates in VERIFICATION.md (cabol/cardalog/karda/pascard diagnostics
  read but **not re-run** — outside this cell's mandate).
- No `dune build`/`make`/tests (barred by the dispatch); the parse gate used the pre-existing
  binary; freshness established only via mtime + git history (check 12), not a rebuild.
- `scripts/test/family/check_locked_fc01_sources.py` drift gate — not run; I verified the
  fixture's sha256 directly instead (check 4).
- Upstream GitHub (`cardano-foundation/cardano-templates` @ `cbc86fc5…`, `scalus3/scalus` @
  `ea3f939…`) — no network fetch; provenance rests on the hash-verified local corpus checkout +
  manifest pins. Consequently the `0.18.2` ↔ `ea3f939bdc3b` tag/commit identity is **not
  established** (N-2); the artifact's claims are phrased against the pinned copy, which I did
  verify.
- Lane-process claims resting on the absent self-report ("Provenance verified by lane: yes"; the
  exact work-order pin text behind the `date: 2026-09-22` token — inferred from the wave-wide
  census plus this unit's cabol LIMITATIONS disclosure, not from a work order in the repo).
- Semantic equivalence is my manual analysis of two policy texts, not a machine-checked proof
  (no compiler resolves the locked surface at base).
- STATUS.md, the migration ledgers, and ledger integrity beyond the CU-042 rows and the
  lane/date/reviewer censuses — not audited.
- Sibling review dossiers beyond CU-038 (full), CU-022/CU-040 (targeted), pilot-t17 §8-§10,
  t17-r3 CU-041 (header/§0) — used only to document the round's treatment of identical
  controller-injected tokens; my findings rest on my own evidence.

## 9. Findings summary

| id | class | severity | summary |
|---|---|---|---|
| F-1 | 5 license/provenance | blocking (REVISE) | header date `2026-09-22` (`.abas:10`) contradicts SOURCE.md:12, coverage.jsonl (`"date": "2026-09-23"`), and the creation timeline (unit commit 2026-09-23 09:36, mtime 11:08, authoring commit 13:03) — correct to `2026-09-23` |
| F-2 | 5 license/provenance | blocking (REVISE) | header lane `w1-cc-0042-adabasic` (`.abas:11`) ≠ coverage.jsonl `w1-cu-042-adabasic`; CC-row pattern retired by ABA-24(2)/S-9 — correct to `w1-cu-042-adabasic` |
| N-1 | 4 honesty | note | adabasic LIMITATIONS lacks the sibling-convention "source error strings collapsed" line; entailed by recorded posture, nothing hidden; optional one-line addition |
| N-2 | 1 fidelity | note | `0.18.2` ↔ `ea3f939bdc3b` identity not establishable from the corpus; artifact's pinned-copy phrasing is accurate; deprecation note corroborates the sentinel semantics |
| N-3 | 5 license/provenance | note | F-1/F-2 are campaign-wide controller-injected tokens (34/34 headers, gate_verdict OK); round split CU-022 ACCEPT / CU-040 systemic-S-1 / CU-038 REVISE needs controller reconciliation; sweep-vs-fresh-lanes is controller-owned |
| N-4 | 2 surface legality | note | `USES ConfigV1` resolves to nothing at base (as does the fixture's own module); disclosed stand-in consistent with accepted sibling practice — infrastructure gap, not an artifact defect |
| N-5 | — | note (controller metadata) | W1-selection.md:64 / units+catalogue notes mislabel CU-042 as CU-041's clawback/lock_until twin; artifact correctly translated the actual source and distinguished the shapes |

Classes 1, 2, 3, 6: zero findings. Class 4: zero blocking findings. Class 5: F-1, F-2 ⇒
**REVISE** per rubric §2, with the exact two-token correction list in §0, explicit do-not-change
notes so the fresh lane cannot over-correct, and a6_confirmed = true carrying over to the
corrected bytes. Maximum 2 revise rounds (L-5): this was round 1.

# VERDICT: ACCEPT — CU-042-cardano-foundation-template-vesting-scal × adabasic (W1 RE-REVIEW round 2, FINAL)

- reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session
  model), fresh context — interim reviewer per the user's 2026-09-23 directive while the
  qwen3.8-max quota is exhausted (resets 2026-10-04 16:00 UTC); same review laws (fresh context
  per review, reviewer never the author, verdicts ACCEPT | REVISE | REJECT with evidence)
- dispatch date: 2026-09-22 (W1 round-2 series); session executed 2026-09-24 host time
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified an
  ancestor of HEAD (`git merge-base --is-ancestor 2c2700dcc… HEAD` → true, my run); HEAD is
  `fccd5ef18` ("corpus-idiomatic: W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer
  dossiers, gates re-run"), branch `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.abas`
  sha256 `00af191b23fee5b629de192bc41361d6e5e28f836c0473c05092296d3c4f342e` — **verified by my own
  `shasum -a 256` this session; matches the dispatch value and the re-stamped coverage.jsonl row
  (`artifact_sha256 00af191b…`, `gate_verdict OK`, my read)**; working tree clean for the unit
  directory (`git status --porcelain <unit dir>` → empty, my run)
- round-1 dossier: `reviews/w1-r1/CU-042-cardano-foundation-template-vesting-scal-adabasic/`
  (verdict REVISE, qwen3.8-max, findings F-1/F-2, both class-5 header-token corrections;
  a6_confirmed true with an explicit carry-over clause). Round-1 verdict recorded in
  `review-log.jsonl` (`review_id w1-r1-CU-042-cardano-foundation-template-vesting-scal-adabasic`,
  verdict REVISE, a6_confirmed true — my read this session) and in the coverage row
  (`"review": "REVISE (W1 round 1) — corrections applied; round-2 re-review queued"`,
  `"revision": "w1-r1-revise (2026-09-23)"` — my read).
- **a6_confirmed: true** — (a) every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (§2 table, each sanction re-derived by me this session),
  and (b) the route parse failure is reproduced by me byte-identically and logged in
  VERIFICATION.md (§6). Both rubric-§5 conditions hold on the revised bytes. Controller
  disposition: **accepted-pending-route**.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w1-r2/CU-042-cardano-foundation-template-vesting-scal-adabasic/`). No
  campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md), `src/`, `test/`, `Makefile`, `examples/` file,
  FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or locked-surface-migration file was
  created, modified, or staged; the artifact and its companions were not modified; no corpus code
  executed (corpus files read and hashed only); git used read-only (`show`, `diff`, `log`,
  `merge-base`, `status --porcelain`); no `dune build`/`make` (the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).
  Bias control: the translator's self-report is not in the repo and was not requested or
  reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md claims were audited against reality and
  credited as proof nowhere.

## Dossier provenance note (supersedes an interrupted prior round-2 draft)

This dossier directory already contained a `REVIEW.md`/`SHA256SUMS` pair (mtime 2026-09-24
00:16) authored by **qwen3.8-max** in the W1 round-2 run that the 2026-09-23 quota exhaustion cut
off mid-flight. Per the user's 2026-09-23 directive, dossiers recorded from this window must name
GLM-5.3-Flash — never misstate reviewer provenance — so my review below **replaces** that draft
as the dossier of record for this cell. I read its header before overwriting (to document this
note honestly) and credited none of it as proof: every check recorded in §7 was executed by me
this session. (For the controller's reconciliation only: the superseded draft had also reached
ACCEPT / a6_confirmed true on the same revised bytes; the disposition below is independently
derived.)

## 0. Verdict in one paragraph

Both round-1 blocking corrections are applied **exactly**: a byte-level diff of the round-1
pinned bytes (git blob at `6697c680e`, sha256 `cdb5b64fa4a38f1e714919686591694c06f22d6eb66a466a8c562c04b87cf6f1`
— equal to the round-1 dossier's `SHA256SUMS` line 1, verified by my `git show | shasum`) against
the revised bytes shows precisely two changed lines — `' date: 2026-09-22` → `' date: 2026-09-23`
(:10, correction F-1) and `' lane: w1-cc-0042-adabasic` → `' lane: w1-cu-042-adabasic` (:11,
correction F-2) — and nothing else (`diff` → only `10,11c10,11`, exit 1, my run). The file stays
97 lines, line 68 stays `TARGET PlutusV3`, the policy body (:67–97) and the rationale comments
(:14–65) are byte-identical, so the round-1 do-not-change list was honored and the round-1 A6
carry-over clause is satisfied on its own terms — and independently re-established below. The
optional round-1 N-1 records improvement was applied too (LIMITATIONS.md adabasic :19 now carries
the source-error-string-collapse bullet). I re-scored all six classes from scratch on the revised
bytes (full source re-read, fresh LD-A3/LD-A4 extraction, fresh fixture/style-guide/ledger
checks, my own gate run) and find **zero findings in all six classes**. Verdict: **ACCEPT**. The
mechanical parse state is `parse-rejected-route-prelock` (exit 1, reproduced by me), so the
controller records **accepted-pending-route**. No further correction is requested; this was the
final revise round (L-5).

## 1. Fidelity (blocking) — PASS, zero findings

Source read **in full** this session (145 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/fullstack/scalus/VestingValidator.scala`,
sha256 `3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367` — **matches the
dispatch's expected value, the artifact header :6, SOURCE.md:9** (my `shasum -a 256`).

Leg-by-leg trace, every line-ref verified against my own read of the source:

| Source leg | Lines | Disposition | Recorded |
|---|---|---|---|
| `Config(beneficiary, startTimestamp, duration, initialAmount)` datum | :14-20 | shape documented in header comment; carried by the `DIM` | `.abas:16-18, :60-65`; LIMITATIONS :17 |
| `Action(amount)` redeemer | :23 | constructor discrimination via `SELECT CASE`; amount unreadable (no payload binding, ABA-20 row 2) | `.abas:18-19, :52-57`; LIMITATIONS :10 |
| `spend` entry, datum `getOrFail(DatumNotFound)` + `to[Config]` | :41-48 | expressed: `DIM VestingConfig AS Config = Ctx.Datum` (`.abas:76`); missing/malformed datum rejects at the DIM per LD-A3/ABA-07 | `.abas:73-75`; header :34-35 |
| redeemer decode `to[Action]` — fails on any non-Action data | :49 | expressed: `CASE Action` … `CASE ELSE REJECT "unsupported redeemer"` (`.abas:78-95`) | `.abas:52-57, :91-94` |
| `require(requestedAmount > 0)` | :51 | inexpressible (payload unreadable); rides the rejected remainder | `.abas:29-30, :55-57, :83-85`; LIMITATIONS :10 |
| single-vesting-input double-satisfaction guard (`findOwnInputsByCredential…length === BigInt(1)`) | :59-62 | inexpressible (no input scanning/list length); fail closed | `.abas:30-31`; LIMITATIONS :12 |
| `contractAmount`, `contractOutputs`, `txEarliestTime`, `released`, `availableAmount` | :64-72 | inexpressible (no input value/lovelace access, no arithmetic) | `.abas:31`; LIMITATIONS :11, :13 |
| `require(isSignedBy(beneficiary))` | :74-77 | **expressible and expressed**: `REQUIRE VestingConfig.Beneficiary IN Ctx.Signers` (`.abas:89`), source order | `.abas:80-82`; LIMITATIONS :18 |
| `require(requestedAmount <= availableAmount)` | :78-81 | inexpressible; fail closed | `.abas:31-32, :84-85`; LIMITATIONS :10 |
| beneficiary ada conservation `adaInOutputs === requestedAmount + adaInInputs − fee` | :83-97 | inexpressible (no output/input scanning, value, or fee access); fail closed | `.abas:31-32`; LIMITATIONS :13 |
| full-vs-partial branch `requestedAmount === contractAmount` | :99 | inexpressible (equality against unavailable amount); inside the rejected remainder | `.abas:32-34`; LIMITATIONS :14 |
| continuing-output legs: exactly one output (:101), address pin (:108), whole-value preservation incl. native tokens (:113-116), inline-datum preservation (:118-121) | :99-121 | inexpressible; fail closed | `.abas:32-34`; LIMITATIONS :14 |
| `linearVesting` piecewise schedule (0 before start; full at/after start+duration; prorated `initial*(t−start)/duration` else) | :124-131 | documented exactly (`.abas:20-24`); not computed (no arithmetic); no reachable gate | LIMITATIONS :11 |
| error-message inline vals | :134-144 | collapse to two REJECT strings | LIMITATIONS :19 (round-1 N-1 line now present) |

- **No silent simplification**: every dropped leg has a LIMITATIONS entry and/or header comment
  with exact source lines; every line-ref I checked is exact.
- **Purpose never swapped (A9)**: the source defines only `spend` (:41-46); header `purpose:
  spending` (`.abas:8`); `SPENDING CONTEXT Ctx` spelled (`.abas:72`); non-spend purposes recorded
  as rejecting at the purpose constraint (`.abas:58`; LD-A3).
- **Posture: ABA-22 rung (b), correct rung.** Zero `ACCEPT` statements (my audit of all 15
  operational lines, §7); both branches end in `REJECT`. Rung (a) — accepting on the signature —
  would authorize the unbounded drain the source's amount legs (:51, :78-81), conservation legs
  (:83-97), and continuation legs (:99-121) forbid; the artifact says exactly this
  (`.abas:85-88`). Reject-all is the ABA-22-sanctioned posture when the whole policy is
  inexpressible (CU-017 DO precedent).
- **Net acceptance relation stated and analytically true (ABA-22 hard requirement)**:
  LIMITATIONS :9 and `.abas:38-41` — the artifact accepts no spends; the source accepts
  correctly-formed vested withdrawals; ∅ ⊊ source-accepts ⇒ strictly stronger. ✓
- **No-time-fence decision sound**: my full read confirms the source has no standalone time
  `require` — `txEarliestTime` (:68) feeds only `linearVesting` (:72, :124-131). LIMITATIONS :15
  records why a spelled `Ctx.ValidityStart` comparison would tighten without grounding
  (pre-start surplus-corner spends, `released < 0` at :70, are source-accepted). ABA-21 not
  implicated (no validity comparison spelled; no vodka/opshin/sidan helper in this source).

## 2. Surface legality (blocking) — PASS, zero findings; A6 sanction confirmed form-by-form

Complete operational inventory (15 lines, :67–97; my python listing, §7):

| Artifact form (lines) | Sanction (all re-verified this session) |
|---|---|
| `'`-comment provenance block + prose rationale (1-65) | fixture comment form (`family_vesting_claim.abas:9`); ABA-02/ABA-18; LD-A3 "AdaBasic comments start with apostrophe or REM" (my Phase 8 extraction) |
| `CONTRACT FamilyVesting` / `END CONTRACT` (67, 97) | fixture :1,:15; ABA-01 |
| `TARGET PlutusV3` (68) | fixture :2; ABA-03 (locked spelling; the DON'T is dotted pre-lock `Cardano.PlutusV3`); LD-A3 |
| `USES ConfigV1` (69) | fixture :3 (`USES VestingDatumV1`); ABA-03; LD-A3 "The grammar accepts one module name per line" (my extraction); stand-in disclosed `.abas:60-65` |
| `VALIDATOR Vesting` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (71, 72, 96) | fixture :5-6,:14; ABA-04; LD-A3 |
| `DIM VestingConfig AS Config = Ctx.Datum` (76) | fixture :7 verbatim shape; ABA-07; LD-A3 ("DIM … AS … = …" typed-local form; failed decode never reaches policy) |
| `SELECT CASE REDEEMER` / `CASE Action` / `CASE ELSE` / `END SELECT` (78, 79, 91, 95) | LD-A4 supplemental example verbatim shape (my extraction this session: "SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund REJECT … CASE ELSE REJECT \"unsupported redeemer\" END SELECT"); ABA-12; explicit `CASE ELSE` as LD-A4 requires ("The compiler never manufactures a branch" — my extraction) |
| `REQUIRE VestingConfig.Beneficiary IN Ctx.Signers` (89) | fixture :10 verbatim shape; ABA-15; LD-A3 (`IN` typed membership; `Ctx.Signers` sanctioned projection); identity read from decoded datum (ABA-16, FAM-2) |
| `REJECT "withdrawal cannot be verified"` / `REJECT "unsupported redeemer"` (90, 94) | LD-A4 example (second string verbatim); ABA-06 (quoted message, no numeric codes); ABA-22 house pattern |
| bare `REDEEMER` selection only — no payload binding anywhere | ABA-20 row 2 ("Use only the LD-A4 shape; otherwise gap") — gap recorded, not invented around |

- **No invented syntax**: no `WITH`, no `MATCH/WHEN`, no loops/`SUM`, no `TRANSACTION_*` builtins,
  no in-file `TYPE`/`CONST`, no `REQUIRE … ELSE`, no numeric REJECT codes, no line continuations,
  no `IMPORT`, and no `Ctx.*` members beyond the sanctioned `Ctx.Datum` (via the DIM) and
  `Ctx.Signers` (:89). `Ctx.ValidityStart` correctly absent (§1 no-time-fence).
- **No cross-language leakage / pseudo-imports / embedded UPLC (A7)**: full-file read; apostrophe
  comments only; single locked surface (ABA-19 ✓).
- **`USES ConfigV1` stand-in**: my own greps this session — `grep -rl 'ConfigV1' src/ test/` → 0
  hits; `grep -rl 'VestingDatumV1' src/` → 0 hits: **no schema product resolves at this base**,
  exactly as disclosed (`.abas:60-65`; LIMITATIONS :17); uniform campaign-infrastructure gap, not
  an artifact defect (round-1 N-4 stands).
- **Route behavior judged as evidence, not defect**: the pre-lock route's first diagnostic lands
  on line 68 = `TARGET PlutusV3` (my line check) — the fixture-sanctioned locked spelling the
  route predates (`sections/adabasic.md:29-33`: at base the route rejects the locked fixture
  itself). No weakening requested or permitted (ABA-03 DON'T).

## 3. Idiomaticity (quality) — PASS, zero findings

- **Naming (ABA-17)**: `CONTRACT FamilyVesting` (sibling-twin house practice: CU-041 `FamilyVesting`,
  CU-039/CU-040 `FamilyVault` — same-category twins drop the source-language qualifier);
  `VALIDATOR Vesting` (one PascalCase role name; LD-A3: no ABI meaning); short `Ctx`;
  PascalCase typed local `VestingConfig` and datum field `Beneficiary`; keywords UPPERCASE.
- **Layout (ABA-18)**: my mechanical audit (§7): 97 lines, 0 tabs, 0 trailing whitespace, all 15
  operational lines indented a multiple of four (validator body 4, SELECT 4, CASE 8, case bodies
  12); one statement per line; apostrophe rationale comments with source-line citations.
- **Policy order (ABA-10)**: datum decode → redeemer discrimination → signature leg → fail-closed
  REJECT, matching source order (:47-49 → :74-77 → rest).
- **House REJECT idiom (ABA-22)**: "withdrawal cannot be verified" follows the CU-017/CU-040
  "<arm> cannot be verified" pattern; "unsupported redeemer" is LD-A4's verbatim string.
- **The spelled inert `REQUIRE` before the fail-closed `REJECT` (:89-90) stays**: round-1
  adjudicated it legal, disclosed (`.abas:80-88`, LIMITATIONS :18), semantically inert (every
  path rejects), and fidelity-positive (the one expressible source leg :74-77 remains traceable
  in code, in source order). The revised bytes leave it untouched; no rewrite requested. A revise
  lane harmonizing it away would have been over-correction — moot, since nothing else changed.

## 4. Honesty (blocking) — PASS, zero findings

Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim audited against reality; none
credited as proof:

- **VERIFICATION.md adabasic block is not fabricated**: my own gate run reproduced exit 1 and the
  diagnostic byte-for-byte (§6).
- **All adabasic LIMITATIONS line-refs** (:51, :59-62, :64-72, :70-72, :74-77, :78-81, :85-97,
  :99-121, :124-131, :14-20, :23, :134-144) — exact against my full source read (§1 table).
- **"artifact accepts no spends"** — verified: zero `ACCEPT` statements, both branches `REJECT`
  (my operational-line audit).
- **Boundary-strengthening claim** (LIMITATIONS :16): verified in the corpus's pinned Scalus copy
  by my `sed`: `Contexts.scala:1093-1094` = `def isSignedBy… = self.signatories.contains(pubKeyHash)`
  (beneficiary leg ≡ `IN Ctx.Signers` ✓); `:1175-1178` = `getValidityStartTime` with
  `case _ => BigInt(0)` (missing-lower-bound sentinel ✓), surface `Ctx.ValidityStart` rejects
  instead (LD-A3). The claim is phrased against "the pinned library copy" and is true of it
  (round-1 N-2 caveat on the template's own `scalusVersion = "0.18.2"` vs master pin remains
  non-blocking and outside the artifact's phrasing).
- **"no schema products resolve at this base"** (LIMITATIONS :17) — verified by my greps (§2).
- **Round-1 N-1 optional line** — now present (LIMITATIONS :19, error-string collapse with the
  correct :134-144 ref); the records-parity note is closed.
- **`reviewer: queued`** (`.abas:12`) — correct, not stale: WORK-ORDER-TEMPLATE.md:122-123 ("The
  lane always writes the literal `reviewer: queued`" — filled only by the controller after senior
  review) and ABA-24(1) (never self-fill). My census: all 34 corpus `.abas` headers — including
  every artifact the revise sweep touched — carry bare `queued`; none carries a reviewer id yet.
  The dispatch's "queued-plus-reviewer-id only after an earlier round" describes the
  controller's fill at recording time, not a lane-editable state; the correct value on these
  bytes is `queued`.
- **Unit-level observation (controller scope, not a cell defect)**: the sibling cabol artifact in
  this unit still carries the old tokens (`' date: 2026-09-22` / `' lane: w1-cc-0042-cabol`, my
  `sed`), and LIMITATIONS.md:39's cabol note ("Header date pinned to 2026-09-22 per the ask")
  accurately describes it — the shared record is consistent; that cell's own round-2 review is a
  separate dispatch.

## 5. License/provenance (blocking) — PASS, zero findings (both round-1 corrections verified applied)

Header field-by-field (`.abas:1-12`) against the dispatch, the ledgers, the pinned checkout, and
my own hashes:

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-042-cardano-foundation-template-vesting-scal | ✓ (dispatch + units row) |
| corpus-row | CC-0042 | ✓ (dispatch) |
| source-repo | cardano-foundation/cardano-templates | ✓ |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | ✓ |
| source-path | vesting/fullstack/scalus/VestingValidator.scala | ✓ (file exists at that path in the pinned checkout — my read) |
| source-sha256 | 3112661a…79534367 | ✓ **my shasum of the corpus file matches** dispatch, header, SOURCE.md:9 |
| license | MIT | ✓ (pinned `LICENSE` head: "MIT License / Copyright (c) 2025 Cardano Foundation" — my run; A8 hygiene ✓) |
| purpose | spending | ✓ (A9; source is spend-only, §1) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ (dispatch pin; ancestor of HEAD — my `merge-base` run) |
| date | 2026-09-23 | ✓ **F-1 corrected exactly** (§0 diff); now matches SOURCE.md:12 and the coverage row (`"date": "2026-09-23"`, my read) |
| lane | w1-cu-042-adabasic | ✓ **F-2 corrected exactly** (§0 diff); now matches the coverage row's lane (my read) and ABA-24(2)'s matching-coverage.jsonl test |
| reviewer | queued | ✓ correct — see §4 (template :122-123 + ABA-24(1); census 34/34 bare `queued`) |

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced on the revised bytes

- My run this session, from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.abas
  → examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.abas:68:1: [ABAS-E2101] TARGET requires a dotted target name
  → EXIT=1
  ```
  **Byte-identical** to VERIFICATION.md's recorded command target, exit (1), mechanical state
  (`parse-rejected-route-prelock`), and first diagnostic line — including the position the
  dispatch quotes. VERIFICATION.md is stamped "2026-09-23 (regenerated after W1 revise round 1)"
  and carries the mechanical-state law preamble plus the surface-baseline pin (A5). Line 68 is
  `TARGET PlutusV3` (my line check) — the fixture-spelled locked form, so the rejection is the
  pre-lock route meeting the locked surface: evidence, not a defect (`sections/adabasic.md:29-33`).
- Binary present and not stale (no build run — barred): `_build/install/default/bin/adabasic` →
  `_build/default/src/adabasic/adabasic_main.exe`, exe mtime 2026-09-14 08:45 (my `stat -c %y`);
  last commit touching `src/adabasic` is `a9e0cadcf`; `git log a9e0cadcf..HEAD -- src/adabasic`
  → 0 commits; `git status --porcelain src/adabasic` → clean (my runs).
- **A6 determination: confirmed (a6_confirmed = true)** — (a) every locked-surface form the
  artifact uses is authority-sanctioned (§2 table, each sanction re-derived this session), and
  (b) the parse failure is reproduced by me and logged. Both rubric-§5 conditions hold on the
  revised bytes. Controller records **accepted-pending-route**.

## 7. Checks run (all executed this session)

1. `shasum -a 256` on the artifact (→ `00af191b…`, matches dispatch + coverage row) and on the
   corpus source file (→ `3112661a…`, matches dispatch/expected).
2. Round-1 pinned bytes: `git show 6697c680e:<artifact> | shasum -a 256` → `cdb5b64f…` (= round-1
   SHA256SUMS line 1); `diff <(git show 6697c680e:…) <revised>` → exactly `10,11c10,11`, the two
   prescribed one-token comment edits, nothing else.
3. `git log --oneline -3 -- <unit dir>` (authoring `6697c680e`, revise `fccd5ef18` only);
   `git status --porcelain <unit dir>` → empty.
4. Full reads: corpus source `.scala` (145 lines), artifact `.abas` (97 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, `REVIEW-RUBRIC.md`, `sections/adabasic.md` (incl. v1.1
   ABA-21..24), locked fixture `test/family/locked_fc01/family_vesting_claim.abas`, round-1
   dossier `REVIEW.md` + `SHA256SUMS`; head of the superseded prior draft (provenance note).
5. `_build/install/default/bin/adabasic parse <artifact>; echo EXIT=$?` → ABAS-E2101 at :68:1 +
   `EXIT=1` (byte-identical to VERIFICATION.md).
6. Binary freshness: `stat -c %y` exe → 2026-09-14 08:45; `git log --oneline -1 -- src/adabasic`
   → `a9e0cadcf`; `git log a9e0cadcf..HEAD -- src/adabasic | wc -l` → 0;
   `git status --porcelain src/adabasic | wc -l` → 0.
7. python HTML→text extraction over `PHASE8-DESIGN-ACTIONS.html` — LD-A4 `SELECT CASE REDEEMER …
   CASE ELSE REJECT "unsupported redeemer" END SELECT` found verbatim; LD-A3 locked-fixture
   block, comment-form rule, and one-module-per-line `USES` rule extracted verbatim.
8. python layout audit of the artifact: 97 lines, 0 tabs, 0 trailing whitespace, 15 operational
   lines all indented in multiples of 4, `ACCEPT` count 0; line 68 = `TARGET PlutusV3`; lines
   10/11/12 = corrected date / corrected lane / `queued`; full operational-line listing (:67-97).
9. `sed -n '1090,1096p;1173,1180p'` on the pinned scalus `ea3f939bdc3b`
   `plutus/v3/Contexts.scala` — `isSignedBy` = `signatories.contains` (:1093-1094);
   `getValidityStartTime` with `case _ => BigInt(0)` (:1175-1178). `head -3` of the pinned
   checkout `LICENSE` → MIT / Cardano Foundation.
10. Ledger reads (READ-ONLY, nothing written): `coverage.jsonl` — all five CU-042 rows (adabasic:
    lane `w1-cu-042-adabasic`, date `2026-09-23`, sha `00af191b…`, `gate_verdict OK`, review
    "REVISE (W1 round 1) — corrections applied; round-2 re-review queued", revision
    `w1-r1-revise (2026-09-23)`); `review-log.jsonl` — round-1 entry (`w1-r1-CU-042-…-adabasic`,
    REVISE, a6_confirmed true).
11. `grep -rl 'ConfigV1' src/ test/` → 0 hits; `grep -rl 'VestingDatumV1' src/` → 0 hits.
12. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git log -1` HEAD → `fccd5ef18`.
13. Reviewer-token census: `grep -h "^' reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas
    | sort | uniq -c` → 34 × `' reviewer: queued`; WORK-ORDER-TEMPLATE.md `grep -n reviewer` →
    `:112 reviewer: queued`, `:122-123` fill law.
14. `sed -n '10,11p'` on the sibling cabol artifact (old tokens intact — controller-scope
    observation only, §4).
15. `shasum -a 256` of every evidence file pinned in this dossier's `SHA256SUMS` (SOURCE.md
    unchanged from round 1: `12d82ffe…`; LIMITATIONS.md changed `9be2df87…` → `221a1d18…`
    (N-1 line); VERIFICATION.md changed `a0310802…` → `aa424280…` (post-revise regeneration)).

## 8. What I did NOT check

- The other four languages' gates in VERIFICATION.md (cabol/cardalog/karda/pascard diagnostics
  read but **not re-run** — outside this cell's mandate; the pascard `parsed-clean` row in
  particular is that language's cell, not mine).
- No `dune build`/`make`/tests (barred by the dispatch); the parse gate used the pre-existing
  binary; freshness established only via mtime + git history (check 6), not a rebuild.
- `scripts/test/family/check_locked_fc01_sources.py` drift gate — not run; I verified the
  fixture's sha256 directly (my `SHA256SUMS`: `964b9604…`, equal to the style guide's tier-1
  claim).
- Upstream GitHub (`cardano-foundation/cardano-templates` @ `cbc86fc5…`, `scalus3/scalus` @
  `ea3f939…`) — no network fetch; provenance rests on the hash-verified local corpus checkout.
  The template's `scalusVersion = "0.18.2"` ↔ master-pin identity remains unestablished
  (round-1 N-2, non-blocking; the artifact claims only the pinned copy).
- Lane-process claims resting on the absent translator self-report ("Provenance verified by
  lane: yes" in SOURCE.md) — the underlying provenance facts are independently true (my hashes),
  so nothing rests on it.
- Semantic equivalence is my manual analysis of two policy texts, not a machine-checked proof
  (no compiler resolves the locked surface at base).
- STATUS.md and migration ledgers — not audited.
- Sibling round-2 dossiers (CU-038/CU-040 adabasic) — read only to confirm the campaign-wide
  reviewer-field treatment; my findings rest on my own evidence.

## 9. Findings summary

| id | class | severity | summary |
|---|---|---|---|
| — | 1 fidelity | none | all source legs traceable or recorded; posture and net relation correct |
| — | 2 surface legality | none | every operational form fixture/LD-A3/LD-A4/style-guide sanctioned; no invented syntax |
| — | 3 idiomaticity | none | naming/layout/order per ABA-10/17/18; round-1 inert-REQUIRE adjudication preserved |
| — | 4 honesty | none | gate data reproduced, line-refs exact, N-1 closed; reviewer-field law satisfied |
| — | 5 license/provenance | none | F-1/F-2 applied exactly; all 12 header fields verified; reviewer `queued` correct |
| — | 6 parse evidence | none | gate reproduced byte-identically (exit 1, :68:1 ABAS-E2101); A6 confirmed |

Round-1 blocking corrections F-1/F-2: **verified applied exactly** (byte-level diff, §0). Six
classes: zero findings ⇒ **ACCEPT** (final round; L-5 exhausted and satisfied). Controller
records the verdict per A11/A12; mechanical state is `parse-rejected-route-prelock`, so the cell
is recorded **accepted-pending-route** with a6_confirmed = true. No further review of these bytes
is required.

Reviewer identity (for the ledger): GLM-5.3-Flash,
`account:zai-individual-coding-plan/GLM-5.3-Flash`, fresh context, interim reviewer per the
user's 2026-09-23 directive (qwen3.8-max quota exhausted, resets 2026-10-04 16:00 UTC).

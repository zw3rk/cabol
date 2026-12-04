# VERDICT: REVISE — CU-007-cardano-foundation-template-bet-aiken × adabasic (W2 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-22 (reviewer identity per dispatch; session executed 2026-09-26 host time)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to
  exist: `git cat-file -e 2c2700dcc…` OK; `git log -1` shows commit date 2026-09-18)
- repo HEAD at review time: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2
  authoring (T-19/T-12) — 120 artifacts across 24 units, …"), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.abas`
  sha256 `88d745d80007087cc9272a184d213660f5d04eb295b3aadac7b75c0e1858366c` — **verified by my
  own `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row**
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned (§2 below), and the route parse failure is reproduced by me and logged in
  VERIFICATION.md (§6 below). Per rubric §5 the artifact qualifies for `accepted-pending-route`
  **once the two header corrections below are applied**; the corrections touch only apostrophe
  comment lines 10–11, so this A6 confirmation carries over to the corrected bytes provided the
  policy body (lines 31–85) is not otherwise changed.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r1/CU-007-cardano-foundation-template-bet-aiken-adabasic/`, created with
  `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only
  (`log`, `cat-file`, `status`); no builds run (the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).
  Campaign ledgers (`coverage.jsonl`) were **read** only, to audit header↔ledger consistency per
  the W1-r1 precedent.

## 0. Verdict in one paragraph

The policy body of this artifact is **correct as written**: a sanctioned locked-surface
translation of the Cardano Foundation Aiken Bet template's spending arm — `JOIN` failed closed
(ABA-22 rung b) with all ten source conditions recorded as gaps, `ANNOUNCE_WINNER` rendered at
rung (a) with its two expressible legs (oracle signature; strict post-expiry lower bound, the
ABA-21-pinned vodka `valid_after` spelling `>`) exactly matching the source, every dropped leg
honestly recorded in both the artifact comments and LIMITATIONS.md, and the dual-purpose source's
mint arm disclosed as a purpose gap per the accepted CU-005 precedent. The parse gate reproduces
byte-for-byte. The verdict is REVISE **only** for two class-5 (license/provenance) header-data
defects, the same two the W1 round-1 review found and the W1 round-2 corrections fixed: (F-1) the
header lane id `w2-cu-0007-adabasic` does not match the coverage.jsonl lane `w2-cu-007-adabasic`
(ABA-24(2): lane ids match coverage.jsonl); (F-2) the header date `2026-09-24` contradicts the
unit's SOURCE.md (Translation date 2026-09-26), VERIFICATION.md (date 2026-09-26), and the
coverage.jsonl row (`"date": "2026-09-26"`). Both are one-token comment-line edits (lines 10–11);
both are wave-wide across W2 (all 12 W2 adabasic headers carry the four-digit `cu-00NN` lane
shape and date 2026-09-24), so the controller may prefer one mechanical sweep + re-gate — but
per L-5 this artifact's correction goes to a fresh lane with these notes. No body change is
requested; any body "correction" would be wrong.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session:
`…/cardano-templates/cbc86fc5d5a2/bet/onchain/aiken/validators/bet.ak`, sha256
`fd1bacc7435ee5063eb8ab3930349ce2d4b9d85093561c0bea8261754da24998` — my own `shasum -a 256`
matches the dispatch value, the artifact header (line 6), and SOURCE.md (line 9).

Every policy-bearing element of the source is either traceable in the artifact or recorded in
LIMITATIONS.md; nothing is silently simplified:

| Source element (bet.ak line) | Disposition | Evidence |
|---|---|---|
| mint arm CREATE, whole (38–61) | purpose gap, recorded | artifact header comment lines 22–29; LIMITATIONS adabasic entry 1 (cites ABA-20 row 1) |
| CREATE: one script output / inline BetDatum decode / player1 signs / player2=="" / oracle!=player1 / valid_before (47–59) | all five recorded unenforced | LIMITATIONS entry 1; header comment lines 23–26 |
| spend `expect Some(input_datum)` (99, 126) | rendered | `DIM BetState AS BetDatum = Ctx.Datum` (artifact:41) + comment lines 37–40 (LD-A3 reject-at-DIM semantics) |
| JOIN: `current_datum.player2 == ""` (106) | recorded gap | artifact comment lines 45–48; LIMITATIONS entry 3 (ABA-16/FAM-2) |
| JOIN: `has_bet_token` policy identity (82–86) | recorded gap | artifact comment lines 48–50; LIMITATIONS entry 4 |
| JOIN: exactly-one continuing output + inline updated datum (88–102) | recorded gap | artifact comment lines 50–51; LIMITATIONS entry 5 |
| JOIN: `key_signed(extra_signatories, joining_player)` (108) | recorded gap (reads NEW datum) | artifact comment lines 51–52; LIMITATIONS entry 5 |
| JOIN: oracle/player1/expiration unchanged in new datum (109–110, 116) | recorded gap | artifact comment lines 54–55; LIMITATIONS entry 5 |
| JOIN: `joining_player != player1` / `!= oracle` (112–113) | recorded gap | artifact comment lines 54–55; LIMITATIONS entry 5 |
| JOIN: `lovelace_of(output) == 2 * lovelace_of(input)` (115) | recorded gap | artifact comment lines 55–56; LIMITATIONS entry 6 |
| JOIN: `valid_before(validity_range, new_datum.expiration)` (117) | recorded gap | artifact comment lines 56–58; LIMITATIONS entry 7 (ABA-20 full-interval row) |
| JOIN arm disposition | fail-closed `REJECT "join cannot be verified"` (artifact:59), ABA-22 rung b | LIMITATIONS entry 2 states net relation "strictly stronger (rejects everything the source might accept)" — accurate: artifact accepts no JOIN, source accepts some |
| ANNOUNCE_WINNER: `key_signed(extra_signatories, oracle)` (140) | **rendered exactly** | `REQUIRE BetState.Oracle IN Ctx.Signers` (artifact:68); oracle read from the spent datum as in the source (127–128) |
| ANNOUNCE_WINNER: `valid_after(validity_range, expiration)` (143) | **rendered exactly** | `REQUIRE Ctx.ValidityStart > BetState.Expiration` (artifact:69); strict `>` is the ABA-21-pinned vodka 0.1.23 mapping and matches the source's own comment ("valid_after(range, point) <=> range.lower_bound > point", bet.ak:141–142) |
| ANNOUNCE_WINNER: `winner == player1 \|\| winner == player2` (133–136) | recorded gap (redeemer-field access + OR unattested) | artifact comment lines 70–73; LIMITATIONS entry 8 |
| ANNOUNCE_WINNER: `player2 != ""` (137) | recorded gap | artifact comment lines 73–74; LIMITATIONS entry 9 |
| ANNOUNCE_WINNER: exactly-one output (130), `NoDatum` payout (138), payout to `from_verification_key(winner)` (139) | recorded gap (no output inspection) | artifact comment lines 74–77; LIMITATIONS entry 10 |
| ANNOUNCE_WINNER arm net relation: weaker (accepts some txs the source rejects) | **honestly stated in both places** | artifact comment lines 77–79; LIMITATIONS entry 10 |
| `else(_) fail` (149–151) | rendered | `CASE ELSE REJECT "unsupported redeemer"` (artifact:81–82) — literally the LD-A4 supplemental form |
| redeemer constructor names JOIN / ANNOUNCE_WINNER (29–32) | renamed Join / AnnounceWinner, recorded | artifact:44,60; LIMITATIONS entry 11 (ABA-17 PascalCase) |
| Aiken test blocks (154–312) | not policy; see §4 note N-2 | sibling sections of this unit's LIMITATIONS (cabol line 35, karda line 61) record them; the adabasic section omits the note — observation only, tests are host-side harness code, not a policy leg |

LIMITATIONS entry 2's "zero of its ten source conditions" count verified: the JOIN `and` block
(bet.ak:105–118) contains exactly ten conditions. Dual-purpose handling follows the campaign
rule (expressible purpose rendered, mint recorded as gap) and the accepted CU-005 precedent
(`CU-005-…-auction-aike.abas:8` `purpose: spending`, r1 ACCEPT per ABA-21); I judge the
recording, which is thorough and accurate — not the gap. **No class-1 finding.**

## 2. Surface legality (blocking) — PASS (A6 forms all sanctioned)

Form-by-form sanction check (artifact read in full; authorities: locked fixture
`test/family/locked_fc01/family_vesting_claim.abas` — sha256
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` re-verified by me this
session, matching sections/adabasic.md line 9; Phase 8 authority LD-A4 section read directly
from `PHASE8-DESIGN-ACTIONS.html` via python html-unescape extraction):

| Artifact form (line) | Sanction |
|---|---|
| `CONTRACT FamilyBet` … `END CONTRACT` (31, 85) | fixture:1,15; ABA-01 |
| `TARGET PlutusV3` (32) | fixture:2; ABA-03 (locked spelling; the pre-lock route's rejection of it is the expected baseline behavior) |
| `USES BetDatumV1` (33) | fixture:3 form (`USES VestingDatumV1`); module→type naming `BetDatumV1`→`BetDatum` mirrors fixture `VestingDatumV1`→`VestingDatum`; no schema registry resolves at base — same accepted situation as CU-005's `AuctionDatumV1` (CU-005 LIMITATIONS: "does not exist as a resolvable product at campaign base … same as the fixture's own VestingDatumV1") |
| `VALIDATOR Bet` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (35–36, 84) | fixture:5–6,14; ABA-04 |
| `DIM BetState AS BetDatum = Ctx.Datum` (41) | fixture:7; ABA-07 |
| `SELECT CASE REDEEMER` / `CASE Join` / `CASE AnnounceWinner` / `CASE ELSE` / `END SELECT` (43–83) | LD-A4 supplemental example, verified verbatim in PHASE8-DESIGN-ACTIONS.html (`<h3 class="action" id="ld-a4">` block contains `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`); ABA-12 |
| `REJECT "join cannot be verified"` / `REJECT "unsupported redeemer"` (59, 82) | LD-A4 (`REJECT` with quoted message); ABA-06 |
| `REQUIRE BetState.Oracle IN Ctx.Signers` (68) | fixture:10 form; ABA-15 (`IN` typed membership) |
| `REQUIRE Ctx.ValidityStart > BetState.Expiration` (69) | fixture:11 form with `>`; ABA-21 DO spelling for vodka `valid_after` ("Spell it **`REQUIRE Ctx.ValidityStart > …`**", citing CU-005 `.abas:43` r1 ACCEPT — I verified CU-005 line 43 reads exactly that shape) |
| `ACCEPT` (80) | fixture:13; ABA-05 |
| apostrophe comments throughout | fixture:9; ABA-02/ABA-18 (LD-A3: apostrophe or REM only) |

No invented syntax, no pre-lock/locked mixing, no cross-language leakage: my grep of the
artifact for `\*>`, `REM `, `MATCH `, `WHEN `, `WITH `, `TRANSACTION_`, `OUTPUT_PAID_TO`,
`FOR EACH`, `{`, `}`, `%`, `MINTING` returned zero hits (exit 1). **No class-2 finding.**

## 3. Idiomaticity (quality) — PASS

- Naming per ABA-17: `FamilyBet` follows the `Family<Unit><Phrase>` fixture pattern
  (`FamilyVestingClaim`, accepted `FamilyAuction`); `Bet`, `BetState`, `Oracle`, `Expiration`,
  `Join`, `AnnounceWinner` all PascalCase; keywords uppercase; short context name `Ctx`.
- Layout per ABA-18: four-space indent per level (validator body 4 / CASE 8 / statements 12),
  one statement per line, apostrophe rationale comments — the fixture's house style (LD-A4's
  doc-snippet 2-space indent is authority prose, not the fixture; ABA-18's four-space rule
  governs).
- One `REQUIRE` per policy condition in policy order with rationale comments (ABA-10).
- Fail-closed ladder with one message per inexpressible leg matches ABA-22's CU-017 DO pattern;
  rung-(a) AnnounceWinner posture matches the accepted CU-005 Settle precedent exactly (CU-005
  `.abas:39–51`: expressible legs kept, output checks dropped as recorded gap, `ACCEPT`).
- Header key casing/order deviates from ABA-02's illustrative template but matches every
  accepted campaign artifact I sampled (CU-005 r1-ACCEPT, CU-038 r2-FINAL headers identical in
  shape); accepted convention governs campaign metadata keys, which ABA-02 itself classifies as
  "campaign metadata convention … not language syntax".

**No class-3 finding.**

## 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited against reality:

- provenance quintuple (repo, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path, sha256) —
  verified: the local corpus file at that path under `cbc86fc5d5a2/` hashes to the recorded
  value (my own `shasum -a 256`); LICENSE file at the pinned tree root reads "MIT License …
  Copyright (c) 2025 Cardano Foundation" — license claim MIT **true**.
- "pinned vodka 0.1.23" (artifact:66; ABA-21 ground) — **verified**:
  `bet/onchain/aiken/aiken.toml` and `aiken.lock` both pin `sidan-lab/vodka` `0.1.23`.
- strictness claim ("the pinned vodka 0.1.23 helper is strict, hence > and not >=",
  artifact:66–67) — **verified** against ABA-21 (STRICT, spell `>`) and the source's own
  comment bet.ak:141–142.
- "CU-005 precedent" for purpose recording and rung-(a) Settle — **verified**: CU-005 header
  `purpose: spending` on the same dual-purpose repo shape; Settle arm keeps validity+signer
  legs and ACCEPTs with output checks recorded as gaps; ABA-21 records CU-005's r1 ACCEPT.
- "locked surface has no MINTING CONTEXT (ABA-20 row 1)", "no bytestring literal (ABA-16/FAM-2)",
  "boolean OR unattested", "validity upper bound no locked spelling (ABA-20)" — **verified**
  against sections/adabasic.md ABA-16/ABA-20 table rows.
- "Parse route NOT run — prohibited by this lane's work order" — consistent with VERIFICATION.md
  (controller-run gate, exit 1, reproduced by me in §6); no fake verification data anywhere.
- wave-wide claims: lane's uncertainty (2) says date `2026-09-24` and lane `w2-cu-0007-adabasic`
  are "verbatim from the work order" — the wave-wide part is **true** (my sweep: all 12 W2
  adabasic headers carry date 2026-09-24 and four-digit `w2-cu-00NN` lanes), but the values
  mismatch coverage.jsonl — see §5. The uncertainty was flagged for review rather than asserted
  as settled, which is the disclosure mechanism working as intended; the correction lands via
  the REVISE below, not a honesty violation.
- SOURCE.md adabasic row "Purpose (source): spending" (line 20) is imprecise — the source is
  dual-purpose (mint+spend, as the same file's cabol/cardalog rows state) — but the artifact
  header comment (lines 22–29) and LIMITATIONS entry 1 record the mint arm explicitly, so no
  deception; label imprecision in the controller-assembled doc only (note N-3, non-blocking).
- Net acceptance relations stated for both arms (JOIN strictly stronger; ANNOUNCE weaker) —
  both accurate per the trace table in §1, satisfying ABA-22's net-relation law.

Notes (non-blocking): N-2 the adabasic LIMITATIONS section omits the "Aiken test blocks not
translated" note that this unit's cabol/karda sections and the accepted CU-005 precedent carry
(tests are host-side harness code, not policy — the omission is documentation completeness, not
a fidelity or honesty defect); N-3 above. Neither crosses a rubric class-4 trigger (no
overstated fidelity, no missing *policy* limitation, no fake verification). **No class-4
finding.**

## 5. License/provenance (blocking) — TWO FINDINGS (REVISE)

Header block (artifact lines 1–12) carries all A1-required fields — row id, repo, pin, path,
source sha256, license, purpose, base commit, date, lane, reviewer — and `reviewer: queued` is
correct for an artifact not yet through review (ABA-24(1)). License MIT is hygienic (A8; no
GPL/AGPL involved). Two fields are wrong against the campaign ledger:

- **F-1 (class 5): header lane id does not match coverage.jsonl.** Artifact:11 reads
  `' lane: w2-cu-0007-adabasic` (four-digit). The coverage.jsonl row for this artifact
  (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, row with
  `"unit_id": "CU-007-cardano-foundation-template-bet-aiken"`, `"language": "adabasic"`,
  `"artifact_sha256": "88d745d8…8366c"`) records `"lane": "w2-cu-007-adabasic"` (three-digit,
  matching the unit slug `CU-007`). ABA-24(2): "Lane ids are unit-based … matching
  coverage.jsonl". The W1 round-1 review issued REVISE for exactly this defect class
  (`reviews/w1-r1/CU-038-…-adabasic/REVIEW.md` §0: "the header lane id does not match
  coverage.jsonl"), and the W1 round-2 accepted correction made header lane == ledger lane
  (CU-038 header now `' lane: w1-cu-038-adabasic`, ledger `w1-cu-038-adabasic`, review
  `ACCEPT (W1 round 2, FINAL)`). The defect is wave-wide in W2 (all 12 W2 adabasic headers
  carry the four-digit shape; all ledger rows carry three-digit) — the same
  campaign-wide-mechanical-sweep situation the W1 reviewer noted.
  **Exact correction:** artifact line 11 → `' lane: w2-cu-007-adabasic`.
- **F-2 (class 5): header date contradicts the unit's own records and the ledger.** Artifact:10
  reads `' date: 2026-09-24`. SOURCE.md line 12: "Translation date: 2026-09-26";
  VERIFICATION.md line 3: "date: 2026-09-26 (W2 authoring gate)"; coverage.jsonl row:
  `"date": "2026-09-26"`. Same defect class as W1-r1 ("the header date contradicts the unit's
  own SOURCE.md and ledger rows"), fixed in W1-r2 by aligning header to the ledger.
  **Exact correction:** artifact line 10 → `' date: 2026-09-26`.
- **Required companion edit (honesty hygiene, same revise round):** LIMITATIONS.md adabasic
  "Lane uncertainties" item (2) (line 22) currently justifies the two wrong values ("verbatim
  from the work order … work order wins"). Per ABA-21's stale-justification law, once the
  header is corrected the justification must not stand: strike item (2) or rewrite it to record
  that the header now matches coverage.jsonl / SOURCE.md. (The work order itself is not in the
  repo under `lode/language-family/corpus-translation-2026-09-17/` — my grep for `w2-cu-0007`
  there found nothing — so the "work order wins" claim is unverifiable from the record; the
  ledger is the authoritative convention source per ABA-24(2).)

Both corrections are apostrophe comment-line edits only; no policy body change.

## 6. Parse evidence (blocking) — PASS (reproduced)

VERIFICATION.md (lines 11–14) records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `…abas:32:1: [ABAS-E2101] TARGET requires a dotted
target name`.

My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.abas:32:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic, identical exit. The rejection stems from the locked-surface
`TARGET PlutusV3` spelling (fixture:2) rejected by the pre-lock route — the documented baseline
behavior (sections/adabasic.md lines 29–33), not an artifact defect. Combined with §2 (every
locked-surface form sanctioned), **A6 is confirmed: a6_confirmed = true**, and per rubric §5
the artifact qualifies as `accepted-pending-route` once F-1/F-2 land (the re-gate of the
corrected bytes must reproduce this same diagnostic at line 32 — line numbers are unaffected by
the comment-line token edits).

## Checks run (this session)

1. `shasum -a 256` artifact → `88d745d8…8366c` ✓ matches dispatch + header + coverage.jsonl.
2. `shasum -a 256` corpus source bet.ak → `fd1bacc7…24998` ✓ matches dispatch + header + SOURCE.md.
3. Read bet.ak in full (313 lines); policy trace table in §1 built from it.
4. Read artifact in full (85 lines); SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. `shasum -a 256` locked fixture → `964b9604…f649d9` ✓ matches sections/adabasic.md:9.
6. Read `sections/adabasic.md` (style rules ABA-01…ABA-24) in full; LD-A4 section of
   `PHASE8-DESIGN-ACTIONS.html` extracted and verified verbatim (SELECT CASE REDEEMER
   supplemental example).
7. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic 32:1 ABAS-E2101
   (reproduced; §6).
8. Corpus license/manifests: `head -5 LICENSE` (MIT), `cat bet/onchain/aiken/aiken.toml` +
   `grep vodka aiken.lock` (0.1.23 pinned).
9. Grep artifact for pre-lock/foreign markers (`\*>`, `REM`, `MATCH`, `WHEN`, `WITH`,
   `TRANSACTION_`, `OUTPUT_PAID_TO`, `FOR EACH`, `{}`, `%`, `MINTING`) → zero hits.
10. Precedent audit: CU-005 auction `.abas` (header, Settle arm, LIMITATIONS adabasic section)
    read; CU-038 W1-r2 corrected header + ledger row read; W1-r1 CU-038 REVIEW.md read for
    verdict precedent on F-1/F-2.
11. Header-convention sweep: `grep -h "^' lane:/^' date:/^' reviewer:"` across all 34 campaign
    `.abas` files → all 12 W2 adabasic headers carry date 2026-09-24 + four-digit lane; all
    carry `reviewer: queued`.
12. coverage.jsonl (READ ONLY): CU-007 adabasic row (lane `w2-cu-007-adabasic`, date
    2026-09-26, sha256 match, diagnostic match, `gate_verdict: OK`) + W2 adabasic lane-pattern
    survey (all three-digit `w2-cu-0NN`).
13. `git cat-file -e 2c2700dcc…` + `git log -1` → base commit exists (2026-09-18);
    `git log -1`/`status` for HEAD and write-set confirmation.

## What I did NOT check

- I did not run `dune exec adabasic -- parse` itself (the `_build/install/default/bin/adabasic`
  binary it would dispatch to was invoked directly instead — same executable, per
  VERIFICATION.md's own parenthetical); no builds of any kind (`dune build`/`make` prohibited
  and not needed — the binary was present and current enough to reproduce the recorded gate).
- I did not execute or compile any corpus code (read/hash only, per law); vodka 0.1.23's source
  was not executed — the strictness mapping is pinned by ABA-21 and corroborated by the source's
  own comment, which is the campaign-sanctioned ground.
- The W2 work order for this lane is not in the repo at the locations I searched
  (`lode/language-family/corpus-translation-2026-09-17/`, grep `w2-cu-0007` → nothing), so the
  lane's "verbatim from the work order" claim could not be audited against the work order text;
  it is superseded by the ledger convention regardless (ABA-24(2)).
- I did not verify the other four languages' artifacts of this unit (out of scope: this review
  is the adabasic cell only); where sibling LIMITATIONS sections were cited as cross-checks,
  the claims used were only about the shared source, which I read myself.
- No GLM/Qwen/Astra dispatch was made or needed; reviewer identity is as stated in the header.

## Exact corrections for the fresh revise lane (L-5)

1. Artifact line 10: `' date: 2026-09-24` → `' date: 2026-09-26` (match SOURCE.md:12,
   VERIFICATION.md:3, coverage.jsonl).
2. Artifact line 11: `' lane: w2-cu-0007-adabasic` → `' lane: w2-cu-007-adabasic` (match
   coverage.jsonl; ABA-24(2); W1-r2 corrected-header convention).
3. LIMITATIONS.md adabasic section, "Lane uncertainties" item (2) (line 22): strike or rewrite
   so it no longer justifies the superseded values (ABA-21 stale-justification law).
   Optional, non-blocking: add the one-line "embedded Aiken tests not translated (host-side
   harness code)" note for parity with this unit's cabol/karda sections and CU-005.
4. Do NOT change the policy body (lines 31–85) — it is correct as written; re-gate must
   reproduce `…:32:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1.

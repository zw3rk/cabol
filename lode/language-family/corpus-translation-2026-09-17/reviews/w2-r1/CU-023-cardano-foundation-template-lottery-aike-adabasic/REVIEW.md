# REVIEW (W2 round 1) — CU-023-cardano-foundation-template-lottery-aike x adabasic

**VERDICT: ACCEPT** (**a6_confirmed: true**) — all six rubric classes pass with zero
blocking findings. Recommended coverage state: **accepted-pending-route** (the pre-lock
route rejects the fixture-sanctioned `TARGET PlutusV3` spelling; parse failure
reproduced and logged — A6 below). Two non-blocking observations (O-1 header/SOURCE.md
date divergence, lane-disclosed; O-2 campaign-wide header-vs-ledger lane-id padding)
require no artifact change and are controller-reconciliation items.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.abas` (119 lines)
- Artifact sha256: `be62fb6dfdb39c078654cffec3052f7c2462df1c38163a3b059e9370f1bc12d9` — matches the ask's pin and the `coverage.jsonl` CU-023 adabasic row `artifact_sha256`; verified this session with `shasum -a 256`; `git status --porcelain` on the unit directory is empty (worktree = HEAD)
- Corpus row: CC-0023 (Cardano Foundation template — Lottery (Aiken)), category Lottery, license MIT
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `lottery/onchain/aiken/validators/lottery.ak`, sha256 `06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a` — matches the ask's expected hash, artifact header line 6, and SOURCE.md:9; verified this session with `shasum -a 256`; file read IN FULL (150 lines)
- Campaign: corpus-idiomatic W2 review round 1 (plan T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — re-verified this session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes
- Verdict formed from the artifact, the corpus source, the style authorities, and my own runs — not from any translator self-report (bias control, plan §9)

## Reviewer identity

Model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max;
date 2026-09-22 per the ask; reviewer lane `reviewer cu-023 x adabasic` (W2 review
round 1, campaign plan T-21). Review provider per the user's 2026-09-24 third
substitution (CLAUDE.md: Kimi K3 in place of Qwen's return; GLM-5.3 remains fallback).
Reviewer is not the author lane (header line 11). The translator's self-report is not in
the repo and was not requested or reconstructed; the unit's SOURCE.md / LIMITATIONS.md /
VERIFICATION.md were treated as controller-assembled claims, audited against reality,
and credited as nothing else. Writes this session: only this REVIEW.md and the sibling
SHA256SUMS in this dossier directory. No campaign ledger, artifact, corpus file,
compiler source, or migration dossier was modified; no build was run (`dune build` /
`make` forbidden by the ask); no corpus code was executed.

## Class-by-class scoring

### 1. Fidelity — PASS

Source read IN FULL this session (`lottery.ak`, 150 lines, sha256 verified above). The
artifact takes the ABA-22(b) fail-closed reject-all posture: all five redeemer legs
terminate in `REJECT "<leg> cannot be verified"` (artifact `:77,84,95,104,114`) plus
`CASE ELSE REJECT "unsupported redeemer"` (`:115-116`). The style guide explicitly
permits this posture "when the whole policy is inexpressible" (ABA-22, citing the
accepted CU-017 `.abas:48,57,63,65` ladder — read this session, identical shape). Every
policy-bearing element of the source is either traceable in the artifact's per-leg
comments or recorded in LIMITATIONS.md; nothing is silently simplified or inverted:

| Source (lottery.ak) | Artifact / LIMITATIONS disposition | Verdict |
|---|---|---|
| Reveal1 leg: `key_signed(player1) && n1 == "" && r1 != "" && blake2b_256(r1) == commit1 && !script_utxo_consumed` (`:81-84`) | CASE comment `:69-77` names signer, n1-unrevealed, blake2b_256 commitment, continuation; LIMITATIONS `:10` records commitment equality, sentinel comparisons, redeemer payload binding, continuation as inexpressible (ABA-20); signer-only acceptance rejected as recording unproven numbers | recorded, fail-closed |
| Reveal2 leg: `key_signed(player2) && n1 != "" && n2 == "" && r2 != "" && blake2b_256(r2) == commit2 && !script_utxo_consumed` (`:89-92`) | CASE comment `:78-84` names order-enforcing n1 sentinel, commitment, continuation; LIMITATIONS `:10` | recorded, fail-closed |
| Timeout1: `n1 == "" && valid_after(validity_range, end_reveal) && key_signed(player2) && script_utxo_consumed && only_minted_token(mint, policy_id, "LOTTERY_TOKEN", -1)` (`:96-105`) | CASE comment `:85-95` names the unrevealed precondition, strict fence (source `valid_after`; pinned vodka helper strict → `>` per ABA-21), signer, close, burn; LIMITATIONS `:11` records that the signer+deadline subset would let P2 take the pot after P1 revealed — inverting the leg — so it fails closed (ABA-22(b) criterion: accepting would authorize unverified state transitions) | recorded, fail-closed; ladder rung justified |
| Timeout2: `n1 != "" && n2 == "" && valid_after(validity_range, end_reveal + delta) && key_signed(player1) && …` burn (`:110-119`) | CASE comment `:96-104` names P1-revealed/P2-silent, `end_reveal + delta` arithmetic (no spelling), signer, close, burn; LIMITATIONS `:12` | recorded, fail-closed |
| Settle: `both_revealed && key_signed(winner) && script_utxo_consumed && only_minted_token(…)`, winner `= if (v1+v2)%2==1 then player1 else player2` over `int.from_utf8` decodes (`:124-143`) | CASE comment `:105-114` names both-revealed, decode, parity winner pick, winner-only signer, close, burn; LIMITATIONS `:13` (winner-only-signer — the leg's entire point — unenforceable) | recorded, fail-closed |
| Validator parameters `policy_id: PolicyId, _game_index: Int` (`:42`) | Header comment `:39-44`: policy_id's input-selection (`:52-53`) and burn-gate uses recorded as a gap — relocation into the datum would change the policy (ABA-24(3)'s own "where datum relocation would change the policy, record the gap" branch); no CONST spelling invented (ABA-16/FAM-2). `_game_index` recorded ignored by the source (`:42` — verified: underscore-prefixed, never referenced in the body) | recorded gap, honest judgment |
| Preamble: `inputs_with_policy(inputs, policy_id) |> find_input(oref)` + `expect InlineDatum(datum)` (`:52-54`) | Header comment `:44-48` + DIM comment `:62-65` + LIMITATIONS `:15`: token-presence side condition and inline-only distinction unobservable; datum presence/decode covered by the typed DIM (LD-A3) | recorded |
| `script_utxo_consumed` output scan (`:71-76`) | Header comment `:31-32`, per-leg comments, LIMITATIONS `:10-13` | recorded gap |
| `only_minted_token(tx.mint, policy_id, "LOTTERY_TOKEN", -1)` burn (`:100-105, 114-119, 137-142`) | Header comment `:22-24,30-31`; LIMITATIONS `:16` (no mint/burn inspection on the locked surface; ABA-08 forbids invented context members) | recorded gap |
| `end_reveal + delta` arithmetic (`:111`); `int.from_utf8` + `(v1+v2) mod 2` (`:127-135`) | Header comment `:32-35`; LIMITATIONS `:12-13` | recorded gap |
| `else(_) { fail }` non-spending rejection (`:147-149`) | Header comment `:51-54`: covered by the SPENDING purpose constraint (LD-A3: wrong purpose rejects at `SPENDING CONTEXT`) and CASE ELSE | preserved (A9: purpose never swapped; header `purpose: spending` `:8`) |
| Net acceptance relation | LIMITATIONS `:9` states it: "accepts strictly fewer spends than the source (accepts none)" — true against the artifact bytes (five REJECTs + CASE ELSE REJECT) | ABA-22 net-relation sentence present and true |

Line-citation audit (every lottery.ak ref in the artifact and the adabasic LIMITATIONS
section checked against my full read): `11-16` lifecycle comment ✓; `22-24` sentinel
comment ✓ (comment sits at 23-24, span includes the `commit2` line 22 — covers the
sentinel); `27-31` delta grace comment ✓; `42` validator head ✓; `52-54` preamble ✓;
`71-76` continuation helper ✓; `81-84`/`89-92`/`96-105`/`110-119`/`124-143` leg spans ✓;
`100-105, 114-119, 137-142` the three burn calls ✓; `111` the `end_reveal + delta`
expression ✓; `127-135` decode+winner ✓; `147-149` else-fail ✓; `54` InlineDatum ✓.

Rung-of-ladder judgment (reviewer's own): ABA-22(a) expressible-subset is the default,
but Timeout1's expressible subset (player2 signature + strict fence) would accept spends
whose defining precondition (`n1 == ""` — P1 never revealed) cannot be verified,
releasing the pot on an unproven state — exactly ABA-22(b)'s criterion ("accepting would
authorize unverified state transitions"). The same holds for every leg's core
(commitment equality, unrevealed sentinels, winner parity all unspellable per ABA-20's
table: crypto predicates, bytestring literals, redeemer payload binding, mint/burn and
output inspection, integer arithmetic are all unattested on the locked surface). The
reject-all choice is sanctioned, recorded per leg, and the recording — which the rubric
asks me to judge — is accurate.

### 2. Surface legality — PASS

Every form the artifact uses is sanctioned by the locked fixture, the Phase 8 authority,
or the style guide; nothing invented, nothing pre-lock, no cross-language leakage:

- `CONTRACT FamilyLottery` / `TARGET PlutusV3` / `USES LotteryDatumV1` (`:56-58`) —
  fixture `:1-3` verbatim forms; ABA-01/ABA-03. `TARGET PlutusV3` is the fixture's
  spelling (fixture `:2`); the pre-lock dotted `TARGET Cardano.PlutusV3` is ABA-03's
  explicit DON'T — its rejection by the pre-lock route is the A6 evidence, not a defect.
- `VALIDATOR Lottery` + indented `SPENDING CONTEXT Ctx` (`:60-61`) — fixture `:5-6`;
  ABA-04. No `WITH DATUM`/pre-lock boundary.
- `DIM GameState AS LotteryDatum = Ctx.Datum` (`:66`) — fixture `:7` form
  (`DIM <Local> AS <Type> = Ctx.Datum`); ABA-07. Module `LotteryDatumV1` → type
  `LotteryDatum` mirrors the fixture's `VestingDatumV1` → `VestingDatum` and the
  accepted per-unit datum-module convention (CU-005 `USES AuctionDatumV1` / `DIM
  AuctionState AS AuctionDatum`; CU-017 `USES EscrowDatumV1` / `DIM EscrowState AS
  EscrowDatum` — both read this session).
- `SELECT CASE REDEEMER` … `CASE Reveal1|Reveal2|Timeout1|Timeout2|Settle` … `CASE ELSE`
  … `END SELECT` (`:68-117`) — the LD-A4 supplemental authority form verbatim (Phase 8
  HTML, LD-A4 card: `SELECT CASE REDEEMER / CASE Claim … CASE Refund … CASE ELSE …
  END SELECT`); ABA-12. Bare `REDEEMER` only — no redeemer payload binding or type
  declaration, per ABA-20's table row. CASE labels are the source constructor names
  verbatim, per the accepted CU-005 precedent (`CASE Bid/Withdraw/Settle`).
- `REJECT "<message>"` (`:77,84,95,104,114,116`) — LD-A4 sanctioned
  (`REJECT "refund is unavailable"`, `REJECT "unsupported redeemer"`); ABA-06 quoted
  message, no numeric codes, no `REQUIRE … ELSE`.
- `END VALIDATOR` / `END CONTRACT` (`:118-119`) — fixture `:14-15`. Every path
  terminates explicitly (ABA-05).
- Comments: apostrophe form only (LD-A3; ABA-02/ABA-18); no `*>`, no REM, no `{…}`,
  no `//`.
- Mechanical scans (this session): 119 lines; `grep -c $'\t'` → 0 tabs; `grep -c $'\r'`
  → 0 CR; forbidden-form grep (`WITH |MATCH |TRANSACTION_*|CONST |IMPORT `) → the only
  hits are `TARGET PlutusV3` and the REJECT lines — no pre-lock or foreign constructs;
  no embedded UPLC, no pseudo-imports (A7).

### 3. Idiomaticity — PASS

Reads like the fixture and the accepted campaign artifacts: PascalCase
`FamilyLottery`/`Lottery`/`GameState`/`Ctx` (ABA-17); UPPERCASE keywords; one statement
per line; four-space indent per level with CASE bodies at eight (ABA-18); per-leg
rationale comments carrying source line refs (ABA-10's rationale-comment rule, exceeded);
the REJECT-message style `"<leg> cannot be verified"` is the accepted CU-017 ladder's
wording; header comment block documents the posture, the inexpressible constructs with
rule ids (ABA-20/21/22/24), and the net acceptance relation — the campaign's banner
convention. No class-3 finding.

### 4. Honesty — PASS

Every testable claim in SOURCE.md, LIMITATIONS.md, and VERIFICATION.md was tested and
matched; nothing overstated, nothing fabricated:

- Provenance claims: SOURCE.md `:3-11` values (row CC-0023, repo, pin
  `cbc86fc5d5a2…`, path, sha256 `06d9d366…`, MIT, base commit) — all independently
  re-verified this session (hashes above; LICENSE file read: "MIT License / Copyright
  (c) 2025 Cardano Foundation"). LIMITATIONS `:19` "Provenance verified by running
  shasum -a 256 (hash matches)" — consistent with my own run.
- "accepts none" net-relation claim (LIMITATIONS `:9`, header comment `:50-51`) — true
  against the artifact bytes.
- Per-leg inexpressibility claims (LIMITATIONS `:10-16`) — all line refs re-checked
  (table above); the ABA-21 strict-`valid_after` note in the Timeout1 comment (`:87-89`)
  is grounded: `lottery/onchain/aiken/aiken.toml` and `aiken.lock` both pin
  `sidan-lab/vodka 0.1.23` (read and hashed this session), the exact pin ABA-21
  adjudicates strict for this helper family. The fence is not spelled (leg rejects), so
  the note is documentation, not policy — moot under reject-all but accurate.
- "no CONST spelling invented (ABA-16/FAM-2)" (LIMITATIONS `:14`) — true (grep: no
  CONST).
- "Datum schema module LotteryDatumV1 declared per campaign convention; eight fields
  mirror LotteryDatum" (LIMITATIONS `:17`) — convention confirmed against accepted
  CU-005/CU-017; the source datum has exactly eight fields (`:18-32`, my full read).
  The registry content itself is controller-owned and not present in the campaign tree —
  see Not checked.
- Header `date: 2026-09-24` vs SOURCE.md `Translation date: 2026-09-26`: the lane
  disclosed this openly (LIMITATIONS `:19`: "Header date uses the ask's 2026-09-24 value
  verbatim though today is 2026-09-26"). A disclosed, explained divergence is not an
  honesty defect — recorded as observation O-1.
- "A sibling lane's .pascard artifact shares the unit directory" (`:19`) — true
  (`.pascard/.cabol/.clog/.karda` siblings present).
- VERIFICATION.md adabasic section (command via `_build/install/default/bin/adabasic`,
  exit 1, state `parse-rejected-route-prelock`, the `:57:1 [ABAS-E2101]` diagnostic) —
  reproduced exactly this session (class 6). `coverage.jsonl` CU-023 adabasic row
  (read-only) carries the same sha, exit, state, and diagnostic.

### 5. License/provenance — PASS

- Header A1 block (`:1-12`) complete and correct: unit-id, corpus-row CC-0023,
  source-repo, source-commit (matches the corpus checkout directory), source-path,
  source-sha256 (my own `shasum` matches), license MIT (LICENSE file verified), purpose
  spending, base-commit (ancestor-verified), date 2026-09-24 (lane-ask value, disclosed),
  lane `w2-cu-0023-adabasic`, reviewer `queued`. SOURCE.md carries the same values.
- Reviewer token: `queued` is correct — `review-log.jsonl` contains 0 CU-023 rows
  (grep this session): no earlier review round exists, so no reviewer id may be filled
  (ABA-24(1): filled only by the controller after ACCEPT).
- Lane-id shape: header `w2-cu-0023-adabasic` is uniform across all W2 adabasic
  headers (grep survey: `w2-cu-0008/0011/0012/0018/0023/0024/0033/0047/0094/0097…`);
  `coverage.jsonl` normalizes to `w2-cu-023-adabasic`. The same zero-padding divergence
  exists on W1 accepted artifacts (CU-022 header `w1-cu-0022-adabasic` vs coverage
  `w1-cu-022-adabasic`) and was dispositioned there as a controller-reconciliation item
  (w1-r2 CU-022 cabol dossier O-2/F-3). A single lane must not diverge unilaterally —
  observation O-2, not an artifact defect.
- No GPL/AGPL involved (MIT); A8 clean.

### 6. Parse evidence — PASS

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol` (binary is the
pre-existing `_build/install/default/bin/adabasic` symlink; no build run, per the ask):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.abas:57:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Matches VERIFICATION.md:14 and the ask's expected first diagnostic line exactly
(position `:57:1`, class `[ABAS-E2101]`, offending construct the fixture-sanctioned
`TARGET PlutusV3` at artifact line 57). Corroboration that this is the pre-lock route
rejecting the locked spelling, not an artifact defect: the locked fixture itself fails
the same route the same way — `_build/install/default/bin/adabasic parse
test/family/locked_fc01/family_vesting_claim.abas` → `…:2:1: [ABAS-E2101] TARGET
requires a dotted target name`, exit 1 (run this session).

## A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is authority-sanctioned: fixture forms
(`CONTRACT`/`TARGET PlutusV3`/`USES`/`VALIDATOR`/`SPENDING CONTEXT`/`DIM … AS … =
Ctx.Datum`/`END VALIDATOR`/`END CONTRACT`, fixture `:1-15`); LD-A4 supplemental forms
(`SELECT CASE REDEEMER` with explicit `CASE ELSE`; `REJECT "…"`); apostrophe comments
(LD-A3). No unsanctioned construct is present (class 2 scans).
(b) The parse failure is reproduced above and logged in VERIFICATION.md (and mirrored
in the coverage row). The rejection stems exclusively from the fixture's own `TARGET
PlutusV3` spelling → the artifact is eligible for `accepted-pending-route`; it must not
be weakened to the pre-lock dotted `TARGET Cardano.PlutusV3` (rubric §5, ABA-03 DON'T).

## Observations (non-blocking; no artifact change demanded)

- **O-1** — Header `date: 2026-09-24` (artifact `:10`) vs SOURCE.md `Translation date:
  2026-09-26` (`:12`). Disclosed by the lane in LIMITATIONS `:19` (header carries the
  lane-ask date). Controller may normalize at wave close; not a class-4/5 defect because
  it is openly recorded, and the sibling CU-022 header carries its own lane-ask date
  (`2026-09-22`) the same way.
- **O-2** — Header lane id `w2-cu-0023-adabasic` vs `coverage.jsonl` `w2-cu-023-adabasic`:
  campaign-wide zero-padding divergence (all W2 adabasic headers padded; all coverage
  rows unpadded), the same shape as the w1-r2 F-3/O-2 controller-reconciliation item on
  an accepted W1 artifact. Not an artifact defect; controller owns reconciliation.

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` on: artifact → `be62fb6d…` (ask pin ✓, coverage row ✓); corpus
   `lottery.ak` → `06d9d366…` (expected ✓, header ✓, SOURCE.md ✓); locked fixture
   `family_vesting_claim.abas` → `964b9604…` (style-guide pin ✓); unit SOURCE.md /
   LIMITATIONS.md / VERIFICATION.md; authorities (REVIEW-RUBRIC.md, sections/adabasic.md,
   Phase 8 HTML); precedents (CU-005, CU-017, CU-022 `.abas`); corpus LICENSE /
   aiken.toml / aiken.lock — all pinned in the sibling SHA256SUMS.
2. `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
   `:57:1 [ABAS-E2101] TARGET requires a dotted target name` (reproduces VERIFICATION.md
   and the ask's expected diagnostic exactly); same command on the locked fixture →
   exit 1, `:2:1` same class (corroborates pre-lock route vs locked spelling).
3. Read IN FULL: artifact (119 lines), corpus `lottery.ak` (150 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md (ABA-01..24),
   locked fixture, Phase 8 HTML LD-A2/LD-A3/LD-A4 sections (`:695-765`), corpus LICENSE
   (head), aiken.toml + aiken.lock (vodka 0.1.23 pin).
4. Citation audit: every lottery.ak line reference in the artifact header/comments and
   the adabasic LIMITATIONS section re-checked against my full source read (class 1).
5. Conjunct audit: all five legs' policy conjuncts + preamble + parameters + else(_)
   traced to artifact comments / LIMITATIONS entries (class 1 table).
6. Mechanical artifact scans: 0 tabs, 0 CR, 119 lines; forbidden-form grep
   (`WITH |MATCH |TRANSACTION_*|CONST |IMPORT `) → no pre-lock/foreign constructs.
7. Convention surveys (grep): W2 adabasic header lane ids (all `w2-cu-00NN-adabasic`);
   header key casing matches accepted sibling CU-022 (lowercase keys, 12-field block).
8. Ledgers (read-only greps): `coverage.jsonl` CU-023 adabasic row (sha/exit/state/
   diagnostic/lane match my runs); `review-log.jsonl` → 0 CU-023 rows (first round;
   `queued` correct).
9. Git (read-only): `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes;
   `git status --porcelain` on the unit directory → empty.
10. Precedent reads: CU-005 `.abas` (USES/DIM/SELECT CASE/REJECT ladder shapes),
    CU-017 `.abas` (reject-all ladder), CU-022 `.abas` header (W1 convention). The w1-r2
    CU-022 cabol dossier was read for dossier format and its F-3/O-2 lane-id precedent;
    my class scores were formed from my own runs before that read — it informed only the
    blocking-vs-observation disposition of O-2.

## Not checked / not run

- No compilation or execution of the artifact (pre-lock route rejects the locked surface
  by design; `dune build`/`make` forbidden by the ask). No UPLC / execution-unit
  measurement.
- The controller-owned datum-schema registry content for `LotteryDatumV1` (the claimed
  eight-field mirror): no registry file exists in the campaign tree; verified only that
  the source datum has eight fields and that the per-unit `USES <X>DatumV1` convention is
  the accepted one (CU-005/017/021 per the lane, CU-005/017 confirmed by my reads).
  Module resolution is pending-route regardless (the route rejects at TARGET first).
- vodka 0.1.23 helper sources (not vendored in the corpus snapshot; never executed): the
  strict reading of `valid_after` rests on ABA-21's adjudicated pin, which I grounded via
  aiken.toml/aiken.lock; no fence is spelled in the artifact, so the reading is moot to
  the policy bytes.
- The other four language artifacts of CU-023 and their VERIFICATION.md sections — out
  of scope for this review; the non-adabasic LIMITATIONS sections were not audited.
- The `_build/install/default/bin/adabasic` binary was used as found (pre-existing
  symlink, dated Sep 13); it produced exactly the logged diagnostic. Freshness beyond
  that behavior not audited — per the ask, a missing/stale executable would have been
  recorded as a finding; it was present and behaved as the gate log describes.
- Sibling w2-r1 review dossiers were not consulted before forming this verdict.
- Campaign ledgers beyond the two CU-023 greps above; nothing ledger-side written.
- The translator's self-report (not in the repo; bias control) — not requested, not
  reconstructed.

## Evidence hashes

All files relied on are pinned in the sibling `SHA256SUMS` (repo-relative paths from
`/Users/angerman/Projects/zw3rk/cabol`; corpus paths absolute under
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`,
which was opened read-only and never written).

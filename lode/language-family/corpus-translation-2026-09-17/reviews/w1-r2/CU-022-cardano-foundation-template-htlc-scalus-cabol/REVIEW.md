# REVIEW (round 2, FINAL) — CU-022-cardano-foundation-template-htlc-scalus x cabol

**VERDICT: ACCEPT** (**a6_confirmed: true**) — all five round-1 corrections (R-1..R-5)
are applied exactly against the round-1 pinned bytes; the corrected REVEAL-arm time
fence is semantically exact against the source on every ledger-constructible bound
class; all six rubric classes pass. Recommended coverage state:
**accepted-pending-route** (the pre-lock route rejects the sanctioned locked forms;
parse failure reproduced and logged — A6 below). Two non-blocking observations
(O-1 stale lane-uncertainty note; O-2 carried-forward controller reconciliations
F-3/F-4) require no artifact change.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.cabol` (154 lines)
- Artifact sha256: `bce968facf07eb14a31c549de60ef1264f6d93428fb94050920388d2d215ac58` — matches the ask's pin and the `coverage.jsonl` CU-022 cabol row `artifact_sha256`; verified this session with `shasum -a 256`; `git status --porcelain` on the unit directory is empty (worktree = HEAD; artifact's last commit is the revise commit `fccd5ef18`)
- Round-1 artifact bytes: sha256 `738133fb52a08ee8fafa43234e0218d5f1947a1c4977c5590a19da42d37ea714` — recovered from git (`git show 6697c680e:<artifact> | shasum -a 256` → the round-1 dossier pin exactly), so the `git diff 6697c680e -- <artifact>` below is the authoritative old→new delta
- Corpus row: CC-0022 (Cardano Foundation template — HTLC (Scalus)), category HTLC / atomic swap, license MIT
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `htlc/fullstack/scalus/HtlcValidator.scala`, sha256 `a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049` — matches the ask's expected hash, artifact header line 6, and SOURCE.md:9; verified this session with `shasum -a 256`; file read IN FULL (79 lines)
- Round-1 dossier: `reviews/w1-r1/CU-022-cardano-foundation-template-htlc-scalus-cabol/REVIEW.md` (verdict REVISE, a6_confirmed true), read this session; verdict below formed from the artifact, corpus source, authorities, and my own runs — not from the round-1 reviewer's conclusions and not from any translator self-report
- Campaign: corpus-idiomatic W1 RE-REVIEW round 2 (plan T-21/L-5, FINAL revise round), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — re-verified this session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → empty (0 commits), so the compiler/parser sources read at HEAD are the baseline-pin sources
- Style authorities re-verified unchanged since round 1 by sha256: `sections/cabol.md` `27ff76ce…`, `REVIEW-RUBRIC.md` `cf881b7a…`, LOCK `e04afa5e…`, Phase 8 HTML `454ed2ab…` (all match the round-1 SHA256SUMS pins)

## Reviewer identity

Model GLM-5.3-Flash (Z.AI individual coding plan, the session model), fresh context;
date 2026-09-24; reviewer lane `reviewer cu-022 x cabol` (W1 RE-REVIEW round 2, campaign
plan T-21/L-5). Interim review provider per the user's 2026-09-23 directive while the
qwen3.8-max quota is exhausted (resets 2026-10-04); same review laws — reviewer never
the author, fresh context, evidence-backed verdict. Reviewer is not the author lane
(`w1-cc-0022-cabol`, artifact header line 11) nor the revise lane (coverage.jsonl
`revision: w1-r1-revise (2026-09-23)`). The translator's self-report is not in the repo
and was not requested or reconstructed (bias control, plan §9); SOURCE.md /
LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled claims, audited
against reality, and credited as nothing else. Writes this session: only this REVIEW.md
and the sibling SHA256SUMS in this dossier directory. No campaign ledger, artifact,
corpus file, compiler source, or migration dossier was modified; no build was run; no
corpus code was executed.

**Dossier provenance note:** this directory already contained a round-2 REVIEW.md +
SHA256SUMS dated 2026-09-23 23:30 from the qwen3.8-max round-2 run that was stopped
mid-flight by the quota exhaustion. Per the interim-provider directive (dossiers from
this window name GLM-5.3-Flash, never Qwen), both files are replaced by this fresh
GLM-5.3-Flash review. All evidence below is from my own session; my verdict was formed
from my own runs before I opened the stale draft.

## Round-1 correction verification (diff of the revised artifact vs the round-1 pinned bytes)

`git diff 6697c680e -- <artifact>` shows exactly three hunks — nothing else changed
(header lane id, date, reviewer token untouched, as R-6 required):

1. **R-1 (blocking, F-1 fence re-spell) — APPLIED EXACTLY.** The REVEAL arm's
   `CALL "tx-valid-to" RETURNING WS-VALID-TO` + `IF WS-VALID-TO IS GREATER THAN
   TIMEOUT-AT … REJECT … END-IF` block is replaced (artifact `:134-136`) with
   `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT` / `IS BEFORE TIMEOUT-AT OF
   CONFIG-DATUM` — character-identical to the spelling R-1 prescribed as recommended.
   The now-unused `01 WS-VALID-TO PIC S9(18) USAGE COMP-5 VALUE 0.` declaration is
   deleted as R-1 required
   (diff hunk `@@ -65,7 +67,6 @@`; WORKING-STORAGE now holds only WS-HASH and the
   WS-BIND-REVEAL group, artifact `:68-72`). Grep confirms zero leftover references:
   `grep -n "tx-valid-to\|WS-VALID-TO\|IS GREATER THAN\|crowdsale" <artifact>` → no
   matches.
2. **R-2 (banner) — APPLIED EXACTLY.** The "Time-fence mapping" paragraph (artifact
   `:40-49`) is rewritten to the prescribed content: effective inclusive upper endpoint
   strictly before the timeout via the `IS BEFORE` checked view; exact match with the
   source's `validTo <= timeout` fence (line 64) under the ledger's always-exclusive
   finite upper bounds ("Always exclusive", Scalus `Interop.scala 490-492`; source
   comment line 63 "validTo is exclusive"); unbounded upper bound rejects when the
   checked view is evaluated = the source's `finiteOrFail` ("ValidTo must be set",
   line 72). The crowdsale_pool tx-valid-to citation was dropped with the CALL, as
   instructed. Every claim in the rewritten paragraph verified this session (see
   classes 1/4).
3. **R-3/R-4/R-5 (LIMITATIONS.md cabol records) — APPLIED EXACTLY.** LIMITATIONS.md
   changed (sha `ce94a29b…` → `9a94e39d…`); SOURCE.md is byte-unchanged (`a65ffb7d…`
   matches the round-1 pin); VERIFICATION.md regenerated (`c4f674d0…` → `263029ab…`,
   date line now "2026-09-23 (regenerated after W1 revise round 1)"). The cabol bullets
   now read, verbatim-verified:
   - `:25` (R-3): `IS BEFORE` compares the effective inclusive upper endpoint
     (strict/exclusive t → t−1ms, closed t → t), accept iff effUpper < timeout —
     **exact for strict/exclusive upper bounds, the only finite upper-bound class the
     ledger constructs** (Interop.scala:490-492, cape HtlcValidator.scala:36-38, source
     comment :63); one millisecond **stricter** for closed upper bounds (historical/
     manual class); unbounded upper: both reject (checked-view runtime failure vs
     finiteOrFail "ValidTo must be set", :72).
   - `:23` (R-4): timeout-arm open-lower sub-case is one millisecond **weaker**
     (open b: artifact accepts iff timeout <= b+1, source iff timeout <= b), and the
     ledger never constructs a finite open lower bound (LinearVestingValidator.scala:
     77-79, Interop.scala:497-500 finiteInclusive) → exact on every ledger-constructible
     finite lower bound. `:24` (−Inf corner: stronger) kept as recorded.
   - `:30` (R-5): net acceptance relation re-derived — "exact on every
     ledger-constructible bound class in both arms; stronger on preimage width (32-byte
     bind only, :22) and the -Inf-lower/timeout<=0 corner (:24); stricter only on the
     non-ledger closed-upper class (one millisecond); weaker only on the non-ledger
     open-lower sub-case (one millisecond)". This is exactly the true shape R-5
     prescribed, and I re-derived it independently (class 1/4 below).
4. **R-6 (controller, non-blocking)** — no artifact change required; header lane id and
   date correctly untouched (see O-2).

## Class-by-class scoring

### 1. Fidelity — PASS

Source read IN FULL this session (`HtlcValidator.scala`, 79 lines, sha256 verified above).
Key traces (artifact line numbers at the revised bytes):

| Source (HtlcValidator.scala) | Artifact disposition | Verdict |
|---|---|---|
| `Config(committer, receiver, image, timeout)` `:14-18` | `CONFIG-DATUM … TAG 0 OPTIONAL` with COMMITTER-PKH/RECEIVER-PKH `PIC X(28) PAYMENT-KEY-HASH`, `IMAGE PIC X(32) BYTE-STRING`, `TIMEOUT-AT POSIX-TIME` in source order (`:105-111`) | exact |
| `enum Action { Timeout; Reveal(preimage) }` `:23-25` | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0 () … WHEN CONSTR 1 (RL-PREIMAGE)` (`:127-134`); declaration order per Scalus `ToDataMacros.scala:250-253` (`findADTConstrIndex` — read this session); drivers use both arms (`HtlcTransactions.scala:49,70` — grep this session) | exact |
| non-spending `fail(MustBeSpending)` `:40-43` | `SPENDING-INFO USAGE DATA TAG 1` LINKAGE boundary rejection (`:98`); recorded LIMITATIONS `:28` | exact verdict, recorded mechanism |
| `datum.getOrFail(InvalidDatum)` `:54` | `IF CONFIG-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "INVALID DATUM"` (`:126`, `:151-152`) | exact |
| decode failure `:55` | `WHEN OTHER REJECT BECAUSE "HTLC ACTION NOT RECOGNISED"` (`:146-148`); recorded `:27` | exact verdict, recorded mechanism |
| Timeout fence `require(config.timeout <= validFrom)` with `finite(0)` `:57-59` (comment `:58` "validFrom is inclusive, hence 10 <= 10 is correct") | `VALIDATE TIME-RANGE … IS AT OR AFTER TIMEOUT-AT OF CONFIG-DATUM` (`:129-130`): closed lower `b` → effective lower = `b` → accept iff `b ≥ timeout` ⟺ `timeout ≤ b` = source — **exact on the ledger class** (the ledger constructs only inclusive finite lowers: LinearVestingValidator `:77-79`, Interop `:497-500`, both read this session); open `b`: 1 ms weaker — now **correctly recorded** (LIMITATIONS `:23`); −Inf: source accepts iff `timeout ≤ 0`, checked view rejects → stronger, recorded `:24` | exact on ledger class; records now true |
| Timeout signer `isSignedBy(committer)` `:60` | `VALIDATE SIGNATURE OF COMMITTER-PKH OF CONFIG-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (`:131-133`) | exact |
| **Reveal fence** `validTo = validRange.to.finiteOrFail(…)` then `require(validTo <= config.timeout)` `:62-64` (comment `:63` "validTo is exclusive") | `VALIDATE TIME-RANGE … IS BEFORE TIMEOUT-AT OF CONFIG-DATUM` (`:135-136`): compiler `ValidateTimeBefore` accepts iff `effEnd < expiry` honoring the closure boolean, strict upper → value − 1 (`src/cps/transform_validate.ml:401-443`, `PLt` at `:443`, `~dir:(-1)` at `:430`; module doc `:48-57`; sources unchanged since base — verified via `git log 2c2700dcc..HEAD -- src/` empty). Strict upper `t` (the only finite upper class the ledger constructs — Interop `:490-492` "Always exclusive … strictUpperBound for every shape", `finiteExclusive` `:494-495`; cape `HtlcValidator.scala:35-38`; source comment `:63`): accept iff `t−1 < timeout` ⟺ `t ≤ timeout` = source's raw-bound `finiteOrFail` comparison (`Contexts.scala:138-143`: `finite`/`finiteOrFail` return the raw `Finite(time)`, read this session) → **exact — the round-1 one-millisecond fail-open is gone**. Closed `t`: `t < timeout` vs source `t ≤ timeout` → 1 ms stricter, recorded. Unbounded upper: checked-view runtime failure vs `finiteOrFail` → both reject, recorded | **exact on ledger class (F-1 repaired)** |
| Reveal signer `isSignedBy(receiver)` `:65` | `VALIDATE SIGNATURE OF RECEIVER-PKH …` (`:137-139`) | exact |
| `sha3_256(preimage) == config.image` `:66` | `CALL "sha3_256" USING RL-PREIMAGE RETURNING WS-HASH` + `IF WS-HASH IS NOT EQUAL TO IMAGE OF CONFIG-DATUM → REJECT "INVALID PREIMAGE"` (`:140-145`); registry `src/cps/transform.ml:3515` — same FIPS-202 family as the source's `Builtins.sha3_256` (`:4,66`); no hash substitution | exact |
| error literals `:70-77` | uppercased/verb-carried; recorded `:26` | recorded, cosmetic |
| preimage arbitrary length `:10,25` | `RL-PREIMAGE PIC X(32)` (`:72`) → stronger on non-32-byte reveals; recorded banner `:58-61` + LIMITATIONS `:22` | recorded gap (CBL-26) |

Purpose never swapped: source is a spending validator; artifact header `purpose:
spending` (`:8`) with the TAG 1 boundary carrying the non-spending reject — A9 ✓.

### 2. Surface legality — PASS

Every form sanctioned; the parse rejection stems from the sanctioned locked
`USAGE DATA TAG 0` line (A6 evidence, not a defect). Forms re-verified this session:

- The one form **new since round 1** — the qualified `VALIDATE TIME-RANGE OF TX-INFO
  OF SCRIPT-CONTEXT IS BEFORE <field> OF <datum>` (`:135-136`) — is sanctioned by:
  LOCK:50-51 (the same qualified verb family, spelled `IS AT OR AFTER`);
  `src/parser/parser.mly:1871` (`VALIDATE TIME_RANGE IS BEFORE id` → `ValidateTimeBefore`
  — in fact present in the pre-lock grammar, unlike `IS AT OR AFTER`, which my grep
  confirmed is absent from parser.mly/transform_validate.ml and is a locked
  pending-route form); CBL-18 (LOCK:50-51 verb family with the range typed in LINKAGE);
  the Phase 8 checked-view authority; and the r1-ACCEPTed precedent CU-005
  `:126-127` (`VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT / IS BEFORE EXPIRATION
  OF AUCTION-DATUM` — read this session, identical shape).
- `IS AT OR AFTER` (TIMEOUT arm, `:129-130`): LOCK:51 verbatim + Phase 8 HTML
  (`:567-570` "`IS AT OR AFTER` requires the validity interval to start at or after the
  deadline … infinite or malformed lower bounds reject") + CBL-27's by-helper pin (the
  Scalus source compares inclusively — source comment `:58` — so the `>=` family, not
  vodka's strict `IS AFTER`). Pending-route by design.
- LINKAGE (`:74-111`) is LOCK:10-43 slot-for-slot (compared line-by-line this session):
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0`, `02 TX-INFO … TAG 0` with the 16 positional
  slots in LOCK's order (`FILLER USAGE DATA. *>` comments identical), `03 TIME-RANGE
  USAGE POSIX-TIME-RANGE`, `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS
  DYNAMIC`, `02 REDEEMER USAGE DATA`, `02 SPENDING-INFO USAGE DATA TAG 1` with
  TX-ID/TX-INDEX, `03 CONFIG-DATUM USAGE DATA TAG 0 OPTIONAL` — CBL-08/09; Phase 8
  (`:588-596`: OPTIONAL = Nothing|Just semantics; "`SCRIPT-PURPOSE` cannot accompany
  this linkage description").
- No `SCRIPT-PURPOSE` (grep → 0) with the tagged LINKAGE: CBL-04/Phase 8. Four
  divisions in order + `END CONTRACT CU-022-HTLC.` matching `CONTRACT-ID. CU-022-HTLC.`
  (`:14`, `:154`): CBL-01; `COMPILER-TARGET. CARDANO-UPLC-V3.`: CBL-05.
- WORKING-STORAGE (`:68-72`): `WS-` prefix (CBL-21); `WS-HASH PIC X(32) VALUE SPACES`
  (FC06 shape); per-arm bind group `01 WS-BIND-REVEAL / 05 RL-PREIMAGE PIC X(32)`
  (FC05 pattern). PROCEDURE (`:113-153`): `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` +
  verb-noun paragraph (CBL-06/20); `IS NOT OMITTED` guard (LOCK:47); `EVALUATE
  MATCHING REDEEMER` with `WHEN CONSTR 0 ()` — empty bind list is grammar
  (`parser.mly:1636-1643`: `separated_list` admits `()`; read this session) and
  CU-005 precedent; `WHEN OTHER` + `END-EVALUATE` (CBL-14/15); word relationals only
  (CBL-13 — `IS NOT EQUAL TO`, `:142`); distinct reason literals on every reject path
  (CBL-07); `CALL "sha3_256"` is a registry spelling (LD-C4; transform.ml:3515); no
  COPY/import/embedded UPLC/host-language code (CBL-24/A7 — Scala vocabulary only in
  comments, mirroring LOCK's own comment style).
- Mechanical scans (this session): `grep -c $'\t'` → 0 tabs; awk scans → no content in
  columns 1-6 and col-7 is `*` or space on every line (CBL-02); `SCRIPT-PURPOSE`
  count 0; `END CONTRACT` ↔ `CONTRACT-ID` match.

### 3. Idiomaticity — PASS

The round-1 class-3 observation (CALL+manual-IF time fence pre-lock idiom breaking arm
parallelism) is resolved by R-1: both arms now open with the same locked verb —
`grep -c "VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT"` → 2, one per arm. The
artifact reads like LOCK/CU-005: banner-documented Constr shapes (`:25-38`), numbered
policy steps (`:115-124`, FC04/CBL-23), LOCK-parallel guard/arms/ELSE. No class-3
finding.

### 4. Honesty — PASS (no fabrication; corrected records verified true)

Everything testable was tested and matched:

- I re-derived the corrected LIMITATIONS records from primary sources rather than
  crediting them: the arithmetic in `:23` (open-lower 1 ms weaker; `timeout <= b+1` vs
  `timeout <= b`), `:25` (strict-upper exact / closed-upper 1 ms stricter / unbounded
  both reject), and `:30` (net relation) all check out against
  `transform_validate.ml:401-443`, `transform_v3_helpers.ml:2128-2141`, `Contexts.scala:
  138-143`, `Interop.scala:483-505`, `LinearVestingValidator.scala:72-84`, cape
  `HtlcValidator.scala:30-42`, and source `:57-66,72` — all read this session. The net
  relation sentence is true in both directions (CBL-28).
- VERIFICATION.md:21 records command, exit 1, state
  `parse-rejected-route-prelock`, and the 76:36 diagnostic — my own reproduction
  (class 6) matches in position, message class, and offending construct.
- Banner claims verified: `scalus 0.18.2` per source `build.sbt:6` (`val scalusVersion
  = "0.18.2"` — read this session); source line refs 57-60 / 62-66 / 63 / 64 / 72
  (all match my full read); "Interop.scala 490-492" — the "Always exclusive …
  strictUpperBound" comment sits exactly at those lines; TIMEOUT/REVEAL arm summaries
  match source `:57-60` / `:62-66`.
- "reviewer token left 'queued' for the controller" (LIMITATIONS `:29`) — true
  (header `:12`).
- **O-1 (non-blocking observation, no correction demanded):** the cabol
  lane-uncertainties paragraph (LIMITATIONS `:32`, note (5)) still describes the
  round-1 `tx-valid-to` PosInf runtime-failure reading (`transform.ml:2690-2730`,
  `transform_v3_helpers.ml:2120-2142`). The artifact no longer contains `tx-valid-to`
  (grep → 0), so the note is moot — but it is an accurate statement of an analysis the
  lane performed, not a false claim about the current artifact, and no R-1..R-6 item
  prescribed its removal. Controller may sweep it when closing the wave; not a class-4
  defect.

### 5. License/provenance — PASS

- Header A1 fields all present and independently verified this session: unit-id,
  corpus-row CC-0022, source-repo, source-commit `cbc86fc5d5a2…` (matches the corpus
  checkout directory), source-path, source-sha256 (my own `shasum` matches), license
  MIT (corpus `licenses/…/LICENSE` read this session: "MIT License / Copyright (c)
  2025 Cardano Foundation"), purpose spending, base-commit (ancestor-verified above),
  date 2026-09-22 (ask-pinned), lane `w1-cc-0022-cabol` (O-2), reviewer `queued`
  (`:12`). SOURCE.md carries the same row/repo/pin/path/sha256/license/base-commit
  values and is byte-identical to round 1.
- **Reviewer token ruling:** `queued` is correct. CBL-30(1) (`sections/cabol.md:
  360-363`): the token "is written `queued` by lanes and filled ONLY by the controller,
  per A11/A12, after ACCEPT". `review-log.jsonl` (grep this session) contains 5 CU-022
  rows, all `w1-r1`; the cabol row's verdict is REVISE — no ACCEPT has ever been
  recorded for this artifact, so no reviewer id may be filled yet. The only in-tree
  header carrying an id is the pilot's post-ACCEPT state
  (`CU-041-…vesting-aike.cabol`: `reviewer: qwen3.8-max/smoke-cu041-r2-review-qwen38-
  2026-09-22 (ACCEPT, a6 confirmed)`), stamped after its ACCEPT — the same law. On the
  ask's "queued-plus-reviewer-id on artifacts already through an earlier review round"
  wording: an artifact whose only earlier round ended in REVISE has no reviewer id to
  carry until the accepting round exists; stamping one now would misstate review
  provenance. After this round's ACCEPT the controller fills the id per CBL-30(1).
- **O-2 (non-blocking, carried forward per R-6):** F-3 lane-id shape (`w1-cc-0022-cabol`
  header vs `w1-cu-022-cabol` in coverage.jsonl) — my grep survey confirms all 24 W1
  cabol headers still carry `w1-cc-NNNN-cabol`, so the revise lane correctly did not
  diverge unilaterally; controller reconciliation, unchanged from round 1. F-4
  (SOURCE.md translation date 2026-09-23 vs header 2026-09-22) — SOURCE.md is
  byte-unchanged; same controller-level note. Neither is an artifact defect.

### 6. Parse evidence — PASS

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol` (binary is the
pre-existing `_build/install/default/bin/cabol`; no build run, per the ask):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.cabol
examples/…/CU-022-cardano-foundation-template-htlc-scalus.cabol:76:36: examples/…/CU-022-cardano-foundation-template-htlc-scalus.cabol:76:36: Syntax error

  76 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'
EXIT=1
```

Matches VERIFICATION.md:21 and the ask's expected first diagnostic line exactly
(position 76:36, `Syntax error`, `Unknown keyword '0'`, offending construct the locked
`USAGE DATA TAG 0` — the same keyword class as LOCK's own documented `10:36` failure,
`sections/cabol.md:26-34`). The position shift vs round 1 (75:36 → 76:36) is exactly
the banner +2 lines / WS-VALID-TO −1 line net movement — independent corroboration that
the gated bytes are the revised bytes.

## A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is authority-sanctioned: tagged
`USAGE DATA TAG n` LINKAGE with OPTIONAL/OCCURS DYNAMIC and typed usages (LOCK:10-43,
CBL-09, Phase 8 LD-C3); qualified `VALIDATE SIGNATURE` / `VALIDATE TIME-RANGE` verbs
(LOCK:48-51, CBL-17/18, Phase 8 checked views); `IS AT OR AFTER` (LOCK:51, Phase 8
:567-570, CBL-27 by-helper pin); `IS BEFORE` (LOCK verb family + pre-lock grammar
parser.mly:1871 + r1-ACCEPTed CU-005 precedent); `EVALUATE MATCHING … WHEN CONSTR n
(binds)` with empty bind list (CBL-15, grammar parser.mly:1636-1643); `CALL "sha3_256"`
(LD-C4 registry, transform.ml:3515).
(b) The parse failure is reproduced above and logged in VERIFICATION.md (regenerated
post-revise; coverage.jsonl row pins the revised sha and the same 76:36 diagnostic
prefix). The rejection stems exclusively from sanctioned locked forms → the artifact is
eligible for `accepted-pending-route`; it must not be weakened to satisfy the pre-lock
route (rubric §5).

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` artifact → `bce968fa…` (ask pin ✓); corpus `HtlcValidator.scala` →
   `a5e945cf…` (expected ✓).
2. `git show 6697c680e:<artifact> | shasum -a 256` → `738133fb…` = round-1 pin;
   `git diff 6697c680e -- <artifact>` → exactly 3 hunks (R-1/R-2 + WS-VALID-TO
   deletion); leftover grep (`tx-valid-to|WS-VALID-TO|IS GREATER THAN|crowdsale`) → 0
   matches.
3. Read IN FULL: artifact (154 lines), corpus source (79 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, round-1 REVIEW.md + SHA256SUMS, REVIEW-RUBRIC.md,
   `sections/cabol.md` (CBL-01..30), LOCK fixture, stale prior w1-r2 draft (provenance
   note above).
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, `76:36 Syntax error` /
   `Unknown keyword '0'` on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — reproduces
   VERIFICATION.md:21 and the ask's first diagnostic line.
5. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git log --oneline
   2c2700dcc..HEAD -- src/` → 0 commits; `git status --porcelain` on the unit dir →
   empty; artifact's last commit = `fccd5ef18` (the revise commit).
6. Compiler reads: `transform_validate.ml:40-58` (module doc: effective endpoints,
   closure boolean), `:360-399` (ValidateTimeAfter, `~dir:1`), `:401-443`
   (ValidateTimeBefore, `~dir:(-1)`, `PLt [eff_end; expiry]`); `transform_v3_helpers.ml:
   2099-2141` (`bound_effective_endpoint`: closed → raw, strict → value ± 1);
   `transform.ml:3515` (`"sha3_256"` registry) and `:3571-3572` (tx-valid-from/to,
   now unused by the artifact).
7. Grammar reads: `parser.mly:1625-1643` (EVALUATE MATCHING / WHEN CONSTR arm,
   `separated_list` → empty bind list legal), `:1856-1877` (validate_statement: TIME
   RANGE IS AFTER/IS BEFORE; no AT-OR-AFTER — grep confirmed absent), `:700-722`
   (blaster validity-range rules).
8. Phase 8 HTML reads: `:230-240` (validity view: closed `t` → `t`, open → `t+1`,
   infinite/malformed reject when evaluated), `:565-572` (`IS AT OR AFTER` doc),
   `:588-614` (SCRIPT-PURPOSE ban, OPTIONAL/OMITTED semantics, boundary atomicity,
   LD-C4 CALL registry).
9. Corpus Scalus evidence (read-only, corpus root never written): `Contexts.scala`
   (`finite`/`finiteOrFail` return the raw `Finite(time)`, `:138-143` incl. the
   `finite(0)` trap doc), `Interop.scala:483-505` ("Always exclusive …
   strictUpperBound for every shape" `:490-493`; `finiteExclusive` upper `:494-495`;
   `finiteInclusive` lower `:497-500`), `LinearVestingValidator.scala:72-84`
   ("The ledger always constructs a finite validity-range lower bound as inclusive"),
   cape `HtlcValidator.scala:30-42` ("the protocol-version change that made finite
   upper bounds exclusive"), `ToDataMacros.scala:244-256` (`findADTConstrIndex`
   declaration order), `build.sbt:1-10` (`val scalusVersion = "0.18.2"`),
   `HtlcTransactions.scala` (grep: `Action.Reveal` `:49`, `Action.Timeout` `:70`),
   `LICENSE` (MIT, (c) 2025 Cardano Foundation — full read).
10. Precedent reads: CU-005 `:126-127` (qualified `IS BEFORE`, r1-ACCEPTed); header
    surveys — `reviewer:` and `lane:` tokens across all `*.cabol` under
    `examples/corpus-idiomatic/cardano-2026-08-29/` (all 24 W1 headers `w1-cc-NNNN-cabol`,
    `queued` variants only; the single id-bearing header is CU-041's post-ACCEPT pilot
    artifact, located by grep).
11. Ledgers (read-only): `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
    (grep CU-022 → 5 rows, all `w1-r1`, cabol verdict REVISE by qwen3.8-max);
    `coverage.jsonl` CU-022 cabol row (`artifact_sha256` = `bce968fa…`, diagnostic
    prefix `76:36`, `parse_state: parse-rejected-route-prelock`, `revision:
    w1-r1-revise (2026-09-23)`).
12. Mechanical artifact scans: tabs (0), cols 1-6 / col-7 (awk, clean),
    `SCRIPT-PURPOSE` (0), `END CONTRACT` ↔ `CONTRACT-ID` match, count of the qualified
    TIME-RANGE verb head (2 — one per arm).
13. LIMITATIONS/SOURCE/VERIFICATION claim audit: every cabol-section line reference and
    citation listed in classes 1/4 above.

## Not checked / not run

- No compilation or execution of the artifact (pre-lock route rejects the locked
  surface by design; `dune build`/`make` forbidden by the ask). Runtime semantics were
  read from the baseline-pin compiler sources (src/ verified unchanged since
  `2c2700dcc`), not executed; no UPLC / execution-unit measurement.
- The `_build/install/default/bin/cabol` binary was used as found (pre-existing
  symlink; it ran and produced the expected diagnostic). I did not audit the build
  tree's freshness beyond that behavior — per the ask, a missing/stale executable
  would have been recorded as a finding; it was present and behaved exactly as the
  logged gate describes.
- Scalus **0.18.2** (the template's pin) was not executed or byte-verified; the library
  corroboration is the corpus's later `scalus3/scalus @ ea3f939bdc3b` checkout (the
  same version caveat the lane recorded; the template's own inclusive/exclusive
  comments are the version-pinned primary evidence).
- The translator's self-report (not in the repo; bias control) — not requested, not
  reconstructed.
- The other four language artifacts of CU-022 are out of scope; the non-cabol sections
  of the unit's LIMITATIONS.md were read only as context and were not audited.
- FC00–FC07 parse regression not re-run (style guide records 8× exit 0 at 2026-09-22).
- Campaign ledgers beyond the two CU-022 greps above; `campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `STATUS.md` not audited; nothing ledger-side
  written.
- Sibling W1 round-2 review dossiers were not consulted before forming this verdict.

## Evidence hashes

All files relied on are pinned in the sibling `SHA256SUMS` (repo-relative paths from
`/Users/angerman/Projects/zw3rk/cabol`; corpus paths absolute under
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`,
which was opened read-only and never written). The round-1 artifact bytes exist only as
git object `6697c680e` (worktree-clean); their sha256 `738133fb…` matches the round-1
dossier pin and is recorded above.

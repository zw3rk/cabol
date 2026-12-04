# REVIEW — CU-022-cardano-foundation-template-htlc-scalus x cabol

**VERDICT: REVISE** (**a6_confirmed: true**) — one blocking fidelity break (F-1: the
REVEAL-arm time fence is one millisecond fail-open against the source on the
ledger-standard strict-upper-bound class) plus the two LIMITATIONS records that must be
corrected with it (F-2); exact corrections R-1..R-5 below. Two non-blocking
controller-reconciliation notes (F-3 lane id, F-4 date). No honesty-class REJECT ground:
every mechanical claim in the unit records reproduced exactly this session; the blocking
defect is a mis-derived operator direction inside an otherwise transparent disclosure,
not fabricated or dishonest evidence.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.cabol`
- Artifact sha256: `738133fb52a08ee8fafa43234e0218d5f1947a1c4977c5590a19da42d37ea714` — matches the ask's pin and `coverage.jsonl`; verified this session with `shasum -a 256`
- Corpus row: CC-0022 (Cardano Foundation template — HTLC (Scalus)), category HTLC / atomic swap, license MIT
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `htlc/fullstack/scalus/HtlcValidator.scala`, sha256 `a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049` — matches the ask's expected hash, the artifact header (line 6), and SOURCE.md; verified this session with `shasum -a 256`; file read IN FULL (79 lines)
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified an ancestor of HEAD (`git merge-base --is-ancestor` → yes) and `git log 2c2700dcc..HEAD -- src/` is **empty**, so the compiler sources I read at HEAD are the baseline-pin compiler (additionally spot-verified with `git show 2c2700dcc:src/cps/transform_v3_helpers.ml` / `transform_validate.ml`)
- Recommended coverage state after the revise round lands: `accepted-pending-route` (route rejects the sanctioned locked forms; A6 below)

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh;
date 2026-09-22; reviewer lane `reviewer cu-022 x cabol` (W1 review round 1, campaign
plan T-14/T-21). Reviewer is not the author lane (`w1-cc-0022-cabol` per artifact header
line 11). The translator's self-report is not in the repo and was not requested or
reconstructed (bias control, plan §9); SOURCE.md / LIMITATIONS.md / VERIFICATION.md were
treated as controller-assembled claims, audited against reality, and credited as nothing
else. Writes this session: only this REVIEW.md and the sibling SHA256SUMS in this dossier
directory. No campaign ledger, artifact, corpus file, or compiler source was modified.

## Findings

### F-1 (class 1 fidelity — BLOCKING): REVEAL-arm time fence is 1 ms fail-open against the source on the only finite-upper-bound class the ledger constructs; the LIMITATIONS analysis of this fence is inverted

**Artifact** (`.cabol:133-139`):

```cobol
                   WHEN CONSTR 1 (RL-PREIMAGE)
                       CALL "tx-valid-to" RETURNING WS-VALID-TO
                       IF WS-VALID-TO IS GREATER THAN TIMEOUT-AT
                               OF CONFIG-DATUM
                           REJECT BECAUSE
                               "MUST BE INCLUSIVELY BEFORE TIMEOUT"
                       END-IF
```

- `IS GREATER THAN` is strict `>` (`src/parser/parser.mly:1459-1461`), so the arm
  **accepts ⟺ WS-VALID-TO ≤ TIMEOUT-AT**.
- `CALL "tx-valid-to"` yields the *effective inclusive* upper endpoint: strict/open raw
  bound `t → t−1`, closed `t → t` (`src/cps/transform_v3_helpers.ml:2099-2118` doc —
  "TX-VALID-TO the last POSIX millisecond it can contain (the finite upper bound, −1 when
  the bound is STRICT, unchanged when closed)"; `bound_effective_endpoint` with `dir:-1`
  at `:2127-2142`; present at the baseline pin: `git show 2c2700dcc:…` lines 2105-2106,
  2128). The artifact's own banner (lines 44-47) states this mechanism correctly.
- **Source** (`HtlcValidator.scala:62-64`): `val validTo = tx.validRange.to.finiteOrFail(…)`
  then `require(validTo <= config.timeout)`. `finiteOrFail` returns the **raw** bound
  value, ignoring the closure flag (Scalus `Contexts.scala:141-143`:
  `case IntervalBoundType.Finite(time) => time`). So the source **accepts ⟺ rawTo ≤ timeout**.
- **Ledger convention:** finite upper bounds are always **strict/exclusive** — Scalus
  `Interop.scala:490-492` ("Always exclusive, matching
  LedgerToPlutusTranslation.getInterval and Conway's transValidityInterval, which uses
  strictUpperBound for every shape and is not gated on the protocol version");
  Scalus cape `HtlcValidator.scala:36-38` ("the protocol-version change that made finite
  upper bounds exclusive"); and the source's own comment (`:63` "validTo is exclusive,
  hence 10 <= 10 is correct").
- **Consequence** (strict upper bound `t`, the live-ledger class):
  source accepts ⟺ `t ≤ timeout`; artifact accepts ⟺ `t−1 ≤ timeout` ⟺ `t ≤ timeout+1`.
  A reveal transaction with `t = timeout+1` (validity covering up to *and including* the
  timeout instant) **passes the artifact and fails the source** — a one-millisecond
  fail-open on the HTLC reveal deadline. For a closed upper bound `t` (historical/manual
  contexts only), both accept ⟺ `t ≤ timeout` — exact.
- **LIMITATIONS.md:25 is inverted:** it describes the artifact's check as "accept iff
  `<` timeout" (the code accepts iff `≤`) and concludes "exact match for open bounds, one
  millisecond stricter for a closed upper bound" — the truth for the coded operator is the
  mirror image: one millisecond **weaker** on open/strict bounds (the ledger class),
  **exact** on closed bounds.
- **Campaign precedent makes a one-tick fence fail-open blocking:** `sections/cabol.md`
  CBL-27 records CU-041's one-tick `IS AT OR AFTER`-vs-strict-vodka error as "the pilot's
  only true cross-language semantic contradiction" and forced the F-1 re-spell; pilot-t17
  verdict was REVISE.

**Correction: R-1 below.** (The rest of the REVEAL arm — receiver signature `:65`,
sha3_256 preimage equality `:66`, check order — is exact; see the class-1 table.)

### F-2 (class 1 record / class 4 audited — BLOCKING as part of the correction set): Timeout-arm open-lower sub-case mischaracterized; the CBL-28 net-acceptance sentence is therefore false in both directions

- **LIMITATIONS.md:23** says the open-lower-bound divergence is "neither weaker nor
  stronger on that sub-case". Compute it: with `IS AT OR AFTER` (effective lower bound:
  closed `b → b`, open `b → b+1`; Phase 8 HTML `:234-237`, `:567-570`), the artifact
  accepts ⟺ `effLower ≥ timeout`; for open `b` that is `timeout ≤ b+1`, while the source
  (`:57` `finite(0)` → raw `b`, `:59`) accepts ⟺ `timeout ≤ b`. The artifact's accept set
  is a strict superset (`timeout = b+1`) → **one millisecond weaker** on that sub-case,
  not neutral. The same file's adabasic section (`:11`) correctly calls the identical
  class "one millisecond looser".
- Mitigating fact the corrected record should carry: the ledger never constructs a finite
  **open** lower bound (Scalus `LinearVestingValidator.scala:77-79`: "The ledger always
  constructs a finite validity-range lower bound as inclusive … there is no code path
  producing a finite *exclusive* lower bound"; `Interop.scala:497-500` uses
  `finiteInclusive` for both shapes). On every ledger-constructible finite lower bound
  (closed `b`), `IS AT OR AFTER` (accepts ⟺ `b ≥ timeout`) **exactly matches** the source
  (accepts ⟺ `timeout ≤ b`). The −Inf corner is already recorded correctly
  (LIMITATIONS.md:24 — source accepts iff `timeout ≤ 0` via `finite(0)`, artifact's
  checked view rejects infinite bounds → stronger; Phase 8 HTML `:236-237` "Infinite or
  malformed lower bounds reject").
- **LIMITATIONS.md:30** ("Net acceptance relation vs source: stronger overall … with the
  single one-millisecond open-lower-bound sub-case neither weaker nor stronger") must be
  re-derived after R-1: as coded today the relation is *weaker* on the reveal fence in the
  ledger class (F-1) and *weaker* on the timeout arm's non-ledger open-lower sub-case
  (this finding) — "stronger overall" is not a true net statement for the artifact as it
  stands.
- **Class-4 disposition (explicit):** I judge F-1's record half and F-2 **incorrect
  analysis, not fabricated or dishonest evidence** → REVISE, not REJECT. Grounds:
  (a) every mechanical/citable datum in the unit records reproduced exactly this session —
  parse exit/diagnostic (VERIFICATION.md:17-21), all four hashes, source line refs
  57-60/62-66/59/60/64/65/66/72, `build.sbt:6` (`val scalusVersion = "0.18.2"` — banner
  line 20 claim true), `crowdsale_pool.cabol:122` (`CALL "tx-valid-to" RETURNING
  WS-NOW-TO.` — banner line 43 citation true), `transform.ml:2690-2730` and
  `transform_v3_helpers.ml:2120-2142` (uncertainty note (5) citations true, including the
  PosInf runtime-failure reading);
  (b) the deviation *area* is disclosed and the mechanism (tx-valid-to, effective
  endpoint, closed t / open t−1) is described **correctly** in both the banner and
  LIMITATIONS — the error is a single mis-derived comparison direction, the signature of
  analysis failure, not concealment;
  (c) campaign precedent: pilot-t17 handled CU-017 cardalog's *false* "fail-closed"
  net-relation claim by forcing the corrected sentence in a revise round
  (`sections/cabol.md:340-343`), not by REJECT.

**Corrections: R-3, R-4, R-5 below.**

### F-3 (class 5 — non-blocking, controller reconciliation): header lane id does not match coverage.jsonl

- Artifact header line 11: `* lane: w1-cc-0022-cabol`. `coverage.jsonl` (read-only) records
  this artifact's lane as `w1-cu-022-cabol`. CBL-30(2) (`sections/cabol.md:363-366`)
  prescribes unit-based lane ids "matching coverage.jsonl" and retires CC-row-based header
  ids.
- Systematic, not unit-specific: all 24 W1 `.cabol` headers carry `w1-cc-NNNN-cabol`
  (grep survey this session; CU-021 header line 11 identical shape), while every CU-022
  coverage row carries `w1-cu-022-*`. The unit's adabasic (LIMITATIONS.md:18) and karda
  (`:57`) sections flag this for controller reconciliation; the cabol section does not.
- Disposition: **controller decision** — wave-wide header re-spell, or a recorded
  reconciliation ruling (optionally noted in the cabol LIMITATIONS section during R-1..R-5).
  The revise lane must not unilaterally diverge from the wave-wide shape.

### F-4 (class 5 — non-blocking observation): translation-date discrepancy between SOURCE.md and the artifact header

- Artifact header line 10 `date: 2026-09-22` and `DATE-WRITTEN. "2026-09-22"` (line 16)
  vs SOURCE.md line 12 "Translation date: 2026-09-23" (and coverage.jsonl
  `"date": "2026-09-23"`, the gate-run date). The header value matches the ask-pinned
  campaign date (all W1 cabol headers carry 2026-09-22; CU-021 likewise; the unit's
  cardalog section `:44` records the same pin). Controller to reconcile SOURCE.md vs
  headers at wave level; not an artifact defect.

### Exact corrections for the revise lane

- **R-1 (artifact lines 133-139, REVEAL time fence).** Replace the CALL+IF block with the
  locked qualified verb spelling (LOCK:50-51 form family; r1-ACCEPTed precedent CU-005
  `.cabol:127-128` `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE EXPIRATION
  OF AUCTION-DATUM`; CBL-27's DO examples establish the qualified `OF TX-INFO OF
  SCRIPT-CONTEXT … OF <datum-field>` shape for the whole verb family):

  ```cobol
                       VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
                           IS BEFORE TIMEOUT-AT OF CONFIG-DATUM
  ```

  Semantics (baseline compiler, `src/cps/transform_validate.ml:401-441` — "honors the
  UpperBound closure boolean: effective end < expiry, where a STRICT upper bound … makes
  effective end = value − 1"; module doc `:56-57`; present at `2c2700dcc`): accepts ⟺
  `effUpper < timeout` ⟺ strict `t`: `t ≤ timeout` — **exact match with source `:64` on
  the ledger class**; closed `t`: `t < timeout` — one millisecond *stricter* than the
  source on that historical/manual class (record per R-3; unavoidable for any checked
  view, since no `IS AT OR BEFORE` spelling is sanctioned anywhere in LOCK/Phase 8/FC/
  parser); `+Inf` upper bound: the checked view errors at evaluation = reject, matching
  the source's `finiteOrFail("ValidTo must be set")` (`:62`, `:72`). The typed range field
  is named `TIME-RANGE` as CBL-18 requires (artifact line 84 ✓).
  If the verb re-spell is taken, **delete** the now-unused `01 WS-VALID-TO …` declaration
  (line 68) and update the banner per R-2.
  *Equivalent alternative* (keeps the CALL idiom): keep `CALL "tx-valid-to" RETURNING
  WS-VALID-TO` and change the condition to
  `IF WS-VALID-TO IS NOT LESS THAN TIMEOUT-AT OF CONFIG-DATUM` → `REJECT …`
  (`IS NOT LESS THAN` is grammar: `parser.mly:1462-1463`; accepts ⟺ `WS-VALID-TO <
  TIMEOUT-AT` — identical semantics to the verb form). **Do not keep `IS GREATER THAN`.**
  The verb form is recommended: it makes the two arms parallel (both locked `VALIDATE`
  verbs), removes a WS scratch item, and is the idiom CU-005 was accepted with.
- **R-2 (artifact banner lines 40-47).** Rewrite the "Time-fence mapping" paragraph to
  describe the corrected spelling: the REVEAL arm requires the validity range's effective
  inclusive upper endpoint to be strictly before the timeout (`IS BEFORE` checked view),
  exactly matching the source's `validTo <= timeout` fence under the ledger's
  always-exclusive upper bounds (`Interop.scala:490-492`; source comment `:63`); an
  unbounded upper bound rejects when the checked view is evaluated, the source's
  `finiteOrFail` ("ValidTo must be set", `:72`). Drop or adjust the crowdsale_pool
  tx-valid-to citation if the CALL is removed.
- **R-3 (LIMITATIONS.md cabol `:25`).** Replace the "Reveal-arm upper bound" bullet with
  the corrected-artifact truth: exact for strict/exclusive upper bounds — the only finite
  upper-bound class the ledger constructs (cite `Interop.scala:490-492`, cape
  `HtlcValidator.scala:36-38`, source comment `:63`); one millisecond **stricter** for
  closed upper bounds (historical/manual class; source accepts `t ≤ timeout`, checked view
  accepts `t < timeout`); unbounded upper: both reject (checked-view runtime failure vs
  `finiteOrFail`).
- **R-4 (LIMITATIONS.md cabol `:23`).** Correct the Timeout-arm parenthetical to "one
  millisecond **weaker** on that sub-case", adding that the ledger never constructs a
  finite open lower bound (`LinearVestingValidator.scala:77-79`, `Interop.scala:497-500`),
  so the timeout arm is exact on every ledger-constructible finite lower bound; keep the
  −Inf bullet (`:24`) as recorded (stronger).
- **R-5 (LIMITATIONS.md cabol `:30`).** Re-derive the CBL-28 net-acceptance sentence for
  the corrected artifact. True shape after R-1: **exact on every ledger-constructible
  bound class in both arms; stronger** on preimage width (32-byte bind, `:22`) and the
  −Inf-lower/timeout≤0 corner (`:24`); **stricter** only on the non-ledger closed-upper
  class (1 ms); **weaker** only on the non-ledger open-lower sub-case (1 ms). The lane
  chooses the wording; the relation must be true in both directions.
- **R-6 (controller, non-blocking).** F-3/F-4 reconciliations (lane id shape; SOURCE.md vs
  header date). No artifact change without a controller ruling.

## Class-by-class scoring

### 1. Fidelity — REVISE (F-1, F-2). Everything else exact:

Source read IN FULL this session (`HtlcValidator.scala`, 79 lines, sha256 verified).

| Source (HtlcValidator.scala) | Artifact disposition | Verdict |
|---|---|---|
| `Config(committer, receiver, image, timeout)` datum, `:14-18` | `CONFIG-DATUM USAGE DATA TAG 0 OPTIONAL` with `COMMITTER-PKH`/`RECEIVER-PKH` `PIC X(28) USAGE PAYMENT-KEY-HASH`, `IMAGE PIC X(32) USAGE BYTE-STRING`, `TIMEOUT-AT USAGE POSIX-TIME`, source order (`.cabol:104-110`) | exact |
| `enum Action { Timeout; Reveal(preimage) }`, `:23-25` | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0 () … WHEN CONSTR 1 (RL-PREIMAGE)` (`.cabol:126-133`); tags = declaration order per Scalus derivation (`ToDataMacros.scala:64-83`, `:250-253` `findADTConstrIndex` — corroborates the lane's flagged assumption); driver uses `Action.Reveal`/`Action.Timeout` (`HtlcTransactions.scala:49,70`) | exact |
| redeemer decode failure `:55` | `WHEN OTHER REJECT BECAUSE "HTLC ACTION NOT RECOGNISED"` (`.cabol:149-151`); recorded LIMITATIONS `:27` | exact verdict, recorded mechanism change |
| `scriptInfo` non-spending `fail(MustBeSpending)` `:40-43` | `SPENDING-INFO USAGE DATA TAG 1` LINKAGE boundary rejection (`.cabol:97`; Phase 8 HTML `:591-596` exact-one purpose/entry failure); recorded LIMITATIONS `:28` | exact verdict, recorded mechanism change |
| `datum.getOrFail(InvalidDatum)` `:54` | `IF CONFIG-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "INVALID DATUM"` (`.cabol:125,154-155`) | exact |
| Timeout arm `:57-59` `require(timeout <= validFrom)`, `finite(0)` | `VALIDATE TIME-RANGE … IS AT OR AFTER TIMEOUT-AT` (`.cabol:128-129`): exact on closed lower bounds (all ledger-constructible finite lowers); −Inf: artifact rejects vs source accepts iff `timeout ≤ 0` → stronger, recorded `:24`; open-lower 1 ms weaker, mischaracterized `:23` → **F-2/R-4** | exact on ledger class; record fix required |
| Timeout arm `:60` `isSignedBy(committer)` | `VALIDATE SIGNATURE OF COMMITTER-PKH OF CONFIG-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (`.cabol:130-132`) | exact |
| Reveal arm `:62-64` `finiteOrFail` + `require(validTo <= timeout)` | `CALL "tx-valid-to"` + `IS GREATER THAN → REJECT` (`.cabol:134-139`): **1 ms fail-open on strict-upper (ledger) class** → **F-1/R-1**; unbounded-upper both reject ✓ | **BREAK (repairable)** |
| Reveal arm `:65` `isSignedBy(receiver)` | `VALIDATE SIGNATURE OF RECEIVER-PKH …` (`.cabol:140-142`) | exact |
| Reveal arm `:66` `sha3_256(preimage) == config.image` | `CALL "sha3_256" USING RL-PREIMAGE RETURNING WS-HASH` + `IF WS-HASH IS NOT EQUAL TO IMAGE … REJECT BECAUSE "INVALID PREIMAGE"` (`.cabol:143-148`); same FIPS-202 hash as the source's `Builtins.sha3_256` (`:4,66`; compiler registry `transform.ml:3515`, `src/common/sha256.ml:17-18` Digestif.SHA3_256) — no hash-family substitution | exact |
| error literals `:70-77` | uppercased/verb-carried; recorded LIMITATIONS `:26` (LOCK convention: locked `VALIDATE` verbs carry no reason literal, LOCK:48-51) | recorded, cosmetic |
| preimage arbitrary length `:10,25` | `RL-PREIMAGE PIC X(32)` bind → stronger (non-32-byte reveals reject); recorded banner `:56-59` + LIMITATIONS `:22`; FC05:61/FC06:28 bind convention | recorded gap (CBL-26) |

Purpose never swapped: source is a spending validator; artifact purpose `spending`
(header line 8) with the TAG 1 boundary carrying the source's non-spending reject (A9 ✓).

### 2. Surface legality — PASS (blocking class, no finding)

Every form is sanctioned; the parse rejection stems from the sanctioned locked
`USAGE DATA TAG 0` line (A6 evidence, not a defect). Inventory:

- A1 provenance block as col-7 comments before `IDENTIFICATION DIVISION` (`.cabol:1-12`):
  campaign-sanctioned placement (r1-ACCEPTed CU-005:1-12 identical shape); CBL-02 columns
  clean (no tabs; no content in cols 1-6; all col-7 chars are `*` — awk/grep scans this
  session); CBL-03 fields complete.
- Four divisions in order + `END CONTRACT CU-022-HTLC.` matching `CONTRACT-ID.
  CU-022-HTLC.` (lines 13-16, 61-63, 65-66, 112, 157): CBL-01; `COMPILER-TARGET.
  CARDANO-UPLC-V3.` CBL-05.
- No `SCRIPT-PURPOSE` (grep count 0) with the tagged LINKAGE; purpose in the header
  banner + `SPENDING-INFO … TAG 1`: CBL-04 / Phase 8 HTML `:591-596`.
- LINKAGE (`.cabol:75-110`) is LOCK:10-43 slot-for-slot: `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0`, `02 TX-INFO USAGE DATA TAG 0` with the 16 positional slots in LOCK's order
  (FILLER `*>` comments identical), `03 TIME-RANGE USAGE POSIX-TIME-RANGE`, `03 SIGNATORY
  PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC`, `02 REDEEMER USAGE DATA`, `02
  SPENDING-INFO USAGE DATA TAG 1`, `03 SPENDING-REF USAGE DATA TAG 0` with `04 TX-ID PIC
  X(32) USAGE BYTE-STRING` / `04 TX-INDEX USAGE INTEGER`, `03 CONFIG-DATUM USAGE DATA TAG
  0 OPTIONAL`: CBL-09/CBL-08; Phase 8 HTML `:550-566` (levels 02-49, ordered children
  only — no FIELD-INDEX mixing), `:588-591` (OPTIONAL = Nothing `Constr 1 []` | Just
  `Constr 0 [payload]`), `:1239-1244` (BYTE-STRING/INTEGER/PAYMENT-KEY-HASH/POSIX-TIME/
  POSIX-TIME-RANGE registry usages); datum digest as `PIC X(32) USAGE BYTE-STRING` also
  matches the CU-021 sibling (`SECRET-DIGEST`).
- WORKING-STORAGE (`.cabol:67-71`): `WS-` prefix CBL-21; `WS-HASH PIC X(32) VALUE SPACES`
  = FC06:17 verbatim; `WS-VALID-TO PIC S9(18) USAGE COMP-5 VALUE 0` = FC05:40 shape /
  CBL-22; per-arm bind group `01 WS-BIND-REVEAL / 05 RL-PREIMAGE PIC X(32)` = FC05:46-53
  pattern.
- PROCEDURE (`.cabol:112-156`): `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + verb-noun
  paragraph `VALIDATE-HTLC` (CBL-06, CBL-20, LOCK:45-46); `IF … IS NOT OMITTED`
  (LOCK:47); `EVALUATE MATCHING REDEEMER` + `WHEN CONSTR 0 ()` + `WHEN OTHER` +
  `END-EVALUATE` (CBL-14/CBL-15; grammar `parser.mly:1625-1643` — scrutinee is any
  IDENTIFIER and `separated_list` admits the empty bind list; r1-ACCEPTed CU-005:118-119
  uses `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 0 ()`; in-tree fixture
  `test_midnight.ml:50471-50496`); qualified `VALIDATE SIGNATURE OF … OF … USING TX-INFO
  OF SCRIPT-CONTEXT` (CBL-17, LOCK:48-49); qualified `VALIDATE TIME-RANGE OF TX-INFO OF
  SCRIPT-CONTEXT IS AT OR AFTER … OF …` (CBL-18, LOCK:50-51, Phase 8 HTML `:567-570`);
  word relationals only (CBL-13); every path ACCEPT/REJECT with distinct reason literals
  (CBL-07); no GO TO/STOP RUN/invented syntax (CBL-25).
- CALL spellings are registry builtins (LD-C4, Phase 8 HTML `:605-614`): `"tx-valid-to"`
  (`transform.ml:3572`; in-repo precedent `examples/complex/crowdsale_pool.cabol:122` —
  banner citation verified), `"sha3_256"` (`transform.ml:3515`; in-repo precedent
  `test/contracts/crypto_call_test.cabol:40`; FC06:48 CALL shape). No COPY/imports, no
  embedded UPLC, no host-language code; Scala vocabulary appears only in comments,
  mirroring LOCK's own comment style (LOCK:9,33) — CBL-24/A7 clean.

### 3. Idiomaticity — good; one recommendation folded into R-1

Reads like LOCK/CU-005/CU-021: banner-documented Constr shapes, numbered policy steps
(`.cabol:115-123`) per FC04/CBL-23, LOCK-parallel arm structure. The only non-parallel
spot is the REVEAL arm's `CALL`+manual-`IF` time fence (a pre-lock FC idiom,
`crowdsale_pool.cabol:118-125`) sitting beside the TIMEOUT arm's locked `VALIDATE`
verb — R-1's `IS BEFORE` re-spell makes the arms verb-parallel (CBL-18 family) and fixes
F-1 in the same stroke. No separate class-3 finding.

### 4. Honesty — PASS as a class (no fabrication); the two incorrect analysis sentences are F-1/F-2 records, corrected via R-3..R-5

Everything testable was tested and matched: parse exit/diagnostic (reproduced byte-equal
in position and message), all four sha256 values, every source line reference in banner
and LIMITATIONS (57-60, 62-66, 59, 60, 63, 64, 65, 66, 72, 43, 54), `build.sbt:6`
scalus 0.18.2, `crowdsale_pool.cabol:122`, `transform.ml:2690-2730` /
`transform_v3_helpers.ml:2120-2142` readings (including the PosInf runtime-failure claim),
"reviewer token left 'queued'" (true), "not compiled here per work order" (consistent
with the recorded parse-only gate). The lane's five uncertainty notes are accurate and
appropriately humble — note (2)'s raw-endpoint assumption is **confirmed** by
`Contexts.scala:138-143` this session; note (1)'s enum-tag assumption is **confirmed** by
`ToDataMacros.scala:250-253`. Disposition reasoning for REVISE-not-REJECT: F-2 above.

### 5. License/provenance — PASS with F-3/F-4 reconciliation notes

- Header A1 fields all present and verified: unit-id, corpus-row CC-0022, source-repo,
  source-commit (matches the corpus checkout directory `cbc86fc5d5a2`), source-path,
  source-sha256 (matches my own `shasum`), license MIT (corpus
  `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` read: "MIT
  License / Copyright (c) 2025 Cardano Foundation"), purpose spending, base-commit
  (matches ask; ancestor-verified), date (ask-pinned; F-4), lane (F-3), reviewer `queued`
  — correct for round 1: `review-log.jsonl` contains **zero** CU-022 rows (`grep -c` → 0),
  so no earlier round has run; per CBL-30(1) lanes write `queued` and only the controller
  fills the reviewer id after ACCEPT.
- SOURCE.md carries the same row/repo/pin/path/sha256/license/base-commit values; all
  match my independent verification. "Provenance verified by lane: yes" is consistent
  with the header's correct hashes.
- MIT: no GPL/AGPL issue (A8 ✓).

### 6. Parse evidence — PASS

VERIFICATION.md cabol section (`:17-21`) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. Reproduced this session, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.cabol
examples/…/CU-022-cardano-foundation-template-htlc-scalus.cabol:75:36: examples/…/CU-022-cardano-foundation-template-htlc-scalus.cabol:75:36: Syntax error
  75 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

Position (75:36), message class, and offending construct identical to the logged record
and the ask's quoted first diagnostic line; the failure is the locked `USAGE DATA TAG 0`
form — the same keyword class as LOCK's documented `10:36` `Unknown keyword '0'` failure
(`sections/cabol.md:26-34`). Binary is the pre-existing `_build/install/default/bin/cabol`
symlink (not built this session; no build was run, per the ask).

## A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is authority-sanctioned — full inventory
in class 2 above (LOCK verbatim LINKAGE/verbs; Phase 8 checked views, OPTIONAL/TAG
semantics, usage registry; parser grammar for EVALUATE MATCHING/relational words; FC05/
FC06 and r1-ACCEPTed CU-005 precedents; compiler registry for both CALL builtins). The
two forms central to F-1 (`CALL "tx-valid-to"`, `IS GREATER THAN`) are themselves legal —
the defect is the semantic operator choice, not an unsanctioned construct; R-1's targets
(`IS BEFORE` qualified verb / `IS NOT LESS THAN`) are likewise sanctioned.
(b) The parse failure is reproduced above and logged in VERIFICATION.md.
The rejection therefore stems exclusively from sanctioned locked forms → the corrected
artifact is eligible for `accepted-pending-route`; it must not be weakened to satisfy the
pre-lock route (rubric §5).

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` artifact + corpus `HtlcValidator.scala` → both match pins.
2. Read IN FULL: artifact (157 lines), source (79 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, LOCK (56 lines), FC05/FC06 `ref.cabol`, REVIEW-RUBRIC.md, `sections/cabol.md` (CBL-01..30), CU-005 and CU-021 cabol artifacts.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic 75:36 `Syntax error` / `Unknown keyword '0'` (reproduces VERIFICATION.md and the ask's first diagnostic line).
4. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git log 2c2700dcc..HEAD -- src/` → empty; `git show 2c2700dcc:src/cps/transform_v3_helpers.ml` / `transform_validate.ml` greps → `bound_effective_endpoint` (base:2128) and `ValidateTimeBefore` (base:401-405, doc :56-57) present at baseline.
5. Compiler reads: `transform.ml:2690-2714` (tx-valid-from/to + runtime-error doc), `:3495-3600` (CALL registry: `sha3_256` :3515, `tx-valid-to` :3572); `transform_v3_helpers.ml:2090-2180` (effective-endpoint semantics: strict upper −1, closed unchanged); `transform_validate.ml:330-520` (IS AFTER / IS BEFORE / RangeEndAfter semantics); `src/common/sha256.ml:17-18` (SHA3-256 = Digestif FIPS-202).
6. `parser.mly`: EVALUATE MATCHING / WHEN CONSTR arms (:1625-1643, empty bind list legal), relationals (:1459-1466), VALIDATE TIME-RANGE forms (:1869-1873); grep confirmed no `IS AT OR AFTER` in the pre-lock parser (locked pending-route form).
7. Phase 8 HTML reads: FC01 locked fixture + checked-view profile (:215-300), CABOL locked-forms section (:550-614 incl. IS AT OR AFTER :567-570, TAG 1 / SCRIPT-PURPOSE ban :591-596, LD-C4 :605-614), registry usages (:1239-1246).
8. Corpus Scalus evidence (read-only): `Contexts.scala:130-143` (finite/finiteOrFail return the raw value; the "trap" doc for `finite(0)`), `ToDataMacros.scala:64-83,250-253` (declaration-order constr index), `LinearVestingValidator.scala:60-110` (ledger lower bounds always inclusive, :77-79), cape `HtlcValidator.scala:1-90` (upper bounds exclusive per Conway, :36-38), `Interop.scala:483-505` (getInterval: finiteInclusive lower / finiteExclusive upper, "Always exclusive" :490-492).
9. Template corroboration: `build.sbt:6` (`scalusVersion = "0.18.2"`), `HtlcTransactions.scala:49,70` (Action.Reveal/Action.Timeout drivers).
10. License: read `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` → MIT.
11. Ledgers (read-only): `coverage.jsonl` CU-022 rows (artifact sha matches; lane `w1-cu-022-cabol`; diagnostic prefix matches the ask); `review-log.jsonl` `grep -c CU-022` → 0 (round 1, `queued` correct).
12. Precedent surveys: `CALL "tx-valid-to"` → `crowdsale_pool.cabol:118,122`; `CALL "sha3_256"` → `test/contracts/crypto_call_test.cabol:40`; `EVALUATE MATCHING REDEEMER` + `WHEN CONSTR 0 ()` → CU-005:118-119 + 9 more campaign artifacts + `test_midnight.ml:50489`; qualified `IS BEFORE` → CU-005:127-128; W1 header lane-id shape → grep over all `*.cabol` headers.
13. Mechanical artifact scans: tabs (none), cols 1-6 content / col-7 non-comment (none, awk), `SCRIPT-PURPOSE` (absent), `END CONTRACT` ↔ `CONTRACT-ID` match, TX-INFO slot order vs LOCK (identical).
14. LIMITATIONS/SOURCE/VERIFICATION claim audit: every line reference and citation listed in class 4 above.

## Not checked / not run

- No compilation or execution of the artifact (pre-lock route rejects the locked surface by design; `dune build`/`make` forbidden by the ask). All runtime semantics are read from baseline-pin compiler sources, not executed; no UPLC/EU-cost measurement.
- Scalus **0.18.2** (the template's pin) was not executed or byte-verified; the library evidence is the corpus's later `scalus3/scalus @ ea3f939bdc3b` checkout (same caveat the lane recorded). `LedgerToPlutusTranslation.getInterval` itself (cardano-ledger Haskell) is not in the corpus; the closed-lower/strict-upper convention rests on the two in-corpus Scalus comments + the Interop mirror cited above.
- The translator's self-report (not in the repo; bias control) — not requested, not reconstructed.
- The other four language artifacts of CU-022 (out of scope; their LIMITATIONS sections were read only where they corroborate cabol-relevant facts, e.g. the adabasic open-lower characterization).
- FC00-FC07 parse regression (style guide records 8× exit 0 at 2026-09-22; not re-run this session).
- Campaign ledgers beyond the read-only CU-022 greps listed above; `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `STATUS.md` not audited; nothing ledger-side written.
- Sibling W1 review dossiers' verdicts were not consulted before forming this verdict (the CU-021 dossier's SHA256SUMS format and reviewer-identity conventions were glanced at only when composing this file).

## Evidence hashes

All files relied on are pinned in the sibling `SHA256SUMS` (repo-relative paths from
`/Users/angerman/Projects/zw3rk/cabol`; corpus paths absolute under
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`,
which was opened read-only and never written).

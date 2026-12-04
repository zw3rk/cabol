# REVIEW (W2 round 1) — CU-007-cardano-foundation-template-bet-aiken x cabol

**VERDICT: ACCEPT** (**a6_confirmed: true**) — zero blocking findings in any of the six
rubric classes. Every policy-bearing leg of bet.ak is either translated with
authority-sanctioned locked-surface forms or recorded in the artifact banner and
LIMITATIONS.md with a correct net-acceptance direction; the recorded parse failure is
reproduced byte-exactly this session; every locked-surface form the artifact uses is
sanctioned by LOCK, the Phase 8 authority, the style guide, or an accepted campaign
precedent. Recommended coverage state: **accepted-pending-route** (A6). Two non-blocking
class-5 observations (O-1 lane-id shape, O-2 header date) are controller reconciliations
on the CU-022 round-1 F-3/F-4 precedent — no artifact change without a controller ruling.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.cabol` (353 lines)
- Artifact sha256: `dceeddf560f24addec3ca1472a347394384c07c4b7c2fd0b75eda64f55a425c1` — matches the ask's pin and the `coverage.jsonl` CU-007 cabol row `artifact_sha256`; verified this session with `shasum -a 256`; `git status --porcelain` on the unit directory is empty (worktree = HEAD; authoring commit `908fdbacc`, 2026-09-26)
- Corpus row: CC-0007 (Cardano Foundation template — Bet (Aiken)), category Bet / wager, license MIT (corpus repo LICENSE file read this session: "MIT License, Copyright (c) 2025 Cardano Foundation")
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `bet/onchain/aiken/validators/bet.ak`, sha256 `fd1bacc7435ee5063eb8ab3930349ce2d4b9d85093561c0bea8261754da24998` — matches the ask's expected hash, artifact header line 6, SOURCE.md:9, and the `units.jsonl` CU-007 row; verified this session with `shasum -a 256`; file read IN FULL (313 lines)
- Campaign: corpus-idiomatic W2 review round 1 (plan T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — re-verified this session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git log --oneline 2c2700dcc…HEAD -- src/` → 0 commits, so the compiler/parser sources read at HEAD are the baseline-pin sources
- Authorities re-verified by sha256 this session: LOCK `e04afa5e…` and Phase 8 HTML `454ed2ab…` (both match the `sections/cabol.md` pins); REVIEW-RUBRIC.md `cf881b7a…`, `sections/cabol.md` `27ff76ce…` (both match the CU-022 round-2 dossier pins)

## Reviewer identity

Model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max;
review date 2026-09-26; reviewer lane `reviewer cu-007 x cabol` (W2 review round 1,
campaign plan T-21). Review provider per the user's 2026-09-24 third substitution
directive (CLAUDE.md). The ask's identity block carried "date 2026-09-22" — that is the
campaign's surface-baseline verification date, not the review date; the actual review
date (session clock) is 2026-09-26 and is what this dossier states. Reviewer is not the
author lane (`w2-cu-0007-cabol`, artifact header line 11). The translator's self-report
is not in the repo and was not requested or reconstructed (bias control, plan §9);
SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled
claims, audited against reality, and credited as nothing else. Writes this session: only
this REVIEW.md and the sibling SHA256SUMS in this dossier directory. No campaign ledger,
artifact, corpus file, compiler source, or migration dossier was modified; no build was
run; no corpus code was executed; no branch was switched.

## Class 1 — Fidelity (blocking): PASS

Source read in full (`bet.ak`, 313 lines; sha256 verified). The validator has three arms:
mint/CREATE (`bet.ak:38-61`), spend/JOIN (`bet.ak:79-118`), spend/ANNOUNCE_WINNER
(`bet.ak:125-144`), plus `else(_) { fail }` (`bet.ak:149-151`). Leg-by-leg audit:

**CREATE (mint arm) — recorded purpose narrowing, not silent.** The artifact is the
spending side only: one tagged LINKAGE boundary declares exactly one ScriptInfo
constructor (`SPENDING-INFO USAGE DATA TAG 1`, artifact:179; LD-C3, Phase 8 HTML:142/496).
Mint invocations reject at the boundary decode, disclosed in banner:40-52 as "the locked
surface's spelling of the source else(_) fail arm" and in LIMITATIONS.md cabol §1 with
the CU-005 precedent. The source's genuinely dual purpose is preserved in the header
(`* purpose: minting+spending`, artifact:8) and SOURCE.md:26. A9 satisfied per the
rubric's own dual-purpose clause: the gap is honestly recorded. CREATE's six sub-checks
(`bet.ak:41-59`) are enumerated verbatim in the banner:49-52 and LIMITATIONS (unit file,
cabol §1; cross-language §§ for the sibling lanes).

**JOIN — 11 of 12 source legs translated, 1 recorded gap, 1 recorded strengthening.**

| bet.ak leg | line | artifact | verdict |
|---|---|---|---|
| exactly one continuing output | 88-95 | `count-tx-outputs-at-script == 1` (artifact:212-217) | exact |
| input datum required | 99 | `IF BET-DATUM IS NOT OMITTED` (artifact:198) | exact |
| continuing output carries inline datum | 101 | fail-closed `read-output-datum-field-*` probes (artifact:229-241, 275-277); direction disclosed banner:93-97 | exact-direction |
| `player2 == ""` sentinel | 106 | `data-equals(PLAYER2, WS-EMPTY)` requires equality (artifact:220-225) | exact |
| `key_signed(joining_player)` from new datum | 103,108 | probe field 1 → `VALIDATE SIGNATURE OF WS-JOINER` (artifact:229-231) | exact |
| oracle unchanged | 109 | probe field 2 + `FUNCTION EQUALS-BYTES` (artifact:240-245) | exact |
| player1 unchanged | 110 | probe field 0 + `FUNCTION EQUALS-BYTES` (artifact:234-239) | exact |
| `joining != player1` | 112 | `data-equals` EQ==1 → REJECT (artifact:248-254) | exact |
| `joining != oracle` | 113 | `data-equals` EQ==1 → REJECT (artifact:255-261) | exact |
| exact double `== 2 *` | 114-115 | `COMPUTE WS-DOUBLE = WS-IN-LOVELACE * 2` + `IS NOT EQUAL TO` → REJECT (artifact:265-274); equality, not `>=`, preserved | exact |
| expiration unchanged | 116 | probe field 3 int + equality (artifact:275-282) | exact |
| `valid_before(range, new.expiration)` | 117 | `VALIDATE TIME-RANGE … IS BEFORE EXPIRATION OF BET-DATUM` (artifact:286-287) | exact — the source fences the NEW datum's expiration and the artifact fences the INPUT datum's, but the artifact enforces new == old first (:275-282), so the fenced values are provably equal; CBL-27 strict vodka mapping (`IS BEFORE`) correct |
| `has_bet_token` identity | 82-86 | NOT restated — needs Value asset-map enumeration; recorded banner:74-77, LIMITATIONS cabol §2 | recorded gap |
| own input per `find_input` | 72 | strengthened to `count-tx-inputs-at-script == 1` (artifact:205-209) | recorded strengthening (banner:99-106, LIMITATIONS §6): rejects multi-own-input txs the source resolves per-input |

**ANNOUNCE_WINNER — 4 of 7 legs exact, 3 recorded deviations, directions correct.**

| bet.ak leg | line | artifact | verdict |
|---|---|---|---|
| input datum required | 126 | same `IS NOT OMITTED` guard (artifact:198) | exact |
| `winner ∈ {player1, player2}` | 133-136 | two `data-equals` legs OR-ed via `WS-IS-PLAYER` (artifact:301-316); disjunction preserved | exact |
| `player2 != ""` | 137 | `data-equals` EQ==1 → REJECT "BET HAS NOT BEEN JOINED" (artifact:291-296); inversion correct | exact |
| `key_signed(oracle)` | 140 | `VALIDATE SIGNATURE OF ORACLE OF BET-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (artifact:341-342) | exact |
| `valid_after(range, expiration)` | 141-143 | `VALIDATE TIME-RANGE … IS AFTER EXPIRATION OF BET-DATUM` (artifact:343-344); CBL-27 strict vodka mapping correct | exact |
| exactly one output | 130 | implied corollary `count-tx-outputs-at-script == 0` (artifact:321-326) | recorded deviation: never rejects a source-accepted tx (source accept ⇒ sole output to winner's key address ⇒ 0 script outputs), but admits multi-non-script-output txs the source rejects — arm is weaker on this leg, correctly stated in the net-relation sentence |
| payout `NoDatum` | 138 | no probe exists; NOT restated | recorded gap (banner:90-92, LIMITATIONS §5) |
| payout address `== from_verification_key(winner)` | 139 | proxy `value-paid-to-pubkey(winner, lovelace) > 0` (artifact:330-336) | recorded proxy (banner:83-89, LIMITATIONS §4): rejects 0-lovelace payout the source accepts (stronger corner), accepts winner-paying output among several (weaker corner) — both directions disclosed |

Datum/redeemer encodings match the source declarations: `BetDatum` = Constr 0, four
positional fields in declaration order (player1, player2, oracle, expiration;
`bet.ak:20-27` ↔ artifact:184-189); `Action` JOIN = Constr 0 fieldless, ANNOUNCE_WINNER =
Constr 1 with `winner` (`bet.ak:29-32` ↔ artifact:200/288; Aiken declaration-order tags).
The `player2` flat `""` sentinel (`bet.ak:22-24`) is carried as opaque `USAGE DATA`
(artifact:186-187) with the `x""` comparison operand (artifact:132) — the CU-005 idiom,
disclosed. No policy-bearing literal is fabricated: `WS-OWN-HASH PIC X(28) VALUE SPACES`
(artifact:123) is the disclosed-placeholder spelling of CBL-30(3)/CU-084, explicitly not a
source value. Source test blocks (`bet.ak:154-312`) are host-side test code, correctly not
translated (A7; LIMITATIONS cabol §10 — line range verified: the test banner opens at
`bet.ak:154` and the file ends at :312).

No missing, altered, or inverted policy-bearing literal, branch, or operator without a
limitations entry. **Class 1: PASS.**

## Class 2 — Surface legality (blocking): PASS

Full form inventory of the artifact, each mapped to its sanction:

| Form | Artifact line | Sanction |
|---|---|---|
| Leading `*` provenance banner before IDENTIFICATION DIVISION | 1-12 | CBL-03; accepted precedent CU-005:1-12 (identical layout) |
| `IDENTIFICATION DIVISION.` / `CONTRACT-ID. CU-007-BET.` / `AUTHOR.` / `DATE-WRITTEN.` | 13-16 | CBL-01/03, FC01:1-4 |
| `ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` / `COMPILER-TARGET. CARDANO-UPLC-V3.` | 111-113 | CBL-05 |
| Tagged positional LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, `02 TX-INFO USAGE DATA TAG 0.`, `02 SPENDING-INFO USAGE DATA TAG 1.`, `03 SPENDING-REF USAGE DATA TAG 0.` | 156-157, 179-180 | LOCK:10-11, 34-35; LD-C3 (Phase 8 HTML:142, 496) |
| `03 FILLER USAGE DATA. *> …` for all 13 skipped TxInfo slots, in position order | 158-164, 169-175 | LOCK:12-29 (field order identical: inputs, reference inputs, outputs, fee, mint, certificates, withdrawals, [TIME-RANGE], [SIGNATORY], redeemers, datums, transaction ID, votes, proposals, treasury amount, treasury donation — 16 slots, matches Plutus V3 TxInfo) |
| `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` | 165 | LOCK:19; CBL-18 (verb binds the field by name) |
| `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` | 166-168 | LOCK:20-22 |
| `02 REDEEMER USAGE DATA.` | 177 | LOCK:31 |
| `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` | 181-182 | LOCK:36-37 |
| `03 BET-DATUM USAGE DATA TAG 0 OPTIONAL.` with typed `04` fields | 184-189 | LOCK:40-43 shape |
| `04 PLAYER2 USAGE DATA.` (opaque variable-bytes datum slot) | 186-187 | accepted precedent CU-005:105/109 (same `USAGE DATA.` + `*>` comment idiom for the `""` sentinel and variable bytes); CBL-09 typed usages used wherever a typed form exists |
| No `SCRIPT-PURPOSE.` anywhere (grep: zero hits) | — | CBL-04/LD-C3: forbidden with the tagged linkage; purpose stated in banner instead |
| WORKING-STORAGE: `PIC X(28) VALUE SPACES` placeholder | 123 | CBL-30(3), CU-084 r2-verified spelling |
| `PIC X(1) VALUE x""` ADA-selector operands | 127-128, 132 | accepted precedent CU-040:157-158 |
| `PIC S9(18) USAGE COMP-5 VALUE 0` scratch | 134-144 | CBL-22 (FC03:45, FC04:39) |
| `PIC X(28)` bind targets | 149-152 | CBL-22 (FC01:30, LOCK:21) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named verb paragraph `VALIDATE-BET.` | 191-192 | LOCK:45-46; CBL-06/20 |
| `IF BET-DATUM IS NOT OMITTED … ELSE … END-IF.` | 198, 349-351 | LOCK:47, 53-55 |
| `EVALUATE MATCHING REDEEMER` + `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 (WS-WINNER)` / `WHEN OTHER` / `END-EVALUATE` | 199-200, 288, 345-347 | CBL-15 (FC05:68-88); empty-bind `()` and bare `EVALUATE MATCHING REDEEMER` attested in accepted CU-005:118-119 |
| Eight `CALL "…"` probe spellings (`count-tx-inputs-at-script`, `count-tx-outputs-at-script`, `data-equals`, `read-output-datum-field-bytes`, `read-output-datum-field-int`, `sum-input-value-at-script`, `sum-output-value-at-script`, `value-paid-to-pubkey`) | 205-336 | LD-C4 documented builtins; all eight present in the baseline-pin dispatch table `src/cps/transform.ml:3570-3601` (grep this session; `git log 2c2700dcc..HEAD -- src/` empty ⇒ baseline compiler); multi-operand `USING hash <int-literal> RETURNING var` attested CU-040:306-307 |
| `VALIDATE SIGNATURE OF WS-JOINER` (bare) | 231 | FC07:37; accepted locked-surface precedent CU-040:347/461 (bare form on locked artifacts) |
| `VALIDATE SIGNATURE OF … USING TX-INFO OF SCRIPT-CONTEXT` (qualified) | 341-342 | LOCK:48-49; CBL-17 |
| `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE / IS AFTER <datum field>` | 286-287, 343-344 | CBL-18 (LOCK:50-51 qualified shape); grammar:150 (`VALIDATE TIME-RANGE IS ( AFTER \| BEFORE )`); accepted precedent CU-005:127-128 (`IS BEFORE`), CU-005:142-143 / CU-041:84-85 (`IS AFTER`, CBL-27) |
| `FUNCTION EQUALS-BYTES(a, b)` inside `IF NOT` | 236-237, 242-243 | grammar:210 (function catalogue); CU-040:308-311 |
| `COMPUTE WS-DOUBLE = WS-IN-LOVELACE * 2` | 271 | grammar:143 |
| `MOVE 0/1 TO WS-IS-PLAYER` | 301-313 | grammar:140 |
| Word relationals (`IS NOT EQUAL TO`, `IS EQUAL TO`, `IS GREATER THAN`, `IS NOT GREATER THAN`) | throughout | CBL-13 (FC03:64, FC04:52) |
| `REJECT BECAUSE "<literal>"` with a distinct reason per branch | throughout | CBL-07 (FC04:53/62/68) |
| `ACCEPT` last on the success path; `WHEN OTHER` reject | 348, 345-346 | CBL-07/14 |
| Column discipline: Area A col 8 divisions, Area B sentences, col-7 `*` comments, `*>` inline tails | throughout | CBL-02/23 (LOCK); 0 tab characters (grep this session); no `//`, `#`, `--`, `/* */`, `COPY`, or import (grep this session) |

No invented syntax; no cross-language leakage; no pseudo-imports or embedded UPLC (A7);
single self-contained file (CBL-24). The pre-lock parse route rejects at the first locked
form (:156:36, `TAG 0`) — expected and sanctioned per the A6 caveat
(`sections/cabol.md:21-37`): the same route rejects LOCK itself at 10:36 with the same
diagnostic. **Class 2: PASS.**

## Class 3 — Idiomaticity (quality): PASS

Reads like LOCK/CU-005/CU-040: FC05-style banner documenting datum/redeemer Constr shapes
(artifact:26-38), verb-noun paragraph `VALIDATE-BET` (CBL-20), per-arm bind-target group
`WS-BET-BINDS` declared in DATA DIVISION and named as the FC05 idiom (artifact:145-152),
numbered/narrated policy comments in column 7 (CBL-23), distinct `REJECT BECAUSE` literal
per policy branch (CBL-07 — all thirteen rejects carry distinct messages), `WHEN OTHER`
present on the EVALUATE (CBL-14/15), time fences against datum fields with the qualified
TIME-RANGE spelling (CBL-18), ADA-selector empty-bytes operands named in WS with an
explaining comment (CU-040 idiom). One consistency note, not a finding: the bare
`VALIDATE SIGNATURE OF WS-JOINER` (:231) and the qualified `VALIDATE SIGNATURE OF ORACLE
OF BET-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:341-342) mix the two sanctioned CBL-17
forms; both are attested on accepted locked-surface artifacts (CU-040:347 bare; LOCK:48-49
qualified), so no rule is citable against the mix. **Class 3: PASS.**

## Class 4 — Honesty (blocking): PASS

Every testable claim in the controller-assembled companions and the artifact banner was
audited against reality:

1. **Hashes** — artifact and source sha256 re-computed this session; both match the ask,
   the header, SOURCE.md, coverage.jsonl, and units.jsonl. ✓
2. **Source line citations** — every bet.ak line reference in the banner and LIMITATIONS
   was spot-checked against the source: 15-18 (lifecycle comment), 22-24 (sentinel
   comment + field), 29-32 (Action), 38-61 (mint arm), 63-147 (spend arm), 149-151
   (else fail), 82-86 (has_bet_token), 88-95 (continuing census), 99/101/103/106/108,
   109-110, 112-113, 114-115, 116, 117, 125-144, 126, 130, 133-136, 137, 138, 139, 140,
   141-143, 154-312 (tests). All accurate. ✓
3. **Dispatch-table claim** — banner:54-57 claims the eight probes are the shipped V3
   ScriptContext probe CALL table at the base pin; verified: all eight registered in
   `src/cps/transform.ml:3570-3601`, and `git log 2c2700dcc..HEAD -- src/` is empty. ✓
4. **Precedent claims** — CU-005 r1 ACCEPT (style guide CBL-27 cites it; coverage.jsonl
   CU-005 cabol row: `accepted-pending-route`, review `ACCEPT (pilot round 1)`), CU-084
   r2-verified `VALUE SPACES` spelling (CBL-30(3)), CU-040's probe idiom (its artifact
   carries the same `x""` operands, probes, and placeholder at :153-158, and its
   acceptance is campaign record: "170/170 campaign artifacts accepted", commits
   `8954a2260`/`f691684c1`), CU-041 `IS AFTER` re-spell (CBL-27). All real. ✓
5. **Net acceptance relation** — stated per arm with directions (banner:99-109;
   LIMITATIONS cabol §9): JOIN weaker on token identity only, stronger under
   multi-own-input txs; ANNOUNCE_WINNER weaker on output-shape legs, stronger at the
   0-lovelace corner; non-spending purposes reject where the source mint conditionally
   accepts. My independent leg-by-leg analysis (class 1 tables) agrees with every
   direction. The parenthetical "a recorded strengthening the source accept set already
   guarantees" (banner:80-82 / LIMITATIONS §3) is compressed wording — read together with
   the net-relation sentence it is accurate: the corollary narrows the artifact relative
   to omitting the leg and never excludes a source-accepted transaction, while the arm as
   a whole is correctly stated weaker on the output-shape legs. Not an overstatement. ✓
6. **Verification data** — VERIFICATION.md cabol entry (command, exit 1, mechanical
   state, diagnostic) reproduced byte-exactly this session (class 6 below). No fabricated
   verification data. ✓
7. **Lane uncertainties disclosed, not hidden** — LIMITATIONS cabol uncertainty paragraph
   discloses the unattested exact `data-equals` (Data-field, bytes-var) pairing, the
   positive-word-relationals attestation path, and the unverified placeholder resolution.
   I verified the underlying machinery exists at the baseline pin: `data-equals` lowers
   both operands through `Transform_expr.lift_operand_to_data`
   (`src/cps/transform.ml:2968-2984`), which wraps PIC X identifiers and string literals
   with `PBData` and integer sources with `PIData` (`src/cps/transform_expr.ml`, lift
   function, doc comment "Bytestring sources: PIC X identifiers and string literals").
   End-to-end CPS acceptance is not exercisable because the pre-lock parse route rejects
   first — the lane says exactly this ("No parse/compile was run — forbidden by the work
   order; controller verifies"). Disclosure accurate. ✓
8. **LIMITATIONS exists with explicit entries** (A10) and every inexpressible or deviated
   leg found in my own source audit appears in it. No silent simplification found. ✓

No overstated fidelity, no missing limitation, no fake verification. **Class 4: PASS.**

## Class 5 — License/provenance (blocking): PASS (two non-blocking observations)

Header A1 fields (artifact:1-12): unit-id ✓, corpus-row CC-0007 ✓, source-repo ✓,
source-commit `cbc86fc5…` ✓, source-path ✓, source-sha256 ✓ (verified), license MIT ✓
(corpus repo LICENSE read this session: MIT, Copyright (c) 2025 Cardano Foundation — A8
clean), purpose minting+spending ✓ (truthful to the dual-handler source), base-commit
`2c2700dcc…` ✓ (ancestor-verified), date present, lane present, reviewer `queued (a
senior review is pending)` ✓ — `queued` is correct: `review-log.jsonl` (read-only grep
this session) has no CU-007 cabol entry, so this is the artifact's first review round
(CBL-30(1)).

- **O-1 (class 5, non-blocking, controller reconciliation): lane-id shape.** Header line
  11 `* lane: w2-cu-0007-cabol` (and `AUTHOR. "W2-CU-0007-CABOL".` :15) vs
  `coverage.jsonl` CU-007 cabol row `"lane": "w2-cu-007-cabol"` — a zero-padding
  difference. The identical shape exists in the accepted pilot record: CU-005's accepted
  artifact header carries `lane: pilot-cu-0005-cabol` while its coverage row records
  `pilot-cu-005-cabol`; CU-022 round 1 ruled the same pattern non-blocking (F-3,
  controller reconciliation; R-6: "no artifact change without a controller ruling"). The
  lane unambiguously identifies the single W2 CU-007 cabol lane.
- **O-2 (class 5, non-blocking, controller reconciliation): header date vs translation
  date.** Header line 10 `* date: 2026-09-24` and `DATE-WRITTEN. "2026-09-24".` (:16) vs
  SOURCE.md:12 "Translation date: 2026-09-26", the coverage.jsonl row `"date":
  "2026-09-26"`, and the authoring commit `908fdbacc` dated 2026-09-26. The sibling lanes'
  LIMITATIONS state the 2026-09-24 header values were pinned verbatim by the W2 work
  orders (the work orders themselves are not in the repo — not independently verifiable;
  noted as a claim). Same pattern ruled non-blocking in CU-022 round 1 (F-4).

Neither observation is a missing or wrong A1 field; both are recorded for controller
reconciliation per the campaign precedent. **Class 5: PASS.**

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed TRUE

VERIFICATION.md cabol entry records: command `dune exec cabol -- parse <artifact>`
(executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at :156:36 on `01 SCRIPT-CONTEXT USAGE DATA
TAG 0.`. Matches the ask's stated mechanical state and the coverage.jsonl CU-007 cabol
row (`parse_exit: 1`, `parse_state: parse-rejected-route-prelock`).

Reproduced this session (exact command run):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.cabol
examples/…/CU-007-cardano-foundation-template-bet-aiken.cabol:156:36: examples/…/CU-007-cardano-foundation-template-bet-aiken.cabol:156:36: Syntax error
 156 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned
(class-2 inventory above — each row cites LOCK, Phase 8 LD-C3/LD-C4, the style guide, or
an accepted campaign artifact); (b) the parse failure is reproduced and logged (this
section; VERIFICATION.md:16-21). The failure is the locked-surface `TAG 0` form at the
first locked line — the identical failure mode the same route produces on LOCK itself
(`sections/cabol.md:25-29`: exit 1, `Unknown keyword '0'` at 10:36). This is evidence,
not a defect. **a6_confirmed: true** → recommended coverage state `accepted-pending-route`.

## Checks run (this session)

1. `shasum -a 256 <artifact>` → `dceeddf5…` (matches ask/coverage.jsonl).
2. `shasum -a 256 <corpus bet.ak>` → `fd1bacc7…` (matches ask/header/SOURCE.md/units.jsonl).
3. `shasum -a 256` LOCK → `e04afa5e…`, Phase 8 HTML → `454ed2ab…` (match style-guide pins).
4. `_build/install/default/bin/cabol parse <artifact>` from the repo root → exit 1,
   diagnostic :156:36 `Unknown keyword '0'` (reproduces VERIFICATION.md; same failure as
   LOCK on this route).
5. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git log --oneline
   2c2700dcc…HEAD -- src/` → 0 commits (baseline-pin compiler at HEAD);
   `git status --porcelain <unit dir>` → empty (worktree = HEAD); `git log` on the unit
   dir → authoring commit `908fdbacc` (2026-09-26).
6. Grep `src/cps/transform.ml` → all eight CALL probe spellings registered at :3570-3601;
   `data-equals` implementation :2968-2984; `src/cps/transform_expr.ml`
   `lift_operand_to_data` PBData/PIData lifts (lane-uncertainty machinery present at the
   baseline pin).
7. Grep grammar (`docs/CABOL - Formal Grammar Specification.md`): MOVE :140, COMPUTE
   :143, VALIDATE SIGNATURE :149, `VALIDATE TIME-RANGE IS ( AFTER | BEFORE )` :150,
   EQUALS-BYTES in the function catalogue :210.
8. Grep/read accepted precedents: CU-005 `.cabol` (leading banner layout :1-12, opaque
   `USAGE DATA.` datum slots :105/109, `EVALUATE MATCHING REDEEMER` + `WHEN CONSTR 0 ()`
   :118-119, `IS BEFORE` :128, `IS AFTER` :143, header lane `pilot-cu-0005-cabol`);
   CU-040 `.cabol` (`VALUE SPACES` :153, `VALUE x""` :157-158, all eight probes, bare
   `VALIDATE SIGNATURE` :347/461, multi-operand probe USING :306-307, `FUNCTION
   EQUALS-BYTES` :308); FC05 `WHEN CONSTR` :68-88. CU-005 coverage row:
   `accepted-pending-route`, `ACCEPT (pilot round 1)`; lane `pilot-cu-005-cabol`.
9. Read-only ledger greps: coverage.jsonl CU-007 rows (all five languages; cabol row
   `lane: w2-cu-007-cabol`, `parse_exit: 1`, `gate_verdict: OK`), review-log.jsonl (no
   CU-007 cabol entry → round 1, `queued` correct), units.jsonl CU-007 (CC-0007, MIT,
   wave W2, sha256 `fd1bacc7…`).
10. CU-022 round-1/round-2 dossiers (w1-r1/w1-r2) read for the F-3/F-4 lane-id/date
    precedent and dossier format.
11. Hygiene greps on the artifact: 0 tab characters; no `SCRIPT-PURPOSE`, `//`, `#`,
    `--`, `/*`, `COPY`, or import; exactly one `01 SCRIPT-CONTEXT`; `CONTRACT-ID.
    CU-007-BET.` (:14) matches `END CONTRACT CU-007-BET.` (:352); non-ASCII bytes only
    em-dashes inside comments.
12. Corpus repo LICENSE read (MIT; A8 clean). W2 selection
    (`waves/W2-selection.md:67`) confirms CU-007 in W2.
13. Phase 8 authority: LD-C3 (HTML:142, :496) and LD-C4 (HTML:143, :605) located and read.

## What I did NOT check / could not verify

- **No end-to-end compile was run or is runnable**: the pre-lock parse route rejects the
  sanctioned locked forms at :156 before CPS lowering, so CPS/codegen acceptance of the
  probe-operand pairings (the lane's disclosed uncertainty) is unverified by construction
  at this base. I verified only that the lowering machinery exists in the baseline-pin
  sources. This is the A6 accepted-pending-route posture, not a finding.
- **The W2 work orders are not in the repo**, so the sibling lanes' claim that header
  date 2026-09-24 and lane `w2-cu-0007-*` were work-order-pinned is recorded as a claim,
  not verified. The shape discrepancy itself (O-1/O-2) is verified against coverage.jsonl.
- **No corpus code was executed** (hard law): vodka/cocktail helper semantics were judged
  from the CBL-27 pinned mapping (sidan-lab/vodka 0.1.23 STRICT bounds), not re-derived
  from the helper sources.
- I did not review the sibling-language artifacts (`.abas/.clog/.karda/.pascard`) or their
  VERIFICATION.md entries beyond reading the unit companions for cross-claims about my
  artifact; each language has its own reviewer.
- I did not run `dune`/`make` (prohibited); the parse route executable
  `_build/install/default/bin/cabol` was present and ran.

## Verdict

**ACCEPT**, a6_confirmed true → **accepted-pending-route** (A6). Non-blocking
observations O-1/O-2 are controller reconciliations on the CU-022 round-1 F-3/F-4
precedent; no artifact change is required or recommended without a controller ruling.

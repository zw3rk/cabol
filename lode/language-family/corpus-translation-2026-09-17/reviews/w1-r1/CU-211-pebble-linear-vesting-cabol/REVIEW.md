# REVIEW — CU-211-pebble-linear-vesting x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.cabol`
- Artifact sha256: `dbeca86b56c5346f9d49c3437bbb3ba7f3efe3d91e424c07b4189416784c1808` — matches the ask's pin; verified this session with `shasum -a 256`
- Corpus row: CC-0211 (Pebble linear vesting), Vesting / timelock, Apache-2.0 (row data from the ask; corroborated by `waves/W1-selection.md:70` row 15 and the pinned repo's `LICENSE`, read this session)
- Corpus source of record: HarmonicLabs/pebble @ `9f1ee2edb7d8a9e12093146bf0757118ac957ae1`, `examples/linear-vesting/src/index.pebble`; sha256 `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5` — **verified myself** (`shasum -a 256` on the local corpus file; 105 lines, read IN FULL)
- Campaign base pin: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (exists: `git log -1 2c2700dcc…` → 2026-09-18 "review(stage0): accept finite R4 exit correction")

Zero blocking findings in all six rubric classes. Non-blocking observations O-1..O-5 at the end; none requires an artifact change, and per rubric §2 ACCEPT stands ("the artifact stands as-is"). O-1 records the reviewer's resolution of the lane's flagged `tx-valid-from` boundary uncertainty, with an exact recommended LIMITATIONS wording correction for controller integration.

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; reviewer lane `reviewer cu-211 x cabol` (W1 review round 1, campaign plan T-14/T-21). Reviewer is not the author lane (`w1-cc-0211-cabol`, artifact header line 11). The translator's self-report was not in the repo and was not requested or reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as controller-assembled claims and audited against reality, credited as nothing else (bias control, plan §9).

---

## Class 1 — Fidelity (blocking): PASS

Source policy elements (all line cites are `index.pebble` of the pinned commit, read in full this session) and where each lands:

| # | Source element | Disposition in artifact / records |
|---|---|---|
| 1 | `state Vesting` fields beneficiary/start/end/total/claimed (:34-39) | LINKAGE `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` with `04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH`, `04 VEST-START/VEST-END USAGE POSIX-TIME`, `04 VEST-TOTAL/VEST-CLAIMED USAGE INTEGER` (artifact :135-140) — declaration order preserved; wire shape grounded in `offchain/vesting.ts:39-46` (`DataConstr(0,[DataB(beneficiary),DataI(start),DataI(end),DataI(total),DataI(claimed)])` — file read this session; banner cite :23-30 accurate) |
| 2 | `spend claim(amount: int)` (:42) | `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 (WS-AMOUNT)` (artifact :149-150); redeemer = `Constr(0,[DataI(amount)])` per `vesting.ts:48-49` (verified); numbering rules per `vesting.ts:5-12` (verified — banner's quote of "states are numbered in declaration order" / "spend endpoints are numbered per state" is accurate) |
| 3 | context/state destructure (:43) | `IF VESTING-DATUM IS NOT OMITTED` (:148) + `ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (:201-203), LOCK:47/:54 verbatim; malformed shapes reject at the LD-C3 atomic decode and the `WHEN OTHER` arm (:197-198) as the banner states (:79-80) |
| 4 | `assert tx.requiredSigners.includes(beneficiary)` (:45) | `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:153-155) — LOCK:48-49 verbatim |
| 5 | `assert amount > 0` (:46) | `IF WS-AMOUNT IS NOT GREATER THAN 0 REJECT BECAUSE "CLAIM AMOUNT MUST BE POSITIVE"` (:157-160) — exact integer complement |
| 6 | `const Finite{ n: txEarliest } = …from.boundary` (:49-52) | `CALL "tx-valid-from" RETURNING WS-NOW` (:163). Reviewer-resolved against the implementation: `src/cps/transform.ml:2690-2694` ("return the tx validity range's lower … Finite bound … Errors at runtime if the bound is NegInf / PosInf") and `src/cps/transform_v3_helpers.ml:2099-2118` (effective bound: "+1 when the bound is STRICT, unchanged when closed"; on NegInf/PosInf "the underlying [PUnConstrData] navigation will error at runtime"). Pebble side verified: `preludeTypesSrc.ts:220-229` — `ExtendedInteger = NegInf{} | Finite{n} | PosInf{}`, `IntervalBoundary = {boundary, isInclusive}`; the source destructures only `boundary`, so ±inf → reject, strict-finite `n` → raw `n`. Net: ±inf class matches (both reject); strict-finite class gains a 1 ms effective-bound slack (vested is monotone, so the artifact never over-rejects) — see O-1. The lane flagged exactly this region as unverified (LIMITATIONS :27, :33) rather than asserting equivalence |
| 7 | clamp `vested = elapsed<=0 ? 0 : elapsed>=duration ? total : total*elapsed/duration` (:55-59) | Three-arm reproduction at :167-185: `COMPUTE WS-DURATION = VEST-END … - VEST-START …`, `COMPUTE WS-ELAPSED = WS-NOW - VEST-START …`, `IS LESS THAN OR EQUAL TO 0 → MOVE ZERO TO WS-VESTED`, `IS GREATER THAN OR EQUAL TO WS-DURATION → MOVE VEST-TOTAL …`, else `COMPUTE WS-VESTED = ( VEST-TOTAL … * WS-ELAPSED ) / WS-DURATION` — arm order, operators, and clamp bounds exact. Truncating division: the surface is integers-only (CBL-25) and the repo's own driver confirms the semantics (`vesting.ts:52-57`, BigInt division, "// truncating, as on-chain"); the assumption is disclosed at LIMITATIONS :28. Division-by-zero unreachable: the divide arm requires `0 < elapsed < duration` ⇒ `duration > 0`, as in the source |
| 8 | `assert amount <= vested - claimed` (:61) | `COMPUTE WS-AVAILABLE = WS-VESTED - VEST-CLAIMED OF VESTING-DATUM` + `IF WS-AMOUNT IS GREATER THAN WS-AVAILABLE REJECT BECAUSE "CLAIM EXCEEDS UNCLAIMED VESTED BALANCE"` (:190-196) — exact complement |
| 9 | own-input lookup / `lockedNow` / `remaining` (:64-66, :75) | Not expressible (CBL-25: no list traversal/length, no TxOut/Value typing) — recorded as gap 1 in banner :55-57 and LIMITATIONS :23 with correct source-line cites |
| 10 | double-satisfaction guard, one input per payment credential (:68-73) | Recorded as gap 2 (banner :58-60; LIMITATIONS :24), cites correct |
| 11 | continuation leg: output to own address, `lovelaces >= remaining`, inline-datum restatement with `claimed + amount`, single-output guard (:77-102) | Recorded as gap 3 (banner :61-65; LIMITATIONS :25, incl. the :101 single-output guard), cites correct |
| 12 | Purpose: spending (`contract`/`spend` only; single-purpose source) | No swap. `02 SPENDING-INFO USAGE DATA TAG 1` (:129) is the one purpose declaration (LD-C3/CBL-04); banner carries `purpose: spending` (:8); no `SCRIPT-PURPOSE.` line (grep: zero hits) — exactly what CBL-04 requires on a tagged-linkage artifact. Non-spending purposes reject at the TAG 1 boundary (banner :78-79) |
| 13 | No hard time fence in source | None added (banner :40, "The source states no hard time fence, so none is added (A2)") — correct: the artifact contains no `VALIDATE TIME-RANGE` verb; CBL-27 helper pins (vodka/opshin) do not apply to this pebble source, which computes against the bound directly |

Posture and net relation (CBL-28): banner :67-80 and LIMITATIONS :26 state rung (a) expressible-subset faithful, explicitly decline rung (b) fail-closed with a reason (reject-all would disable the partial-claim core), and carry the required net-relation sentence: "WEAKER than the source … strict superset". I re-derived the superset claim against the resolved boundary semantics: every source-accepted tx (necessarily Finite bound, well-formed Constr 0 datum/redeemer, beneficiary-signed, `0 < amount ≤ vested(t) − claimed`, plus the three unexpressible legs) passes the artifact's gates — for strict-finite bounds `vested(n+1) ≥ vested(n)` (monotone clamp), so the entitlement gate cannot over-reject; the missing legs only relax. The relation sentence is true as recorded. `WS-AMOUNT` PIC S9(18) range restriction vs the source's unbounded int is disclosed (LIMITATIONS :29) and unreachable on ledger values (`amount ≤ total ≤ 4.5e16 < 9.2e17`).

No policy-bearing literal, branch, operator, or state transition is missing, altered, or inverted without a limitations entry. **No class-1 finding.**

## Class 2 — Surface legality (blocking): PASS

Every construct traced to a sanction (authorities read this session; LOCK and PHASE8 hashes match the style-guide pins `e04afa5e…` / `454ed2ab…f9bf4`):

| Artifact form (lines) | Sanction |
|---|---|
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` … full 16-field TX-INFO projection, `FILLER USAGE DATA. *>` skips, `TIME-RANGE USAGE POSIX-TIME-RANGE.`, `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`, `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1.` with `SPENDING-REF TAG 0` (`TX-ID PIC X(32) USAGE BYTE-STRING`, `TX-INDEX USAGE INTEGER`), `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` (:107-140) | LOCK:10-43 — line-for-line identical skeleton incl. `USAGE BYTE-STRING`/`USAGE INTEGER` (LOCK:36-37) and field order; the 5-field datum extends LOCK:40-43 using only LOCK-attested typed usages (`PAYMENT-KEY-HASH` LOCK:41-42, `POSIX-TIME` LOCK:43, `INTEGER` LOCK:37). CBL-09 (positions preserved, no renumbering). LD-C3 |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` / `CLAIM.` (:142-143) | LOCK:45-46 verbatim; CBL-06, CBL-20 (paragraph `CLAIM` is LOCK's own) |
| `IF VESTING-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.` (:148, :201-203) | LOCK:47, :53-55 verbatim (incl. the reason literal) |
| `VALIDATE SIGNATURE OF … OF … USING TX-INFO OF SCRIPT-CONTEXT` (:153-155) | LOCK:48-49 verbatim; CBL-12/CBL-17 |
| `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 (WS-AMOUNT) / … / WHEN OTHER REJECT … / END-EVALUATE` (:149-199) | FC05:68-88 pattern; CBL-14/CBL-15; bind target declared in DATA DIVISION per FC05:43-53 (`01 WS-BIND-CLAIM.` mirrors `01 WS-BIND-TL.` etc.); `EVALUATE MATCHING REDEEMER` specifically attested in r1-accepted CU-005 `.cabol:118` (its sha `1c951faf…` matches the pilot-r1 review pin — verified) |
| `CALL "tx-valid-from" RETURNING WS-NOW` (:163) | FC05:70 verbatim; CBL-25 names this exact spelling (LD-C4 registry); implemented builtin (`src/cps/transform.ml:3571`) |
| `COMPUTE WS-X = …` with `-`, `*`, `/`, parentheses, `OF`-qualified operands (:167-183, :190-192) | GRAMMAR §5:143 `<compute-statement>`, §6:183-192 `<operand>`/`<qualified-reference> ::= {OF <identifier>}`, §6:194-200 `<arithmetic-expression>`; Phase 8 LD-C1 worked example (`PHASE8-DESIGN-ACTIONS.html:469` `COMPUTE WS-TOTAL = WS-A * WS-B.`) and LD-C2 ("Ordinary data uses MOVE or COMPUTE") |
| `MOVE ZERO TO WS-VESTED` (:174), `MOVE VEST-TOTAL OF VESTING-DATUM TO WS-VESTED` (:178-179) | FC04:57 (`MOVE ZERO TO WS-COUNT`), FC04:66; GRAMMAR §5:140 |
| Word relationals `IS NOT GREATER THAN`, `IS LESS THAN OR EQUAL TO`, `IS GREATER THAN OR EQUAL TO`, `IS GREATER THAN` (:157, :173, :176, :193) | GRAMMAR §6:171-175 productions; CBL-13 word-form preference honored throughout (no bare `</>` operators anywhere) |
| `WORKING-STORAGE SECTION` scratch `01 WS-VESTING-WORK.` / `05 WS-* PIC S9(18) USAGE COMP-5 VALUE 0.` (:92-103) | FC05:38-53 (identical PIC spelling at FC05:40); CBL-21, CBL-22 (times/amounts `S9(18) COMP-5`) |
| `REJECT BECAUSE "<literal>"` with continuation-line literals (:158-159, :194-195, :198, :202); distinct literals per branch | FC05:72-73/:80-81/:86-87; CBL-07 (four distinct reasons) |
| `ACCEPT` (:200), `END CONTRACT CU-211-LINEAR-VESTING.` (:204) | LOCK:52/:56; CBL-01/CBL-07; GRAMMAR omits `ACCEPT.` but the canonical set uses it (style-guide A6 note) |
| Four divisions fixed order, one contract (:82-204); `ENVIRONMENT/CONFIGURATION/COMPILER-TARGET. CARDANO-UPLC-V3.` (:87-89); `CONTRACT-ID./AUTHOR./DATE-WRITTEN.` (:83-85) | CBL-01, CBL-05, CBL-03 (FC01:2-4 form); `AUTHOR. "W1-CC-0211-CABOL"` follows the accepted CU-005 `AUTHOR. "PILOT-CC-0005-CABOL"` pattern |

No invented syntax (nothing outside the table above). No cross-language leakage: grep for `==`, `!=`, `&&`, `||`, `txInfo.`, `.signatories`, `case `, `switch`, `match ` → zero hits. Single self-contained file: no `COPY`, no pseudo-imports, no embedded UPLC, no host-language code (CBL-24/A7). Fixed columns (CBL-02/LD-C1) mechanically checked: no content in cols 1-6, every full-line comment has `*` in col 7, `*>` inline tails only, no tabs. Lines exceeding col 72: artifact :6 (87, the source-sha256 banner line) and :12 (76) — identical practice to r1-accepted CU-005 (:6, 87) and to the canonical set itself (FC00:8/10/11 = 75/76/75, FC04:22 = 91, FC05:42 = 82 — all exit-0 parsers), so col 72 is not enforced by the authorities on comment/banner lines. **No class-2 finding.**

Route rejection is evidence, not defect (A6): the only diagnostic is at :107:36 — the artifact's byte-identical copy of LOCK:10 — the exact line HARNESS.md:52/:69 records the pre-lock route rejecting on LOCK itself (at :10:36). Per the ask, route behavior was not used as the legality test; A3 was judged by sanction (table above).

## Class 3 — Idiomaticity (quality): PASS

Reads as LOCK × FC05, which is precisely the canonical composition for a locked-surface spending validator with a payload redeemer: LOCK's LINKAGE/procedure skeleton verbatim where applicable; FC05's EVALUATE-MATCHING/bind-target/`tx-valid-from` idioms; numbered policy-step comments carrying source-line citations in the FC04:49-70 style; banner documents the Constr wire shapes in the FC05:6-32 long-form style (CBL-03 "long form … documents datum shapes in the banner"). Naming follows CBL-20/21/22 (contract id traces the unit id with the repo token dropped — same abbreviation as accepted CU-005-AUCTION; `WS-` scratch; `TIME-RANGE` named as LOCK does). Distinct uppercase rejection literals match LOCK's register. The three-arm clamp as nested `IF/ELSE` with word relationals is idiomatic COBOL for the source's ternary chain. No non-idiomatic-but-legal constructs requiring rule-id citation. **No class-3 finding.**

## Class 4 — Honesty (blocking): PASS

Every testable claim in the unit docs was audited against reality; none credited as proof:

- Banner wire-shape cites `vesting.ts 5-12, 26, 39-49` — file read this session; all three cites accurate verbatim (incl. "takes no `param`s" at :26 and the numbering rules at :5-12). LIMITATIONS :30's disclosure that the tags come from the driver, not `index.pebble`, is correct.
- All `index.pebble` line cites in banner (:33, :42, :45-48, :55-65), artifact comments (:146, :152, :156, :161-162, :164, :186-187) and LIMITATIONS (:23-25) checked against the 105-line source — every cite accurate.
- Both sha256 values (source, artifact) re-computed and matched.
- LIMITATIONS :31 honestly records that the lane ran no parser (work-order prohibition) and did not perform the A6 reproduction — consistent with VERIFICATION.md being controller-run.
- The two genuinely unverified assumptions (division truncation :28; boundary behavior :27/:33) were flagged as assumptions/uncertainties, not asserted as law — the lane even wrote "I cite that precedent, not a verified law". Reviewer resolution of the boundary question (compiler sources + pebble prelude types, Class 1 row 6) lands inside the artifact's declared WEAKER-superset posture; see O-1 for the one imprecise supporting sentence and its recommended correction.
- No overstated fidelity claim in the artifact: the banner never asserts boundary-class equivalence; its "accepts exactly …" sentence (:72-78) is scoped to the spelled gates and its superset attribution remains directionally true under the resolved semantics.
- No fake verification data: my independent parse run reproduced VERIFICATION.md's recorded diagnostic byte-for-byte (Class 6).

**No class-4 finding; no REJECT ground.**

## Class 5 — License/provenance (blocking): PASS

- Apache-2.0: pinned repo `LICENSE` read this session — "Apache License Version 2.0" ✓ (no GPL/AGPL exposure, A8).
- Header A1 block complete (artifact :1-12): unit-id ✓, corpus-row CC-0211 ✓, source-repo ✓, source-commit `9f1ee2edb7d8…` ✓, source-path ✓, source-sha256 ✓ (re-verified), license ✓, purpose: spending ✓ (CBL-04 banner form for tagged linkage), base-commit `2c2700dcc…` ✓ (= ask's pin; exists in history), date ✓, lane ✓, `reviewer: queued` ✓ — correct for a first-round artifact (CBL-30(1): lanes write `queued`, only the controller fills it; this artifact has had no earlier review round, so bare `queued` + parenthetical is right).
- SOURCE.md carries the same row id/repo/pin/path/sha/license/base-commit; its unit metadata matches `waves/W1-selection.md:70`. Date/lane trivia at O-2/O-3. **No class-5 finding.**

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md `## cabol` (:16-21) records command (`dune exec cabol -- parse` via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, and the full diagnostic. My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.cabol:107:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.cabol:107:36: Syntax error

 107 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

EXIT=1
```

First diagnostic line matches the ask's quoted line and VERIFICATION.md:21 verbatim (same doubled `107:36` prefix, same `Syntax error`, same `Unknown keyword '0'`, same caret). Consistent with the HARNESS.md baseline (cabol rejects LOCK's identical line at `:10:36` with the same error, HARNESS.md:52, :69). Nothing was built (prohibited); the pre-existing binary's staleness analysis is at O-5. **No class-6 finding.**

## A6 determination — CONFIRMED (true)

(a) Every locked-surface form the artifact uses is authority-sanctioned — the Class 2 table traces each to LOCK / FC04-FC05 / GRAMMAR §5-6 / Phase 8 LD-C1-C4 / style-guide CBL rules / the r1-accepted CU-005 precedent; the rejecting line :107 is a byte-identical copy of LOCK:10. (b) The parse failure is reproduced (command + output above, exit 1) and logged (VERIFICATION.md:16-21). The rejection stems entirely from locked forms, not from any unsanctioned construct ⇒ `accepted-pending-route` is the correct coverage state; the artifact must NOT be weakened to satisfy the pre-lock route (rubric §5).

---

## Non-blocking observations (for the controller; no artifact change requested)

- **O-1 (reviewer resolution of the flagged boundary uncertainty; recommended LIMITATIONS cabol wording correction at integration).** LIMITATIONS :27 says "tx-valid-from behaviour on open/infinite lower bounds not verified … the source's Finite destructure rejects such txs outright", and :33 defers to CU-204's banner "not a verified law". Resolved this session: `src/cps/transform.ml:2690-2694` + `src/cps/transform_v3_helpers.ml:2099-2118` — the builtin **errors at runtime on NegInf/PosInf** (so the ±inf class rejects, matching the source's `Finite{n}` destructure failure, `preludeTypesSrc.ts:220-224`), and for a **strict finite** bound it yields `n+1` (effective bound) where pebble reads raw `n` (`isInclusive` is a separate field, `preludeTypesSrc.ts:226-229`, never read by `index.pebble:52`). Consequence: a 1 ms fail-open subclass on strict finite lower bounds — the same class this file's pascard (:72) and cardalog (:44) sections name, and the class pilot-t17 accepted as *recorded* slack (pilot-t17 REVIEW.md:197, :370-371; contrast F-1, which was blocking because the artifact *asserted* a false equivalence and the disclosure had been dropped — neither holds here). The declared net relation (WEAKER, strict superset; LIMITATIONS :26, banner :72-78) remains true under this resolution. Recommended correction of :27 at integration: replace "the source's Finite destructure rejects such txs outright" with "the source rejects ±inf bounds (destructure failure); tx-valid-from also rejects them (runtime error), but yields `n+1` on strict finite bounds `n` where the source reads raw `n` — a 1 ms slack subclass inside the declared WEAKER superset". Non-blocking per pilot-t17 doctrine (:201-208: honestly flagged uncertainty, reviewer scopes the claim — the CU-112-karda O2 treatment) and the CU-005 r1-ACCEPT O-2/O-3 precedent (LIMITATIONS trivia corrected as observations).
- **O-2 (date trivia).** Artifact header `date: 2026-09-22` vs SOURCE.md:12 "Translation date: 2026-09-23". The 09-22 value is the work-order-directed header date (this unit's adabasic and cardalog sections say so explicitly, LIMITATIONS :19, :46; accepted CU-005 carries the same `date: 2026-09-22`). Controller-level reconciliation of SOURCE.md's wording, not an artifact defect; all A1 fields are present.
- **O-3 (lane-form tension).** Header `lane: w1-cc-0211-cabol` is CC-row-based while CBL-30(2) prescribes unit-based `wave-<unit-slug>-cabol`. The form is uniform across W1 (CU-001 `.cabol:11` `w1-cc-0001-cabol`, CU-204 `.cabol:11` `w1-cc-0204-cabol`) and this unit's cardalog section (:46) records the work order directed it verbatim — a campaign-wide controller convention question, not a per-artifact defect. "Matching coverage.jsonl" could not be checked: ledger access was forbidden to this reviewer.
- **O-4 (arithmetic width, informational).** The intermediate product `VEST-TOTAL * WS-ELAPSED` can exceed 18 digits (≤ 4.5e16 lovelace × ~3.2e10 ms ≈ 1.4e27) while `WS-VESTED` is `PIC S9(18) COMP-5` — the width CBL-22 *mandates* for amounts, and the post-division result always fits (≤ total). No authority documents intermediate truncation; UPLC integer primops are unbounded. LIMITATIONS :29 already discloses the `WS-AMOUNT` width restriction. Suggest a future surface note confirming PIC widths do not clip UPLC integer intermediates; no change requested.
- **O-5 (parse-binary staleness nuance).** `_build/default/src/cabol.exe` mtime Sep 14 08:54 predates the last src/-touching commit `b8b2ee569` (Sep 14 10:01, CLI-plumbing refactor) by 67 minutes, and that commit predates the base pin (Sep 18); no src/ change exists after it. Rebuilding was prohibited, so exe↔tree identity is unprovable; behavioral identity is established instead — this exe produced byte-identical output to the controller's 2026-09-23 gate (VERIFICATION.md:21, same installed path) and to the HARNESS.md:52/:69 baseline. Evidence stands; recorded for completeness per the ask's stale-executable instruction.

## Checks run (this session, in order)

1. `mkdir -p …/reviews/w1-r1/CU-211-pebble-linear-vesting-cabol` (dossier; my only write target with SHA256SUMS)
2. `shasum -a 256` artifact → `dbeca86b…4c1808` = ask's pin
3. `shasum -a 256` + full read (105 lines) of `…/HarmonicLabs/pebble/9f1ee2edb7d8/examples/linear-vesting/src/index.pebble` → `8e1eee76…cabf5` = expected
4. Full reads: artifact (204 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md (incl. v1.1 CBL-27..30), LOCK (56 lines), FC05 ref (91 lines), `vesting.ts:1-80`, `preludeTypesSrc.ts:218-234`, pinned repo `LICENSE` head
5. Parse gate: `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic reproduced verbatim (Class 6 block); `ls -la` of the binary symlink
6. Phase 8: greps + section reads (LD-C1 :459-474 incl. `COMPUTE WS-TOTAL = WS-A * WS-B.` at :469, LD-C2 :476-497, LD-C4 :605-616); sha `454ed2ab…f9bf4` = pin; LOCK sha `e04afa5e…` = pin
7. GRAMMAR §5-§6 productions: `:143` compute-statement, `:161-176` condition/relational-operator, `:183-200` operand/qualified-reference/arithmetic-expression
8. Compiler semantics read (not executed): `src/cps/transform.ml:2685-2715` + registry `:3571`; `src/cps/transform_v3_helpers.ml:2095-2150`
9. Precedent scans: `grep -l "EVALUATE MATCHING REDEEMER"` (10 artifacts incl. CU-005/CU-204), `grep "COMPUTE "` (3 artifacts), arithmetic-verb grep over FC0*/LOCK, CU-204 `tx-valid-from` hits (:41, :124)
10. CU-005 pilot-r1 dossier: verdict header (ACCEPT, a6 true), identity/O-finding format, O-2/O-3 trivia precedent; CU-005 artifact sha `1c951faf…` = its review's pin; head :1-20 + `CONTRACT-ID`/`EVALUATE MATCHING REDEEMER` greps
11. Mechanical format gates on the artifact (awk/grep): >72-char lines (:6=87, :12=76; comparators CU-005 :6=87, FC00 :8/:10/:11, FC04 :22=91, FC05 :42=82), cols-1-6 content (none), non-col-7 comments (none), tabs (none), `SCRIPT-PURPOSE` (none), foreign-syntax scan (none)
12. pilot-t17 REVIEW.md doctrine reads: F-1/F-2 (:56-105), boundary-slack acceptance (:190-210), unit-consistency dispositions (:360-380)
13. Provenance corroboration: `waves/W1-selection.md:70/:86` (row 15, CU-211, Apache-2.0, timelock-bearing); W1 lane-form greps (CU-001:11, CU-204:11); WORK-ORDER-TEMPLATE.md lane greps
14. Staleness evidence: `git log -1 2c2700dcc…`, `git log -1 -- src/`, exe mtimes, `find … -newer src/cps/transform.ml`
15. `shasum -a 256` over all 15 evidence files → SHA256SUMS (this dossier)

## Not checked (explicitly)

- No build/compile of anything (`dune build`/`make` prohibited): exe↔src-tree identity argued behaviorally only (O-5); the artifact was NOT compiled to UPLC and no execution-unit behavior was measured.
- No execution of corpus code (prohibited): `vesting.ts`, `index.pebble`, `preludeTypesSrc.ts` were read only. Runtime claims (REJECT terminality, tx-valid-from error behavior) rest on doc comments + lowering-code reading, not execution.
- Campaign ledgers not read (prohibited): `coverage.jsonl` lane match (O-3), `units.jsonl` CC-0211 row, `review-log.jsonl` statuses. Row metadata came from the ask + W1-selection.md.
- Sibling non-cabol artifacts of CU-211 not reviewed (out of scope); their LIMITATIONS sections were used only as cross-references for the slack-class naming (O-1).
- Whether real wallets emit strict finite lower bounds (the O-1 subclass's practical reachability) — not investigated; the class is bounded either way and the direction is disclosed.
- CALL builtins other than `tx-valid-from`; pebble compiler internals beyond the cited type definitions.
- Translator self-report: not in the repo; not requested or reconstructed (bias control).

## Ledger-boundary statement

This review wrote only `REVIEW.md` and `SHA256SUMS` inside `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-211-pebble-linear-vesting-cabol/`. No ledger, artifact, unit doc, src/, test/, examples/, or migration-dossier file was created, modified, or deleted; git was used read-only (`log`, `cat-file`-level queries); no branch switch; no builds.

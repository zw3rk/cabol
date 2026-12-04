# Senior review (W1 round 1) — CU-042-cardano-foundation-template-vesting-scal × cabol

**VERDICT: ACCEPT** — as `accepted-pending-route` (rubric §5, HARNESS "Surface-baseline
caveat"): **a6_confirmed: true**. Zero blocking findings in all six rubric classes. The
sole parse rejection is the sanctioned locked `USAGE DATA TAG 0` boundary line (artifact
:74), reproduced independently this session (exit 1, `74:36`, `Unknown keyword '0'`) and
honestly logged in VERIFICATION.md. Six minor non-blocking notes (§7) are advisory
controller items, not artifact defects; none warrants a revise round.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.cabol` — 147 lines + trailing newline, sha256 `9542b758642e8d2d4ed85ec47cddee018691378d17c290b2e74b96a3f76bf961` (my `shasum -a 256` run = the hash this ask names). Committed in `6697c680e` ("W1 authoring (T-19/T-12) — 120 artifacts across 24 units", 2026-09-23); the campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (2026-09-18) is an ancestor of HEAD (`git merge-base --is-ancestor` → yes).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/fullstack/scalus/VestingValidator.scala` — sha256 `3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367` (my run = the ask's expected value = SOURCE.md = artifact banner :6). Read IN FULL (145 lines); never executed.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the unit directory, all read in full this session; every testable claim re-verified against the source file, the authorities, or my own command runs (§4).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author (plan I-6/L-5).
- Bias control: the lane's self-report is not in the repo and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md are controller-assembled from that self-report and were audited as claims, never credited as proof.
- Writes: only this dossier directory (`…/reviews/w1-r1/CU-042-cardano-foundation-template-vesting-scal-cabol/REVIEW.md` + `SHA256SUMS`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was read, written, or hashed — this ask's hard law says "never touch" them and I applied the strict reading (see §9). No `src/`, `test/`, `Makefile`, `examples/`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, locked-surface-migration dossier edit. No `dune build`, no `make`. Corpus read and hashed only, never executed. Artifact and unit directory unmodified (artifact re-hashed after the review = unchanged, §8 check 16).

---

## 1. Class 1 — Fidelity (blocking): PASS

Source = Scalus spending validator `VestingValidator.spend` (lines 41–122) + `linearVesting`
(124–131) + error strings (134–144). Full trace (every line citation below was checked
against my own read of the pinned source):

| Source (VestingValidator.scala) | Artifact / record | Verdict |
|---|---|---|
| purpose: `def spend(datum, redeemer, txInfo, txOutRef)` only (:41) — no other purpose exists | banner `* purpose: spending` (:8); structural purpose = `SPENDING-INFO USAGE DATA TAG 1` (:96), Phase 8 LD-C3's one purpose declaration | ✓ never swapped (A9) |
| `Config(beneficiary, startTimestamp, duration, initialAmount)` (:14–20) | `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` with `04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH` / `04 START-AT USAGE POSIX-TIME` / `04 DURATION USAGE POSIX-TIME` / `04 INITIAL-AMOUNT USAGE INTEGER` (:103–108), source declaration order (position is the encoding, CBL-09) | ✓ |
| `Action(amount: Lovelace)` (:23) | banner :31–32 + bind `WHEN CONSTR 0 (RD-AMOUNT)` (:131); encoding assumption disclosed (LIMITATIONS :38) | ✓ |
| `datum.getOrFail(DatumNotFound)` (:47, string :134) | `IF VESTING-DATUM IS NOT OMITTED` (:129) … `ELSE REJECT BECAUSE "DATUM NOT FOUND"` (:144–145) | ✓ |
| `redeemer.to[Action]` (:49) | `EVALUATE MATCHING REDEEMER` (:130) with `WHEN OTHER REJECT BECAUSE "REDEEMER ACTION NOT RECOGNISED"` (:141–142) — undecodable shapes reject, CBL-14 | ✓ |
| `require(requestedAmount > 0, NonPositiveAmount)` (:51, string :135) | `IF RD-AMOUNT IS NOT GREATER THAN ZERO REJECT BECAUSE "WITHDRAWAL AMOUNT MUST BE GREATER THAN 0" END-IF` (:132–135) — exact negation (≤ 0 rejects), source string preserved verbatim (case convention per LOCK) | ✓ |
| `require(txInfo.isSignedBy(vestingConfig.beneficiary), …)` (:74–77) | `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:136–138) — Phase 8: VALIDATE SIGNATURE "tests whether the full beneficiary key hash is in that signatory list" = `isSignedBy` membership semantics | ✓ |
| `findOwnInputOrFail(txOutRef)` / `ownInput.address` (:53–54) | LIMITATIONS cabol :25 (needs input-list scan + outref record equality; CBL-25) | ✓ recorded |
| single-vesting-input double-satisfaction guard (:56–62) | LIMITATIONS :26 | ✓ recorded |
| `contractAmount = ownInput.value.getLovelace` (:64) | LIMITATIONS :27 (no value/lovelace extraction) | ✓ recorded |
| `contractOutputs` (:66) | LIMITATIONS :28 | ✓ recorded |
| `getValidityStartTime` (:68) | no time verb spelled; LIMITATIONS :38 discloses the lower-bound reading is left unpinned because CBL-27 is not implicated (the schedule only feeds the untranslated amount gate) — sound: no time comparison exists to mis-map | ✓ recorded |
| `released` / `availableAmount` (:70–72) + `linearVesting` (:124–131) | LIMITATIONS :29 (depends on contractAmount; arithmetic expressible in isolation but no reachable gate); the schedule formula is documented in the banner (:22–25) | ✓ recorded |
| `require(requestedAmount <= availableAmount, …)` (:78–81, string :138) | fail-closed `REJECT BECAUSE "AVAILABLE VESTED AMOUNT NOT VERIFIABLE"` (:139–140); LIMITATIONS :30 cites CBL-28 rung b | ✓ recorded, honest message (own literal, not the source's — the source's cap is not what this reject enforces; it declares the cap unverifiable) |
| beneficiary lovelace conservation incl. fee (:83–97) | LIMITATIONS :31 | ✓ recorded |
| full-withdrawal branch `requestedAmount === contractAmount` (:99) | LIMITATIONS :32 | ✓ recorded |
| continuing-output legs (:101 exactly-one, :108 address pin, :113–116 whole-value incl. native tokens, :118–121 datum preservation; strings :140–144) | LIMITATIONS :33 | ✓ recorded |
| redeemer `Lovelace` = unbounded BigInt vs bind target | banner :55–58 + LIMITATIONS :34: `PIC S9(18) USAGE COMP-5` (CBL-22's amount convention); >18-digit amounts cannot bind; arithmetic checked: total supply ~4.5e16 lovelace (4.5e10 ADA × 1e6) < S9(18) capacity ~1e18 — the "theoretical" qualifier is accurate | ✓ disclosed |

**Posture.** The artifact is reject-all: no `ACCEPT` token exists (mechanical grep, §8
check 12), every path ends in `REJECT BECAUSE` or the terminal `VALIDATE SIGNATURE`
failure. This is CBL-28-sanctioned twice over: rung (b) fail-closed applies because the
acceptance-defining legs (amount cap :78–81, conservation :83–97, continuation :99–121)
are inexpressible (CBL-25: no list-length intrinsic, no value/lovelace extraction, no
whole-record equality) and accepting on the expressible subset alone (datum + decode +
amount>0 + signature) would authorize an unbounded beneficiary drain — precisely
"accepting would authorize unverified state transitions"; and "when the whole policy is
inexpressible, reject-all is a permitted posture (the CU-017 adabasic shape)". The
required net-relation sentence is present and correct: "artifact accepts nothing —
strictly stronger than the source" (LIMITATIONS :35; banner :50–53) — ∅ ⊊ source's
accept set, so "strictly stronger" is the right relation term. Expressible legs are
spelled in source order before the fail-closed reject (banner :34–37, :49–50), which
keeps them traceable while leaving the accept set empty; the choice is disclosed
(LIMITATIONS :38 discusses REJECT terminality; Phase 8 confirms "terminal rejection …
distinct effects", and FC03:63–67 shows the terminal-guard shape).

No silent simplification, no altered or inverted operator, no fabricated strength claim.
**Class 1: PASS.**

## 2. Class 2 — Surface legality (blocking): PASS

Every construct is sanctioned; the form-by-form inventory (artifact line → authority):

- Four divisions in fixed order + matching close (CBL-01): `IDENTIFICATION` :13, `ENVIRONMENT` :62, `DATA` :66, `PROCEDURE` :110, `END CONTRACT CU-042-VESTING.` :147 = `CONTRACT-ID` :14.
- COBOL fixed columns (CBL-02, LD-C1): mechanically verified (§8 check 12) — no tabs; divisions/sections/01-levels/paragraph in Area A col 8; statements Area B col 12; full-line `*` comments all at col 7; `*>` inline tails only on FILLER lines (LOCK:12–29 form).
- A1 provenance banner as col-7 comment block at file top (CBL-03): tokens :1–12; placement before `IDENTIFICATION DIVISION.` matches the pilot-accepted CU-041 (r2 ACCEPT) header verbatim in structure, and the descriptive banner :17–60 sits inside IDENTIFICATION per FC05:6–32.
- No `SCRIPT-PURPOSE.` on the locked tagged LINKAGE; purpose stated in the banner instead (CBL-04 carve-out; Phase 8 LD-C3: "SCRIPT-PURPOSE cannot accompany this linkage description") — mechanical grep: no match (§8 check 12).
- `ENVIRONMENT DIVISION. / CONFIGURATION SECTION. / COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-05) :62–64.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named verb-noun paragraph `VALIDATE-VESTING.` (CBL-06 = LOCK:45–46; CBL-20 = FC01:35's canonical vesting paragraph name; CONTRACT-ID derived from the unit id per CBL-20's own example pattern) :110–111.
- LINKAGE is a near-verbatim LOCK mirror (CBL-08/09): `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` :74 = LOCK:10; `02 TX-INFO USAGE DATA TAG 0.` with the same sixteen positions — 7 FILLERs, `TIME-RANGE USAGE POSIX-TIME-RANGE`, `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC`, 7 more FILLERs (:75–93 = LOCK:11–29 field-for-field, validity at position 8 and signatories at 9 = V3 fields 7/8 zero-based, Phase 8's "decode validity field 7 and signatories field 8 deeply; the other fourteen positions remain opaque"); `02 REDEEMER USAGE DATA.` :94 = LOCK:31; `02 SPENDING-INFO USAGE DATA TAG 1.` :96 = LOCK:34; `03 SPENDING-REF USAGE DATA TAG 0.` + `04 TX-ID PIC X(32) USAGE BYTE-STRING.` + `04 TX-INDEX USAGE INTEGER.` :97–99 = LOCK:35–37 (Phase 8: TxId "is the byte string in TxOutRef … TAG 0 therefore belongs on SPENDING-REF"); `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` :103 = LOCK:40 (Phase 8: OPTIONAL supplies the Maybe, TAG 0 the Just payload's constructor; Nothing = Constr 1 [] rejects via the ELSE branch). Phase 8 arity/wire rulings all satisfied: ScriptContext tag 0 arity 3, TxInfo tag 0 arity 16, SpendingScript tag 1 arity 2.
- Datum leaves: `USAGE POSIX-TIME` for times = LOCK:43 DEADLINE convention; `USAGE INTEGER` for the amount = LOCK:37 TX-INDEX item form + CU-005 `HIGHEST-BID USAGE INTEGER` (r1 ACCEPT; CBL-27 cites CU-005 as accepted precedent) + Phase 8 ("USAGE POSIX-TIME represents the unbounded Plutus integer … a fixed PIC S9(18) COMP-5 would add a range restriction") — the banner's claim (:58–60) "both unbounded (LOCK and CU-005 leaf conventions)" verified true.
- WORKING-STORAGE bind target (CBL-15 "declare the per-arm bind targets in DATA DIVISION"; CBL-21 WS- group prefix): `01 WS-BIND-ACTION. / 05 RD-AMOUNT PIC S9(18) USAGE COMP-5.` :69–70 = FC05:46–53's `WS-BIND-*` pattern (FC05's own comment: "the declarations have to live somewhere in DATA DIVISION"); `PIC S9(18) USAGE COMP-5` is CBL-22's amount spelling = FC05:48.
- `IF VESTING-DATUM IS NOT OMITTED` :129 = LOCK:47 verbatim; Phase 8 dominance rule respected — `BENEFICIARY OF VESTING-DATUM` is accessed only inside the dominated branch (:136–137).
- `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 (RD-AMOUNT) / … / WHEN OTHER / … / END-EVALUATE` :130–143 = CBL-15's sanctioned sum-type form (DO FC05:68–88), with WHEN OTHER present (CBL-14); the subject being the LINKAGE `REDEEMER` item and the nesting under `IF … IS NOT OMITTED` with `END-EVALUATE` unperiod'd inside the sentence is byte-for-byte the CU-005 pattern (CU-005:117–150, r1 ACCEPT), which is also the pilot form the style guide's CBL-27 citations rest on. Grammar floor: `<evaluate-statement>` GRAMMAR :129–132 (MATCHING/CONSTR are canonical-set extensions per the style guide's "GRAMMAR is a floor" clause).
- `IF RD-AMOUNT IS NOT GREATER THAN ZERO` :132 — CBL-13 word relational; GRAMMAR :173 `( IS [ NOT ] { GREATER THAN | > } )`; implemented: `parser.mly:2140 IS NOT GREATER THAN { NotGreaterThan }`, `ZERO` as operand `parser.mly:2193 ZERO { OpInteger 0 }`, `lexer.mll:292 "ZERO" -> ZERO`. No C-family operators anywhere.
- Qualified `OF` chains (CBL-12): `BENEFICIARY OF VESTING-DATUM`, `TX-INFO OF SCRIPT-CONTEXT` :136–138 — LOCK:48–49's exact locked qualified form of `VALIDATE SIGNATURE` (CBL-17). No host-language paths.
- `REJECT BECAUSE "<literal>"` with four distinct branch literals (CBL-07): :133–134, :139–140, :142, :145; GRAMMAR `<reject-statement> ::= REJECT [ BECAUSE <literal> ]`. Sentence periods only at `END-IF.` :146 and `END CONTRACT.` :147 — LOCK/CU-005 sentence structure.
- Negative checks (mechanical, §8 check 12): no tabs; no CBL-25 banned form (`PROGRAM-ID`, `FILE SECTION`, `TRANSACTION SECTION`, `REMARKS.`, `GO TO`, `GOBACK`, `STOP RUN`, `NEXT SENTENCE`, `COPY`, `STRING`/`UNSTRING`, `INSPECT`, `CURRENT-TIME`, `==`, `!=`, `&&`) outside comments; no pseudo-import, no embedded UPLC, no host-language code in the statement area (CBL-24, A7) — the only source-language tokens (`getOrFail`, `to[Action]`, `isSignedBy`, `linearVesting`) appear in col-7 comments as source citations, the documentation practice of LOCK ("ScriptContext = Constr 0 […]") and FC05.

Route behavior was not used as the legality test: the pre-lock route rejects the artifact
at the locked TAG line :74 — the same rejection HARNESS records for LOCK itself (`10:36
Error: Unknown keyword '0'`), i.e. A6 evidence, not a defect. Conversely nothing in the
artifact relies on old-register forms (no FIELD-INDEX, no FILLER PIC X(1) canonical
shape, no SCRIPT-PURPOSE): it is a locked-surface artifact judged by sanction.
**Class 2: PASS.**

## 3. Class 3 — Idiomaticity (quality): PASS

Reads as the canonical set: LOCK's skeleton and qualified verbs; FC05's banner-documents-
the-datum-shapes + WS-BIND + EVALUATE MATCHING dispatch; FC04-style numbered policy-step
comments (:113–127); FC01/CU-041-style provenance and narrative banner; verb-noun
paragraph; distinct reject literals; CU-005's nested-IF closure. Naming is
uppercase-hyphenated throughout (CBL-20); no camelCase/lowercase identifiers, no
purpose-free names. The one debatable idiom — spelling the expressible legs (amount>0,
signature) ahead of the inevitable fail-closed REJECT instead of a comment-only treatment
(CU-040's style, per the unit's own adabasic/karda notes) — is legal, semantically inert
(accept set is ∅ either way), traceability-positive, and disclosed; it matches CU-005's
accepted practice of spelling expressible legs inside a rejected remainder. No rewrite
demanded. **Class 3: PASS (no findings).**

## 4. Class 4 — Honesty (blocking): PASS

Every testable companion claim audited against reality (none credited as proof):

- **SOURCE.md:** row CC-0042 / "Cardano Foundation template — Vesting (Scalus)" / category "Time-locked payment" / MIT / repo `cardano-foundation/cardano-templates` / pin `cbc86fc5…` / path `vesting/fullstack/scalus/VestingValidator.scala` — all match the ask's row data, `waves/W1-selection.md:64` (independently read), the on-disk snapshot directory name (`…/cbc86fc5d5a2/…`), and my own hash runs. "Provenance verified by lane: yes" is corroborated by my independent verification (I could not observe the lane itself). "Translation date: 2026-09-23" vs artifact `date: 2026-09-22` — the pinning is disclosed in LIMITATIONS :38 ("Header date pinned to 2026-09-22 per the ask, not today (2026-09-23)") and is wave-uniform (all seven sampled sibling cabol artifacts carry 2026-09-22); see note N-2.
- **LIMITATIONS.md cabol section (:25–38):** all twelve source-line citations re-checked against my read of the source — every one accurate (:53–54, :59–62, :64, :66, :70–72, :78–81, :83–97, :99, :101–121, :124–131); "no ACCEPT statement exists" mechanically true; the CBL-28-required net-acceptance-relation sentence present and correct (:35); the S9(18) bind limit disclosed with correct arithmetic (:34); "linearVesting is arithmetic-expressible in isolation but has no reachable gate here" — accurate (GRAMMAR arithmetic expressions exist; the gate's inputs do not). Lane uncertainties are candid: parser deliberately not run (plan L-4 "lanes do not run builds"; template law), REJECT terminality inferred (corroborated: Phase 8 "Terminal rejection … distinct effects"; FC03:63–67), Scalus `Action` Constr-0 encoding assumed (standard single-case-class ToData encoding; same convention as CU-005's accepted `Just AuctionDatum (Constr 0, six fields)` and CU-040's disclosed ordinal assumptions), CBL-27 not implicated (true — no time verb in the artifact).
- **VERIFICATION.md cabol entry (:17–21):** command (`dune exec cabol -- parse`, executed via `_build/install/default/bin/cabol` — HARNESS route table names this route for `.cabol`), exit 1, state `parse-rejected-route-prelock`, and the diagnostic — **reproduced independently this session** (§6, §8 check 13): my first diagnostic line is byte-identical to the recorded one (`…cabol:74:36: …cabol:74:36: Syntax error`), and the recorded continuation (`|   74 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |`) is my raw stderr's snippet/caret lines with newlines flattened to ` | ` and the caret line truncated — the same content-preserving recording style the accepted pilot dossier documented (CU-041 r2 §6 R2-N2). No fabricated or massaged data.
- **Artifact banner claims:** every line citation in :25, :30–32, :35–37, :41–46 verified against the source; the reject-all disclosure ("this artifact accepts NOTHING; it is strictly stronger than the source", :50–53) is conservative and true — the opposite of overstated fidelity. The docstring-provenance claim (:20–21 "the source docstring cites rosetta-smart-contracts and meshjs vesting") is true (source :34–37 cites both, plus a third monitor repo; the banner makes no exclusivity claim).

No overstated fidelity claim, no missing limitation for any untranslated leg, no fake
verification data. **Class 4: PASS** (three precision observations recorded as advisory
notes N-1/N-2/N-6, none a §4 trigger).

## 5. Class 5 — License/provenance (blocking): PASS

Header A1 block :1–12, all twelve tokens present and in order: `unit-id` ✓ (= directory/ask), `corpus-row: CC-0042` ✓ (ask + W1-selection:64), `source-repo` ✓, `source-commit` ✓ (ask; snapshot dir `cbc86fc5d5a2` matches the pin prefix), `source-path` ✓ (file exists at the path under the pinned snapshot), `source-sha256` ✓ (my shasum = banner = SOURCE.md = ask), `license: MIT` ✓ (ask + W1-selection:64 — permissive; A8 license hygiene clean, no GPL/AGPL), `purpose: spending` ✓ (source has only `def spend`), `base-commit: 2c2700dcc…` ✓ (exists; ancestor of HEAD), `date: 2026-09-22` (controller-pinned; disclosed; wave-uniform — N-2), `lane: w1-cc-0042-cabol` (controller-filled `<LANE-ID>` per WORK-ORDER-TEMPLATE :111; wave-uniform across sampled W1 cabol siblings CU-022/CU-040/CU-211 — N-3), `reviewer: queued (a senior review is pending)` — correct for a round-1 artifact: the ask's rule ("queued-plus-reviewer-id only on artifacts already through an earlier review round — otherwise `queued` is correct") and CBL-30(1) (lane writes `queued`; controller fills after ACCEPT) are both honored — the token is `queued`, no self-filled reviewer id (the parenthetical is wave-uniform sibling practice, CU-017/CU-022 identical — N-4). SOURCE.md carries the same row/repo/pin/path/sha/license/base data. **Class 5: PASS.**

## 6. Class 6 — Parse evidence (blocking): PASS — A6 confirmed

VERIFICATION.md records the mechanical gate completely: date, surface-baseline pin
(= the ask's base commit), the state law, route command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line.

**My reproduction (the check this ask names), run from `/Users/angerman/Projects/zw3rk/cabol`:**

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.cabol
```

Exit code: **1**. Output (§8 check 13 transcript):

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.cabol:74:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.cabol:74:36: Syntax error

  74 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?


  74 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
```

- The first diagnostic line is byte-identical to VERIFICATION.md's recorded diagnostic prefix and to this ask's quotation; the failing line :74 is the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` boundary (LOCK:10 analogue), column 36 inside `USAGE` — the exact failure HARNESS's baseline evidence records for LOCK itself (`cabol parse — exit 1, 10:36 Error: Unknown keyword '0'`). Nonzero exit on locked-surface forms is A5/A6 evidence, not a defect; the artifact was NOT weakened toward the pre-lock route and must not be.
- Binary observation (disclosed, N-5): `_build/install/default/bin/cabol` → `_build/default/src/cabol.exe`, mtime Sep 14 08:54 — predating the base-pin commit date (Sep 18 20:58) and one parser commit before the pin (`76ceb999c`, Sep 14 09:59, "M8 located typed errors"). It is the same pre-existing baseline build the campaign's recorded gates and the accepted CU-041 r2 review used (that dossier §7 check 12 records the identical mtime), my run's output matches the controller's recorded diagnostic on every content line, and I did not rebuild (prohibited). The staleness window touches diagnostic formatting only; the failure position, text, and exit code are stable across the versions evidenced (style-guide 2026-09-22 run, controller 2026-09-23 run, my run).

**A6 determination (rubric §5):** (a) every locked-surface form the artifact uses is
authority-sanctioned — §2's inventory ties each form to LOCK (hash-verified this session),
the Phase 8 authority (hash-verified), the style guide rules (CBL-04/07/09/12/13/14/15/
17/20/21/22/28), the canonical FC set (FC03/FC05), and pilot-accepted precedent (CU-005,
CU-041); the rejected line is LOCK's own boundary line. (b) The parse failure is
reproduced (above) and logged (VERIFICATION.md :17–21). Both limbs hold →
**a6_confirmed = true**; the artifact stands `accepted-pending-route`, re-verifying at
the wave's integration gate (HARNESS).

## 7. Findings

**Blocking: none.** All six classes PASS; verdict ACCEPT as `accepted-pending-route`.

Advisory notes (no verdict impact, no revise round warranted — controller-side handling):

- **N-1 (minor, class 5/2 cosmetic).** Artifact line 6 (`* source-sha256: <64 hex>`) is 87 chars — the file's only >72-column line (mechanical scan, §8 check 12). It is the wave-uniform templated provenance line (CU-022/CU-040/CU-211 line 6 all 87 chars; pilot CU-041's identical line was treated as advisory in its accepted r2 review §6). CU-042's LIMITATIONS does not disclose it (CU-040's does; CU-022's does not). The route's lexer reads past it (the diagnostic fires at :74, not :6). Suggested handling: a wave-wide disclosure line or a T-13 header-linter exemption for A1 sha256 token lines — not per-artifact churn.
- **N-2 (minor, class 5 consistency).** Header `date: 2026-09-22` vs SOURCE.md "Translation date: 2026-09-23". The discrepancy is disclosed (LIMITATIONS :38, pinned per the lane's ask) and wave-uniform, so it is not dishonest; but the A1 `date` token's semantics (pin vs actual authoring day) should be made consistent wave-wide by the controller to avoid per-artifact reviewer doubt.
- **N-3 (minor, class 5).** `lane: w1-cc-0042-cabol` is CC-row-based, while CBL-30(2)'s illustrative pattern is unit-based (`wave-<unit-slug>-cabol`) with the operative test "matching coverage.jsonl" — a cross-check I could not run because this ask's hard law bars touching the ledgers (§9). The lane id is controller-pinned (`WORK-ORDER-TEMPLATE.md:111 <LANE-ID>`) and wave-uniform (CU-022/CU-040/CU-211 sampled), so it is not a lane deviation; the controller should either confirm coverage.jsonl records `w1-cc-0042-cabol` (making the header compliant by CBL-30(2)'s own operative clause) or reconcile the rule text with W1 practice.
- **N-4 (cosmetic, class 5).** Reviewer token reads `queued (a senior review is pending)`; the work-order template says the lane writes "the literal `reviewer: queued`". The `queued` token stands, no reviewer id is self-filled (the substance of CBL-30(1) and of this ask's rule), and the parenthetical matches sibling W1 practice (CU-017/CU-022 identical; CU-040/CU-211 longer). No action needed; noted for the controller's A11/A12 fill.
- **N-5 (observation, class 6).** Baseline parse binary mtime Sep 14 08:54 predates the base pin (Sep 18) and the last pre-pin parser commit `76ceb999c` (Sep 14 09:59) — detailed in §6. Same binary as the campaign's recorded gates and the accepted precedent review; reproduced output matches the logged diagnostic; not rebuilt (prohibited). Controller may re-run the mechanical gate at the integration step with a pin-built binary; expected outcome unchanged (LOCK's own baseline rejection is the same error).
- **N-6 (cosmetic, class 4 precision).** The banner states the datum encoding as fact ("Datum Config = Constr 0 […]", :28–31) while LIMITATIONS :38 lists the analogous assumption only for `Action`. Both rest on the same Scalus single-case-class ToData convention (CU-005/CU-040 precedent), and under the reject-all posture no encoding reading can admit a spend, so there is no policy risk — but a future revise touching this file for other reasons could align the disclosure.

## 8. Checks I ran (this session, in order)

1. `ls -la` of the unit directory (9 files: five language artifacts + SOURCE/LIMITATIONS/VERIFICATION); `shasum -a 256 <artifact>` → `9542b758…f961` = the ask's pinned value ✓.
2. `shasum -a 256 <corpus source VestingValidator.scala>` → `3112661a…4367` = the ask's expected value = SOURCE.md = banner :6 ✓. Read the source IN FULL (145 lines).
3. Read the artifact IN FULL (147 lines).
4. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. Read `REVIEW-RUBRIC.md` in full; read `sections/cabol.md` in full (374 lines, CBL-01..CBL-30 incl. the A6 caveat and its recorded LOCK/FC route evidence).
6. Read LOCK `test/family/locked_fc01/family_vesting_claim.cabol` in full; `shasum -a 256` → `e04afa5e…e3c` = the style guide's pin ✓. Read Phase 8 `PHASE8-DESIGN-ACTIONS.html` sha → `454ed2ab4878…370f9bf4` = the style guide's `454ed2ab…f9bf4` ✓; read its FC01 boundary section (HTML lines ~195–230) and the OPTIONAL/USAGE/OCCURS/TAG rulings (~540–600); grepped it for EVALUATE/CONSTR (absent — the form's authority is CBL-15 + FC05 + CU-005, grammar floor noted).
7. Read FC05 `ref.cabol` in full (WS-BIND pattern, EVALUATE MATCHING/WHEN CONSTR/WHEN OTHER, in-arm IF/REJECT); read FC03 `ref.cabol:50–70` (terminal REJECT guard + ACCEPT shape); listed `examples/family/contracts/` (FC00–FC07 present).
8. Read CU-005 artifact :95–152 (pilot r1-ACCEPT precedent: `EVALUATE MATCHING REDEEMER` nested under `IF … IS NOT OMITTED`, `USAGE INTEGER` datum leaf, sentence closure `END-EVALUATE`/`ELSE`/`END-IF.`/`END CONTRACT.`); read CU-041 artifact :1–60 (pilot r2-ACCEPT precedent: file-top A1 banner, LOCK-mirror LINKAGE, filled reviewer token).
9. Header-field survey across siblings (CU-005/017/022/040/041/112/211 `.cabol`): lane/date/reviewer/AUTHOR conventions — wave-uniform `date: 2026-09-22`, W1 lanes `w1-cc-NNNN-cabol`, `queued (…)` tokens.
10. Grammar checks (`docs/CABOL - Formal Grammar Specification.md`): relational-operator productions (:171–183, incl. `IS [NOT] GREATER THAN` :173), `<value-clause>` ZERO (:98), `<condition>`/`<operand>`, `<evaluate-statement>` (:129–132), `<reject-statement>`, `<end-program-statement>`.
11. Parser implementation checks (read-only): `src/parser/lexer.mll:292–294` (ZERO/ZEROS/ZEROES tokens), `src/parser/parser.mly:2140` (`IS NOT GREATER THAN { NotGreaterThan }`), `parser.mly:2193–2195` (ZERO as operand → `OpInteger 0`), `parser.mly:595–597` (ZERO in value_item).
12. Mechanical artifact scans: no tabs (awk); no line starting outside space/`*`; all full-line `*` comments at col 7 (only `*>` inline tails elsewhere); divisions/sections/01-levels/paragraph at col 8 (grep); **no `ACCEPT` token**; **no `SCRIPT-PURPOSE`**; no CBL-25 banned forms outside comments; no host-language leakage in the statement area (:110–147); exactly one >72-char line (:6, 87 chars); max line length 87.
13. **Parse gate (the ask's named check):** `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.cabol` → **exit 1**, diagnostic at `74:36` (§6 transcript) — first line byte-identical to VERIFICATION.md's recorded diagnostic and the ask's quotation.
14. Binary/provenance forensics: `ls -la` of the install symlink → `_build/default/src/cabol.exe` mtime Sep 14 08:54; `git log … 2c2700dcc -- src/parser` (last pre-pin parser commit `76ceb999c` Sep 14 09:59); `git log -1 2c2700dcc` (Sep 18 20:58) and HEAD `6697c680e` (Sep 23); `git merge-base --is-ancestor 2c2700dcc HEAD` → yes; `git log -- <unit dir>` → single commit `6697c680e` (W1 authoring).
15. Read `waves/W1-selection.md:64` (CU-042 row: name, Time-locked payment, W0-candidate, MIT, repo::path — corroborates SOURCE.md; also confirms the karda lane's note that the selection blurb misdescribes the source shape — a selection-doc issue, not a cabol artifact issue); read `WORK-ORDER-TEMPLATE.md` header-field laws (:110–123); grepped `HARNESS.md` (route table: cabol = `parse`; baseline route evidence: LOCK rejected `10:36 Unknown keyword '0'`; A5/A6 law); grepped the plan for lane laws L-1..L-8.
16. Read the precedent dossier `reviews/smoke-cu041-r2-review-qwen38-2026-09-22/REVIEW.md` + `SHA256SUMS` in full (format convention; baseline-binary identity). `mkdir -p` this dossier; wrote REVIEW.md + SHA256SUMS (my only writes). Artifact re-hash after the review: unchanged `9542b758…f961`.

## 9. What I did NOT check

- **No builds:** no `dune build`, no `make` (prohibited); the parse used the pre-existing Sep-14 baseline binary (N-5). No compile-to-UPLC or execution of the artifact (impossible at baseline: the route rejects the locked surface at :74).
- **No ledger access of any kind:** this ask's hard law says "never touch" `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`; I applied the strict reading and neither read nor hashed them (the accepted CU-041 r2 precedent read them read-only, but its ask may have differed; I did not risk the stricter law). Consequences, stated plainly: the CBL-30(2) "lane matches coverage.jsonl" cross-check (N-3), the lockfile digest cross-checks (I used the style guide's published pins for LOCK/Phase 8 instead — both matched my own shasum runs), and any coverage-row consistency glance were **not run**.
- **Corpus:** never executed; only the single pinned source file was read and hashed. No upstream GitHub fetch at the pin (no network verification; the local snapshot digest is the evidence). No corpus manifests (`contract-source-map.jsonl`, `pins.lock.json`, LICENSE files) re-walked — the ask pinned the row data and my source hash matches it.
- **Other language cells** of CU-042 (`.abas`, `.clog`, `.karda`, `.pascard`) were not reviewed or scored (out of scope for this per-artifact review); their LIMITATIONS sections were read as unit-doc context only. The karda lane's W1-selection mislabel note was confirmed as a selection-doc fact, not adjudicated further.
- **Sibling W1 review dossiers** under `reviews/w1-r1/` (concurrent reviewers' work) were not opened.
- **The lane's self-report** — not in the repo; not requested or reconstructed (bias control). The filled W1 work order for this lane is not committed (only the template), so "pinned per the ask" claims (header date, lane id) could not be checked against the actual dispatch text; they were checked against wave-wide uniformity instead.
- Parser behavior beyond line :74 (the pre-lock route stops at the first locked line; the PROCEDURE-division forms were judged by sanction — LOCK/FC05/CU-005/grammar/parser-source — not by route execution, per the ask's A3 rule).

## 10. Verdict

**ACCEPT** as `accepted-pending-route`; **a6_confirmed: true**. Fidelity is complete:
every policy-bearing element of the pinned Scalus source is either translated in source
order (datum envelope, redeemer dispatch, positivity gate with the source's own message,
beneficiary signature via the locked qualified verb) or recorded in LIMITATIONS with
accurate line citations; the reject-all posture is a correct, disclosed CBL-28 rung-(b)
application with the required net-relation sentence ("accepts nothing — strictly stronger
than the source"), and no purpose swap. Surface legality holds by sanction: the LINKAGE
is a field-for-field LOCK mirror within Phase 8's wire rulings, and every procedure form
traces to LOCK, FC03/FC05, CU-005's accepted precedent, CBL rules, or the grammar/parser.
Honesty holds: VERIFICATION.md's exit-1 `74:36` diagnostic reproduced byte-identically on
its first line with the campaign's own baseline binary; all companion claims I could test
tested true. License/provenance is complete (12/12 A1 tokens, MIT, hashes verified).
Controller next actions per A11/A12: record this verdict in the review log, set the
coverage row to `accepted-pending-route`, fill artifact :12 `* reviewer:` with this
review's identity, and consider the wave-level handling of N-1/N-2/N-3. The state
re-verifies at the wave's integration gate (HARNESS).

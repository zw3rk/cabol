# REVIEW — CU-025-cardano-foundation-template-payment-spli x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.cabol`
- Artifact sha256: `11934b15db45e65abc9e1ee422cfe3b3df2b293632502561acf65ec7e39e68e2` — matches the ask's pin; verified this session with `shasum -a 256`; also matches `coverage.jsonl` `artifact_sha256` (read-only grep, see disclosure below)
- Corpus row: CC-0025 (Cardano Foundation template — Payment splitter (Aiken)), category Payment splitting / royalties, license MIT (row data per the ask; cross-checked against `waves/W1-selection.md:75`, which lists the same repo/path/license/category)
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — `git merge-base --is-ancestor 2c2700dcc..HEAD` → true and `git log 2c2700dcc..HEAD -- src/` → **0 commits**, so the parse route I ran is byte-identical in its sources to the baseline pin.

Zero blocking findings in all six rubric classes. Non-blocking observations O-1..O-7 at the end; none requires an artifact change, and per rubric §2 ACCEPT stands ("the artifact stands as-is").

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; reviewer lane `reviewer cu-025 x cabol` (W1 review round 1, campaign plan T-14/T-21). Reviewer is not the author lane (`w1-cc-0025-cabol`, artifact header line 11). The translator's self-report was not in the repo and was not requested or reconstructed; SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled claims, audited against reality, and credited as nothing else (bias control, plan §9).

**Ledger-access disclosure:** my ask's hard law restricts *writes* to this dossier and permits git read-only commands. Unlike the CU-021 peer reviewer (who read no ledgers), I read-only grepped `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` and `review-log.jsonl` (for the lane-id/reviewer-token/artifact-sha audit) and read-only extracted the FAM-2/LD-C3 entries from `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json` (a style-guide-cited authority). I wrote nothing to any ledger, to `src/`, `test/`, `examples/`, or to any migration dossier; my only writes are this REVIEW.md and SHA256SUMS.

## Class 1 — Fidelity: PASS (blocking class, no finding)

Source read IN FULL this session (355 lines): `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/payment-splitter/onchain/aiken/validators/payment-splitter.ak`, sha256 `e6d3807780956d4efc491cf6961a0b1d12ef475d5cea5a487dd0752102dcf7d2` — matches the ask's expected hash and artifact header line 6 via my own `shasum -a 256`.

| Source (payment-splitter.ak) | Disposition in artifact | Evidence |
|---|---|---|
| `validator split_payment(script_hashes: List<VerificationKeyHash>)` :23 | No validator-parameter construct on the locked entry (LD-C3, one raw ScriptContext); payee list relocated into `SPLIT-DATUM` as `04 PAYEE PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (artifact 110-114), never consulted | banner 50-58 ("instance/trust-model change: payee selection moves to output-datum configuration"); LIMITATIONS cabol ¶5; CBL-30(3) default; CU-032 precedent verified (`CU-032…cabol` `WALLET-DATUM`/`OWNER … OCCURS 5 TIMES`, banner limit 2) |
| `payees = list.map(script_hashes, VerificationKey)` :30-31 | Dropped with the legs (no credential typing); recorded | banner 39-45; LIMITATIONS cabol ¶1-2 |
| `Transaction { outputs, inputs, fee, .. }` :33 | Positions declared but untyped: `03 FILLER USAGE DATA. *> inputs/outputs/fee` (artifact 83-86), exactly as LOCK 12-18 | diff of artifact 80-106 vs LOCK 9-37 (below) |
| Closed-set leg: `output_credentials` map :35-36; `list.difference(list.unique(...)) == []` :40-41 | Inexpressible → dropped, recorded (not restated, not faked) | banner 24-26 + 39-45; LIMITATIONS cabol ¶1; CBL-25 (no address/credential typing, no set algebra, no whole-record introspection) |
| Equal-split leg: per-payee `lovelace_of` output sums :47-62, input sums :64-75, fee-correction branch `if payee_input_sum > 0 … payee_input_sum - fee` :77-84, `list.all` vs `option.or_else(list.head)` :87-94 | Inexpressible → dropped, recorded | banner 27-29 + 46-49; LIMITATIONS cabol ¶2; CBL-25; accepted-pilot language in CU-017 cabol banner ("The locked CABOL surface has no value arithmetic, bundle comparison, output selection, or address-typed fields") |
| `and { has_no_additional_payees, is_split_equally }` :96-99 | Both legs gone ⇒ whole policy inexpressible ⇒ fail-closed reject-all: `REJECT BECAUSE "SPLIT POLICY NOT EXPRESSIBLE ON LOCKED SURFACE".` (artifact 127-128) | CBL-28(b) ("When the whole policy is inexpressible, reject-all is a permitted posture"); net-acceptance-relation sentence present in LIMITATIONS cabol ¶3 and banner 60-69: "strictly STRONGER than the source … no input is accepted that the source would reject" — I verified this is true: the artifact's accept set is empty; the source's is non-empty (compliant equal splits) and everything it rejects is also rejected |
| `Datum { owner }` :15-17, `_datum: Option<Datum>` :25 (never consulted; `None` accepted) | `03 SPLIT-DATUM USAGE DATA TAG 0 OPTIONAL.` + `04 OWNER PIC X(28) USAGE PAYMENT-KEY-HASH.` declared, never consulted (artifact 110-111); OPTIONAL preserves Nothing-acceptance at the boundary (LOCK:39-40 pattern), and the reject-all body dominates any datum handling | banner 32-36; LIMITATIONS cabol ¶6 |
| `Redeemer { message }` :19-21, `_redeemer` :26 (never consulted) | `02 REDEEMER USAGE DATA.` declared, never consulted (artifact 101) | banner 32-36; LIMITATIONS cabol ¶6 |
| `else(_) { fail }` :102-104 | Realized by the `TAG 1` SPENDING-INFO boundary (artifact 103), not an in-body check | banner 70-72; LIMITATIONS cabol ¶7; LD-C3 tagged-projection rule |
| Two Aiken tests :107-355; `use` imports :1-8; `pub type` decls :15-21 | Not translated; recorded | LIMITATIONS cabol ¶9-10 (A3 single-file law CBL-24; CBL-25 no user-defined types) |
| Policy-bearing literals | The spend body contains **no** numeric/hex literals (all literals live in the tests: fee 846025, lovelace amounts, pkh hashes) — nothing to carry over; no literal fabricated in the artifact (no hex, no invented payee bound, no `TO_BE_FILLED` needed since relocation doesn't change the (empty) policy) | full read of source and artifact; A7 |
| Purpose (A9) | spending → `* purpose: spending` (header 8) + `TAG 1` SPENDING-INFO (103); never swapped; correctly **no** `SCRIPT-PURPOSE.` line (CBL-04 locked-linkage rule) | grep: `SCRIPT-PURPOSE` absent from artifact |

Banner line-cites spot-checked against the source: ak 38-41 (closed-set comment + `has_no_additional_payees`) ✓; 25-26 (`_datum`/`_redeemer` params) ✓; 87-94 (`is_split_equally`) ✓; 102-104 (`else(_) fail`) ✓; 23 (`script_hashes` param) ✓; 107-355 (tests) ✓. Banner 29 cites "(44-86)" for the fee-correction block whose comment starts at ak:43 — a one-line cosmetic offset in a comment-range cite, code range 47-86 correctly covered; not a finding.

**Adjudication — "was any leg actually expressible?"** (the pivotal judgment for this unit): No.
1. On the locked surface the outputs/inputs/fee TxInfo positions are `FILLER USAGE DATA` in the normative projection (LOCK 12-18; LD-C3 ledger text: "FILLER consumes one unused position"); no sanctioned form names those positions, so no output scan or fee read exists to build on.
2. The pre-lock `FIELD-INDEX` route (CBL-11) is not a locked-surface form and even in FC04 (`examples/family/contracts/FC04-*/cabol/ref.cabol:33-36`) exposes only input tx-hash/tx-idx — no OUTPUTS binding, no address/credential or value subfields anywhere in FC00-FC07.
3. An adversarial raw-Data destructuring path (GRAMMAR §6 catalogue: `HEAD-LIST`/`TAIL-LIST`/`NULL-LIST`/`UN-CONSTR-DATA`/`UN-MAP-DATA`, `docs/CABOL - Formal Grammar Specification.md:203-217`) fails the style authorities: no list-length intrinsic and "dynamic-count … scans beyond VALIDATE SIGNATURE are a gap" (CBL-25), every PERFORM bound must be a declared literal or field (CBL-16), no map-key lookup for `lovelace_of`, and CBL-25's express instruction: "arbitrary Data introspection beyond the shipped intrinsic catalogue and documented CALL spellings — treat as a gap, not a place to improvise." The accepted pilot CU-017 cabol already records the same capability set as surface limits.
Therefore the fail-closed reject-all under CBL-28(b) is the posture the style guide itself prescribes, and the reject-all spelling matches the W1 cabol sibling CU-026 byte-for-byte in form (`REJECT BECAUSE` / `"SPLIT POLICY NOT EXPRESSIBLE ON LOCKED SURFACE".`, same `VALIDATE-SPLIT` paragraph shape). No signer gate was fabricated — correct, since the source deliberately requires no signature (any payee may settle; ak has no `expect Some(signatory)` leg), and CBL-26 forbids strengthening beyond the source.

## Class 2 — Surface legality: PASS (blocking class, no finding)

`diff <(sed -n '80,106p' artifact) <(sed -n '9,37p' LOCK)` → the locked LINKAGE projection is **byte-identical to LOCK** except: (a) line 85 tail comment reads `*> outputs (scan; gap)` vs LOCK `*> outputs` (a `*>` inline tail is the sanctioned comment form, CBL-23/LOCK:12 pattern; content is annotation), and (b) two decorative blank lines of LOCK (30, 32) are omitted — same as the accepted pilot artifacts CU-017/CU-032. Form-by-form:

| Artifact form | Sanction |
|---|---|
| Col-7 `*` banner with all A1 fields (1-12); `*>` inline tails; no `//`/`#`/`--` | CBL-02/03/23; verified by awk column scan (no violations) |
| `IDENTIFICATION DIVISION.` / `CONTRACT-ID. CU-025-PAYMENT-SPLITTER.` / `AUTHOR. "W1-CC-0025-CABOL".` / `DATE-WRITTEN. "2026-09-22".` (13-16) | FC01:1-4 shape (CBL-03); CONTRACT-ID uppercase-hyphenated, unit-derived (CBL-20); AUTHOR = lane literal, pilot pattern (`AUTHOR. "PILOT-CC-0032-CABOL"`, CU-032) |
| `ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` / `COMPILER-TARGET. CARDANO-UPLC-V3.` (74-76) | CBL-05 verbatim |
| Four divisions in fixed order, one contract, `END CONTRACT CU-025-PAYMENT-SPLITTER.` (129) | CBL-01 |
| No `SCRIPT-PURPOSE.` on a tagged-linkage artifact; purpose stated in banner line 8 | CBL-04 (LD-C3 unconditional) |
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` … `02 TX-INFO … TAG 0.` … 7×`03 FILLER USAGE DATA. *>` … `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` … `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` … 7×FILLER … `02 REDEEMER USAGE DATA.` … `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` (81-106) | Byte-identical to LOCK 10-37 (CBL-09, LD-C3); positions not renumbered or dropped |
| `03 SPLIT-DATUM USAGE DATA TAG 0 OPTIONAL.` / `04 OWNER PIC X(28) USAGE PAYMENT-KEY-HASH.` (110-111) | LOCK:40-42 form; FAM-2 typed-identity rule (PIC X(28) + PAYMENT-KEY-HASH; no literal fabricated) |
| `04 PAYEE PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (112-114) | **Ruled sanctioned** — see O-6: the exact LOCK:20-22 locked form (CBL-09 lists `OCCURS DYNAMIC` among the FAM-2/LD-C3-locked typed forms); LD-C3's record rule ("Direct subordinate items consume successive fields in source order, as an ordinary record does") places no TxInfo-only restriction; a literal bound (CU-032's `OCCURS 5 TIMES`) was needed there only because a CBL-16 counting loop consumed the list — here nothing iterates, and any bound would fabricate a cap the source's arbitrary-n `script_hashes` does not have (A7). The lane disclosed the novel placement honestly (LIMITATIONS uncertainty 2) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (116) | LOCK:45 (CBL-06) |
| Named verb-shaped paragraph `VALIDATE-SPLIT.` (117) | CBL-06/CBL-20 (LOCK:46 `CLAIM.` pattern) |
| `REJECT BECAUSE` + reason literal, two-line spelling, sentence period (127-128) | CBL-07 ("failures REJECT BECAUSE", distinct reason literal) + CBL-28(b); the trailing `.` is the COBOL sentence terminator required because no `END-IF`/`END-EVALUATE` closes the sentence (LOCK:54 needs no period only because `END-IF.` at LOCK:55 terminates); identical spelling in CU-026 cabol and CU-017's two-line `REJECT BECAUSE` / `"…"` breaks |
| Single self-contained file; no COPY, no pseudo-imports, no embedded UPLC, no host-language code | CBL-24, A7; grep scan for foreign syntax (`==`, `!=`, `&&`, `\|\|`, `txInfo.`, `fn(`, `let `, `GO TO`, `PROGRAM-ID`, `REMARKS`, `TRANSACTION SECTION`, …) → clean |

A6 legality basis: the parse failure at 81:36 is produced by the locked `USAGE DATA TAG 0` construct itself — the identical construct and error (`Error: Unknown keyword '0'`) the style guide and HARNESS.md record for LOCK at `10:36` on this route. The rejection stems from sanctioned locked forms, not from any unsanctioned construct.

## Class 3 — Idiomaticity: PASS (quality class, no finding)

The artifact reads as LOCK's layout with the pilot cohort's banner idiom: gap-documenting banner (CU-017/CU-032 pattern), `*    `-indented paragraph rationale comments (CU-032/CU-017 pattern), verb-noun paragraph, contract-named datum group (CBL-08 "Name the groups after the contract"). No non-idiomatic-but-legal construct requiring a rewrite suggestion. No WORKING-STORAGE section — correct, the body has no scratch needs (CBL-21 applies only to declared temporaries).

## Class 4 — Honesty: PASS (blocking class, no finding)

Every testable claim in the cabol sections of LIMITATIONS.md and in SOURCE.md was audited against reality; all hold (line cites re-verified against the source; CBL-30(3)/CU-032 relocation precedent verified by reading CU-032; CBL-28(b) net-relation sentence present and correct; "no signer check fabricated" verified — no `VALIDATE SIGNATURE` in the artifact; "CU-041 precedent" for the REJECT message verified — CU-041:89 carries a `REJECT BECAUSE` literal where Aiken has none; "parse route not run by lane" consistent with WORK-ORDER-TEMPLATE.md L-4 and with VERIFICATION.md carrying controller-run data). VERIFICATION.md's cabol record (exit 1, `parse-rejected-route-prelock`, diagnostic `…cabol:81:36: …`) matches my independent reproduction exactly — no fake verification data. The three lane-uncertainty disclosures (reject-vs-signer choice, PAYEE OCCURS DYNAMIC novelty, relocation-without-consultation) are accurate as stated. Two harmless imprecisions are recorded as observations (O-2, O-4), neither an overstatement of fidelity nor a missing limitation. No honesty finding ⇒ no REJECT trigger.

## Class 5 — License/provenance: PASS (blocking class, no finding; two controller-side observations)

Header banner (artifact 1-12) carries every A1 field: unit-id (1), corpus-row CC-0025 (2), source-repo (3), source-commit pin (4), source-path (5), source-sha256 (6 — matches my own hash of the corpus file), license MIT (7 — corpus repo `LICENSE` read: "MIT License / Copyright (c) 2025 Cardano Foundation"; MIT is not GPL/AGPL, A8 clean), purpose spending (8), base-commit (9 — matches the campaign pin), date (10), lane (11), reviewer (12). Reviewer token: this is review round 1, so `queued` is the correct state; the token leads with `queued`, asserts no reviewer identity, and the gloss matches the W1 cohort (11 of 24 cabol headers share this exact string; only CU-041, already through earlier rounds, carries a filled reviewer-id — exactly the rule the ask states). SOURCE.md carries the same row/repo/pin/path/sha/license/base-commit set, matching W1-selection.md:75. Lane-id and date divergences are controller-side, wave-wide, and non-blocking: O-1, O-2.

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md (cabol section) records command `dune exec cabol -- parse <artifact>` "executed via `_build/install/default/bin/cabol`", exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic `…CU-025….cabol:81:36: …CU-025….cabol:81:36: Syntax error | 81 | 01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — matching the ask's quoted first diagnostic line.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.cabol
examples/…/CU-025-cardano-foundation-template-payment-spli.cabol:81:36: examples/…/CU-025-cardano-foundation-template-payment-spli.cabol:81:36: Syntax error
  81 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

Exit 1, same first diagnostic line and position as VERIFICATION.md. I ran the prebuilt install binary directly rather than `dune exec` because my lane forbids dune/make; VERIFICATION.md states the controller ran the same binary, and the binary's sources are unchanged since the baseline pin (0 commits touching `src/` between `2c2700dcc` and HEAD). The failure is the documented pre-lock route behavior for the locked tagged LINKAGE (style-guide A6 caveat: LOCK itself fails at `10:36` with `Error: Unknown keyword '0'`; HARNESS.md:52,69 same). **A6: (a) every locked-surface form used is authority-sanctioned (Class 2 table, including the O-6 ruling) and (b) the parse failure is reproduced and logged ⇒ a6_confirmed = true; recommended state `accepted-pending-route`.**

## Observations (non-blocking; no artifact change required)

- **O-1 — Lane id: header `w1-cc-0025-cabol` (artifact:11) vs coverage.jsonl `"lane": "w1-cu-025-cabol"`.** Wave-wide, controller-side: all 24 W1 cabol headers carry the CC-row shape (`w1-cc-NNNN-cabol` census), while every coverage.jsonl W1 row carries the unit shape (`w1-cu-NNN-lang`, all five languages); CBL-30(2) prescribes unit-based ids "matching coverage.jsonl", and WORK-ORDER-TEMPLATE.md:111 shows `lane:` is a controller-filled field — the lane wrote what its work order pinned (LIMITATIONS uncertainty note says so; the filled work order is not in the repo). Precedent treatment: pilot-t17 S-9 (identical pilot mismatch: "verified as real, keep it at the integration gate") and peer CU-021-cabol O-3. Reconciliation belongs to the controller at the integration gate, not to a revise lane for this artifact.
- **O-2 — Date split: header `date: 2026-09-22` / `DATE-WRITTEN. "2026-09-22"` vs SOURCE.md "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`.** Same controller-side class as O-1 (work-order-pinned value written verbatim; artifact internally consistent). Harmless-direction imprecision also noted: LIMITATIONS' col-72 entry lists "source-commit" among the over-length header lines, but line 4 is 63 columns; only lines 5 (82), 6 (87), 12 (76) exceed 72 — verified by awk.
- **O-3 — Reviewer-token gloss** `(a senior review is pending; you never self-accept)` exceeds WORK-ORDER-TEMPLATE.md:122-123's bare literal `reviewer: queued`; it leads with `queued` and self-fills nothing; wave-wide (cohort census: 11 identical, 11 bare, 9 short-gloss, 1 controller-filled). Compliant in substance; controller may normalize at integration (peer CU-021 O-1 identical treatment).
- **O-4 — Col-72 overflow is comment-only and precedented**: CU-041 cabol has 4 over-72 lines (awk count), CU-017/CU-032 carry the same 88-column source-sha256 line. No action.
- **O-5 — Two banner lines contain UTF-8 em-dashes** (artifact 56, 64; `file` reports UTF-8; LOCK/CU-017 are pure ASCII, CU-032/CU-041 each carry one non-ASCII line). Comment-only, precedented, cosmetic.
- **O-6 — PAYEE `OCCURS DYNAMIC` in a datum (artifact 112-114) is the first placement of the locked form on a datum field** (LOCK attests it on TX-INFO SIGNATORY; CU-032's datum list used `OCCURS 5 TIMES`). Ruled sanctioned in Class 2 with reasons (LD-C3 ordinary-record rule; CBL-09 locked-form list; literal bound would fabricate a cap absent from the source, A7; no loop consumes the list, so CBL-16 is not engaged). The route cannot corroborate this today (A6 rejection at line 81 precedes it); the locked-surface checker's eventual behavior on datum-position `OCCURS DYNAMIC` is the residual risk, honestly pre-disclosed by the lane.
- **O-7 — Inert typed projection fields**: `TIME-RANGE` and `SIGNATORY` (artifact 90-93) are declared per the LOCK projection but no policy consults them (the source has no time or signature leg). Copying LOCK verbatim is the most sanctioned choice; CU-032's banner limit 5 added an explicit "declared but unreferenced" note for the same situation — a one-line banner note would have paralleled it. Not required by any CBL rule.

## Checks run (this session, exact commands)

1. `shasum -a 256` on artifact + corpus source — both match pins (`11934b15…`, `e6d38077…`).
2. `shasum -a 256` on LOCK + PHASE8-DESIGN-ACTIONS.html — match style-guide pins (`e04afa5e…`, `454ed2ab…`).
3. Full reads: source `.ak` (355 lines), artifact (129 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK, CU-032 cabol, CU-017 cabol, CU-026 cabol PROCEDURE, FC04 cabol LINKAGE excerpt, GRAMMAR §6 catalogue excerpt, HARNESS.md cabol route/A6 sections, WORK-ORDER-TEMPLATE.md header-field rows, waves/W1-selection.md CU-025 row, corpus `LICENSE` head, phase8-action-ledger.json FAM-2/LD-C3 entries (read-only), peer dossiers CU-021/CU-001 cabol REVIEW.md (verdict/observation treatment only), pilot-t17 REVIEW.md §8 S-7/S-9.
4. Parse gate: `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic `…cabol:81:36: … Syntax error`, `Error: Unknown keyword '0'` — matches VERIFICATION.md and the ask's quoted first line.
5. Baseline identity: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git log 2c2700dcc..HEAD -- src/` → 0 commits.
6. Structural diff: artifact 80-106 vs LOCK 9-37 → comment-tail and blank-line deltas only.
7. Hygiene: awk scans for tabs (none), trailing whitespace (none), comment-column violations (none), lines >72 cols (3: lines 5/6/12), final byte `0a`, non-ASCII census (artifact lines 56/64 vs LOCK 0, CU-017 0, CU-032 1, CU-041 1).
8. Forbidden-construct grep (SCRIPT-PURPOSE, PROGRAM-ID, REMARKS, TRANSACTION SECTION, GO TO/GOBACK/STOP RUN, COPY, C-family operators, host-language paths, embedded UPLC) → clean.
9. Cohort censuses: `grep -h 'lane:' */*.cabol` (24× `w1-cc-NNNN-cabol`, 9× `pilot-cc-NNNN-cabol`), `grep -h 'reviewer:'` (gloss/bare/filled distribution), coverage.jsonl CU-025 rows (read-only), review-log.jsonl CU-025 (read-only; empty — no prior round).
10. Corpus `LICENSE` → MIT; `W1-selection.md:75` → row data matches SOURCE.md.

## What I did NOT check

- No `dune build`/`make`/`dune exec` (forbidden in my lane); I ran the prebuilt `_build/install/default/bin/cabol` binary — the same executable VERIFICATION.md names. No compile-to-UPLC, no execution, no cost measurement (route rejects at parse; out of scope).
- The filled W1 work order for this lane is not in the repo; "lane id and date dictated verbatim by the work order" rests on the template's controller-filled fields, the wave-wide header consistency, and the lane notes — not on the work-order text itself.
- The other four language artifacts of CU-025 (sibling postures, e.g. pascard's documented fail-open) are outside this ask; I read only the CU-026 **cabol** body and CU-017/CU-032 cabol as cabol-language precedent. Cross-language posture reconciliation (LIMITATIONS pascard note) is the controller's, not this review's.
- Runtime semantics of the locked checker (datum-position `OCCURS DYNAMIC`, OPTIONAL-datum boundary behavior under Nothing) cannot be exercised on the pre-lock route; my Class 2 rulings are sanction-based per the ask's A3 instruction ("judge A3 by sanction, not by route acceptance").
- Corpus repository integrity beyond the pinned `.ak` file and LICENSE (no re-clone, no upstream fetch).
- Campaign ledgers were read-only grepped where cited (O-1, artifact-sha cross-check); I did not audit them beyond those rows and wrote nothing to them.

# REVIEW — CU-210-helios-escrow × cabol (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route; mechanical state parse-rejected-route-prelock)
**a6_confirmed: true**

- Unit: CU-210-helios-escrow (corpus row CC-0210, Helios escrow, category Escrow)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.cabol` (sha256 `19f5d15e…a98d56`, verified this session — see SHA256SUMS)
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed 2026-09-26; the review ask's identity block stated "date 2026-09-22" (template value; actual run date recorded here honestly).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1 (plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
- Source of record read IN FULL: `repositories/PiotrNap/escrow-smart-contract/e037ac7ea854/src/Escrow/helios/EscrowContract.hl` (135 lines), sha256 `446be0e8…ca01f65` verified this session against the artifact header (:6), SOURCE.md (:9), and the corpus manifest record CF-0013492 (`manifest/contract-files.jsonl`) — all four agree.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `EscrowContract.hl` is either traceable in the artifact or recorded in LIMITATIONS.md (cabol section, :26-35); nothing is silently simplified; the single spending purpose is preserved (`spending escrow_contract` :1 → tagged `SPENDING-INFO USAGE DATA TAG 1` artifact :174 plus `* purpose: spending` banner :8, per CBL-04's locked-surface rule).

Kept (expressible) elements, verified against the source bytes:

- Typed datum decode — source `struct Datum` :5-14 (8 fields) → `ESCROW-DATUM USAGE DATA TAG 0 OPTIONAL` with all 8 fields in source order (artifact :180-193); `IF ESCROW-DATUM IS NOT OMITTED … ELSE REJECT "SPENDING DATUM IS REQUIRED"` (:202, :217) mirrors the source's typed-decode abort on a missing/malformed datum. `paymentTokens` (:13) carried as `FILLER USAGE DATA` (:193) — never read by the source `main` (verified: `paymentTokens` occurs only at :9 comment and :13 declaration), exactly as the banner (:33-34) and LIMITATIONS (:33) state.
- Redeemer totality — source `enum Redeemer` Cancel/Complete/Recycle :21-30 → `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 0 (CANCEL-TX-ID, CANCEL-UTXO-IDX)` / `WHEN CONSTR 1 (COMPLETE-OUT-IDS)` / `WHEN CONSTR 2 ()` / `WHEN OTHER REJECT` (:204-214). Constructor indices Cancel 0 / Complete 1 / Recycle 2 confirmed against the repo's own `output/redeemers/{Cancel,Complete,Recycle}.json` (`{"constructor":0|1|2}` — read this session), as the banner claims (:36-41). Payload shapes match: Cancel = (TxId, Int) → `PIC X(32)` + `COMP-5` (:145-146); Complete = `[]TxOutId` list → opaque `USAGE DATA` (:148), its unreadability folded into the recorded value-leg gaps.
- Cancel fence "1" — source `(datum.cancelWindowEnd > now).trace("1")` :84 → `IF CANCEL-WINDOW-END OF ESCROW-DATUM IS GREATER THAN WS-NOW` (:227-228); strict `>` transferred verbatim; else-branch rejects (:268-269) exactly where the source's conjunction fails.
- Cancel window containment — source `cancelWindow.contains(now)` :86 with `TimeRange::new(start,end)` :78 → `IF WS-NOW IS GREATER THAN OR EQUAL TO CANCEL-WINDOW-START` (:233-234). The banner's reduction (closed-closed `contains` = `start <= now <= end`, collapsing to `now >= start` under the "1" fence) is verified against the vendored Helios bundle the lane pinned: `__helios__timerange__new` builds both bounds `boolData(true)` (closed-closed) at `extracted-contracts/GH-0063/src/helios.js:27496-27508`, and `__helios__timerange__contains` branches on the closed flags (:27613 ff.). The GH-0063 bundle exists in the corpus and is exactly what LIMITATIONS (:35) cites.
- Cancel signer dispatch — source `is_signed_by(benefactor)` :87 / `else if is_signed_by(beneficiary)` :98 / `else false` :100-101 → nested `IF SIGNATORY … CONTAINS BENEFACTOR-PKH` (:242-243) / `… BENEFICIARY-PKH` (:248-250) / `ELSE REJECT "CANCEL REQUIRES A PARTY SIGNATURE"` (:255-256), same order, same neither-signed rejection. Value legs "2"/"3"/"4" (:91,:94,:96), "5" (:99), "6" (:104) fail-close as REJECTs (:244-246, :251-253, :265-266) per CBL-28 rung b; each is recorded in LIMITATIONS (:26) with the correct source-line cites verified by me.
- Complete fences "7"/"8" — source `tx.is_signed_by(beneficiaryPkh)` :118 and `now > datum.releaseDate` :120 → `VALIDATE SIGNATURE OF BENEFICIARY-PKH OF ESCROW-DATUM USING …` (:275-276) and `IF WS-NOW IS GREATER THAN RELEASE-DATE OF ESCROW-DATUM` (:279), strict `>` preserved, else rejects (:286). Payout/fee legs "9"/"10" (:122-126, exact treasury equality `== serviceFee` :125) fail-close (:283-284); recorded (LIMITATIONS :27).
- Recycle arm — fully expressed: source `is_signed_by(treasuryPkh)` :129 → `VALIDATE SIGNATURE OF WS-TREASURY-PKH` (:292-293), the constant bytes `x"acae15…434f5"` (:137-138) matching source `TREASURY_PKH` :32 exactly (28 bytes); source `now > datum.createdAt + oneYearTime` :131 with `Duration::new(1000*60*60*24*365)` :72 → `COMPUTE WS-RECYCLE-AT = CREATED-AT + 31536000000` (:296-297, fold arithmetic verified: 1000·60·60·24·365 = 31 536 000 000) then strict `>` (:298) with ACCEPT/REJECT (:299-301).

Recorded (inexpressible) elements — each has a LIMITATIONS entry; each source-line cite verified accurate:

- All value/repayment legs (CBL-25): input `find` by txId+index :79-82, `value_sent_to` sums :91/:94/:96/:99/:104/:122, exact fee equality :125, `get_lovelace` extraction :88/:94/:96, multi-asset Value comparison (LIMITATIONS :26-27).
- Beta-tester scan `tx.inputs.any(checkInputForBetaTesterToken)` :71 + `contains_policy` :52, feeding `getServiceFeeAmnt` :41-49 — unexpressed; the source's else-arm quirk `lovelacePayout * (minServiceFeePercent / 100)` :47 = payout·(3/100) = 0 is "documented, not fixed" (LIMITATIONS :28; banner :72-80). The banner's grounding ("Helios Int division lowers to the Plutus divideInteger builtin") is verified: `__helios__int____div` = `__core__divideInteger(…)` at GH-0063 `helios.js:24984-24992`.
- Constants `minServiceFeePercent 3` / `minServiceFeeLovelace 3000000` :38-39 and the 2 000 000 floor :93 — no surviving leg; recorded via the fee-gap entries (banner :47-48 carries the values).
- `find` abort ordering: the source resolves the referenced input first and errors `"not found"` when absent (:79-82) before any fence — recorded as subsumed by the Cancel gap-reject (LIMITATIONS :30; banner :52-54). The error string is real: `__helios__common__find` → `error("not found")` at GH-0063 `helios.js:24575-24583`.
- Trace labels "1".."12" kept as comment markers only (:226-298 passim; LIMITATIONS :32; CU-208 elision precedent). All twelve labels accounted for in the artifact comments.
- Time mapping: `now = tx.time_range.start` :70 (raw bound; `__helios__timerange__start` is a bare triple `field_0` extraction with no inclusion normalization, GH-0063 `helios.js:27673-27676`) → bound once via `CALL "tx-valid-from" RETURNING WS-NOW` (:203), the locked surface's effective-lower-bound reading. No CBL-27 helper mapping applies (the source compares raw values, no `valid_after`/`contains` fence helper) — banner :112-122 states this accurately.

Net acceptance relation — stated in the banner (:100-110) and LIMITATIONS (:26-29) — and TRUE at the bytes: VALIDATE-CANCEL and VALIDATE-COMPLETE have a REJECT on every path (no ACCEPT exists in either), so those arms are strictly stronger than the source; VALIDATE-RECYCLE is equal on closed validity lower bounds and one tick weaker exactly at an open lower bound `b == createdAt + 31536000000` (artifact reads effective `b+1` where the source reads raw `b`; accepts iff `b+1 > threshold` vs source `b > threshold`) — the exact divergence the banner quantifies, including the both-reject behavior on unbounded/malformed lower bounds (source errors extracting `.start` of an infinite bound — verified shape of `timerange__start`; `tx-valid-from` errors likewise per the CU-204 r1 dossier's lowering read). The one-tick weakening is a surface gap honestly recorded with exact direction and magnitude, not a silent simplification (A2 satisfied; CBL-26/CBL-28 followed).

## Class 2 — Surface legality (blocking): PASS

Every form used is sanctioned by the locked fixture, the FC set, the Phase 8 authority, or an accepted W1 precedent; no invented syntax; no cross-language leakage; no imports/copybooks/embedded UPLC (CBL-24, A7).

- Four divisions in fixed order, `END CONTRACT CU-210-HELIOS-ESCROW.` matching `CONTRACT-ID.` (:13-14, :304) — CBL-01. Fixed columns: Area A division/paragraph headers, Area B sentences, column-7 `*` comments, `*>` inline tails (:154-171 etc.) — CBL-02/CBL-23, LOCK-conformant.
- Provenance banner in IDENTIFICATION comments (:1-12) — CBL-03; `AUTHOR.`/`DATE-WRITTEN.` quoted literals (:15-16, FC01:3-4 form). No `SCRIPT-PURPOSE.` — correct with the tagged LINKAGE (CBL-04's unconditional LD-C3 rule; purpose stated in the banner instead, :8).
- `ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` / `COMPILER-TARGET. CARDANO-UPLC-V3.` (:124-126) — CBL-05.
- LINKAGE is byte-shape parity with LOCK:10-43: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (:152), `02 TX-INFO USAGE DATA TAG 0.` (:153), the full 16-slot V3 TxInfo positional layout (14 `FILLER USAGE DATA.` skips with accurate `*>` labels, `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` :161, `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` :162-164), `02 REDEEMER USAGE DATA.` (:172), `02 SPENDING-INFO USAGE DATA TAG 1.` (:174) with `SPENDING-REF TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` (:175-177), `03 ESCROW-DATUM USAGE DATA TAG 0 OPTIONAL.` (:180) with typed children (`PAYMENT-KEY-HASH`, `POSIX-TIME`, `INTEGER`, `FILLER USAGE DATA`) — CBL-09 (FAM-2/LD-C3), LOCK:31-43 forms.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:195) — LOCK:45/CBL-06; named verb-noun paragraphs `VALIDATE-ESCROW/CANCEL/COMPLETE/RECYCLE` — CBL-20.
- `IF ESCROW-DATUM IS NOT OMITTED` (:202) — LOCK:47 locked omission guard.
- `CALL "tx-valid-from" RETURNING WS-NOW` (:203) — FC05:70 verbatim spelling; documented-builtin CALL per CBL-25/LD-C4 (the LD-C4 ledger entry sanctions documented builtin spellings; CU-204 r1 dossier records the `tx-valid-from` registration and lowering read).
- `EVALUATE MATCHING REDEEMER … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` (:204-214) — CBL-15 (FC05:68-88 shape) applied to the redeemer; redeemer-subject matching and the nullary `WHEN CONSTR 2 ()` are accepted-W1 precedent (CU-005, CU-039, CU-204; CU-204 r1 dossier cites `parser.mly` `when_constr_arm` admitting empty binds plus Blaster fixtures).
- Word relationals `IS GREATER THAN` / `IS GREATER THAN OR EQUAL TO` (:227-234, :279, :298) — CBL-13; qualified access with `OF` throughout — CBL-12; no C-family operators.
- `SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS BENEFACTOR-PKH OF ESCROW-DATUM` (:242-243, :248-250) — FC03:54 CONTAINS membership idiom transferred to the locked `SIGNATORY … OCCURS DYNAMIC` declaration (LOCK:20-22).
- `VALIDATE SIGNATURE OF … USING TX-INFO OF SCRIPT-CONTEXT` (:275-276, :292-293) — LOCK:48-49/CBL-17 verbatim shape.
- `COMPUTE WS-RECYCLE-AT = CREATED-AT OF ESCROW-DATUM + 31536000000` (:296-297) — grammar-attested (`docs/CABOL - Formal Grammar Specification.md` COMPUTE production, per the CU-039 r1 dossier's :143 cite) and the accepted CU-039 shape (`COMPUTE WS-READY-AT = WAIT-TIME OF VAULT-DATUM + LOCK-TIME OF VAULT-DATUM`, CU-039 `.cabol:147-149`).
- Every failure path `REJECT BECAUSE "<distinct literal>"` (:212-213, :217, :244-256, :265-269, :283-286, :301); arms and the main paragraph end in `ACCEPT` (:215, :299) — CBL-07.
- Two disclosed compositions without a single exemplar (LIMITATIONS :35 lane uncertainties), each a join of sanctioned parts and neither an invented form: (i) `WS-TREASURY-PKH PIC X(28) USAGE PAYMENT-KEY-HASH VALUE x"…"` in WORKING-STORAGE (:136-138) = FC05:41-42 WS hex-VALUE ⨯ LOCK:21 typed PKH usage — and here the source pins a concrete const, so CBL-30(3)'s SPACES placeholder would be the *less* faithful spelling; (ii) COMPUTE over a `POSIX-TIME` datum field into `PIC S9(18) COMP-5` (CU-039-anchored).

## Class 3 — Idiomaticity (quality): PASS

Reads like the campaign's locked-surface exemplars: LOCK-shaped LINKAGE, FC05-shaped per-arm bind targets (`WS-BIND-CANCEL`/`WS-BIND-COMPLETE`, :140-148, after FC05:43-53), a long provenance/policy banner documenting datum/redeemer Constr layouts (FC05:6-32 precedent), numbered trace markers as comments (CU-208 precedent), distinct upper-case reason literals, `WS-` scratch prefixed and `PIC S9(18) USAGE COMP-5` for times (:130-132) per CBL-21/CBL-22, `PIC X(28)`/`PIC X(32)` byte widths per LOCK. The unreachable-by-construction trailing `ACCEPT` (:215) mirrors CBL-07's "ACCEPT last" posture and is harmless. No non-idiomatic-but-legal constructs found; nothing to cite against CBL-01..CBL-30.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md / banner claim was audited against reality:

- SOURCE.md row id CC-0210, "Helios escrow", Escrow, Spending — match `catalogue/tables/contract_catalogue.jsonl` CC-0210 and `waves/W2-selection.md:88` (CU-210, BSD-3-Clause).
- SOURCE.md repo/pin/path/sha256 — match `manifest/repositories.jsonl` (GH-0087) and `manifest/contract-files.jsonl` CF-0013492 (commit `e037ac7e…`, path, sha256 `446be0e8…`), plus my own shasum runs (SHA256SUMS).
- SOURCE.md "Provenance verified by lane: yes" (cabol) — the underlying provenance data independently re-verified by me; claim stands.
- Banner source-line cites (:5-14 datum, :21-30 redeemer, :32-39 constants, :41-49 fee fn, :67-134 main, :70 now, :72 oneYear, :79-82 find, :84/:86-105 cancel legs, :118/:120/:122/:125 complete legs, :129/:131 recycle) — each checked against the source bytes; all accurate.
- Banner "constructor indices confirmed by the repo's own output/redeemers/*.json" — TRUE (read this session: 0/1/2).
- LIMITATIONS lane uncertainty "The repo's output/datums/example-datum.json shows a stale 6-field datum; the pinned .hl declares 8 fields and the artifact follows the pinned source" — TRUE (parsed the JSON this session: constructor 0, 6 fields; the .hl declares 8; following the pinned source is correct).
- Banner/LIMITATIONS "The repo pins no @hyperionbt/helios version (imported only by utils/helios.js; absent from package.json and yarn.lock — verified)" — TRUE (`grep hyperionbt`: only `utils/helios.js:1`; package.json/yarn.lock carry `@helios-lang/*` packages, no `@hyperionbt/helios`).
- Banner Helios-IR claims (TimeRange::new inclusive-inclusive; Int `/` → divideInteger ⇒ 3/100 = 0; `.start` raw extraction erroring on infinite bounds; find → "not found") — all four verified this session in the cited GH-0063 vendored bundle (`helios.js:27496-27508`, `:24984-24992`, `:27673-27676`, `:24575-24583`). The fee-arm conclusion (else-branch fee 0) is correct and is disclosed as a quirk, not silently "fixed".
- "paymentTokens … never read by the policy" — TRUE (source occurrences limited to :9 comment and :13 declaration).
- Net-relation sentences (banner :100-110; LIMITATIONS :26-29) — verified true at the artifact bytes (class 1).
- No overstated fidelity, no missing limitations (every inexpressible leg I identified has an entry), no fake verification data (class 6 reproduction byte-identical).

Two non-blocking observations (record accuracy; controller-owned companions/route quality; neither meets a class-4 trigger and neither affects any acceptance-relevant artifact content):

- **O-1.** Date labels: artifact header `* date: 2026-09-24` / `DATE-WRITTEN. "2026-09-24"` (lane authoring date; the CU-2xx cabol header census this session shows the accepted wave spread 2026-09-22..24) vs SOURCE.md "Translation date: 2026-09-26" and VERIFICATION.md "date: 2026-09-26 (W2 authoring gate)" (controller assembly/gate date; authoring commit 908fdbacc is dated 2026-09-26). Immaterial terminological looseness in the controller-assembled companion; same pattern recorded as O-2 in the sibling CU-210 × adabasic r1 dossier.
- **O-2.** The pre-lock route's diagnostic location `2:9` points at the banner comment line `* corpus-row: CC-0210`, not at the first `USAGE PAYMENT-KEY-HASH` occurrence (:137) — a route location-reporting quirk. VERIFICATION.md transcribed the route output faithfully and I reproduced it byte-identically; noted for the controller's parser-quality list, not an artifact defect.

## Class 5 — License/provenance (blocking): PASS

- Artifact header (:1-12) carries the full A1 set: unit-id, corpus-row, source-repo, source-commit (pin), source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer.
- Header values verified: row CC-0210 ✓ (catalogue), repo/pin/path/sha256 ✓ (manifest + own shasum), license BSD-3-Clause ✓ (repo `LICENSE` read this session: "Copyright 2023 Piotr Napierala" + the three-condition BSD text; W2-selection.md:88 agrees), base commit ✓ (`2c2700dcc…`), lane `w2-cu-0210-cabol` ✓ (unit-based `wave-<unit-slug>-cabol` convention, CBL-30(2)), `reviewer: queued (a senior review is pending)` ✓ correct for a first review round (CBL-30(1)).
- SOURCE.md carries the same provenance fields plus per-language artifact rows; the cabol row (:23-27) names this artifact and purpose spending.
- No GPL/AGPL; no license-hygiene escalation needed (A8).

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md (:17-21) records command (`dune exec cabol -- parse <artifact>`, executed via `_build/install/default/bin/cabol`), exit 1, mechanical state parse-rejected-route-prelock, and the first diagnostic line.
- I reproduced the gate this session with the exact command named in the ask, from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  $ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.cabol
  examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.cabol:2:9: Unknown usage type: PAYMENT-KEY-HASH

     2 |       * corpus-row: CC-0210
       |         ^

  EXIT: 1
  ```
  Byte-identical to VERIFICATION.md :21 (same file:line:col, same message, same caret snippet; see O-2 on the location quirk). Run against the pre-installed binary in the current worktree; no build performed, per instructions.
- **A6 determination — confirmed (true):** (a) every locked-surface form the artifact uses is authority-sanctioned (class 2 itemization; the rejecting form family — typed `USAGE PAYMENT-KEY-HASH` / tagged positional LINKAGE — is LOCK's own spelling, and the style guide records that the pre-lock route rejects the locked fixture itself at base `2c2700dcc`: `sections/cabol.md` A6 caveat, LOCK exit 1); (b) the parse failure is reproduced and logged. Per rubric §5 the artifact stands accepted-pending-route; nothing may be weakened to satisfy the pre-lock route.

## Checks run (this session)

1. `shasum -a 256` on the artifact → `19f5d15e…a98d56` — matches the ask's expected value.
2. `shasum -a 256` corpus source `EscrowContract.hl` → `446be0e8…ca01f65` — matches header :6 / SOURCE.md :9 / manifest CF-0013492.
3. `shasum -a 256` locked fixture `test/family/locked_fc01/family_vesting_claim.cabol` → `e04afa5e…e379e3c` — matches the style-guide pin; fixture read in full.
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic reproduced byte-identical (class 6 block).
5. Read in full: artifact (305 lines), corpus source (135 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/cabol.md` (CBL-01..CBL-30), LOCK fixture, FC05 `ref.cabol` (EVALUATE MATCHING / CALL tx-valid-from / WS hex-VALUE), FC03:40-70 (CONTAINS idiom), CU-039 `.cabol:135-160` (COMPUTE precedent), sibling dossier `reviews/w2-r1/CU-210-helios-escrow-adabasic/REVIEW.md` (format convention).
6. Corpus-repo checks (read-only): `output/redeemers/{Cancel,Complete,Recycle}.json` → constructors 0/1/2; `output/datums/example-datum.json` parsed → constructor 0, 6 fields; `grep -rn hyperionbt package.json yarn.lock utils/` → only `utils/helios.js:1`; `LICENSE` read → BSD-3-Clause; `grep -n paymentTokens EscrowContract.hl` → :9 (comment), :13 (declaration) only.
7. GH-0063 vendored-bundle checks (`extracted-contracts/GH-0063/src/helios.js`, 37 033 lines): `__helios__timerange__new` :27496-27508 (closed-closed), `__helios__timerange__contains` :27613 ff. (closed-flag-conditioned inclusivity), `__helios__int____div` :24984-24992 (divideInteger), `__helios__timerange__start` :27673-27676 (raw field extraction), `__helios__common__find` :24575-24583 (`error("not found")`).
8. Corpus catalogue/manifest cross-checks: `contract_catalogue.jsonl` CC-0210; `manifest/repositories.jsonl` GH-0087 (pin e037ac7e…); `manifest/contract-files.jsonl` CF-0013492 (path + sha256); `waves/W2-selection.md:88` (CU-210, BSD-3-Clause).
9. Precedent greps: `WHEN CONSTR n ()` and `EVALUATE MATCHING REDEEMER` across `examples/corpus-idiomatic/` (accepted W1 artifacts CU-005/CU-008/CU-039/CU-105/CU-138/CU-204 …); W1 r1 dossiers CU-039-cabol (COMPUTE sanction + grammar cite) and CU-204-cabol (nullary arms, tx-valid-from, tagged LINKAGE) — both ACCEPT.
10. `git log --format='%h %ad %s' --date=short -3 -- <artifact>` → authored in 908fdbacc (2026-09-26), grounds O-1.
11. Header convention census: `grep -h "^      \* date:" examples/corpus-idiomatic/cardano-2026-08-29/CU-2*/CU-2*.cabol | sort | uniq -c` → 2026-09-22 ×5, 2026-09-24 ×3 (wave spread); AUTHOR lane-token convention confirmed against W1 accepted headers (`W1-CU-0204-CABOL`, `W1-CU-0039-CABOL`).
12. Phase 8 authority spot check: `PHASE8-DESIGN-ACTIONS.html` carries LD-C4 (documented-builtin CALL registry); `tx-valid-from` sanction traced via FC05:70 + style-guide CBL-25 bullet (the style guide quotes the ledger entry).

## Not checked

- The sibling artifacts (.abas/.clog/.karda/.pascard) — separate reviews; only SOURCE.md's listing of them was noted.
- Helios semantics as pinned by the corpus's `repositories/HeliosLang/compiler` checkout (GH-0048, noted in the sibling adabasic dossier) — I verified against the GH-0063 vendored bundle the cabol lane actually cited; the two groundings agree on every claim load-bearing here.
- The route's behavior at a fresh build of base commit `2c2700dcc` — instructions forbid builds; the pre-installed binary at the current worktree reproduced VERIFICATION.md's recorded gate byte-identically, and the style guide pins the route's locked-fixture rejection at base.
- The translator's self-report — not in the repo, never requested or reconstructed (bias control, plan §9).

## Verdict

**ACCEPT** — zero blocking findings in all six classes; a6_confirmed **true** (accepted-pending-route). Observations O-1/O-2 are controller-owned record/route nits, recommended for correction at the next touch; they do not trigger a revise round.

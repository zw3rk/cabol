# Senior review — CU-164-plinth-plutarch-comparison-vesting-spend × CardaLog (W1 RE-REVIEW round 2, T-21/L-5, FINAL)

**VERDICT: ACCEPT** — **a6_confirmed: true**. All six mandatory round-1 corrections
plus the optional O-1 wording swap are applied **exactly** (verified by diffing the
revised artifact against the round-1 dossier's pinned bytes, §1); the code region
(lines 100-133) is untouched by the revise; and all six rubric classes re-score zero
blocking findings on my own independent re-derivation (§2-§7). Expected controller
disposition: **`accepted-pending-route`** (a6_confirmed true; route rejects the locked
surface at the campaign base commit — evidence, not a defect, reproduced and logged).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.clog` — 133 lines (`wc -l`), sha256 `5f19ac53eab2127b704f3f09a2efbf34caa87ee3c399992a9e015dc47fb5c6e4` (my own `shasum -a 256` run, §8 check 1) = the hash the review ask names = `coverage.jsonl:163` `artifact_sha256` = the `fccd5ef18` revise-commit blob (working tree matches the commit, `git diff fccd5ef18 -- <unit dir>` empty).
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the same directory, all read in full; every testable claim re-derived against primary evidence (§5, §8).
- **Corpus source of record:** row CC-0164, `seungheonoh/plinth-plutarch-comparison` @ `e21532661107f5d4feb380f9b1dcdf3ddb3b023f`, `src/Vesting/Contracts/Vesting.hs` (251 lines, read in full this session), sha256 `ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5` — verified by my own `shasum -a 256` run, equal to the ask's expected value, the artifact header :6, `SOURCE.md`:9, `units.jsonl` and `catalogue-map.jsonl` CC-0164 rows. Siblings read for the variant record and wire shapes: `src/Vesting/Types/VestingState.hs` (79 lines, sha256 `9d1a79aa…` my run) and `src/Vesting/Contracts/VestingPlinth.hs` (249 lines, sha256 `04bbf522…` my run). Corpus read and hashed only, never executed.

## Reviewer identity

- Model: GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`), the session model, fresh context — interim review provider per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04). Ask-given review date: 2026-09-22; workstation clock at review time: 2026-09-24 17:21 +0900 (`date` run, §8) — both disclosed as given/observed; the ask-side date is lagging, as it was in round 1.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= artifact header :9, `campaign.lock.json:campaign_base_commit`, my grep; HEAD at review time `fccd5ef18`, the W1 revise-round-1 commit).
- W1 RE-REVIEW round 2 (FINAL, plan T-21/L-5 ≤2-rounds law). Reviewer is not the author (plan I-6/L-5); round 1 was reviewed by qwen3.8-max (`reviews/w1-r1/…-cardalog/REVIEW.md`, verdict REVISE). The translator's self-report was not requested, not reconstructed, and not seen (plan §9 bias control); `SOURCE.md`/`LIMITATIONS.md` treated as controller-assembled claims under audit, credited only where independently re-verified.
- **Pre-existing dossier note:** this dossier path already held a `REVIEW.md` + `SHA256SUMS` (Sep 24 01:06, from the earlier mid-flight round-2 batch; sha256 `58ec8abe1a6ef026aa5d49c52f402ec9a8fc06d28c15cbf87190c443d4d3ee90` / `13761172b4135cbb186866d2b0d3ca65cf9897d43d8adbd2837c775f866b295d`). I performed my full independent evidence pass before seeing them and used none of their content as evidence; per the ask this dossier is my write target and they are superseded by this re-review. My verdict was formed solely from the checks in §8.
- Writes confined to this dossier (`REVIEW.md`, `SHA256SUMS`). No ledger, `src/`, `test/`, `examples/`, `Makefile`, or migration-dossier file modified; no `dune build`/`make` run; the only executable invoked was the pre-existing `_build/install/default/bin/cardalog` named by the ask.

## 1. Round-1 blocking corrections — applied exactly (verified first)

Round-1 pinned bytes: artifact sha256 `33701712f052df9669c5ff64ee91cdebd79e02fc4e17c7a1945af501aa270821` = `git cat-file -p fccd5ef18^:<artifact>` (my run). `git diff fccd5ef18^ fccd5ef18 -- <unit dir>` shows, for the cardalog scope, exactly:

| Round-1 correction | Applied evidence |
|---|---|
| 1 (F-2) `.clog:10` date → `2026-09-23` | diff hunk `-% date: 2026-09-22` / `+% date: 2026-09-23`; now consistent with `SOURCE.md`:12, `VERIFICATION.md`:3, `coverage.jsonl`:163 `"date": "2026-09-23"` ✓ |
| 2 (F-1) `.clog:11` lane → `w1-cu-164-cardalog` | diff hunk applied verbatim; equals `coverage.jsonl`:163 `"lane"` ✓ |
| 3 (F-3) `.clog:12` → `% reviewer: queued` | diff hunk applied verbatim (bare template literal, WORK-ORDER-TEMPLATE §7; CLG-19.1) ✓ |
| 4 (F-5a) `.clog:14` "Plinth" → "Plutarch" | diff hunk applied verbatim; and **true**: the pinned file imports `Plutarch.LedgerApi.V3`/`Plutarch.Prelude`/`Plutarch.Unsafe` (Vesting.hs:15-17) and is written in `Term s`/`plam`/`pfix`/`pelimList`; the Plinth twin is the separate `VestingPlinth.hs` (`-fplugin Plinth.Plugin` :6, exports `plinthVestingScript` :12-14); `VestingState.hs` labels the sides itself (:21 "Plinth: VestingDatum", :48 "Plutarch: PVestingDatum") ✓ |
| 5 (F-4) LIMITATIONS cardalog CLG-12 note | added at `LIMITATIONS.md`:48, wording = round-1 §8 item 5 verbatim, and `artifact:113-115` still points at the three directives (in-place edits, line count unchanged) ✓ |
| 6 (F-5b) LIMITATIONS cardalog Plinth-twin variant record | added at `LIMITATIONS.md`:51, wording = round-1 §8 item 6; the quoted W1-selection direction is real (`W1-selection.md`:67 "pick the Plutarch main source, record the Plinth twin as variant"); its "identical `linearVesting` formula and conjuncts" claim is **true per my own read** (formula: VestingPlinth.hs:150-155 ≡ Vesting.hs:143-153 incl. strict `<`/`>` edges and truncating `divide`; conjuncts: VestingPlinth.hs:187-209 ≡ Vesting.hs:198-247 — signature, declaredAmount==releaseAmount, ADA identity, full-release-or-one-datum-equal-output) ✓ |
| 7 (optional O-1) `.clog:60` "canonical or accepted" → "canonical or same-wave" | diff hunk applied; CU-039 is a W1 same-wave sibling (`W1-selection.md`:86 timelock-bearing list) ✓ |

The `.clog` diff contains **only** these five in-place comment-line edits (lines 10, 11, 12, 14, 60) — the module, directives, head, body, and every line ≥100 are byte-identical to the round-1-reviewed bytes; nothing was weakened to satisfy the pre-lock route (rubric §5). (Sibling files `.karda`/`.pascard`/`.cabol`/`LIMITATIONS.md` other sections also changed in this commit — those are the other lanes' round-1 corrections, outside this cardalog review's scope.)

## 2. Class 1 — Fidelity (blocking): **PASS**

Source→artifact trace re-derived from my full read of the pinned `Vesting.hs` (line numbers below are mine):

| Source construct | Artifact counterpart | Status |
|---|---|---|
| `PSpendingScript ownRef mDatum` :169 + `PDJust datumRaw` :171; `PDNothing -> perror` :250; non-Spending `-> perror` :251 | head `spending_script(_TxOutRef, just(vesting_datum(…)))` (.clog:128-130); mismatch = ordinary clause failure (header :40-44; CLG-03, LD-D1 "a solution accepts; no solution rejects", "a head mismatch is ordinary clause failure" — my Phase 8 extraction) | expressed ✓ |
| `PVestingDatum` fields beneficiary/startTimestamp/duration/amount (:178-188; declared VestingState.hs:51-56, Plinth twin :26-31) | `vesting_datum(Beneficiary, _StartTimestamp, _Duration, _Amount)` (.clog:129-130), source field order; positions schema-checked even where ignored (header :88-90) | expressed ✓ |
| Redeemer `PRelease declaredAmountData <- pmatchC redeemer` :209-210 (`Release Integer` VestingState.hs:42,70) | `_Redeemer` named ignore (.clog:127); decode gap recorded (`LIMITATIONS.md`:39; CLG-09/CLG-15: redeemer-pattern head unattested) | recorded gap ✓ |
| Signature `pmustBeSignedBy … # beneficiary` :198-199 (helper :115-121) | `tx_signer(TxInfo, Beneficiary)` (.clog:132; CLG-06) + `traversal_bound(tx_signer/2, signatories_of(1))` (.clog:107, used → no LD-D2 unused-bound error) | expressed ✓ |
| Own-input resolve + lovelace read `pfindOwnInput`/`pgetLovelaceAmount` (:203-208, :36-44, :52-64) | unexpressible; recorded (`LIMITATIONS.md`:40, tx_output/2 outputs-only pre-lock CLG-11 — FC05 `claim.clog:5` spelling confirmed by my read) | recorded gap ✓ |
| `released = totalAmount - contractAmount` :213; `releaseAmount = plinearVesting(…) - released` :214-220 | unexpressible (no mul/div/sub on surface); recorded (`LIMITATIONS.md`:41) | recorded gap ✓ |
| `plinearVesting` :143-153 (0 before start; full after start+duration; `pdiv # (total * (t-start)) # duration` between; strict `#<`/`#>`) | not rendered; header :33-36 restates it exactly incl. the strict edges and truncating division; recorded | recorded gap ✓ |
| ADA identity `beneAdaOut == declaredAmount + beneAdaIn - fee` (:221-222, :241-246; folds :67-99; credential test :46-50; fee :212) | unexpressible; recorded (`LIMITATIONS.md`:42-43) | recorded gaps ✓ |
| `checkContractOutput` full-release vs one-datum-equal-output (:223-238, helpers :101-113, :131-137) | unexpressible; recorded (`LIMITATIONS.md`:44); header :29-33 restates the branch correctly | recorded gap ✓ |
| `txEarliestTime = pgetEarliestTime validRange` :211, `_ -> 0` on non-finite bound :129 | no `tx_validity_start` goal added — correct: its only consumer is the gapped arithmetic (:211 → :214-220 only); disclosed with both rejection directions (header :71-75, :77-86; `LIMITATIONS.md`:45-47) | disclosed decision ✓ |
| `pfix`/`plistLength`/`punsafeCoerce` plumbing (:28-30, :128, :136, :174, :177) | host machinery, not policy; recorded (`LIMITATIONS.md`:50); no host-language code in the artifact (verified by read, A7) | recorded ✓ |
| Purpose never swapped (A9) | header :8 `purpose: spending` = `PSpendingScript` :169; `units.jsonl` row consistent | ✓ |

**Posture (CLG-17):** rung (b) fail-closed via clauseless `release_schedule_honoured/1` (.clog:113-115, 133). Net acceptance relation stated in both required places and verified accurate by me: header :77-79 ("stronger than the source — every context is rejected, including every context the source accepts") and `LIMITATIONS.md`:38; the sole clause is unsatisfiable because the carrier has no defining clauses (LD-D1 mechanism), and the source accepts a non-empty set — e.g. beneficiary-signed zero-release continuations with a datum-equal continuation output (header :79-86 records this class and the non-finite-bound class; I re-derived both from :143-153/:211-238: at `t <= start` with the full amount still held, `releaseAmount == 0` so `declaredAmount == 0` passes, and `checkContractOutput` takes the continuation branch). Both deviation classes recorded (`LIMITATIONS.md`:46-47). No silent simplification; no policy-bearing literal, branch, operator, or transition unaccounted for.

## 3. Class 2 — Surface legality (blocking): **PASS**

Form-by-form against the locked fixture (sha256 `a806be07…` my run = style-guide citation), Phase 8 authority, and style guide (A3 judged by sanction, not route acceptance, per the ask):

| Form (.clog line) | Sanction |
|---|---|
| Percent comments only; provenance block first (:1-98) | CLG-01 ✓ (no `/* */`, `#`, or q-style comments — grep clean) |
| Twelve header keys, exact order, consecutive (:1-12), `%` separator (:13) | WORK-ORDER-TEMPLATE §7 (read this session: "twelve keys … consecutive lines … same order") ✓ |
| `:- module(cu164_plinth_plutarch_comparison_vesting_spend, [vesting_release/1]).` wrapped :100-101 | CLG-02; module name = unit slug snake_case; multi-line compound term is ordinary Prolog layout; the `[` the route rejects is the fixture's own export-list spelling (fixture:1) |
| `:- use_module(cardano_plutus_v3).` / `:- use_module(vesting_datum_v1).` (:102-103) | fixture:2-3 verbatim ✓; unresolvable-product status recorded (`LIMITATIONS.md`:49; CLG-15 last row) |
| `:- plutus(v3).`, `:- export_validator(vesting_release/1).`, `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:105-107) | fixture:5-7 verbatim, order per CLG-02 ✓; bound used at :132 (LD-D2: unused bounds are located errors) |
| Nested schema head (:124-131) | CLG-03/CLG-04, fixture:10-17 shape ✓; `vesting_datum/4` arity = the contract's 4-field datum in source order — per-contract datum-module convention verified in accepted CU-041 (`vesting_datum/3`, CU-041 `.clog:49-55`) and CU-204 (`vesting_datum/3`, CU-204 `.clog:57-58,110`); key-hash beneficiary typed as payment key hash — identical statements verified at CU-041 `.clog:51-52` and CU-112 `.clog:32-34` |
| Named ignores `_Redeemer/_TxOutRef/_StartTimestamp/_Duration/_Amount`, each occurring once; policy-bearing `Beneficiary`/`TxInfo` bound | CLG-05, LD-D1 "underscore-prefixed ignored variables … do not bypass validation" ✓ |
| Body `tx_signer(TxInfo, Beneficiary), release_schedule_honoured(TxInfo).` (:132-133) | CLG-06 imported relation ✓; comma conjunction + final period ✓ |
| `:- predicate/1`, `:- argument/4` (`tx_info`,`in`), `:- determinism/2` (`semidet`) (:113-115) | LD-D3 verbatim shapes (my extraction: "Use Prolog-shaped directives … `det`, `semidet`, `multi`, `nondet` describe result count", with `:- predicate(…)`/`:- argument(…, 1, tx_info, in)`/`:- determinism(…, semidet)` examples); sanctioned for user-defined relations; CLG-12's required LIMITATIONS note now present (`LIMITATIONS.md`:48) — round-1 F-4 closed |
| No `->`, `;`, `!`, `once/findall/forall`, negation, cut, Mercury `::`/`is nondet`, dossier-draft or foreign-language forms, no embedded UPLC/host code | my greps over the file: zero code-region hits (all matches were `%` comment prose); A7 ✓ |

No invented syntax; no cross-language leakage. The route rejection stems from the locked fixture's own `[` export-list surface (fixture:1; HARNESS.md:74 baseline `1:33 invalid character '['`), not from any unsanctioned construct.

## 4. Class 3 — Idiomaticity (quality): **PASS, no findings**

Reads as the locked fixture extended by the accepted-sibling idiom I verified directly: fixture-verbatim directive skeleton; one clause; policy-descriptive lowercase names (`vesting_release/1`, `release_schedule_honoured/1` — CLG-14); uppercase meaningful variables; clauseless-carrier comment and directive block in the CU-154 house form (CU-154 `.clog:83-87,130-136` read); mapping-note header prose with source-line citations; percent-only comments; no teaching atoms (CLG-10 n/a — no deployment constants). Nothing warrants a rewrite suggestion.

## 5. Class 4 — Honesty (blocking): **PASS, no REJECT trigger**

Every testable claim re-derived (none credited as proof):

| Claim | My verification | Result |
|---|---|---|
| ~20 header/LIMITATIONS source-line citations | checked one-by-one against my full read of `Vesting.hs`/`VestingState.hs` (§2 table) | all accurate |
| "the only arithmetic in any canonical or same-wave cardalog artifact is CU-039's single infix +, CU-039 .clog:178" | my python census over 50 `.clog` files (examples/family/contracts + examples/corpus-idiomatic + test/family, comments stripped, arity indicators removed): exactly one hit — `CU-039…clog:178: From > WaitTime + LockTime.`; "same-wave" now correctly describes CU-039 (W1-selection.md:86) | true, including the round-1 O-1 wording fix |
| CU-041/CU-204 `vesting_datum_v1` per-contract convention; key-hash typing (CU-041/CU-112/CU-204) | read at CU-041 `.clog:49-55`, CU-204 `.clog:57-58,110`, CU-112 `.clog:32-34` | accurate |
| CU-154 precedents (rung-(b) carrier; mapping-note; no added time gate) | CU-154 `.clog:63-77` (mapping note), :83-87 (clauseless carrier), :130-136 (directives + body comment) | accurate |
| CU-017 reject-all precedent | CU-017 `.clog:36-38,52,59,72` (tag fact + leg with no clause) | accurate |
| "tx_output/2 is outputs-only and pre-lock" (CLG-11) | FC05 `claim.clog:5` `pred tx_output(payment_key_hash::out, integer::out) is nondet.` | accurate |
| HARNESS baseline / style-guide read-first item 1 | HARNESS.md:74 (cardalog check exit 1, `1:33 invalid character '['` on the locked fixture), :25 (route = `check`) | accurate |
| W1-selection variant direction | `W1-selection.md`:67 verbatim | accurate |
| New variant bullet "same policy — identical linearVesting formula and conjuncts" | my full read of `VestingPlinth.hs` (:150-155 formula; :187-209 conjuncts) vs `Vesting.hs` (:143-153; :198-247) | true |
| VERIFICATION.md cardalog block (:25-28 command, exit 1, `parse-rejected-route-prelock`, diagnostic `…clog:101:11-101:11: invalid character '['`) | **reproduced byte-identically** (§6, §8 check 4); 101:11 is exactly the `[` of `[vesting_release/1]` (line 101 = 10 spaces + `[…`) | not fake |
| "this lane ran no builds, parsers, or compilers — the controller verifies" | work-order law; VERIFICATION.md records the controller-run gate; consistent | consistent |
| LIMITATIONS completeness | every unexpressible leg of §2 has a bullet; both deviation classes recorded; net relation stated | no missing limitation |

Nothing fabricated, overstated, or concealed; the revise ran *against* the artifact's convenience (more disclosure). Class 4 passes.

## 6. Class 6 — Parse evidence (blocking): **PASS**; A6 determination

`VERIFICATION.md`:23-28 records the mechanical gate completely (command via `_build/install/default/bin/cardalog`, exit 1, state `parse-rejected-route-prelock`, first diagnostic line) and was regenerated after the revise (date line :3). My reproduction (§8 check 4):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.clog:101:11-101:11: invalid character '['
exit=1
```

Byte-identical to `VERIFICATION.md`:28 and `coverage.jsonl`:163. Binary freshness: symlink dated Sep 13 23:07; `find src/cardalog -name '*.ml' -newer _build/install/default/bin/cardalog` returned nothing → not stale; no build run (law respected).

**A6: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned by the locked fixture / Phase 8 authority / style guide (§3 table); the rejected `[` at 101:11 is the fixture's own export-list spelling, same diagnostic class as the fixture baseline (HARNESS.md:74). (b) The parse failure is reproduced by me and logged in VERIFICATION.md (and re-logged by the controller post-revise in coverage.jsonl with the identical diagnostic — the in-place comment edits did not move the span).

## 7. Class 5 — License/provenance (blocking): **PASS**

All twelve header keys verified: `unit-id` (= `units.jsonl`), `corpus-row: CC-0164` (= `catalogue-map.jsonl` row 164: "Plinth–Plutarch comparison — Vesting / spending", Vesting / timelock), `source-repo/-commit/-path` (= ask, `units.jsonl`, `catalogue-map.jsonl`, `SOURCE.md`), `source-sha256` (my run, §8 check 1), `license: BSD-3-Clause` — pinned `plinth-plutarch-paper-code.cabal:5` `license:       BSD-3-Clause` (my grep), no LICENSE file (`.corpus-provenance.json` `license_files: []`), and the license-gate failure is covered by the recorded user promotion ("PROMOTED 2026-09-23: explicit user license decision …" in both `units.jsonl` and `catalogue-map.jsonl` CC-0164 `reason`) — A8 satisfied; `purpose: spending` never swapped (A9); `base-commit` = `campaign.lock.json` (my grep); `date: 2026-09-23` (= SOURCE/VERIFICATION/coverage and the git timeline); `lane: w1-cu-164-cardalog` = `coverage.jsonl`:163 (F-1 closed).

**Reviewer field:** `% reviewer: queued` (.clog:12) is **correct as applied**. Round-1 correction 3 ordered exactly this literal; WORK-ORDER-TEMPLATE §7 mandates it; CLG-19.1/A11-A12 reserve filling the token to the controller after ACCEPT — the round-1-**accepted** adabasic sibling still carries bare `' reviewer: queued` in its header (`.abas:12`, my grep) with the reviewer identity recorded controller-side in `coverage.jsonl`:161 (`"reviewer": "qwen3.8-max/w1-r1/…"`). No reviewer id was self-filled. The ask's queued-plus-reviewer-id option describes the post-controller-fill state, which does not obtain here; nothing to correct.

## 8. Checks run (this session, in order)

1. `shasum -a 256`: artifact `.clog` → `5f19ac53…c6e4` (= ask = coverage.jsonl:163 = `fccd5ef18` blob); pinned `Vesting.hs` → `ed3a77b0…f038f5` (= ask/ledger/header); `VestingState.hs` → `9d1a79aa…`; `VestingPlinth.hs` → `04bbf522…`; locked fixture → `a806be07…22ff5` (= style guide); SOURCE/LIMITATIONS/VERIFICATION and the seven authority/rubric/harness/template/selection files (values in SHA256SUMS; SOURCE.md byte-identical to its round-1 pin `2e261bae…`).
2. Full reads: artifact `.clog` (133 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, pinned `Vesting.hs` (251 lines), `VestingState.hs` (79), `VestingPlinth.hs` (249), style guide `sections/cardalog.md` (CLG-01…CLG-19), locked fixture, REVIEW-RUBRIC.md, WORK-ORDER-TEMPLATE §7, W1-selection CU-164 rows; round-1 dossier REVIEW.md + SHA256SUMS.
3. Round-1 correction diff: `git log -- <artifact>`; `git cat-file -p fccd5ef18^:<artifact> | shasum -a 256` → `33701712…270821` (round-1 pin); `git cat-file -p fccd5ef18:<artifact> | shasum -a 256` → `5f19ac53…c6e4`; `git diff fccd5ef18^ fccd5ef18 -- <unit dir>` (corrections 1-7 identified, code region untouched); `git diff fccd5ef18 -- <unit dir>` empty (working tree = committed revise).
4. **Parse gate (the ask's named check):** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.clog` from `/Users/angerman/Projects/zw3rk/cabol` → diagnostic `…clog:101:11-101:11: invalid character '['`, `exit=1` — byte-identical to VERIFICATION.md:28. Staleness probe: `ls -la` (symlink Sep 13 23:07) + `find src/cardalog -name '*.ml' -newer …` (empty). No build run.
5. Forbidden/foreign-form greps over the artifact (non-comment `->`, `;`, `!`, once/findall/forall/negation, Mercury `::`/`is det|nondet`, pre-lock `member(`/`:- context(`, BASIC/COBOL/PasCard/q leakage): zero code-region hits (first grep pass had a malformed regex and printed comment-prose matches; superseded by the python census — the code region is clean).
6. Arithmetic census (python, 50 `.clog` files, `%`-comments stripped, `pred/arity` indicators removed): exactly one hit `CU-039…clog:178 From > WaitTime + LockTime.` (two earlier shell grep attempts were malformed — `grep` option-parsing errors visible in my session — discarded; the python census is the recorded run).
7. Phase 8 authority read via python text extraction (sha256 `454ed2ab…f9bf4`): LD-D1 body ("a solution accepts; no solution rejects"; "A head mismatch is ordinary clause failure"; ordinary-form list; underscore-ignored variables; bound semantics), LD-D2 ("Unknown, duplicate, unused, or contradictory bounds are located errors"), LD-D3 directive block (`:- predicate/1`, `:- argument/4`, `:- determinism/2` examples with `tx_info`/`in`/`semidet`; "Do not import Mercury declaration syntax"), CardaLog LOCKED fixture commentary.
8. Ledger reads (read-only): `units.jsonl` line 148 + `catalogue-map.jsonl` line 164 (CC-0164 rows incl. license-promotion reason), `coverage.jsonl` lines 161-165 (cardalog row 163: sha/lane/date/diagnostic/parse_state match), `campaign.lock.json` base commit, HARNESS.md :25/:74, `.corpus-provenance.json` (license_files: []), `plinth-plutarch-paper-code.cabal:5`.
9. Precedent spot-checks: CU-041 `.clog:45-58,74-78`; CU-112 `.clog:30-40`; CU-204 `.clog:57-58,69,110`; CU-154 `.clog:63-77,83-87,130-136`; CU-017 `.clog:36-38,52,59,72`; FC05 `claim.clog:1-8`.
10. Reviewer-field convention: adabasic sibling header `.abas:12` (bare `queued` post-ACCEPT) vs coverage.jsonl:161 (reviewer id controller-side).
11. Pre-existing dossier provenance: `shasum -a 256` of the Sep 24 01:06 REVIEW.md/SHA256SUMS before overwrite (values in §Reviewer identity); `date`; `git rev-parse HEAD` → `fccd5ef18`.

## 9. What I did NOT check

- No `dune build`/`make`/tests (ask prohibition); the route binary was used as-found with an mtime staleness probe only — I did not verify it corresponds to base-commit sources beyond that probe.
- No execution of corpus code (law); the Plinth twin was read in full for the variant-policy comparison only.
- The other four CU-164 language artifacts' translation substance (outside this cardalog review; their headers/LIMITATIONS sections touched this review only via the shared unit files and the lane/date census).
- CU-039's current `coverage.jsonl` state field (my single-line JSON grep pattern returned nothing; its W1 same-wave membership is evidenced by `W1-selection.md`:86 instead).
- Upstream GitHub state (no network fetch); provenance verified against the local pinned snapshot only.
- `cardalog plan`/`compile` behavior on the locked surface (route speaks pre-lock; nothing further to learn without a build).
- review-log.jsonl / STATUS.md / coverage updates — controller-owned (A11/A12); I wrote only inside this dossier.

## 10. Findings summary

Blocking findings: **none** in any of the six classes. Advisory notes (no action required for acceptance):

- **A (provenance):** a prior round-2 REVIEW.md/SHA256SUMS existed in this dossier path (Sep 24 01:06 batch); superseded by this re-review; original hashes recorded in §Reviewer identity and SHA256SUMS.
- **B (controller-side, pre-existing):** `SOURCE.md`:38 (karda section) still reads "the pinned source is the Plinth mkVestingValidator under PSpendingScript" — the same self-contradiction round 1 flagged as O-3; SOURCE.md was not part of the cardalog correction list and was not revised. Cosmetic, controller-owned, does not affect this artifact's verdict.
- **C (unit-level, already flagged by the karda lane):** the unit's languages state different net acceptance relations (cardalog/cabol/karda reject-all vs pascard guarded-accept); recorded in the unit's own LIMITATIONS for controller reconciliation at the wave gate.

**VERDICT: ACCEPT** (final round; ≤2-rounds law satisfied — round 1 REVISE, corrections verified applied, this round ACCEPT). **a6_confirmed: true.** Expected controller disposition: **accepted-pending-route**; coverage/review-log updates are controller-owned.

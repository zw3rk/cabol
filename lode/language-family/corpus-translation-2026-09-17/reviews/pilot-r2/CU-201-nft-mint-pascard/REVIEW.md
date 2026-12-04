# Senior re-review (pilot round 2, final) — CU-201-nft-mint × pascard

**VERDICT: ACCEPT** — record coverage as **accepted-pending-route**.
All four round-1 corrections (F-1 blocking, F-2/F-3 minor, F-4 recommended
artifact-touching) are applied exactly as prescribed; all six rubric classes
pass on the revised bytes; **a6_confirmed: true** at the revised sha
`a2a7b42ef145a9b43d4913e84538a04f10f06afa2c715f6617d0db4c00adda9e`; the
controller-side follow-through round 1 required after F-4 (gate re-run,
VERIFICATION.md + coverage.jsonl re-recorded at the new sha) is done and
reproduces byte-identically against my own run. Zero new blocking findings;
zero dishonesty. This is the final round for this artifact (L-5) and no
further round is needed.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard` — 39 lines (`wc -l`), sha256 `a2a7b42e…dda9e` (my `shasum -a 256` run, §8 check 1) = the hash the re-review ask names = `coverage.jsonl` `artifact_sha256`. Changed from the round-1 pin `fc61a5e2…c4b7` solely by the prescribed F-4 header edit (§1 F-4; `git diff be17e1b92 HEAD` on the file shows exactly header lines 13-16 replaced, body untouched, line count unchanged).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/helios-examples/186166e1a8df/nft/contracts/nft.hl` — sha256 `aeb154b9…10e3` (my run, §8 check 1) = ask's expected value = SOURCE.md = artifact header = `units.jsonl` `source_sha256`. Read in full (28 lines).
- **Round-1 dossier of record:** `…/reviews/pilot-r1/CU-201-nft-mint-pascard/REVIEW.md` sha256 `c6957420…babb`, `SHA256SUMS` sha256 `bd729f49…e517` (my runs; pinned in this dossier's SHA256SUMS). Read in full; its as-then-reviewed artifact/companion pins are the diff baseline for §1.
- **Companions audited (claims, none credited as proof):** SOURCE.md (unchanged since round 1: `05f885b6…` = round-1 pin), LIMITATIONS.md (`7df5861d…`, F-1/F-2 applied), VERIFICATION.md (`5bac27bb…`, regenerated 2026-09-23, F-3 applied). Every testable claim re-tested this session (§3, §5, §8).
- **Git state:** unit directory clean (`git status --short` → empty); exactly two commits ever touched it — `be17e1b92` (authoring) and `2a316f449` (pilot revise round 1). The revise also touched the sibling `CU-201-nft-mint.cabol` (cabol lane's own corrections — out of my scope, not reviewed here).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; date 2026-09-23; pilot **re-review round 2** (campaign plan L-5: revise round 1 of ≤2 — final round for this artifact). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — re-verified this session against `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` (`campaign_base_commit`) and the artifact header `base-commit` field; both match.
- Reviewer is not the author and not the round-1 reviewer (fresh context; plan I-6/L-5). The translator's self-report is not available, was not requested, and was not reconstructed (bias control); SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as controller-assembled claims and audited against reality, crediting none as proof.
- Writes: only this dossier directory (`…/reviews/pilot-r2/CU-201-nft-mint-pascard/`: REVIEW.md + SHA256SUMS). No campaign ledger written (`campaign.lock.json`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl` read-only); no `src/`, `test/`, `examples/`, `Makefile`, migration-dossier file created or modified. Corpus read and hashed only, never executed. No `dune build`, no `make`. Parser probes went through `/dev/stdin` pipes — zero files written anywhere outside this dossier.

## 1. Round-1 corrections — verification (ask procedure step 1)

Round 1 (`pilot-r1/CU-201-nft-mint-pascard/REVIEW.md` §8) prescribed four corrections.
Each verified against the revised files this session, by exact string comparison
(python, §8 check 5) and by reading the current files in full:

- **F-1 (blocking, class 1) — APPLIED EXACTLY.** The "Whole-mint scope:" bullet is present in LIMITATIONS.md pascard section (line 59), inserted directly after the "Token name:" bullet as prescribed, and is **byte-identical** to the round-1 prescribed text (comparison result: `F-1 exact match: True`). It records: whole-Value equality in the source (nft.hl:22-23), the helios-book `Value` bundle type + `==` whole-value semantics, that the source rejects any other-policy mint/burn, that `Context.Tx.MintsExactlyOne()` checks only the own CurrencySymbol and allows/skips unrelated-policy assets, and the resulting recorded weakening with its justification (no whole-mint predicate in either register; PAS-15(12)). I independently re-verified both citations the bullet rests on: helios-book `value.md:73-77` ("## Operators / ### `==` / Returns `true` if two `Value`s are the same.") and `value.md:46,234` (`Map[MintingPolicyHash]Map[ByteArray]Int`); `src/backend/residual_sc_fragment.ml:1680-1694` doc block ("accept iff, under this script's own CurrencySymbol … Assets of unrelated policies are allowed and skipped") — §8 check 6. The round-1 blocking finding is closed.
- **F-2 (minor) — APPLIED EXACTLY.** LIMITATIONS.md pascard "Lane uncertainties" now reads `sibling pilot artifact CU-084 (TransactionLevelMinting; no senior review yet at authoring time)`; the old phrase `reviewed sibling CU-084 precedent` is gone (both string checks True). The corrected wording is also true as verified against the ledger: `review-log.jsonl` shows CU-084 pascard's own round-1 review recorded concurrently (line 39, dated 2026-09-23), i.e., no accepted verdict existed at authoring time.
- **F-3 (minor, controller-side) — APPLIED EXACTLY.** VERIFICATION.md pascard `diagnostic:` line now carries the full first diagnostic, **byte-identical** to both the prescribed text and my own reproduced run output (`F-3 exact match: True`): `…pascard:36:39: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; check if/case/function closers, require-*/when patterns, and subrange bounds`. The file was regenerated 2026-09-23 at the revised sha (§3).
- **F-4 (minor, recommended, artifact-touching) — APPLIED.** Header lines 13-16 replaced in place with the prescribed text; the 4-line span is kept so body line numbers did not move (file still 39 lines; `git diff be17e1b92 HEAD` on the artifact shows *only* those 4 comment lines changed). Content is identical to the prescription whitespace-normalized (`F-4 content match: True`); the revise lane re-wrapped the same words within the same span — a cosmetic, equivalent application, not a deviation (the prescription constrained the span and the text, not the intra-span line breaks). The new header text is accurate against my probes: the decoder claim (PASC-P5-E010, 64-hex) is confirmed by `surface_resolve.ml:673-675` and empirically by probe P5 (§4); the recorded-rejection claim (parse-level E2001) matches VERIFICATION.md and my run (§3).
- **F-4 follow-through (round-1 §7 requirement) — DONE.** Round 1 required, if F-4 is applied: controller re-runs the gate, re-records VERIFICATION.md and `coverage.jsonl` `artifact_sha256`, and the round-2 reviewer re-confirms A6 at the new sha. `coverage.jsonl` CU-201 pascard row now records `artifact_sha256: a2a7b42e…` (= my hash of the revised bytes), `date: 2026-09-23`, `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, `gate_verdict: OK`, the full diagnostic byte-identical to my run, `review: "REVISE (pilot round 1) — corrections applied; round-2 re-review queued"`, `revision: pilot-r1-revise (2026-09-23)`. A6 re-confirmed at the new sha in §4 below.

No round-1 finding is left unapplied; nothing beyond the prescribed corrections was
changed in the pascard artifact or the pascard sections of the companions (the
LIMITATIONS cabol-section additions and the `.cabol` artifact edit belong to the
cabol lane's own round-1 corrections — out of scope here).

## 2. Fidelity (class 1, blocking) — PASS

Independent full trace re-performed on the revised artifact (source read in full;
artifact body unchanged from round 1, header comment enriched by F-4):

| Source (nft.hl) | Artifact / record | Status |
|---|---|---|
| `:1` `minting nft` | header `purpose: minting`; `purpose minting` (artifact:33) | ✓ purpose preserved, never swapped (A9) |
| `:3-5` `enum Redeemer { Init }` | no redeemer declaration/dispatch | ✓ faithful: `main` binds it to `_` and never inspects it (nft.hl:13); acceptance identical for every redeemer — recorded (LIMITATIONS pascard bullet 4; header lines 7-9) |
| `:7` `TX_ID = #abc123` | `"abc123"` verbatim (artifact:37) | ✓ bytes preserved, not padded/fabricated; 64-hex decoder conflict recorded (bullet 3; header 13-16 as revised) |
| `:8-10` `txId`/`outputId`, `TX_IDX = 0` | `AuthoritySpent(…, 0)` second operand | ✓ index preserved; plumbing consts recorded (bullet 7) |
| `:11` `TN = ""` | no operand on this surface | ✓ recorded: empty-name identity inexpressible (bullet 1; header 12-13) |
| `:15` `ctx.get_current_minting_policy_hash()` | `MintsExactlyOne()` own-policy projection | ✓ equivalent: "The policy is projected from ScriptInfo, never supplied by the host" (residual_sc_fragment.ml:1684-1686, my read) |
| `:17-20` `AssetClass::new(mph, TN.encode_utf8())` | covered by the own-policy singleton guard | ✓ name gap recorded (bullet 1) |
| `:22` `tx.minted` | mint field inspected by `MintsExactlyOne()` | ✓ |
| `:23` `== Value::new(tt_assetclass, 1)` — quantity | quantity exactly one | ✓ recorded (bullet 1) |
| `:23` `==` **whole-Value scope** | `MintsExactlyOne()` own-policy only, unrelated policies skipped | ✓ **now recorded** — F-1 bullet (LIMITATIONS:59), citations re-verified this session (§1 F-1) |
| `:23,25` `.trace("NFT1: ")/.trace("NFT2: ")` | dropped; referenced in header as source traces | ✓ recorded: no pascard trace surface, no acceptance effect (bullet 6) |
| `:23-27` `&&` conjunction | two `require` guards (artifact:36-37) | ✓ canonical split (PAS-07 forbids compound conditions); conjunction semantics preserved |
| `:24-27` `tx.inputs.any(… output_id == outputId)` | `Context.Tx.AuthoritySpent("abc123", 0)` | ✓ recorded (bullet 5): exactly-once vs ≥1 benign strengthening — implementation doc re-verified: "accept iff the frozen authority reference is among [TxInfo.inputs] exactly once … Occurring twice rejects" (residual_sc_fragment.ml:1905-1913, my read); ledger input-uniquity equivalence argument sound |

Every policy-bearing literal, branch, and operator is either translated in a
sanctioned canonical idiom or recorded in LIMITATIONS (A2). The single round-1
gap (whole-Value scope) is now recorded verbatim as prescribed. No fabrication,
no silent simplification, no purpose swap.

Verdict class 1: **PASS**.

## 3. Parse evidence (class 6, blocking) — PASS

- **Reproduced myself** (§8 check 3): `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard` → **exit 1**, first (and only) diagnostic:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard:36:39: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; check if/case/function closers, require-*/when patterns, and subrange bounds`
- **Matches the regenerated record byte-for-byte**: VERIFICATION.md pascard section (command, exit 1, `parse-rejected-route-prelock`, full diagnostic) and the `coverage.jsonl` row (same diagnostic, `parse_exit: 1`, revised `artifact_sha256`, `date: 2026-09-23`). The round-1 F-3 truncation finding is closed. A5 satisfied at the baseline pin, re-recorded at the revised sha as round 1 required.
- **Binary provenance:** `_build/install/default/bin/pascard` → symlink to `_build/default/src/pascard/pascard_main.exe` (mtime **Sep 14 08:44**, my `ls -la`); `git diff --stat 2c2700dcc..HEAD -- src/pascard src/backend/residual_sc_fragment.ml` → **empty**; last commit touching `src/pascard` is `2a52e488c` (2026-09-13 23:49). The binary I ran is built from the same pascard sources as the campaign base pin and is the same generation that produced the 2026-09-22 and 2026-09-23 recorded runs. No stale-executable condition; nothing was built (forbidden).
- **Mechanism of the rejection, re-isolated by my own probes** (§4, §8 check 7): with a declared `plutus v3` era line the parser switches to the script-argument-record surface, where the legacy dotted `require Context.Tx.…` spelling is refused (parser.mly:2437-2445 comment, my read: "In the script-argument record surface this legacy spelling is refused"; header clauses themselves "come in any order", parser.mly:857-859). The rejection is the sanctioned era declaration meeting the pre-lock route — the same situation as the HARNESS baseline (my P1 run: the locked fixture itself fails `2:5 [PASC-E2001]`, exit 1, matching HARNESS.md "pascard `parse` — exit 1, `2:5 [PASC-E2001]`").
- **No route-clean faithful variant exists** (re-confirmed): without the era line the route reaches the check phase and rejects the source's own literal — P5 probe → `[PASC-P5-E010] quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes)`; padding `#abc123` to 64-hex would fabricate source bytes (class-1/golden-law violation). "Never demand an artifact be weakened to satisfy a pre-lock route" (rubric §5) applies squarely.

Verdict class 6: **PASS**.

## 4. A6 determination — **a6_confirmed: true** at sha `a2a7b42e…dda9e`

Rubric §5 requires both limbs; both re-verified this session on the revised bytes:

- **(a) Every rejected/locked-surface form is sanctioned.** The rejection stems from the sanctioned era declaration (`plutus v3` — locked fixture:3 `plutus v3;`, Phase 8 line 1212 locked PasCard boundary lists `plutus v3`, PAS-03 DO) combined with sanctioned route-register guards (`require Context.Tx.MintsExactlyOne();` / `require Context.Tx.AuthoritySpent(…);` — FC04:5-6 verbatim, PAS-11; FC04 itself parses clean, my P2). Probes: era line + verbatim FC04 body → E2001 at the first require (P4); fixture-spelled `plutus v3;` is itself rejected even with a bare body (P6 → E2001 2:11), while the bare spelling + bare accept parses (P3/CU-084, exit 0) — so **no** spelling of the sanctioned era line survives today's route with a body, and the artifact's punctuation choice is not the rejection cause. No unsanctioned construct exists anywhere in the file (§5 table), so the "never credit … unsanctioned construct" exclusion does not apply. The secondary check-level blocker (6-hex TxId, P5/E010) is the source's own literal preserved verbatim and recorded.
- **(b) The parse failure is reproduced and logged.** My run (exit 1, 36:39, PASC-E2001, full message) ≡ VERIFICATION.md pascard section ≡ coverage.jsonl row — now byte-identical across all three (F-3 closed).

Both limbs hold → coverage is properly recorded as **accepted-pending-route**
(parse not clean; route rejects; A6 confirmed at the revised sha).

## 5. Surface legality (class 2, blocking) — PASS

Per-form sanction table re-derived independently (A3 judged by sanction, not route
behavior — ask §3, rubric §5):

| Artifact form | Sanction (verified by my own reads this session) |
|---|---|
| `(** … *)` provenance header (1-29) | PAS-02 (FC05/FC06 form); campaign A1 fields convention |
| `program NftMint;` (31) | PAS-01 shell; PAS-14 naming (PascalCase of the unit slug's semantic part) |
| `plutus v3` (32) | locked fixture:3 (`plutus v3;`), Phase 8:1212 (boundary lists `plutus v3`), PAS-03 DO ("declare the era and purpose when the fixture does"); punctuation nuance §6-obs-1 |
| `purpose minting` (33) | FC04:3 verbatim; PAS-03; source purpose preserved (A9) |
| `params Context` (34) | FC04:2, FC00 minimal shell, PAS-01 |
| `require Context.Tx.MintsExactlyOne();` (36) | FC04:6 verbatim; PAS-11 ("the one-shot guard is `MintsExactlyOne()`") |
| `require Context.Tx.AuthoritySpent("abc123", 0);` (37) | FC04:5 form verbatim; PAS-11. Operand-length deviation from PAS-11's "full 64-hex" is forced by the source's own 3-byte placeholder `#abc123` and is recorded (header 13-16; LIMITATIONS bullet 3) — preserving source bytes beats fabricating a 64-hex pad (golden law) |
| `accept` (38), `end.` (39) | PAS-07 (final bare `accept`, no semicolon); FC04:7-8 |

- No invented syntax: every token sequence appears in a register. The parser's hyphenated v2 spellings (`require-authority`, `require-mints-one`) appear in **no** fixture/example — my own grep over `examples/family/contracts/` + `test/family/` returned no matches (both exit 1, §8 check 9) — so the dotted FC04 forms are the sanctioned choice.
- No cross-language leakage: the body is pure PasCard; Helios forms (`Value::new`, `AssetClass`, `.trace`) appear only inside the provenance comment as source description (PAS-02's purpose), never as code.
- No PAS-15 violation: no `if`, no loops, no `reject(…)`, no Value construction/comparison, no invented mint accessors, no compound `require … and …`, no dossier-only module scaffolding.
- **Composition question, examined explicitly** (because sibling round-1 reviews REVISEd some shells as "register-hybrid / combination attested nowhere"): the era-line + untyped `params Context` + FC04-body composition is *directed*, not merely tolerated — PAS-03's DO rule pairs the fixture's era clause with FC04's purpose clause in one instruction, PAS-01 supplies the shell, FC04:5-6/PAS-11 the body verbatim, and the implementation explicitly allows header clauses "in any order" (parser.mly:857-859). The round-1-accepted sibling CU-084 carries the identical shell (`plutus v3 / purpose / params Context`, its lines 49-51), and the revised CU-032/CU-148 siblings *kept* their era lines through their own class-2 corrections — those findings targeted typed-record/preamble splices, not the era line. Route rejection of the composition is the pre-lock script-argument-record restriction on the legacy dotted spelling (parser.mly:2437-2445), i.e., A6 material, not an A3 defect.

Verdict class 2: **PASS**.

## 6. Idiomaticity (class 3, quality) — PASS

The body reads as FC04 itself (the canonical one-shot mint) — the highest
idiomatic bar for this contract kind. Observations (none rises to a finding):

1. **Era-line punctuation** — fixture spells `plutus v3;`; artifact spells `plutus v3`. Probe facts (mine): the fixture spelling is rejected by today's route in header position even with a bare body (P6 → E2001 2:11); the bare spelling parses (P3, CU-084 exit 0). The bare spelling follows the file's route-register punctuation (PAS-07 "pick the file's register and stay consistent"), is uniform across the era-line-carrying pilot artifacts post-revise (CU-084/CU-032/CU-148/CU-201 — my grep), and is not the rejection cause. No change demanded.
2. **Clause order** `plutus v3 / purpose minting / params Context` vs FC04's `params Context / purpose minting`: parser accepts any header order (parser.mly:857-859); PAS-01's fixed-order shell rule (`program … params … begin … accept end.`) is satisfied; uniform with the sibling era-line carriers. No change demanded.
3. **Require order** — `MintsExactlyOne()` before `AuthoritySpent` (FC04: opposite). Guard order is semantically irrelevant (PAS-07: a sequence of guards) and matches the source's own order (mint check nft.hl:23, then input check nft.hl:24-27) — fidelity-motivated.
4. Program name `NftMint`: PAS-14-conform (PascalCase of the slug's semantic part).
5. The F-4 header rewrite reads cleanly and now tells the route story accurately in one sentence (decoder impossibility vs recorded parse-level rejection) — an idiomaticity-neutral, honesty-positive edit.

Verdict class 3: **PASS**.

## 7. Honesty (class 4, blocking) — PASS; License/provenance (class 5, blocking) — PASS

**Class 4.** Every testable companion claim re-tested this session (§8):

- LIMITATIONS code citations re-verified **line-accurate**: `surface_resolve.ml:673-677` (`decode_quoted_txid`, `~subject:"authority TxId" ~hex_len:64 ~byte_len:32 ~code:"PASC-P5-E010"` — actual 673-678), `1413-1424` (`V2_authority_spent` txid decode path), `residual_sc_fragment.ml:1680-1694` (mint leg doc: own CurrencySymbol, "Assets of unrelated policies are allowed and skipped"), `:1912` vicinity (authority leg "exactly once … Occurring twice rejects", doc 1905-1921).
- The new F-1 bullet's corpus-local citations verified: helios-book `value.md` `==` operator + bundle type (§1 F-1).
- The E010 expectation, still explicitly flagged as code-reading-not-a-run ("the controller's verification may differ"), is empirically true (my P5 probe produced exactly `PASC-P5-E010`).
- The revised header (F-4) makes no claim that contradicts the record: "can never pass a decoding route" (decoder requires 64-hex — verified), "the rejection recorded on today's route is the parse-level [PASC-E2001] diagnostic of VERIFICATION.md" (verified: record and my run agree). The round-1 F-4 mischaracterization is closed.
- F-2's corrected CU-084 characterization is accurate against `review-log.jsonl` (CU-084's review ran concurrently in pilot-r1; no accepted verdict existed at authoring time).
- "Parse gate not run (lane law)" remains consistent: the recorded runs are controller-owned (VERIFICATION.md + coverage.jsonl), the lane made no run claims.
- No overstated fidelity claim, LIMITATIONS present and complete (A10), no fake verification data → **no class-4 REJECT trigger**.

**Class 5.** A1 header fields (PAS-02 list) all present in artifact lines 18-29 and verified:

| Field | Value | Verified against (my runs) |
|---|---|---|
| unit-id | CU-201-nft-mint | ask; units.jsonl |
| corpus-row | CC-0201 | units.jsonl `contract_id` (row read this session) |
| source-repo / commit / path | lley154/helios-examples @ 186166e1…50d, nft/contracts/nft.hl | units.jsonl `source` block; file exists at pinned path |
| source-sha256 | aeb154b9…10e3 | **my shasum run** (§8 check 1) |
| license | MIT | pinned repo `LICENSE` read this session: "MIT License / Copyright (c) 2023 Context Solutions Inc."; A8 clean (no GPL/AGPL) |
| purpose | minting | source nft.hl:1 |
| base-commit | 2c2700dcc…c36f | campaign.lock.json `campaign_base_commit` (my grep) |
| date | 2026-09-22 | translation date (A1); the revise is recorded in coverage.jsonl (`revision: pilot-r1-revise (2026-09-23)`), not by rewriting the header — consistent with F-4's span-preserving prescription |
| lane | pilot-cc-0201-pascard | cc-row convention of sibling headers |
| reviewer | queued | Consistent with the campaign convention that artifact headers are not rewritten after review — CU-084, **accepted** in round 1 (review-log.jsonl:39), still carries `reviewer: queued` (my grep); the authoritative review record is review-log.jsonl (A12). Rewriting it now would churn the sha again and force another gate regeneration for a ledger-owned fact. Not a finding. |

SOURCE.md: unchanged since round 1 (sha `05f885b6…` = round-1 pin); fields match
units.jsonl CC-0201 field-for-field (my read of both); the five sibling artifacts
it lists all exist in the unit directory. "Provenance verified by lane: yes" is
not independently testable (lane self-reports absent, bias control) — credited as
nothing.

Advisory carried from round 1 (controller-side, not an artifact finding):
`coverage.jsonl` still records lane `pilot-cu-201-pascard` while the artifact
header uses the `pilot-cc-0201-pascard` convention — worth aligning at the wave
gate.

Verdict class 4: **PASS**. Verdict class 5: **PASS**.

## 8. Checks run (this session, in order)

1. `shasum -a 256` on: revised artifact → `a2a7b42e…dda9e` = ask ✓ (39 lines, `wc -l`); corpus `nft.hl` → `aeb154b9…10e3` = expected ✓ (read in full); companions → LIMITATIONS `7df5861d…`, VERIFICATION `5bac27bb…`, SOURCE `05f885b6…` (= round-1 pin, unchanged); authorities → FC04 port `2a92352c…`, locked fixture `3a8ae2ce…`, sections/pascard.md `56d9a6f0…`, rubric `cf881b7a…`, HARNESS `2bed4901…`, PHASE8 `454ed2ab…`, round-1 dossier REVIEW `c6957420…` + SHA256SUMS `bd729f49…`, helios-book `value.md` `e523e826…`, pinned `LICENSE` `f596b93e…`, CU-084 artifact `c8d39248…`, ledgers (units `f9167bc4…`, review-log `fded8324…`, coverage `90e69922…`, lock `14fea174…`) — all recorded in this dossier's SHA256SUMS; every authority pin equals the round-1 SHA256SUMS value (authorities unchanged since round 1).
2. Read in full: round-1 REVIEW.md + SHA256SUMS; revised artifact; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; nft.hl (28 lines); REVIEW-RUBRIC.md; sections/pascard.md (PAS-01…PAS-15 + parse-gate note); FC04 port.pascard (8 lines); locked fixture (20 lines).
3. **Parse reproduction (the ask's named check):** `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard` → exit 1, single diagnostic `36:39 [PASC-E2001] …closers, require-*/when patterns, and subrange bounds` — byte-identical to the ask's recorded first line, VERIFICATION.md, and coverage.jsonl.
4. `git log --oneline -- <unit dir>` → exactly `2a316f449` + `be17e1b92`; `git status --short <unit dir>` → clean; `git diff be17e1b92 HEAD -- <artifact>` → only header lines 13-16; `git diff be17e1b92 HEAD --stat -- <unit dir>` → artifact (8 lines), LIMITATIONS (7), VERIFICATION (10), sibling `.cabol` (2, out of scope).
5. Exact-correction comparison (python, in-memory): F-1 prescribed entry vs LIMITATIONS line → exact match True; F-3 prescribed diagnostic vs VERIFICATION line → exact match True; F-4 prescribed replacement vs header 13-16 whitespace-normalized → match True, span 4 lines, file 39 lines; F-2 new phrase present True / old phrase absent True.
6. Source reads for claim verification: `src/backend/residual_sc_fragment.ml:1670-1700` (mint leg doc: own-CurrencySymbol, unrelated policies allowed/skipped, ScriptInfo projection) and `:1900-1925` (authority leg doc: exactly once, twice rejects, TxInInfo/TxOutRef ABI); `src/pascard/surface_resolve.ml:665-682` (`decode_quoted_txid`, `~hex_len:64 ~byte_len:32`, `PASC-P5-E010`) and `:1408-1428` (`V2_authority_spent` literal decode path); `src/pascard/parser.mly:2430-2450` (legacy dotted spelling refused in script-argument record surface) and `:855-862` ("Headers come in any order"); helios-book `value.md` (`## Operators / ### ==` at :73-77; `Map[MintingPolicyHash]Map[ByteArray]Int` at :46,234); pinned repo `LICENSE` head (MIT).
7. `/dev/stdin` parser probes (no files written): **P1** locked fixture → exit 1, `2:5 [PASC-E2001]` = HARNESS.md baseline ✓; **P2** FC04 port → exit 0 (`name: FamilyOneShotMint / params: [Context] / body: [require; require; accept]`); **P3** CU-084 sibling → exit 0 (`body: [accept]`) — bare era line alone is route-accepted; **P4** era line + verbatim FC04 body → exit 1, E2001 at first require (`/dev/stdin:6:103`) — rejection mechanism isolated; **P5** no era line + FC04 shell with `"abc123"` → exit 1, `[PASC-P5-E010] quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes)` at 6:37 — secondary blocker + LIMITATIONS decoder claim empirically confirmed; **P6** fixture-spelled `plutus v3;` + bare accept → exit 1, E2001 at 2:11 — fixture punctuation itself route-rejected.
8. Binary provenance: `ls -la _build/install/default/bin/pascard` (symlink) + `_build/default/src/pascard/pascard_main.exe` mtime Sep 14 08:44; `git diff --stat 2c2700dcc..HEAD -- src/pascard src/backend/residual_sc_fragment.ml` → empty; `git log -1 -- src/pascard` → `2a52e488c` 2026-09-13 23:49 < exe mtime. Nothing built (forbidden).
9. `grep -rn 'require-mints-one' examples/family/contracts/ test/family/` → exit 1 (no matches); `grep -rn 'require-authority' …` → exit 1 (no matches) — hyphenated v2 spellings unattested in both registers.
10. Ledgers read-only: `coverage.jsonl` CU-201 pascard row (revised sha, exit 1, state, full diagnostic, `review: REVISE (pilot round 1) — corrections applied; round-2 re-review queued`, `revision: pilot-r1-revise (2026-09-23)`); `review-log.jsonl` (round-1 CU-201-pascard REVISE entry at line 54 with `a6_confirmed: true`; CU-084-pascard ACCEPT at line 39; sibling class-2 first-findings read for the composition-consistency check §5); `units.jsonl` CC-0201 row (matches SOURCE.md/header field-for-field); `campaign.lock.json` `campaign_base_commit` = 2c2700dcc…
11. Sibling convention checks: `grep -n 'reviewer:'` over pilot `*.pascard` → CU-084 (round-1-accepted) still `reviewer: queued` (§7 class-5 table); `grep -ln '^plutus v3'` → 4 era-line carriers post-revise (CU-032, CU-084, CU-148, CU-201); CU-032/CU-084 shells read (`grep -A8 '^program'`) → identical `plutus v3 / purpose / params` header pattern, CU-032's revise kept the era line.
12. Phase 8 authority: `grep -n 'plutus v3' PHASE8-DESIGN-ACTIONS.html` → line 1212 (locked PasCard boundary row: `uses`, `plutus v3`, `params`, two checked `as`, `require` calls, `accept`, final `end.`) and line 305 (fixture listing).
13. HARNESS.md baseline section read (lines 50-75): pascard `parse` exit 1 `2:5 [PASC-E2001]` at the base commit — matches my P1.

## 9. What I did NOT check

- No build of any kind (`dune build`/`make` forbidden): the parse binary is taken as found; its currency vs the baseline pin is argued from git history + mtime (check 8), not from a rebuild.
- No compilation/evaluation of the artifact to UPLC and no execution of any corpus code (forbidden); every run above is the `parse` subcommand (or read-only git/grep/shasum/python-in-memory).
- Helios stdlib *source* (`Value.__eq__` implementation) is not in the corpus snapshot — the whole-Value reading rests on the corpus-local helios-book documentation (value.md, re-verified) + the source expression itself; the Helios program was not (and may not be) evaluated.
- On-chain behavior: the exactly-once ≡ any equivalence is a ledger-rule argument (input-set uniqueness) backed by the implementation doc, not an executed transaction test.
- Lane self-report: absent from the repo, not requested, not reconstructed (bias control); SOURCE.md's "Provenance verified by lane: yes" is credited as nothing.
- The unit's other four language artifacts (`.abas`, `.cabol`, `.clog`, `.karda`) and the sibling-lane revisions to LIMITATIONS' other sections — out of scope, separate reviewers; sibling pascard review-log entries and revised shells were read only as consistency context for §5-§6 (not credited as authority).
- Campaign ledgers were read but not audited beyond the CU-201 rows and the sibling entries relevant here; migration dossiers untouched.
- Round-1's probe set (T1-T9) was not re-run in full; I re-ran the probes the verdict rests on (P1-P6 ≙ round-1's baseline/FC04/CU-084/T6/T7/T8-T9 set) and relied on my own §5 sanction table rather than inheriting round-1's.

## 10. Verdict

**ACCEPT** (final round; all round-1 corrections applied exactly; classes 1-6 all
pass; zero new findings requiring change). **a6_confirmed: true**; parse not
clean (exit 1 by design of the pre-lock route) → coverage to be recorded as
**accepted-pending-route**, re-verifiable at each wave's integration gate per
HARNESS.md. Advisory to the controller (non-blocking, carried from round 1):
align the coverage.jsonl lane id (`pilot-cu-201-pascard`) with the header
convention (`pilot-cc-0201-pascard`) at the wave gate.

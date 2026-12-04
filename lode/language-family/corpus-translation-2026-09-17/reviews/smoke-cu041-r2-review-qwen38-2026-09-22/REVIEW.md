# Senior re-review (round 2) — CU-041-cardano-foundation-template-vesting-aike (CABOL smoke, revised artifact)

**VERDICT: ACCEPT** — as `accepted-pending-route` (rubric §5, HARNESS "Surface-baseline
caveat"): **a6_confirmed: true**; zero blocking findings in all six rubric classes; the
round-1 REVISE driver (F-1) is fixed exactly as prescribed, and the sole parse rejection
is the sanctioned locked TAG form, reproduced and logged. Two minor non-blocking notes
(§6) are advisory controller items, not artifact defects requiring a revise round.

- **Artifact (revised):** `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol` — 89 lines (`wc -l`), sha256 `c213b0471bdd14c0a60feca96ffef5a1d4462ecdc51b14364f2ae6fa3116a6a0` (my `shasum -a 256` run, §7 check 2) = the hash the revise mandate names.
- **Pre-revision blob:** `git show 29af6b77bf50d722fe1a0c5135d35a488fa97e5a:<artifact path>` → sha256 `4d70be0c5e939bc15ca928361ed220ce75ad6208f3b4a124115f09cda140d218`, 90 lines — matches the round-1 dossier's SHA256SUMS entry for the artifact and the mandate's pre-revision hash.
- **Revision of record:** commit `15157a702cc110586b45d42e07a903b1c882e71f` ("corpus-idiomatic: apply CU-041 revise round 1 (drop SCRIPT-PURPOSE per LD-C3), regenerate gate evidence"), HEAD of `integration/corpus-idiomatic-translation-20260917` at review time; working tree clean for the artifact directory.
- **Companions reviewed:** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (same directory), all read in full this session.
- **Round-1 dossier (my prior verdict REVISE, a6_confirmed false):** `lode/language-family/corpus-translation-2026-09-17/reviews/smoke-cu041-review-qwen38-2026-09-22/REVIEW.md` — read in full; its §7 corrections are the checklist for this round.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit`, re-read this session).
- Focused RE-REVIEW round 2 after the controller/lane fixes from round 1. Reviewer is not the author (plan I-6/L-5). The lane's L-4 self-report is not in the repo and was not requested or reconstructed (bias control); every companion claim was audited against reality instead.
- Writes: only this dossier directory (`…/reviews/smoke-cu041-r2-review-qwen38-2026-09-22/`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, Stage 0 migration dossier, or `locked-surface-migration-2026-09-14/` file was created, modified, or staged. Corpus read and hashed only, never executed. No `dune build`, no `make`. Ephemeral command-output captures went to `/tmp` (outside the repo): `/tmp/cu041-pre.cabol`, `/tmp/cu041-r2-parse.{stdout,stderr}`.

## 1. The revision is exactly the one mandated change — VERIFIED

The revise mandate (round-1 F-1, §7 of the round-1 dossier): delete artifact line 17
`SCRIPT-PURPOSE. SPENDING.` in full; change nothing else — no renumbering, no reflow.

Evidence (all run this session):

1. `diff -u` of the pre-revision blob (`git show 29af6b77b…:<path>`, 90 lines) against the working-tree artifact (89 lines) shows **exactly one hunk, exactly one deleted line**: `-       SCRIPT-PURPOSE. SPENDING.` between `DATE-WRITTEN. "2026-09-22".` and the `*` comment; no other `+`/`-` lines (§7 check 3).
2. Hashes: revised = `c213b047…a6a0` (mandate's value ✓); pre-revision blob = `4d70be0c…d218` (mandate's value ✓; identical to the round-1 dossier SHA256SUMS artifact entry) (§7 check 2).
3. `git log --oneline -- <artifact path>` shows exactly two commits: `29af6b77b` (first landing, Stage 0 sprint commit named by the mandate) and `15157a702` (this revision). No other commit ever touched the path (§7 check 4).
4. `git show --stat 15157a702`: 5 files — the artifact (1 deletion), LIMITATIONS.md (+5), SOURCE.md (+4), VERIFICATION.md (+15/−9 net, regenerated), and `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (controller ledger, 1 line). No other artifact-directory or source-tree change rode along (§7 check 5).
5. The `git status` snapshot at session start showed the artifact directory as uncommitted-modified; by review time the revision was committed as `15157a702` and `git status --short` shows the artifact directory clean. The only working-tree modifications repo-wide are `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json` (pre-existing at session start, protected, **not touched or audited by me** — interlock I-3) and untracked `.zcode/` (pre-existing) (§7 check 4).

## 2. Round-1 findings verified against the revised state

### F-1 (blocking, class 2) — FIXED

- `grep -n "SCRIPT-PURPOSE" <artifact>` → **no match, exit 1**; no SCRIPT-PURPOSE anywhere in the revised artifact (§7 check 6).
- Header banner intact: artifact line 8 = `      * purpose: spending` (§7 check 7). Plan A9 stays satisfied: purpose is stated in the A1 header banner and declared structurally by `TAG 1`.
- `SPENDING-INFO USAGE DATA TAG 1` intact: artifact line 55 = `          02 SPENDING-INFO     USAGE DATA TAG 1.` (was line 56 pre-revision; the shift is exactly the one deleted line) (§7 check 7).
- LOCK-mirror block otherwise unchanged: `difflib` diff of artifact lines 32–64 vs `test/family/locked_fc01/family_vesting_claim.cabol` (LOCK) lines 9–43 shows the **same** differences round 1 recorded and accepted — dropped blank separators, the datum comment updated to the CC-0041 shape (`Maybe VestingDatum = Nothing | Constr 0 [lock_until (POSIX ms), owner pkh, beneficiary pkh]`), and `BENEFICIARY/DEADLINE` replaced by `LOCK-UNTIL/OWNER-PKH/BENEFICIARY` in source order. Nothing else (§7 check 8).
- Authority re-verified at source this session: `PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab…9bf4` = `campaign.lock.json:phase8_authority_digest`) contains LD-C3's "**SCRIPT-PURPOSE cannot accompany this linkage description.**" and the parser-migration definition-of-done row "Conflicting SCRIPT-PURPOSE declarations on the locked tagged linkage … receive located diagnostics" (§7 check 9). LOCK (`e04afa5e…e3c` = lock-file digest) still carries no SCRIPT-PURPOSE.
- Root-cause adjudication from round 1 is resolved: commit `b53220671` applied the CBL-04 locked-surface carve-out to `sections/cabol.md` (and byte-identically to `STYLE-GUIDE.md` — my substring check returns True): an artifact using the locked tagged LINKAGE "must NOT emit `SCRIPT-PURPOSE.`", purpose goes in the A1 banner + TAG 1, with an explicit correction record citing round-1 finding F-1a. The revised artifact now complies with **both** the style guide and Phase 8; the round-1 conflict of authorities no longer exists (§7 check 10).
- The removal is not a weakening toward the pre-lock route: the route rejects the artifact at the locked TAG line (33:36, §3 below), i.e. post-revision behavior is unchanged route-prelock evidence, exactly as round 1 reasoned.

### F-2 (class 1 documentation) — FIXED

`LIMITATIONS.md` lines 65–69 now carry the mapping entry: "`else(_) { fail }` (vesting.ak lines 41-43: non-Spending ScriptInfo rejects) ↔ atomic boundary rejection via `SPENDING-INFO USAGE DATA TAG 1` in the artifact (line 55 after the F-1 revision; line 56 before it), per Phase 8 LD-C3: TAG 1 is the one purpose declaration, and non-Spending purposes reject at the boundary." I verified the cited source lines: `vesting.ak` 41–43 are exactly `else(_) {` / `fail` / `}` (file re-hashed `88fa5bb1…54ef`, unchanged), and artifact line 55 is the TAG 1 declaration — both citations correct, including the post-revision renumbering (§7 checks 8, 11).

### F-3 (class 4 minor) — FIXED; predicted diagnostic reproduced independently

- **Parse re-run (the check this ask names):** `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol` from `/Users/angerman/Projects/zw3rk/cabol` → **exit 1**; stderr diagnostic at **33:36** — `Syntax error` / `Error: Unknown keyword '0'` / `Did you mean 'IF'?` with the caret under the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line and the doubled `file:33:36:` prefix quirk. This is exactly round 1's prediction ("the deletion shifts the failing line from 34 to **33** (`33:36` expected, same `Unknown keyword '0'`)"). Full transcript in §8. The binary is the pre-existing baseline build (`_build/install/default/bin/cabol` → symlink to `_build/default/src/cabol.exe`, dated Sep 14 08:54; I did not build) (§7 check 12).
- `VERIFICATION.md` was regenerated: date marked "(regenerated after revise round 1)"; `parse exit: 1`; `mechanical parse state: parse-rejected-route-prelock`; route diagnostic records 33:36 with the same content lines. My captured stderr and the recorded block are **identical on every non-blank line** (programmatic comparison: `recorded_lines == actual_lines → True`); the recorded block compresses the blank separator lines of the raw stderr (and keeps the pre-existing stray four-space line above the first diagnostic line). This recording style is unchanged from the pre-revision VERIFICATION.md (visible as context in the `git show 15157a702` diff) — content preservation, not data massage (§7 check 13).
- **Header-lint attribution is now honest:** line 9 reads "header lint: OK — all 12 A1 tokens present (lint performed by controller script; no dedicated repo lint tool exists yet, planned for T-13)". It no longer implies a repo tool: it attributes the lint to the controller script, states plainly that no dedicated repo lint tool exists, and points at the planned T-13 gate — the correction round 1 asked for and this ask requires. I could not locate any committed lint script (searched `scripts/`, the campaign directory, and `lode/language-family/corpus-translation-2026-09-17/` for `*.sh`/`*.py` mentioning header-lint/A1 tokens — none), consistent with the claim's own disclosure; the *content* of the claim I verified independently: the revised artifact's header carries exactly the **12** A1 tokens in order — unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer (§7 check 7). Note the named controller script itself is not committed, so the attribution is not repo-reproducible; the underlying check is true either way.
- Line 11 adds the revision record ("revision: 1 — line 17 `SCRIPT-PURPOSE. SPENDING.` removed per senior review F-1; no other artifact change") — accurate per §1. Line 10 notes the LIMITATIONS addition — accurate per §2/F-2.

### Round-1 item 4 — SOURCE.md revision record: PRESENT and accurate

`SOURCE.md` lines 45–47, new "## Revision record" section: "Revision 1 (2026-09-22, revise round 1 per L-5): removed line 17 `SCRIPT-PURPOSE. SPENDING.` per senior review F-1 (Phase 8 LD-C3: SCRIPT-PURPOSE cannot accompany the locked tagged LINKAGE; TAG 1 is the one purpose declaration). No other change." Every element matches my independent verification (§1: one-line deletion at line 17, nothing else; LD-C3 wording re-verified at source). SOURCE.md's other claims re-audited this session: source sha256 `88fa5bb1…` (my re-hash of the corpus file ✓), pinned commit/path ✓ (unchanged from round 1's manifest/pins verification; corpus file byte-stable), LOCK digest `e04afa5e…` ✓ (my shasum = `campaign.lock.json:locked_fixture_digests`), cabol.md byte-identity inside STYLE-GUIDE.md ✓ (substring check True post-carve-out) (§7 checks 10, 11, 14).

### Round-1 controller items (status observed, read-only)

- **CBL-04↔LD-C3 adjudication:** resolved by the controller via the style-guide carve-out in `b53220671` (§2/F-1 above).
- **F-4 (aiken.toml Apache-2.0/meshjs lineage vs row-of-record MIT):** unchanged; remains a license-hygiene note for the controller. Not re-audited this round (no change to the corpus snapshot: `vesting.ak` hash stable; `aiken.toml` not re-read).
- **F-5 (vodka `key_signed`/`valid_after` not vendored):** unchanged disclosed residual; re-verify at the wave's integration gate. The mapping in the artifact is untouched by the revision.
- **`* reviewer: queued` (artifact line 12):** still the placeholder — expected at this point; the controller fills it per A11/A12 after recording this verdict (also coverage.jsonl currently reads `"review": "queued (round 2 re-review of revised artifact)"`, an honest state).

## 3. A6 determination on the revised artifact — **a6_confirmed: true**

Rubric §5 / HARNESS: `accepted-pending-route` requires (a) every rejected locked-surface form is sanctioned by the locked fixture / Phase 8 authority / style guide, and (b) the parse failure is reproduced and logged in VERIFICATION.md.

- **(a) Sanctioned forms only.** Round 1's form-by-form inventory (round-1 dossier §3) covered every construct in the artifact; the revised text is byte-identical to the round-1-reviewed text **minus the single deleted SCRIPT-PURPOSE line** (§1), and that line was the *only* unsanctioned element round 1 found. Therefore the inventory carries over in full: locked tagged `USAGE DATA TAG n` forms, `FILLER USAGE DATA.` + `*>` comments, `USAGE POSIX-TIME-RANGE`/`POSIX-TIME`, `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`, `PIC X(32) USAGE BYTE-STRING`, `USAGE INTEGER`, `USAGE DATA TAG 0 OPTIONAL`, `PROCEDURE DIVISION USING SCRIPT-CONTEXT.`, named paragraph, `IS NOT OMITTED`, qualified `OF … OF …` references, `CONTAINS` condition, `VALIDATE SIGNATURE … USING …`, `VALIDATE TIME-RANGE … IS AT OR AFTER …`, bare `ACCEPT`, `REJECT BECAUSE "…"`, `END CONTRACT <id>.` — all sanctioned by LOCK (re-hashed `e04afa5e…` this session), Phase 8 LD-C3 (re-grepped this session), and the style guide as now carved out. I re-verified the two forms the parse rejection touches: the failing line 33 is the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` boundary (LOCK:10 analogue, recorded baseline rejection at 10:36 per HARNESS "Baseline route evidence" — same text, same column 36), and line 55 is the LD-C3 "one purpose declaration" TAG 1. None of the three Phase 8 parser-migration diagnostic triggers (positional/FIELD-INDEX mixing, fixed-width deadline substitution, conflicting SCRIPT-PURPOSE) is present anymore.
- **(b) Reproduced and logged.** I reproduced the failure myself with the baseline binary: exit 1 at 33:36 (§8 transcript); VERIFICATION.md records the same exit, state, and diagnostic (§2/F-3). Column 36 of line 33 falls inside `USAGE` (mechanically inspected), matching the diagnostic's caret.

Both limbs hold → **a6_confirmed = true**, and per this ask's verdict law, with the five rubric classes re-spot-checked clean on the revised text (§4), the verdict is **ACCEPT as `accepted-pending-route`**. The state is route-contingent: it re-verifies at each wave's integration gate (HARNESS), and the coverage row transition is the controller's A11/A12 action.

## 4. Re-spot-check on the revised text (fidelity + surface, per the ask)

**Fidelity (class 1)** — re-traced against the pinned source this session (`vesting.ak` re-hashed, lines re-read):

| Source | Artifact (revised numbering) | Verdict |
|---|---|---|
| :13-20 `VestingDatum { lock_until: Int, owner: ByteArray, beneficiary: ByteArray }` | :61-64 `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` with `04 LOCK-UNTIL USAGE POSIX-TIME.` / `04 OWNER-PKH PIC X(28) USAGE PAYMENT-KEY-HASH.` / `04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.` — field order = declaration order (position is the encoding, CBL-09) | ✓ |
| :29 `expect Some(datum) = datum_opt` | :75 `IF VESTING-DATUM IS NOT OMITTED` … :86-88 `ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.` | ✓ |
| :33 `key_signed(tx.extra_signatories, datum.owner)` (first disjunct) | :76-78 `IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS OWNER-PKH OF VESTING-DATUM` → `ACCEPT` | ✓ |
| :34-37 `and { key_signed(…beneficiary), valid_after(tx.validity_range, datum.lock_until) }` | :80-84 `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` + `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER LOCK-UNTIL OF VESTING-DATUM` → `ACCEPT` | ✓ |
| :41-43 `else(_) { fail }` | Structural TAG 1 boundary (:55) + banner (:8), now explicitly documented at LIMITATIONS.md:65-69 (F-2 fix) | ✓ |

No purpose swap (spending stays spending: banner :8, TAG 1 :55); branch order and the `or{…and{…}}` short-circuit structure still mirror the nested IF exactly; test-harness omission (:46-139) still documented at LIMITATIONS.md:5-23. Because the only text change is the deleted header statement, round 1's full class-1 PASS carries over; the deleted line carried no policy content (purpose remains declared twice, banner + TAG 1).

**Surface (class 2)** — mechanical scan of the revised 89-line file (§7 check 7): no tabs; every comment `*` at column 7; every code line starts at column ≥8; exactly one line >72 columns — line 6 (87 chars, the `source-sha256` provenance comment), still disclosed at LIMITATIONS.md:77-79. IF-condition wrap now at :76-77, Area B continuation, still disclosed at LIMITATIONS.md:73-76. The LOCK-mirror difflib result (§2/F-1) confirms no surface drift beyond the sanctioned datum fields. No unsanctioned construct remains (§3).

**Idiomaticity (class 3):** unchanged from round 1's PASS — the revision deleted a line; it could not introduce idiom drift. The mixed CONTAINS/VALIDATE idiom remains the disclosed, grammar-forced, fidelity-preserving choice (LIMITATIONS.md:25-38).

**Honesty (class 4):** every companion claim audited above checked out (§2), with the two minor precision notes in §6 (neither is a fabricated claim, an overstated fidelity claim, a missing limitation, or fake verification data).

**License/provenance (class 5):** unchanged from round 1's PASS — all A1 banner values re-verified or hash-stable this session (12/12 tokens; source sha, base commit, MIT license match `units.jsonl:36` re-read this session); F-4 remains a controller hygiene note.

**Parse evidence (class 6):** PASS — VERIFICATION.md complete (date, baseline pin = campaign.lock.json base commit, canonical command per HARNESS route table, executed binary, exit 1, mechanical state, revision record, full diagnostic), and the failure independently reproduced (§8).

## 5. Ledger glance (read-only context, not audited as companion claims)

`coverage.jsonl` CU-041 row (read, not modified): records `artifact_sha256 c213b047…` (= my hash), `diagnostic_line "33:36"`, `parse_exit 1`, `parse_state parse-rejected-route-prelock`, `revision 1`, `review "queued (round 2 re-review of revised artifact)"`, `state mechanical-gate-passed` with the note "accepted states land only after senior review" — an honest pre-verdict state. `review-log.jsonl` line 2 matches the round-1 dossier (verdict REVISE, a6 false, pre-revision hash `4d70be0c…`). `STATUS.md` correctly describes the round-1 REVISE, the carve-out, and the pending round-2 re-review. These are controller-owned; I flag them only as consistent-with-reality context for the A11/A12 update this verdict triggers.

## 6. Findings

**Blocking: none.**

- **R2-N1 (minor, advisory — no verdict impact; controller-side fix suggested).** `LIMITATIONS.md:13-16` still cites pre-revision artifact line numbers: "clawback path, artifact lines 77-79" and "accepts (artifact lines 80-85)". After the one-line deletion the exact ranges are **76-78** (IF CONTAINS / OWNER-PKH / ACCEPT) and **79-84** (ELSE / VALIDATE SIGNATURE / USING / VALIDATE TIME-RANGE / IS AT OR AFTER / ACCEPT). The stale references still land inside the correct IF/ELSE regions (revised 77-79 = OWNER-PKH / ACCEPT / ELSE; revised 80-85 = the beneficiary VALIDATE chain + ACCEPT + END-IF), the scenario semantics stated are correct, and the revision commit shows these lines were simply not touched while the new else(_) entry (:65-69) *was* correctly renumbered ("line 55 after the F-1 revision; line 56 before it"). This is precision drift in a limitations cross-reference — not an overstated fidelity claim, missing limitation, or fake verification data, so no class-4 trigger fires, and per the same standard round 1 applied to F-3 it does not block ACCEPT. Suggested handling: correct the two ranges in the same controller touch that fills `* reviewer:` and updates the ledgers per A11/A12 — it does not warrant a revise round (which would consume the artifact's last round under rubric §4 for a documentation off-by-one).
- **R2-N2 (minor observation — recording fidelity).** The VERIFICATION.md "Route diagnostic" block reproduces every content line of the real stderr verbatim (programmatically confirmed) but omits the blank separator lines between the diagnostic's sections and retains a stray leading four-space line. Same recording style as the pre-revision file (unchanged by the revision); no data altered. Future regenerations could capture stderr verbatim inside the fence for byte-exactness.
- **Carried from round 1 (controller items, unchanged):** F-4 (aiken.toml Apache-2.0/meshjs lineage → license hygiene), F-5 (vodka `key_signed`/`valid_after` semantics unreadable in snapshot → re-verify at the wave integration gate), artifact:12 `* reviewer: queued` → fill per A11/A12 with this review's identity, coverage row → `accepted-pending-route` per A11 now that ACCEPT + a6_confirmed hold.

## 7. Checks I ran (this session, in order)

1. `mkdir -p` this dossier; `ls` of the artifact directory (4 files: artifact, LIMITATIONS.md, SOURCE.md, VERIFICATION.md). Read round-1 REVIEW.md in full.
2. `shasum -a 256 <artifact>` → `c213b0471bdd14c0a60feca96ffef5a1d4462ecdc51b14364f2ae6fa3116a6a0` ✓ (mandate's revised hash); `git show 29af6b77bf50d722fe1a0c5135d35a488fa97e5a:<artifact path> | shasum -a 256` → `4d70be0c5e939bc15ca928361ed220ce75ad6208f3b4a124115f09cda140d218` ✓ (mandate's pre-revision hash; = round-1 SHA256SUMS entry); `wc -l`: blob 90, revised 89 ✓. Read the revised artifact in full (89 lines).
3. `git show 29af6b77b…:<path> > /tmp/cu041-pre.cabol && diff -u /tmp/cu041-pre.cabol <artifact>` → exactly one hunk: `-       SCRIPT-PURPOSE. SPENDING.` after `DATE-WRITTEN. "2026-09-22".`; nothing else.
4. `git log --oneline -- <artifact path>` → `15157a702`, `29af6b77b` (two commits only; first landing = the sprint commit the mandate names); `git status --short` for the artifact dir → clean; repo-wide → only the pre-existing protected `migration-ledger.json` modification (untouched by me) and untracked `.zcode/`; `git branch --show-current` → `integration/corpus-idiomatic-translation-20260917` (not switched).
5. `git show --stat 15157a702` and `git show 15157a702 -- <artifact dir>/` → full revision diff: artifact 1-line deletion; LIMITATIONS.md +5 (the else(_) entry); SOURCE.md +4 (revision record); VERIFICATION.md regenerated (34→33 diagnostics, lint attribution, revision line); plus controller's coverage.jsonl line. Read all three companions in full.
6. `grep -n "SCRIPT-PURPOSE" <artifact>` → no match (exit 1) — F-1 fixed.
7. Python mechanical scan of the revised artifact: 89 lines; no tabs; comments only at col 7; code only from col ≥8; one >72-col line (line 6, 87 chars); A1 tokens = 12 in order; line 8 = `* purpose: spending`; line 55 = `02 SPENDING-INFO USAGE DATA TAG 1.`; line 33 = `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` with col 36 inside `USAGE`.
8. Python `difflib` artifact:32-64 vs LOCK:9-43 → only blank lines, datum comment, three datum fields (source-ordered); printed `vesting.ak` lines 13-20, 29, 33-37, 41-43 for the fidelity re-trace (`else(_) { fail }` at 41-43 confirmed).
9. `shasum -a 256` of LOCK (`e04afa5e…e3c` ✓ = campaign.lock.json), PHASE8-DESIGN-ACTIONS.html (`454ed2ab…9bf4` ✓ = campaign.lock.json), corpus `vesting.ak` (`88fa5bb1…54ef` ✓ = SOURCE.md/banner); Python HTML-text extraction of the Phase 8 file → re-verified LD-C3 "SCRIPT-PURPOSE cannot accompany this linkage description" and the parser-migration DoD row verbatim.
10. `git show b53220671 -- …/sections/cabol.md` → the CBL-04 locked-surface carve-out (must NOT emit SCRIPT-PURPOSE on tagged linkage; banner + TAG 1 instead; correction record citing F-1a); Python substring check → `sections/cabol.md` content is byte-contained in `STYLE-GUIDE.md` (True), carve-out present in both.
11. Searched for a committed header-lint tool: `grep -rn -i 'header.lint|A1 token' --include='*.sh' --include='*.py'` over `lode/language-family/corpus-translation-2026-09-17/`, `scripts/`, `corpus-idiomatic/` → none (exit 1); `find` for `*.sh`/`*.py` under the campaign dirs → none; repo-wide recent-commit file scan → no lint tooling. Consistent with VERIFICATION.md's own disclosure; claim content verified independently instead (check 7: 12/12 A1 tokens).
12. **Parse re-run (the ask's named check):** `ls -la _build/install/default/bin/cabol` (symlink → `_build/default/src/cabol.exe`, Sep 14 08:54 — baseline build, not rebuilt) then `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol` from `/Users/angerman/Projects/zw3rk/cabol` → **exit 1**, stdout empty, stderr = the 33:36 diagnostic (§8). No `dune build`, no `make`, nothing executed from the corpus.
13. Python comparison of `/tmp/cu041-r2-parse.stderr` against the VERIFICATION.md "Route diagnostic" block → non-blank lines identical (`True`), raw byte comparison `False` (recorded block omits blank lines; style unchanged from pre-revision per the commit diff) → R2-N2.
14. Read-only: `campaign.lock.json` (base commit, fixture digests, phase8 digest — all match my hashes); `units.jsonl` CU-041 row (CC-0041, MIT, commit/path/sha `88fa…` — match SOURCE.md); `coverage.jsonl` CU-041 row and `review-log.jsonl` line 2 and `STATUS.md` CU-041 section (§5); `REVIEW-RUBRIC.md` and the b53220671 HARNESS.md diff read in full this session.
15. Wrote this REVIEW.md and `SHA256SUMS` inside the dossier directory (my only repo writes).

## 8. Reproduced parse transcript (my run, 2026-09-22, revised artifact)

Command (from `/Users/angerman/Projects/zw3rk/cabol`, baseline binary, no build):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol
```

Exit code: **1**. Stdout: empty. Stderr:

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:33:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:33:36: Syntax error

  33 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?


  33 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
```

The rejected line is the locked tagged-LINKAGE boundary sanctioned by LOCK:10 and Phase 8 LD-C3 — expected route-prelock evidence per A5/A6, identical in text and column (36) to the fixture's recorded baseline rejection, not an artifact defect. This matches VERIFICATION.md's recorded diagnostic on every content line (§7 check 13).

## 9. What I did NOT check

- No `dune build` / `make` (prohibited); the parse used the pre-existing Sep-14 baseline binary. No compile-to-UPLC or execution of the artifact (impossible at baseline: the route rejects the locked surface); no execution of corpus code (corpus read/hashed only).
- The named "controller script" that performed the header lint is not committed anywhere I could find (§7 check 11); I verified the claim's *content* (12/12 A1 tokens) instead of its provenance.
- `sidan-lab/vodka 0.1.23` sources (`key_signed`, `valid_after`) — still not vendored in the snapshot; semantics rest on the authority chain (round-1 F-5, disclosed at LIMITATIONS.md:60-62).
- Upstream GitHub state at the pin — no network fetch; the local snapshot digest is the evidence.
- Corpus manifests beyond the re-hash of `vesting.ak` (round 1 verified `contract-source-map.jsonl` line 41, `pins.lock.json` GH-0018, LICENSE, aiken.toml/lock; the snapshot is hash-stable for the file that matters, so I did not re-walk the manifests).
- Ledgers as such (`catalogue-map.jsonl` not read; `coverage.jsonl`/`review-log.jsonl`/`STATUS.md` only glanced read-only for consistency context, §5); `lode/language-family/locked-surface-migration-2026-09-14/` untouched and unaudited (interlock I-3; its working-tree modification predates this session and is not mine); Stage 0 review dossiers not re-opened beyond citing my own round-1 dossier.
- The lane's L-4 self-report — not in the repo; not requested or reconstructed (bias control).
- The other four language fixtures of locked FC01 and the T-11 Stage-0-exit track — out of scope for this per-artifact re-review.
- Future T-13 header-linter behavior on the >72-char line 6 comment (tool does not exist; deviation disclosed at LIMITATIONS.md:77-79).

## 10. Verdict

**ACCEPT** as `accepted-pending-route`, **a6_confirmed: true**. The revision is exactly the
one mandated one-line deletion (blob-diff and dual-hash verified); round-1 F-1/F-2/F-3 are
fixed and the SOURCE.md revision record is present and accurate; the predicted 33:36
diagnostic was reproduced independently with the baseline binary (exit 1) and is honestly
logged with controller-script attribution; every locked-surface form remaining in the
artifact is sanctioned by the locked fixture and Phase 8 LD-C3, and the CBL-04 root-cause
conflict is resolved by the controller's style-guide carve-out. The five rubric classes
re-spot-checked clean on the revised text; the two minor notes (R2-N1 stale ±1 line
references in LIMITATIONS.md:13-16, R2-N2 diagnostic blank-line compression) are advisory
controller-side items with no verdict impact. Controller next actions per A11/A12: record
this verdict in `review-log.jsonl`, set the coverage row to `accepted-pending-route`, fill
artifact:12 `* reviewer:`, and optionally fold the R2-N1 range correction into the same
touch. The state re-verifies at the wave's integration gate (HARNESS).

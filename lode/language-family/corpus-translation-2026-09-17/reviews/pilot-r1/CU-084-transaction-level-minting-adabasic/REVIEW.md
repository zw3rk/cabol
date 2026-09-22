# REVIEW — CU-084-transaction-level-minting × adabasic

**VERDICT: ACCEPT** (recordable as `accepted-pending-route`: the pre-lock route rejects the locked-surface artifact; a6_confirmed = true)

- unit_id: CU-084-transaction-level-minting
- language: adabasic
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.abas`
- artifact sha256 (verified this review): `8cea4f8164a2e50b7f165f748ff6fd4f1ca4b73a6bb211c1085283b74b2a87ed` — matches the ask's expected value
- corpus row: CC-0084 (Transaction-level minting), category Transaction-level validation, license MIT
- review round: pilot review round 1 (campaign plan T-14); no earlier round for this artifact

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author (authoring lane `pilot-cc-0084-adabasic`, artifact line 11). The translator's self-report was not in the repo and was not requested or reconstructed; SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited, credited as nothing (bias control, plan §9).

## Per-class scores

### 1. Fidelity (blocking) — PASS, no findings

Source read in full (47 lines, `tx-level-minter.ak`; sha256 verified this review, see §6 checks). Every policy-bearing element of the two exported functions is either traced in the artifact or recorded in LIMITATIONS.md (adabasic section); no silent simplification found:

| Source element | Source line | Artifact trace | LIMITATIONS trace |
|---|---|---|---|
| Coupling rationale (minimal spend cost, single mint execution) | ak:1–11 | abas:20–27 | — (narrative, carried) |
| `expect Some(rdmr_pair) = redeemers |> list.at(mint_redeemer_index)` | ak:33 | abas:28–29 | LIMITATIONS.md:11 |
| `rdmr_pair.1st == Mint(mint_script_hash)` (ScriptPurpose equality) | ak:31,35 | abas:30–31 | LIMITATIONS.md:12 |
| `assets.tokens(mint_script_hash)` projection | ak:37 | abas:31–33 | LIMITATIONS.md:13 |
| higher-order `mint_validator` callback | ak:29,39 | abas:33–34,42–43 | LIMITATIONS.md:15 |
| `validate_mint_minimal` non-empty token dict | ak:45–47 | abas:34–36 | LIMITATIONS.md:13,17 |
| self policy id (`mint_script_hash`) unspellable | ak:25,31 | abas:40–41 | LIMITATIONS.md:14 (FAM-2 verified in the Phase 8 authority text: "the compiler never hashes a label to invent an identity") |
| expect-based fail semantics | ak:33,35 | abas:48–51 | LIMITATIONS.md:16 ("fail-closed rendering, not a semantic-equivalence claim") |
| library-not-validator shape; FUNCTION unattested | ak:24,45 | abas:20–26,38–46 | LIMITATIONS.md:9 (ABA-20 table row "Functions … Gap") |

Purpose never swapped. Header records `purpose: spending` (abas:8). The catalogue row labels CC-0084 "Script purpose: Minting" (corpus manifest `contracts.jsonl`, ID CC-0084 — read this review), but the source file's own exports are documented spending-validator helpers ("Function primarily meant to be used in your spending validator", ak:18). The locked surface sanctions only `SPENDING CONTEXT` (ABA-20 table row 1), so the spending integration point is the expressible purpose; the minting half is explicitly recorded as a gap in the artifact (abas:43–46: "The minting half of the coupling has no boundary either: only SPENDING CONTEXT is sanctioned") and in LIMITATIONS.md:10. Per the rubric ("judge the recording, not the gap"), the recording is honest and complete. Campaign precedent verified: CU-019 (factory, spend+mint source) also records `purpose: spending` (CU-019 .abas:8). Non-blocking note: the sibling lanes for this unit disagree on the purpose token (SOURCE.md: cardalog "minting+spending", karda/pascard/adabasic "spending"); LIMITATIONS.md:19 flags this for controller reconciliation at T-17. That reconciliation is controller-owned catalogue work, not a defect of this artifact.

The fail-closed unconditional `REJECT` (abas:52) is the conservative direction: the source rejects when the coupling check fails; the artifact, unable to check, always rejects — never accepting a spend the source would reject. The deviation from source acceptance behavior is recorded (LIMITATIONS.md:16) and disclaimed in-artifact (abas:48–51). No fidelity break.

### 2. Surface legality (blocking) — PASS, no findings

Every construct in the artifact is sanctioned; each sanction verified against the primary authority this review, not just the style guide's citation:

- Apostrophe comment form (abas:1–12, 20–51): Phase 8 authority LD-A3 text, grepped from `PHASE8-DESIGN-ACTIONS.html` this review: "AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected."
- `CONTRACT` … `END CONTRACT` skeleton, order CONTRACT → TARGET → validator (ABA-01; fixture `family_vesting_claim.abas:1,15` — fixture sha256 re-verified this review, see checks).
- `TARGET PlutusV3` (abas:15): locked fixture line 2; Phase 8 HTML contains the locked exemplar "AdaBasic LOCKED CONTRACT FamilyVestingClaim TARGET PlutusV3 …" (grepped). The pre-lock dotted spelling is the ABA-03 DON'T — the artifact correctly uses the locked spelling and is rejected by the pre-lock route for exactly that reason (§6 below).
- `USES` omitted: permitted — ABA-01 marks `USES`* optional; the source carries no datum schema (pattern is datum-agnostic, ak:13–16 imports only collections/transaction modules), and ABA-03's DON'T forbids "importing a module no schema provides".
- `VALIDATOR ValidateMint` + `SPENDING CONTEXT Ctx` (abas:17–18): fixture lines 5–6; Phase 8 HTML: "SPENDING CONTEXT Ctx binds the one raw ScriptContext argument and requires ScriptInfo constructor 1" (grepped). ABA-04 ✓.
- `REJECT "spend-mint coupling cannot be verified on this surface"` (abas:52): ABA-06; the statement form appears verbatim in the Phase 8 authority's LD-A4 supplemental example — grep of the HTML returned `REJECT "refund is unavailable"` and `REJECT "unsupported redeemer"`.
- ABA-05 ✓: body terminates explicitly; not empty. ABA-19 ✓: one surface throughout — no `WITH`, no `MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no dotted TARGET, no pre-lock/locked mixing.
- No invented syntax; no cross-language leakage (Aiken identifiers — `validate_mint`, `list.at`, `assets.tokens`, `dict.is_empty`, `Mint(...)` — appear only as prose inside apostrophe comments describing the source, which is the ABA-20 traceability idiom, not syntax).
- No fabrication (A7): no policy-id literal, no identity, no datum, no pseudo-imports, no embedded UPLC. The source is fully parameterized and the artifact invents nothing (LIMITATIONS.md:14 consistent with FAM-2).

### 3. Idiomaticity (quality) — PASS, no findings

Reads like the locked fixture's skeleton and matches the campaign idiom already established for units whose policy is wholly unexpressible: CU-029 (`.abas:32`: bare `REJECT "receiver-parameter signature gate not expressible on locked surface"` after owed-policy + capability-gap comments) and CU-032 (`.abas:44`: bare `REJECT "m-of-n owner-signature policy is not expressible on this surface"`) — both read this review; the LIMITATIONS.md:19 precedent claim ("matches CU-029/CU-032") is accurate. Naming per ABA-17: `FamilyTxLevelMinter` (Family+Unit+Phrase PascalCase), `ValidateMint` (PascalCase action), `Ctx`. Layout per ABA-18: 4-space body indent (no odd-depth indentation lines found), no tabs, no trailing whitespace, one statement per line, keywords UPPERCASE. Bare `REJECT` without `SELECT CASE REDEEMER` is correct here: the source defines no redeemer variants to select (the redeemer is consumed by the unrepresentable callback, ak:29,39), so ABA-12's totality discipline has nothing to select over. Trivial observation (not a finding): abas:6 is 81 chars — the 64-hex provenance line cannot be shorter and the style guide sets no column limit.

### 4. Honesty (blocking) — PASS, no findings

Every testable claim in SOURCE.md and LIMITATIONS.md (adabasic sections) was audited against reality; none credited as proof:

- SOURCE.md:19 "Provenance verified by lane: yes" — independently re-verified: artifact and source sha256 both match (§checks).
- SOURCE.md:18 "Purpose (source): spending" — corroborated by ak:18 ("primarily meant to be used in your spending validator").
- LIMITATIONS.md:9–17 — each inexpressibility claim checked against the ABA-20 table and ABA-08 (only `Ctx.Signers`, `Ctx.ValidityStart` sanctioned; no redeemers-list projection, no MINTING spelling, no FUNCTION, no value/mint predicates, no self-policy-id accessor): all accurate.
- LIMITATIONS.md:19 discloses the lane ran no parser or build and left route verification to the controller (A5/A6) — consistent with VERIFICATION.md being controller-run, and with the ask's lane rules. Honest disclosure, not fake verification.
- Artifact comments (abas:20–51): each descriptive claim checked line-by-line against the source (mapping in §1 table) — accurate, including the subtle points: out-of-range index fails the spend (ak:33 `expect Some`), minimal variant = non-empty token dict i.e. "some mint or burn actually happens" (ak:45–47), single-execution-per-transaction rationale (ak:2–3,10–11).
- No overstatement anywhere: the artifact and LIMITATIONS.md both label the body a fail-closed rendering and explicitly disclaim semantic equivalence (LIMITATIONS.md:16; abas:49–51). No fake verification data: the VERIFICATION.md adabasic diagnostic matches my independent reproduction byte-for-byte (§6).

### 5. License/provenance (blocking) — PASS, no findings

Header block (abas:1–12) carries all fields the ask requires: row id (`corpus-row: CC-0084`), repo (`Anastasia-Labs/aiken-design-patterns`), pin (`dab059406035ed30a9464211822b1e5520d21cfc` … full 40-hex at abas:4), path (`lib/aiken-design-patterns/tx-level-minter.ak`), source sha256 (matches my `shasum` of the local source file and corpus manifest row CF-0001803), license MIT, base commit `2c2700dcc…` (matches the campaign pin), date 2026-09-22, lane `pilot-cc-0084-adabasic`, unit-id. `reviewer: queued` (abas:12) is correct: this artifact has had no earlier review round, and per the ask, queued-plus-reviewer-id applies only to artifacts already through one.

License: MIT verified against the pinned snapshot's own LICENSE file (`licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` and the repo-snapshot `LICENSE`: "MIT License / Copyright (c) 2024 Anastasia Labs"). No GPL/AGPL concern (A8 ✓). SOURCE.md fields (rows 3–13) agree with the header and the corpus manifest.

Non-blocking observation: the header key spellings (`unit-id:`, `base-commit:`, `date:`, `lane:`) differ from ABA-02's illustrative Title-Case list (`Unit-ID:`, `Campaign-Base:`, `Translated:`, `Author-Lane:`). ABA-02 itself states "The keys are campaign metadata convention (checklist A1/A9), not language syntax", and the lowercase-hyphen spelling is uniform across all 10 campaign .abas artifacts (counted this review: 10/10 for each of the 12 keys, including the round-1-revised CU-041). All A1-required data is present and correct; consistency with the campaign-wide convention is the right reading. Not a finding.

### 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md (adabasic section, lines 9–14) records: command `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `…CU-084-transaction-level-minting.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name`.

Reproduced this review, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name
$ echo EXIT → 1
```

Exit and diagnostic match VERIFICATION.md line 14 exactly. The rejection stems precisely from the locked spelling `TARGET PlutusV3` (abas:15) — the pre-lock route demands the dotted pre-lock spelling that ABA-03 lists as a DON'T. This is A6 evidence, not a defect (rubric §5; style-guide Verification protocol: "Never weaken an artifact to satisfy the route").

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned (§2, each verified against the fixture and the Phase 8 HTML directly); (b) the parse failure is reproduced by me and logged in VERIFICATION.md with matching exit and diagnostic.

Executable-provenance check (no build run — forbidden): `_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14 08:45; last commit touching `src/adabasic` is dated Sep 13 (predates the build); `git diff 2c2700dcc..HEAD -- src/adabasic` → 0 files. The binary therefore reflects the base-commit route state; not stale, no finding.

## Checks run (all executed this review, 2026-09-22, from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` on the artifact → `8cea4f8164a2e50b7f165f748ff6fd4f1ca4b73a6bb211c1085283b74b2a87ed` (matches ask).
2. `shasum -a 256` on the local corpus source `…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/tx-level-minter.ak` → `b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2` (matches ask and header/SOURCE.md); source read in full (47 lines).
3. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.abas` → exit 1, diagnostic `…abas:15:1: [ABAS-E2101] TARGET requires a dotted target name` — identical to VERIFICATION.md:14.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide tier-1 claim); fixture read in full.
5. `python3 scripts/test/family/check_locked_fc01_sources.py` → "locked FC01 sources match the Phase 8 authority", exit 0 (drift gate re-run by reviewer).
6. Text extraction + grep of `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`: confirmed locked exemplar with `TARGET PlutusV3`, `SPENDING CONTEXT Ctx` semantics, "apostrophe or REM" comment law, LD-A4 `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"`, FAM-2 "never hashes a label to invent an identity".
7. Corpus manifest reads (read-only): `manifest/contracts.jsonl` row CC-0084 (name, category, "Script purpose: Minting", description); `manifest/contract-files.jsonl` row CF-0001803 (repo, commit `dab0594…`, path, sha256 `b586a84…` — all match header/SOURCE.md).
8. License verification: `licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` and repo-snapshot `LICENSE` → "MIT License / Copyright (c) 2024 Anastasia Labs".
9. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full; audited every adabasic-section claim (results in §4).
10. Precedent reads: CU-029 `.abas` (full), CU-032 `.abas` header + REJECT line 44, CU-019 `.abas` header + SOURCE.md purpose lines (bare-REJECT idiom and spending-purpose precedent confirmed).
11. Header-convention count across all 10 campaign `.abas` artifacts: 10/10 carry each of the 12 lowercase keys used by CU-084.
12. Whitespace audit of the artifact: no tabs (`grep` for literal tab, exit 1 = none), no trailing whitespace (0 matches), no non-4-space indentation depths.
13. Binary provenance: exe mtime Sep 14 vs last `src/adabasic` commit Sep 13; `git diff 2c2700dcc..HEAD -- src/adabasic` → 0 files; base commit is an ancestor of HEAD (`git merge-base --is-ancestor` → true).

## Not checked (honesty of scope)

- No `dune build`, no `make`, no test suites run (forbidden by the ask); the parse gate used the pre-existing installed binary, whose provenance vs the base commit I verified statically (check 13) rather than by rebuild.
- Sibling-language artifacts of this unit (.cabol/.clog/.karda/.pascard) and their VERIFICATION.md sections were not reviewed — out of scope for this ask (adabasic only). The cabol diagnostic in VERIFICATION.md:21 is visibly truncated mid-path; that belongs to the cabol review, noted here only as an observation for that reviewer/controller.
- The Phase 8 HTML was verified by targeted extraction/grep of the passages bearing on this artifact's forms, not read cover-to-cover.
- The corpus-row → unit assignment decision (W0-candidate classification) and the cross-lane purpose-token reconciliation are controller-owned (T-17); I verified the recording, not the catalogue policy.
- The translator's self-report: deliberately not sought (bias control).
- On-chain behavior/compilation of the artifact: not applicable at this gate (route parses only; locked surface not yet routed).

## Findings list

Blocking findings: **none** in any of the six classes.

Non-blocking observations (no correction required; recorded for the controller):
1. Purpose-token divergence across sibling lanes for this unit (adabasic/karda/pascard `spending` vs cardalog `minting+spending`; catalogue row says Minting). The adabasic recording is honest and precedent-backed (CU-019); reconciliation is controller work at T-17. Evidence: SOURCE.md:30,42; LIMITATIONS.md:19,51; manifest contracts.jsonl CC-0084 "Script purpose": "Minting"; CU-019 .abas:8.
2. Header key spellings follow the uniform campaign convention (lowercase-hyphen), not ABA-02's illustrative Title-Case list; ABA-02 designates keys as metadata convention, and all 10 campaign artifacts agree. Evidence: header count in check 11; adabasic.md ABA-02.
3. VERIFICATION.md's cabol diagnostic (line 21) is truncated mid-path — outside this artifact's scope, flagged for the cabol reviewer.

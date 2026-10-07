# RESIDUAL-CLOSURE 2026-10-05 — status ledger

Authority: `RESIDUAL-CLOSURE-2026-10-05.goal` (§0 success definition, §2
stage table). This ledger records stage state; the goal governs scope.
Predecessor: GAP-CLOSURE-2026-10-03 (CLOSED, `gap-closure-2026-10-03/CLOSE-REPORT.md`).

## Stage 0 (R0 baseline) — COMPLETE 2026-10-07

Campaign HEAD at baseline: `7b2b7f28f` (post-midnight-mre M2b/M3 book
commit). Campaign dir: `lode/language-family/residual-closure-2026-10-05/`.

| Item | Record |
|------|--------|
| Fixture pins | `fixture-pins-stage0.txt` — 5/5 sha256 verified at HEAD (locked fixtures byte-exact) |
| Fixture route baseline | all five locked fixtures PASS their routes (cabol/pascard/adabasic `parse`, karda/cardalog `check`, exit 0) — the QR-wave record holds; lanes record before/after, bytes AND exits unchanged |
| 770-row sweep baseline | `sweep-stage0-baseline.jsonl` — 770 HOLD / 0 IMPROVE / 0 REGRESS (154×5) |
| Gap census snapshot | `census-stage0.json` — 7,882 bullets (adabasic 1498, cabol 1480, cardalog 1653, karda 1572, pascard 1679); close re-census expected to DROP once R1 re-expression lands |
| Base-test-failures record | `base-test-failures.txt` — **17 signatures** (goal asked to re-confirm 13): the 13 gap-closure signatures all reproduce + 4 INHERITED at this HEAD, each with provenance in the record: adabasic-installed-api:{0,1,8} (stale syntax_ast.mli digest pins masked by the _build/install cache class, surfaced by the first fresh full build; owner: trivial re-pin, controller-booked) and lsp_compile_helper:5 (midnight-M2b map-evidence interaction, landed after the gap-closure close, never controller-gated; owner: midnight track ruling). NOT residual-lane regressions; merge gates demand no signature beyond these 17 |
| Lane machinery | `lane-merge.sh` adapted for res stages (branch `family/<slug>-res01`, dossier `lode/critical-review/residual-closure-<stage>/<slug>/`, outputs into this dir, base record = the 17-signature file) |
| R1 work orders | 12 lanes / 102 rows, class split verified == goal §0.1 (`work-orders/gen-r1.py`; WO-K1..K4, L1, L2a, L2b, C1, C2, CD, A1, P1). Defect ticket CD = cabol int_of_string on 2^63-1 (`src/parser/lexer.mll:230,258`). cabol substrate ACL = `src/parser/` + `src/cps/` + root test files (NOT `src/cabol/` — gap-closure script-gate lesson applied) |
| Script-review gate | r1-authoring workflow + WO package reviewed by fresh-context GLM-5.3 (senior-reviewer): REVISE → 2 blockers (untracked package; missing base record) + 1 major (residuals-report.html relative path) + 4 minors fixed (HARNESS.md path, lane-keyed provenance headings, base rev-parse guard); findings 1–3 resolved before submission. Round 2 (r1-review workflow + apply-dispositions.py): REVISE → F1 blocker (ROOT parents[4]→parents[3]) + F2/F3 majors (parse_exit int; verdict-line pin) + F7 minors fixed at ce390e1cd; focused re-gate **ACCEPT** (F1/F2 proven by execution, F3 cross-checked vs lane-merge parser; ledger byte-identical on no-op dry runs, both flip paths type-verified, tree restored clean). apply-dispositions.py dry-run found + fixed a reverse-direction os.replace that would have destroyed the ledger on first real use |

### Controller-booked (inherited, outside R1 lane scope)

- adabasic-installed-api digest re-pin (test/adabasic, 3 cases) — mechanical
  cleanup lane or fold into a later adabasic lane.
- lsp_compile_helper:5 midnight map-evidence expectation — midnight-track
  ruling (update expectation vs fix preview path); flagged to that track.

## Stage R1 (residuals) — IN FLIGHT

12 lanes dispatched 2026-10-07 via the R1 authoring workflow
(`workflows/r1-authoring.dwf.ts`, run dwfrun-f472aec1, Flash workers via
`account:zai-individual-coding-plan/GLM-5.3-Flash`), worktrees
`../cabol-<slug>-res01` all forked at the R0 commit c28eeb4ee and
direnv-allowed. Reviews afterwards: `workflows/r1-review.dwf.ts` (12
fresh-context GLM-5.3 reviewers, dossier gate; script-review gate run
before submission). Serial merges via lane-merge.sh (slug map covers all
12 R1 slugs + R2 cl/co/ad). Ledger flips at stage exit:
`apply-dispositions.py` (terminal-state validation, --verify route gate,
atomic write, per-lane reasoned commits). R2 WOs staged (WO-R2-CL/CO/AD,
347ebaee2) for dispatch at the R1 merge drain.

| Lane | Class(es) | Rows | State |
|------|-----------|------|-------|
| K1 | karda KARD-E2832 (checker) | 17 | pending dispatch |
| K2 | karda vector-empty (lowering) | 14 | pending dispatch |
| K3 | karda KARD-E2830 (checker) | 13 | pending dispatch |
| K4 | karda KARD-E2826 (checker) | 9 | pending dispatch |
| L1 | cardalog CLOG-LC2-E-PARSE (parser) | 14 | pending dispatch |
| L2a | cardalog CLG-11 (parser) | 4 | pending dispatch |
| L2b | cardalog CLOG-E3009 (checker) | 2 | pending dispatch |
| C1 | cabol CABOL-SYNTAX-ERROR (parser) | 13 | pending dispatch |
| C2 | cabol CABOL-PARSE-041 (parser) | 10 | pending dispatch |
| CD | cabol int_of_string defect | 1 | pending dispatch |
| A1 | adabasic ABAS-E2101 (parser) | 3 | pending dispatch |
| P1 | pascard PASC-E2001 + P5-E010 | 2 | pending dispatch |

## Stages R2–RC, final gate — pending R1 merge drain

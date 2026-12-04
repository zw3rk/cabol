# WORK ORDER — Lane FIX2: honest OCCURS diagnostics (DEMO proposal items 4+5, bundled)

**Date:** 2026-10-03 · **Controller:** kimi (pane 0:4.1) · **Implementor:** mus (pane 0:4.2)
**Dossier:** `lode/critical-review/midnight-occurs-honesty-fix-2026-10-03/`
**Origin:** Lane DEMO dossier (`fc2a4c785`) proposal items 4+5; GAPS.md
2026-10-03 OPEN entry companion findings.

**Execution mode (user-directed standing directive):** this WO is designed
for CONCURRENT subagents — dispatch two subagents via your workflow system
(one per track below), in parallel. Tracks own disjoint files. Build once
(`dune build -j 1`) before any parallel test runs to avoid the `_build` lock
race; invoke built executables directly.

## Track A — compact emission: OCCURS tables refuse loudly (item 4)

**Defect:** `src/midnight/compact_gen.ml` has zero OCCURS handling —
working-storage OCCURS tables are silently dropped in emitted `.compact`
(DEMO v4b: four `SLOT(n)` pre-assignments vanished; `slot[idx]` indexed a
scalar; the direct route only fails closed downstream). A silent wrong
artifact is a miscompile footprint.

**Fix:** when compact emission encounters a working-storage item with
`occurs <> None`, refuse loudly with a named, located diagnostic (follow
the file's existing diagnostic conventions; the error must name the item
and its source location). Full OCCURS lowering is NOT in scope.

**Acceptance:** the v4b probe
(`SCRATCH/midnight-ledger-loop-2026-10-03/v4b-picx-keys.cabol`) now dies
with the named diagnostic instead of emitting a wrong `contract.compact`;
`.compact` output for all six `examples/midnight/*.cabol` and all corpus
fixtures is byte-identical (no behavioral change for OCCURS-free
programs); direct-route blockers unchanged or strictly improved.

## Track B — parser: OCCURS on ledger-storage clauses gets a named error (item 5)

**Defect:** `src/parser/parser.mly` `zk_storage_clause` alternatives
(:403-413, :447) hardcode `occurs = None`, so `OCTET-VECTOR ... OCCURS`
fails with a generic `CABOL-SYNTAX-ERROR` — an accidental rejection, not a
designed one (violates the project's error-message law: high-quality,
exact-location, actionable).

**Fix:** parse the OCCURS clause in those alternatives and reject with a
NAMED, located diagnostic stating that ledger-storage tables are not yet
supported (and why: no backend lowering exists). Do NOT accept the
construct — only make the rejection deliberate and informative. No grammar
acceptance change for any currently-valid program.

**Acceptance:** the v4 probe
(`SCRATCH/midnight-ledger-loop-2026-10-03/v4-occurs-keys.cabol`) now
reports the named diagnostic with exact location instead of
`CABOL-SYNTAX-ERROR`; full parser regression set green.

## Shared constraints

- **ACL:** Track A writes `src/midnight/compact_gen.{ml,mli}` only; Track B
  writes `src/parser/parser.mly` only; regression cases go into EXISTING
  test modules already listed in dune (parser/lexer candidates:
  `test/reg_C07_lexer_columns.ml`, `test/reg_M7_parse_state_isolation.ml`,
  `test/test_pic_parsing.ml`; validation cases: `test/test_ox_d03_type_errors.ml`).
  `test/test_midnight.ml`, all dune files, and every codex-programme file
  (backend.ml, midnight_js_package, direct_zkir_*, exec_ir_emit,
  cli_summary, official_external_contract, replay_file, cli_args,
  cli_support, cabol.ml, lsp/compile_helper) are FORBIDDEN. If a track
  believes it needs a forbidden file, it STOPs and reports.
- Dossier + `SCRATCH/midnight-occurs-fix-2026-10-03/**` writable by both.
- No commits. Controller integrates.
- **Gates:** focused executables after each track; full OUnit suite once at
  the end, load-gated (5-min load < 40). Cross-line smoke: one UPLC-side
  compile per track (parser change affects every line).
- Verbatim before/after transcripts for the v4/v4b probes, sha-pinned.

## Deliverables

`EVIDENCE.md` (per-track sections, verbatim outputs), `REPORT.md`
(what changed, what stays open: full OCCURS lowering remains future work),
test diffs, source diffs.

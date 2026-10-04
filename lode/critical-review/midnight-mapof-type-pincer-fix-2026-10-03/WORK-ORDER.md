# WORK ORDER — Lane FIX1: MAP-OF destination type pincer (GAPS 2026-10-03 OPEN HIGH)

**Date:** 2026-10-03 · **Controller:** kimi (pane 0:4.1) · **Implementor:** mus (pane 0:4.2)
**Dossier:** `lode/critical-review/midnight-mapof-type-pincer-fix-2026-10-03/`
**Origin:** Lane DEMO dossier `lode/critical-review/midnight-ledger-loop-demo-2026-10-03/`
(commit `fc2a4c785`), proposal item 1; GAPS.md 2026-10-03 OPEN HIGH entry.

## Defect (controller-verified)

`src/validation/type_checker.ml` `classify_data_desc` (:60) classifies every
MAP-OF destination Alphanumeric (MAP-OF declarations carry no PIC/usage, so
they fall to the `:78-84` fallthrough). Every integer-valued map write dies
front-end with `TYPE004`/`TYPE001`, while the Midnight backend requires Uint
(`MIDNIGHT-TYPE-002`) — empty intersection via CLI. The shipped golden
`test/golden/midnight/map_insert_abi/map_insert_abi.cabol` exits 1 (TYPE004
at 20:4); unit tests pass only by bypassing the checker.

## Fix shape (prescribed)

In `classify_data_desc`, BEFORE the PIC-less fallthrough: when
`desc.map_of = Some { value_type }`, classify the destination by the
declared map value type — `MapInteger → Numeric`, `MapData → RawData`,
`MapBytestring → Alphanumeric` (AST: `src/common/ast.ml:138-146`).
Key typing stays with the backend (`MIDNIGHT-MAP-001`, proven precise by
Lane DEMO v2's per-iteration MAP-001s) — do not add key checks here.
Non-map classifications must be byte-identical in behavior.

## ACL (write exactly these, nothing else)

- `src/validation/type_checker.ml` (no .mli exists — none to change)
- `test/test_ox_d03_type_errors.ml` (existing module; assert new + retained
  cases there — `test_midnight.ml` and all dune files are codex-controller
  property during their programme; do NOT touch them)
- `lode/critical-review/midnight-mapof-type-pincer-fix-2026-10-03/**`
- `SCRATCH/midnight-mapof-fix-2026-10-03/**`

No commits. Controller integrates.

## Required evidence

1. **Regression tests** in `test_ox_d03_type_errors.ml`: INTEGER-map MOVE
   literal AND variable → no TYPE004/TYPE001; DATA-map ADD → no TYPE001;
   retained negative: numeric source → PIC X (non-map) destination still
   TYPE004.
2. **CLI before/after transcripts** (verbatim) for:
   `test/golden/midnight/map_insert_abi/map_insert_abi.cabol`,
   `SCRATCH/midnight-ledger-loop-2026-10-03/{literal-probe,add-probe,r7_ledger_map_loop-v1-final}.cabol`.
   Record each file's NEW terminal state after the fix — Ready, or the next
   honest blocker verbatim (both are legitimate; the v1 loop is expected to
   advance to a backend blocker, per Lane DEMO's blocker stack).
3. **Full OUnit suite** green: `dune build -j 1` +
   `OUNIT_RUNNER=sequential _build/default/test/test_midnight.exe` and the
   full repo suite. Load-gated: only when 5-min load < 40; until then run
   the focused executables (`test_ox_d03_type_errors.exe`,
   `test_validation.exe`).
4. **Cross-line smoke:** type_checker is shared with the UPLC line — CLI-
   compile one non-midnight MAP-OF example if one exists under examples/
   (grep; else record absence), plus the suite result covers the rest.

## STOP conditions

If the fix exposes downstream failures requiring backend changes
(codex-controller glue: `backend.ml`, `direct_zkir_*`, `exec_ir_emit`,
`midnight_js_package`, …), STOP after the front-end fix + evidence; record
the exact downstream blocker. Never touch files outside ACL.

## Deliverables

`EVIDENCE.md` (transcripts, test output, suite logs), `REPORT.md`
(what changed, what the golden's new terminal state is, what remains of the
GAPS entry's companion findings — items 2/3 stay held for codex, 4/5
queued).

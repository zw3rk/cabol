# Independent review r3 of lane 57 round 4 (9aaa387c8..371f1dac8)

Reviewer: Claude Fable (subagent), substituting for gpt-6.1-sol (out of quota), per the user's 2026-11-09 choice. Date 2026-11-09. Verbatim.

**Verdict: ACCEPT** (no blocking findings). 24/24 `test_d2.py` pass.

**1. G1 — env switch**
- Read in exactly one place, `src/common/check_policy.ml:122-126`, inside `with_d2_for_level`, which is the sole setter of the `d2` bit (all other sites only read `d2_on`). Unset → `getenv_opt` is `None` → falls through to the original level match; production output is byte-identical. Only the literal `"1"` enables it.
- CBL62 threads it per child via an `env` prefix (`test/reg_CBL62_operand_matrix.ml:562-577`, `:604`); the test process env is never mutated.
- Rules-on comparisons (`:7124-7137`) are untouched and run on HEAD without any switch; no pin values changed in the diff, so HEAD-vs-pin and HEAD-vs-base verdict assertions keep pre-D2 strength. Note pluc's exit code is the verdict (`eval_uplc_raw`), which already conflated check/evaluator rejects, so D2 could not have silently weakened them.
- Byte identity (`:7170-7181`) now compares HEAD(totprec, payload-shape, D2 all off) with the r13 base. Still meaningful: it fails loudly if any codegen delta other than those three exists. Only runs when `CABOL_MATRIX_BASE` is set (pre-existing).

**2. G2 — `equal --profile d2`**
- `_d2_equal_kind_only` (`guard.py:279-297`) requires both verdicts `"reject"` and kinds within `{check, evaluator}` and differing; `non_unit` or accept↔reject falls to `diffs`. Level gate (`:1176-1187`) requires both sides not below O3; `_argv_opts_below_o3` (`:635-662`) is strict for missing/unreadable argv, `-O0/1/2`, `--no-optimize`.
- Rows carry only `reject_kind` (`:372-377`), never a check name, so "reject vs a different named check" was already indistinguishable before this change; nothing new passes there.
- Symmetry is justified: `equal` compares sibling frontends with no temporal direction; each frontend drops probes at different sites. The directional guard stays in `compare` (`_fault_kind_only`, `:265-276`), so per-language regressions are still caught against baselines. A real regression (probe wrongly dropped where the value does not fault) surfaces as accept→diff; a wrongly dropped probe that happens to fault downstream is the inherent D2 blind spot, equally present in `compare`.

**3. G4 — unchecked-user-matrix**
- `check_unchecked_user_rows.py:71-83` mirrors the same rule; `strict_below_o3` per (reference, case) pair; missing row on one side (`None`) fails. Missing file: script exits 1 with a message (verified); `guard.py equal` on a missing file exits 2, so `test $? -le 1` fails the target (verified). Both matrices now build before any gate (`Makefile:1541-1551`), fixing the real pre-G4 defect (chain skipped the fault build).

**4. G3 — re-pins**
- 83/83 `.uplc`/`.uplc.map` pairs, no orphan. Sampled hello_world, vesting, amm_lp_mint: normalized token diffs show only probe removal (`error` 44→25, `case` 50→31; `chooseData`/`equalsData` 2→1 in amm_lp_mint, i.e. a chooseData-based probe) with size drops 4969→3757, 6243→5098, 4226→2883. New `v3_shape_tail` names are the `validate_exact_list` tailList-fault variant (`transform_v3_helpers.ml:30-45`) replacing the explicit-null one — D2 by construction.

**Nonblocking notes**
1. `_argv_opts_below_o3`: `compile_argv == []` or a trailing bare `-O` returns False (tolerant). Real compiles never emit these, but "unknown" should lean strict; one-line fix.
2. fd8126992 says 2 all-classes-off user rows now differ check↔evaluator between CABOL and PasCard but does not name rows or side. With fault-guards off `drop_guards` already drops (`transform_v3_helpers.ml:20-21`), so one frontend still emits a user-Data named check. Lawful under D2, but record which rows for the size story.
3. G3 value evidence is reject-only on generic spending contexts; for minting examples any generic context rejects, so it does not exercise accept paths. The re-pin is of the already-landed D2 core, not this delta, so acceptable; disclose as such.
4. G4's "FileNotFoundError" was already exit 1 (traceback); the fix is clearer diagnostics plus ordering, not a pass→fail change.

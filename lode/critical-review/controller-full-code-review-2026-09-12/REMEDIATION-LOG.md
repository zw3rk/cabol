# Remediation log — 2026-09-12 defect campaign

Append-only campaign log per `lode/GOAL-DEFECT-REMEDIATION-2026-09-12.md` §5.
One entry per phase; per item: ID → commit hash → test names → gate result.
The checklist file remains the single source of truth for item state.

## Phase 0 — Preflight (2026-09-13)

Discovery at campaign start: the P0 fixes, the H1–H4 CPS fixes, and the
H6/H9/H10/H14 gate wiring were **already landed** on
`integration/four-language-completion-20260908` immediately before the
checklist was committed (same review day, pre-campaign session). This log
records them as *verified-and-ticked*, not as new work.

Baseline:

- HEAD: `e57b844b4` (docs: GOAL defect-remediation campaign).
- Build: `nix develop -c dune build -j1` — result recorded below.
- Worker worktrees created fresh from HEAD: `cabol-{pascard,adabasic,karda,cardalog}-defects`,
  branches `family/{pascard,adabasic,karda,cardalog}-defects`.

Pre-campaign landings (verified by source inspection + committed tests):

| IDs | Commit | Tests landed with the fix |
|-----|--------|---------------------------|
| C1 | `48b420577` fix(preprocessor): COPY expansion failures fail closed | `test/test_preprocess_copy_fail.ml` (typed exception + CLI nonzero + circular COPY + real copybook expands), dune `(test)` stanza |
| C2, H1–H4 | `f9b7816ce` fix(cps): REDEFINES binder/offset, SET-88, CALL bytes, PERFORM mutations | `test/test_cps_review_c2_h4.ml` (free-var validator, base-offset map, VString absence, VByteString compare, PERFORM EVALUATE/SET-88 threading + CLI + eval), dune `(test)` stanza |
| C3 | `2070c9994` fix(uplc): fold divideInteger with floor division | `test/backend/test_divide_floor_fold.ml` ((-7)/2 → -4 at O0/O2/O3, 6/2 → 3, 7/(-2) → -4), dune `(test)` stanza |
| H14, H6, H9, H10 | `4da9135cc` fix(gates): unbreak warning-50 build; wire golden UPLC and family_driver | `scripts/check_golden_uplc.sh` + `make test-golden-uplc` (in `make test` + CI), family_driver `(test)` stanzas, CI census/parity/identity blocking steps, refreshed 96 goldens |

Known deviation to retrofit: the `+`/`−` tests above exist and are gated, but
the R tests do not yet carry the mandated `reg_<ID>_*` file names. Retrofit
planned as the first campaign commit; checklist ticks for C1–C3/H1–H4 wait for
it.

Baseline build result: **green** — `nix develop -c dune build -j1` exit 0
(2026-09-13, incremental on existing `_build`; no warnings-as-errors hits).

## Campaign start commit

- `5f38e188a` test(reg): per-ID reg_<ID>_* canaries for C1-C3 and H1-H4
  (test-law retrofit; all seven reg tests run green sequentially, none
  skipped; every assertion from the dissolved combined files preserved).
- Checklist ticks for H14, C1, C2, C3, H1, H2, H3, H4, H6, H9, H10, H12
  recorded with their pre-campaign fix hashes and test names.

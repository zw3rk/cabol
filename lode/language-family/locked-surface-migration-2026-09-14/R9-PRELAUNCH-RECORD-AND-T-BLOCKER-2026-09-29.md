# R9 prelaunch record and frozen-T transport blocker — 2026-09-29

Controller: this session (integration branch `integration/corpus-idiomatic-translation-20260917`).
Order: R9 execution and supervisor disposition order, commit `90219dc6beeecc0d1dc875754c5c767c674198b2`,
document SHA-256 `e218cb44b711fc2c08285fe6ec674c128438fa63b72ba32e055b17602839a194` (verified on
extraction). Independent review: ACCEPT, commit `e6fbb8976a3606a86bae8e9d738a1037887c8367`
(sole parent = the order commit), dossier REVIEW.md blob `8a0cebb1…`, bytes SHA-256
`0f754b68720685108581bf67d2f46ee487dbb433ed8704557852e925def9f7aa`.

## Prelaunch duties executed (1-4 complete, verified)

1. **Clean checkout projection recomputed** with the frozen Appendix S `checkout_projection`
   (R-2 `logs/HEAD` exclusion) against the live detached checkout
   `/private/tmp/cabol-stage1-rs-paid-measurement-r9-20260927`: canonical JSON
   (`sorted keys, indent=2, one final LF`) = **6498978 bytes, SHA-256
   `f63cdf4a688ab9c9…`** — byte-exact against the frozen baseline. No git command ran
   inside the checkout before this verification.
2. **External namespace populated** at `/private/tmp/stage1-rs-paid-measurement-r9-20260927`
   (0700): `inputs/` (0700) with exactly 33 mode-0600 static inputs, each byte-equal to its
   named git blob (all 33 pins verified at copy time); `measure.py` (25278, `27f38a89…`,
   derived from the freeze order's Appendix B conductor `ce51f180…` by exactly two whole-line
   substitutions `…astra-20260920` → `…r9-20260927`, each count exactly one);
   `admission.json` (711, `1837a593…`) and reference-only `outer-supervisor.py` (25574,
   `9278b099…`) from the measurement order's fences. Every byte pin-verified.
3. **Overlay materialized** in the checkout by byte writes only: `Makefile` (67428, `8f66cf58…`
   = HEAD blob + LF + freeze `## Prospective driver` make fence), `test/backend/dune` (4860,
   `1ae89872…` = HEAD blob + LF + lisp fence), `test/backend/test_residual_paid_integer.ml`
   (19314, `0a72109e…` = freeze Appendix A ocaml fence). Post-write
   `git status --porcelain=v1 --untracked-files=all --ignored` is exactly
   ` M Makefile`, ` M test/backend/dune`, `?? test/backend/test_residual_paid_integer.ml`.
4. **Fresh receipt/controller roots created**: `/private/tmp/stage1-rs-paid-materialization-r9-receipts-20260927`
   and `…/r9-controller-20260927`, both 0700, exactly empty.

## Duty 5 (transport) — BLOCKED by a frozen-T logic defect

Appendices extracted and pin-verified: L (711, `87df53f6…`), T (8446, `5a64f0cb…`) — both
AST-parseable. The L→T transport was invoked mechanically (`shlex.join` over the exact argv
`python3 -B -c L ORDER ORDER_SHA REVIEW REVIEW_SHA` from the order worktree). L authenticated
the order and exec'd T; **T failed deterministically at its own line-116 check**:

- Frozen T (SHA-256 `5a64f0cb…`, verified) computes `observed` from `EXT.rglob('*')`, which
  yields the `inputs/` directory itself as the bare key `inputs`.
- Line 114-115 REQUIRE `inputs/` present (mode 0700).
- Line 116 then requires `{k for k in observed if k != '.' and not k.startswith('inputs/')}`
  to equal exactly `{measure.py, admission.json, outer-supervisor.py}` — but the bare `inputs`
  key survives that filter, so the check is **unsatisfiable whenever `inputs/` exists**.
- Reproduced on the live namespace: LHS `['admission.json', 'inputs', 'measure.py',
  'outer-supervisor.py']` vs RHS without `inputs`. Deterministic.

## No execution attempt consumed

T failed at line 116, before its first write (`DEST.mkdir` is line 127). Verified after the run:
`execution/`, `outer/`, `run/`, checkout `_build/` all absent; external namespace unchanged;
fresh roots still exactly empty. The state is precisely duties 1-4 complete — the preserved
prelaunch state, not a partial attempt.

## Disposition required

Frozen T is hash-bound into the ACCEPTed R9 disposition, so it cannot be patched in place: per
the order's own law, a correction requires a **new reviewed disposition** (the R8→R9 precedent).
The correction is mechanically tiny — exclude the bare `inputs` directory key in T's line-116
set (e.g. filter `not (k == 'inputs' or k.startswith('inputs/'))`) — then re-freeze, re-review,
re-extract. The populated external namespace, overlay, fresh roots and clean-projection state
are preserved untouched for reuse by the corrected disposition.

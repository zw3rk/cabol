# Lane M-A round-3 review — gap-closure W2 (adabasic mul/div/mod)

reviewer: GLM-5.3 (gap-closure w2 round-3, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ma-gap01`, branch `family/ma-gap01`.
Round-2 dossier: `REVIEW-R2.md` (this directory), verdict REVISE with the
single blocking finding N1. Fix round = `a166cd5ee..HEAD` = 2 commits
(`024bc29cc` code+pin, `310fbf601` report). Whole lane = `ac04a625e..HEAD`.
Reviewed 2026-10-04. The reviewer never saw the fix worker's session; every
check below was executed in this fresh session unless marked "author-claimed,
not run". Nothing was written outside `/tmp`; nothing pushed.

## Verdict

**ACCEPT**. Round-2 N1 is genuinely fixed at the elaboration level: COMPUTE
now elaborates to its own `Core.Compute` binding kind, constructed at exactly
one site (the COMPUTE arm of `basic_check.ml`), and the arithmetic plan's walk
requires that kind — so the pure-legacy probe P3 is again `ABAS-E2401` with no
artifact, pinned by a new test. P1/P2/COMPUTE-positive behavior, fixture pins,
route exits, and all gates re-verified green. Scope, commit hygiene, and the
report's round-3 block all check out. One non-blocking note (preflight message
text) recorded below.

## 1. Scope, commits, hygiene — PASS

`git diff a166cd5ee..HEAD --name-only` = exactly 9 files:

- `src/adabasic/`: `adabasic_canonical_cli.ml`, `basic_check.ml`,
  `basic_core.ml`, `basic_core.mli`, `basic_core_explain.ml`,
  `basic_eval_validation.ml` (6 files)
- `test/adabasic/`: `test_adabasic.ml`, `test_ma_arith_operators.ml` (2 files)
- `lode/language-family/gap-closure-2026-10-03/lanes/MA-REPORT.md` — the same
  campaign lane report path rounds 1-2 established (touched by `4f43dc6a8`
  and `8eeeb151c` at base). No other file.

Exactly 2 new commits: `024bc29cc` (code+P3 pin), `310fbf601` (report
revision). Full commit bodies read in full — no `Co-authored-by:`,
`Generated-by:`, or any other attribution trailer in either. Not pushed:
`git branch -r --contains HEAD` is empty, no remote ref matches `ma-gap`,
and `family/ma-gap01` has no upstream.

## 2. The Compute kind is COMPUTE-only — PASS

Two distinct `Compute` types exist; only the second is new:

- `syntax_ast.ml:98` `Compute of identifier * type_name * expr` — the
  pre-existing surface-syntax statement node.
- `basic_core.ml:95` / `basic_core.mli:100` `| Compute` — the new Core
  binding kind (round-3 delta).

Construction audit (repo-wide grep over `src/` + `test/`, qualified and bare
forms): `kind = Basic_core.Compute` is constructed at **exactly one site** —
`basic_check.ml:1320`, inside the `| Compute (name, type_name,
source_expression)` arm at `:1301`. Every other occurrence is a pattern arm
or comparison: `basic_check.ml:528` (immutable_kind), `adabasic_canonical_
cli.ml:780` (plan walk guard), `basic_core_explain.ml:269` (renderer),
`basic_eval_validation.ml:711` (preflight), `test_adabasic.ml:7057` (a3a
shape mirror).

Legacy paths cannot set it:

- LET: `basic_check.ml:728-730` passes `Basic_core.Let` to
  `check_binding_declaration`, which forwards the kind verbatim to
  `bind_checked_declaration` (`:807-855`, `{ … kind; … }` with no override);
  its only caller is that LET arm.
- CONST: `check_const_declaration` (`:828-847`) passes `Basic_core.Const`.
- All other `kind = ` constructions in `basic_check.ml` are `Parameter`,
  `Dim` (`:712`), or `Loop_variable` (`:1392`).
- All binding-record synthesis outside `basic_check.ml`
  (`basic_context_residual.ml:290,396`, `basic_eval_validation.ml:858`,
  `basic_value_residual.ml:774`, `basic_eval.ml:633`) uses
  `kind = Parameter`. (`basic_check_function.ml:32` builds a
  parameter-signature record with no `kind` field — not a binding.)

So no LET/CONST/DIM (or any residual-synthesized) path can produce a
Compute-kind bind. If it could, this would be REJECT-grade; it cannot.

## 3. Probes (run by this reviewer, /tmp/ma-r3-rev) — PASS

Programs written to /tmp, compiled via
`direnv exec . dune exec adabasic -- compile <file>` in the worktree
environment:

- **P3** (`PARAMETER A AS INT / LET X = A + 1 / REQUIRE X >= A / ACCEPT`):
  **exit 1**, `p3.abas:5:1: error: [ABAS-LOWER] [ABAS-E2401] checked
  validator body has no supported AdaBasic lowering`, **no artifact** —
  including with an explicit `-o` (no file written). The round-2 N1 breach
  is closed.
- **P1** (two PARAMETERs, `REQUIRE A >= B`, ACCEPT): **exit 1**, `ABAS-E2401`,
  no artifact.
- **P2** (`PARAMETER A AS INT / ACCEPT`): **exit 0**, artifact **19052
  bytes**, `shasum -a 256` =
  `4665940ea40a0452520f117425068f29277af2d766f481beca171cd784c7bd09` —
  exact match to the base pin.
- **COMPUTE-positive** (`PARAMETER A AS INT / COMPUTE X AS INT = A * 7 /
  REQUIRE X >= 14 / ACCEPT`): **exit 0**, 414-byte artifact containing
  `(builtin multiplyInteger)` (binder `adabasic_computed_1_9`,
  `lessThanEqualsInteger` vs `con integer 14`).

Pre-fix reproduction at `a166cd5ee` (exit 0, 415-byte artifact with
`addInteger` + `lessThanEqualsInteger`) is author-claimed, not re-run by me;
it is the round-2 reviewer's own recorded breach, and the diff mechanism
confirms it statically (the walk at round-2 HEAD keyed on `Core.Let`, and
COMPUTE then elaborated to `Let`). Post-fix behavior verified empirically.

## 4. Ripple arms — PASS, all additive

- **Plan walk** (`adabasic_canonical_cli.ml:780`): the Bind arm's guard
  changed `binding.Core.kind = Core.Let` → `= Core.Compute` (plus Integer
  type and arith-expression guards, unchanged). Strictly tightens: a Let-kind
  bind no longer satisfies the arm, so pure-LET bodies fall through to the
  legacy routes (hence P3's E2401). Pre-existing COMPUTE programs keep the
  plan route (positive probe).
- **`immutable_kind`** (`basic_check.ml:528`): additive naming arm
  `| Basic_core.Compute -> "COMPUTE binding"`. Assignment immutability is
  enforced deny-by-default at `:1345` (`binding.kind <> Basic_core.Dim ->
  error`), so Compute is immutable like Let/Const, and this arm is required
  to render that error (without it the path would raise Match_failure).
  LET/CONST naming unchanged.
- **Explain renderer** (`basic_core_explain.ml:269`): additive arm
  `| Basic_core.Compute -> "COMPUTE"`; required for exhaustiveness after the
  constructor addition. LET/CONST/PARAMETER/DIM rendering unchanged.
- **Bind preflight** (`basic_eval_validation.ml:707-712`): accepts exactly
  `{Let, Const, Compute}`; a Bind of any other kind (Parameter, Dim,
  Loop_variable) still errors. The acceptance surface widened by exactly the
  COMPUTE-only kind, so no legacy body gains a new acceptance path — bodies
  with no LET/CONST/COMPUTE bind are still rejected.
- **a3a shape** (`test_adabasic.ml:7057`): additive arm in the test-side
  binding-kind shape mirror.

## 5. Tests — PASS (serialized, host-load law)

- `dune build -j 1` → exit 0 (warnings are pre-existing menhir conflicts).
- `dune exec test/adabasic/test_ma_arith_operators.exe` →
  `Ran: 25 tests in: 0.18 seconds. OK` — includes the new pin
  `chain-additive-only-legacy-let-arith-stays-e2401`, which spells the exact
  N1 program and asserts no artifacts plus the `[ABAS-E2401]` diagnostic.
- `dune runtest test/adabasic --force -j 1` → exit 0; tails:
  `Ran: 12 tests … OK` / `Ran: 25 tests … OK` / `Ran: 10 tests … OK`.
- `dune runtest test/family --force -j 1` → exit 0; tails:
  `Ran: 18 … OK` / `Ran: 16 … OK` / `Ran: 31 … OK`.

## 6. Report accuracy — PASS

The round-3 block of `MA-REPORT.md` matches what I verified, item for item:
P3 exit 1 with the E2401 refusal at 5:1 and no artifacts; P1/P2 unchanged;
P2 19052 bytes, sha `4665940e…c7bd09`; the COMPUTE-positive probe routing
through the plan with `multiplyInteger`; suite counts 12/25/10 and 18/16/31;
the §2 additive-only claim now true at the elaboration level (the walk
requires COMPUTE's own `Core.Compute` kind, which legacy `LET` does not
produce); §6.2's round-3 correction-of-the-round-2-correction present and
accurate; the "8 src/adabasic + test/adabasic files" count for the code
commit is correct (6 + 2).

## 7. Fixture pins — PASS

`test/family/locked_fc01/family_vesting_claim.*`, `shasum -a 256`:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  .cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  .pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  .abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  .karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  .clog
```

All five byte-identical to the pinned table (no fixture path is touched by
the round-3 diff). Five route exits, all locking as recorded:
`cabol parse` / `pascard parse` / `adabasic parse` / `karda check` /
`cardalog check` → **1 / 1 / 1 / 1 / 1**.

## Findings

- **N-blocking: none.**
- **Non-blocking note (no action required):** the eval-validation preflight
  message for a Bind whose kind is not Let/Const/Compute changed text from
  "BIND must contain LET or CONST" to "BIND must contain LET, CONST, or
  COMPUTE" (`basic_eval_validation.ml:711`). Diagnostic-string-only; the
  rejecting behavior is unchanged and the acceptance surface widened by
  exactly the COMPUTE-only kind.

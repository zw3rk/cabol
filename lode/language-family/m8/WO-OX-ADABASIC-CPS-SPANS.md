# WORK ORDER — AdaBasic / migrate real CPS source spans

**Lane:** `adabasic`
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-adabasic-cps-spans-r1`
**Branch:** `family/adabasic-cps-spans-r1`
**ACL (write only):** `src/adabasic`, `test/adabasic`, `examples/adabasic`
**Planning state:** dispatch only after the reviewed located-CPS substrate is
merged and the lane is re-pinned to that integration base

## Goal

Carry real AdaBasic syntax locations into located CPS while preserving the
installed `Basic_ir` shapes and all deliberately map-disabled routes.

## Acceptance

1. Start with a repeated-use source-map red test. Carry `Syntax_ast` and
   `Basic_core` spans through a parallel location sidecar into `Basic_ir`; do
   not add public record fields.
2. Update the frontend-owned `Basic_ir` CPS walker to handle `TLocated`
   transparently. Raw public `Basic_ir` programs remain valid and unlocated.
3. Migrate FC01/FC03/FC05, signer, and vesting residual attribution. Require an
   explicit-versus-derived differential before removing existing tables.
4. Explicit tables win per name. Derived entries fill only missing names and
   qualify only when their filename exactly matches an input source path.
5. Keep simple hand-residual and smoke routes map-disabled. A synthetic span
   may support diagnostics but never published map provenance.
   Inventory `basic_ir`, `residual`, `residual_sc_surface`, `smoke`, FC01/03/05
   residuals, signer, vesting, and signer runtime explicitly; classify every
   public route as real, unlocated, or disabled.
6. Pin O0/O1/O2/O3 ordering, byte-stable UPLC, raw-IR compatibility, exact output
   path, and disabled-route `None`. Commit when green.

Do not refresh published maps in-lane. `test-example-sourcemaps` must pass when
bytes stay unchanged. If it fails only because a retained candidate map is
more precise, report the exact diff to the controller and leave refresh to the
approved final integration step.

```sh
timeout 1200 dune build @test/adabasic/runtest --force
timeout 1800 make test-adabasic
timeout 1800 make examples-adabasic
timeout 1800 make test-golden-sourcemaps
timeout 1800 make test-example-sourcemaps
git diff --check
```

## Non-goals

- Installed `Basic_ir` shape changes
- Canonical-default, `END IF`, or dead-library decisions
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

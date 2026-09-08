# WORK ORDER — PasCard / migrate real CPS source spans

**Lane:** `pascard`
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-pascard-cps-spans-r1`
**Branch:** `family/pascard-cps-spans-r1`
**ACL (write only):** `src/pascard`, `test/pascard`, `examples/pascard`
**Planning state:** dispatch only after the reviewed located-CPS substrate is
merged and the lane is re-pinned to that integration base

## Goal

Carry real PasCard source locations into located CPS without changing public
PasCard AST record or variant shapes. Replace explicit map attribution only
when an exact differential proves that the new route is at least as precise.

## Acceptance

1. Add failing repeated-use V1 map tests with a real input path and exact line
   and column. Carry V1 parser locations through a parallel sidecar or located
   lowering route; do not add fields to the installed `Ast` variants.
2. Migrate canonical V2 and recovery-vault routes from explicit fragment tables
   to located CPS. Require explicit-versus-derived map differentials before
   deleting any table.
3. Explicit tables win per name. Derived CPS entries fill only missing names;
   never concatenate duplicate use queues. A derived entry qualifies only when
   its filename exactly matches a nonempty input `source_files.path`.
4. Keep programmatic AST, smoke, bound-collection, datum-bound, and script-
   record routes unlocated or map-disabled until they have real parsed source.
   No emitted map may contain a synthetic filename.
   Inventory `lower`, `smoke`, `bound_coll`, `datum_bound`, `script_record`,
   `canonical_v2`, and `recovery_vault` explicitly; classify every public
   route as real, unlocated, or disabled.
5. Pin O0/O1/O2/O3 repeated-use ordering, byte-stable UPLC, exact output-file
   provenance, and disabled-route `None`.
6. Commit when green.

Do not refresh published maps in-lane. `test-example-sourcemaps` must pass when
bytes stay unchanged. If it fails only because a retained candidate map is
more precise, report the exact diff to the controller and leave refresh to the
approved final integration step.

```sh
timeout 1200 dune build @test/pascard/runtest --force
timeout 1800 make test-pascard
timeout 1800 make examples-pascard
timeout 1800 make test-golden-sourcemaps
timeout 1800 make test-example-sourcemaps
git diff --check
```

## Non-goals

- Public PasCard AST shape changes
- Treating synthetic fixture spans as map evidence
- Default-version migration or unrelated language work
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

# WORK ORDER — Karda / replace fabricated map locations

**Lane:** `karda`
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-karda-cps-spans-r1`
**Branch:** `family/karda-cps-spans-r1`
**ACL (write only):** `src/karda`, `test/karda`, `examples/karda`
**Planning state:** dispatch only after the reviewed located-CPS substrate is
merged and the lane is re-pinned to that integration base

## Goal

Carry existing Karda syntax, typed, and Array IR spans into located CPS. Remove
fabricated fusion-map locations as evidence without changing public
programmatic Array Core shapes.

## Acceptance

1. Start with red tests that reject `karda:fusion:<name>` and fixed lines 1–3
   as source evidence. Pin exact real source coordinates for repeated fusion
   uses at O0/O1/O3.
2. Pass existing `Syntax`, checked, and `Array_ir` spans into the located
   builder path. Keep public programmatic `Array_core` constructors unlocated.
3. Rebuild fusion maps from real parsed syntax. If a programmatic route has no
   real source, mark its map unavailable instead of fabricating coordinates.
4. Migrate live FC01/FC03/FC05 and checked residual routes. Require an
   explicit-versus-derived map differential before deleting existing tables.
   Keep hand-built routes disabled.
   Inventory `array_core`, FC01/03/05 CPS/live, `surface`, `narrowing`,
   `script_argument`, and `smoke` explicitly; classify every public route as
   real, unlocated, or disabled.
5. Explicit tables win per name. Derived entries fill missing names only and
   qualify only when their filename exactly matches an input source path.
6. Pin byte-stable UPLC, exact output-file provenance, O0/O1/O2/O3 repeated-use
   ordering, and disabled-route `None`. Commit when green.

Do not refresh published maps in-lane. `test-example-sourcemaps` must pass when
bytes stay unchanged. If it fails only because a retained candidate map is
more precise, report the exact diff to the controller and leave refresh to the
approved final integration step.

```sh
timeout 1200 dune build @test/karda/runtest --force
timeout 1800 make test-karda
timeout 1800 make examples-karda
timeout 1800 make test-golden-sourcemaps
timeout 1800 make test-example-sourcemaps
git diff --check
```

## Non-goals

- Public Array Core shape changes
- Generic array lowering, depth-apply, or CLI/product decisions
- Treating synthetic spans as map evidence
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

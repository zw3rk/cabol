# WORK ORDER — CardaLog / migrate real CPS source spans

**Lane:** `cardalog`
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1`
**Branch:** `family/cardalog-cps-spans-r1`
**ACL (write only):** `src/cardalog`, `test/cardalog`, `examples/cardalog`
**Planning state:** dispatch only after the reviewed located-CPS substrate is
merged and the lane is re-pinned to that integration base

## Goal

Carry real CardaLog live-route and bounded-auth source locations into located
CPS. Keep every fixture or programmatic route without parsed source explicitly
unlocated and map-disabled.

## Acceptance

1. Start with exact live-site and repeated-use map reds for bounded auth and
   live FC01/FC03/FC05.
2. Migrate those fragment sites to located CPS. Update every frontend-owned
   RelCore or Facts CPS walker to handle `TLocated` transparently.
3. Require explicit-versus-derived map differentials before deleting existing
   tables. Explicit tables win per name; derived entries fill missing names
   only and qualify only when the filename exactly matches an input path.
4. Keep RelCore, fixture, Facts, and smoke routes unlocated and map-disabled
   unless a later route supplies real parsed syntax. No emitted map may name a
   synthetic CardaLog source.
   Inventory `relcore`, `facts`, fixture/live FC01/03/05, bounded auth,
   residual surface/narrowing, and `smoke` explicitly; classify every public
   route as real, unlocated, or disabled.
5. Pin O0/O1/O2/O3 repeated-use ordering, byte-stable UPLC, exact output-file
   provenance, and fixture/RelCore `None`. Commit when green.

Do not refresh published maps in-lane. `test-example-sourcemaps` must pass when
bytes stay unchanged. If it fails only because a retained candidate map is
more precise, report the exact diff to the controller and leave refresh to the
approved final integration step.

```sh
timeout 1200 dune build @test/cardalog/runtest --force
timeout 1800 make test-cardalog
timeout 1800 make examples-cardalog
timeout 1800 make test-golden-sourcemaps
timeout 1800 make test-example-sourcemaps
git diff --check
```

## Non-goals

- Enabling maps for source-free programmatic routes
- Generic retained Horn/aggregate lowering or other CardaLog features
- Treating synthetic spans as map evidence
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

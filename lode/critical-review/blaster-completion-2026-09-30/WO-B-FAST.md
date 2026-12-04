# WO-B-FAST — hermetic fast aggregate, integration split, CI wiring

Incorporates `WORK-ORDER-COMMON.md`. Frozen shape: `interfaces-freeze.md`
v1.1 §7.

- **Task ID:** B-FAST. **Objective:** add the self-documenting
  `test-blaster-fast` Make aggregate (hermetic, no Nix realization) including
  the Wave-B unit additions, split Nix-requiring checks into
  `test-blaster-fast-integration` with a realize-once prerequisite and
  precise diagnostic, and run the fast aggregate in CI.
- **Worktree / branch:** `blaster/bfast-20260930` @
  `~/Projects/zw3rk/cabol-blaster-bfast-20260930` (base: post-B-integration
  HEAD at dispatch — after B-SEL/B-ENV/B-HB/B-CAP/B-ID are integrated).
- **Allowed writes:** `Makefile`, `.github/workflows/ci.yml` (sole owner of
  both for this wave).
- **Forbidden:** everything else. You aggregate existing targets; you do not
  edit any test script.
- **Aggregate contents (§7):** OCaml generator suite (`dune exec -j 1 --
  test/test_blaster_theorem.exe -runner sequential` — invoked via
  `nix develop -c` exactly as the plan's command), status drift/vacuity/
  anti-fake-close + self-test + the status-v3 unit
  (`scripts/test_blaster_status_v3_unit.py`), provenance-v2 unit
  (`scripts/test_blaster_provenance_v2_unit.py`), axiom-policy unit +
  policy-driven structural checker (`scripts/test_blaster_axiom_policy_unit.sh`
  + `check_blaster_axiom_allowlist.py`), selector strictness (B-SEL), manifest
  validator + runner, workspace lock, prep-CEK qualification unit + matrix
  unit (B-ENV), structural integrity incl. repaired heartbeat + new pin
  subcheck (B-HB), direct-matrix caps unit (B-CAP), generator-identity unit
  (B-ID, tree/diff logic only — NOT the 24-project generation), pin
  fidelity, residual structural checks. Generator identity (real generation)
  joins only at B4 exit — keep it out and say so in the target's doc comment.
  Later waves add their units to the aggregate (C4 mutation suite, F campaign
  unit, D theorem executables) — add the ones that exist at your base.
- **Integration subtarget:** `test-blaster-fast-integration` realizes
  `.#blaster-proof-tools` once (nix build, bounded by the caller) or fails
  with a precise prerequisite diagnostic naming the missing derivation; it
  contains exactly the checks that need realized Nix outputs.
- **CI:** add the fast aggregate to `.github/workflows/ci.yml` as its own
  step (existing steps untouched).
- **Failing test to demonstrate first:** `make test-blaster-fast` does not
  exist (red by absence — record `No rule to make target`), then green; the
  aggregate must FAIL if any component fails (prove by temporarily breaking
  one component in a scratch invocation — e.g. run with a component's env
  forced to fail — without editing the component files).
- **Bounded verification commands:** `make -n test-blaster-fast` (dry run
  inspection), `timeout 1500 make test-blaster-fast` (full aggregate — the
  OCaml suite dominates; `-j 1` passed through per plan), `make -n
  test-blaster-fast-integration`. Do NOT run the integration target (Nix
  realization is controller-scheduled).
- **Non-goals:** no changes to component scripts, no generator identity
  generation, no heavy Nix builds, no new test logic.

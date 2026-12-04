# CardaLog public-profile R2 cleared review — REJECT — 2026-08-31

## Review identity

- Verdict: **REJECT**
- Review mode: cleared, independent, read-only, GPT-5.6-sol xhigh
- Candidate branch: `approval/cardalog-public-profile-remediation`
- Candidate base: `cad86352cd8c9f539b420f7ecfdc8b05e4acda52`
- Candidate head: `0444c15b88d05ffe9d44d78467852e00665dd2c3`
- Candidate tree: `b724dd067e48f8a4ff6d6602b247520f4e41e234`
- Candidate status: clean

The review made no source, test, example, or build-system change.

## Findings

### HIGH — retained diagnostic boundary is incomplete

The focused profile checks only positive spans, not exact native coordinates.
It does not retain an exact typed-syntax failure or the required exact
residual-whitespace `CLOG-RESIDUAL-SC` span. It compares direct and CLI
outcomes only for successful compiles, not the failure phase, code, origin,
and exact span. The ten `@@@` probes require only a `CLOG-` prefix instead of
their authoritative code and span.

### HIGH — transaction and invariance matrix is incomplete

The retained tests omit:

- predicate-name and irrelevant-fact invariance;
- an unwritable-parent failure;
- a forced source-map/artifact-validation failure seam;
- all ten future-path alias output pairs; and
- all five symlinked-source/source-output combinations.

These cases are explicit TDD requirements in the work order.

### MEDIUM — prescribed retained executable is absent

The exact command

```sh
timeout 1200 nix develop -c dune exec \
  test/cardalog/test_l4_public_compile.exe -- -runner sequential
```

exits 1 because the executable does not exist. The replacement suites pass,
but do not satisfy the named retained gate.

### MEDIUM — installed public API is wider than approved

`Cardalog_tooling.compile_public_structured` is justified. The candidate also
installs new `For_tooling` interfaces in `Bounded_auth_cps`,
`Bounded_auth_plan`, `Cardano_relations`, `Fc05_dispatch_family`, and
`Fc06_dispatch_family`. The work order approved one additive structured
tooling entry point, not these five implementation seams.

### LOW — the RED commit includes a production stub

`f15a1e8304548fcdedb4d5c198664785ac64ae82` adds the tests, the public
`compile_public_structured` declaration, and a production stub. It establishes
a failing runtime boundary, but is not a literal tests-before-production RED.

## Verified improvements

- All ten production-census routes compile successfully and silently.
- Each successful route produces five distinct, coherent regular files.
- Pretty, compact, map, fingerprint, and double-CBOR blueprint agree.
- Source Map v3 has the requested file and source, valid generated text, and
  located mappings.
- Exact, normalized, inode, and tested symlink aliases are rejected without
  source damage.
- Forced rename failures 2–5 restore sentinels and leave no residue.
- The exact CLI calls the structured public tooling route.
- The typed route parses and checks once, then retains the checked program.
- `pluc` is bounded and contained.
- Legacy O1 behavior, H11, and the installed three-field API remain compatible.
- ACL, diff, and prohibited-trailer checks pass.

## Gate evidence

- `dune build @install`: pass.
- Replacement public-profile suites: 8/8 and 13/13.
- `make test-cardalog`: pass, 662 tests.
- `make examples-cardalog`: pass, five examples.
- H11/API gates: 60/60, 6/6, 1/1, and 2/2.
- Family portfolio: 27/27.
- Native identity: 4/4.
- L4 route runner: 12/12.
- Clean archive: `@install`, 8/8, and 13/13 pass.
- Aggregate public compile reaches the external Karda `--source` blocker.
- `git diff --check`, ACL, and trailer scan: pass.

## Required R3 boundary

The next candidate must close every finding above while preserving every
verified improvement. It must expose only the approved additive public API,
provide the exact named gate, and return a complete clean-archive handoff for a
different cleared reviewer.

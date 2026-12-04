# CardaLog config-request R2 — ready for independent review

Candidate: `ee3f54085858f0ad95faec7b2d816faba3499837`, clean.
R2 base: `0a8b39e6533b1a1da828a837de15951a0609be6f`.
Original config-repair base: `27eb489efc1b4ab1161e503e24325eb141403032`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-astra-completion-20260908`.

## Finding addressed

The independent REQUEST CHANGES was correct. The prior optimization-only context reached every resolved narrowing mode. For Fixture_residual, the shared backend has no O3 minimum, so forwarding O0/O2/O3 changed real artifacts beyond the approved diagnostic repair. The prior no-artifact-change claim was too broad and is retracted for that candidate. The independent report is preserved in the root campaign dossier as CARDALOG-CONFIG-REQUEST-INDEPENDENT-ASTRA-REVIEW.md.

R2 changes only the private config selection in residual_sc_narrowing.ml: the forwarded unmapped request is read only when resolved residual_mode equals Arts.Residual. Every other unmapped mode retains O1. A mapped output context still wins exactly as before. No other config fields, mode resolution, CPS construction, source maps, backend policy, public signatures or CLI paths change.

## Commits and frozen tests

- `ef98fe375`: additive test-only RED. Four Fixture_residual cases for O0/O1/O2/O3; existing seven origin tests and four request-diagnostic tests are preserved byte for byte. An automated removal of the new function/registrations reproduces the entire old test file exactly; attestation.json records this check.
- `ee3f54085`: source-only GREEN; one guarded case and fallback in residual_sc_narrowing.ml (3 additions, 2 removals). No private context expansion or installed module change.

The new tests use the exact existing B05 spending source with mode(fixture_residual). They require a valid absent-config baseline with effective O1, Fixture_residual stamp and None map, then compare each explicit no-map result to the complete baseline outcome: UPLC AST, pretty/compact text, structural report, fingerprint, mode, effective optimization, map, and diagnostics. No field is filtered from this fixture comparison.

Paired controls compare implicit and explicit Residual complete outcomes, check mapped Fixture_residual still honors each requested level and emits a map, and interleave fixture/mapped/residual calls before repeating complete outcome comparisons and absent defaults. Existing four request tests still assert exact O0/O1/O2 force text, no spurious O3 force, effective O3, raw artifact equality and map policy. The original seven remain unchanged.

## Exact RED/GREEN

Both frozen RED and GREEN used the existing Nix-provided environment:

```sh
timeout 180 dune exec -j1 test/cardalog/test_b05_origins.exe -- -runner sequential
```

Outer subprocess timeout: 185 seconds.

- Frozen RED: exit 1, 15 cases, exactly 3 failures: Fixture_residual O0/O2/O3 complete-artifact preservation. O1 and all 11 previous cases passed. 12.8157 seconds including build, OUnit 9.02 seconds. `red-final.{json,stdout,stderr}`.
- GREEN: exit 0, 15/15. 27.6783 seconds including incremental build, OUnit 19.75 seconds. `green.{json,stdout,stderr}`.
- `git diff --check`: exit 0. Final tree clean.

A pre-commit draft prefixed mode(residual). and required entire-outcome equality against the source without that extra first line. That control failed even though pretty/compact hashes, effective level and printed diagnostics matched. The generated AST can retain locations (Uplc_ast.TLocated); comparing whole outcomes across moved source tokens was unnecessary for this diagnostic contract. The final control appends the directive, leaves existing token coordinates in place, and preserves the same complete-equality assertion. It passed before the implementation fix. Initial four-failure RED and detailed comparison output remain in red.* and explicit-mode-diagnostic.*. No original/protected assertion was changed, and this was not treated as another production bug.

## Public interface and scope evidence

Full current `ocamlc.opt -i` output was generated for residual_sc_narrowing, residual_sc_surface and surface using the exact existing independent review include paths. Each command had a 30-second limit and exited 0. All three complete outputs still match the unchanged H11 protected hashes:

- residual_sc_narrowing: b37d938cc41caf0ec241b9849ee12bdd
- residual_sc_surface: 24f4fc9bd1f602a29cb837ab2cd25403
- surface: eac066ee214c0af817f2b765c47d0f82

Commands, stdout bytes, stderr and digests are in interfaces.json and the three .inferred.mli files. No public source-interface growth or expected-hash update. This is not a raw-CMI identity or installed-client/archive qualification.

No source other than src/cardalog/residual_sc_narrowing.ml changed in R2. The test addition is confined to test/cardalog/test_b05_origins.ml. No .mli, Dune, example, map, golden, FE other lane, shared backend, protected test, or artifact record edit. No push.

## Handoff and limits

Evidence directory: `/private/tmp/cabol-completion-20260908/cardalog-config-request-r2/`.
Candidate source/test/native executable SHA256 and unchanged previous-test attestation are in attestation.json. The original review and prior candidate remain immutable.

Ready for fresh independent review of `0a8b39e65..ee3f54085`, with the combined diagnostic repair assessed over `27eb489ef..ee3f54085`. The fix restores historical Fixture_residual behavior; it does not approve general config compliance for other fields/modes. Host_fold/other unmapped modes take the explicit O1 fallback by source inspection; the new executable matrix covers Fixture_residual and default/explicit Residual only.

No full install, full lane, installed byte/native-client, external CLI corpus, frozen-map gate, or performance qualification was run. Controller scheduling reserved heavyweight gates for Karda. The 15-case native test and full affected inferred-interface checks are the bounded evidence here. Existing source/API/artifact gate obligations remain for the controller's next admitted slot; no oracle refresh is proposed.

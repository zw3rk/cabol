# Karda B05 — cleared GPT-5.6-sol xhigh review

REQUEST CHANGES

Reviewed candidate `e74ed58f488f0d5fc81b2faac0ae6c9e168ebd38` against base `504370356ec33af49b12fdfc7c3de79270f61538`. I made no edits, commits, or pushes.

Blocking findings:

1. O0–O3 repeated-use proof is vacuous and was weakened after the red commit.

   - [test_ox_cps_spans.ml:565](/Users/angerman/Projects/zw3rk/cabol-karda-cps-spans-r1/test/karda/test_ox_cps_spans.ml:565) accepts `None | Some [] -> ()`.
   - A read-only probe through the same FC01 compile/decode path found zero exact `matches` mappings at O0, O1, O2, and O3.
   - The green commit also replaced exact mapped-name equality with an intersection-only comparison at lines 544–555.
   - [cps_spans.ml:87](/Users/angerman/Projects/zw3rk/cabol-karda-cps-spans-r1/src/karda/cps_spans.ml:87) applies `last_wins` before building both `loc_map` and `use_locs`. This collapses repeated same-name derived locations and cannot preserve their order.
   - Therefore the required exact, nonempty, same-name repeated-use sequence is not proved or implemented.

2. Public Karda CMI compatibility is broken.

   - Adding `cps_spans` to `private_modules` still adds this public wrapper alias:
     `module Cps_spans = Cabol_karda__Cps_spans`.
   - Installed-client probe result:
     `The module "Cabol_karda.Cps_spans" is an alias for module "Cabol_karda__Cps_spans", which is missing`.
   - Every one of the 34 public Karda CMI self CRCs changed. Controls in unchanged backend and CPS packages remained identical.
   - Examples:
     - `Cabol_karda`: `3d289531...` → `b821d3eb...`
     - `Cabol_karda__Fc05_cps`: `b33a77b6...` → `7025c3b0...`
   - The generated wrapper differs from base only by the new `Cps_spans` alias, confirming the source of the package-wide drift.
   - `Fc05_cps` is not listed in `private_modules`, despite its “Private” comment. Its public inferred `program` signature also gained required argument `~loc` at [fc05_cps.ml:13](/Users/angerman/Projects/zw3rk/cabol-karda-cps-spans-r1/src/karda/fc05_cps.ml:13).

3. Missing-derived merge behavior is not substantively tested.

   - Explicit precedence is covered and appears correct.
   - No test starts with an explicit table missing a name and proves that ordered, repeated derived entries fill it.
   - Current location attachment is driven from the explicit table, so the integration tests do not exercise a genuine missing-derived differential.

4. The complete tree still has a non-transparent production CPS walker.

   - [basic_ir.ml:1084](/Users/angerman/Projects/zw3rk/cabol-karda-cps-spans-r1/src/adabasic/basic_ir.ml:1084) does not handle `TLocated`.
   - This is inherited from the requested base, but it blocks full, install, golden, example-map, and installed-source-client gates.

Positive evidence:

- Red commit `b3962268`: focused suite genuinely failed 12/17.
- Head focused suite: 17/17 passed.
- No runtime `karda:fusion:*` location remains.
- Programmatic fusion and smoke/narrowing/script-argument maps are `None`.
- Public `Array_core` constructor shape remains unchanged and unlocated.
- Explicit map coordinates and output-file provenance use real input paths.
- Located versus stripped FC01 UPLC passes for pretty and compact output.
- All five Karda example UPLC SHA-256 values are identical between base and candidate.
- ACL is clean: all changed files are under `src/karda` or `test/karda`.
- No golden or published map was refreshed.
- `git diff --check` passed.
- Candidate status is clean.
- Commit messages contain no attribution trailers.

Gate outcomes:

- `nix develop -c timeout 1200 dune exec --no-print-directory test/karda/test_ox_cps_spans.exe`
  - Red: failed 12/17.
  - Head: passed 17/17.
- `nix develop -c timeout 1800 make test-karda`
  - Head: failed on the inherited AdaBasic `TLocated` exhaustiveness error.
  - Base: failed on the same AdaBasic error, plus Karda test walkers repaired by this candidate.
- `nix develop -c timeout 1800 make examples-karda`
  - Passed on base and head; five output hashes match exactly.
- `nix develop -c timeout 1800 make test-golden-sourcemaps`
  - Base and head both failed while building the compiler.
- `nix develop -c timeout 1800 make test-example-sourcemaps`
  - Head failed on inherited AdaBasic and PasCard walkers.
  - Base had those failures plus the Karda test walkers repaired here.
- `nix develop -c timeout 1200 dune build @install`
  - Base and head both failed at the same AdaBasic production walker.
- `test_fl_w2_installed_client.exe`
  - Passed 8/8 on base and head, but does not inventory the new alias or pin CMI identity.
- `test_installed_source_truth_client.exe`
  - Base and head both failed on the inherited AdaBasic walker.

Required repair:

- Keep an ordered duplicate-preserving derived `use_locs` queue separate from the one-location-per-name `loc_map`.
- Require at least two exact `matches` mappings at each O0–O3 level and compare their full ordered coordinate lists.
- Remove the post-red test weakening.
- Add a real missing-derived versus explicit-precedence differential.
- Prevent `Cps_spans` from entering the wrapped public alias/CMI boundary.
- Preserve or properly privatize the existing `Fc05_cps.program` API.
- Repair the remaining `TLocated` walkers so install and publication gates can run.

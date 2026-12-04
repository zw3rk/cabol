VERDICT: **FAIL — repair required; not ready to finalize.**

The RelCore exact-integer design is mostly faithful and compiles alone. The Surface migration is incomplete, so neither focused executable builds.

### Blocking findings

1. First observed compiler error:

   - `surface.ml:501` still calls legacy `parse_int_args`.
   - `surface.ml:505` passes its `int list` into `Goal.args : Z.t list`.

2. The exact Surface route is not wired:

   - `policy.threshold` remains `int`: `surface.ml:602`.
   - `policy_naf.naf_threshold` remains `int`: `surface.ml:868`.
   - Source facts still lower through `Relcore.TInt`: `surface.ml:772`.
   - Plain, NAF, rule, and goal routes still call the old `int` entry points at lines 831, 947, 1057, and 1146.
   - `compile_with_context` still declares `threshold : int` and calls the old route: `surface.ml:1323`.
   - Host-fold still filters only `TInt`, uses machine `+`, and compares machine integers: `surface.ml:835`.
   - `goal_threshold_value` is not a checked wrapper, and the exact resolver still calls it: `surface.ml:1088`, `surface.ml:1104`.
   - Policy rendering still uses `%d`.

3. The inferred-interface allowlist is already violated. With no `.mli`, these new top-level values are exposed but not authorized:

   - `is_decimal_token`: `surface.ml:165`
   - `integer_max_digits`: `surface.ml:189`
   - `parse_integer_args`: `surface.ml:246`

   Localize or remove them. Do not broaden the frozen public delta.

4. Existing tests were not migrated for the approved Surface API break. Numerous patterns and assertions still treat `Fact.args`, `Threshold.value`, and policy thresholds as `int`, including `test_cardalog.ml:3343`, lines 3362, 3386, 3764, 3833, 3951, 4050, 4451, 4587, 4628, 4668, 5875–5890, plus `test_checked.ml:349`.

### Incorrect or weak new tests

- `test_cardalog.ml:6182` inserts two identical one-column facts into a SET base. The second row deduplicates, so the claimed 1,025-digit sum is not produced. Make the rows distinguishable with an unused second column while summing column 0.
- `test_cardalog.ml:6348` asserts that `huge + (-1) >= huge`. That is mathematically false. This vector must reject and should be the context anti-theater flip.
- `test_cardalog.ml:6439` is false-green: parsing accepts either result, and `| _ -> ()` swallows nearly every exception. Replace it with explicit expected success/error classifications across parse, resolve, host-fold, each residual route, explain, context compilation, and retained evaluation.
- The “every Surface route” test at `test_cardalog.ml:6275` has accept/reject only for plain residual. RULE, goal, and context have accept only. NAF is tested only through direct RelCore, not `Surface.compile`.
- Host-fold has no large accept/reject vectors.
- Boundary coverage is not route-complete. FACT, THRESHOLD, and goal each need positive/negative 1,024 acceptance, positive/negative 1,025 rejection, leading-zero counting, and all frozen syntax cases.
- Exact UPLC literal assertions are missing for most route accept/reject vectors.
- Mixed-constructor unification is not tested.
- `parse_int_args` and the in-range/out-of-range behavior of `goal_threshold_value` need compatibility tests.
- The concurrency test structure is suitable, but the executable still needs a second fresh-process run.

### Architecturally sound parts

The RelCore direction matches the reviewed design:

- `TInteger`, exact rendering, and cross-constructor equality: `relcore.ml:37`.
- `term_integer`: line 72.
- Exact sum plus checked `sum_int_column`: lines 519–560.
- The required exact residual helpers and both exact compile entry points are present.
- Exact semantic constants use `Cps_builder.integer`.
- `timeout 300 nix develop -c dune build src/cardalog/.cabol_cardalog.objs/byte/cabol_cardalog__Relcore.cmo` passed.

### ACL and evidence

No product-path ACL breach was found. Dirty product files are exactly:

- `src/cardalog/relcore.ml`
- `src/cardalog/surface.ml`
- `test/cardalog/test_cardalog.ml`

The expected work order is the only untracked file. `test_checked.ml` is missing necessary changes, not an ACL violation.

Fixture and source-authority bytes/hashes match. `git diff --check cbbb562a` passes. No prohibited attribution was found.

The manager evidence directory exists at `/tmp/model-fleet-501/cardalog-p0a-r2-20260813-190841`. Its before outputs are read-only and the red is genuine. However:

- `before-manifest.txt` is not ascending `LC_ALL=C` sorted.
- No immutable attempt receipt records its digest.
- `RED.txt` leaves the reason body incomplete, though `RED-build.log` contains the real unbound-value error.
- No GLM attempt log/meta is present.

Do not overwrite or recapture the existing before oracle. Under the strict work order, Luna must treat the missing immutable receipt/sorted-manifest procedure as a process STOP unless the coordinator explicitly approves a recovery record or starts a fresh clean attempt.

### Focused results

- `test_cardalog.exe -- -runner sequential`: exit 1 at `surface.ml:505`.
- `test_checked.exe -- -runner sequential`: exit 1 at the same error.
- RelCore object build: pass.
- Full acceptance gates were not run because the frontend does not compile.

Recommended GLM repair: preserve the RelCore exact layer, finish only the Surface wiring above, remove unauthorized exported helpers, migrate existing small-value tests to `Z.t` without changing their semantics, correct the two mathematically wrong new tests, and complete the route/boundary matrix. No CLI, mode, example, parity, Dune, controller, or substrate changes are needed.

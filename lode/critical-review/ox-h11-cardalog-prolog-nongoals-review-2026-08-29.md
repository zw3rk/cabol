# OX-H11 CardaLog Prolog non-goals — GPT-5.6-sol xhigh review

**Date:** 2026-08-29  
**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent  
**Reviewed worktree:** `cabol-cardalog-ox-h11`  
**Reviewed range:** `b2c6ec6ca..299b75b49`  
**Verdict:** **REJECT**

The response below is preserved verbatim. The controller froze its exact
counterexamples and repair invariant in
`lode/language-family/m8/WO-OX-CARDALOG-PROLOG-NONGOALS.md`.

---

REJECT

1. Critical — public `compile` silently accepts prohibited recursion and writes artifacts.

`auth_rule_family` treats any single rule with a positive `tx_signatory` goal and one negated goal as an auth family, without validating the rule head or full bounded-auth shape. It then removes recursion on all family names from the H11 refusal set: [bounded_auth_plan.ml:308](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/bounded_auth_plan.ml:308), [bounded_auth_plan.ml:366](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/bounded_auth_plan.ml:366).

After bounded-auth returns `CLOG-LC2-E-SHAPE`, `compile_bounded_auth` falls through because only leading H11 codes suppress fallback: [cardalog_tooling.ml:1349](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_tooling.ml:1349). The loose custodian recognizer then checks only for one `custodian` fact, one rule, and a `tx_signatory` goal. It ignores the rule head, recursive goal, and negated goal: [family_ports.ml:277](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:277), [family_ports.ml:359](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:359).

Exact probe source:

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred custodian(payment_key_hash::in) is semidet.
pred blocked_member(payment_key_hash::in) is semidet.
pred path(payment_key_hash::out) is semidet.
custodian(cust).
path(Key) :- path(Key), tx_signatory(Key), not blocked_member(Key).
```

Commands and results:

```sh
_build/default/src/cardalog/cardalog_main.exe check "$probe"
# exit 1
# CLOG-LC2-E-SHAPE at 6:1-6:68

_build/default/src/cardalog/cardalog_main.exe compile "$probe" \
  -o "$uplc" --source-map
# exit 0
# stdout: stamp=[RESIDUAL-SC] ok
# wrote both UPLC and map
```

This is a semantic miscompile. The emitted artifact represents the custodian signer route and discards the recursive and negated source semantics.

2. Critical — real planner errors are also swallowed and compiled.

The new recursion classifier correctly returns planner errors at [bounded_auth_plan.ml:363](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/bounded_auth_plan.ml:363). However, `compile_bounded_auth` falls through on every non-H11 code, including `CLOG-E2201`.

Exact probe variant:

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred custodian(payment_key_hash::in) is semidet.
pred path(payment_key_hash::out) is semidet.
custodian(cust).
path(Key) :- tx_signatory(Key), not path(Key).
```

Results:

```text
check:   exit 1, CLOG-E2201 at 5:33-5:46
compile: exit 0, stamp=[RESIDUAL-SC] ok, UPLC/map written
```

This directly violates the requirement that planner errors must not be swallowed.

3. High — fallback still parses a formatted string instead of using typed phase/error data.

`prepare_bounded_auth` exposes errors as `string`: [cardalog_tooling.mli:32](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_tooling.mli:32). `compile_bounded_auth` passes that formatted string to `Nongoal.leading_error_code`: [cardalog_tooling.ml:1351](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_tooling.ml:1351). That function extracts text before the first colon: [nongoal.ml:57](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/nongoal.ml:57).

The hostile filename case is safe today because only the leading field is read. A manual valid-fallback probe using `vault_s3_cancel.clog` as both `control.clog` and `Prolog meta-call.clog` gave:

```text
both exit 0
both stamp=[RESIDUAL-SC] ok
both UPLC SHA-256:
b3e41ba6b7bc41b1510e2f59f3b3cfaa31dc265079eea35e4963bea260c18524
```

However, the required typed error contract was not implemented. The string boundary is also why non-H11 planner errors can fall through.

4. High — public machine diagnostics are empty for H11 failures.

`compile_failure_diagnostics` reruns `Surface.compile` rather than adapting the actual typed error. It catches every exception and returns `[]`: [cardalog_main.ml:15](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_main.ml:15). Both public check and compile use that function for `--family-diagnostic`: [cardalog_main.ml:109](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_main.ml:109), [cardalog_main.ml:180](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_main.ml:180).

For an `assert/1` H11 source:

```text
cardalog check --family-diagnostic FILE
exit=1, stdout_bytes=0, stderr_bytes=0

cardalog compile FILE --family-diagnostic -o OUT --source-map
exit=1, stdout_bytes=0, stderr_bytes=0, no artifacts
```

Therefore no public machine record contains the required code, location, stage, notes, or related evidence.

The new test’s “structured diagnostic” type contains only code, path, start line, and start column: [test_ox_h11_prolog_nongoals.ml:42](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:42). It parses a human-formatted string and does not assert end span, stage, notes, related evidence, or machine mode: [test_ox_h11_prolog_nongoals.ml:112](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:112).

5. High — bare `=` remains generic, but public compile loses its exact diagnostic.

`check` correctly returns:

```text
CLOG-LC2-E-PARSE: .../cyclic.clog:3:21-3:21: invalid character '='
```

`compile` falls through and returns:

```text
cardalog surface line 3: typed Datalog source — invalid character '=' ...
```

It loses the stable code, source path, and exact span. No artifact is written, and it does not invent `CLOG-E2814`, but it fails the exact public-diagnostic requirement. The test only checks the compile message contains `invalid character '='` and lacks `CLOG-E2814`: [test_ox_h11_prolog_nongoals.ml:420](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:420).

6. Medium — the retained hostile-filename success test does not exercise fallback.

The fallback test uses valid typed Horn that still fails compilation on both names: [test_ox_h11_prolog_nongoals.ml:517](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:517). The successful artifact comparison uses `bounded_auth_source`, for which preparation succeeds and fallback classification never runs: [test_ox_h11_prolog_nongoals.ml:547](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:547). Current behavior passed my valid-fallback probe, but the required seam has no retained regression.

Verified items:

- Exact undeclared name/arity classification is implemented by shared name-plus-arity predicates; declared `assert/1` and `call/1` remain legal.
- All four dynamic-database `/1` spellings and `call/1` have public default-route tests.
- Unrelated recursive `payment_key_hash` beside `tx_signatory` gets `CLOG-E2815`.
- The intended wrong-derived-head bounded-auth test still gets `CLOG-LC2-E-DERIVED`.
- `positive_recursion_predicates` does not invent finite bounds.
- Bare `=` does not get `CLOG-E2814`.
- ACL is clean: all 12 changed paths are under `src/cardalog/**` or `test/cardalog/**`.
- Six reviewed commits have no attribution trailers.
- Worktree is clean.

Gate results:

```text
timeout 600 nix develop -c dune build \
  @test/cardalog/ox-h11-prolog-nongoals --force
exit 0 — 31 tests, OK

timeout 600 nix develop -c dune build @test/cardalog/runtest --force
exit 0 — 597 tests, OK

timeout 1200 nix develop -c make test-cardalog
exit 0 — 597 tests plus five CardaLog examples, OK

git diff --check
exit 0

git status --short
empty
```

Reviewed range: `b2c6ec6ca..299b75b49`, six commits.

Minimal repair invariant: once the typed route owns a source and returns a checked, planner, or bounded-auth error, public compile must never pass that source to a recognizer that can ignore rejected statements. Preserve a structured error value containing at least phase, code, span, and message until the CLI boundary. Any fallback recognizer must validate the whole checked program. Positive recursion and planner-cycle errors must dominate all retained compile routes and guarantee empty stdout plus no artifacts.

---

## Third cleared review — full repaired range

**Reviewed range:** `b2c6ec6ca..5a9c8f31c`
**Verdict:** **REJECT**

The response below is preserved verbatim.

---

REJECT

1. Critical — fallback still compiles a non-exact whole program and discards a legal query.

   `Bounded_auth_plan` classifies source queries as specialization `CLOG-LC2-E-SHAPE` ([bounded_auth_plan.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/bounded_auth_plan.ml:469)). The public compile route then permits Surface fallback for every specialization failure ([cardalog_tooling.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_tooling.ml:1463)). Family recognizers omit `Checked.Query` from their program inventory ([family_ports.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:69), [fc05_dispatch_family.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/fc05_dispatch_family.ml:64)).

   This exact custodian program plus `?- custodian(cust).` compiled successfully:

   ```text
   exit=0
   stdout=stamp=[RESIDUAL-SC] ok
   uplc_bytes=2961
   map_bytes=1
   ```

   A canonical FC05 dispatch program plus an unrelated `pred ghost(integer::in) is semidet.` also compiled successfully. This repeats the prior unsafe pattern: one route rejects a source statement, then a looser recognizer ignores it and emits unrelated UPLC.

2. High — successful fallback source maps are empty.

   `compile_surface` substitutes `""` when the outcome has no V3 source map ([cardalog_tooling.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_tooling.ml:1429)). The valid hostile-filename fallback test only compares both maps for equality; it does not decode them or require semantic locations ([test_ox_h11_prolog_nongoals.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:609)).

   The exact valid custodian fallback produced a 2,961-byte UPLC file and a one-byte `.map` containing only the writer’s newline. Thus both hostile filenames use the same route, but neither has a valid source map.

3. High — generic family recognizers do not validate declaration semantics.

   `residual_program_ok` compares only unique declaration names, fact predicate names, rule count, and body slots ([family_ports.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:143), [family_ports.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:262)). It does not validate modes, determinism, multiplicity, or complete statement inventory.

   This noncanonical program compiled with exit 0 and a residual stamp:

   ```prolog
   pred tx_output(payment_key_hash::out, integer::out) is semidet.
   pred shared_paid_to(integer::out) is semidet.
   shared_paid_to(Paid) :-
     sum(tx_output(ben, Amount), Amount, Paid), Paid >= 40.
   ```

   The recognizer therefore duplicates external/planner semantics without enforcing the declaration contract it lowers.

4. High — the recursion exemption remains broader than the exact bounded-auth family.

   `auth_rule_family` removes positive goals whose predicate equals the derived head while computing the allow set ([bounded_auth_plan.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/bounded_auth_plan.ml:334)). `build_authoritative` then exempts recursion on every returned family name ([bounded_auth_plan.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/bounded_auth_plan.ml:394)).

   A rule containing `eligible(Other)` plus the otherwise auth-shaped allow/signatory/deny goals returned `CLOG-LC2-E-SHAPE`, not `CLOG-E2815`. It did not emit an artifact in this probe, but positive recursion no longer dominates before specialization fallback as required.

5. High — machine diagnostics do not meet the retained contract.

   The changed adapter creates a phase note internally ([cardalog_tooling.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_tooling.ml:907)), but `--family-diagnostic` emits only schema, code, and span. Actual H11 output was:

   ```json
   {"schema":"cabol.family.diagnostic/v1","code":"CLOG-E2812","span":{"line_start":3,"column_start":9,"line_end":3,"column_end":15}}
   ```

   It has no path, stage/phase, notes, or related evidence. The test explicitly ignores `path` and the remaining JSON object rather than asserting those fields ([test_ox_h11_prolog_nongoals.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:1058), [test_ox_h11_prolog_nongoals.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:1091)).

   Surface fallback failures are worse: diagnostics are formatted into strings ([cardalog_tooling.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_tooling.ml:1423)) and wrapped as `CLOG-SURFACE` ([cardalog_tooling.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_tooling.ml:1475)). An invalid FC06 hashlock under `--family-diagnostic` emitted a human `CLOG-SURFACE` diagnostic at the rule instead of machine JSON with the actual `CLOG-E2780` fact span.

Verified repairs:

- Both historical miscompiles now fail under `check` and `compile`, with empty stdout and no UPLC/map:

  - Recursive custodian case: `CLOG-E2815`.
  - Negative self-cycle: `CLOG-E2201`.

- Bare `=` remains `CLOG-LC2-E-PARSE`.
- Checked errors do not reach an artifact route.
- Requested term-identity guards are present for FC05, FC06, paid sum, signer count, and validity comparisons.
- Key P0 tests predate fixes: `aaf551c6e` before `7c424ef2d`, `2b10ed672` before `9d462fb03`, and `26a2ea34c` before `5a9c8f31c`. The later co-landed hardening tests are meaningful, but miss the cases above.
- All 17 changed paths are under `src/cardalog/**` or `test/cardalog/**`.
- Eight commits have no attribution trailers.
- Worktree is clean.

Commands and outcomes:

```text
timeout 600 nix develop -c dune build @test/cardalog/ox-h11-prolog-nongoals --force
exit 0 — 37 tests, OK

timeout 1200 nix develop -c make test-cardalog
exit 0 — 603 tests plus five examples, OK

timeout 600 nix develop -c make test-family-native-identity
exit 0 — 4 tests, OK

git diff --check
exit 0

git status --short
empty
```

Reviewed range: `b2c6ec6ca..5a9c8f31c`.

---

## Fourth final review of `b2c6ec6ca..7575104ad`

**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent
**Verdict:** **REJECT**

The response below is preserved verbatim.

---

# REJECT

Reviewed ranges:

- Full: `b2c6ec6ca..7575104ad` — 10 commits
- Newest repair: `5a9c8f31c..7575104ad` — 2 commits
- HEAD: `7575104ad`
- Branch: `family/cardalog-ox-h11`

## Findings

1. **Critical — an exact shipped FC05 positive program no longer compiles.**

   `timeout 600 nix develop -c make test-family-portfolio` exited 2: 27 tests, 1 error.

   S-02 failed while compiling:

   `examples/family/contracts/FC05-vault-claim-cancel/cardalog/cancel.clog`

   The exact program declares `fc05_cancel` and uses:

   ```prolog
   fc05_cancel(Pkh) :- custodian(Pkh), tx_signatory(Pkh).
   ```

   It now returns `CLOG-LC2-E-SHAPE` and no artifacts. The recognizer at `src/cardalog/family_ports.ml:853-898` accepts only a head named `cancel`, in the opposite body order. Its comment claims `fc05_cancel` has a dedicated route, but `try_typed_residual` at `src/cardalog/family_ports.ml:1136-1152` has no standalone `fc05_cancel` route. The base implementation accepted this family at `b2c6ec6ca:src/cardalog/family_ports.ml:277-281`.

2. **High — source comments can change diagnostic routing.**

   I compared two otherwise identical unsupported typed programs. Adding only `% CLOG-E2780` changed the machine result from:

   ```json
   {"code":"CLOG-LC2-E-SHAPE","phase":"specialization",...}
   ```

   to:

   ```json
   {"code":"CLOG-SURFACE","phase":"surface",...}
   ```

   The human result then lost a stable diagnostic code and useful location.

   Cause: `src/cardalog/cardalog_tooling.ml:1677-1687` searches formatted Surface failure text for substrings resembling `CLOG-E27xx` or `CLOG-E28xx`. That text includes user source. This is unsafe string reparsing at the CLI boundary.

3. **High — an exact fallback program can escape as `Z.Overflow`.**

   This valid recognizer shape uses a large integer:

   ```prolog
   pred tx_validity_lower(integer::out) is semidet.
   pred shared_valid_from() is semidet.
   shared_valid_from() :- tx_validity_lower(L),
                          L >= 999999999999999999999999999999999999999999999999.
   ```

   Machine compilation exited 2 with:

   ```text
   Fatal error: exception Z.Overflow
   ```

   It emitted no JSON and no artifacts. The unchecked conversion is at `src/cardalog/family_ports.ml:1087-1090`. Similar unchecked `Z.to_int` calls remain in other recognizers.

4. **High — emitted machine diagnostics are not valid `cabol.family.diagnostic/v1`.**

   `src/cardalog/cardalog_tooling.ml:981-998` labels output as `cabol.family.diagnostic/v1` but adds `path`, `phase`, and `notes`.

   The authoritative decoder accepts only `schema`, `code`, and `span`, rejecting every extra field: `src/family_evidence/cabol_family_evidence.ml:3052-3063`. The D3 driver calls that strict decoder at `src/family_driver/driver_d3_core.ml:629-658`.

   The output is valid JSON syntax, but it is rejected by the schema it claims to implement.

5. **High — fallback Source Maps still use a fabricated line-one anchor.**

   Successful probes produced nonempty, decodable, deterministic maps with the actual source path. However, missing maps are repaired using the synthetic name `cardalog_residual` and:

   ```ocaml
   generated_pos = { line = 1; column = 0 }
   ```

   See `src/cardalog/family_ports.ml:397-425`. This is not an actual generated semantic site. The map validator also accepts basename equality instead of the exact input path at lines 387-392, which can admit stale provenance for two files with the same basename.

## Required regression probes

These passed:

- Both historical recursion miscompiles:
  - positive recursive custodian: `CLOG-E2815`, recursion phase
  - negative self-cycle: `CLOG-E2201`, planner phase
  - `check` and `compile` failed with no output or artifacts
- `eligible(Other)` recursion variant: `CLOG-E2815`, no artifacts
- Bare `=`: exact `CLOG-LC2-E-PARSE`
- Dynamic assertion: `CLOG-E2812`, checked phase
- Invalid FC06 hashlock: exact `CLOG-E2780`, actual path/span, no artifacts
- FC05 invalid claim tag: `CLOG-E2773`, actual path/span
- Hostile filenames did not affect routing
- Same-path repeated compilation produced byte-identical UPLC and map
- Exact custom positives compiled for signer count, paid sum, validity, custodian, FC05 dispatch, FC06 dispatch, and generic FC06 claim
- Declaration mutations covered name, arity, type, mode, determinism, multiplicity, extra and duplicate declarations/facts/rules/queries, and reordered declarations
- Retained term-identity probes for FC05, FC06, paid sum, signer count, and validity passed

The mutation harness found no additional silently ignored inventory beyond the shipped standalone FC05 regression.

## Commands and outcomes

- `timeout 600 nix develop -c dune build @test/cardalog/ox-h11-prolog-nongoals --force`
  - Exit 0; 43 tests passed.
- `timeout 1200 nix develop -c make test-cardalog`
  - Exit 0; all CardaLog groups and example compilations passed.
- `timeout 600 nix develop -c make test-family-native-identity`
  - Exit 0; 4 tests passed.
- `timeout 600 nix develop -c make test-family-portfolio`
  - Exit 2; 27 tests, 1 error: shipped FC05 cancel source does not compile.
- `git diff --check b2c6ec6ca..7575104ad`
  - Exit 0.
- ACL inspection:
  - All 19 changed paths are under `src/cardalog` or `test/cardalog`.
- Trailer inspection:
  - No `Co-authored-by`, `Generated-by`, `Assisted-by`, or robot trailers.
- `git status --short --branch`
  - Clean worktree on `family/cardalog-ox-h11`.

Residual risk remains high because unchecked integer conversions occur in several family recognizers, and family-port semantics are duplicated across dispatch and generic recognizer modules.

---

## Fifth final review of `b2c6ec6ca..c9cacc625`

**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent
**Verdict:** **REJECT**

The response below is preserved verbatim.

---

REJECT

Finding:

1. High — fallback Source Map v3 positions describe a different generated document from the emitted UPLC.

   - [family_ports.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:418) generates `_uplc_text` and mappings with `Span_final_complete`, then discards `_uplc_text`.
   - [family_ports.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:445) attaches that map to the existing `arts.uplc_text`.
   - The existing text came from `Uplc_pp`, because CardaLog residual compilation has `emit_source_map = false` at [relcore.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/relcore.ml:632), selecting the different printer at [compile.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/backend/compile.ml:212).

   Independent shipped-FC05 probe:

   ```sh
   _build/default/src/cardalog/cardalog_main.exe compile \
     examples/family/contracts/FC05-vault-claim-cancel/cardalog/cancel.clog \
     -o "$probe_dir/cancel.uplc" --source-map
   ```

   Result: exit 0; UPLC 2,961 bytes and 60 lines; map 1,698 bytes with mappings through generated line 18. Independent VLQ decoding found `unBData` at generated `14:207`, source `8:1`. The emitted UPLC has no `unBData` on line 14, whose length is only 48 characters; its first `unBData` is at line 32, zero-based column 51. Thus the map is decodable but cannot map the emitted artifact.

   Smallest sound repair: produce UPLC text and mappings as one coherent artifact. Prefer passing genuine per-lowering semantic `source_map_locs` into the residual compile with `emit_source_map = true`. If post-generation remains, publish the returned `uplc_text`, recompute its fingerprint, and provide real per-site spans rather than only the propagated first rule-head location. Add a regression that decodes every generated mapping coordinate and verifies it is within the emitted UPLC, plus pinned FC05 and two-rule signer-count semantic sites.

Reviewed:

- Full range `b2c6ec6ca..c9cacc625`: 12 commits, 19 paths.
- Repair `7575104ad..c9cacc625`: separate trailer-free RED `604929d3b` and GREEN `c9cacc625`.
- HEAD `c9cacc625f743ace27a1783e5130a8f16f17e2c2`, branch `family/cardalog-ox-h11`.

Commands and outcomes:

- `timeout 600 nix develop -c dune build @test/cardalog/ox-h11-prolog-nongoals --force`
  - Exit 0; 47/47.
- `timeout 600 nix develop -c dune build @test/cardalog/runtest --force`
  - Exit 0; all CardaLog groups passed, 613 cases.
- `timeout 1200 nix develop -c make test-cardalog`
  - Exit 0; 613 cases plus all 5 `examples/cardalog` compilations.
- `timeout 600 nix develop -c make test-family-native-identity`
  - Exit 0; 4/4.
- `timeout 600 nix develop -c make test-family-portfolio`
  - Exit 0; 27/27.
- `git diff --check b2c6ec6ca..c9cacc625`
  - Exit 0.
- `git diff --check 7575104ad..c9cacc625`
  - Exit 0.

Independent probes also confirmed:

- Exact shipped FC05 cancel compiles; nearby head, reordered-goal, extra declaration, fact, rule, and query mutants all exit 1 with empty stdout and no UPLC/map.
- Oversized `shared_valid_from` twice returned identical strict JSON `CLOG-E2759`, span `5:46–5:99`, empty stdout, and no artifacts.
- Adding `% CLOG-E2780` left code, span, stream, and artifact outcome unchanged.
- All eight CardaLog `Z.to_int` sites have explicit range checks; no unchecked route remained.
- Exact-name/arity controls, complete inventories, signatures, term identity, and recursion/planner dominance remain covered and passed.
- API changes are scoped: structured failure APIs, planner recursion classification, `Bounded_auth_plan.error.phase`, and the `cabol.family_evidence` dependency. No build warning or downstream gate failure occurred.
- All changed paths satisfy the CardaLog ACL. No prohibited attribution trailers exist. Worktree is clean.

---

## Sixth final review of `89ad3dde8` plus the uncommitted fifth-rejection repair

**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent
**Verdict:** **REJECT**

The response below is preserved verbatim.

---

REJECT

1. Critical: retained accepted fallback routes still attach a map for a different generated document.

   - `ensure_residual_source_map` regenerates `_uplc_text` and discards it at [family_ports.ml:418](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:418), then replaces only `source_map_v3` at [family_ports.ml:442](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:442).
   - The exact retained custodian route still compiles through `Residual_sc_pred` at [family_ports.ml:1169](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:1169), then every accepted result passes through `with_residual_map` at [family_ports.ml:1422](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:1422).
   - An exact `cancel(Key) :- tx_signatory(Key), custodian(Key).` probe produced a 2,961-byte, 61-line UPLC and a 311-segment map. Of those segments, 242 generated coordinates were outside the emitted line lengths. The first invalid coordinate was `0:15` on a 14-character line.
   - The same unsafe path remains for the recognizers at lines 873, 978, 1067, 1231, 1270, 1325, and 1377.

   Required fix: remove post-hoc map replacement and retitling. Every admitted route must lower a genuine fragment and compile UPLC plus map once, or refuse until such lowering exists. Add coordinate-coherence coverage for every retained accepted route, including the hostile-filename custodian fallback.

2. High: the new named head sites use full atom spans, not exact identifier spans.

   - FC05 uses `rule.head.span` at [family_ports.ml:556](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:556).
   - Signer count uses `threshold_rule.head.span` and `present_rule.head.span` at [family_ports.ml:603](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:603) and [family_ports.ml:612](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:612).
   - The parser’s atom span extends through the closing parenthesis at [syntax.ml:537](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/syntax.ml:537), while the exact predicate identifier span is `source.predicate.span`.

   Required fix: use the checked predicate identifier spans for named predicate sites: `rule.head.source.predicate.span` and the equivalent goal predicate spans.

The new FC05 and signer-count lowering otherwise checks out:

- Each compiles UPLC and map in one backend call.
- The head identifiers are live binders, not unused marker lets.
- Spending purpose guards remain present.
- `max_signatories:8` remains enforced.
- The retained FC03 exact evaluation suite passed 5/5, including the greater-than-eight rejection.
- No fingerprint is substituted after compilation.
- The uncommitted diff changes only `src/cardalog/family_ports.ml`; no public interface or ACL violation exists.

The committed RED expectations are defective as stated. Correcting only:

- `fc05_cancel` to `7:1-11`
- `present` to `9:1-7`
- `threshold_met` to `10:1-13`

makes those two new map assertions meaningful and green in an equivalent exact-source probe:

- FC05: 895 mappings, 0 invalid coordinates, 2 distinct original sites, 57 builtin mappings.
- Signer count: 1,575 mappings, 0 invalid coordinates, 6 distinct original sites, 76 builtin mappings.

That test correction does not repair the retained custodian-map blocker.

Verification:

- Focused H11: exit 1; 49 tried, 47 passed, 2 approval-gated span-expectation failures.
- `make test-cardalog`: exit 2; 615 total, 613 passed, the same 2 failures.
- FC03/FC04 exact bindings: exit 0; 5/5.
- Native identity: exit 0; 4/4.
- Family portfolio: exit 0; 27/27.
- `git diff --check`: exit 0.

Reviewed status:

```text
branch: family/cardalog-ox-h11
HEAD: 89ad3dde8ff21a33684ef99f1678dcde011af339
RED: ca164e45879660b5f99dbf0b0863c602724909d1
status: M src/cardalog/family_ports.ml
diff: 1 file, 213 insertions, 26 deletions
diff SHA-256: 86917da17553e9b57dedac57ab7a274044bf161bd32fcbab612de374692c84dc
```

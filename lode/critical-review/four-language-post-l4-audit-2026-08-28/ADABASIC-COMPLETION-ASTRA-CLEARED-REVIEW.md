# AdaBasic completion source review

**APPROVE the exact frontend source range `09991767c..904d392e91a5c322cb1d5a8434ccf0182821c418`. No blocking source finding. Integration remains on hold: the composed full lane gate failed.**

This is an independent, cleared Astra xhigh review of four commits and nine AdaBasic files. It is not approval of a whole repository, a new public surface, protected test changes, the later shared backend change, or final integration. No nested reviewer, provider dispatch, heavy build, source edit, test edit, commit, or push was performed. The reviewer read root `CLAUDE.md`, the handoff and current gate evidence. There are no applicable `CONTEXT.md` files in the checked ancestor/source/test paths. All line references below refer to the exact frontend target commit unless stated otherwise.

## Scope and integrity

The range contains `adabasic_canonical_cli.ml`, `basic_context_residual.ml`, `basic_core_residual.ml`, `basic_ir.ml`, `basic_signer_runtime.ml`, the AdaBasic test Dune file, new operand-origin and enrolled-route tests, and two diagnostic-message enrichments in `test_l4_public_compile.ml`. `git diff --check 09991767c 904d392e9` passed. All nine worktree files matched their immutable target blobs when checked. All eight changed ML files also matched the Dune build source copies; Dune does not copy its own test driver file as an ordinary ML source.

No MLI, installed inventory, interface pin, existing golden, map, example, or census file changes occur in this range. Existing `test_b05_source_coordinates.ml` and `test_ox_b05_cps_spans.ml` are byte-identical to the base, with SHA256 `40524d2747bf1625f0384e8c7e3e1623c71e6d0c689dcd964651d82efd30063e` and `6dbc86b32344eec56e5f2f227e0a90ee5e2c16991966ec3784f6ead51903f5f7`. The family census and frozen semantic cases are also unchanged. The two L4 edits change assertion failure text only (`test_l4_public_compile.ml:742,794`); predicates and expected causes remain intact. AB07 was already separately reviewed/integrated and was not re-reviewed.

## Source findings

1. **Operand identity and capture freedom are sound for the actual callers.** `basic_signer_runtime.ml:35–69` encodes the binding length, binding and role in a private identifier and functionally replaces its variable occurrences with `TLocated(origin, TVar original_binding)`. The length delimiter makes the binding/role pair injective even when separators occur in either input. The identifier is not a general fresh-ID allocator: caller uniqueness matters. Here parameterized plans use distinct finite roles (`adabasic_canonical_cli.ml:530–667`); CONTEXT roles additionally contain the arm/repetition prefix and exact start/stop coordinates (`basic_context_residual.ml:119–128`). Each compilation owns its operand collection. Reverse construction/evaluation order cannot change lookup semantics because these identities are distinct. Source words allow only letters/digits/underscores (`syntax.ml:230–231`); fragment binders use the encoded `a4g_...` namespace (`residual_sc_fragment.ml:351–354`). The temporary namespace cannot capture those binders. Replacement changes variable uses, preserves original binders/continuations and all enclosing nodes, leaves unrelated siblings untouched, and finishes before backend optimization (`basic_context_residual.ml:454–474`, `adabasic_canonical_cli.ml:348–385`).

2. **Origins come from checked operand occurrences.** The checker retains the identifier expression's own span separately from its resolved binding (`basic_check.ml:175–183`). CONTEXT resolves the complete binding identity, including declaration span and type, before assigning a temporary use (`basic_context_residual.ml:71–79,113–235`). Parameterized recognition verifies the actual beneficiary/deadline/minimum bindings and then takes their operand spans, rather than REQUIRE or declaration spans (`adabasic_canonical_cli.ml:446–527`). Declaration mappings are added separately (`:357–363`). `attach_program` removes legacy explicit use overrides for operand bindings and performs replacement (`basic_signer_runtime.ml:320–337`); production callers do not enter the older name/FIFO adapter retained for compatibility tests. There is no declaration-as-use fallback in the new production path. Nested origins remain nested and the innermost operand origin can override an enclosing phase origin. The backend separately qualifies filenames against input sources before producing maps (`src/backend/compile.ml:187–236`).

3. **Repeated REQUIRE sites remain unique without changing first-site names.** `basic_context_residual.ml:239–269` numbers repetitions per operation in source order before recursive wrapping. The first signer/validity/strict-validity/paid/hashlock site retains its prior prefix. Subsequent sites add a role and occurrence count. Generated-name ownership is separate from source operand identity. Independent parsed probes passed for two occurrences of every supported role and for four occurrences across two sibling arms. Existing source shadowing is rejected with `ABAS-E2203` (`basic_check.ml:86–97`); this change does not expand that contract. Replacement of distinct shadowed checked bindings is covered by the new synthetic test; no accepted parsed-shadowing claim is made.

4. **Raw BasicIR stays raw.** `basic_ir.ml:1067–1079` retains the folded accept/reject semantics but constructs unlocated CPS terminals directly. It no longer invents a source origin from the program name. No signature is added or changed. Existing OX B05 and new paired accept/reject checks cover this behavior.

5. **Enrolled bounds are strict and local to consumed collections.** The changed canonical/context/core routes use the existing approved S8/O8/I64/P64 values (`src/backend/enrolled_sc_fragment.ml:12–13`). S8 cardinality preflight finishes before first-match membership (`residual_sc_fragment.ml:860–926,982–1021`); the Boolean signer route also preflights before its short-circuit condition (`basic_core_residual.ml:368–404`). I64/P64 retain a found flag while walking the full collection and only succeed at its end (`residual_sc_fragment.ml:1776–1844,1995–2055`). O8 evaluates its final threshold after the output walk (`:5853–5857`). The null check precedes the exhausted-counter rejection (`:474–488`), allowing exactly the bound and rejecting an additional element. CONTEXT Cancel lowers only its signer REQUIRE and does not traverse outputs. The FC05 dispatch census source and retained Cancel9 execution confirm that boundary.

6. **Support helpers keep their historical semantics.** The three parameterized Claim/Cancel/Refund helpers still use their historical `Fragment` constructors and source-supplied output bound (`adabasic_canonical_cli.ml:530–667`). They do not acquire enrolled S8 limits. Their purpose remains the existing Spending guard and their leading parameter order is unchanged. Frozen B05 pretty/compact hashes and all coordinate assertions are unmodified and green. UPLC identity is required for these origin-only/helper changes. The intentional enrolled I64/P64/S8 profile changes are not claimed to preserve old enrolled artifacts.

7. **Purpose controls respect the existing language.** Structural ACCEPT is Spending-only (`adabasic_canonical_cli.ml:674–698`). The installed mutated FC00 source returned exit 2 and owned `ABAS-LOWER`; no Minting ACCEPT expansion or expectation change was made. The new route test checks ten source mutations produce errors/no artifacts and executes five other canonical ScriptInfo purposes for each retained route (`test_rb01_enrolled_routes.ml:125–192`). Only the saved FC00 installed probe checks the specific owned public code; the new generic ten-source assertion does not itself pin each diagnostic code.

## Test and artifact evidence

The new enrolled test selects all ten census implementations, choosing the action-dispatch source for FC05/FC06 (`test_rb01_enrolled_routes.ml:53–84`). It compiles through that worktree's installed CLI, checks exact direct-lowerer pretty and compact equality, and then executes the same retained file (`:153–180,226`). Each negative execution requires both exit 1 and `Evaluation error: Encountered error term`; timeout, parser and setup failures cannot count as rejection (`:40–49,101–111`). Positives require exact unit output. Dynamic controls include bound-last success, bound-plus-one-last failure, early-success-with-overlong-tail failure and at-bound no-match failure (`:113–123`). Fillers use distinct 28-byte signer/policy hashes and distinct input references with canonical lengths (`:196–225`); no original frozen input or assertion is rewritten.

At the exact frontend tip, saved evidence records: install exit 0; retained RB01 exit 0 with **10 installed/direct identities, 52 dynamic cases, 50 wrong-purpose cases, 10 source-purpose mutations and Cancel9 success**; installed API initial exit 1 at 30/31, then exit 0 at 31/31 after adding this candidate's installed stublibs directory; selected blueprint seam exit 0, 1 selected case and 27 skipped. The initial API failure is specifically `dllcabol_common_stubs.so: No such file or directory` during consumer compilation, not an API assertion failure. The first failure remains saved. The earlier intermittent blueprint cause remains unknown; the enriched diagnostic did not recur in the selected successful run.

Original focused logs are green: `adabasic/astra-completion-b05-2.log` (5), `astra-completion-ox-b05-2.log` (10), `astra-completion-operand-3.log` (7, including O0–O3). Their exact original invocation is not recorded in those short logs; they are writer-supplied evidence, not claimed reviewer executions. The retained red logs show duplicate repeated REQUIRE failure and raw invented-origin failure before repair. Existing assertions/hashes were preserved.

All **50 retained files** (five outputs for each route) match the SHA256 and size entries in `adabasic/astra-completion-retained-manifest.json`, whose tip is the exact reviewed frontend commit. All ten pretty-file MD5 values match the runtime log. No retained pretty artifact contains a temporary operand identifier. The reviewer also independently recompiled all ten immutable git census sources into scratch; every pretty and compact file exactly matched its retained counterpart.

### Independent bounded probes

The commands were run from `/Users/angerman/Projects/zw3rk/cabol`. Subprocesses use scratch cwd `/private/tmp/cabol-completion-20260908/adabasic-cleared-probes`, output only there, and have per-call 10/20-second limits. No writer build or mutation was performed.

- `timeout 120 python3 /private/tmp/cabol-completion-20260908/adabasic-cleared-probes/probe.py`: initial exit 1 after all ten artifact comparisons passed. A deliberately combined ten-REQUIRE fixture exceeded the existing installed flat-encoding input cap: `pluc flat encode input exceeds 2097152-byte cap`. Its exact source/argv/exit/stderr are preserved in `all-repeat-roles/command.json`. This is a publication/probe-size limit; no semantic success or failure was inferred from it.
- The same command after splitting that probe into two occurrences per role: exit 0. The existing ten scratch recompiles were rechecked without recompilation. All five repeated roles mapped every real operand to its exact line/column. A comment-line shift plus two added operand-offset spaces moved all expected coordinates and preserved pretty/compact bytes. Details are in `results.json` and each `repeat-role-*/command.json`. The separate parsed shadow fixture returned exit 2/`ABAS-E2203`; its exact source and diagnostic are in `shadowed-sibling-branches/command.json`. That is a preserved language limitation, not a positive shadow-compilation result.
- `timeout 120 python3 /private/tmp/cabol-completion-20260908/adabasic-cleared-probes/replay.py`: exit 0. A supported, unshadowed two-arm fixture mapped four same-binding occurrences without sibling leakage. **23 independent CEK executions** passed against the immutable retained frontend artifacts: S8 for FC02 and FC03; O8 Claim; I64 authority; P64 policies; Cancel9; FC00 Spending success and canonical Minting rejection. Full arguments/stdout/stderr/expected outcome are saved in `replay-results.json`.

The writer installed a shared-backend composition during review. The ten recompile and five-role/shifted/shadow-rejection probes completed at 11:06–11:07, before the installed CLI rebuild at 11:08:16. The supported sibling compilation at 11:09 used the composed CLI and is supplementary composition evidence. The 23 CEK replays always use the SHA256-verified retained `904d392e9` artifacts. This distinction prevents attributing a composed build to the original tip.

## Failed full gate and integration hold

The later composed tip is `19575109699a4b837e3371974f6cefc59be49a54`, with frontend tip still `904d392e9`. Its diff from the reviewed tip contains only three shared backend/test files; no AdaBasic source/test differs. This source review does not re-review those shared changes.

At report time `adabasic/astra-composed-gates.json` records a completed full lane **exit 2**. Independently counting the saved stderr confirms **42 suites, 707 cases, one failed suite**. The observed failure is `adabasic-d123-public-routes:5:FC04 MINTING authority and exact-one-mint`:

> FC04 rejects MAX8+1 inputs: expected validator-failure, got Success(unit)

The failure is at unchanged `test/adabasic/test_d123_public_routes.ml:521–523`. That test supplies a valid authority plus eight unrelated inputs and expects rejection at nine. The reviewed source now deliberately uses the approved I64 boundary (`basic_core_residual.ml:196–205`); successful nine-input execution agrees with that approved source contract. The later unchanged P64-related assertion at `test_d123_public_routes.ml:532–535` similarly expects nine policies to reject, but it was **not reached in this failed case**. Its conflict is a static finding, not a second observed runtime failure. The source contract and protected historical gate expectations therefore need explicit controller/supervisor reconciliation. This review does not authorize changing those expectations.

The Makefile stops before `examples-adabasic` when the test alias fails (`Makefile:278–281`), and the log contains no examples invocation. **Examples were not reached.** The smallest next useful check after an authorized resolution is the affected D123 FC04 case, followed by the required full lane gate and examples on the final composed tip. A final integration decision also needs the controller's separate shared-backend approval and final composition checks. Neither the failed full gate nor those final integration requirements are waived by this exact-scope source APPROVE.

## Exact saved gate commands

The entries below are copied from the observed manifests, not reconstructed from abbreviated logs. Workdir for both sets: `/Users/angerman/Projects/zw3rk/cabol-adabasic-astra-completion-20260908`. Referenced stdout/stderr paths are under `/private/tmp/cabol-completion-20260908/adabasic/`.

### Original frontend tip: `904d392e91a5c322cb1d5a8434ccf0182821c418`

- **install: exit 0.** stdout `astra-completion-installed-build.stdout`; stderr `astra-completion-installed-build.stderr`.

```sh
timeout 300 dune build -j1 @install test/adabasic/test_rb01_enrolled_routes.exe test/adabasic/test_adabasic_installed_api.exe test/adabasic/test_l4_public_compile.exe
```

- **rb01-original: exit 0.** stdout `astra-completion-rb01-original.stdout`; stderr `astra-completion-rb01-original.stderr`.

```sh
ADABASIC_RB01_ARTIFACT_DIR=/private/tmp/cabol-completion-20260908/adabasic/retained-rb01-904d392e9 timeout 600 _build/default/test/adabasic/test_rb01_enrolled_routes.exe -runner sequential
```

- **installed-api: exit 1.** stdout `astra-completion-installed-api.stdout`; stderr `astra-completion-installed-api.stderr`.

```sh
timeout 180 _build/default/test/adabasic/test_adabasic_installed_api.exe -runner sequential
```

- **installed-api-candidate-stublibs: exit 0.** stdout `astra-completion-installed-api-stublibs.stdout`; stderr `astra-completion-installed-api-stublibs.stderr`.

```sh
CAML_LD_LIBRARY_PATH="/Users/angerman/Projects/zw3rk/cabol-adabasic-astra-completion-20260908/_build/install/default/lib/stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}" timeout 180 _build/default/test/adabasic/test_adabasic_installed_api.exe -runner sequential
```

- **blueprint-seam: exit 0.** stdout `astra-completion-blueprint-seam.stdout`; stderr `astra-completion-blueprint-seam.stderr`.

```sh
timeout 180 _build/default/test/adabasic/test_l4_public_compile.exe -runner sequential -only-test 'adabasic-public-compile-profile:16:malformed and incoherent blueprints are rejected'
```

- **fc00-source-purpose-evidence: exit 2.** stdout `fc00-purpose-control.stdout`; stderr `fc00-purpose-control.stderr`.

```sh
timeout 30 _build/install/default/bin/adabasic compile --family-diagnostic --source /private/tmp/cabol-completion-20260908/adabasic/fc00-purpose-control.abas --out /private/tmp/cabol-completion-20260908/adabasic/fc00-purpose-control.uplc --compact-out /private/tmp/cabol-completion-20260908/adabasic/fc00-purpose-control.compact --map /private/tmp/cabol-completion-20260908/adabasic/fc00-purpose-control.map --fingerprint /private/tmp/cabol-completion-20260908/adabasic/fc00-purpose-control.fingerprint --blueprint /private/tmp/cabol-completion-20260908/adabasic/fc00-purpose-control.blueprint
```


### Later composition; separate evidence: `19575109699a4b837e3371974f6cefc59be49a54`

- **composed-origin-build: exit 0.** stdout `astra-composed-origin-build.stdout`; stderr `astra-composed-origin-build.stderr`.

```sh
timeout 180 dune build -j1 @install test/adabasic/test_b05_source_coordinates.exe test/adabasic/test_ox_b05_cps_spans.exe test/adabasic/test_b05_operand_origins.exe
```

- **b05: exit 0.** stdout `astra-composed-b05.stdout`; stderr `astra-composed-b05.stderr`.

```sh
timeout 90 _build/default/test/adabasic/test_b05_source_coordinates.exe -runner sequential
```

- **ox-b05: exit 0.** stdout `astra-composed-ox-b05.stdout`; stderr `astra-composed-ox-b05.stderr`.

```sh
timeout 90 _build/default/test/adabasic/test_ox_b05_cps_spans.exe -runner sequential
```

- **operand: exit 0.** stdout `astra-composed-operand.stdout`; stderr `astra-composed-operand.stderr`.

```sh
timeout 90 _build/default/test/adabasic/test_b05_operand_origins.exe -runner sequential
```

- **full-lane: exit 2.** stdout `astra-composed-full-lane.stdout`; stderr `astra-composed-full-lane.stderr`.

```sh
CAML_LD_LIBRARY_PATH="/Users/angerman/Projects/zw3rk/cabol-adabasic-astra-completion-20260908/_build/install/default/lib/stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}" timeout 600 make test-adabasic
```


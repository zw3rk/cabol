verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 2. Author: muse. Reviewed **247a1de7de78cfb3dbf0f0c0ebf72f16a58ecee7**, branch `family/pv11-case-droplist`, on 2026-10-19. Round-1 reference: **08b8589b277fac80470f2b057a117c9ea257eb56**. Batch-9 baseline: **5bdc7d4987b77ded370af763492a692d2a0c1c90** (`baseline-r5`). This verdict covers the four requested checks. No required changes remain.

**Findings**

**F1 — resolved.** The original five counterexamples now retain pluc exit 6 and the same diagnostic before and after the exported passes, including both full-O3 counterexamples. The monomorphic force, bare `ifThenElse`, and bare `tailList` failures no longer become successes. All six original unsafe-condition/branch controls remain unchanged.

`builtin_type_vars` at `src/uplc/optimize.ml:988` agrees with the Plutus signatures for every represented builtin:

| Force count | Constructors |
|---:|---|
| 2 | `FstPair`, `SndPair`, `ChooseList` |
| 1 | `IfThenElse`, `ChooseUnit`, `Trace`, `MkCons`, `HeadList`, `TailList`, `NullList`, `DropList`, `ChooseData` |
| 0 | All other 73 constructors |

There are 85 constructors, including 12 polymorphic builtins. **No represented polymorphic builtin is omitted or counted too high.** Data-specific list/pair constructors use fixed element types and correctly take zero forces. Upstream's four polymorphic array operations have no CABOL AST constructors, so they cannot reach this fallback. The eleven older polymorphic signatures were checked against the authoritative Plutus type-synthesis goldens at `d42f3e689701b84d177affd765827b91331254de`; `DropList` and the remaining families were also checked against the official [Plutus Builtins.hs](https://github.com/IntersectMBO/plutus/blob/master/plutus-core/plutus-core/src/PlutusCore/Default/Builtins.hs). Full types and provenance are in `force_signatures.md` under the evidence root below.

All 185 force prefixes from zero through one beyond each builtin's declared count agree with installed pluc. For those same 185 branch-prefix shapes, the installed optimizer accepts a branch if and only if pluc evaluates it without failing. Partially instantiated polymorphic builtins remain safe values; over-forced builtins and forced monomorphic builtins are refused.

`forced_builtin_head` looks through `TLocated` at every level. Both rewrite heads require exactly one force. Independent probes cover zero through three forces, plain and located heads, mixed valid/invalid tail chains, and branch-force boundaries for all 12 polymorphic builtins plus `AddInteger`: **132/132 rewrite decisions correct and 132/132 pluc outcome pairs equal**. The Error, application, and force-of-delay exclusions remain intact. Conditions are retained and evaluated, so an ill-forced condition still fails. The fixes preserve the requested failure behavior through the real evaluator.

**F2 — resolved.** `src/backend/eval_reference.ml:1095` matches pluc for both Bool values with zero through three branches. Direct reference evaluation also returns the correct integer values:

| Bool | 0 branches | 1 branch | 2 branches | 3 branches |
|---|---|---|---|---|
| False | fail | 10 | 10 | fail |
| True | fail | fail | 20 | fail |

With the original lambda plus ignored Data argument wrapper, all three successful shapes cost **96,100 CPU / 700 memory** in both pluc and the current cost tracer. All five failing shapes fail in both evaluators. Across the supported successful cases in the rerun primitive probes, **20/20 tracer CPU/memory totals equal pluc**.

**Default output — unchanged in the requested sample.** Fresh default compilations of `fc01-adabasic-port`, `fc01-cabol-ref`, `fc01-cardalog-port`, `fc01-karda-port`, and `fc01-pascard-port` are byte-identical to my round-1 UPLC artifacts, five languages out of five. These exercise actual PV11 output: all contain `dropList`, and four also contain `case`. No golden changes were needed.

**Batch-9 merge and cf35fb447 re-pin — verified in the requested sample.** Fresh `measure.py` compiles produced 41 declared rows across the seven named batch-9 programs and the five output-identity programs. There are zero status, verdict, rejection-kind, or error differences against baseline-r5. Of those rows, 21 belong to the seven batch-9 programs and 20 to the five FC01 samples.

For the seven named programs, I additionally regenerated the standard depth-8 guard contexts, including malformed mutations and purpose rows, and freshly evaluated **both** baseline-r5 UPLC and the current compilations with the same pluc. All 984 verdict/rejection-kind pairs agree; no experiment errors occurred. Every baseline result also reproduces its historical matrix row. Program source bytes equal baseline-r5, and all regenerated context hashes equal the baseline matrix hashes.

| Program | Contexts | Verdict/kind differences |
|---|---:|---:|
| `fc02-adabasic-port` | 103 | 0 |
| `fc03-adabasic-port` | 97 | 0 |
| `fc03-karda-port` | 97 | 0 |
| `fc05-karda-cancel` | 95 | 0 |
| `fc05-karda-claim` | 130 | 0 |
| `fc05-karda-port` | 247 | 0 |
| `fc06-karda-port` | 215 | 0 |

For the precise `test_a4g_fc03_live.ml` pin, I extracted its source and used the installed `Basic_fc03_residual.compile_source` route with its A/B/C parameters and exact A/B accepting context. Separate interpreter processes compiled the current default, current build with only `CABOL_DEBUG_UPLC_DISABLE=pv11case,pv11drop`, and baseline-r5 libraries:

| Compilation | CPU | Memory | Accept / one-signer reject |
|---|---:|---:|---|
| Current default | 19,846,685 | 75,072 | accept / reject (`check`) |
| Current, both PV11 rewrites disabled | 25,541,416 | 90,204 | accept / reject (`check`) |
| Baseline-r5 | 25,541,416 | 90,204 | accept / reject (`check`) |

The disabled output is **byte-identical to baseline-r5**, SHA-256 `868d69b3c5f8da78fe3dc85e771f52df59f01be8bc58cd27342c02b4c12a330b`. Default output has 17 `case` nodes and two `dropList` mentions; disabled and baseline output have neither. The current tracer reproduces all three accepting costs exactly. This isolates the re-pin to the two PV11 rewrite gates on the merged program.

**F3 and requirement documentation — resolved.** The comment at `src/backend/eval_reference.ml:544` now correctly says a non-positive drop count returns the unchanged list. `PLAN.md:630` replaces the stale unchecked evaluator question with the decision and checked result. `USAGE.md:85` and `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md:616` state the user's PV11/Plutus V3 default requirement and the shared O3-only rewrites correctly. The review checks that requirement, not an independent history of network activation dates.

**What I checked**

Evidence root:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11-probes/r2/`

| Check | Result | Evidence files under that root |
|---|---|---|
| Original `optimizer_probes.ml` / `eval_optimizer.py` | All five bad shapes preserve the same pluc failure; six controls unchanged | `optimizer-probes.json`, `optimizer-controls.json` |
| Signature audit and complete builtin force-prefix checks | 185/185 evaluator outcomes; 185/185 optimizer classifications | `force_signatures.md`, `force_prefix_matrix.json`, `force_guard_summary.json` |
| Additional heads, mixed chains, branch boundaries and wrappers | 132/132 correct decisions and equal pluc outcomes | `extended-guards.json`, `extended-pluc.json` |
| `primitive_probes.py`, adding True/0 | Bool 0..3 matrix agrees; supported costs 20/20 exact | `primitives.json`, `primitive-cost-comparison.json` |
| Direct reference Bool values/failures | 8/8 correct | `reference-case-arity.json` |
| Fresh 12-program measurement against baseline-r5 | 41 rows, zero differences | `measure.json`, `measure-comparison.json`, `measure-command.json` |
| Five-language default output identity | 5/5 byte-identical to round 1 | `output-identity.json` |
| Fresh before/after batch-9 guard evaluations | 984/984 equal; baseline historical results reproduced | `batch9-summary.json`, `batch9-*.json` |
| Exact FC03 pin and rewrite-gate attribution | Both pins reproduced; disabling rewrites restores baseline bytes | `pin-comparison.json`, `pin-*.uplc`, `pin_probe.ml` |
| Already-built regression executables | `reg_PV11_rewrite_guards`: 8/8; `test_pluc_case_arity`: 2/2; no skips | `regression-binaries.json`, corresponding `.log` files |
| Binary/library identity and aggregate results | Recorded | `provenance.json`, `summary.json` |

The probe scripts use the existing installed `.cma` libraries through the OCaml interpreter; they do not compile or build project code. Main rerun commands, from the reviewed worktree (`P` is the absolute evidence root above):

```sh
python3 "$P/run_ocaml.py" "$PWD" "$P/optimizer_probes.ml"
python3 "$P/eval_optimizer.py"
python3 "$P/primitive_probes.py"
python3 "$P/run_ocaml.py" "$PWD" "$P/extended_probes.ml"
python3 "$P/eval_extended.py"
python3 "$P/force_prefix_matrix.py"
python3 "$P/run_ocaml.py" "$PWD" "$P/force_guard_matrix.ml" > "$P/force_guard_matrix.tsv"
python3 "$P/batch9.py"
python3 "$P/run_ocaml.py" "$PWD" "$P/pin_probe.ml" pin-default
CABOL_DEBUG_UPLC_DISABLE=pv11case,pv11drop python3 "$P/run_ocaml.py" "$PWD" "$P/pin_probe.ml" pin-disabled
python3 "$P/run_ocaml.py" "$BASEWT" "$P/pin_probe.ml" pin-baseline
python3 "$P/pin_compare.py"
```

`BASEWT` was the existing `scratchpad/takeover/cost-run/baseline-r5-wt` under the same takeover root. The exact 12-program `measure.py` argv, work directory, environment override, and exit 0 are recorded in `measure-command.json`; `batch9.py` consumes those fresh outputs. Subprocesses are bounded. Every oracle run uses `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, version 0.2.0, SHA-256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`.

Limits: I did not rerun the author's full 201-row campaign, full golden suite, or all 84 production traces. The output-identity claim here covers the five freshly compiled UPLC samples. The reference evaluator still supports only Bool Case scrutinees and remains permissive about malformed builtin forces; those existing boundaries were not expanded by this review. F1 failure preservation was established with pluc, not inferred from that reference evaluator.

No dune, lake, build, commit, push, publication, or deployment was run. Only this dossier and files under the designated round-2 probe directory were written.

# Karda prerequisite architecture review

## Verdict

**FAIL for implementation as one combined Karda work order. PASS for the staged work-order architecture below.**

Karda has independently reproducible P0 defects. Its publication path also has P1 integrity and provenance defects. K2 must not start until K-P0, K-P1-PUB, and controller-owned S-02 are accepted.

Review baseline: `audit/2026-06-17-findings` at `4569b15bded9494ba4d2ef44f7aae53d182b1f62`. No Karda files were changed.

A bounded reproduction confirmed two P0 failures:

```text
karda compile examples/karda/table_threshold.karda | pluc --parse-only /dev/stdin
/dev/stdin:1:17: Parse error: Unexpected token after '(': NAME
compile_status=0 pluc_status=1
```

```text
karda compile /tmp/karda-review-definitely-missing.karda
Fatal error: exception Sys_error("...: No such file or directory")
exit=2
```

## 1. Confirmed K-P0 defects

### K-P0.1 — Artifact stdout is contaminated

`src/karda/karda_main.ml:83-88` writes the UPLC to stdout when `-o` is absent. `cmd_compile` then writes `stamp=... ok` to the same stream at `:228-239`. The result is not a UPLC document.

Tests currently preserve the defect:

- `test/karda/test_k1f_fc05_cli.ml:291-349`
- `test/karda/test_k1f_fc05_cli.ml:339-345`
- `test/karda/test_k1f_fc05_cli.ml:351-377`
- `test/karda/test_k1f_fc05_cli.ml:726-730`

Required contract:

- Without `-o`, stdout is exactly the UPLC artifact plus its normal terminal newline.
- Status text and diagnostics go to stderr.
- With `-o`, stdout is empty unless the command explicitly defines a machine-readable result.
- Emit the success stamp only after all requested outputs are committed.
- A compile failure emits no artifact bytes.

Required tests:

- Redirect stdout and pass it to real `pluc --parse-only`.
- Compare stdout byte-for-byte with the direct retained artifact.
- Assert the exact success stamp on stderr.
- Cover legacy TABLE, FC01, FC03, and FC05 routes.
- Cover compile failure after artifact construction and confirm empty stdout.

This is an authorized output-channel correction. It is still a compatibility change and must be documented as such.

### K-P0.2 — File I/O escapes the command boundary

The following paths can raise uncaught exceptions:

- `read_file`: `src/karda/karda_main.ml:58-66`
- direct output writes: `:68-81`
- compile input: `:172`
- eval input: `:249`
- cost input: `:291`

`Karda_tooling.run` already converts many exceptions into controlled failures at `src/karda/karda_tooling.ml:925-938`. Compile, eval, and cost do not have an equivalent command boundary.

Required contract:

- Convert open, read, close, stage, write, flush, close, backup, rename, and rollback errors into stable command-qualified diagnostics.
- Use exit 1 for controlled user-facing failures.
- Never print an OCaml exception or backtrace.
- Quote the affected path in the diagnostic.
- Preserve the old destination on every reported write failure.
- Leave stdout empty on pre-publication failure.

Suggested diagnostic shape:

```text
karda <command>: cannot <operation> "<path>": <stable reason>
```

Tests must cover missing input, unreadable input, directory-as-input, nonexistent output parent, unwritable parent, directory-as-output, and injected write/flush/close/rename failures.

### K-P0.3 — Checked forward references fail in the reference evaluator

The checker accepts acyclic forward references:

- resolution: `src/karda/typed.ml:471-619`
- source-order checked output: `src/karda/typed.ml:620-659`

The reference evaluator then evaluates bindings in source order:

- environment lookup: `src/karda/reference.ml:463-473`
- program evaluation: `src/karda/reference.ml:946-981`

Thus a checked program such as:

```text
b: a >= 1
a: 1
require["ok"] b
```

can fail with `KARD-E2101`.

The fix must use dependency-directed memoized evaluation:

- `Unseen -> Visiting -> Done value`
- Evaluate a referenced checked binding on demand.
- Preserve source order in the returned binding/provenance list.
- Evaluate `require` only after its dependencies are available.
- Reject a forged cyclic checked object with a stable internal/checked-input error.
- Do not sort or rewrite the source AST or artifact.

Required tests:

- one-step backward reference;
- multi-hop forward reference;
- diamond dependency;
- `require` referring forward;
- ordered positive control;
- checker cycle rejection;
- preserved source-order result;
- repeated and concurrent evaluations with no leaked state.

Existing coverage at `test/karda/test_reference.ml:398-421` exercises only ordered bindings. `test/karda/test_k1b_semantic_specialization.ml:141-178` proves that specialization accepts reordered source, not that reference evaluation does.

### K-P0.4 — Table parsing silently drops malformed rows

`src/karda/array_core.ml:3061-3080` implements `table_of_string` with `List.filter_map`. A mixed input can silently discard bad rows and continue with a partial table. The public interface documents this at `src/karda/array_core.mli:940-948`.

Required contract:

- Add a result-returning `table_of_string_result`.
- Report the row index, original row text, and stable reason.
- Reject the complete table if any row is malformed.
- Preserve the existing signature for valid callers.
- If the old wrapper remains, it must fail closed on invalid input. It must not silently retain lossy semantics.

Required red case:

```text
alice:10; broken; bob:20
```

The result must be failure with no partial two-row table. Also test valid, empty, first-invalid, middle-invalid, and last-invalid inputs.

### K-P0.5 — The public PluC helper executes a shell and is unbounded

Confirmed paths:

- shell-based PATH probe: `src/karda/array_core.ml:3099-3100`
- permissive/overflowing cost parse: `:3107-3128`
- interpolated `apply` argument: `:3137-3152`
- shell execution: `:3153`
- ignored cleanup failures: `:3167-3168`
- public API: `src/karda/array_core.mli:978-987`

`apply` is inserted into a single-quoted shell command. The public API accepts arbitrary text. There is no wall-clock limit, output limit, process-group containment, or complete cleanup result.

`Karda_tooling.run_bounded_process` at `src/karda/karda_tooling.ml:532-631` is a useful seam, but it kills only the direct child and suppresses some cleanup failures. It is not sufficient evidence for K2 descendant cleanup.

Required process abstraction:

- invoke executable and arguments directly; never use a shell;
- pass the Data application as one argv item;
- separate stdout and stderr;
- cap both output streams;
- enforce a hard timeout;
- let environment variables reduce fixed maxima, never increase them;
- place the child in a new process group/session;
- on timeout or flood: TERM the group, wait a fixed grace period, KILL the group, reap the direct child, and confirm the group is gone;
- report signal, timeout, output-limit, spawn, wait, and cleanup states distinctly;
- use private temporary paths and close all descriptors;
- do not claim containment of a descendant that deliberately escapes the process group.

Cost parsing must accept exactly one complete cost record. Parse numbers first as `Z.t`. Reject negative values and values outside any legacy `int` API range before conversion. A cost-looking line never overrides a nonzero exit, signal, timeout, output limit, or cleanup failure.

Required tests:

- fake PluC records argv with length or NUL framing;
- shell metacharacters remain one inert argument and create no side effect;
- missing executable;
- nonzero exit with a valid-looking cost line;
- signal;
- timeout;
- stdout and stderr flood;
- negative, overflow, partial, duplicate, and ambiguous cost records;
- child and grandchild cleanup;
- temp and descriptor cleanup;
- parallel invocations.

## 2. Confirmed K-P1-PUB defects

The whole-code plan uses “K-P1” for later K2 work, while Stage 0 uses it for publication hardening. The work orders should use the unambiguous names **K-P1-PUB** and **K2-LIVE**.

### K-P1-PUB.1 — UPLC/map publication can produce mixed generations

`src/karda/karda_main.ml:119-145` stages both files, then renames the UPLC at `:142` and the map at `:144`. If the second rename fails, the visible UPLC is new while the visible map is old. The single-output `write_text` path at `:68-75` truncates the destination directly.

Existing tests at `test/karda/test_k1f_fc05_cli.ml:604-685` cover preflight and some sentinel cases, but not a failure after the first commit rename.

Required publication transaction:

1. Validate source/output/map aliasing before writing.
2. Acquire one deterministic bundle lock shared by all cooperating Karda producers.
3. Stage each output with exclusive private names in the destination directory.
4. Treat write, flush, and close as fallible.
5. Preserve old destinations as rollback inputs.
6. Commit the complete bundle.
7. On any reported commit failure, restore every old destination and remove every staged/backup file.
8. Emit success status only after commit and cleanup succeed.

A persistent lock outside the artifact directory is acceptable if it is created in a private, ownership-checked lock root. Removing a named lock after unlocking creates an inode race and is not acceptable.

Tests must inject a failure at every publication step. Existing UPLC/map sentinels must survive unchanged. If destinations did not exist, failure must not leave either artifact. Two concurrent producers of distinct generations must leave wholly generation A or wholly generation B, never a mixed pair.

Rename plus rollback can provide reported-failure atomicity. It does not prove crash-atomic or lock-free multi-file visibility. Do not claim those stronger properties without generation directories and an atomic manifest/pointer protocol.

### K-P1-PUB.2 — Live maps name the derived source path, not the actual output

The live routes set the map output filename from the source path:

- `src/karda/fc01_live.ml:348`
- `src/karda/fc03_live.ml:241`
- `src/karda/fc05_live.ml:541`

The CLI can publish to an arbitrary `-o` path at `src/karda/karda_main.ml:212-227`.

Required fix:

- Pass the actual logical output filename into map construction.
- An additive optional argument is compatible for direct callers.
- The CLI must supply the exact `-o` path.
- Do not patch the generated JSON text afterward.
- Decode the map in tests and assert exact top-level `file`, exact source entries, nonempty `names`, and nonempty `mappings`.

The legacy TABLE route has no map. Its controlled `--map-output` rejection at `test/karda/test_k1f_fc05_cli.ml:626-643` should remain. Do not fabricate a map to make the route look receipt-ready.

### K-P1-PUB.3 — Route labels can be selected by comments

`src/karda/surface.ml:1266-1269` selects fixture mode if arbitrary source text contains `fixture-residual` or `mode: fixture`. Comments can therefore change an artifact label.

The legacy `Surface.compile` path at `src/karda/surface.ml:783-800` also builds a residual while the public example reports `[HOST-FOLD]`. The false label is visible in `examples/karda/README.md:102-115` and the sample parity record.

Required contract:

- Select residual mode from the actual compiler route.
- Legacy TABLE/SCHEMA lowering is residual and must say so.
- Test-only fixture construction must pass fixture mode explicitly.
- Adding, removing, or changing a comment must not affect the mode, artifact, or route identity.
- Do not add a new default selector or remove a public route under this work order.

### K-P1-PUB.4 — Language version and route identity are conflated

Karda currently reports:

- `LanguageId = "karda"`
- `LanguageVersion = "0.0.0"`

See `src/karda/smoke.ml:8-9` and the live modules. Tests correctly pin `0.0.0`.

Registry values such as `"0.0.0 / fc01-live"` are not valid language versions. The accepted registry must use separate nominal fields:

```text
LanguageId       = karda
LanguageVersion  = 0.0.0
RouteProfileId   = legacy-table-v0 | fc01-live-v0 | fc03-live-v0 | fc05-live-v0
Operation        = compile | eval | cost
Purpose          = Spending
Specialization   = explicit typed value
```

Do not change `0.0.0` without a separate product/version decision. Do not encode the route into the version string.

## 3. Dependency and public-route gates

```text
K-P0 ──> K-P1-PUB ────────────────┐
                                   ├──> accepted profile registry/receipt
S-02 canonical ScriptInfo ──> K2-LIVE
                         K-P1-PUB ─┘
```

The gates are:

| Route | Minimum gate | What remains unavailable |
|---|---|---|
| Legacy TABLE/SCHEMA compile | K-P0 + K-P1-PUB | No real map, retained live runtime, or public receipt |
| FC01/FC03/FC05 compile | K-P0 + K-P1-PUB | Live acceptance still waits for S-02 + K2 |
| FC01/FC03/FC05 eval/cost | K-P0 + K-P1-PUB + accepted S-02 + K2-LIVE | Public sample promotion remains separate |
| Native showcase | Separate native-route work after P0/P1 | K2 does not make this route runtime-complete |
| Any accepted receipt profile | Every operation-specific gate above | Planned/test-only profiles cannot enter the accepted registry |

S-02 is a hard prerequisite for K2 positive evidence. `src/backend/residual_sc_fragment.ml:1063-1073` validates the outer ScriptContext and TxInfo but does not decode field 2 as ScriptInfo. Current Karda tests still use stale `Constr 0 []` ScriptInfo values, including:

- `test/karda/test_fc01_live.ml:294`
- `test/karda/test_fc03_live.ml:149`
- `test/karda/test_fc05_live.ml:143`
- `test/karda/test_k1b_semantic_specialization.ml:371,384`
- `test/karda/test_k1f_fc05_cli.ml:715`

Accepted S-02 must recognize canonical Spending ScriptInfo as `Constr 1 [TxOutRef; Maybe Datum]`, after exact outer and TxInfo shape validation. Wrong tag, non-constructor, and arities 0, 1, and 3 must reject through every retained decoder path.

The rejected S-02 candidate exceeded both fixed size gates and reused private binders. K2 must wait for a fresh accepted S-02 design. It must not copy the rejected decoder or create a weaker Karda-only context validator.

## 4. K2-LIVE architecture

### CLI compatibility boundary

Current dispatch at `src/karda/karda_main.ml:545-552` gives the exact one-argument legacy behavior:

```text
karda eval FILE
karda cost FILE
```

K2 may add:

```text
karda eval FILE --fixture FIXTURE.json
karda cost FILE --fixture FIXTURE.json
```

It must not widen:

```ocaml
type command = Plan | Audit_normalize
```

in `src/karda/karda_tooling.mli:7` and `karda_tooling.ml:10`. Adding `Eval` or `Cost` breaks exhaustive clients and was a blocker in the rejected K2 candidate.

Dispatch order must preserve compatibility:

1. Match exact one-argument `eval FILE` and `cost FILE` first.
2. Match the additive fixture forms second.
3. Keep all other forms on the exact current usage diagnostics.

Therefore a file literally named `--fixture` remains a legacy one-argument filename. Plan, audit-normalize, compile, help, version, defaults, and their diagnostics must remain byte-identical. No-fixture eval/cost must retain their current dummy-Unit artifact and behavior, even where that behavior is not suitable as evidence.

Expose new live functions or adapters. Do not change the public exhaustive command variant.

### Strict fixture envelope

Freeze one strict envelope before implementation:

```json
{
  "flagship": "fc03",
  "script_context": {
    "constructor": 0,
    "fields": []
  }
}
```

A Data value is exactly one of:

```text
{"constructor": <nonnegative integer>, "fields": [<data>...]}
{"int": <integer>}
{"bytes": "<even-length hexadecimal>"}
{"list": [<data>...]}
{"map": [{"k": <data>, "v": <data>}...]}
```

Rules:

- raw input must be valid UTF-8 and strict RFC 8259 JSON;
- reject duplicate, unknown, and missing fields;
- reject comments, trailing content, multiple roots, invalid control characters, and invalid surrogate handling;
- reject floats, exponent notation, booleans, and null where Data is required;
- parse all integers as `Z.t`;
- Data integers remain arbitrary precision;
- constructor indices must be nonnegative;
- bytes must contain even-length hexadecimal;
- `flagship` must match the selected canonical source route;
- fixture diagnostics must be located at the fixture file and use one frozen `KARD-K2-E...` family.

Freeze these maxima:

- raw fixture bytes: 1,048,576;
- JSON nesting depth: 64, with the root at depth 1;
- JSON values: 10,000, counting every object, array, string, number, boolean, and null value;
- Data work units: 10,000, counting every Data node and every map entry.

Enforce limits during parsing. Parsing an unbounded recursive tree and checking it afterward is not acceptable because it can raise `Stack_overflow`. Test exactly-at-limit success and limit-plus-one controlled failure for every limit.

Fixture read, JSON parse, Data construction, and canonical ScriptContext validation must finish before source read, compilation, artifact serialization, reference evaluation, or PluC launch. A marker child must prove that invalid fixtures never launch PluC.

### Retained artifact identity

Each live invocation must produce one owning route result from `Fc01_live`, `Fc03_live`, or `Fc05_live`. That one immutable object must retain:

- exact source bytes and logical path;
- route and specialization;
- pretty UPLC;
- compact UPLC;
- source map;
- fingerprint;
- parsed ScriptContext Data.

Evaluation and costing must consume that object. They must not recompile through `Surface`, use a host oracle, or reconstruct a second artifact.

The accepted FC05 clean-build identity is:

```text
pretty bytes:  117568
compact bytes: 74996
map bytes:     38223
fingerprint:   0f13721b73a735befab2941afa8157d2
```

K2 must reproduce this tuple for the unchanged no-fixture route. A new tuple can replace it only through an explicit reviewed artifact change.

Positive and negative fixtures for one source must have identical UPLC, map, and fingerprint. Only the captured ScriptContext Data may differ.

### Eval result classification

Use the retained evaluator with the exact parsed Data.

- Exit 0 only for `Success(unit)`.
- An actual validator `Failure` is a runtime reject and exits 1.
- `Unsupported` is an evidence error and exits 1.
- A non-unit success is an evidence error and exits 1.
- Compile and fixture failures leave stdout empty and use controlled stderr diagnostics.
- Do not collapse Failure, Unsupported, and non-unit Success into one Boolean.

### Cost result classification

Invoke PluC with an argv equivalent to:

```text
pluc --costs-stdout --arg <exact canonical Data text> <private artifact path>
```

The Data text must be one argv item.

The process status dominates output:

- `Measured cpu=N memory=N`, exit 0, only if the process exited 0, exactly one complete nonnegative in-range cost record was parsed, and cleanup succeeded.
- `Uncosted reason=...`, exit 1, for missing PluC, nonzero exit, signal, timeout, output limit, malformed/ambiguous/negative/overflow cost, or uncertain cleanup.
- A rejecting validator is not assigned a measured cost unless the selected PluC contract provides trustworthy rejection-cost evidence. Otherwise it remains honestly `Uncosted`.

A fake PluC must capture argv using length framing or NUL separators. Tests must prove that positive and negative fixtures use the same artifact hash and that their exact Data argument is the only runtime-input difference.

### Cleanup and concurrency

K2 acceptance requires:

- direct child and ordinary descendant termination on timeout/flood;
- TERM, grace, KILL, reap, and group-disappearance evidence;
- no inherited pipe hang;
- no leaked temporary artifact or output;
- no leaked descriptor;
- injected open/write/flush/close/remove/wait/kill failures;
- no `Measured` result if cleanup is uncertain;
- multiple concurrent eval/cost invocations with private state and deterministic output;
- no module-global mutable state.

### FC05 optimization/no-win

K2 is incomplete without either:

1. a reviewed smaller FC05 artifact that passes the same source, map, structural, semantic, canonical-context, determinism, and fixed-size gates; or
2. a reviewed measured no-win record.

The no-win work order must freeze a small candidate set before running it. Record every candidate’s identity, pretty/compact/map sizes, fingerprint, positive and negative evaluator results, PluC status, and measured costs where valid. A size-only comparison is not optimization evidence. The existing sentence “No safe Karda-only optimizer reduction was found” is not an accepted measured no-win decision.

## 5. Sample parity and registry truth

The current matrix is correctly `0 public / 16 test-only / 0 absent`. All four Karda cells remain test-only.

The supplemental Karda FC sources are not canonical `Fc*_live` sources despite current matrix route labels:

- FC01 uses `ASSERT ... IN SIGNERS` and `VALID-LOWER`
- FC03 uses `SIGNER-COUNT`
- FC05 uses legacy residual claim/cancel statements

They route through legacy residual parsing. Their evidence cannot be lent to canonical 9-statement FC01, 6-statement FC03, or 16-statement FC05 artifacts.

Future promotion therefore needs checked-in human canonical live sources, or a separately reviewed live adapter that proves the actual route. It also needs exact independent vectors:

- FC01: 3 — mature, early, wrong signer;
- FC03: 4 — threshold success, insufficient signers, duplicate signer case, over-bound case;
- FC05: 5 — Claim success/failure, Cancel success/failure, unknown action;
- native showcase: 2 runtime vectors plus one invalid source.

Do not combine several negative meanings into one fixture.

`make examples-karda` at `Makefile:174-181` scans only top-level `examples/karda/*.karda`, performs compile-only checks, and uses predictable shared `/tmp/karda_ex_...` outputs. It does not exercise the supplemental family sources or live eval/cost. This target can remain a lane compatibility gate, but it is not public-route evidence.

No Stage 0 Karda work order may change a sample-parity cell state. Promotion is a later atomic deliverable after accepted routes and receipts exist.

## 6. Work-order decomposition and ACLs

Every work order belongs to the isolated Karda worktree. The Karda middle-manager must load `glm-lane`, dispatch GLM, wait, inspect the full diff, run the gates, and obtain fresh Sol xhigh review. The controller must not edit Karda frontend paths.

Execute these serially in the Karda lane. Do not run overlapping work orders concurrently.

| Work order | ACL | Required result |
|---|---|---|
| K-P0-REF | `src/karda/reference.ml`, `test/karda/test_reference.ml` | Memoized dependency evaluation with source-order results |
| K-P0-TABLE | `src/karda/array_core.ml`, `src/karda/array_core.mli`, `test/karda/test_karda.ml` | Result-returning fail-closed table parser |
| K-P0-PROC | new `src/karda/karda_process.{ml,mli}`, `src/karda/dune`, necessary `array_core.{ml,mli}`, `test/karda/dune`, focused process tests | Shell-free bounded argv execution and strict cost parsing |
| K-P0-CLI | `src/karda/karda_main.ml`, `test/karda/test_k1f_fc05_cli.ml`, `test/karda/test_tooling_cli.ml` | Pure artifact stdout and controlled command I/O |
| K-P1-PUBLISH | `src/karda/karda_main.ml`, `test/karda/test_k1f_fc05_cli.ml` | Locked staged publication, rollback, two-producer coherence |
| K-P1-PROVENANCE | `src/karda/surface.ml`, `src/karda/fc01_live.ml`, `src/karda/fc03_live.ml`, `src/karda/fc05_live.ml`, matching interfaces and focused tests | Actual output map provenance and route-derived labels |
| K2-A-FIXTURE | new `src/karda/live_fixture.{ml,mli}`, `src/karda/dune`, focused fixture tests | Strict bounded JSON/Data and canonical S-02 validation |
| K2-B-EVAL | additive live adapter in `karda_tooling.{ml,mli}`, `karda_main.ml`, fixture module, focused CLI/live tests | Public retained-artifact eval without variant widening |
| K2-C-COST | process module, additive live adapter, `karda_main.ml`, focused process/CLI tests | Status-dominant cost, captured Data, cleanup, concurrency |
| K2-D-FC05 | FC05 live implementation/tests only if an optimizer is selected; otherwise evidence tests/receipt | Accepted optimization or measured reviewed no-win |

Because K-P0-TABLE and K-P0-PROC both touch `array_core`, PROC must rebase after TABLE. K-P0-CLI must integrate after PROC. K-P1-PUBLISH must integrate before K-P1-PROVENANCE. K2 starts only from the accepted P0/P1/S-02 base.

Each logical work order gets one initial GLM attempt and at most the authorized repair attempts. A failed full gate or exhausted budget becomes `DEFERRED`; it does not become a partial pass.

Minimum lane gates after each accepted slice:

```text
nix develop -c make test-karda
nix develop -c make test-karda-examples
```

Final P0/P1 and K2 gates must also include:

```text
nix develop -c make test-frontends
nix develop -c make test-family-portfolio
nix develop -c make test-family-native-identity
nix develop -c make test-validity-arity-pluc
nix develop -c make test-language-sample-parity-audit
nix develop -c make check-language-sample-parity-generated
```

The intentional all-public parity gate remains red until the later promotion phase.

## 7. Stop rules and nonclaims

Stop and reject the candidate on any of these conditions:

- Karda frontend changes appear in the controller worktree.
- A work order exceeds its ACL.
- Artifact stdout contains a stamp or diagnostic.
- Any malformed table row is dropped.
- Any external command uses a shell.
- A timeout/output limit leaves a child or ordinary descendant alive.
- Cleanup uncertainty is reported as `Measured`.
- UPLC and map can become different generations.
- A source comment changes the route label.
- A map names a derived filename instead of the actual output.
- `Karda_tooling.command` is widened.
- One-argument eval/cost, a source named `--fixture`, plan, audit, compile, or default behavior drifts.
- K2 uses stale `Constr 0 []` ScriptInfo.
- JSON/Data parsing is recursive without pre-enforced depth and node bounds.
- The full Karda gate is nondeterministic or fails once.
- A K2 artifact differs from the direct owning live route without an approved artifact change.
- S-02 is not accepted.
- The attempt budget is exhausted.

Do not claim:

- public sample parity or any promoted Karda cell;
- general keyed-array language completion;
- compiled lookup, alignment, group, or join support;
- native-showcase readiness from K2;
- canonical FC evidence from the legacy supplemental sources;
- crash-atomic multi-file publication without a manifest/pointer protocol;
- containment of deliberately escaped process groups;
- valid Flat or double-CBOR output;
- measured rejection costs without trustworthy tool evidence;
- an FC05 optimization/no-win result from size observations alone;
- a real version beyond `0.0.0`.

The rejected K2C worktree and its SHA-256 `592238ae5e5f5c78d009c32d7e873c798f904e3707896cb006e87553ee433a53` are forensic evidence only. Its useful seams may inform new tests, but its code must not be copied or cherry-picked. It widened the command variant, used stale ScriptInfo, left JSON/Data recursion unbounded, changed legacy parsing and plan/audit diagnostics, omitted boundary controls, and had a nondeterministic full gate.

## Final architecture decision

**PASS as a work-order architecture only if execution is:**

```text
K-P0-REF
→ K-P0-TABLE
→ K-P0-PROC
→ K-P0-CLI
→ K-P1-PUBLISH
→ K-P1-PROVENANCE
→ wait for accepted S-02
→ K2-A-FIXTURE
→ K2-B-EVAL
→ K2-C-COST
→ K2-D-FC05
→ accepted registry/receipt
→ later public sample promotion
```

**FAIL if K-P0, publication hardening, S-02, and K2 are combined, reordered across their dependencies, or used to promote any Karda public route before their independent full gates and fresh reviews pass.**

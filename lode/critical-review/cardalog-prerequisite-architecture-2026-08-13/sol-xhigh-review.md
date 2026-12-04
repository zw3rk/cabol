# CardaLog P0/P1 and later L-C3 — independent architecture review

## Verdict

**FAIL as one work order.**

The CardaLog part is executable only after it is split into bounded, ordered work orders and several compatibility decisions are frozen. The corrected architecture is sound:

```text
controller arbitrary-integer CPS literal
                 └──► CardaLog P0 arithmetic
                          └──► P0 mode
                                  └──► P0 diagnostics
                                          └──► P1 publication/identity
                                                  └──► P1 process boundary
                                                          └──► accepted profiles

controller S-02 ─────────────────────────────────────────────► L-C3
                                                               native bounded-auth only
```

CardaLog P0/P1 can proceed independently of S-02. L-C3 cannot proceed until S-02 passes.

Reviewed branch: `audit/2026-06-17-findings`  
Reviewed HEAD: `4569b15bded9494ba4d2ef44f7aae53d182b1f62`

`git diff 5f40788e..HEAD -- src/cardalog test/cardalog examples/cardalog Makefile` is empty. No CardaLog product fix has landed since the whole-code audit. The findings below therefore remain live.

No files were changed. No build or test was run for this read-only review.

## Confirmed current defects

### C-P0.1 — legacy CardaLog integers are machine integers

The rich CardaLog `Syntax` and reference stack already use `Z.t`. The public no-selector legacy route does not:

- `Surface.stmt` stores fact arguments, thresholds, and goal arguments as `int`.
- `Surface.parse_int_literal` calls `int_of_string`.
- `Surface.policy.threshold` is `int`.
- `Relcore.TInt` stores `int`.
- `Relcore.sum_int_column` uses machine `+`.
- `Surface.compile_policy_host_fold` uses `List.fold_left (+) 0`.
- The shared CPS AST exposes only `VInt of int`; textual UPLC code generation converts it with `Z.of_int`.

The whole-code audit reproduced a wrong host-fold validator from two `max_int` facts. Machine overflow made the host decide the sum was below the threshold and emit an error validator even though the mathematical sum was above it.

Oversized decimal input is also uncontrolled. `parse_int_literal` claims to return `None`, but `int_of_string` raises `Failure "int_of_string"` for a valid decimal outside the machine range.

This is a correctness defect, not only a diagnostic defect.

### C-P0.2 — comments select compiler semantics

`Surface.parse` discards lines beginning with `%` or `#`. Later, `Surface.compile` lowercases and scans the original raw source for:

- `mode: host-fold`
- `mode=host-fold`
- `teaching host-fold vault`

Thus text that the parser classifies as a comment can select host-fold instead of residual compilation.

The checked-in `examples/cardalog/vault_host_fold.clog` depends on `% mode: host-fold`. Removing or adding comment text can change the generated validator and residual-mode stamp.

### C-P0.3 — legacy input and output failures escape the CLI contract

`cardalog_main.ml` has a throwing `read_file` and throwing `write_text`:

- Missing or unreadable input in legacy `compile` or `explain` can escape as `Fatal error: exception Sys_error`.
- Oversized legacy integers can escape as `Failure("int_of_string")`.
- Output open, write, close, or map-write failures are not converted to stable CardaLog diagnostics.

Native bounded-auth and flagship input reads already use a `result`-returning helper in `cardalog_tooling.ml`. The defect is not uniform across all routes. Output publication remains throwing across all compile routes.

### C-P1.1 — successful multi-artifact publication is not transactional

The L-C4 fix only handles one case: an unsupported legacy source-map request now fails before writing the UPLC. It does not make successful publication atomic.

Current order:

- Legacy: write UPLC, print success stamp, then write map.
- Flagship: write UPLC, print success stamp, then write map.
- Native bounded-auth: write UPLC, print success stamp, then write map.

A late map failure can therefore leave a new UPLC with an old, absent, or invalid map. The command can print success before the bundle is complete.

There are no injected write, close, rename, cleanup, or parent-replacement tests. Existing malformed-input and unsupported-map sentinel tests fail before publication begins and do not cover this boundary.

A strict claim of atomic publication is impossible for two independently visible mutable paths unless the public authority changes. An exclusive lock plus rollback can guarantee final-state consistency among cooperating writers, but it is not an atomic two-file update for lock-free readers.

The clean choices are:

1. Publish immutable generation files and atomically commit one manifest or pointer as the bundle authority.
2. Publish an entire bundle directory through one atomic directory rename.
3. Weaken the claim to “transactional final state for cooperating writers” and state that limitation explicitly.

The first option best matches the later receipt architecture. It is also a compatibility decision and must be approved before implementation.

The rejected CardaLog native-evidence candidate must not be reused. Its publication path was rejected because it re-resolved a checked parent pathname, ignored cleanup failures, omitted parent-replacement and cleanup-failure tests, and did not prove the race winner byte-for-byte.

### C-P1.2 — source-map output identity is wrong for custom output paths

Flagship and bounded-auth lowerers embed fixed source-map `file` values such as:

- `fc01_live.uplc`
- `fc03_live.uplc`
- `fc05_dispatch_live.uplc`
- `bounded_auth.uplc`

The public CLI accepts arbitrary `-o`. `rewrite_source_map_provenance` changes `sources` but does not change `file`. A compilation to `/tmp/result.uplc` can therefore publish a map that claims a different output file.

Current tests prove actual input-source provenance. They do not prove that the map’s `file` equals the actual public output.

### C-P1.3 — route identity is incomplete or conflated

The product consistently uses public language version `0.0.0`. That is not itself a proven mislabel. The defect is that current evidence mixes distinct concepts:

- The parity registry stores strings such as `0.0.0 / fc01-live`.
- `fc01-live` is a specialization or route, not a language version.
- Bounded-auth JSON records `route: bounded-auth` but does not consistently bind language ID, language version, purpose, operation, and route-profile identity.
- Internal milestone names such as `cardalog-lc2-bounded-auth` are compiler/specialization identities, not public language versions.
- The bounded manifest uses OCaml `Digest`/MD5 for source and map fingerprints. It labels the map algorithm honestly, but those values cannot become release receipt authority.

The accepted registry must use separate nominal fields:

- `LanguageId`
- `LanguageVersion`
- `RouteProfileId`
- `Purpose`
- `Operation`
- optional typed specialization
- compiler/tool versions

Existing MD5 values can remain compatibility fields. New receipt authority must use SHA-256 over complete typed objects and exact bytes.

### C-P1.4 — CardaLog external commands use shell construction

Confirmed external-process seams are:

- `Relcore.pluc_on_path`: `Sys.command "command -v pluc ..."`
- `Relcore.pluc_cost_of_uplc`: constructs a shell command and interpolates caller-supplied `apply`.
- `Fc03_live_cps.serialization`: invokes `timeout 30 pluc ...` through a shell.
- `Fc05_dispatch_cps.flat_encode`: same pattern.

`apply` is a public library argument. A single quote or shell metacharacter can escape its intended argument position. The serializers have an outer `timeout` executable but no complete output cap, process-group cleanup proof, or structured status. The cost seam has no internal wall-clock bound.

Process status must dominate parsing. A nonzero exit that prints a plausible cost or Flat payload must never be accepted.

### Confirmed but outside P0/P1 scope

Do not expand these bounded repairs into general CardaLog completion:

- Rich `Syntax`/`Checked`/`Planner` constructs are not generally lowered.
- Flagships are exact-source specializations.
- Only Spending is implemented.
- Flagship public eval/cost adapters do not exist.
- Top-level examples exercise the legacy compiler only.
- `examples/cardalog/README.md` says `FORBID` wins if conflicting routes are present, while current code rejects route conflicts.

The stale README statement should be corrected with the mode work, but it is not a reason to enlarge P0 into general language completion.

## Required architecture decisions before dispatch

Five decisions must be explicit.

1. **Integer resource cap.** Arbitrary precision is a semantic value-domain requirement, not permission for unbounded source or generated code. Freeze an exact decimal-digit or source-size limit. The limit must be independent of `max_int`. Test the limit and limit-plus-one.

2. **Surface compatibility.** Migrating `Surface.Fact`, `Threshold`, and `Goal` values from `int` to `Z.t` changes an exposed module type. Approve that break, or accept a more complex additive representation.

3. **Mode syntax.** Replace raw-source scanning with a parsed directive such as `MODE HOST-FOLD.` while keeping residual as the default. This changes `vault_host_fold.clog` and any private source that relied on comment markers. It requires explicit approval.

4. **Publication authority.** Select an atomic bundle directory or immutable generation plus atomic manifest. Do not call two independent renames “atomic.”

5. **Stdout contract.** With no `-o`, compile writes UPLC and then a `stamp=... ok` line to stdout. Relative to the prerequisite rule that artifact output and status are separate, stdout is contaminated. Moving the stamp to stderr is correct but is a pinned behavior change and needs approval.

## Recommended arbitrary-precision design

### Controller substrate slice S-Z

Add an arbitrary-precision CPS literal without changing existing `VInt` users:

```ocaml
type value =
  | VInt of int
  | VInteger of Z.t
  | ...
```

Add `Cps_builder.integer : span -> Z.t -> term`. Textual code generation must emit the exact UPLC integer without `Z.to_int`. Update pretty-printing and exhaustive consumers.

Likely ACL:

- `src/cps/cps_ast.ml`
- `src/cps/cps_ast.mli`
- `src/cps/cps_pp.ml`
- `src/backend/cps_builder.ml`
- `src/backend/cps_builder.mli`
- `src/uplc/codegen_textual.ml`
- focused controller-owned CPS/UPLC tests

Red/green controls:

- A positive literal larger than `max_int` reaches UPLC unchanged.
- A negative literal smaller than `min_int` reaches UPLC unchanged.
- Existing `VInt` output remains byte-identical.
- Optimizer and pretty-printer do not narrow the value.
- Full controller/backend and language suites pass.

This is preferable to synthesizing a large integer from machine-sized multiplication/addition chunks. Such a synthesized expression can be accidentally constant-folded through machine integers and increases UPLC size with digit count.

### CardaLog P0 arithmetic representation

After S-Z:

- Parse semantic integer tokens with `Z.of_string` after lexical validation and the frozen digit cap.
- Keep structural indexes such as `COLUMN` as checked machine integers with a distinct parser.
- Change legacy Surface fact values, thresholds, and goal integers to `Z.t`.
- Add a compatibility-preserving `Relcore.TInteger of Z.t` while retaining `TInt of int`.
- Define one numeric extraction helper that treats `TInt n` and `TInteger z` as the same mathematical value.
- Add `sum_integer_column : ... -> Z.t`.
- Keep old machine-returning APIs only as checked compatibility wrappers.
- Add Z-valued residual compilation entry points while retaining old `int` wrappers.
- Use `Z.add`, `Z.compare`, and `Cps_builder.integer` throughout Surface host-fold and residual lowering.
- Never use `Z.to_int` or `int_of_string` on a semantic integer.

The dual RelCore constructors are bounded compatibility debt. A later approved breaking change can collapse them.

## Smallest CardaLog GLM work orders

Each slice must run through a CardaLog lane middle-manager in an isolated CardaLog worktree. The controller must not edit `src/cardalog`, `test/cardalog`, or `examples/cardalog`.

The middle-manager must load the `glm-lane` skill, dispatch GLM, wait, inspect every changed line, run `make test-cardalog`, run the focused gates, and obtain a fresh Sol review. Each logical work order gets one initial GLM dispatch and at most two materially different repair dispatches.

### C-P0a — exact integer semantics

Depends on S-Z.

ACL:

- `src/cardalog/surface.ml`
- `src/cardalog/relcore.ml`
- `test/cardalog/test_cardalog.ml`
- only directly necessary CardaLog interface/test files discovered by compilation

Red tests:

- `max_int + max_int` compares correctly in host-fold.
- Negative underflow and mixed-sign sums compare correctly.
- Large positive and negative values outside the machine range work in both host-fold and residual evaluation.
- Threshold and fact values remain exact through parse, resolve, CPS, UPLC, and evaluation.
- The frozen digit limit is accepted; limit-plus-one returns one stable located error.
- Invalid decimal syntax and a resource-limit error are distinct.
- Existing small `Relcore.TInt` callers remain green.
- No `int_of_string`, `Z.to_int`, or machine `+` remains on the semantic path.

Stop if exact large values cannot reach UPLC without narrowing, or if the work requires changing shared CPS after S-Z.

### C-P0b — parsed mode selection

Depends on accepted C-P0a and the mode compatibility decision.

ACL:

- `src/cardalog/surface.ml`
- `test/cardalog/test_cardalog.ml`
- `examples/cardalog/vault_host_fold.clog`
- `examples/cardalog/README.md`

Red tests:

- Adding any of the three old marker strings to `%` and `#` comments does not change the route, residual mode, or UPLC.
- Removing comments does not change semantics.
- `MODE HOST-FOLD.` selects host-fold.
- The no-mode default remains residual.
- Duplicate or conflicting mode directives fail with a located diagnostic.
- A mode-looking substring inside an identifier or other token is inert.
- The updated host-fold example still exercises host-fold.
- The stale README conflict-precedence statement is corrected.

Implementation must delete raw-source substring scanning. A parsed statement or an explicit CLI selector is required.

Stop if preserving old comment-driven behavior is demanded. That would preserve the defect.

### C-P0c — controlled diagnostics and no partial output

Depends on accepted C-P0a/P0b.

ACL:

- `src/cardalog/cardalog_main.ml`
- `src/cardalog/cardalog_tooling.ml`
- `src/cardalog/cardalog_tooling.mli`
- optional new `src/cardalog/cardalog_io.{ml,mli}`
- `src/cardalog/dune` only if the helper is added
- `test/cardalog/test_tooling_cli.ml`

Red tests:

- Missing input, directory-as-input, unreadable input, malformed source, and oversized integer all return stable nonzero exits without `Fatal error`.
- Numeric source errors include path, line, column, and offending token.
- Missing parent, directory-as-output, unwritable output, and injected open/write/close failures return operation-specific diagnostics.
- A failure produces no fresh destination.
- A failure preserves pre-existing UPLC and map sentinels byte-for-byte.
- No success stamp is printed on failure.
- Legacy `explain` and `compile`, native compile, and flagship compile all use the controlled I/O boundary.

Use injected failures for reliable tests. Permission-bit tests alone are not portable when run with elevated privileges.

### C-P1a — publication, map identity, and route identity

Depends on all C-P0 slices and the publication/stdout decisions.

ACL:

- `src/cardalog/cardalog_main.ml`
- `src/cardalog/cardalog_tooling.ml`
- `src/cardalog/cardalog_tooling.mli`
- the accepted CardaLog I/O/publication helper
- `src/cardalog/dune` if needed
- `test/cardalog/test_tooling_cli.ml`

Red tests:

- Late map-stage, fsync, commit, rename, and cleanup failures preserve every old destination.
- Fresh failures leave no artifact, map, manifest, staging file, or staging directory.
- Two distinguishable producers targeting the same bundle finish with one complete generation, never mixed final files.
- The race winner is byte-identical to one known-good serial generation.
- Parent replacement, output/map aliasing, symlinks, duplicate destinations, and cleanup failures fail closed.
- A custom `-o` makes source-map `file` equal the exact public output path and `sources` equal the actual input source.
- Default output has the corresponding correct map identity.
- Route evidence separates language ID, `0.0.0` language version, route profile, Spending purpose, specialization, and operation.
- MD5 compatibility fields are not accepted as receipt authority.
- Compile-to-stdout contains only UPLC; status goes to stderr, if that compatibility decision is approved.
- Existing no-map legacy behavior stays explicit and fails before mutation.

Do not use pathname `lstat` followed by unchecked pathname re-resolution as the publication trust boundary. Use a stable verified parent-directory handle or an equivalent reviewed no-follow identity scheme. If the selected platform/API cannot meet that requirement, stop and report the exact limitation.

### C-P1b — bounded argv process boundary

Depends on accepted C-P1a. It can be a separate module and review.

ACL:

- `src/cardalog/relcore.ml`
- `src/cardalog/fc03_live_cps.ml`
- `src/cardalog/fc05_dispatch_cps.ml`
- affected `.mli` files
- optional new `src/cardalog/cardalog_process.{ml,mli}`
- `src/cardalog/dune`
- focused CardaLog process tests, preferably a new dedicated test file and `test/cardalog/dune`

Requirements:

- Resolve bare `pluc` once through a frozen PATH policy.
- Execute only an argv array.
- Pass `--arg` and its value as separate argv tokens.
- Apply wall-clock, stdout, and stderr caps.
- Treat exit/signal/timeout status as authoritative before parsing output.
- On failure: TERM, bounded grace, KILL, direct-child reap, and verified process-group disappearance.
- Use private per-run files/directories.
- Treat setup, open, write, wait, cleanup, and malformed output as controlled errors.
- Preserve the distinction between unavailable PluC and a PluC execution failure.

Red tests with a fake PluC:

- Spaces and shell metacharacters remain one literal argument and create no injected file.
- A nonzero process that prints plausible cost or Flat output fails.
- Empty, malformed, or oversized output fails.
- Timeout and output flood terminate and clean up.
- A descendant cannot remain after timeout.
- Signal exits are distinct from semantic or parser errors.
- Temporary inputs and outputs are removed; cleanup failure is reported.
- Success parses exact expected output.
- An `apply` string containing quotes is unchanged in the fake child’s argv.

Stop if any `Sys.command`, shell redirection, `sh -c`, or external `timeout` wrapper remains in a public CardaLog process path.

## S-02 gating of L-C3

S-02 is a controller substrate prerequisite for L-C3 only.

The shared ScriptInfo decoder must first reject:

- non-constructor ScriptInfo;
- wrong constructor tag;
- arity 0, 1, or 3;
- wrong purpose before business logic.

It must retain the canonical Spending form, tag 1 and arity 2, decode once, use fresh private binders, and pass its size and full regression gates.

Until S-02 passes:

- Do not dispatch L-C3.
- Do not accept ScriptInfo-dependent live evidence.
- CardaLog P0/P1 may continue.
- Pure receipt work may continue.

## Later L-C3 work order

L-C3 qualifies only the native bounded-authorization semantics. It does not qualify FC01, FC03, or FC05.

Use a fresh post-S-02 CardaLog worktree. Do not reuse or cherry-pick rejected commits `66e157de7` or `f21d25b08`. Rejected worktrees remain forensic evidence.

Frozen ACL:

- `test/cardalog/test_bounded_auth.ml`

Production changes are forbidden. A discovered production defect stops the lane.

### Strict evaluator classifier

The production `Cardalog_tooling.evaluate_bounded` is already strict:

- `Success (VConst Unit)` → accept
- `Failure` → reject
- `Unsupported` → evidence error
- any other `Success` → evidence error

The rejected L-C3D test candidate lost that distinction by using `is_unit_success` as a total Boolean classifier. That made Failure, Unsupported, and non-Unit Success all look like `false`.

The test observation must instead return a typed result:

```ocaml
type validator_outcome = Accept | Reject

let classify = function
  | Success (VConst Unit) -> Ok Accept
  | Failure _ -> Ok Reject
  | Unsupported message -> Error (`Unsupported message)
  | Success value -> Error (`Non_unit_success value)
```

`is_unit_success` can remain a predicate. It cannot be the classifier.

Classifier controls must cover at least:

- Success Unit
- Failure
- Unsupported
- Success Integer
- Success Boolean or another non-Unit value

Replacing the classifier with `is_unit_success` must make the mutation control fail.

### Reference/retained agreement

For every witness:

1. Build through `Bounded_auth_plan.build`.
2. Compile through `Bounded_auth_cps.compile`.
3. Evaluate that retained compiled value.
4. Independently analyze source through `Cardano_relations.analyze_source`.
5. Execute through `Reference_executor.execute`.
6. Extract the derived authorization relation.
7. Require reference outcome equals the explicit expected outcome.
8. Require retained outcome equals the explicit expected outcome.
9. Require reference equals retained.

No observation or artifact may be borrowed from another source, witness, or vector.

The witness matrix must include:

- no signer: reject;
- allowed signer: accept;
- blocked signer: reject;
- unlisted signer: reject;
- unlisted plus allowed: accept;
- duplicate allowed signer: accept under Set semantics;
- duplicate blocked signer: reject.

Run the matrix for the original, alpha-renamed, and every admitted ordering variant.

### Property matrix

Retain the prior L-C3D requirements:

- True original-versus-alpha-renamed comparison.
- All six permutations of allow, signer, and negated-deny goals.
- Declarations first, interleaved, and allowed use-before-declaration layouts.
- Structural safe-schedule evidence.
- Unsafe negation rejected as `CLOG-E2301` at the unbound variable.
- Duplicate allow/deny errors at the second fact.
- Empty, 1, 8, and 9 row bounds.
- Empty deny table allowed.
- Cross-table overlap allowed with deny winning.
- Eight runtime signers handled; ninth fails closed.
- Same-source build, plan, artifact, metrics, map, residual mode, and fingerprint determinism.
- No cross-source byte-identity requirement.

### Independent mutation sensitivity

The rejected helper used:

```ocaml
reference_changed || retained_changed
```

That permits one oracle to remain insensitive.

Require two independent assertions:

```text
exists witness where reference outcome changes
exists witness where retained outcome changes
```

Prefer one named semantic mutant for which both paths change and still agree. At minimum, the two existence claims must be separate; no `||` may combine them.

A change in source text, plan bytes, UPLC bytes, source map, or fingerprint is not semantic mutation sensitivity.

### L-C3 stop conditions

Stop immediately if:

- S-02 is not accepted on the base.
- A valid case produces Unsupported or non-Unit Success.
- Reference and retained outcomes disagree.
- Either mutation-sensitivity assertion fails.
- A semantic property is decided from labels, exact source text, artifact inequality, or fingerprint inequality.
- Any witness skips either oracle.
- All witnesses have one truth value.
- The fix requires production code or widening the one-file ACL.
- A full CardaLog or family gate regresses.
- Three GLM implementation dispatches are exhausted.

After three failed dispatches, record `DEFERRED`. Do not weaken the gate.

## Exact CardaLog public-route gates

| Route candidate | Current boundary | Prerequisite acceptance gate | What it cannot claim |
|---|---|---|---|
| Legacy `compile FILE` | Public compile; no source map; machine-integer and comment-mode defects | All C-P0/P1 gates; exact language/version/route identity; controlled I/O; approved stdout contract | No public eval, retained runtime, or native-showcase semantic qualification |
| Native `--native bounded-auth` | Public compile/check/format/plan/explain/eval/cost/map; source remains under `test/cardalog/fixtures` | C-P0/P1, S-02, accepted L-C3, exact operation-specific exits, map identity, public source added later | Does not qualify legacy `payment_forbid.clog` or any flagship |
| Flagship `--flagship fc01` | Exact-source compile/plan specialization | C-P0/P1 artifact route; honest exact-source specialization label | No public eval/cost; current family `port.clog` is not the retained canonical rich source |
| Flagship `--flagship fc03` | Exact-source compile/plan specialization | Same | No public eval/cost; current family source does not match the internal canonical source bytes |
| Flagship `--flagship fc05` | Exact-source dispatch compile/plan specialization | Same, with exact dispatch/Claim/Cancel artifact identity | No public eval/cost; current Claim/Cancel family files are not the retained dispatch source |

Operation-specific native exits must be frozen exactly:

- `eval`: accept 0, actual validator failure 2, evidence error 3.
- `cost`: accept or actual validator failure currently exits 0 because cost reporting itself succeeded; evidence error exits 3.
- Parse/check/setup failures exit 1.

Do not apply one generic exit rule to every operation.

The current checked-in flagship family sources are not byte-equal to `Fc01_live_plan.canonical_source`, `Fc03_live_plan.canonical_source`, or `Fc05_dispatch_plan.canonical_source`. The exact-source guards will reject them. A later promotion work order must add genuine checked-in human canonical sources or implement an approved public adapter. Tests must not generate source authority at runtime.

The current native parity cell is `examples/cardalog/payment_forbid.clog` on the legacy Surface route. L-C3 proves bounded authorization. It cannot silently qualify that existing cell. A later promotion must explicitly choose and review a new bounded-auth native candidate or add honest runtime evidence for the legacy candidate.

## Sample-parity boundary

Keep the matrix unchanged:

- 0/16 `example`
- 16/16 `test-only`
- 0 `absent`
- every `public_command` remains `null`

CardaLog still needs exact later vector cardinalities:

- FC01: 3
- FC03: 4
- FC05: 5
- native-showcase: 2

Current grouped two-vector records do not satisfy those counts.

P0/P1 may qualify prerequisite route facts. L-C3 may qualify bounded-auth semantic facts. Neither action promotes a cell.

The current checker’s fixed selector-position assumption is unsuitable for the later registry. The accepted registry must own complete argv templates behind opaque route-profile IDs. Planned profiles cannot satisfy executable gates.

## Compatibility risks

The following changes require explicit review:

- Comment-driven host-fold sources become invalid or residual unless updated to a parsed directive.
- Surface AST integer types may change.
- Moving success stamps from stdout to stderr changes pinned CLI bytes.
- A true atomic bundle authority changes overwrite and output-path semantics.
- Rewriting source-map `file` changes map bytes and any digest over those bytes.
- Adding nominal fields requires a new JSON schema version or an approved versioned migration.
- Replacing MD5 authority with SHA-256 changes fingerprints; keep old fields only as labeled compatibility data.
- Bounded process execution can convert prior skips or indefinite waits into explicit errors/timeouts.
- Changing public language version away from `0.0.0` is a separate release decision. Do not silently do it during P1.

## Permitted claims after each gate

After C-P0 passes:

> The legacy CardaLog Surface route uses exact arbitrary-precision integer semantics within a documented resource cap. Comments do not select compilation mode. Numeric and file failures are controlled and located.

Do not claim atomic artifacts or bounded external tooling yet.

After C-P1 passes:

> The named accepted CardaLog prerequisite profiles publish their declared artifacts transactionally under the reviewed bundle authority, bind actual source/map/output identity, use exact nominal route fields, and invoke external tools only through the bounded argv boundary.

Do not claim flagship runtime routes or any matrix cell.

After S-02 and L-C3 pass:

> The CardaLog native bounded-authorization specialization has property-level reference-versus-retained semantic agreement, strict evaluator classification, and independent mutation sensitivity over the reviewed matrix.

Do not claim this closes FC01, FC03, FC05, the legacy native candidate, or the general CardaLog language.

## Forbidden current claims

The current tree does not support any of these claims:

- arbitrary-precision legacy CardaLog semantics;
- comments are semantically inert;
- all CardaLog I/O failures are controlled;
- UPLC/map publication is atomic;
- custom output maps name the actual output;
- all external CardaLog processes are bounded argv executions;
- L-C3 is closed;
- bounded-auth qualifies the current legacy native cell;
- CardaLog flagships have public runtime routes;
- any CardaLog sample-parity cell is promotable;
- CardaLog is a coherent general compiler for its rich syntax.

Green tests from rejected L-C3, native-publication, or M-V3 through M-V8 candidates do not override their independent review failures.

## Final work-order verdict

**FAIL for dispatch as one CardaLog P0/P1/L-C3 work order.**

**PASS as a corrected work-order architecture only if:**

1. the five compatibility/resource decisions are frozen;
2. S-Z is completed before arithmetic P0;
3. C-P0a, C-P0b, C-P0c, C-P1a, and C-P1b are separately dispatched and reviewed;
4. S-02 passes before L-C3;
5. L-C3 retains its one-file test ACL and strict typed classifier;
6. each route satisfies only its exact public gate;
7. the matrix remains 0/16 throughout this prerequisite goal;
8. any exhausted slice becomes `DEFERRED` without weakening its acceptance rule.

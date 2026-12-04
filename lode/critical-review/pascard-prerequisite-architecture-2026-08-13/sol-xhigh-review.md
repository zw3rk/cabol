## Verdict

The confirmed PasCard defects are still live. The current untracked `WO-P0A-TYPED-ASSIGNMENT-FLOW.md` is not safe to dispatch.

It assumes that `Parse` plus `compile_program` retains declarations, assignment origin, declared types, mutability, and source locations. It does not. It also requires removal of parser-injected defaults, which can change valid default-v1 UPLC bytes. Finally, it combines parsing, typing, flow, lowering, compatibility, and fixtures in one slice.

I made no source or work-order edits.

## Confirmed live defects

The current audit branch is `d55677b31`. The PasCard prerequisite worktree is still at `4144ea437`, with the proposed work order untracked. PasCard source and tests have not changed since the audited baseline.

### P0

- `src/pascard/parser.mly:648-664` lowers `var x : integer` and Boolean declarations to `Ast.Int 0` and `Ast.Bool false`. The compiler therefore treats declarations as assignments.
- `src/pascard/parser.mly:928-935` lowers Pascal assignment to the same `Bind` representation used for lexical binding and constants.
- `src/pascard/parse_rd.ml:1472-1505,1593-1624` repeats the same loss of declaration, type, mutability, and assignment-origin information.
- `src/pascard/ast.mli:57-91` has only `Let`; it has no variable declaration or assignment node.
- `src/pascard/ast.mli:129-150` stores program parameters as names only.
- `src/pascard/assign.ml:48-61,172-182` checks free-variable assignment and branch intersections, but injected defaults make uninitialized locals appear initialized.
- `src/pascard/surface_resolve.ml:371-400` has useful type and immutability checks, but the typed surface AST is parallel to the shipped v1 source route. The existing parser cannot simply be “wired” to it after erasure.
- `src/pascard/lower.ml:496-498` rejects a sequence whose first statement is `If` or `Let`. Thus a valid “assigned in both branches, then used” program cannot yet lower.
- `src/pascard/lower.ml:34-41,659` uses a global resettable `name_counter`. Parallel compilation can race.
- `Makefile:148-153` sends every fixture through bare public `check`.
- The confirmed failures are `c01_live_case.pascard`, `c01_live_sc.pascard`, and `c06_live_sc.pascard`. They require the documented `Sc_fixture` injection.
- Current audited outcomes remain 458 PasCard tests passing, 38 example compilations passing, and `check-pascard` at 13 passing / 3 failing.

### P1

- `src/pascard/pascard_main.ml:141-162` writes UPLC before validating or writing the map. A map failure leaves a newly published UPLC file.
- `src/pascard/pascard_main.ml:60-64` writes files directly and non-atomically.
- `src/pascard/smoke.ml:61-72` constructs v1 backend input with `source_files=[]` and no source locations.
- `src/pascard/smoke.ml:824-843` discards the real filename and output name on the v1 route.
- `src/backend/compile.ml:171-200` consequently falls back to `unknown` and cannot create nonempty real mappings.
- `src/uplc/source_map_v3.ml` derives `sources` from actual mappings, not merely from `source_files`. Supplying a filename without a real location mapping is insufficient.
- `src/pascard/smoke.ml:3295-3374,3431-3460` runs PluC with unbounded shell strings and `Sys.command`.
- `src/pascard/flagship_process.ml` uses argv and bounds direct-child execution, but it does not establish or verify process-group cleanup for descendants.
- `src/pascard/smoke.ml:3386-3427,3465-3491` labels both cost and blueprint output as `0.1.0-rc1`, including v2 compilations.
- Blueprint Flat failure currently yields an empty `compiledCode` with `pascardStub=true` and can still be reported as CLI success.
- `src/backend/Backend_artifacts.t` contains no selected language version. Version cannot be recovered reliably from backend artifacts.
- Only `compile` accepts `--language-version`; `check` is fixed to default v1.
- `src/pascard/canonical_v2.ml:762-786` already carries correct v2 source metadata. This route must not be regressed.
- The prior native-evidence candidate was correctly rejected for inverted provenance, unsafe rollback, incomplete map/compact binding, and unverified process cleanup. It must not be revived as a shortcut.

## P0 architecture

### 1. Add a lossless v1 admission representation

Add a private, located representation, preferably in:

- `src/pascard/v1_source.{ml,mli}`
- `src/pascard/v1_check.{ml,mli}`

It must retain:

- declaration versus assignment;
- declared integer/Boolean/context type;
- mutable `var` versus immutable parameter, constant, case binding, or lexical binding;
- source spans;
- the existing erased `Ast.program`.

The authoritative parse path must produce both:

```text
{
  legacy_ast;
  checked_v1_source;
}
```

`Parse.of_string` and `Parse.of_file` can continue returning the legacy AST for compatibility. Add checked source-entry functions for `compile_source`, `compile_file`, CLI `compile`, and CLI `check`.

Do not implement a second source-text scanner. Both the Menhir parser and recursive-descent fallback must preserve equivalent semantic information. If the fallback cannot represent an assignment-bearing Wirth program, it must fail closed instead of silently bypassing checks.

Direct `compile_program : Ast.program -> ...` remains a compatibility and unit-test seam. It is not an accepted public source route because its input no longer contains enough facts to prove PasCard assignment safety.

### 2. Define exact binding rules

For v1 Wirth source:

- Program parameters, including `ctx` and validator inputs, are assigned and immutable.
- Constants, function arguments, case bindings, and lexical `let` bindings are immutable.
- Only explicit `var` declarations are mutable.
- A bare Pascal assignment must target a declared mutable variable.
- Assignment to a parameter, `ctx`, constant, or undeclared name is rejected.
- Parameter shadowing is rejected.
- Integer and Boolean assignment types must match exactly.
- If the checker cannot prove the RHS type, it rejects the assignment.
- Arithmetic and ordered comparisons require integer operands.
- Conditions require Boolean values.
- Legacy line-oriented `let x := ...` remains a lexical binding. It must not acquire Pascal mutable-assignment semantics.

P0 applies to v1. The canonical v2 parser has a separate exact surface and must remain unchanged.

### 3. Separate semantic initialization from legacy erasure

The checked representation treats `var` declarations as uninitialized.

For valid source, the legacy erased AST may continue to contain the existing zero/false `Let` nodes solely to preserve default-v1 generated bytes. Invalid uninitialized reads are rejected before lowering can observe those defaults.

This is the narrow compatibility boundary:

- Preserve exact v1 UPLC text, compact form, fingerprint, stdout, exit status, and final newline for previously valid programs.
- Map bytes may change under P1 because provenance is intentionally corrected.
- Invalid programs may gain new diagnostics and nonzero exits.
- Do not claim that PasCard variables are initialized to zero or false.

Removing the legacy defaults is not acceptable in P0 unless exact byte comparison proves no change.

### 4. Implement live-path definite assignment

The flow state should be:

```text
assigned identifiers × falls-through/live flag
```

Rules:

- Declaration does not add the variable to `assigned`.
- Assignment checks its RHS against the incoming set, then adds its target.
- Reading an unassigned variable is rejected.
- `x := x + 1` is rejected when `x` was not previously assigned.
- A branch merge intersects the assigned sets of branches that can continue.
- A rejecting/non-returning branch is excluded from that intersection.
- An `if` without `else` has an implicit continuing branch with the incoming set.
- A case without a catch-all has the same conservative implicit branch.
- A variable assigned in every live branch is available after the branch.
- A variable assigned in only one live branch is not.

Extend `src/pascard/lower.ml` using the existing `continue_after` machinery at `lower.ml:301-324` so that `Seq (If ..., continuation)` distributes the continuation into every live branch. Add equivalent coverage for case paths. Do not accept the positive flow test while lowering still fails it.

### 5. Eliminate compilation-global state

Replace `Lower.name_counter` with a construction-local supply threaded through lowering. Preserve current traversal and name-allocation order so valid v1 bytes remain identical.

A lock around the global counter is insufficient. Required tests must compile the same input:

- serially;
- repeatedly;
- concurrently;
- interleaved with a different source.

All results must be byte-identical.

### 6. Make fixture checking explicit

Add a PasCard test-side fixture manifest and runner under `test/pascard/`.

Every fixture must appear exactly once with one of these policies:

- `public-v1`: compile through checked public v1 source admission;
- `sc-fixture-spending`;
- `sc-fixture-minting`.

The three documented fixtures use the exact `Sc_fixture` injection path. They are not skipped, renamed, or silently treated as public sources.

The GLM frontend ACL may change only `test/pascard/**` for this slice. The controller separately changes `Makefile:148-153` so `check-pascard` runs the manifest-aware executable. The root Makefile is outside the frontend work order.

## Version contract

The following behavior is fixed:

- Default `compile` remains v1.
- Default `check` remains v1.
- Existing `parse` remains syntax-oriented v1.
- Existing `version` output remains compatible.
- `--language-version 2` remains opt-in.
- FC05 remains on its recorded default-v1 route.
- No default migration to v2 is part of P0 or P1.

An additive `check --language-version 1|2` is appropriate. Do not advertise a v2 `Parse` operation unless a real v2 parse-result contract is implemented.

Introduce one selected-version type used by the public compilation layer:

```text
V1_0_1_0_rc1
V2_2
```

Keep selector tokens (`"1"`, `"2"`) distinct from artifact labels (`"0.1.0-rc1"`, `"2"`).

## P1 architecture

### 1. Add an opaque public compilation envelope

Add a module such as `src/pascard/public_compile.{ml,mli}`. Its opaque successful value must retain:

- selected `LanguageVersion`;
- actual source path;
- source bytes or digest;
- exact requested output path;
- purpose;
- backend artifacts;
- checked source-map metadata.

Cost, blueprint, publication, and route-profile code consume this envelope. They must not consume a bare `Backend_artifacts.t` and guess the language version.

Keep old bare-outcome helper functions only as compatibility internals. Accepted CLI routes must use the envelope.

### 2. Correct v1 source-map provenance

For v1 file compilation:

- Pass the actual input filename into backend input.
- Pass the exact requested UPLC output name.
- Add at least one real program-level source location spanning the parsed file.
- Do not use `unknown`, synthetic `pascard:<program>`, or an empty source list for accepted file routes.

Before publication:

- Decode with `Source_map_v3.decode Require_nonempty`.
- Check that `file` equals the requested output.
- Check that `sources` contains the actual input source and no dummy source.
- Reject empty, duplicate, or mismatched provenance.
- Verify that mappings are nonempty.

`canonical_v2.ml` already carries the correct source and output names. Preserve that behavior.

### 3. Replace shell PluC calls with one bounded argv supervisor

Extend or replace `Flagship_process` with one shared runner used by cost and Flat generation.

Required properties:

- argv-only execution;
- no shell;
- no `command -v`;
- PATH lookup through `execvp` or explicit safe resolution;
- stdin from `/dev/null`;
- stdout and stderr capped independently, initially at 1 MiB;
- deadline starts before setup, fork, and temporary-file work;
- public maximum at most 600 seconds;
- typed exit, signal, timeout, overflow, setup, and cleanup results;
- all direct children reaped;
- a new session/process group established before `exec`;
- TERM, bounded grace, KILL, reap, then verification that the process group is gone;
- cleanup failure dominates any forged successful stdout.

Use a fork/setup handshake so the parent does not send a negative-PID signal unless session creation succeeded.

Do not claim containment of a malicious descendant that deliberately escapes the new session before it is observed. The supported claim is cleanup of the created process group and descendants that remain in it.

Required fake-PluC tests:

- missing executable;
- shell metacharacters in arguments;
- nonzero exit with forged cost/Flat output;
- signal exit;
- timeout;
- TERM-ignoring process;
- child and grandchild cleanup;
- stdout flood;
- stderr flood;
- setup failure;
- cleanup failure;
- stdin EOF;
- concurrent calls;
- temporary-file cleanup.

Parse numeric costs with bounded integer or `Z` conversion. No `int_of_string` exception may escape.

Raw Flat bytes remain raw Flat. Validate them before double-CBOR encoding and before blueprint generation.

### 4. Prepare all artifacts before publication

Create a pure preparation phase that computes and validates:

- UPLC text;
- compact UPLC/fingerprint;
- nonempty source map with exact provenance;
- validated raw Flat;
- blueprint JSON with the selected version;
- optional cost output.

If any requested artifact cannot be prepared, return failure before opening a destination.

Missing or failing PluC must never produce an empty successful blueprint or `pascardStub=true`.

### 5. Publish as one cooperating-writer transaction

Add a file-based bundle operation for accepted route profiles. Keep existing destinations:

- requested UPLC path;
- existing `<uplc>.map` path;
- a documented sibling blueprint path.

Publication must:

- acquire one bundle lock;
- reject path collisions, aliases, and symlink destinations;
- create private same-directory staging files with exclusive creation;
- write, flush, fsync, and close every stage;
- preserve existing destination sentinels;
- install all requested outputs;
- roll back every installed output on any ordinary or injected failure;
- write a generation manifest/commit marker last, with shared SHA-256 digests;
- clean all stages and backups.

The PasCard prerequisite worktree must first be updated to include controller commit `d55677b31`; P1 must use the shared SHA-256 API rather than add a private hash implementation.

Required publication tests:

- pre-existing sentinels in all destinations;
- failure at every open/write/fsync/close/install/rollback point;
- unwritable directory;
- output/map/blueprint alias;
- symlink target;
- simultaneous same-target producers;
- no mixed-generation result;
- successful manifest hashes agree with all files;
- no stage or backup remains after success or failure.

The honest claim is all-or-none behavior for cooperating writers and handled failures. Do not claim multi-file POSIX atomicity to arbitrary readers or power-loss atomicity unless a generation-directory plus atomic pointer design is added.

Existing legacy `compile -o` must at minimum use the same staged pair logic for UPLC and map. An accepted profile must not use the existing stdout-only blueprint path because stdout cannot participate in rollback.

## Nominal public route profiles

Do not infer a route from source names or fixed argv positions. Each registry entry must contain nominal `LanguageId`, `LanguageVersion`, `RouteProfileId`, `Operation`, `Purpose`, and specialization values, plus its exact argv builder, output contract, exit policy, provenance policy, and capabilities.

Candidate profile families after both P0 and P1 pass:

| Route profile family | Version | Operation profiles | Purpose | Specialization |
|---|---|---|---|---|
| `PasCard.V1.WirthScalar` | `V1_0_1_0_rc1` | separate `Check` and `CompileBundle` IDs | Spending | Native Wirth scalar |
| `PasCard.V1.RecoveryVault` | `V1_0_1_0_rc1` | separate `Check` and `CompileBundle` IDs | Spending | FC05 recovery vault |
| `PasCard.V2.FC01` | `V2_2` | separate `Check` and `CompileBundle` IDs | Spending | canonical claim |
| `PasCard.V2.FC03` | `V2_2` | separate `Check` and `CompileBundle` IDs | Spending | canonical threshold |

FC05 currently compiles as one recovery-vault source/artifact. Do not invent separate claim/cancel artifacts unless the implementation and evidence actually produce them.

Explicit nonclaims:

- No public runtime `Eval` route.
- No native sample-parity closure.
- No S-02 retained-context closure.
- No v2 FC05 selection.
- No generic “all PasCard source” profile.
- No v2 parse capability.
- No cost or blueprint profile unless the bounded file-based route passes P1 review.
- No cell promotion or `public_command` population.

The matrix stays exactly `0 example / 16 test-only / 0 absent`.

## Ordered GLM work slices

Each slice needs a bounded work order, one initial GLM attempt, and at most two targeted repair attempts. The manager must review commits and run its stated gates before the next slice.

### P0-A — Lossless v1 admission

ACL:

- `src/pascard/parser.mly`
- `src/pascard/parse_rd.ml`
- `src/pascard/parse.{ml,mli}`
- new `src/pascard/v1_source.{ml,mli}`
- `src/pascard/dune`
- focused `test/pascard/**`

Red tests first for declaration kind, type, mutability, source span, Menhir/fallback agreement, and public legacy AST compatibility.

Stop if this becomes a source scanner or changes `Ast.program`.

### P0-B — Type, immutability, and flow checking

ACL:

- new `src/pascard/v1_check.{ml,mli}`
- `src/pascard/smoke.ml`
- `src/pascard/pascard.{ml,mli}`
- `src/pascard/lower.ml`
- focused `test/pascard/**`

Red/green cases:

- Boolean assigned integer;
- integer assigned Boolean;
- immutable `ctx` assignment;
- other validator-input assignment;
- constant assignment;
- undeclared target;
- read before assignment;
- self-read before assignment;
- one-branch assignment failure;
- both-live-branches success;
- rejecting-other-branch success;
- nested case/if merge;
- compile and check cannot bypass admission;
- legacy lexical `let` remains valid.

### P0-C — Local lowering state and byte compatibility

ACL:

- `src/pascard/lower.ml`
- focused `test/pascard/**`

Replace the global counter. Add serial/parallel determinism tests and exact valid-v1 UPLC/compact/fingerprint goldens.

### P0-D — Fixture-aware checker

ACL:

- `test/pascard/dune`
- new fixture manifest/runner under `test/pascard/**`

Then a separate controller-owned change updates only `Makefile:148-153`.

### P1-A — Compile envelope, version, and provenance

ACL:

- new `src/pascard/public_compile.{ml,mli}`
- `src/pascard/smoke.ml`
- `src/pascard/canonical_v2.ml` only if needed for the envelope
- `src/pascard/pascard_main.ml`
- `src/pascard/dune`
- focused `test/pascard/**`

Red tests for real v1 paths, exact map `file`, nonempty real `sources`, v1/v2 labels, FC05 staying v1, and unchanged valid UPLC bytes.

### P1-B — Bounded PluC execution

ACL:

- `src/pascard/flagship_process.{ml,mli}`
- a new narrowly scoped PluC adapter if needed
- `test/pascard/fake_pluc.sh`
- focused `test/pascard/**`
- `src/pascard/dune` and `test/pascard/dune`

No publication changes in this slice.

### P1-C — Bundle preparation and publication

ACL:

- new PasCard publication module;
- `src/pascard/public_compile.{ml,mli}`;
- `src/pascard/pascard_main.ml`;
- `src/pascard/smoke.ml`;
- dune files;
- focused tests.

No Makefile, matrix, registry, backend, or shared-hash edits.

### P1-D — Controller integration and route conformance

Controller-owned only:

- update worktree base to the accepted controller SHA;
- update `Makefile`;
- add nominal route-profile conformance tests/registry entries;
- run full audit generation;
- leave parity cells test-only.

## Full acceptance gates

Run from a clean reviewed worktree:

- focused PasCard dune tests after every slice;
- `make test-pascard`;
- `make examples-pascard`;
- `make check-pascard`;
- `make test-backend`;
- `make test-validity-arity-pluc`;
- `make test-family-portfolio`;
- `make test-family-native-identity`;
- parity registry audit, self-test, and generated-artifact checks;
- completeness gate, expected red with matrix still 0/16;
- exact default-v1 UPLC, compact, fingerprint, stdout, exit, and newline comparisons;
- serial and concurrent compile comparisons;
- `git diff --check`;
- ACL audit;
- commit-trailer audit;
- bounded real-PluC smoke only where PluC is available.

## Hard stop conditions

Stop and reject the slice if:

- valid default-v1 bytes change without explicit approval;
- the implementation scans source text outside the parser;
- Menhir and fallback disagree or one bypasses checks;
- raw `Ast.program` is presented as proof of source assignment safety;
- the both-branch positive case passes checking but fails lowering;
- global mutable compilation state remains;
- fixture-aware checking skips any fixture;
- maps are empty or contain dummy/wrong paths;
- v2 artifacts claim `0.1.0-rc1`;
- PluC uses a shell or lacks verified process-group cleanup;
- blueprint failure reports success or publishes a stub;
- any handled failure leaves a partial or mixed bundle;
- FC05 or the default version is silently switched;
- a route profile infers semantics from argv positions;
- any PasCard parity cell is promoted.

**WORK-ORDER VERDICT: FAIL — do not dispatch the current `WO-P0A-TYPED-ASSIGNMENT-FLOW.md`. The ordered replacement architecture above is PASS-to-dispatch only after it is split into the narrow P0-A through P1-D work orders; it grants no product, route-profile, receipt, or parity-cell PASS.**

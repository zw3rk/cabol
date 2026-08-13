## Verdict

AdaBasic P0 is ready for one bounded GLM work order. P1 is architecturally clear, but it is not dispatchable yet.

P1 requires a trusted host-side SHA-256 API. This checkout has no `digestif`, `cryptokit`, `mirage-crypto`, `nocrypto`, or `sha` package. The only host implementation is hand-written in Midnight. Copying or promoting it would violate the repository’s crypto rule. The controller must first provide a vetted shared SHA-256 module.

No files were changed. I did not rerun the suite because this was a read-only architecture audit.

## Confirmed defects

The review findings still match the code:

- Repeated DIM assignment passes the checker in [basic_check.ml](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_check.ml:563), while the evaluator rejects it with `ABAS-EVAL-SECOND-ASSIGNMENT` in [basic_eval.ml](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_eval.ml:604).
- SELECT checking has no duplicate or enum-exhaustiveness analysis in [basic_check.ml](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_check.ml:688). The missing default path is always treated as a fallthrough, so a trailing `ACCEPT` becomes an unintended default.
- The installer stages and backs up files, but publishes them with sequential renames and has no whole-bundle lock or manifest in [adabasic_contract_install.ml](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/adabasic_contract_install.ml:72).
- Canonical output assembly is duplicated and relies on untyped list order in [adabasic_contract_cli.ml](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/adabasic_contract_cli.ml:573).
- Legacy compile writes the UPLC before it discovers that no source map exists in [adabasic_main.ml](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/adabasic_main.ml:417).
- Policy identity and source identity use OCaml `Digest`, which is MD5, for example in [basic_fc01_residual.ml](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_fc01_residual.ml:359) and [adabasic_contract_cli.ml](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/adabasic_contract_cli.ml:769).

The active goal resolves the earlier open design question: repeated assignment must now be rejected until SSA semantics exist.

## Frozen execution order

1. A-P0: checker/evaluator agreement and enum SELECT soundness.
2. Controller prerequisite C-SHA: trusted shared SHA-256.
3. A-P1a: release identities and pure manifest model.
4. A-P1b: locked publication, manifest-last commit, race tests, and legacy rollback.

Use one AdaBasic Luna middle-manager in the isolated AdaBasic worktree. It must load `glm-lane`, dispatch GLM, wait, run review preparation, inspect the complete diff and commits, and independently run the gates. Do not run these work orders concurrently.

---

## Work order A-P0 — checker soundness

### ACL

Only:

- `src/adabasic/basic_check.ml`
- `src/adabasic/basic_check.mli`
- `test/adabasic/test_p0_checker_soundness.ml` — new
- additive changes to `test/adabasic/dune`

No changes to parser, Core, evaluator, CLI, examples, residual compilers, or substrate.

### Required behavior

Add these stable checker codes:

- `ABAS-E2241`: repeated or possibly repeated DIM assignment
- `ABAS-E2242`: duplicate SELECT CASE
- `ABAS-E2243`: non-exhaustive enum SELECT

Expose the codes through `basic_check.mli`.

Assignment checking must distinguish:

- definitely assigned: used for the existing read-before-assignment rule;
- possibly assigned: used to prevent any execution path from assigning the same runtime slot twice.

The merge laws are:

- Sequence propagates both sets.
- At a branch merge, definitely-assigned is the intersection of continuing paths.
- Possibly-assigned is the union of continuing paths.
- A terminated path does not contribute to the state after the branch.
- Mutually exclusive arms may each assign the same previously unassigned outer DIM once.
- Any later assignment after those arms is rejected because that DIM is possibly assigned.
- A write to an outer DIM from a `FOR EACH` body is rejected when another iteration could write the same slot.
- A loop-local DIM remains valid if existing lexical/evaluator semantics allocate a fresh slot per iteration.
- Do not weaken the specialized live `Reduce_transaction_outputs` accumulator path.

Keep the evaluator’s runtime second-assignment guard. It protects malformed or manually constructed Core.

Enum SELECT rules:

- Resolve patterns first. Compare duplicate cases by resolved nominal enum constructor identity, not source spelling.
- Duplicate detection is case-insensitive through normal resolution.
- Report `ABAS-E2242` at the second constructor pattern.
- An enum SELECT without `CASE ELSE` must contain every constructor exactly once.
- Report `ABAS-E2243` at the SELECT site and list missing constructors in declaration order.
- A complete enum SELECT has no implicit fallthrough.
- `CASE ELSE` is the deliberate default. It permits omitted constructors, but it does not permit duplicate explicit cases.
- Non-enum SELECT keeps its current fallthrough behavior.
- Terminal-flow and unreachable-statement diagnostics remain separate.
- A trailing `ACCEPT` must never satisfy missing enum cases.

### Red tests required before implementation

1. Two sequential assignments currently check successfully and then fail in the evaluator.
2. Assignment in one continuing IF branch followed by assignment after the IF currently permits a runtime second assignment.
3. An outer DIM assignment in a multi-element `FOR EACH` currently permits a runtime second assignment.
4. Exact-spelling duplicate enum CASE currently checks.
5. Case-folded duplicate enum CASE currently checks.
6. Missing enum constructor without `CASE ELSE`, followed by trailing `ACCEPT`, currently checks.

Capture the red results in the worker log. Do not modify existing expectations to hide them.

### Green acceptance tests

- Sequential repeat fails with `ABAS-E2241` at the second assignment target.
- The one-branch and loop cases fail statically with the same code.
- Mutually exclusive branches that each assign once, then read the value, check and evaluate successfully on both paths.
- A loop-local fresh DIM remains valid when supported by existing lexical semantics.
- Duplicate enum cases fail with `ABAS-E2242` at the second pattern.
- Missing enum constructors fail with `ABAS-E2243`, including when a trailing `ACCEPT` exists.
- A complete enum SELECT without ELSE checks and has correct terminal-flow status.
- A partial enum SELECT with `CASE ELSE` checks and evaluates the omitted constructors through the default arm.
- Duplicate explicit cases still fail when ELSE exists.
- Non-enum SELECT behavior is unchanged.
- Valid formatted source reparses and produces the same checker outcome. Do not make the formatter a semantic checker.
- Public `adabasic explain` reports the stable checker diagnostic without stdout contamination.
- Preserve the direct-route boundary: generic `adabasic check` routing and exact-template `contract check` behavior do not change merely to expose these tests.

### Manager gates

```text
timeout 1200 nix develop -c dune build test/adabasic/test_p0_checker_soundness.exe
timeout 1200 nix develop -c dune exec test/adabasic/test_p0_checker_soundness.exe
timeout 1200 make test-adabasic
timeout 1200 make examples-adabasic
timeout 1200 make test-family-portfolio
timeout 1200 make test-family-native-identity
```

A-P0 passes only if no evaluator second-assignment error is reachable from every new positive surface test accepted by `Basic_check`.

---

## Controller prerequisite C-SHA — must precede P1

Provide a controller-owned shared API, preferably:

```ocaml
Cabol_common.Sha256.hex_string : string -> string
Cabol_common.Sha256.hex_bytes : bytes -> string
```

The result must be lowercase 64-character hexadecimal SHA-256.

Use a vetted library such as `digestif`. Expected controller files include:

- `flake.nix`
- `dune-project`
- `cabol.opam`
- `src/common/dune`
- `src/common/sha256.ml`
- `src/common/sha256.mli`
- common-library tests with published vectors

Minimum independent vectors:

- empty string
- `"abc"`
- a multi-block message

Do not:

- copy `src/midnight/backend.ml`;
- write another SHA-256 implementation;
- invoke `sha256sum`, `shasum`, or OpenSSL as a product subprocess;
- let Ada GLM edit controller substrate.

A dependency change requires the repository’s Nix reload/handoff protocol. If this API is absent, the Luna manager must report A-P1 as `DEFERRED` before dispatching GLM. That does not consume an implementation attempt.

---

## Work order A-P1a — SHA identities and manifest model

### Preconditions

- A-P0 accepted.
- C-SHA accepted and available through `cabol.common`.

### ACL

Only the Ada worktree:

- `src/adabasic/basic_fc01_residual.ml`
- `src/adabasic/basic_fc01_residual.mli`, if its public contract changes
- `src/adabasic/basic_fc03_residual.ml`
- `src/adabasic/basic_fc03_residual.mli`, if needed
- `src/adabasic/basic_fc05_residual.ml`
- `src/adabasic/basic_fc05_residual.mli`, if needed
- `src/adabasic/adabasic_artifact_manifest.ml` — new
- `src/adabasic/adabasic_artifact_manifest.mli` — new
- `src/adabasic/adabasic.ml`
- `src/adabasic/adabasic.mli`
- `src/adabasic/dune`
- `src/adabasic/adabasic_contract_cli.ml`
- focused new P1a test and exact affected Ada test files
- additive `test/adabasic/dune`

Do not modify the installer in A-P1a.

### Identity contract

Replace release-significant identity material with SHA-256:

- `policy_identity` becomes lowercase 64-hex SHA-256.
- `source_content_digest` becomes lowercase 64-hex SHA-256.
- Add `identity_algorithm=sha256`.
- Add `artifact_sha256` for exact emitted pretty UPLC bytes.
- The backend `build_fingerprint` may remain temporarily for compatibility, but it must be explicitly treated as a legacy, non-trust field. Manifest verification and release acceptance must never depend on it.

Policy identity must use a domain-separated, versioned, length-prefixed transcript. Do not hash delimiter-concatenated strings.

Freeze these properties:

- domain: `cabol.adabasic.policy-identity/v1`;
- fixed field order;
- unsigned 64-bit big-endian byte lengths;
- bind `language_id`, `language_version`, validator, purpose, exact source SHA-256, semantic policy parameters, and relevant normalized semantic selections;
- include raw configured bytes or their explicitly tagged SHA-256 values;
- exclude checkout-dependent absolute filenames;
- source spans use line/column coordinates without filename;
- copying identical source to another path preserves policy identity;
- a one-byte source or policy change changes identity.

### Manifest contract

Add a pure typed manifest module. It must not publish files yet.

Freeze:

- schema: `cabol.adabasic.artifact-bundle/v1`
- digest algorithm: `sha256`
- deterministic JSON with fixed field and artifact-role order
- no timestamps, PIDs, random values, temporary names, or absolute checkout paths
- artifact roles:
  - `pretty-uplc`
  - `compact-uplc`
  - `source-map`
  - optional `flat`
  - optional `double-cbor`
- each present artifact records role, basename, byte length, and SHA-256
- optional Flat and double-CBOR are either both present or both absent
- duplicate roles, duplicate paths, missing required roles, incomplete optional pairs, and unsafe paths are rejected
- the manifest is derived from the exact pending bytes that will later be installed, not by recompiling or rereading unrelated files
- provide strict parse-and-verify support; reject duplicate JSON keys and unknown schema/digest versions

Add `yojson` to the Ada library dependency if the verifier uses it.

### Green gates

- Published SHA vectors are asserted independently.
- Policy identities are 64-hex, deterministic, path-independent, and sensitive to source and policy byte changes.
- Existing CLI summary tests no longer calculate expected release identity with `Digest`.
- Manifest serialization is byte-for-byte deterministic.
- Reordering input records does not change canonical manifest output.
- All required and optional-role validation tests pass.
- No emitted UPLC, compact UPLC, map, Flat, or double-CBOR bytes change.
- No parser, evaluator, cost, default-route, version, or selector behavior changes.

Run the same full Ada and example gates as A-P0.

---

## Work order A-P1b — locked whole-bundle publication and legacy rollback

### Preconditions

A-P1a accepted.

### ACL

Only:

- `src/adabasic/adabasic_contract_install.ml`
- `src/adabasic/adabasic_contract_install.mli`
- `src/adabasic/adabasic_contract_cli.ml`
- `src/adabasic/adabasic_main.ml`
- exact affected installer/FC01/FC03/FC05/CLI tests
- one focused `test/adabasic/test_p1b_bundle_publication.ml`
- additive `test/adabasic/dune`

No residual compiler, checker, parser, evaluator, backend, or example changes.

### Installer API constraints

Preserve the existing generic `Install.install` compatibility seam. Add a typed `install_bundle`; do not encode manifest-last behavior through list order.

The typed bundle must know:

- the primary output path;
- all required and optional role destinations;
- exact pending bytes;
- manifest destination and bytes;
- the complete known destination universe, including optional artifacts that the new generation omits.

Canonical names are frozen from the current output stem:

- `OUT.uplc`
- `OUT.compact.uplc`
- `OUT.uplc.map`
- optional `OUT.flat`
- optional `OUT.double-cbor.hex`
- `OUT.uplc.manifest.json`
- persistent lock `OUT.uplc.bundle.lock`

The existing stem calculation must remain consistent with current CLI names.

### Lock and transaction rules

- Use a cross-process file lock, not a Domain mutex.
- Normalize the primary destination before deriving the lock.
- Acquire the lock before preflight, staging, backup, stale-optional removal, or publication.
- Hold it through manifest publication, final verification, and rollback.
- Use a bounded monotonic wait, with a reviewed maximum of 30 seconds.
- Keep the lock file persistent after unlock. Deleting it creates an inode-split race.
- Reject source/output aliasing against every possible artifact, manifest, lock, and optional stale destination.
- Reject duplicate destinations and cross-directory bundles.
- Reject visible symlink or non-regular destinations rather than following them silently.

The publication protocol is:

1. Acquire lock.
2. Preflight the complete destination universe.
3. Stage every present artifact and the manifest.
4. SHA-256 the exact staged bytes and validate against the manifest.
5. Back up every existing bundle member, including manifest and optional artifacts.
6. Remove omitted optional artifacts transactionally.
7. Rename artifact files into place.
8. Rename the manifest into place last.
9. Reread and strictly verify the committed generation.
10. Remove backups and staging files.
11. Unlock.

The manifest is the commit marker. Never describe the multi-file rename sequence itself as atomic.

Failure before or during verification must restore the prior complete bundle, including its prior manifest and optional artifacts. With no prior bundle, failure leaves no generation files. If post-commit backup cleanup alone fails, preserve the verified committed generation and report the exact retained recovery file; do not destroy a good generation merely to hide cleanup residue.

### Race tests

Use separate processes because `lockf` is process-scoped.

Required tests:

- Two distinguishable bundle generations race for the same destination.
- A scoped per-call test barrier forces overlap while one process holds the lock.
- The final manifest and every present or absent artifact match exactly one producer.
- No hybrid generation is accepted.
- Repeat with one producer emitting Flat/double-CBOR and the other omitting them. Stale optional files must not survive the omitted generation.
- Inject failure on a late artifact rename.
- Inject failure on the manifest rename.
- Inject verification failure after manifest publication.
- In each case, prove full old-generation restoration or clean absence.
- Preserve existing distinct-output parallel tests.
- Add one public canonical CLI same-target concurrency smoke to prove the shipped route uses `install_bundle`; do not rely on a probabilistic race to prove locking.

Test hooks must be scoped per call. Do not add global mutable fault injection.

### Legacy source-map rollback

The public legacy route keeps its current selectors, default routing, success bytes, and diagnostics.

When `--source-map` is requested:

- Determine whether `source_map_v3` exists before writing either destination.
- If absent, return the current failure and write nothing.
- If present, install UPLC and map as one transaction through the existing installer seam.
- Preserve current newline normalization on successful writes.
- New-output failure leaves both files absent.
- Preexisting UPLC and map sentinels remain byte-identical on missing-map failure.
- Inject a late map-stage or map-rename failure and prove rollback of both files.
- Test the implicit default output path using a copied source in a temporary directory, so examples are never modified.

Legacy compile does not gain the canonical bundle manifest in this slice.

### Compatibility boundary

P1 may change the documented release identity and add canonical manifest/lock files. It must not change:

- language version `0.0.0`;
- default compiler selection;
- `contract compile` versus `compile-contract` alias behavior;
- canonical validator selection;
- emitted UPLC family bytes;
- check/eval/cost semantics;
- legacy successful UPLC/map contents;
- diagnostic stream separation.

Tests with exact cleanup lists must account for the persistent `.bundle.lock`. The lock is not a generation artifact and is not listed in the manifest.

---

## Attempt and stop rules

For each work order:

- One initial GLM attempt.
- At most two materially different repair attempts.
- Luna must review each attempt before deciding on a repair.
- A repair prompt must cite exact failing tests and diff evidence. “Try again” does not count as materially different.
- Every accepted slice requires an Ada worktree commit with no attribution trailer.
- Luna reports commit IDs, tip, changed files, exact commands and outcomes, red evidence, residual risks, and an explicit `PASS`, `FAIL`, or `DEFERRED`.
- The controller merges only accepted commits.
- Any out-of-ACL edit, hand-written SHA-256, shell hash dependency, hidden default-route change, unbounded race test, test weakening, or manifest publication before artifacts is an immediate rejection.
- Exhausted attempts defer that slice. Preserve earlier accepted slices. Do not weaken the gate.
- A failed Ada slice blocks only the affected Ada readiness cells; it does not invalidate unrelated accepted language-family work.

The correct first action is therefore A-P0. P1 must stop at the SHA prerequisite until the controller installs and verifies the trusted shared provider.

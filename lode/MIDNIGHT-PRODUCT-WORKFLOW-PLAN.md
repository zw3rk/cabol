# Midnight compile deploy and contract command implementation plan

Date: 2026-10-02. Status: proposed implementation plan; independent
architecture review ACCEPT.

Deliver a supported CABOL workflow that compiles a complete contract bundle,
checks it, deploys it, and calls it through its CABOL entrypoint names. The
walkthrough should explain the contract and its privacy boundaries, then use
these commands. It should no longer require copied artifacts, a hand-written
board client, or dependencies from a local spike directory.

Reuse the existing serializer, executor, ABI, and Midnight SDK to keep the
implementation focused. Separate compilation from runtime proof verification.
Use eight bounded work lanes, with three workers and the controller active
at once under the current four-agent limit. Serialize heavyweight gates.

## Verified starting point

Research baseline: commit `f12e22629eed24ee00f398f2f23050fd8c9bfb3e`, plus
the observed in-flight pure-circuit changes. Line numbers below describe the
inspected tree; implementations must recheck them at their task base.

- Direct is already the default backend. Devnet and preprod full cycles
  are recorded in [STATE.md](STATE.md), including the second scalar family.
  The September 30 programme is historical, not a list of unimplemented work.
- `backend.ml` currently makes direct compile success depend on serializer
  promotion, key lifecycle success, verified proof-runner replay, no runner
  failures, and complete digest binding. See
  [backend.ml](../src/midnight/backend.ml), around line 16718.
- An ordinary compilation has no replay inputs. The compiler correctly
  refuses to invent them. The configured Rust audit adapter is also pinned
  to one historical `commit` circuit and IR minor 1; configuring its path
  cannot make it a generic replay runner. See
  [proof_adapter](../src/midnight_audit/proof_adapter/src/lib.rs).
- JSON-to-binary serialization and external key generation already exist.
  Reuse [zkir_binary_emit](../src/midnight/zkir_binary_emit.ml) and the
  lifecycle code in `backend.ml`; do not implement another serializer.
- Package emission already creates the executor and the SDK artifact layout.
  Its metadata and repeat-build handling need stronger validation. Package
  emission currently follows the main manifest, and a missing new source
  artifact can leave an old destination file behind. See
  [midnight_js_package](../src/midnight/midnight_js_package.ml).
- ABI schema 3 supplies source names, generated names, argument order,
  storage descriptions, witness signatures, and byte-boundary policies.
  This is enough to build generic command dispatch. See
  [direct_zkir_boundary](../src/midnight/direct_zkir_boundary.ml) and
  [input_adapter](../src/midnight/input_adapter.ml).
- The installed SDK documents indefinite finalization waits and loss of
  unsaved private state or maintenance keys on interruption. Deployment
  needs a recovery journal before submission, not just a timeout around
  `deployContract`. See the installed
  `midnight-js-contracts@4.0.4/dist/index.mjs`, around lines 208 and 648.
- Backend, emitter, packager, package goldens, and the monolithic Midnight
  test file have concurrent uncommitted changes for pure-circuit refusal.
  Preserve and settle those changes before branching implementation lanes.
  Pure circuits must not be made provable to satisfy this programme.

The official [deployment guide](https://docs.midnight.network/guides/deploy-and-operate)
supports the existing SDK provider route. The
[proof-server guide](https://docs.midnight.network/guides/run-proof-server)
confirms that private application data reaches the prover and that versioned
images must follow the compatibility matrix. Profile pins must be tested as
a set. Mainnet endpoints now require a Blockfrost project token; see the
[network endpoints](https://docs.midnight.network/relnotes/network).

## Required user workflow

These are proposed commands, not commands implemented by this document.
The example assumes an active preprod profile with a funded wallet, a local
prover, and a configured local witness provider.

```bash
cabol check examples/midnight/privacy_bulletin_board.cabol
cabol compile examples/midnight/privacy_bulletin_board.cabol -o build/board
cabol check build/board

ADDRESS=$(cabol deploy build/board)
cabol contract "$ADDRESS" --read
cabol contract "$ADDRESS" POST-MESSAGE "HELLO FROM CABOL"
cabol contract "$ADDRESS" --read
cabol contract "$ADDRESS" CLEAR-MESSAGE
cabol contract "$ADDRESS" --read
```

| Command | Required meaning |
| --- | --- |
| `cabol check SOURCE.cabol` | Offline parse, semantic checks, target validation, and supported-subset checks. No key generation, wallet access, or proof claim. |
| `cabol check BUNDLE` | Offline validation of bundle schemas, ABI/executor consistency, required artifacts, versions, and digests. No wallet unlock or submission. |
| `cabol check BUNDLE --prove SCENARIOS.json` | Explicit runtime replay/proof verification with supplied state, arguments, and witness references. Never submit a transaction. |
| `cabol deploy BUNDLE` | Validate the bundle, prepare and submit a deployment, wait within a deadline, record it, and print the confirmed contract address. |
| `cabol contract ADDRESS ENTRYPOINT [ARGS...]` | Resolve the active network and local bundle, bind the ABI entrypoint, then perform a supported chain write. |
| `cabol contract ADDRESS --read` | Query the indexer and decode public ledger state. Do not initialize a wallet, witness provider, or prover. |
| `cabol contract ADDRESS --describe` | Show source entrypoint names, arguments, classifications, and witness requirements from the resolved ABI. |
| `cabol transaction OPERATION-ID status` | Inspect a recorded operation and report its current outcome. |
| `cabol transaction OPERATION-ID resume` | Reconcile the same recorded operation. Never create a replacement deployment or repeat a non-idempotent call implicitly. |

An address is not an ABI. Deploy records the mapping from network and address
to the checked bundle. `--package PATH` supplies a bundle for an address that
is not registered locally. Validate its identity against deployed verifier
keys where supported, and fail when identity cannot be established for a
write. Do not claim that CABOL can recover source or a full ABI from a hash.

The active profile selects the network. A contract hash alone must never
select mainnet or silently reuse a different network's registry entry.
Explicit `--network` or `--profile` options override the active profile.

## Freeze the shared contracts before dispatch

- [ ] Settle or preserve the current pure-circuit changes and choose one
  clean integration commit as the base for every worktree.
- [ ] Record the supported circuit classes: pure/local, witness/local,
  provable ledger circuit, and unsupported. Define which classes may be
  exported, called locally, or submitted, and which require proving assets.
- [ ] Freeze the readiness definitions below. This changes the old compile
  policy; it must be reviewed as a product/API decision before implementing
  the policy change. Existing proof-success criteria remain intact.
- [ ] Freeze bridge, manifest, profile, registry, witness, and journal v1
  schemas with positive and invalid examples. Place shared schema fixtures
  under `test/midnight_product/fixtures/`; controller owns these files.
- [ ] Freeze the CLI grammar, output contract, error codes, argument
  conversions, and compatibility aliases before workers change consumers.
- [ ] Freeze the v1 type matrix for public inputs, witness arguments/results,
  circuit results, and public reads. The current executor supports `uint`,
  `bytes`, `boolean`, and `field`; ABI metadata alone does not authorize
  vector, map, or other composite execution. Reject unsupported combinations.
- [ ] Select the pinned devnet/preprod toolchain as a coherent profile.
  Verify mainnet independently instead of assuming the preprod pins apply.
- [ ] Agree on one runtime-owned module resolver anchored to the installed
  SDK closure. Generated executors must use the same runtime module
  instance as the SDK, without manual `node_modules` links into the spike.
- [ ] Write bounded work orders with exact file ACLs, task bases, required
  tests, interfaces, and acceptance criteria. Use one task-qualified branch
  and worktree per writer. Preserve previous partial work.

### Readiness facts

| Fact | Meaning |
| --- | --- |
| `compileSucceeded` | Source checks, lowering, executor emission, and required artifact generation completed successfully. |
| `artifactReady` | All assets required by the declared circuit classes exist, match the selected tool profile, and are digest-bound to this package. |
| `proofVerified` | An identified runtime scenario actually produced and verified a proof against the bound artifacts. Include circuit, inputs/evidence digests, and outcome. |
| `deploymentReady` | The checked package is compatible with the selected supported runtime/network profile. It says nothing about chain acceptance. |
| `chainOutcome` | A separate observation such as not submitted, pending, unknown, confirmed success, or confirmed failure. |

An ordinary compile can succeed with `proofVerified: not-requested`.
An explicitly requested replay must fail if proving or verification fails.
Do not fabricate inputs, reuse evidence from another package, clear the old
proof gate, or relabel key generation as proof verification. Per-scenario
proof evidence does not prove every possible execution of the contract.

### Public bundle and private runtime state

```text
BUNDLE/
  contract/index.js
  contract.midnight-abi.json
  contract.midnight-exec.json
  zkir/<provable-circuit>.bzkir
  keys/<provable-circuit>.prover
  keys/<provable-circuit>.verifier
  compiler/contract-info.json
  manifest.json

USER_STATE/
  profiles/                 # network and credential references
  bundles/<digest>/         # immutable checked public bundles
  deployments/              # network/address registry and public receipts
  evidence/                 # attestations bound to immutable package identity
  private/                  # encrypted application state and signing keys
  operations/               # journals with encrypted recovery material
```

`manifest.json` is the proposed authoritative product manifest; define its
relationship to existing manifests and compatible readers in the schema
freeze. It binds the immutable ABI, executor, execution IR, circuit classes,
asset digests, compiler identity, and build profile. Package identity is the
SHA-256 of the compiler's deterministic content-manifest bytes, without a
self-referential digest. Hash those same bytes in every consumer. Freeze the
exact included files and fields; exclude runtime readiness observations,
proof attestations, deployment receipts, and chain outcomes. Hashes establish
consistency; they do not independently establish soundness.

Later proof checks write separate evidence bound to that immutable identity,
circuit, profile, and scenario. Public attestations may bind public inputs
and proof/artifact digests. Private scenario material and its binding stay
encrypted, referenced by an opaque evidence ID. Do not publish raw private
inputs or unsalted private-input digests. `check --prove` stages witness state
without updating saved application state, deployment identity, or the bundle.

Lane B's OCaml package validator is the single authority for bundle validity.
It statically validates the execution IR/type matrix and reproduces the
executor bytes from a supported installed versioned generator/template before
any import. V1 supports generated CABOL packages, not arbitrary JavaScript.
Offline package checking must not execute bundle code. Node consumers use the
validated descriptor; they recheck bound bytes at load/use to prevent file
changes after validation, rather than define a second acceptance policy.

Profiles and receipts contain references to private values. Public bundles
must contain no seed, witness values, storage password, provider token,
maintenance key, or decrypted private state. Use the SDK's encrypted
provider and common libraries. Do not introduce custom cryptography.

### Runtime bridge and submission contract

The OCaml CLI starts the installed Node runner with an argv array. One JSON
request enters on stdin; one result leaves on stdout. Diagnostics and
progress go to stderr. Never form a shell command from user arguments.

Requests carry a version, operation, absolute bundle path, profile reference,
deadline, address/entrypoint when needed, typed arguments, and local witness
references. Integers and fields cross the bridge as decimal strings; bytes
as hex; booleans as booleans. A typed JSON file can collect supported scalar
arguments; that is distinct from a composite contract value. V1 rejects
composite forms outside the frozen executor matrix before provider startup.
Never pass full Uint64 values through OCaml `int` or JavaScript `number`.

The transaction state machine is:

```text
prepared -> proven/balanced/signed -> submission recorded -> pending
                                                    -> confirmed success
                                                    -> confirmed failure
                                                    -> unknown/reconcile
```

Persist encrypted recovery material before send, including deploy
maintenance authority and prospective private state. Persist transaction
identity before send when the pinned SDK exposes it, and submission
acknowledgement immediately after send. Commit private-state changes only
after the required complete success outcome. Handle partial success
explicitly. A deadline or lost acknowledgement is not a confirmed failure.

Durable reservations survive process exit for the wallet, contract, and
private-state identities used by an operation. Pending/unknown operations
block dependent writes until reconciliation; public reads remain available.
Capture the expected state revision at preparation and use an idempotent
operation commit record plus a revision check when applying state. Repeated
resume must not overwrite newer state. Partial success retains reservations
until wallet/public/private effects are classified and reconciled; it must
not be treated as complete success or simple rollback.

`deploy` prints exactly the confirmed address and newline by default.
`--json` returns a structured receipt. Writes return a structured transaction
result; reads return lossless JSON. New commands distinguish invalid input,
invalid/unsupported package, unavailable environment, contract rejection,
confirmed chain failure, and pending/unknown outcome with stable machine
codes and exits. Preserve existing command exit contracts.

## Parallel lanes and exclusive ownership

| Lane | Work | Exclusive writer scope | Dependencies |
| --- | --- | --- | --- |
| A | Tool profiles and provisioning | New `src/midnight/direct_toolchain.{ml,mli}`, `nix/midnight-tools.nix`, narrow provisioning scripts, matching standalone tests | Shared profile schema |
| B | Compiler lifecycle and bundle integrity | New `src/midnight/direct_lifecycle.{ml,mli}`, `direct_package_check.{ml,mli}`, `direct_executor_template.{ml,mli}`; `zkir_binary_emit.{ml,mli}`; standalone lifecycle/package tests | A contract; circuit classes; manifest schema |
| C | ABI names and values | `midnight_ir.{ml,mli}`, `input_adapter.{ml,mli}` as needed; new `runtime/midnight/{abi,values}.mjs`; corresponding standalone tests | Shared ABI/bridge contracts |
| D | Runtime providers and transaction foundation | New `runtime/midnight/{config,wallet,witnesses,private-state,transactions,journal,registry}.mjs`; corresponding tests | Profile/bridge/journal contracts; C interfaces |
| E | Deployment and recovery commands | New `runtime/midnight/{deploy,reconcile}.mjs`; deployment/recovery tests | D interfaces; B package contract |
| F | Proof checks and contract calls | New `runtime/midnight/{prove,call,read,describe}.mjs`; corresponding tests; no second package validator | B authoritative checked descriptor; C ABI; D transactions |
| G | Walkthrough and privacy graph | `WALKTHROUGH.html` in today's dossier, Midnight sections of `USAGE.md` and `docs/DEPLOYMENT.md`, narrow documentation checks | C naming; frozen commands; final behavior from B/E/F |
| H | Installed package and end-to-end validation | New runtime entrypoint/loader, runtime package/lock files, `nix/midnight-runtime.nix`, new `scripts/test/midnight_product_*` gates | Shared schemas; assembled A–F |
| Controller | CLI, rename, common glue, integration | `src/cli_args.{ml,mli}`, `src/cli_support.{ml,mli}`, `src/cabol.ml`; common Midnight interfaces/glue listed below; shared build files, tests/property consumers, schemas | Integrates lanes as contracts stabilize |

No writer other than the controller changes `backend.ml`,
`midnight_js_package.{ml,mli}`, the existing `test/test_midnight.ml`, shared
schemas, Dune lists, or the root build driver. Lanes deliver bounded glue
requests for those files. New tests use separate modules instead of
competing edits to the monolithic suite. Any other overlap requires an
explicit ownership transfer.

Controller-owned Midnight glue is exactly `backend.{ml,mli}`,
`midnight_js_package.{ml,mli}`, `direct_zkir_emit.{ml,mli}`,
`direct_zkir_boundary.{ml,mli}`, `exec_ir_emit.{ml,mli}`,
`cli_summary.{ml,mli}`, `official_external_contract.{ml,mli}`, and
`replay_file.{ml,mli}`, plus `src/lsp/compile_helper.{ml,mli}` and affected
editor/compatibility consumers. Workers propose bounded patches for these
paths. Work orders must name exact new test/provisioning file paths; directory
ownership does not authorize changes to another lane's existing files.

### Lane A checklist

- [ ] Resolve CLI/profile configuration before environment fallbacks;
  explicit invalid configuration must not silently select another tool.
- [ ] Pin serializer format/revision, IR minor, ZKIR binary identity,
  runtime/SDK dependencies, and proof-server version as one profile.
- [ ] Provision installed tools through Nix. Ordinary users must not set
  historical audit environment variables or depend on `build/` tools.
- [ ] Validate tool identity and supported versions before execution.
- [ ] Return typed bounded process results with exit, timeout, output
  identities, and sanitized diagnostics. Keep live key-generation logs.
- [ ] Add tests for valid profile/tool, missing tool, bad pin, wrong version,
  contradictory minor, explicit override, and timeout cleanup.

Exit: the compiler and runner resolve the same supported profile from a
fresh installation, with no spike paths or fabricated verification flags.

### Lane B checklist

- [ ] Reuse the OCaml serializer and upstream ZKIR keygen. Remove the manual
  serializer script and artifact-copy requirement from the product path.
- [ ] Stage each build in a directory owned by that invocation. Publish a
  complete validated package atomically and preserve the last good package
  if a later build fails. Define locking for the output destination.
- [ ] Generate keys only for circuits classified as provable. Pure/local
  packages need no fictitious keys; mixed packages require the exact asset
  set for their provable circuits.
- [ ] Return per-circuit artifact results with digests and provenance.
  Packaging must consume these results, not infer trust from filenames.
- [ ] Integrate `compileSucceeded` and `artifactReady` through the controller.
  Retain distinct replay status and the existing strong proof checks.
- [ ] Write package metadata before the final manifest/success result.
  Validate executor exports, ABI, profile, classifications, and all assets
  together. Do not retain stale keys for removed or local-only circuits.
- [ ] Implement the one authoritative non-executing package validator, using
  a supported installed executor template/generator and immutable identity.
  Consumers must not accept arbitrary JS merely because hashes were updated.
- [ ] Reject missing, empty, altered, wrong-version, mismatched, escaping,
  or unexpected required files. Define allowed generated auxiliary files;
  do not reject arbitrary user documentation as an extra circuit.
- [ ] Add paired tests for both supported IR serializer versions, keygen
  failure, successful exit with missing outputs, interrupted publication,
  repeat compile, concurrent destination lock, removed circuit, pure-only
  package, mixed package, and relocation.
- [ ] Test altered JS with recomputed manifest hashes and a side-effect
  sentinel. Checking must reject it without running it. Test that later proof
  evidence leaves package identity and registry bindings unchanged.

Exit: normal compilation of the supported board and scalar family returns
zero and a checked bundle without Compact, external repair commands, or a
claim of replay verification that did not occur.

### Lane C checklist

- [ ] Preserve the source spelling and emitted `compactName` in the ABI.
  Use ABI matching for CLI dispatch rather than another name sanitizer.
- [ ] Characterize suspected hyphen/underscore, punctuation, keyword,
  and group-flattening collisions with failing tests before choosing fixes.
  The collision gaps are code-inspection findings, not reproduced bugs yet.
- [ ] Adopt an explicit collision policy. Any new compile-time rejection of
  previously accepted names needs the project's breaking-change review.
  CLI ambiguity rejection must happen before private/provider startup.
- [ ] Support positional arguments in ABI order and typed JSON collections of
  supported arguments. Implement only the frozen v1 type matrix. Preserve
  decimal/hex values without loss; reject unsupported composite values.
- [ ] Define PIC X text conversion from UTF-8 byte count and the declared
  max/exact policy. Do not truncate. OCTET-VECTOR inputs require exact bytes.
- [ ] Keep public read output lossless. A friendly text view must be explicit;
  it must not discard embedded NULs or invalid UTF-8.
- [ ] Test source/runtime aliases, mixed case, unknown and ambiguous names,
  duplicate supplied aliases, argument count, UTF-8 boundaries, exact byte
  lengths, invalid hex, Uint64 extrema, and field range boundaries.

Exit: commands call the exact ABI-emitted runtime property for any supported
entrypoint, and input conversion neither aliases a different circuit nor
silently changes its argument value.

### Lane D checklist

- [ ] Build reusable provider adapters from the pinned SDK. Remove imports
  from `midnight-testnet-spike` and preprod-only assumptions.
- [ ] Use profile credential references and separate network stores. Redact
  provider tokens, including tokens embedded in URLs, from every error path.
- [ ] Namespace state by network, wallet account, contract, and private-state
  identifier. Lock mutation and maintain durable pending reservations and
  state revisions across CLI invocations, process exit, and restart.
- [ ] Support declarative zero-argument witness mappings to typed private
  state fields and an explicit versioned local module for computed witnesses.
- [ ] Validate exact callback names, functions, arguments, synchronous
  `[nextPrivateState, result]` returns, and result boundaries. Reject async
  callbacks, malformed tuples, and bad byte lengths without committing state.
- [ ] Use the encrypted SDK provider for application state, maintenance keys,
  and private recovery material. Keep secret provisioning outside bundles.
- [ ] Implement prepare/prove/balance/sign/send/watch/reconcile with deadlines
  and durable journal boundaries. Use official transaction serialization.
- [ ] Make public receipts and encrypted recovery records distinct. Seed,
  witness, password, and signing keys must never appear in public output.
- [ ] Add tests for no-witness contracts, missing/wrong witness, wrong account
  or password, state isolation, simultaneous mutation, private-state commit
  timing, provider timeout, log redaction, and each crash boundary.
- [ ] Test pending write -> timeout -> restart -> second write -> resume.
  The second dependent write must be blocked, and repeated resume must neither
  apply state twice nor overwrite a newer state revision.

Exit: a reusable transaction foundation retains enough private material to
reconcile an accepted operation after interruption, without resubmitting it
or disclosing its secrets.

### Lane E checklist

- [ ] Assemble deployment from the checked executor, initializer, witnesses,
  and bound verifier keys through supported SDK/ledger APIs.
- [ ] Persist the deployment maintenance key and initial private state before
  submitting. Never rely solely on post-finalization SDK storage.
- [ ] Record operation ID, network, package identity, known address, transaction
  identifiers, and phase. Distinguish SDK IDs from indexer hash encodings.
- [ ] Store a checked immutable bundle in the registry and record network plus
  address mapping, receipt, and local private-state references atomically.
- [ ] Print only the confirmed address on default success; route progress and
  pending operation identifiers to stderr. Test `--json` and captured stdout.
- [ ] Implement status/resume for loss of acknowledgement, indexer lag,
  deadlines, expired transactions, crashes after confirmation, and partial
  success. Reconciliation must be idempotent; redeployment must be explicit.
- [ ] Add positive deployment and negative invalid package, insufficient DUST,
  wrong network, chain failure, pending outcome, and interrupted-save tests.

Exit: `ADDRESS=$(cabol deploy BUNDLE)` is reliable, and a stopped command
cannot erase the maintenance authority or silently create a second contract.

### Lane F checklist

- [ ] Implement source checks without keygen, wallet, or chain access. Reuse
  existing parser/semantic validation through controller CLI glue.
- [ ] Expose Lane B's authoritative offline package checks through controller
  CLI glue. Node operations consume the checked descriptor and enforce bound
  bytes before load/use; they do not implement another acceptance policy.
- [ ] Implement explicit `--prove` through the generic generated executor and
  supported proof provider. Do not select the commit-only audit adapter as
  a purported generic runner. Fixtures must supply runtime state/inputs.
- [ ] Store encrypted private scenario evidence and separate public proof
  attestations. Dry proof checks must not commit witness/private-state changes
  or alter the immutable package and deployment identity.
- [ ] Bind calls by source or emitted ABI names. Validate classification,
  argument count/types, bundle identity, and deployed keys before a write.
- [ ] Reconnect using the saved contract/private state. POST and CLEAR must
  use the same generic transaction path as a scalar contract.
- [ ] Implement `--read` and `--describe` without wallet unlock, witness
  execution, or proof requests. Expose lossless public data and ABI details.
- [ ] Permit `--package` for an unregistered address with explicit identity
  validation. Reject stale digest, missing ABI, wrong network, and ambiguity.
- [ ] Add tests for artifact tampering, missing key, unsupported schema,
  unknown circuit, pure/local chain-call refusal, no-input replay, replay
  failure, wrong-secret clear, occupied post, vacant clear, and read-only
  operation with deliberately unavailable private providers.
- [ ] Test proof checking with a state-changing witness: proof evidence is
  recorded, saved application state is unchanged, and public evidence does
  not expose private values or guessed-input digests.

Exit: one CLI path supports the board and a second ledger family, with real
reads, writes, explicit proof checks, and useful early rejection diagnostics.

### Lane G checklist

- [ ] Explain the verified mapping `GET-LOCAL-WITNESS` to `get_local_witness`,
  and `POST-MESSAGE` to `post_message`, beside the callback example.
- [ ] State that JavaScript itself does not rename properties. The emitted
  executor looks up the exact ABI name; a quoted hyphenated JS property is
  legal but is not the callback the generated package requests.
- [ ] Add an expandable complete rule: ASCII uppercase becomes lowercase;
  hyphens/spaces become underscores; other unsupported characters are
  dropped; empty names become `unnamed`; invalid initial characters get
  `x_`; compiler-listed Compact keywords get a trailing underscore.
- [ ] Add a self-contained accessible SVG privacy graph with local and public
  boundaries, avoiding a remote renderer or CDN dependency.
- [ ] Show the author secret, decrypted client state, local witness callback,
  domain-separated hash, encrypted database, storage password, local prover,
  separate wallet seed/keys, signed transaction, proof, chain, and indexer.
- [ ] Label message, board status, derived author key, and contract/transaction
  metadata as public. The prover processes the secret; proof verification
  does not disclose it to the chain. The wallet seed is a separate secret.
- [ ] Explain that a hash is not encryption, the fixed domain allows repeated
  author keys to be linked, and CLEAR resets current state without erasing
  transaction history or copies of the message. Promise no network anonymity.
- [ ] Explain that storage encryption protects the local database; it does
  not make a separately retained plaintext author-secret backup encrypted.
- [ ] Keep the complete aligned COBOL listing, level-88 explanation, and
  current tested zero-byte defaults. Do not silently change SPACES semantics.
- [ ] Replace manual repair/client blocks with the supported four-step CLI
  flow only after its acceptance gates pass. Keep REPORT.html as historical
  evidence; do not rewrite its original tool names, digests, or receipts.
- [ ] Check extracted source/commands against the compiler/CLI, graph labels,
  links, mobile layout, and keyboard/screen-reader access. Use an authorized
  visual preview when available; record layout checks that remain unavailable.

Exit: a user can follow the document with installed CABOL commands and can
see exactly which data becomes public and which local services see secrets.

### Lane H checklist

- [ ] Package Node, runner, every directly imported SDK dependency, native/WASM
  dependency, and lockfile through Nix. Avoid transitive-import assumptions.
- [ ] Implement the installed runner/loader and verify one runtime module
  instance for SDK and generated executor. No `NODE_PATH` workaround or
  manual links into a checkout's `build/` directory.
- [ ] Test from outside the checkout with empty spike/build directories,
  paths containing spaces, literal shell metacharacters, relocated bundles,
  stdout capture, malformed bridge responses, signals, and child cleanup.
- [ ] Add mocked end-to-end commands using frozen fixtures while A–F develop.
  Extend them with fresh compiled bundles after integration.
- [ ] Request controller-owned self-documenting Make targets for product
  units, installed smoke, replay, devnet, and preprod gates. Set `-j 1` and
  wall-clock timeouts inside heavyweight targets; keep live logs.
- [ ] Run bounded serial devnet acceptance for the board and scalar family.
  Verify chain/indexer state and verifier keys, not only SDK return values.
- [ ] Run preprod smoke after offline/devnet gates, within separately granted
  live-execution scope. Record versions, package digests, transaction IDs,
  block heights, proof evidence, negative calls, and cleanup.
- [ ] Schedule fresh independent correctness review after integration. The
  reviewer must not be the author; retain verdict and evidence. Lane H's
  test author must not independently review their own test changes.

Exit: the installed product, not the prepared spike, completes the required
workflow with a reproducible evidence record.

### Controller checklist

- [ ] Add command parsing and bridge dispatch without changing existing
  Cardano, managed Midnight, replay, LSP, or machine-token behavior.
- [ ] Make `direct-zkir` the canonical backend name in new CLI/help/metadata.
  It remains the default, so the walkthrough needs no backend flag.
- [ ] Add `--midnight-serializer-pin` and profile defaults for the pin. Keep
  old selector/flag/environment spellings as deprecated input aliases.
- [ ] Remove misleading `official` branding from new public backend status
  and diagnostic surfaces. Version changed machine schemas deliberately and
  preserve readers for old frozen replay files. Do not globally replace
  upstream provenance names, audit contracts, or historical evidence.
- [ ] Integrate lifecycle/package and witness-validation glue into the common
  backend/packager files. Update legitimate goldens only after behavior is
  checked; never rebless an incorrect program to make a gate pass.
- [ ] Keep source checking and public reading independent of Node wallet
  startup. Launch the bridge without shell interpolation and sanitize errors.
- [ ] Update shared Dune/Make/Nix integration once per coherent change. If
  flake changes require environment reload, preserve handoff and follow the
  project's reload protocol before dependent work resumes.
- [ ] Merge reviewed lane commits in dependency order, preserving other work.
  Make meaningful commits; do not push or add attribution trailers.
- [ ] Update STATE and CURRENT-LIMITATIONS only from verified results.
  Integrate Lane G's usage/documentation edits instead of writing concurrently
  to its files. Keep mainnet support qualified until its separate gate passes.

## Schedule and critical path

Use three worker slots plus the controller. The lane count is a division of
ownership, not permission to launch eight simultaneous builds.

| Stage | Worker slots | Controller work |
| --- | --- | --- |
| 0 | Read-only research completed for compiler, runtime, and naming/privacy | Settle the baseline; freeze schemas and policy; write work orders |
| 1 | A tool profiles; C ABI/values; D runtime foundation | CLI parser, bridge skeleton, rename compatibility, shared fixture wiring |
| 2 | B compiler lifecycle starts when A frees a slot; E deploy and F calls/checks start as C/D free slots | Integrate profile and ABI; wire backend; resolve shared-file requests |
| 3 | Continue B/E/F as needed; start G documentation and H installed mocks in freed slots | Merge complete slices; run focused checks; publish stable CLI examples |
| 4 | H runs installed/devnet/preprod gates serially; fresh reviewer uses a freed slot | Final integration, evidence, status, and walkthrough verification |

The critical path is policy/schema freeze → supported tool profile → complete
checked compilation → integrated deploy/call path → fresh-install and live
acceptance. Runtime/ABI work runs alongside compilation. Deployment/call
lanes can develop against frozen mocks before real bundles arrive. Heavy
keygen, Dune suites, and live proving run one at a time under the controller.
Do not give duration estimates until the first lane timings are recorded.

## Precise release checklist

- [ ] From a fresh installation, source check is offline and normal supported
  compile returns zero with the complete final SDK layout.
- [ ] Recompiling into the same output succeeds; interrupted/failed rebuild
  preserves the previous good bundle and publishes no partial success.
- [ ] A pure/local package is honest and key-free; unsupported/local circuits
  cannot enter the chain-write path; mixed packages require only real assets.
- [ ] Package checks detect changed executor/ABI/IR/keys, missing files, stale
  circuits, invalid paths, unsupported versions, and schema disagreement.
- [ ] Recomputed hashes cannot bless arbitrary executor JS; offline checking
  imports no package code. One authoritative validator serves all commands.
- [ ] Ordinary compile reports replay not requested; explicit runtime replay
  proves and verifies its bound scenario or exits with a real failure.
- [ ] Later proof evidence preserves immutable bundle/deployment identity and
  saved application state; private scenario evidence remains encrypted.
- [ ] New names use `direct-zkir`; old supported selector/replay inputs remain
  readable without weakening validation or mutating historical evidence.
- [ ] Deploy prints one confirmed address and records enough private material
  before send to survive process death, timeout, and lost acknowledgement.
- [ ] Status/resume reconciles an existing operation idempotently; it does
  not repeat writes or deploy again; private state follows confirmed outcome.
- [ ] Durable reservations block dependent writes while outcome is pending or
  unknown; revision checks prevent stale replay from overwriting newer state.
- [ ] A later CLI process resolves the address and calls POST/CLEAR by CABOL
  name. Wrong secret, occupied post, and vacant clear fail as specified.
- [ ] A scalar ledger contract uses the same generic deploy/call/read path.
  Uint64 extrema and exact-byte arguments cross the bridge without loss.
- [ ] Inputs/witnesses/results/reads follow the frozen executor type matrix;
  unsupported composite forms fail before providers or private state start.
- [ ] Public read, describe, and offline checks run with inaccessible wallet,
  witness, and proof services. Read output preserves raw values.
- [ ] Sentinel secrets/tokens are absent from stdout, stderr, public bundles,
  public receipts, and submission metadata across success and error paths.
- [ ] Concurrent writes are controlled; negative local rejection produces no
  proving/submission contact when the executor can reject first.
- [ ] The installed runner works outside the repository with no spike files
  and no manual runtime-module repair.
- [ ] Existing managed-route, CLI machine-token, unlowered, property/replay,
  and focused Midnight gates retain their required behavior.
- [ ] Desktop/mobile walkthrough checks pass where an authorized preview is
  available. Its four steps execute without copied keys, manual scripts,
  experiment names, or board-specific artifact hashes.
- [ ] Independent review accepts the readiness split, circuit classification,
  ABI/value conversion, witness redaction, and submission recovery.
- [ ] Mainnet uses a separately checked compatible profile, authenticated
  endpoints, funded wallet/DUST, and a separately authorized smoke run before
  the walkthrough claims mainnet compilation/deployment compatibility.

Existing useful checks include `make test-midnight-cli-tokens`,
`make test-midnight-unlowered-guard`, and `make test-property-midnight`.
No implementation gates were run in this read-only planning pass. New target
names are proposals; Lane H and the controller must add and document them.

| Proposed Make target | Gate |
| --- | --- |
| `test-midnight-product-unit` | Focused compiler/ABI/runtime tests with positive and negative cases; no live network |
| `test-midnight-product-install` | Installed commands outside the checkout, using offline/mocked providers |
| `test-midnight-product-replay` | Explicit bound scenarios against the configured local prover; no chain submission |
| `test-midnight-product-devnet` | Fresh devnet board and scalar compile/deploy/write/read cycles |
| `test-midnight-product-preprod` | Explicit preprod smoke with checked profile and funded wallet |
| `verify-midnight-product` | Serial unit/install/compatibility aggregate; live gates are selected explicitly |

Each heavyweight target must enforce a wall-clock budget, print live
progress, and retain logs. Choose full-suite budgets from the recorded
Midnight runs rather than imposing a shorter timeout that makes a valid
suite fail. Network/proof process budgets belong to the profile and request
deadline. Terminate only processes owned by the invocation.

## Planning review

The fresh `gpt-6-astra` architecture review returned REVISE. Its original
verdict and evidence are preserved in
[REVIEW.json](critical-review/midnight-product-plan-2026-10-02/REVIEW.json).
This revision adds non-executing authoritative package validation, immutable
identity with separate proof evidence, durable pending reservations/state
revisions, and the bounded executor type matrix. It also makes the shared
file ACLs and documentation ownership explicit. A second fresh review returned
ACCEPT for the plan, with no essential revision remaining; its verdict is
preserved in
[REVIEW-2.json](critical-review/midnight-product-plan-2026-10-02/REVIEW-2.json).
This accepts the plan's architecture, not implementation or deployment
readiness. The stated policy/schema freeze precedes implementation dispatch.

## Deferred work

Source-taking `cabol deploy`, a separate `doctor` command, browser-wallet
integration, remote ABI discovery, and convenience commands for local/pure
execution can follow the bundle-based workflow. They are not needed to
complete the requested compile/check/deploy/contract commands. New language
semantics, custom proving/crypto, and currently unsupported contract families
require their own work orders.

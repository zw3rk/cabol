# Midnight native backend and language family plan

**Updated:** 2026-10-14. CABOL’s native direct-ZKIR backend is the default.
The route is CABOL source → Midnight contract IR → execution IR plus native
ZKIR → official serialization and key generation → CABOL executor → Midnight
proving and transaction SDKs. Execution IR and native ZKIR are generated from
the same contract IR.
Compact remains a reference compiler.

Complete CABOL's native map transcript work and open the same native backend to
AdaBasic, PasCard, Karda and CardaLog through one checked Midnight interface.
Preserve each language's own syntax and analysis. The first family contract
should exercise a Boolean ledger transition; privacy and maps follow as
separate increments. The existing Cardano CPS-to-UPLC route remains the
Cardano route.

The checked interface, Boolean adapters and approved privacy references for all
five languages are complete. Each privacy reference passes public native
compilation, an SDK state cycle and two local proofs. The exact C1 audit circuits
also pass native proofs and SDK-bound final-statement verification. The narrow
ordinary C1 map path now passes its exact-opt-in public package/runtime check,
including strict local proof verification and readback. Family map syntax and
new network outcomes remain separate milestones.

## Established deployments and qualification

- **G4, local devnet (2026-10-01):** native, compactc-free bulletin-board
deploy, post, rejection and clear cycle. See [G4 evidence](critical-review/midnight-direct-fullcycle-2026-10-01/EVIDENCE.md)
and [captured run artifacts](critical-review/midnight-direct-fullcycle-2026-10-01/captured/).
- **G5, public preprod (2026-10-02):** native, compactc-free full cycle at
blocks 2796106, 2796110 and 2796114. See [G5 evidence](critical-review/midnight-g5-preprod-direct-2026-10-02/EVIDENCE.md),
[exact deployed source](critical-review/midnight-g5-preprod-direct-2026-10-02/captured/privacy_bulletin_board.cabol)
and [captured run artifacts](critical-review/midnight-g5-preprod-direct-2026-10-02/captured/).
The G5 source is pinned to commit `c45461eae` and SHA-256
`cf03713dd50d196aac6dfbe90e47cf662dfcdb560e4122243a1304e30fea6ac2`.
- **R7, public preprod (2026-10-02):** native 512-unrolled contract deployed
at block 2800696; its first call was rejected by the proof server. See
[R7 evidence](critical-review/midnight-onchain-r7-native-2026-10-02/EVIDENCE.md).
- **Installed-product qualification (candidate `0658ea07d`, 2026-10-04):**
the installed workflow and 42-step local-devnet cycle passed at their recorded
source and tool pins. A later installed-product preprod gate remains
incomplete: wallet sync/funding readiness was not established. These are
separate results from the earlier G5 native deployment. See [product status](MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json)
and [remaining-gates record](midnight-product-work-orders/H-remaining-gates-current.json).

## Current implementation boundaries

| Area | Implemented today | Remaining work |
| --- | --- | --- |
| CABOL native product | Direct scalar source compilation, native serialization and keys, execution package, ABI checks, deploy/call/read/status workflow; historical G4/G5 cycles above | Opt-in ordinary C1 map path is locally qualified; broader map shapes and installed-product preprod readiness remain separate |
| Map emission and replay | Full layout/encoding checks, independent upstream VM replay, both exact C1 circuits proved natively against captured SDK final statements, and ordinary opt-in C1 package/runtime/readback qualification | Wider map shapes remain outside the qualified subset; network deployment requires separate authorization |
| AdaBasic and PasCard | Public Midnight Boolean and approved privacy source check/compile, SDK state cycles and local ledger-verified proofs through checked interfaces; existing Cardano routes | Broader scalar types and maps; installed/deployed qualification |
| Karda | Approved q-style Boolean and privacy actions, public native commands, SDK state cycles and local ledger-verified proofs; existing Cardano routes | Arrays and maps on Midnight; installed/deployed qualification |
| CardaLog | Approved ground Boolean and privacy relations, set deduplication, ordered writes after success, public native commands, SDK state cycles and local ledger-verified proofs | Broader finite rules and maps; existing checked-but-unlowered Cardano forms remain gaps |

The October investigation disproved the supposed upstream `membershipProof`
and `selectedValueMembershipBinding` fields. Map reads use public transcript
operations and verify-mode ledger replay. The [determination](critical-review/midnight-membership-reverse-eng-2026-10-04/DETERMINATION.md),
[preserved captures](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/)
and [existing work order](critical-review/midnight-membership-reverse-eng-2026-10-04/WO-MAP-EMISSION-E1-E6.md)
retain the technical contract. Their earlier provider and per-lane ceremony
instructions are superseded by the current repository Build/Harden policy.

Two details affect the next implementation briefs:

- `map_read_js/replay.valid.json` and M3 positive/mismatch/wide replay tests
  already exist. They validate replay and adapter behavior. Extend them into
  real proof and verify-mode coverage rather than treating M4 as starting empty.
  Its asymmetric fixture key does not replace a pinned upstream gather capture.
- The Rust adapter remains version 0.7.0. Its frozen v1 path enrolls only
  the certified `PURE-HASH-COMMITMENT/commit` boundary; the new C1 v2 map
  boundary is additive and separate. The frozen v1 strict request type lacks
  `transcriptOps`, rejects ledger snapshots and witnesses, and checks fixed
  artifact digests. E4 requires request/profile and boundary validation work
  as well as transcript serialization. Adding fields to `ProofPreimage` alone
  cannot complete it.

## First implementation batch: N0/N1

Work is isolated on `midnight/native-zkir-next`; `master` and the shared
`integration/corpus-idiomatic-translation-20260917` checkout are unchanged.
The controller authors replay binding on `midnight/n0-n1-binding-20261013`.
Two gpt-6-luna lanes own toolchain/test-driver work
(`midnight/n0-n1-toolchain-20261013`) and captures/language proposals
(`midnight/n1-builder-controls-20261013`,
`midnight/n0-n1-language-design-20261013`). Concurrent authors use distinct
worktrees. Cargo/Dune jobs are serialized with explicit bounds and one build
job. gpt-6-astra independently reviewed N0, N1 and F0; all three received
ACCEPT for their stated scope after the authors addressed findings.

N0 adds the dedicated `midnight-proof-adapter` Nix shell with Rust 1.95.0 and
a pinned rust-overlay. Existing Rust sources and Cargo.lock are unchanged.
`MIDNIGHT_PROOF_ADAPTER_TIMEOUT_SECONDS=1200 make test-midnight-proof-adapter`
passed four library tests and one CLI test on aarch64-darwin. The shell
evaluates for all four declared platforms; the other platforms were not built.
This is adapter build/test evidence, not a new proof result.

The freshly built public CLI accepted the scalar bulletin-board source and
refused read-only, insert/read, insert-only and raw-Data map sources at admission
with `MIDNIGHT-PRODUCT-INPUT` (exit 2), before tool/key generation. Exact
commands, output and compiler hash are in the
[nine-case baseline](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/native-public-baseline-2026-10-13.json).
`Direct_executor_template.validate` currently admits scalar descriptors/steps;
legacy native candidate readiness alone does not establish public map support.

N1 derives each expected map cell from the full live ABI ledger declaration
order, including unused scalar/map declarations. Supplied transcripts with
missing, ambiguous or wrong cell bindings fail. Existing absent-transcript
behavior remains compatible and does not promote map proofs.
The replay encoder now uses little-endian leaves with trailing-zero trimming,
alignment count followed by all tags then payload fields, Stack key -1 modulo
the selected field, and the pushed Cell tag. Empty Map is a distinct StateValue;
the flat Cell helper now refuses to fabricate map initialization. The native
emitter and its actual constructor path were not changed by that correction.

Builder controls also found and fixed a separate defect: the selected map value
was always generated as `10`, ignoring the requested integer. Generated values
now retain the requested multi-byte or full Uint64 magnitude. Tests compare
whole public transcripts with real asymmetric Compact gathers and all twelve
[pinned upstream Rust aligned-value vectors](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/upstream-aligned-2026-10-13/).
The Rust oracle calls upstream `AlignedValue::field_vec` directly. Its preserved
full-operation oracle source is explicitly uncompiled/unexecuted. Compact
runtime 0.16.0 / ledger-v8 8.1.2 captures do not by themselves prove bit-for-bit
identity with upstream Git revision b355195.

Validation commands for this batch:

- `make test-midnight-map-transcripts`: four binding tests and two builder
  tests, including cell/layout, key/claim/shape, wide-value overflow/mismatch,
  exact captured transcripts and the twelve independent encoding vectors.
- `make test-midnight-product-ocaml`: offline CLI, ABI, toolchain, lifecycle
  and package checks. This gate uses controlled offline tools, not new network
  deployment/proof qualification.
- `_build/default/test/test_midnight.exe -runner sequential` with selectors
  `Midnight backend:618`, `:619`, `:6`, `:13`, `:151`, `:253`, `:254`,
  `:256`, `:257`, `:258`, `:286`, `:288`, `:290`, `:310`, `:311`, `:312`,
  `:313`: the affected legacy transcript, replay and map-lowering cases.
  All 37 selected cases passed (736 other cases skipped). Each selector uses
  the full `Midnight backend:<index>` prefix.
  Use `/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s
  240` and build with bounded `dune -j1` first. Unselected tests are skipped;
  this is not a whole-suite qualification.

F0's complete source proposals below passed gpt-6-astra review. The user
approved all four public syntax proposals on 2026-10-13. The narrow Boolean
implementations are now verified below; the wider language and map milestones
remain bounded follow-up work.

## Second implementation batch: checked scalar family

The integrated candidate is assembled on `midnight/f1-checked-service-20261013`
and consolidated into `midnight/native-zkir-next`, outside `master`. Separate
Luna worktrees authored CABOL adaptation, AdaBasic/PasCard syntax, the shared
CLI, Karda, CardaLog, proof-server bootstrap, the upstream operation capture,
and installed API fixtures. gpt-6-astra independently reviewed the shared
boundary, each language admission, captures and consequential fixes; source
acceptance is recorded at `c01a7be43`, and operation-oracle acceptance at
`48789956c`. Authors retained ownership through fixes. Heavy builds were bounded
and serialized; independent edits and reviews continued concurrently.

The actual path is each frontend's own located parser/checker → immutable
[`Checked_input`](../src/midnight/checked_input.mli) →
[`Product_service`](../src/midnight/product_service.mli) → native serialization,
key generation and atomic bundle publication. Frontends do not manufacture
CABOL ASTs or legacy expression strings. The private bridge keeps declaration
IDs and original expression spans in ABI provenance. CABOL retains its wider
checked compatibility route; the four family routes have no legacy fallback.
Source/CLI target selection precedes Cardano elaboration.

The reference programs in [the canonical fixtures](../test/midnight_family/fixtures/)
all check and compile through their public commands. CABOL's Boolean reference
also passes through this seam. The
[captured native validation](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/boolean-family-2026-10-13.json)
records all five source hashes, bundle digests, the four-step SDK state cycle
(reject unchanged false, write true, reject unchanged true, write false), and
two strict ledger-verified native proofs per frontend. An additional authentic
CABOL source with two separate repeated-state guards produces a verified proof.
Thirty-two production-executor SDK cases cover Boolean NOT/AND/OR, literal
comparisons, both reject-arm orientations and repeated state reads.

These checks use source `b3551952593f44e82308ca4802bfb849453ea199`, ZKIR 2.1.0,
Compact runtime 0.16.0 and ledger-v8 8.1.2. The native proof server built from
that source reports **8.1.0**. This establishes local compatibility with that
server; the profile's **8.0.3** service pin is unchanged and remains unqualified
by this run. The dry ledger verifies contract/native proofs and limits, with
balancing/signatures disabled for isolated setup. No wallet funding, signing,
chain submission or new testnet deployment was requested or performed.

Authentic checks found and fixed omitted/LOW-VALUES Boolean defaults, greedy
legacy unary parsing, parenthesized Boolean literal admission, eager validation
of both initializer operands, PasCard EOF/column diagnostics, CardaLog identifier
and set semantics, and contextual `ledger` selector collisions. Pure expressions
with repeated references read the live public cell into a fresh generated local
immediately before evaluation. The local has no constant initializer; a real
assignment dominates every use. Original source provenance remains separate
from marked synthetic lowering metadata. Duplicate execution-wire names are
safe and collision-free. Existing shared-ledger validation is unchanged.
Reads after a public write still refuse with `query-order-interleaved`; this
batch does not promote that capability.

Relevant validation:

- `nix develop -c make test-midnight-family-ocaml`: typed admission, located
  rejection/target controls, failed-profile output preservation, and all four
  existing Cardano source checks passed.
- `nix develop -c make test-midnight-product-ocaml`: existing offline CLI,
  scalar ABI, toolchain, deadline/cleanup, lifecycle and package checks passed.
- `dune runtest -j 1 test/midnight_product/boolean`: typed Boolean constant and
  executor consistency checks passed.
- `dune build -j 1 @install`: integrated compiler/libraries built. Exact installed
  API inventories admit only the new Midnight modules/aliases; existing interface
  and source-truth assertions remain pinned. Installed CardaLog (2), AdaBasic (34),
  PasCard route/API (22 + 3) and Karda (2) tests passed with the installed stub
  directory and public CLI fixtures configured.
- `scripts/test/midnight_family_native.py`: five authentic public native builds,
  SDK state cycles and ten strict ledger-verified reference proofs passed.

The new `test-midnight-family-native` Make target requires an explicit profile,
installed runtime root, configured native tools and a running proof server. Its
report distinguishes local proof evidence from deployed-service qualification.
See [USAGE](../USAGE.md) for commands. Keys, passwords, private preimages and
encrypted proof databases remain outside committed evidence.

The [executed upstream operation oracle](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/upstream-aligned-2026-10-13/)
now calls upstream `Op<ResultModeVerify, InMemoryDB>::field_vec` for ten operations,
including distinct empty Cell `[0x10, 0x1, 0x0]` and empty Map `[0x10, 0x2]`.
Its exact Rust source, graph, command and hashes are retained. The original
unexecuted draft/provenance remain verbatim historical evidence. This is field
encoding evidence, not VM execution, map proof/preimage parity or public admission.

N2 enrolled an explicit map request/profile and boundary in the Rust adapter
while preserving the frozen certified commit boundary. The actual C1 transcript
and preimage were compared with pinned upstream operations and verify-mode replay.
N3 completed native emission, SDK capture/proof verification and replay checks.
N4 now admits only the exact opt-in C1 product shape described below. Wider
scalar types and family maps follow separate increments; Minocrab/Minokawa
ledger-v9 remains a later retarget/comparison lane.

Consolidation completed at merge `47f09d35d`. Its tree exactly matches the
qualified author candidate; the merge introduced no executable changes.
Twelve completed task worktrees were removed after clean-status checks, with
their branch tips retained. Four task checkouts remain: the canonical
`midnight/native-zkir-next` integration, the qualified checked-service checkout
with native build artifacts, the pinned proof-server checkout/graph for N2, and
the frozen-boundary adapter toolchain checkout. The owned proof server is stopped.
`master` remains at `28c6b5421d066f9419ed4e34abd4227421991e1c`; unrelated worktrees
and shared-checkout edits were preserved. Nothing was pushed or deployed.

## Active Muse execution workflow (2026-10-14)

The user authorized creating and driving this workflow on 2026-10-14.
`scripts/midnight/workflow_lanes.py` prepares thirteen concrete lane briefs;
`scripts/midnight/workflow.py` creates isolated named branches/worktrees,
runs bounded Muse sessions, retains per-run logs/status, and serializes heavy
commands. Run configuration and public reports remain under ignored `build/`;
raw private request captures stay in mode-600 files outside every checkout.
The canonical integration branch remains `midnight/native-zkir-next`.

Muse's configured `muse-spark-1.3-contributor` passed a real model preflight.
Its API refused the `gpt-6-luna` model name; actual native gpt-6-luna authors
the driver/mechanical work and native gpt-6-astra supplies independent reviews.
These identities are distinct, not substituted reviewer labels.

| Lane | Exclusive outcome |
| --- | --- |
| m1-audit | Strict new Rust map request/enrollment/check/prove/verify; frozen v1 unchanged |
| m2-transcript | OCaml replay/public preimage metadata and full layout binding |
| m3-oracle | Independent pinned upstream VM execution/replay and negative controls |
| m4-native | Native map execution/ZKIR emission and state sequencing |
| m5-sdk | Workspace-private map validator/runtime qualification and actual SDK request capture |
| m6-admission | Fail-closed admission/promotion design and bypass controls; public enablement waits for N3 |
| p1-privacy | Separate checked privacy input, existing-syntax CABOL adapter and authentic reference |
| f-adabasic, f-pascard, f-karda, f-cardalog | Four complete privacy proposals, then adapters after reference and syntax agreement |
| t1-profile | Exact 8.0.3 service identity/qualification, separate from 8.1.0 compatibility |
| x1-negatives | Independent malformed request/artifact/state/cell/path/order tests |

Branches use `midnight/workflow-<lane>-20261014`; writers have distinct
`cabol-midnight-<lane>-20261014` worktrees. Root owns shared Dune/Make,
dependency locks, schemas/digests and serial integration. Authors keep ownership
through fixes. Luna documentation/fixture work and one or two Astra reviews
activate as concrete results become available. Sixteen roles is a staffing
ceiling, not a measured provider or host capacity. Completed short briefs do
not stay running as idle workers.

Astra's initial interface review selected two bounded internal contracts:

- Preserve Rust `prove-and-verify` v1. Enroll a separate exact C1 native map
  boundary (`Bytes<32>` key, `Uint<64>` value) in a code-owned registry with
  actual source/layout/artifact identities. Requests cannot self-enroll.
  Capture the SDK's exact private `/check` request and decode the pinned
  upstream tagged `(ProofPreimageVersioned, Option<WrappedIr>)`, admitting
  enrolled V2 only. Bind public operations/results to replay and independent
  upstream VM execution. Do not reconstruct commitment-specific randomness.
- Add a separate checked privacy input alongside Boolean input. Preserve the
  Boolean one-cell/one-write laws; model the bulletin board's three public
  cells, witness callback, bytes, hash, explicit disclosure and ordered writes.
  Hashing does not remove witness taint. Rejecting private guards remain
  distinct from private control enclosing public effects. No new post-write
  reads are needed for this reference.

N3 uses an explicitly named workspace-private audit artifact/entry point;
ordinary product map refusal remains until N4. Proof-server logs stay at INFO
because the pinned upstream DEBUG path prints private request bytes.

Each Muse run has a wall-clock and model-step bound. All Cargo, Dune, key/proof
generation and substantial proof matrices use the single shared `heavy` lock,
one build job and bounded commands. Independent edits, reads and review continue.
Run focused checks while authoring; run broad relevant gates once on the
integrated promotion candidate. Actual results and blockers are recorded here
as they land. The user approved all four complete privacy proposals on
2026-10-14; their syntax agreement is complete.

### Executed results and remaining work (2026-10-14)

- The authentic MAP-READ-JS source passes parsing, validation, lowering,
  structural audit and native serialization. Both native circuits have real
  ZKIR-generated keys in the ignored audit bundle. This is artifact evidence.
- The integrated transcript/negative checks pass 45 OCaml cases. Eight
  initial public/internal admission controls passed with the map flag off,
  on, and malformed while public admission was still closed. The later N4
  policy and its 24 focused compiler/package controls supersede that baseline.
- The pinned SDK executes six map runtime cases: empty-map initialization,
  insert/read, repeated distinct inserts, absence in empty/nonempty state,
  and wide/asymmetric values with overflow/width rejection. Actual captured
  native read controls now reject changed claims, keys, target state and
  absent state. Product multicell admission remains outside the C1 audit.
- The independent upstream VM executes twelve cases, including exact
  semantic rejection variants and measured/tiny gas controls. Four checker
  regression probes pass. Actual gpt-6-astra accepted the executed capture
  and provenance; this does not establish native proof or preimage parity.
- Both exact C1 circuits (`insert_and_read` and `read_balance`) now pass real
  SDK capture/proof/strict local ledger verification and independent native
  Rust check/replay/prove/key verification. The read uses asymmetric value
  `171205`. The code-owned registry binds all eight source/layout/artifact
  identities. Seventy-two Rust tests and twelve live request/artifact/state
  rejection controls pass. Astra accepted the narrow insert audit claim.
  A pinned typed payload probe confirms the SDK applies a different final
  transaction binding than the original `/check` preimage. The additive
  `prove-map-sdk-and-verify` command now pairs the original check/prove
  preimages, applies the actual upstream binding override, and verifies both
  native and captured SDK proofs against the native prover’s authoritative
  public inputs. Eight live negative controls and all eighty Rust tests pass.
  Actual gpt-6-astra accepted the source and executed narrow parity evidence.
  [Public SDK-bound evidence](critical-review/midnight-native-integration-2026-10-14/map-sdk-bound-evidence.json)
  contains capture hashes and verdicts; raw payloads remain outside Git.
  Neither audit enrollment enables ordinary product map admission by itself.
  The separate ordinary path is described under N4: it checks an exact opt-in
  capability derived from the package ABI/exec before contacting SDK providers.
- Fifteen proof-service harness controls pass offline. An actual endpoint
  probe observes 8.1.0 against profile 8.0.3 and records mismatch-unqualified.
  Matching a caller-supplied version never qualifies the service.
- All five privacy references pass public source checking and native
  compilation, the real SDK state cycle, and two locally verified proofs each.
  Every SDK cycle has two accepted calls, three declared contract refusals,
  three fresh witness invocations and unchanged state on refusal. Astra
  accepted the shared privacy, dispatch, scoped-name, byte-codec and frontend
  corrections. The integrated family offline gate and eighteen native byte
  value/width checks pass. A broader product check exposed a no-ledger pure
  CABOL compatibility-selection regression; the repair and remaining product
  OCaml, Node, schema, metrics, acceptance-driver and walkthrough gates pass.
  [Executed public evidence](critical-review/midnight-native-integration-2026-10-14/privacy-family-native-results.json)
  records the ten proofs separately from chain submission and service identity.
- N4's ordinary opt-in CABOL package completes source checking, compilation,
  package/descriptor validation, two native SDK proofs, empty-map reading,
  unchanged-state absent-key rejection and public readback of `171205`.
  Eight refusal controls are recorded in the
  [public C1 evidence](critical-review/midnight-native-integration-2026-10-14/c1-public-qualification.json).
  All installed runtime module bytes match the reviewed source. The pinned SDK
  rejection test passes without skips; integrated Node, schema, metrics,
  acceptance-driver and walkthrough gates pass. The failure-inventory check
  passes its selected case (772 other cases are deselected, not passes).
  [GPT-6 Astra's final scoped review](critical-review/midnight-native-integration-2026-10-14/n4-final-astra-review.txt)
  accepts the present-read-only, preparation-only rejection classifier.

Twenty completed worktrees from this workflow have been retired after clean
status checks; their branch tips remain. Seven task checkouts remain: the
canonical integration, checked-service, toolchain and proof-server checkouts,
the warm native-adapter build in `m1-audit`, and the Karda/CardaLog author
checkouts with uncommitted integration-support changes. Those dirty checkouts
are preserved. The owned local proof server is stopped. `master` remains at
`28c6b5421d066f9419ed4e34abd4227421991e1c`; nothing was pushed or deployed.

## Remaining completion workflow (2026-10-14)

The user requested that the remaining items, including this handoff, be driven
to completion. Start from `8354255e3` on `midnight/remaining-native-20261014`.
The prior integration branch and `master` stay intact while authors work in
isolated branches. This continues the implemented native v8 route; it does not
reopen its historical G4/G5 claims or the approved Boolean/privacy syntax.

| Work | Concrete outcome | Depends on | Concurrent ownership |
| --- | --- | --- | --- |
| R0 exact service | Official 8.0.3 source/image identity, actual `/version`, then authentic native proof verification under the full recorded toolchain | Source identity before proof; independent of frontend editing | Luna owns release bootstrap/identity harness; root owns bounded service and proofs |
| R1 typed maps | Immutable frontend-neutral checked map input and one private lowering into the existing native lifecycle; authentic CABOL C1 vertical and original spans | Existing qualified C1 semantics | Luna owns map input/lowering/CABOL adapter; root owns Product_service, Dune and shared CLI registration |
| R2 family forms | Complete AdaBasic, PasCard, Karda and CardaLog map examples reviewed by Astra and agreed with the user; then four native parsers/checkers | Proposal work parallel with R1; implementation after agreement and the shared vertical | Four Muse proposal lanes, then four isolated frontend author lanes |
| R3 family qualification | Five actual public source/compile/package/SDK routes, two native proofs per reference, complete readback, unchanged-state empty/nonempty absent-key refusal and width/overflow controls | R1/R2; exact-pin proof claim also requires R0 | Muse owns a generalized private-safe driver; root runs proofs serially |
| R4 installed/local devnet | Current-source installed CLI/runtime identity, relevant offline/SDK/replay/compatibility checks, then actual native map deploy/insert/read/refusal/readback on local devnet | Integrated R1–R3 and available pinned devnet services | Muse traces existing install/devnet recipes; root builds, qualifies and submits locally |
| R5 preprod | Existing test-wallet readiness/funding established, current-source prerequisites matched, then a bounded native map cycle and indexer readback | R4; exact profile, existing test wallet and test-network scope established before submission | Muse performs read-only readiness tracing; root prepares and drives the concrete testnet cycle |
| R6 version comparison | Pinned Minocrab/Minokawa ledger-v9/ZKIR3 comparison, explicit compatibility findings and a retarget decision | Independent; never delays v8/family completion | Muse owns bounded primary-source research and executable comparison recipe |
| R7 integration/recovery | Recover any missing meaningful author work, preserve unknown dirty changes, integrate serially, update this handoff and USAGE, retire only clean worktrees with retained branches | Authors keep their fixes; one integrated review/check batch | Muse reads dirty-work provenance; root owns integration and retirement |

The exact service release is available from the official `ledger-8.0.3` tag,
commit `615be91b079ed8df4026c1fd75352ea6d49de1a4`, whose Cargo.lock SHA-256 is
`48ea101a9e7e7b1f4733d642eb2caaae0be0b80bd5e470c1f3e466357643fba2`.
Its proof-server workspace version is 8.0.3 and ZKIR crate is 2.1.0.
The [official release](https://github.com/midnightntwrk/midnight-ledger/releases/tag/ledger-8.0.3)
and [SDK compatibility matrix](https://github.com/midnightntwrk/midnight-sdk/blob/main/COMPATIBILITY.md)
also identify `midnightntwrk/proof-server:8.0.3`. These are available identities,
not executed compatibility evidence. Compiler/serializer revision b355195
remains independent of the selected service release; neither a caller version
nor the old 8.1.0 source build qualifies this service.

R1–R3 retain the exact C1 scope: one initially empty public map, Bytes32 keys,
full unsigned64 values, public positional inputs, an explicit disclosed
same-key insert/read or a read-only lookup, and a Uint64 result. The shared
checker and package/runtime capability gates reject witnesses, private values,
branches, extra queries, raw Data and multiple cells before provider work.
Names link declarations; fixture names and circuit counts never confer
eligibility. Family adapters use the typed checked seam, with original source
spans, rather than manufacturing CABOL AST or native expression strings.
The audit registry remains its separate exact artifact enrollment.

The first wave has nine concurrent Muse lanes: four source proposals,
generalized SDK qualification, network readiness, installed-family recipe,
dirty-work recovery and version comparison. Luna runs the shared map seam and
exact service work in two additional isolated worktrees. Actual GPT-6 Astra
reviews the concrete plan and consequential map/service/frontend changes.
After the shared vertical and source agreement, the four design lanes become
four frontend author lanes; independent source work continues while proofs
are serialized. No middle-manager or per-commit whole-tree review is added.

Create a fresh workflow using the existing driver:

```bash
python3 scripts/midnight/workflow_lanes.py --phase remaining \
  --stamp 20261014-remaining \
  --control-dir build/midnight-remaining-workflow-20261014 --base HEAD
python3 scripts/midnight/workflow.py prepare \
  --control-dir build/midnight-remaining-workflow-20261014
python3 scripts/midnight/workflow.py run \
  --control-dir build/midnight-remaining-workflow-20261014 --workers 9
```

All heavyweight actions use this workflow's one absolute `heavy` lock, bounded
wall time, one Cargo/Dune job and sequential OUnit. Use clean environments and
the existing OCaml environment wrapper; never dump inherited environment.
Private profiles, wallet material, witness values, preimages and raw SDK errors
stay outside Git in 0700 directories with 0600 files. Public evidence records
observed identities, semantic outcomes and actual commands separately from
compilation readiness. Owned services have explicit lifetimes and cleanup.

Before a preprod submission, make the network/profile/test-wallet and the
deploy/insert/read/absent-reject/readback sequence concrete. Use existing test
funds and preserve all historical source pins. The current request authorizes
driving the remaining workflow; if a genuinely missing spending or wallet
decision remains after read-only readiness, ask once on that concrete action
while independent compiler work continues. Mainnet is outside this workflow.

Broader arithmetic, dynamic arrays, generic Data, member syntax, richer finite
rules and performance optimization are subsequent capability slices, not
implicit prerequisites for finishing this native/family-map milestone.
R6 ends with a measured or explicitly unexecuted compatibility determination;
it does not automatically rewrite the deployed v8 route. A setup failure,
unfunded wallet or missing service is an unresolved prerequisite, never a
semantic refusal or completed deployment.

### Current remaining-work execution status

R0 has now executed two authentic CABOL C1 proofs against the official 8.0.3
image and observed binary, recorded in
[exact-service-803-c1-qualification.json](critical-review/midnight-native-integration-2026-10-14/exact-service-803-c1-qualification.json).
That evidence binds the original compiler candidate f43f9458ef; the integrated
family candidate is a separate qualification. The original 8.1.0 compatibility
record remains unchanged.

R1/R2 are integrated and checked: the immutable map seam, CABOL production
dispatch and all four approved language implementations received actual GPT-6
Astra source acceptance after their author fixes. The combined
`nix develop -c make test-midnight-family-ocaml` gate passed, including map,
Boolean/privacy and Cardano refusal controls. Five-CLI cold installation first
exposed a private PasCard CMI dependency. Its explicit private dependency and
preprocessing fix passed the small clean reproducer and the full cold Nix
build. The installed compiler output is
`/nix/store/a91wa7hmxa631gl340ffz9wm0n9yipra-ocaml5.3.0-cabol-0.1.0-midnight-product`,
from the compiler fileset at `afd6a0a1a`; later changes affect drivers/docs,
not those compiler bytes. Runtime output remains
`/nix/store/7qpicky4q5zw3a2zy1wpv08jxgrzky1k-cabol-midnight-runtime-1.0.0`.

R3 passed through all five actual installed source/compile/package/SDK routes.
Each reference produced four strictly verified native proofs: insert/read of
`171205`, then insert/read of maximum Uint64. Both empty/nonempty missing-key
refusals preserve state; exact width, overflow and flag-off controls pass.
A renamed PasCard source independently produced two verified proofs, with
its own declared entry/cell names. The
[installed family map evidence](critical-review/midnight-native-integration-2026-10-14/family-map-installed-qualification.json)
records the 20 family proofs and two renamed-source proofs against observed
official 8.0.3 service identity. These local SDK proofs submit no chain
transactions and do not enroll new artifacts into the frozen audit registry.

R4 passed the installed and local-chain routes. All five immutable installed
CLIs execute their actual identity probe and Boolean source check; CABOL uses
its supported `--help`, while the four family CLIs use `version`. The actual
probe ran ten CLI invocations; its 29 focused controls pass. Existing installed
compatibility gates passed 11 runtime tests, 12 offline steps, six SDK
composition tests with zero skips, and 18 replay steps with three real proofs.
The initial replay setup failure came from an ephemeral password that did
not satisfy the pinned SDK policy, before providers or circuits ran. A fresh
compliant private password/profile and fresh state restore the expected
vacant rejection (exit 5); durable wallet profiles remain untouched. The
[installed compatibility evidence](critical-review/midnight-native-integration-2026-10-14/installed-compatibility-qualification.json)
keeps these existing board/scalar routes separate from native family maps.

The installed native CABOL map then completed the ordinary local-devnet
deploy/insert/read-only-call cycle: three distinct confirmed transactions at
blocks 61, 67, and 72, with idempotent transaction status/resume observations.
Actual indexer reads establish the empty map, `171205` after insertion,
unchanged state after empty/nonempty absent-key refusal, and final readback.
Narrow keys and overflow fail INPUT without creating an operation. The
[native map devnet evidence](critical-review/midnight-native-integration-2026-10-14/native-map-devnet-qualification.json)
binds the installed CLI, runtime, package, actual indexer response and owned
node/indexer/proof-service identities. This is one shared native CABOL chain
vertical; the other four frontends have installed native SDK qualification,
not four additional chain deployments. Chain-driver controls pass 10/10.

Both wallets survived outside Git under the existing durable product directory.
The recovered preprod SDK-derived NIGHT address matches G5. Its saved state
cache is empty; current balances remain unknown. The old indexer returns
HTTP 410: Midnight retired its hosted preprod endpoints on October 9, 2026.
The replacement Blockfrost endpoints require a Midnight Preprod project token,
which was absent from the scoped saved profiles/credential locations. The
runtime already supports token-file query references. A separate preprod
node/indexer is an alternative; the local Docker indexer has devnet data only.
See the [official network guide](https://docs.midnight.network/guides/networks-and-environments).

The current devnet readiness helper completed all three SDK sync streams and
observed positive shielded/unshielded NIGHT and spendable DUST, with five DUST
coins. It records the SDK coin public key as hex and the separate NIGHT
address through `MidnightBech32m.asString()`. Its 13 focused controls pass.
No funding/registration transaction was needed. Private profiles, wallet
material and raw SDK output remain outside Git. The owned local services have
bounded lifetimes; private chain data and transaction journals survive cleanup.

R5 now uses the user's chosen self-hosted public Preprod stack. No Blockfrost
token is required by its three core indexer services; the SPO component is
omitted. The earlier local Docker indexer followed devnet only. The user proposed
NightForge; actual bounded, read-only HTTP queries of its Preprod API returned
block 951464 dated May 26, 2026, and `/api/network` still names the retired
`wss://rpc.preprod.midnight.network` endpoint and ledger 7. Its published API
documents REST explorer routes, not a current NightForge-hosted RPC and
GraphQL indexer pair. The
[provider readiness receipt](critical-review/midnight-native-integration-2026-10-14/preprod-provider-readiness.json)
records the actual responses and limits; no wallet material/viewing keys were
sent and no wallet sync or submission was attempted there. Separate supported
NightForge endpoints, if available, need their own verification. R5 requires
a working Preprod provider: Blockfrost credentials, an independently synced
node/indexer, or another compatible RPC/GraphQL pair. Do not silently switch
to Preview or reuse local balances as Preprod funds. Current Preprod balances
and a new map deployment remain unverified.

The persistent stack is implemented on `midnight/preprod-selfhost-20261014`,
outside master. Actual Luna authored the mainchain preparation and Make/usage
commands in an isolated worktree; actual Astra's scoped
[source acceptance](critical-review/midnight-native-integration-2026-10-14/preprod-selfhost-source-astra-review.txt)
is preserved verbatim. The
[startup receipt](critical-review/midnight-native-integration-2026-10-14/preprod-selfhost-startup.json)
binds the manager source, image pins and actual service observations. It is
startup evidence, not current-chain or deployment qualification.

All eight services run: Cardano node 11.1.3, db-sync 13.7.2.1, PostgreSQL 17,
Midnight node 1.0.400, NATS 2.12.3 and the three indexer 4.3.800-rc.1 services.
The indexer is the security release candidate on the v8 maintenance line;
db-sync uses amd64 emulation on this arm64 host. The official node image's
Preprod specification is retained, and archive state/block pruning is disabled
from first startup. Image digests and official Cardano JSON provenance are
recorded in the private preparation and public startup receipt. No mainchain
follower validation is mocked or disabled.

The first PostgreSQL init failed on ownership of the macOS bind root, then
restart skipped application database creation. The partial cluster was fully
backed up while stopped, repaired in place, and moved intact into its persistent
`pgdata` subdirectory. Correct-password TCP SQL passes; wrong-password TCP SQL
rejects with exit 2. Both application databases survive restart. Fresh init now
requires SCRAM on TCP, and health executes a real authenticated database query.
NATS's shell-less image uses its actual server binary with a private auth file
and explicit storage limits. RPC's forwarded host initially returned 403;
Safe RPC with unrestricted CORS and loopback-only publication now passes HTTP
and WebSocket genesis reads. The nine focused Python controls pass; repeated
preparation validates Compose without rotating secrets or replacing edits.

The captured sample has Cardano at 2.25% sync, db-sync block 68808 dated
July 6, 2022, Midnight best 0, and indexer block 0 with matching expected
Preprod genesis. GraphQL HTTP reads and WebSocket acknowledgement pass.
Mainchain catch-up, a positive current Midnight tip, peers, and node/indexer
height/hash parity remain required before `providerReady` can become true.
Genesis parity alone fails that gate. Current-tip runtime compatibility with
the installed v8 SDK/proof stack must then be exercised; the observed genesis
runtime is not a current-chain acceptance result. No wallet is mounted in
these services, and no wallet sync, funding transaction or submission has run.

Private persistent state is `~/.local/share/cabol-midnight-preprod`, outside Git.
Docker Desktop now reserves 16 GiB; its previous settings are backed up privately.
Service ceilings total 14.5 GiB. These are resource bounds, not a measured
performance claim. The stack has `restart: unless-stopped` and remains running
at handoff; it is separate from the stopped temporary local qualification
services. `make midnight-preprod-stop` retains data. Use
`MIDNIGHT_PREPROD_WS_NODE=/absolute/node make midnight-preprod-status` for live
readiness, then resume R5 with the recovered Preprod wallet in fresh private
state after provider qualification. Do not treat local-devnet funding as
Preprod funding or change networks to bypass catch-up.

#### Mainnet follow-on: self-hosted access

The user confirmed on October 14 that no Blockfrost Mainnet access is available
either. Plan an independent Mainnet follower/indexer stack for future Mainnet
testing. R5 continues to qualify Preprod first; Mainnet access and execution
remain separate outcomes.

Reuse the verified preparation/lifecycle code with an explicit network choice.
Give Mainnet its own Compose project, container names, private data root,
databases, secrets and host ports. Load official Cardano Mainnet JSON and the
bundled Midnight Mainnet specification; verify the expected genesis before
wallet work. Reuse an existing Cardano Mainnet node after qualifying its db-sync
interface, then add db-sync, Midnight archive node and the three core indexer
services. Preserve the existing Preprod data and service
configuration. Select versions against the actual Mainnet runtime; the Preprod
startup receipt does not qualify Mainnet binaries or SDK transactions.

Sizing is a prerequisite to provisioning. The October 14 host probe reports
32 GiB total RAM, 448.6 GiB available disk and 15.6 GiB usable Docker VM memory;
Preprod already has a 16 GiB VM reservation. Midnight's
[Cardano setup guidance](https://docs.midnight.network/nodes/cardano-node)
lists at least 32 GB RAM and a 320 GB NVMe SSD for Cardano Mainnet. That is not
an established combined-stack disk budget. Its
[db-sync guidance](https://docs.midnight.network/nodes/cardano-db-sync)
uses a 16 GB PostgreSQL shared-buffer example and a 4 GB maintenance-work-memory
example; the 48 GB effective-cache-size value is a planner estimate, not an
allocation. Do not copy these into the current 1 GiB PostgreSQL service cap.
Choose host/storage capacity and record actual footprint before running both
networks together. Existing Linux infrastructure is now the preferred reuse
candidate, based on the read-only inspection below; no new remote service or
paid resource has been provisioned.

**Existing infrastructure inspected on October 14.** The Bean producer checkout
is `~/Projects/iohk/cardano-bean`; Kalxas is
`~/Projects/bitgongjakso/kalxas`. Deployment source also lives in
`~/Projects/zw3rk/nixops-bean`. Use public service interfaces and pinned owner
artifacts; do not couple CABOL or Kalxas builds to sibling source checkouts.
Live SSH probes used existing access, strict host-key verification and bounded
read-only commands. No services, keys or data were changed.

| Existing host | Current services/observations | RAM available in this sample | Storage available in this sample |
| --- | --- | --- | --- |
| `node` (`node-1`) | `zw3rk-bean` active; actual `cardano-cli latest query tip --mainnet --socket-path /run/pool/zw3rk.socket` reports block 14067051, epoch 661, Conway, sync 100.00% | 17.8 GiB of 62.7 GiB | 76.3 GiB in its shared pool; not additive across mounted datasets |
| `idx` (`159.69.57.53`) | All three `bean-index-{mainnet,preprod,preview}` services active; Mainnet `/api/v1/health` returns `status: ok` | 15.4 GiB of 62.6 GiB | 141.3 GiB on root; 4.58 TiB on `/srv/bean-index` |
| `x86_64-linux-1.zw3rk.com` | PostgreSQL 16.10 active; relay/forwarding services also active | 42.5 GiB of 62.7 GiB | 4.79 TiB; `lsblk` identifies two rotating 5.5 TiB disks |

The x86 host is a credible database/compute candidate, rather than buying a
new machine by default. These are point-in-time availability measurements,
not peak-load or I/O qualification. In particular, the rotating disks are not
the NVMe storage in the published setup guidance; actual database footprint,
I/O demand and concurrent build loads still need checking before placement.
Keep the active Bean producer and existing Kalxas workloads intact.

PostgreSQL catalog checks covered all eight connectable non-template databases
on x86; each had zero of the ten required public db-sync table names. Thus the
existing server is useful infrastructure, but no compatible mainchain database
was found there. Qualify its PostgreSQL 16.10 against the selected db-sync
release before reusing that server, or use an isolated qualified database
service without upgrading or repurposing existing databases.

Actual Astra source inspection of Midnight `node-1.0.400` confirms the required
seam is PostgreSQL db-sync SQL: `block`, `tx`, `tx_out`, `tx_in`, `datum`,
`ma_tx_out`, `multi_asset`, `epoch_stake`, `pool_hash`, and `epoch_param`.
The [cNIGHT queries](https://github.com/midnightntwrk/midnight-node/blob/node-1.0.400/primitives/mainchain-follower/src/db/queries/cnight_observation.rs)
require input links and spent-output history; the
[candidate queries](https://github.com/midnightntwrk/midnight-node/blob/node-1.0.400/primitives/mainchain-follower/src/data_source/candidates_data_source/db_model.rs)
add stake/nonce data. Kalxas's Cardano RocksDB/ClickHouse/index APIs do not
already implement that database interface or Midnight's GraphQL indexer.

Bean exposes whole-block LocalChainSync and LocalStateQuery over a Unix socket.
Its live Mainnet query above establishes an operational query seam; its source
integration test exercises stream/intersection/rollback using Bean's own client
and fixture chain. Neither proves actual db-sync 13.7.2.1 interoperability or
retained historical coverage. The next smallest check is a separate disposable
db-sync/database run against an existing Bean socket, through controlled access
that exposes no producer keys. Require real negotiation, historical blocks,
reconnect/rollback and correct standard SQL rows before committing to that
reuse. If it fails, diagnose the specific protocol/history gap; do not infer
that all existing infrastructure must be replaced. No such integration run or
Mainnet deployment has occurred yet.

Use authenticated official Cardano bootstrap data where compatible. A Mithril
Cardano-node snapshot does not itself populate the db-sync database. Preserve
the mainchain historical data needed for Midnight validation. Check Mainnet
replay explicitly against
[upstream issue 2229](https://github.com/midnightntwrk/midnight-node/issues/2229):
the reported 1.0.300 genesis-sync failure is at block 1788979, with its fix
targeted at 1.0.400. Verify the selected release and actual replay past that
block with mainchain checks enabled; a workaround that disables validation is
not acceptance. After full sync, require current node/indexer height and hash
agreement plus HTTP/WebSocket checks, then qualify the Mainnet SDK and wallet
separately. No Mainnet service or transaction has been started by this plan.

Final scoped [GPT-6 Astra source acceptance](critical-review/midnight-native-integration-2026-10-14/remaining-source-astra-review.txt)
is preserved verbatim. It covers the consequential compiler/frontend/service
and driver changes; execution evidence above qualifies runtime outcomes.
No source-review verdict alone establishes a build, proof or deployment.

R6 concludes **keep the deployed v8 pins and current native compiler path**.
MinoCrab at `7e7f8c3d6688d439187dc73e7ad744a8f29a101b` is a Rust eDSL,
not a Compact source compiler; its ledger9/ZKIR3 stack is distinct from
CABOL's ledger8/IR2 stack. A matched experiment was not executed. Its published
benchmarks establish no CABOL performance or equivalence claim. A future
comparison needs separate Rust/Compact source paths and their own compatible
SDK/proof stacks; it does not automatically retarget existing deployments.
Primary pins/API research:
[MinoCrab source](https://github.com/sig-net/minocrab/tree/7e7f8c3d6688d439187dc73e7ad744a8f29a101b),
[Minokawa source](https://github.com/LFDT-Minokawa/compact/tree/39a2dfb78bc15644d7a86b87fca830eaeea5af09).

R7 recovered both preserved dirty author worktrees. Their exact reviewed WIP
was archived as `midnight/archive-f-karda-20261014` (`26c1879e4`) and
`midnight/archive-f-cardalog-20261014` (`dcfa2fb1f`). The original author
branches remain at their old tips; both clean worktrees were normally removed.
No stale shared-support regression was merged. Eight finished Muse worktrees
were normally retired with their branches retained; the readiness author was
briefly recreated for its actual SDK address fix. Four redundant root-owned
Dune edits were preserved in `midnight/archive-remaining-design-{adabasic,pascard,karda,cardalog}-20261014`.
The untracked retarget recipe notes were preserved byte-for-byte under ignored
`build/control/recovery/retarget-comparison/` before retirement. After final
author fixes and local qualification, all nine remaining task worktrees were
normally retired (including the recreated readiness author). All branch tips
remain; only the canonical Midnight integration worktree remains registered.
The owned local node/indexer and official proof server were stopped and
removed after qualification; their private chain data and journals remain.
Nothing was pushed; master remains unchanged.

One retirement mistake deleted the ignored service-author
`build/wallet-recovery.md` before it was preserved. Its original bytes were
not recovered. The original author reconstructed and reverified these useful
facts without printing secret values: durable profiles live under
`/Users/angerman/.local/share/cabol-midnight-product-acceptance-20261003/profiles/{preprod,devnet}.json`,
with corresponding `secrets/{network}-seed.hex` and
`secrets/{network}-password.txt` references, all mode 0600; durable state
directories are mode 0700. Both public addresses re-derive through the pinned
SDK. Preprod is
`mn_addr_preprod12mekyplhc3s8k6z762mjv2jvcslkn7exhw43twgcu6d03j2zgwms2g8hu7`,
matching historical G5. Durable devnet is
`mn_addr_undeployed1nqhdatus5d6tvye57q854kdrs6ur2ytsl8yaygzfsdy2e3tvtmesdcgp8m`.
These facts establish recoverable wallet references, not current funds.
The current local qualification used the separate genesis wallet recorded in
its receipt. Historical Preprod metrics were inconclusive; a bounded sync
ended without a completion record. No current funding claim follows.

### R2 complete map source proposals

These four complete proposals received GPT-6 Astra source-design review with
its corrections below. The user approved all four on 2026-10-14; implementation retains the
existing Boolean/privacy forms. Entry names are examples. Any nonempty set of
supported entries is allowed, including repeated shapes; independently scoped
parameter names retain distinct declaration IDs and collision-free native names.
All routes use exactly `CABOL_MIDNIGHT_MAP_READS=1`. No constants, computed
keys/values, extra queries, witnesses or branches enter this C1 slice.

#### AdaBasic map proposal

```basic
CONTRACT BalanceMap
TARGET MidnightZkirV1
LEDGER Balances AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP
VALIDATOR InsertAndRead
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewBalance AS UINT64
    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE
    RETURN Balances(AccountKey)
END VALIDATOR
VALIDATOR ReadBalance
    ARGUMENT AccountKey AS BYTES32
    RETURN Balances(AccountKey)
END VALIDATOR
END CONTRACT
```

#### PasCard map proposal

```pascal
program BalanceLedger;
target MidnightZkirV1;

ledger balances: Map<Bytes32, Uint64>;

circuit insertAndRead;
params accountKey: Bytes32; newBalance: Uint64;
begin
  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;
  return MidnightV1.read(balances, accountKey)
end;

circuit readBalance;
params accountKey: Bytes32;
begin
  return MidnightV1.read(balances, accountKey)
end.
```

#### Karda map proposal

```q
imports:`MidnightV1;

balances:MidnightV1.ledgerMap[`balances;MidnightV1.emptyMap[]];

storeAndRead:{[k;v]
  ins:MidnightV1.disclosedInsert[`balances;k;v];
  MidnightV1.insertThenRead[ins;`balances;k]
};

readBalance:{[k]
  MidnightV1.mapRead[`balances;k]
};

storeEntry:MidnightV1.mapEntry[`store;storeAndRead;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicUint64[`v]]];
readEntry:MidnightV1.mapEntry[`read;readBalance;MidnightV1.params[MidnightV1.publicBytes32[`k]]];
MidnightV1.export[`store;storeEntry];
MidnightV1.export[`read;readEntry];
```

#### CardaLog map proposal

```prolog
:- module(balances_map, [read_balance/1, insert_and_read/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(balances, map(bytes32, uint64), empty_map).

:- predicate(read_balance/1).
:- argument(read_balance/1, 1, bytes32, in).
:- determinism(read_balance/1, det).
:- public_input(read_balance/1, 1, key, bytes32).
:- read_after_success(read_balance/1, balances, key(argument(1)), once).
:- entry(read_balance/1, uint64).

:- predicate(insert_and_read/2).
:- argument(insert_and_read/2, 1, bytes32, in).
:- argument(insert_and_read/2, 2, uint64, in).
:- determinism(insert_and_read/2, det).
:- public_input(insert_and_read/2, 1, key, bytes32).
:- public_input(insert_and_read/2, 2, amount, uint64).
:- write_after_success(insert_and_read/2, balances, insert(argument(1), argument(2)), once, disclosed).
:- read_after_success(insert_and_read/2, balances, key(argument(1)), once).
:- entry(insert_and_read/2, uint64).

% Universal Horn facts, specialized at validated ground entry calls.
read_balance(Key).
insert_and_read(Key, Value).
```

Both PasCard entries return the typed map read; its absent initializer means
an empty map by this map declaration contract. AdaBasic returns the indexed
read. Karda binds the disclosed insert action and consumes it exactly once in
`insertThenRead`; that binding does not itself mutate the ledger.

CardaLog's two universal Horn facts have one solution for every validated,
fully ground input tuple. An absent ledger read can reject after that relation
success; it is not an empty-relation success or a predicate-failure shortcut.
The map checker admits only one alpha-equivalence class of linear named-variable
head facts with empty bodies and all positions `in`, collapsing alpha-renamed
duplicates. Missing facts, constants, repeated variables, output positions and
clause bodies refuse. Typed public runtime inputs are validated before effects.
The existing finite planner starts with no head bindings and rejects these
variable facts; a narrow call-grounded map admission must preserve its general
safety rules rather than weakening them or enumerating the Uint64 domain.
Insert effects precede same-key read effects; reversed effects refuse, while
clause order and duplicate-fact order do not change the result or effect count.

## Native map completion

### N0 Establish the reproducible native baseline

Use the active `midnight/native-zkir-next` checkout. Preserve the selected
ledger-v8 revision `b3551952593f44e82308ca4802bfb849453ea199`, ZKIR tools 2.1.0,
serialized IR 2.0 and the current SDK/runtime locks. Record the implementation
candidate and exact tools for the new checks. The historical G5 source pin
stays historical; qualify the actual current source used by each new test.

The baseline now has a dedicated `nix develop .#midnight-proof-adapter` shell
with Rust 1.95.0, the locked upstream graph and bounded Make wrappers.
Keep that graph fixed, use an explicit task build directory and wall-clock
timeout, and restore only caches needed by active work. The retired cache
archive was intentionally deleted.

Trace a current map source through public `cabol check` and `cabol compile`,
the product ABI, execution IR, native candidate, serialized artifact and SDK
proof payload. Record where it is currently accepted, rejected or unqualified.
M2b candidate readiness and the remaining M5 flag are distinct: there is no
`CABOL_MIDNIGHT_MAP_READS` gate in the current source. Establish this behavior
before changing promotion policy. Keep an ordinary scalar contract as the
compatibility control.

**Exit:** a repeatable tool path, existing Rust boundary tests, current public
route behavior, and an affected-test baseline. Tool setup failures are blockers
to the affected proof check, never evidence of semantic rejection.

### N1 Bind transcript claims to the actual ledger layout

Resolve the cell-binding gap in
`Backend.replay_transcript_program_failures`: it currently matches
`Transcript_map_read { cell = _; ... }`. Derive the expected cell from the
live ABI/execution layout and the circuit's resolved declaration. Validate its
full encoding alongside the selected key and claimed value; do not infer it
from an untrusted replay name or caller-supplied slot.

Add a two-map regression where both cells contain the same key and value:
changing the claimed cell must fail despite unchanged key/value checks. Cover
wrong cell width, out-of-range cells, changed slot ordering, wrong opcode,
wrong key, wrong claim and a missing required binding. Retain the established
absent-read abort semantics.

Capture a real upstream transcript using a key such as bytes `00..1f` and its
reverse. Compare public field ordering and bytes against CABOL's builder;
uniform `ab..ab` keys cannot discriminate every packing mistake. Extend the
builder test through its public entry point with multi-byte values and
`2^64-1`, plus off-by-one/overflow controls. The current wide test edits an
existing replay; the missing builder leg must generate the replay itself.

**Exit:** independent packing/layout expectations, the old mistaken-cell path
reproduced and fixed, and builder-produced wide values validated without host
integer truncation or hand-edited expected outputs.

### N2 Complete E4 in the Rust audit adapter

Keep the native SDK proving path and the Rust audit/replay adapter distinct.
The ordinary product uses the SDK path; the audit adapter supplies an
additional real proof client. Extend the adapter without rerouting product
compilation or reenrolling archived July proof stacks.

Design an explicit map request/profile before changing its frozen v1 request.
Preserve the certified commit boundary and its refusal behavior. Enroll the
new map boundary with exact circuit/artifact identity, supported operation
vocabulary, ledger cell layout, argument widths, transcript order, key location
and output contract. If the new request needs a version, make that version
explicit; arbitrary circuits must not enter by relaxing fixed digest checks.

Use the pinned upstream operation/`FieldRepr` definitions for full public
transcript inputs and outputs. Preserve private inputs, communications binding,
randomness and skip checks according to upstream semantics. Use existing
cryptographic libraries and the SDK serializer; this task adds no cryptographic
primitive or private map proof ABI.

Compare Rust, OCaml and SDK/gather results against the pinned independent
capture. Exercise actual preimage checking and proving, then verify the proof.
Cover rejected malformed programs, cached flag/path/order changes, incorrect
claims, wrong artifacts and unsupported boundaries. An encoder round trip or
successful mock runner does not establish a proof result.

**Exit:** locked adapter build/tests, an authentic enrolled map proof verified
with the selected keys, and discriminating negative controls. Keep private
witnesses, wallet material and proving preimages outside committed evidence.

### N3 Complete M4 replay and golden coverage

Extend the existing fixtures into the following matrix using the public source
and runtime paths:

| Case | Required result |
| --- | --- |
| C0 scalar control | Existing scalar transcript and native behavior preserved |
| C1 map insert then present read | Correct state/result, real proof check/prove, verify-mode replay match |
| Changed claimed read or changed ledger state | Reject at the appropriate check/verify boundary |
| C2 member-guard behavior | Pinned op semantics and member-lie rejection; no unapproved source-level member syntax |
| C3 absent key in empty or nonempty map | Gather abort before proof payload; no synthesized default value |
| Repeated inserts and multiple map cells | Distinct generation wires, correct cells/order and final state |
| Wide/asymmetric values and malformed replay | Exact encodings where valid; located, stable refusals otherwise |

Pin captured op programs, IR public-input ordering and the relevant digests.
Goldens are independent expectations from the reference capture. Source-text
matches and reconstructed dictionaries do not count as runtime equivalence.
Use verify-mode replay with its recorded gas convention; do not confuse a
resource failure with a semantic rejection.

Member checks already exist in JS ledger accessors. A new CABOL member-check
construct remains a separate language design decision. Generic Plutus DATA
identity/transcript lowering also remains open; resolved field widening does
not mean arbitrary DATA maps are supported.

**Exit:** the supported map subset has authentic positive/rejection evidence,
canonical replay fixtures and preserved scalar compatibility.

### N4 Complete M5 and qualify the supported map subset

N4 promotes exactly one opt-in C1 subset through the ordinary CABOL product
route. Both source admission and runtime loading require the exact value
`CABOL_MIDNIGHT_MAP_READS=1`. The checked capability is derived from the actual
package ABI and execution IR and validated before SDK providers are contacted.
The admitted contract has one initially empty `Map<Bytes32, Uint64>` cell and
either a public one-`Bytes32`-argument read-only entry or a same-key
`Bytes32`/`Uint64` insert-then-read entry; both return `Uint64`. Additional
witnesses, branches, queries, raw `Data`, multiple cells, and family map forms
remain outside this subset. Unsupported inputs refuse before provider work.

The public qualification run used the production CLI, package descriptor
checker, installed runtime and SDK. It completed two accepted native proofs
with strict local ledger verification, the empty read, exact absent-key
`REJECT` with unchanged state, and readback of the asymmetric value `171205`.
Compilation still reports `proofVerified: not-requested`; proof and runtime
outcomes are recorded separately. The run used a localhost proof server and did not submit a transaction or
contact chain RPC services. See the [public C1 qualification record](critical-review/midnight-native-integration-2026-10-14/c1-public-qualification.json).

Re-run with a profile, installed runtime share directory, generated C1 audit
bundle and a new private directory outside Git:

```bash
MIDNIGHT_C1_PROFILE=/absolute/profile.json \
MIDNIGHT_RUNTIME_ROOT=/absolute/runtime/share/cabol/midnight \
MIDNIGHT_C1_AUDIT_ROOT=/absolute/c1-audit-bundle \
MIDNIGHT_C1_PRIVATE_DIR=/absolute/private/fresh-c1-run \
MIDNIGHT_C1_REPORT=build/midnight-c1-public/results.json \
  python3 /absolute/integration/scripts/midnight/workflow.py heavy \
    --control-dir /absolute/integration/build/midnight-workflow-20261014 \
    --seconds 2500 -- nix develop -c make test-midnight-c1-public
```

The Make target bounds the build and qualification runner. Private proof inputs
and runtime state stay in the supplied private directory; the public report
contains qualification results, not witness bytes. Exact proof-server 8.0.3
service qualification remains open: the local server was 8.1.0 against a
profile pinned to 8.0.3. A network map deployment requires a separate authorized
step. Wider scalar/map support and family map syntax remain future work.

## One shared Midnight interface

Ordinary native compilation already follows
[`Midnight_product_commands.lowered/compile`](../src/midnight_product_commands.ml)
into [`Direct_lifecycle.compile`](../src/midnight/direct_lifecycle.mli).
That lifecycle owns execution IR, serialization, keys, package validation and
atomic publication. Reuse it. The existing
[`Backend.compile_ir_to_directory`](../src/midnight/backend.mli) is legacy/audit
orchestration and must not become the new family product route accidentally.

[`Midnight_ir`](../src/midnight/midnight_ir.mli) is a useful existing seam but
embeds CABOL picture/usage/map/operand types and expression strings
`source`, `compact` and `compact_checked`. The direct planner reparses those
strings. A family adapter must not manufacture CABOL AST nodes or construct
these expression strings independently.

Introduce a small checked Midnight contract input with explicit value types,
resolved declaration references, storage classes, entry arguments, state effects
and original source spans. Initially admit Boolean values and a single public
ledger cell. Use one shared compatibility adapter into today's Midnight IR;
keep its internal rendering private and validate its translation. Grow this
boundary when a concrete contract requires bytes, witnesses or maps. A full
backend rewrite is not a prerequisite.

```mermaid
flowchart LR
  F[Language parser and checked language IR] --> T{Selected target}
  T -->|Cardano| C[CPS and compile_from_cps]
  C --> U[UPLC and source map]
  T -->|Midnight adapters proposed| M[Checked Midnight contract input]
  M --> A[Shared admission and compatibility adapter]
  A --> L[Existing Direct_lifecycle]
  L --> Z[Native ZKIR bundle and SDK runtime]
```

Shared admission validates declaration and circuit names, types/widths,
initializers, slot layout, effect ordering, bounded control flow and target
capabilities before native artifact generation. Preserve the product path's
ABI/exec and native eligibility checks. Admission cannot trust a frontend's
empty diagnostics list. The first public-state slice rejects witnesses and
callbacks explicitly; privacy support then adds the existing CABOL taint and
disclosure laws as shared checks.

Move the Boolean CABOL reference through this boundary before adding another
frontend. Existing CABOL capabilities outside the narrow input continue through
their existing checked lowering and native lifecycle. Expand the shared input
before migrating each further capability; the first interface must not reject
shipped bulletin-board, privacy, wider scalar or map contracts. Use those existing
examples and compiler diagnostics as regression controls. Family adapters have
no unchecked fallback when the shared input refuses a feature. Preserve product
artifact names, version rules, package checks and atomic publication.
Each frontend retains its own parser, resolution, typing, bounds and idioms;
target selection precedes Cardano-specific context/CPS elaboration.

Extract frontend-neutral admission and compile services from the application-only
`Midnight_product_commands` modules into a reusable library. The service accepts
the checked Midnight input plus source provenance and resolved tool/profile
configuration; language CLIs remain thin callers. Keep the library independent
of frontend parsers and avoid dependency cycles. Reuse existing SDK/runtime and
tool resolution so each frontend does not acquire a separate provisioning or
package-validation path.

## Language family rollout

### F0 Agree the smallest public language contract

The first contract has one public Boolean ledger cell, `accepting`, initialized
false, and one public Boolean argument, `proposed`. It rejects when both values
are equal; otherwise it explicitly writes `proposed` to `accepting` and returns
unit. In `(state, proposed)` order, the truth table is: `(false,false)`
rejects, `(false,true)` writes true, `(true,true)` rejects, and `(true,false)`
writes false. This is the behavior of this contract, not a universal admission
rule for every Boolean program. No signer,
Cardano purpose, callback, witness, private value, or map is part of this slice.

CABOL already has the required current forms: `PIC BOOLEAN VALUE FALSE`,
`PIC BOOLEAN` linkage arguments, equality control, explicit persistent `MOVE`,
and `EXIT-CIRCUIT` for unit return. This reference needs no new CABOL syntax:

```cabol
IDENTIFICATION DIVISION.
CONTRACT-ID. BOOLEAN-LEDGER-TRANSITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01  ACCEPTING PIC BOOLEAN VALUE FALSE.

LINKAGE SECTION.
01  RUN-INPUTS.
    05 PROPOSED PIC BOOLEAN.

PROCEDURE DIVISION.
ENTRY-POINT TRANSITION USING PROPOSED.
    IF ACCEPTING EQUAL PROPOSED
        REJECT-TRANSACTION BECAUSE "STATE IS UNCHANGED"
            CODE "BOOL-UNCHANGED"
    END-IF.
    MOVE PROPOSED TO ACCEPTING WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT BOOLEAN-LEDGER-TRANSITION.
```

`WITH DISCLOSURE` is CABOL's current spelling for publishing a ledger write.
It describes the public state effect here; this example has no private witness
or private-to-public disclosure flow. The input and cell are statically Boolean,
so no 0/1 encoding guard is needed. The reference uses the existing Midnight
target and entry spellings already present in shipped CABOL fixtures; establish
this exact state transition through the public CABOL route before claiming it
qualified.

The other four examples were public syntax proposals approved on 2026-10-13.
Their Boolean subset is now implemented and qualified as recorded above.
Their outer structures follow each language's locked contract idiom: AdaBasic's
`CONTRACT`/`TARGET`/`VALIDATOR`; PasCard's `program`/`params`/`begin`/`end.`;
Karda's q-style named bindings, lambda, module call and explicit export; and
CardaLog's Prolog module/directives, uppercase variables and clauses. Only the
Midnight target, public ledger declaration, write effect, and unit-returning
entry behavior are new.

AdaBasic proposal. `IF` has both arms and `END IF`, as required by the current
AdaBasic control-flow form; the target, ledger, argument and return declarations
are proposed extensions:

```text
CONTRACT BooleanLedgerTransition
TARGET MidnightZkirV1
LEDGER Accepting AS BOOLEAN INITIAL FALSE
VALIDATOR Transition
    ARGUMENT Proposed AS BOOLEAN
    IF Accepting = Proposed THEN
        REJECT "STATE IS UNCHANGED"
    ELSE
        WRITE Accepting := Proposed
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
```

PasCard proposal. The program's `params` is the named entry's public argument;
the entry result and public effect are new Midnight forms inside the Pascal
program shell:

```text
program BooleanLedgerTransition;
target MidnightZkirV1;
circuit transition;
ledger accepting: Boolean := False;
params proposed: Boolean;
begin
  require(accepting <> proposed);
  MidnightV1.write(accepting, proposed);
  return unit
end.
```

`circuit transition;` is a proposed explicit entry name; it makes the Pascal
program's contract and public circuit identity unambiguous.

Karda proposal. The policy remains a q lambda and returns a typed write action;
the Midnight entry combinator consumes that action once and returns the
contract's unit result. There is no Haskell-style `do` block or unit literal in
the Karda policy:

```text
imports:`MidnightV1;

transitionLogic:{[current;proposed]
  require["STATE IS UNCHANGED";current<>proposed];
  MidnightV1.write[`accepting;proposed]
 };

transition:MidnightV1.booleanTransition[
  `accepting;0b;transitionLogic
 ];
MidnightV1.export[`transition;transition];
```

`MidnightV1.write` and `booleanTransition` are proposed typed adapter calls.
The adapter maps the Boolean write action to the contract's unit result, while
Karda continues to use its own scalar and array types.

CardaLog proposal. The pure relation contains the two changed-value cases;
same-value transitions have no matching clause and reject when relation
evaluation fails. New entry directives bind argument 1 to the current value of
ledger `accepting`, bind argument 2 to the public Boolean input `proposed`, and
write argument 2 to `accepting` exactly once after the relation succeeds. The
relation itself has no mutation, so clause evaluation order cannot duplicate or
partially apply a write. Predicate, argument type/mode and determinism
declarations follow the sanctioned CardaLog directive style; the target,
ledger, binding, write and entry declarations are proposed extensions. The
module/export, `use_module`, uppercase variables and period-terminated Horn
clauses follow the locked CardaLog form. There is no negation-as-failure or
unbound lowercase atom:

```text
:- module(boolean_ledger_transition, [transition/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- predicate(transition/2).
:- argument(transition/2, 1, boolean, in).
:- argument(transition/2, 2, boolean, in).
:- determinism(transition/2, semidet).
:- new_ledger(accepting, boolean, false).
:- ledger_argument(transition/2, 1, accepting).
:- public_input(transition/2, 2, proposed, boolean).
:- write_after_success(transition/2, accepting, argument(2), once).
:- entry(transition/2, unit).

transition(false, true).
transition(true, false).
```

`target/1`, `new_ledger/3`, `ledger_argument/3`, `public_input/4`,
`write_after_success/4`, and `entry/2` are proposed directives whose exact
spellings and semantics were approved by the user on 2026-10-13. The existing-style
`argument/4` and `determinism/2` declarations type and constrain the pure
relation. `ledger_argument/3` supplies its first argument from the current
ledger value; `public_input/4` supplies the second argument from the public
Boolean input. `write_after_success/4` stages the second argument as the new
ledger value once, only after deterministic relation success. The two relation
facts do not depend on clause enumeration order.

The tradeoff is deliberate: source target selection and state effects become
reviewable in each frontend, at the cost of a small additive syntax surface.
A CLI-only target would leave ledger layout and the entry effect hidden from the
source contract. An implicit “last assignment writes” rule would hide mutation
and is not proposed. The source target and CLI-selected target must agree before
the compiler chooses an elaboration path. A Midnight selection must happen
before Cardano-specific context/CPS elaboration; existing Cardano source,
purpose rules, and acceptance behavior remain unchanged. Cardano transaction
signatories do not become Midnight authorization checks.

Semantic controls for this contract are: reject the same-value pairs in the
truth table; reject an integer argument or initializer; reject a second write;
reject a missing or duplicate cell; and reject a source/CLI target mismatch.
These check the agreed contract's behavior. The shared admission layer checks
types, resolved declarations, target capability and effect shape; it must not
require a same-value guard from every Boolean program or recognize only this
contract template.

The implemented frontend-neutral input is
[`Checked_input`](../src/midnight/checked_input.mli). It carries typed Boolean
expressions, resolved declaration IDs, storage classes, ordered statements,
unit entries and original line/column spans. `check` returns an immutable,
abstract checked value. The public
[`Product_service`](../src/midnight/product_service.mli) admits that value before
native generation; the legacy IR conversion is private to the library.

The boundary retains stable resolved declaration IDs, source names, types,
storage classes, argument order, ordered effects, result type and original
source spans. Admission rejects unknown nodes; mismatched initializer/type;
duplicate or unresolved declarations; wrong argument type/order; writes to
anything except the declared public ledger Boolean; multiple writes outside
the first-slice contract; or a non-unit result. It does not infer authorization,
privacy, callback, or hidden-write semantics. The contract's `Reject_if` guard
is checked as part of the Boolean transition's actual behavior, not as a global
Boolean type law.

A single shared compatibility adapter privately translates this checked input
to today's `Midnight_ir` and validates the translation. Frontends must not
construct CABOL AST nodes or `source`/`compact` expression strings. The
reusable service then calls the existing `Direct_lifecycle.compile` path. This
is a narrow typed frontend boundary, not a universal cross-chain IR; existing
CABOL bulletin-board, wider scalar and map contracts retain their current
checked routes until this input models those features.

Migration order: establish the CABOL reference through public check, compile
and runtime; prove source locations and ordered effects survive the checked
adapter; then implement the language forms approved by the user on 2026-10-13 and
review their consequential semantics. AdaBasic and PasCard retain their
current Cardano shells and typed checks. Karda retains its q-shaped expression
and array idioms. CardaLog retains finite, deterministic Horn planning and
rejects ambiguous effects. No new route may turn a checked-only source into a
shipped runtime claim.

Witness storage, private dataflow and disclosure of private values are later,
separate F4 work. That milestone must define its own syntax and privacy rules,
reuse the established witness/hash runtime, and prove private values stay out of
public artifacts and logs. Native maps are a separate increment gated by N1–N4.
Neither capability is implied by this Boolean proposal.

### F1 Introduce the checked boundary through CABOL

Implement the narrow contract input, shared admission and compatibility adapter,
plus the reusable product service. Migrate only the Boolean reference/subset.
Put source provenance, declaration IDs and located diagnostics on this path.
Feed the current native lifecycle; preserve schema checks and truthful compile
status. Verify the CABOL Boolean transition through public check/compile,
installed package execution and native proof/verify-mode behavior when that
execution scope is authorized. No family claim follows from an internal
constructed IR test alone.

**Exit:** one authentic CABOL contract through the new shared boundary, current
scalar/privacy compatibility, and rejection of unsupported/private/target-wrong
inputs to the new boundary. Existing capabilities outside it retain their current
checked path until their own migration slice.

### F2 Add AdaBasic then PasCard

| Language | First adapter | Language-owned checks to preserve |
| --- | --- | --- |
| AdaBasic | Checked Boolean expressions, `If`, `Require`/`Reject`, and the newly agreed ledger write | Typed BASIC declarations, assignment checks, source order and located errors |
| PasCard | The same contract using the agreed Pascal declarations and statements | Pascal nominal/subrange types, declaration scope, definite assignment and source locations |

AdaBasic is the first proposed implementation because its checked core already
has the necessary Boolean/statement vocabulary. It still needs a Midnight
surface and target. PasCard follows through the same backend interface; it
must not take a shortcut through AdaBasic or CABOL source.

For each language, compile the native source using its public CLI and consume
the resulting bundle through the shared SDK runtime. Compare the truth table,
state transitions and rejection outcomes with CABOL. Check original file/line
locations, target mismatches, publication failures and the existing Cardano
compile route. Compare values and effects rather than requiring source-dependent
package hashes to match.

**Exit per frontend:** public check and native bundle compilation, shared runtime
execution, authentic proof/replay of the scalar state contract, and preserved
Cardano behavior. A fixture recognizer or checked-only source is not support.

### F3 Add Karda then CardaLog

| Language | First adapter | Additional semantic work |
| --- | --- | --- |
| Karda | Checked Boolean scalar state and an explicit state-transition result in its array idiom | Preserve shape/alignment, reductions, static cardinality and bounds; reject unbounded or unordered effects |
| CardaLog | Typed finite public state/argument facts and one deterministic derived state effect | Preserve mode, safety, stratification, set semantics and finite planning; reject ambiguous or contradictory writes |

Start with the same single-cell contract. Array and relational analysis runs
before translation into the shared Midnight input. A Karda array is not a
ledger map. A CardaLog relation is not a mutable ledger table, and rule iteration
order cannot define public write order. Define unique effects explicitly.

Existing CardaLog checked-but-unlowered forms remain recorded limitations.
The new target does not imply that every checked rule compiles. It also does
not require completing unrelated Cardano campaigns before implementing a
bounded, fully analyzed Midnight subset.

**Exit per frontend:** the same authentic public compile/runtime/proof criteria
as F2, plus discriminating shape/determinism/duplicate-effect controls.

### F4 privacy source proposals for agreement (2026-10-14)

The user approved all four complete privacy source forms on 2026-10-14.
The shared CABOL vertical and all four frontend references now pass native
compilation, SDK execution and local proof verification as recorded above.
Actual gpt-6-astra reviewed the examples. The consolidation applies its final
text corrections: domain contents and named board guards are reference tests,
not general admission rules; CardaLog uses a generic typed rejecting equality.
The earlier four-language approval covered Boolean transitions only.

All four use three public cells, a fresh zero-argument GET-LOCAL-WITNESS
callback returning exact Bytes32 per invocation, persistent hash with taint
preserved, and explicit disclosed writes in source order. Public messages
accept at most 64 UTF-8 bytes and are zero-right-padded to exactly Bytes64;
keys/hashes are exact Bytes32. A private Boolean rejecting guard is permitted;
private control enclosing public writes or early successful returns is refused.
The source checker resolves ordinary typed declarations, not board names,
particular domains, or fixture-specific patterns. A frontend restriction on
publishing raw witness bytes is proposed here; it is not attributed to the
existing CABOL checker. Existing scalar/wider forms retain their own routes.

A real checked CABOL post/wrong-author/clear vertical precedes these adapters.
Each frontend adapter then produces the same typed Privacy_input directly,
with original source spans and identifiers, while keeping its language idioms.
Maps are a later addition gated on N4 native qualification.


#### AdaBasic privacy proposal

```basic
CONTRACT BulletinBoard
TARGET MidnightZkirV1
LEDGER BoardStatus AS BOOLEAN INITIAL FALSE
LEDGER CurrentMessage AS BYTES64 INITIAL ZERO-BYTES64
LEDGER AuthorKey AS BYTES32 INITIAL ZERO-BYTES32
CONST DomainSeparator AS BYTES10 = "bboard:pk:"
VALIDATOR PostMessage
    ARGUMENT PassingMessage AS MESSAGE64
    IF BoardStatus = TRUE THEN
        REJECT "BOARD IS OCCUPIED"
    ELSE
        DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
        DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
        WRITE BoardStatus := TRUE WITH DISCLOSURE
        WRITE CurrentMessage := PassingMessage WITH DISCLOSURE
        WRITE AuthorKey := DerivedKey WITH DISCLOSURE
        RETURN UNIT
    END IF
END VALIDATOR
VALIDATOR ClearMessage
    IF BoardStatus = FALSE THEN
        REJECT "BOARD IS VACANT"
    ELSE
        DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
        DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
        REQUIRE DerivedKey = AuthorKey ELSE REJECT "NOT THE AUTHOR"
        WRITE BoardStatus := FALSE WITH DISCLOSURE
        WRITE CurrentMessage := ZERO-BYTES64 WITH DISCLOSURE
        WRITE AuthorKey := ZERO-BYTES32 WITH DISCLOSURE
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
```


MESSAGE64 is the padded public-input type; entry-local DIM bindings never cross entries. DomainSeparator is an ordinary typed Bytes10 constant.


#### PasCard privacy proposal

```pascal
program PrivacyBulletinBoard;
target MidnightZkirV1;

const BoardDomain = "bboard:pk:";

ledger boardStatus: Boolean := False;
ledger currentMessage: Bytes64 := ZeroBytes64;
ledger authorKey: Bytes32 := ZeroBytes32;

witness secretKey: Bytes32;

circuit post;
params passingMessage: Bytes64;
var derivedKey: Bytes32;
begin
  require(boardStatus = False);
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  MidnightV1.write(boardStatus, True) with disclosure;
  MidnightV1.write(currentMessage, passingMessage) with disclosure;
  MidnightV1.write(authorKey, derivedKey) with disclosure;
  return unit
end;

circuit clear;
var derivedKey: Bytes32;
begin
  require(boardStatus = True);
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require(derivedKey = authorKey);
  MidnightV1.write(boardStatus, False) with disclosure;
  MidnightV1.write(currentMessage, ZeroBytes64) with disclosure;
  MidnightV1.write(authorKey, ZeroBytes32) with disclosure;
  return unit
end.
```


Nominal types, scope and definite assignment remain Pascal rules. Each callback invocation is local to that circuit.


#### Karda privacy proposal

```q
imports:`MidnightV1;

status:MidnightV1.ledgerBoolean[`status;0b];
message:MidnightV1.ledgerBytes64[`message;MidnightV1.zeroBytes64[]];
author:MidnightV1.ledgerBytes32[`author;MidnightV1.zeroBytes32[]];

boardPk:MidnightV1.bytes10["bboard:pk:"];
blankMessage:MidnightV1.zeroBytes64[];
emptyAuthor:MidnightV1.zeroBytes32[];

getWitness:MidnightV1.witnessCallback32[];

post:{[statusNow;proposed]
  require["BB-POST-001";statusNow=0b];
  secret:MidnightV1.fetchWitness[`getWitness];
  key:MidnightV1.persistentHash[`boardPk;`secret];
  w1:MidnightV1.disclosedWrite[`status;1b];
  w2:MidnightV1.disclosedWrite[`message;proposed];
  w3:MidnightV1.disclosedWrite[`author;key];
  MidnightV1.seq3[w1;w2;w3]
};

clear:{[statusNow;stored]
  require["BB-CLEAR-001";statusNow=1b];
  secret:MidnightV1.fetchWitness[`getWitness];
  key:MidnightV1.persistentHash[`boardPk;`secret];
  require["BB-AUTH-001";key=stored];
  w1:MidnightV1.disclosedWrite[`status;0b];
  w2:MidnightV1.disclosedWrite[`message;`blankMessage];
  w3:MidnightV1.disclosedWrite[`author;`emptyAuthor];
  MidnightV1.seq3[w1;w2;w3]
};

postEntry:MidnightV1.entry[`post;post;MidnightV1.params[MidnightV1.ledgerParam[`statusNow;`status];MidnightV1.publicBytes64[`proposed]]];
clearEntry:MidnightV1.entry[`clear;clear;MidnightV1.params[MidnightV1.ledgerParam[`statusNow;`status];MidnightV1.ledgerParam[`stored;`author]]];
MidnightV1.export[`post;postEntry];
MidnightV1.export[`clear;clearEntry];
```


The callback declaration is a descriptor. fetchWitness executes inside each lambda; params explicitly binds ledger and public inputs. seq3 consumes ordered disclosed write actions once.


#### CardaLog privacy proposal

```prolog
:- module(private_bulletin_board, [post_message/1, clear_message/1]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).

% --- Public ledger: all three cells restored ---
:- new_ledger(board_status, boolean, false).
:- new_ledger(current_message, bytes64, zero64).
:- new_ledger(author_key, bytes32, zero32).

% --- Checked zero-arg host callback: declared once, reused across entries ---
:- host_callback('GET-LOCAL-WITNESS', 0, bytes32).

% --- POST entry: pure status guard + typed locals outside the relation ---
:- predicate(post_message/1).
:- argument(post_message/1, 1, boolean, in).
:- determinism(post_message/1, semidet).
:- ledger_argument(post_message/1, 1, board_status).
:- entry_local(post_message/1, passing_message, bytes64, public_input).
:- entry_local(post_message/1, secret_key, bytes32, witness('GET-LOCAL-WITNESS')).
:- entry_local(post_message/1, derived_key, bytes32, derived(persistent_hash("bboard:pk:", secret_key))).
:- write_after_success(post_message/1, board_status, constant(true), once, disclosed).
:- write_after_success(post_message/1, current_message, local(passing_message), once, disclosed).
:- write_after_success(post_message/1, author_key, local(derived_key), once, disclosed).
:- entry(post_message/1, unit).

% --- CLEAR entry: pure status guard + author equality guard + typed locals ---
:- predicate(clear_message/1).
:- argument(clear_message/1, 1, boolean, in).
:- determinism(clear_message/1, semidet).
:- ledger_argument(clear_message/1, 1, board_status).
:- entry_local(clear_message/1, secret_key, bytes32, witness('GET-LOCAL-WITNESS')).
:- entry_local(clear_message/1, derived_key, bytes32, derived(persistent_hash("bboard:pk:", secret_key))).
:- require_after_success(clear_message/1,
     equal(local(derived_key), ledger(author_key)), "BB-AUTH-001").
:- write_after_success(clear_message/1, board_status, constant(false), once, disclosed).
:- write_after_success(clear_message/1, current_message, constant(zero64), once, disclosed).
:- write_after_success(clear_message/1, author_key, constant(zero32), once, disclosed).
:- entry(clear_message/1, unit).

% --- Pure finite relations: ground Boolean facts only, order-independent ---
post_message(false).
clear_message(true).
```


Pure finite relations evaluate against live ledger-bound Boolean arguments. After success, locals fetch and derive in declaration order; require_after_success checks a typed Boolean condition before ordered writes. Failed relations use generic relation-failure diagnostics unless source explicitly declares a code. No predicate name supplies a board-specific code. Set semantics do not duplicate effects.


The reference checks are: initial vacancy and zero cells; successful post with
the declared domain; occupied-post refusal; wrong-author clear refusal with
unchanged public state; correct-author clear resetting all three cells. General
negative checks cover wrong widths/types, missing disclosure, unsupported
callbacks, use before assignment, cross-entry locals, private control of public
effects, and ambiguous/contradictory CardaLog effects. Hash domain contents and
board-specific guard identity are checked only by the reference fixture.


### F4 Expand privacy then native maps

First port the current bulletin-board behavior: local secret witness, domain
separated persistent hash, disclosed message/author commitment, wrong-author
rejection and clear. Use existing hashing/witness runtime implementations.
Make storage, witness visibility and disclosure explicit in each source
language. Validate private dataflow, private control over public effects,
private returns and host callbacks centrally. Witness data must not enter
public artifacts or diagnostic logs.

Next expose only the map subset qualified by N1–N4: bounded typed keys/values,
insert/present-read and existing absent-read behavior. Teach each frontend its
own storage/effect syntax while sharing slot layout, transcript programs and
proof validation. Add language-native bounded operations only when their
compiled proof and resource behavior is established.

Treat arithmetic, dynamic arrays, richer records/ADTs, generic DATA maps and
membership source constructs as subsequent capability slices. PasCard's
truncating `div/mod` and AdaBasic's floor division/mod are different contracts;
both currently use arbitrary-size integers. Midnight's existing `Uint<64>`
admission is narrower. Preserve signedness, width, overflow/zero-divisor
behavior and division semantics, or reject unsupported forms precisely.
Field arithmetic and fixed-width bytes remain separate semantic domains.

## Original dependency plan (historical sequence)

This table and the original next-step paragraph preserve the implementation
order before the current results above; N0–N3, the opt-in C1 portion of N4,
F1–F3, and the privacy portion of F4 have since completed for their stated
slices. Remaining scope is listed in the current boundaries and N4 outcome,
not in these historical sequencing notes.

| Work | Depends on | Can proceed independently |
| --- | --- | --- |
| N0 tool path and baseline | Current handoff/pins | F0 source-language design |
| N1 layout/packing fixes | N0 affected baseline | Rust environment setup |
| N2 Rust E4 | N0 tool path; N1 encoding/layout contract | F0 and interface design |
| N3 M4 | N1/N2 for complete audit evidence | SDK-path controls while Rust work completes |
| N4 M5 | N1–N3 | Scalar family work after F1; no family map promotion yet |
| F1 shared interface | F0; stable scalar native service | Map work in isolated ownership |
| F2 AdaBasic then PasCard | F1 and agreed per-language syntax | Second adapter after the first authentic vertical works |
| F3 Karda then CardaLog | Shared interface proven by F2 | Read-only language design and analysis |
| F4 privacy and maps | Prior frontend vertical; map portion also requires N4 | Privacy slice can proceed before family maps |

The first implementation batch is N0 plus N1. Its concrete output is the
working locked Rust tool path, live map admission baseline, corrected
ledger-cell binding and independent packing/wide-builder controls. In parallel,
prepare F0's complete source examples and the narrow checked-input design.
Then finish E4/M4/M5 and prove the first AdaBasic scalar vertical. Expand scope
only after the preceding real contract works.

Use one author per coherent native/adapter change and isolated worktrees for
concurrent writers. Keep the controller responsible for shared interface
choices and serial integration. Luna can handle artifact copying, fixed-format
fixtures, documentation and bounded changes with explicit semantic expectations.
Astra can independently review admission, transcript binding, privacy and
language adapter boundaries. Keep authors through fixes and record the actual
reviewer; older GLM/provider ladders are not current requirements.

Run focused checks for each changed behavior. Existing targets include
`test-midnight-product-ocaml`, `test-midnight-product-schema`,
`test-midnight-product-node`, `test-midnight-unlowered-guard`,
`test-midnight-cli-tokens`, `test-property-midnight`, and the affected frontend's
`test-adabasic`, `test-pascard`, `test-karda` or `test-cardalog`.
`test/test_midnight.exe` has the transcript/replay groups. Add small documented
Make targets for the new Rust/map/family Midnight checks rather than hiding
commands in agent scripts. Prefer `nix develop -c make <target>`, bounded builds
with Dune `-j 1`, sequential OUnit, and explicit compiler/proof timeouts.

Run broad relevant gates once on an integrated candidate at a promotion or
shared semantic boundary. Independent review focuses on changed semantics and
negative controls. Reuse unchanged evidence; documentation-only updates do not
run compiler suites. Keep `USAGE.md` current as real CLI/runtime routes land,
and update this handoff and affected status rows with exact supported subsets.

The user subsequently authorized implementation and driving the concurrent
workflow, and approved the Boolean and privacy source forms. That authorization
covers the compiler/runtime slices recorded here. New chain deployments remain
separate actions; none have been submitted by this implementation workflow.

## Version research and later optimization

MinoCrab is a separate experimental Rust eDSL with direct ZKIR output. Its
[current manifest](https://github.com/sig-net/minocrab/blob/main/Cargo.toml)
selects ledger-v9 and ZKIR-v3, unlike CABOL's deployed ledger-v8/IR2.0 route.
Use it for a bounded later comparison of one identical statement under
compatible, pinned versions. Check transcript, ABI, proof and state semantics
before considering adoption. It is not a dependency of native completion or
family support. [Minokawa hosts Compact](https://github.com/LFDT-Minokawa/compact);
the [September research](critical-review/midnight-worktree-reconciliation-2026-10-13/references/zcode-2026-09-16/MIDNIGHT_FINDINGS.md)
remains dated context.

A ledger/ZKIR retarget is its own compatibility milestone: recapture conventions,
regenerate keys/packages, rerun positive/rejection/verify-mode checks, and keep
existing deployed-source pins intact. Select it from concrete runtime/tool
requirements rather than bundling it into the first family adapter.

Optimization follows instrumentation and comparable measurements. Record circuit
constraints/rows, the proving parameter and ledger/VM gas under the pinned cost
model. Cardano execution CPU/memory units remain Cardano metrics. Compiler
latency, proof latency and wallet synchronization are separate measurements.
Benchmark the same statement, data, pins and warmed state, then validate the
hypothesis against a second measurement. Do not use MinoCrab's published
numbers as CABOL evidence.

## Implementation anchors

- [Native product admission and compile](../src/midnight_product_commands.ml),
  [native lifecycle](../src/midnight/direct_lifecycle.mli),
  [current Midnight IR](../src/midnight/midnight_ir.mli) and
  [direct planner](../src/midnight/direct_zkir_plan.ml).
- [Replay validation and bound ledger cell](../src/midnight/backend.ml),
  [OCaml transcript encoder](../src/midnight/transcript_repr.ml),
  [strict Rust proof adapter](../src/midnight_audit/proof_adapter/src/lib.rs),
  [its pinned dependencies](../src/midnight_audit/proof_adapter/Cargo.toml),
  [existing map replay fixture](../test/golden/midnight/map_read_js/replay.valid.json)
  and [Midnight tests](../test/test_midnight.ml).
- [AdaBasic core](../src/adabasic/basic_core.mli),
  [PasCard core](../src/pascard/pascore.mli),
  [Karda compile route](../src/karda/surface.ml),
  [CardaLog compile route](../src/cardalog/cardalog_main.ml),
  [family semantic decisions](language-family/dossier/01-CONTEXT-DECISIONS-AND-PROVENANCE.md)
  and [current family readiness](language-family/LANGUAGE-READINESS.md).

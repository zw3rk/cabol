# WORK ORDER — Blaster B-T0-R3 origin-bound CEK worklist prefix

**Issued:** 2026-08-10

**Manager-owned lane:**
`/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3`

**Branch:** `blaster/bank09-prefix-trace-r3-20260810`

**Frozen base:**
`75edfa6f57a205caa20293b3fea91bdfcaf7cb93`

**Implementation worker:** `gpt-5.6-luna`, `impl`, `high`, through the bounded
model-fleet Codex adapter. The Copilot adapter remains authoritatively blocked
by monthly quota and must not be retried in this lane.

**Classification scope:** diagnostic B-T0 only. No semantic counter may change.

## 1. Mission and claim boundary

Implement from scratch the corrected Fable B-prime observation architecture
for the real specialized CEK dispatcher, then qualify it with compiled Lean
fixtures and a strict Python consumer. Do not copy, cherry-pick, repair in
place, or mechanically port any rejected R2 implementation. The R2 worktree is
forensic evidence only.

The eventual exact bank-09 run must stop honestly at:

```text
cabolRunDataListOpResidual 9776 <exact stack> 2 <symbolic input list>
```

This work order covers implementation and source/fixture/publication
qualification through S4. It does **not** authorize the exact bank-09 S5
replay. The manager freezes and launches S5 separately only after S1-S4 and a
fresh Sol-xhigh review pass.

Freeze these claims:

- `productClosed = 24/24`;
- residual Universal Lift = `6/7`;
- bank-09 Universal Lift = `trusted-digest-only`;
- bank-09 free leaf = `hard-deferred-by-proof`;
- Wave-9/H1 = `DEFERRED`, not falsified;
- B-T0 = not accepted at dispatch;
- B-C1 = incomplete;
- symbolic CEK = not started; and
- `.prop`/`.exec` bridge = absent.

No timeout, compiler error, invalid generated Lean, cap crossing, missing
artifact, or implementation defect is falsification. T0 can only become
`PASS-DIAGNOSTIC`, `FAIL-IMPLEMENTATION`, or `DEFERRED-MEASUREMENT` after work
begins. It cannot prove H1 or change the 24/24 or 6/7 counters.

## 2. Read before editing

Read completely:

- `AGENTS.md` / `CLAUDE.md`;
- `lode/GOAL-PROMPT-BANK09-T0-R3-B-PRIME-2026-08-10.md`;
- `lode/FABLE5-BANK09-T0-PREFIX-EMITTER-RESPONSE-2026-08-10.md`;
- `lode/FABLE5-BANK09-T0-R3-VERIFICATION-2026-08-10.md`;
- `lode/critical-review/bank09-cek-trace-2026-08-09/README.md`;
- `scripts/blaster_prep_cek.patch`;
- `scripts/test_blaster_prep_cek_patch.sh`;
- `scripts/run_blaster_manifest.sh` and
  `scripts/test_blaster_manifest_runner.sh`;
- the current versions of all nine ACL paths below; and
- the complete rejected R2 diff and raw model responses, read-only, only as a
  defect catalogue.

The verified goal and verification packet override illustrative code in the
archived Fable response.

Before editing, independently report:

```bash
git rev-parse HEAD
git branch --show-current
git status --short --branch
```

Stop if HEAD/branch differ from the frozen values or if tracked dirt exists.
Do not touch manager-owned `.glm-wo/` files.

## 3. Exact ACL

The only Luna-writable tracked paths are:

1. `Makefile`
2. `scripts/run_blaster_manifest.sh`
3. `scripts/test_blaster_manifest_runner.sh`
4. `scripts/blaster_cek_prefix_overlay.py`
5. `scripts/validate_blaster_cek_prefix_trace.py`
6. `scripts/test_blaster_cek_prefix_trace.sh`
7. `scripts/run_blaster_bank09_prefix_trace.sh`
8. `scripts/cabol_prefix_obs.lean.fragment`
9. `scripts/cabol_prefix_selftest.lean.fragment`

Everything else is read-only. In particular, Luna must not edit `.glm-wo/`,
`lode/`, evidence/status registries, generated products, dependency sources,
frontends, existing CEK fragments, or the controller worktree. If a tenth path
is genuinely required, stop and explain why; do not broaden the ACL.

## 4. Current-base verified source contract

The manager revalidated the following at the frozen base. Treat these exact
locations as the overlay contract and fail closed on drift.

### 4.1 Immutable source and toolchain facts

- `scripts/blaster_prep_cek.patch` SHA-256:
  `f3a8d7905b5789c27555935de2fefc2755bcb283c4ecd1f8315055645dcd5b97`.
- Lean toolchain: `leanprover/lean4:v4.24.0`.
- Lean `BinderInfo`: `BEq`, `Repr`, and `Hashable` exist; its `Hashable`
  instance is in `Lean/Expr.lean:102`.
- `IO.FS.Mode.writeNew` exists in `Init/System/IO.lean:609` and is used by
  Lake for exclusive creation.
- `IO.Ref.modifyGet` is available.
- The preserved bank-09 body contains zero `.mdata`, but the live serializer
  must reject `.mdata` and record a complete constructor census.

### 4.2 Dispatcher and declaration seam

- `cabolCekAction`: patch `531-534`.
- unsupported fallback throw/dead code: `543-548`; remove the unreachable
  `.done`, record typed failure before the throw.
- selected-error helper: `550-551`.
- terminal/fuel/step split: `554-570`; line `562` must distinguish exact Halt
  and exact terminal Error; line `564` is fuel exhaustion.
- worklist dispatcher: `572-596` with pinned LIFO order and exact
  `cabolMkStateIte condition onTrue onFalse` result construction at `590-591`.
- root `lambdaTelescope`: `1387`;
- root open result: `1388`;
- `mkLambdaFVars xs result`: `1389`;
- closed optimized expression returned: `1393-1394` and received by
  `preprocessImp` at the checked declaration seam.

### 4.3 Exact nested call graph

The complete route is:

```text
cabolRunCek
  -> cabolRunCekStep
  -> cabolRunReturn
  -> cabolRunRightApplication / cabolRunLeftApplication
  -> cabolApplyBuiltinValue
  -> cabolEvalBuiltinAndRun
  -> cabolEvalBuiltinArgsAndRun
  -> cabolRunUnConstrData / cabolRunDataProject
  -> exactly five nested cabolRunCek calls
```

The exact five nested calls are at patch lines `1109`, `1146`, `1151`, `1156`,
and `1161`. `scripts/test_blaster_prep_cek_patch.sh:40` already guards the
count.

Thread `obs : ObsCtx` through this minimal signature set:

- `cabolUnsupportedFallback`;
- `cabolRunCekStep`;
- `cabolRunEval`;
- `cabolLookupVar`;
- `cabolRunReturn`;
- `cabolRunForceFrame`;
- `cabolRunRightApplication`;
- `cabolRunLeftApplication`;
- `cabolApplyBuiltinValue`;
- `cabolRunConstructorArgument`;
- `cabolRunCaseScrutinee`;
- `cabolRunConstantCase`;
- `cabolEvalBuiltinAndRun`;
- `cabolEvalBuiltinArgsAndRun`;
- `cabolRunUnConstrData`; and
- `cabolRunDataProject`.

### 4.4 Stop and failure producer table

- Every `cabolSelectedError` call other than line `564` retains its exact
  existing reason and becomes `selectedError`. The current-base call-site
  census is: `636`, `698-700`, `715`, `731`, `760-767`, `784-796`,
  `835-943`, `1070-1078`, `1102`, `1120-1140`, `1195-1214`, `1262-1320`,
  `1335-1338`, `1357`, and `1376`. Re-run the census after overlay generation
  and fail closed if any original producer is missing or any new producer is
  unclassified.
- Direct semantic Error producer names are frozen exactly:

  | Patch line | `semanticError site` Name |
  |---:|---|
  | 801 | `PlutusCore.UPLC.PreProcess.cabolRunConstantCase.falseBranchMissing` |
  | 805 | `PlutusCore.UPLC.PreProcess.cabolRunConstantCase.trueBranchMissing` |
  | 829 | `PlutusCore.UPLC.PreProcess.cabolEvalBuiltinArgsAndRun.ifThenElseNonBoolean` |
  | 1354 | `PlutusCore.UPLC.PreProcess.cabolRunDataListOp.emptyHeadOrTail` |
  | 1373 | `PlutusCore.UPLC.PreProcess.cabolRunPairDataListOp.emptyHeadOrTail` |

  These are provenance Names, not invented reason strings; line `829` still
  carries no source quotation.
- Residual/suspension producer mappings are frozen exactly:

  | Patch line | Tag |
  |---:|---|
  | 1081 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunBlake2b224Residual remaining` |
  | 1084 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunSerializeDataResidual remaining` |
  | 1088 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunVerifyEd25519SignatureResidual remaining` |
  | 1115 | `structuralSuspension PlutusCore.UPLC.PreProcess.cabolRunUnConstrData.unknown PlutusCore.UPLC.PreProcess.cabolDataCaseState remaining` |
  | 1180 | `structuralSuspension PlutusCore.UPLC.PreProcess.cabolRunDataProject.unknown PlutusCore.UPLC.PreProcess.cabolDataCaseState remaining` |
  | 1230 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunChooseDataResidual remaining` |
  | 1239 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunChooseDataListResidual remaining` |
  | 1248 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunChoosePairDataListResidual remaining` |
  | 1257 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunChooseConstListResidual remaining` |
  | 1339 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunConstListOpResidual remaining` |
  | 1358 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunDataListOpResidual remaining` |
  | 1377 | `residualHelper PlutusCore.UPLC.PreProcess.cabolRunPairDataListOpResidual remaining` |
- The two `cabolDataCaseState` results at `1115` and `1180` are structural
  suspensions, not terminals.
- `cabolLookupVar` throws at `643` and `653`; record typed operational failure
  before rethrow using the exact public mappings below.
- `cabolUnsupportedFallback` throws at `545`; record typed operational failure
  before rethrow using the exact public mapping below and remove the unreachable
  lines `546-548`.

  | Patch line | exact `CabolOpFailure.site` Name | exact `message` expression |
  |---:|---|---|
  | 545 | `PlutusCore.UPLC.PreProcess.cabolUnsupportedFallback` | `s!"unsupported specialized CEK state at remaining={remaining}: {sigma}"` |
  | 643 | `PlutusCore.UPLC.PreProcess.cabolLookupVar.unboundVariable` | `s!"[cabol-prep-cek] selected CEK error reason=unbound variable name={name}"` |
  | 653 | `PlutusCore.UPLC.PreProcess.cabolLookupVar.unknownEnvironment` | `s!"[cabol-prep-cek] selected CEK error reason=unknown environment name={name} env={env}"` |

  The message is the exact string passed to the existing `throwError`; capture
  it once, store that same value in `CabolOpFailure`, then rethrow with it. Do
  not prefix, normalize, redact, or reconstruct it in Python. Any fourth typed
  operational-failure producer, different site Name, or different message
  template is source drift and aborts S2 before compilation.

Operational failure is never `.done`. On failure discard the in-flight prefix,
exclusive-write a typed private raw-failure payload from the top-level catch,
and rethrow. No final prefix artifact may exist.

### 4.5 Source-rewrite compatibility

`scripts/run_blaster_manifest.sh` currently has:

- specialized CEK patch application at `651-687`;
- legacy list rewrite at `737-867`;
- old log-trace rewrite at `869+`; and
- the general patch/reuse guard at `9448-9461`.

Prefix mode must explicitly reject combination with either the legacy-list
rewrite or old CEK log-trace rewrite. Do not compose or reorder them. Default
and old log-only modes remain byte/behavior compatible when prefix mode is
absent.

Freeze these public runner interfaces; do not rename or infer alternatives:

- `BLASTER_LAKE_PREP_CEK_PREFIX=1` activates R3 and requires
  `BLASTER_LAKE_PREP_CEK=1` plus `BLASTER_LAKE_REUSE=0`;
- `BLASTER_CEK_PREFIX_OUTPUT_ROOT` is the required manager-supplied absolute
  **per-invocation leaf** beneath which all private and published paths are
  resolved. In this lane it must be one of the exact S3 row values frozen in
  §9 and must be strictly below
  `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/output/`;
  the common parent itself is never an invocation output root;
- `BLASTER_CEK_PREFIX_RAW_PATH` is the required manager-supplied private
  success-payload path relative to that root, exactly `raw/success.sexpr`;
- `BLASTER_CEK_PREFIX_FAILURE_RAW_PATH` is the required distinct private
  failure-payload path relative to that root, exactly `raw/failure.sexpr`; and
- `BLASTER_CEK_PREFIX_ARTIFACT_PATH`,
  `BLASTER_CEK_PREFIX_RECEIPT_PATH`, and
  `BLASTER_CEK_PREFIX_FAILURE_RECEIPT_PATH` are exactly
  `artifact/cabol-cek-prefix-v1.json`,
  `receipt/cabol-cek-prefix-v1.receipt.json`, and
  `receipt/cabol-cek-prefix-failure-v1.receipt.json` relative to that root; and
- `BLASTER_CEK_PREFIX_INVOCATION_ID` is a required nonempty ASCII identifier
  matching `[a-z0-9][a-z0-9-]{0,63}` and is copied live into success/failure
  origin and receipts; and
- both raw paths must be absent, relative to the manager-supplied output root,
  and opened exclusively. They may not alias.

The runner derives and exports, rather than accepts as claims,
`BLASTER_CEK_PREFIX_PIN_PLUTUSCORE`, `BLASTER_CEK_PREFIX_PIN_BLASTER`,
`BLASTER_CEK_PREFIX_PIN_CARDANO_LEDGER_API`,
`BLASTER_CEK_PREFIX_PIN_LEAN`, `BLASTER_CEK_PREFIX_PIN_WORKSPACE_SNAPSHOT`, and
`BLASTER_CEK_PREFIX_RUNNER_ID` from the frozen package HEADs, exact
`lean-toolchain` contents, complete immutable workspace snapshot, and current
runner file identity before generated Lean starts. Missing/unresolvable values
reject; Lean reads these exact values into `Origin.pins`/`runnerIdentity`, and
Python may only validate them against the frozen manager oracle, manifest, and
snapshot, never insert them.

The representations/algorithms are exact:

- each source pin is lowercase 40-hex stdout of
  `git -C <live-package-dir> rev-parse HEAD`, with one trailing LF removed, and
  must equal the corresponding live `lake-manifest.json` revision;
- the Lean pin is the one UTF-8 line in the live `lean-toolchain`, with a single
  trailing LF or CRLF removed and no other normalization; and
- the workspace-snapshot pin is
  `sha256:578a14c4b4a4d43fe643e35408f50ee1a4ffd06cbf8b85ccd8bc11fcd23f389a:161765359:3440`.
  Its final two decimal fields are total regular-file bytes and total entries;
  the snapshot contains 3,101 regular files, 339 directories, and zero
  symlinks; and
- runner identity is `sha256:<lowercase-64-hex>:<decimal-byte-count>`, where the
  digest and count cover the exact current bytes of
  `scripts/run_blaster_manifest.sh` opened once immediately before dispatch.
  Use the platform SHA-256 utility already selected by the runner; Python
  independently reopens and rechecks the same bytes. The pre-edit identity is
  `sha256:2d5ee9b34d2884aeff928cbdf08c0bf575235b3801f6278e463cc6f3a21c7f96:431120`;
  the post-edit value is intentionally derived, not frozen to that digest.

`Origin.pins` and `RawFailure.pins` are not open-ended arrays. They contain
exactly these five entries in this order, with no duplicate or extra component:

| Index | exact `Pin.component` Name | exact `revision` source |
|---:|---|---|
| 0 | `CabolPrefixOrigin.PlutusCore` | `BLASTER_CEK_PREFIX_PIN_PLUTUSCORE` |
| 1 | `CabolPrefixOrigin.Blaster` | `BLASTER_CEK_PREFIX_PIN_BLASTER` |
| 2 | `CabolPrefixOrigin.CardanoLedgerApi` | `BLASTER_CEK_PREFIX_PIN_CARDANO_LEDGER_API` |
| 3 | `CabolPrefixOrigin.LeanToolchain` | `BLASTER_CEK_PREFIX_PIN_LEAN` |
| 4 | `CabolPrefixOrigin.WorkspaceSnapshot` | `BLASTER_CEK_PREFIX_PIN_WORKSPACE_SNAPSHOT` |

The immutable snapshot digest is recomputed over the frozen workspace before
every charged-slot reservation, not merely once at S0. Enumerate every entry
beneath the root except any entry whose relative path contains a component
exactly `.git`; reject every file type except directory, regular file, and
symbolic link. Sort relative POSIX-path **bytes** by unsigned bytewise order.
Initialize SHA-256 with `CABOL-R3-SNAPSHOT` followed by one NUL byte. For every
entry append: one ASCII kind byte (`D`, `F`, or `L`), the path-byte length as an
unsigned 8-byte big-endian integer, and the path bytes. For a regular file then
append its byte length as unsigned 8-byte big-endian followed by its exact bytes.
For a symlink append its target-byte length in the same encoding followed by the
exact `readlink` bytes. Directories have no payload. Count every enumerated
entry and all regular-file payload bytes. Require the digest, counts, source
HEADs, `lake-manifest.json`, and `lean-toolchain` values frozen here before a
ledger record may be reserved. The frozen snapshot currently contains no
symlink, so any later symlink also fails the frozen count even though the format
defines its hashing.

Add exactly one `patch_prep_cek_prefix()` in
`scripts/run_blaster_manifest.sh`. It invokes
`scripts/blaster_cek_prefix_overlay.py` once, after `patch_prep_cek` and before
`patch_prep_cek_legacy_list_cases` / `patch_prep_cek_trace`, in both
`build_in_project` and `build_in_shared_workspace`. The overlay must perform
ordered, single-match anchored insertions and reject missing/duplicate anchors.
Add prefix mode to the source-patching reuse guard at current line `9457`.

Before any Lake/update/build dispatch, the runner must reject with exit `2`
and these stable diagnostics:

- prefix without base CEK: `BLASTER_LAKE_PREP_CEK_PREFIX requires BLASTER_LAKE_PREP_CEK=1`;
- prefix plus legacy: `BLASTER_LAKE_PREP_CEK_PREFIX is incompatible with BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES`;
- prefix plus old trace: `BLASTER_LAKE_PREP_CEK_PREFIX is incompatible with BLASTER_LAKE_PREP_CEK_TRACE`;
- missing/aliasing/unsafe raw paths: `invalid BLASTER CEK prefix raw paths`; and
- prefix with reuse: the existing `Blaster source patching requires
  BLASTER_LAKE_REUSE=0` diagnostic.

When prefix mode is absent, dry-run output, patch order, generated source, and
subprocess list must be byte-for-byte unchanged. Prefix dry-run validates mode
arguments but performs no source edit and opens no raw path. The exact runner
tests are: default and old log-only outputs equal their recorded pre-edit
goldens; prefix-only reports one prefix patch between base CEK and old rewrites;
each forbidden pair exits `2` before fake Lake records a subprocess; missing,
absolute, parent, symlink, directory, pre-existing, and aliased raw paths reject.

The immutable pre-edit compatibility fixture is manager-owned at
`.glm-wo/bank09-t0-r3/compat-project/manifest.json` (103 bytes, SHA-256
`8c9a28a835e646bb4e982e75e8fc3099d240caad444852214522d3609d1e8ce1`).
Capture combined output in order for these exact commands:

```text
scripts/run_blaster_manifest.sh --dry-run .glm-wo/bank09-t0-r3/compat-project CabolBlaster.Diagnostics
BLASTER_LAKE_PREP_CEK=1 BLASTER_LAKE_PREP_CEK_TRACE=1 scripts/run_blaster_manifest.sh --dry-run .glm-wo/bank09-t0-r3/compat-project CabolBlaster.Diagnostics
```

Remove only ANSI SGR byte sequences matching `ESC '[' [0-9;]* 'm'`; make no
other whitespace/path normalization. Compare the resulting bytes to the
manager-owned goldens `.glm-wo/bank09-t0-r3/default-dry-run.golden` and
`.glm-wo/bank09-t0-r3/old-log-dry-run.golden`. Each is exactly 173 bytes with
SHA-256
`773146f03decd64f2ff26f13166581cb9609dd35171a2f2b0b5f782359cd0f71`.
The test first rechecks these frozen digests, and no implementation worker may
edit the fixture or goldens.

## 5. Mandatory B-prime architecture

### 5.1 Frozen generated-Lean data contract

The observation fragment must define this exact API with these constructors,
field names, and `List`/`Array` choices. No representation substitution or
semantic field addition/deletion/merge is authorized.

```lean
namespace CabolPrefixObs
open Lean

abbrev ExprId := Nat

inductive PLevel where
  | zero | succ (l : PLevel) | max (a b : PLevel)
  | imax (a b : PLevel) | param (name : Name)
  deriving BEq, Hashable, Repr

inductive PNode where
  | sort (level : PLevel)
  | const (name : Name) (levels : List PLevel)
  | app (fn arg : ExprId)
  | lam (type body : ExprId) (info : BinderInfo)
  | forallE (type body : ExprId) (info : BinderInfo)
  | letE (type value body : ExprId) (nondep : Bool)
  | bvar (index : Nat)
  | fvarIdx (position : Nat)
  | litNat (value : Nat)
  | litStr (value : String)
  | proj (structName : Name) (index : Nat) (expr : ExprId)
  deriving BEq, Hashable, Repr

structure BinderEntry where
  position : Nat
  binderInfo : BinderInfo
  typeRoot : ExprId
  deriving Repr

structure TypedRoot where
  exprRoot : ExprId
  typeRoot : ExprId
  deriving Repr

inductive CabolStopTag where
  | halt
  | terminalError
  | selectedError (reason : String)
  | fuelExhausted
  | semanticError (site : Name)
  | residualHelper (helper : Name) (remaining : Nat)
  | structuralSuspension (site kind : Name) (remaining : Nat)
  deriving BEq, Repr

inductive DoneShape where
  | haltShaped | errorShaped
  | residualApp (helper : Name) (remaining : Nat)
  | structuralState (kind : Name)
  | unsupported
  deriving BEq, Repr

inductive PEvent where
  | next (remaining : Nat) (state : TypedRoot)
  | branch (condition : TypedRoot)
  | join (condition onTrue onFalse joined : TypedRoot)
  | done (result : TypedRoot) (tag : CabolStopTag) (shape : DoneShape)
  | nested (childIndex : Nat)
  deriving Repr

structure ConstructorCount where
  constructor : Name
  count : Nat
  deriving Repr

structure CabolPrefix where
  requestedFuel : Nat
  binders : Array BinderEntry
  nodes : Array PNode
  events : Array PEvent
  children : Array CabolPrefix
  finalOpenRoot : TypedRoot
  constructors : Array ConstructorCount
  deriving Repr

structure CabolOpFailure where
  site : Name
  message : String
  deriving Repr

structure ObsCtx where
  childRuns : IO.Ref (Array CabolPrefix)
  failure : IO.Ref (Option CabolOpFailure)

structure Pin where
  component : Name
  revision : String
  deriving Repr

structure Origin where
  declaration : Name
  declarationType : ExprId
  requestedFuel : Nat
  pins : Array Pin
  runnerIdentity : String
  invocationId : String
  deriving Repr

structure IdentityBundle where
  openRoot : TypedRoot
  closedRoot : TypedRoot
  submittedRoot : TypedRoot
  installedRoot : TypedRoot
  telescope : Array BinderEntry
  deriving Repr

structure RawSuccess where
  schema : String                 -- exactly "cabol-cek-prefix-v1"
  origin : Origin
  prefix : CabolPrefix
  identity : IdentityBundle
  installedDeclarationKind : String -- live ConstantInfo constructor; require "defn"
  installedSafety : String          -- live DefinitionSafety; require "safe"
  complete : Bool                 -- validator requires false
  newValidOrFalsifiedClaim : Bool -- validator requires false
  deriving Repr

structure RawFailure where
  schema : String                 -- exactly "cabol-cek-prefix-failure-v1"
  originDeclaration : Name
  requestedFuel : Nat
  pins : Array Pin
  runnerIdentity : String
  invocationId : String
  failure : CabolOpFailure
  deriving Repr

/-- Test-only typed structural mutation, applied after the real dispatcher and
    before raw encoding. Production always uses `.none`. -/
inductive CabolFixtureFault where
  | none | reverseFirstJoin | omitFirstBranchSuccessor
  | dropFirstChild | reorderFirstChildGrandchild | mismatchFirstTagShape
  | changeFirstResidual | addUnreachableNode
  deriving BEq, Repr

/-- Test-only typed whole-success mutation for identity negatives. -/
inductive CabolSuccessFault where
  | none | changeAbstraction | changeSubmittedInstalled
  | reorderPins | changeWorkspacePin | changeRunner | changeInvocation
  | changeOriginFuelOnly | changeBothSuccessFuel
  | changeDeclKind | changeDeclSafety | markComplete | claimValidity
  deriving BEq, Repr

/-- Test-only typed raw-record mutation. No text/byte editing is permitted. -/
inductive CabolRawEmitFault where
  | none | duplicateNodePayloadDifferentId | aliasUnequalNodePayload
  | forwardNodeReference | danglingNodeReference | unsortConstructorCensus
  | truncate | trailingAtom
  deriving BEq, Repr

/-- Test-only typed whole-failure mutation. Production always uses `.none`. -/
inductive CabolFailureFault where
  | none | changeSite | changeMessage | changeOriginDeclaration
  | changeRequestedFuel
  deriving BEq, Repr
end CabolPrefixObs
```

`DoneShape.unsupported` exists only so the live classifier can fail closed with
a typed diagnostic; it is never accepted in a success payload. `fuelExhausted`
has no producer-local requested-fuel field: `CabolPrefix.requestedFuel` is
authoritative. `DoneShape.structuralState` deliberately carries only the kind:
the two live `cabolDataCaseState` expressions contain no fuel. Their producer
tag independently carries `.structuralSuspension site kind remaining`; shape/tag
validation compares the tag's `kind` with the shape kind and verifies remaining only against the producer/event
context, never inventing it inside `classifyDone Expr`.

Freeze the internal serializer API as:

```lean
abbrev NodeHasher := CabolPrefixObs.PNode → UInt64

structure CabolPrefixObs.SerState where
  binders : Array CabolPrefixObs.BinderEntry
  fvarPositions : Std.HashMap FVarId Nat
  nodes : Array CabolPrefixObs.PNode
  buckets : Std.HashMap UInt64 (Array CabolPrefixObs.ExprId)
  constructors : Std.HashMap Name Nat
  hasher : NodeHasher

CabolPrefixObs.ObsCtx.new : BaseIO CabolPrefixObs.ObsCtx
CabolPrefixObs.SerState.init
  (locals : Array FVarId) (hasher : NodeHasher) : TermElabM SerState
CabolPrefixObs.SerState.internExpr
  (state : SerState) (expr : Expr) (depth : Nat)
  (allowedFVarsExclusive : Nat) : TermElabM (ExprId × SerState)
CabolPrefixObs.SerState.internTypedRoot
  (state : SerState) (expr : Expr)
  (allowedFVarsExclusive : Nat) : TermElabM (TypedRoot × SerState)
CabolPrefixObs.classifyDone : Expr → TermElabM DoneShape
CabolPrefixObs.applyFixtureFault :
  CabolFixtureFault → CabolPrefix → Except String CabolPrefix
CabolPrefixObs.applySuccessFault :
  CabolSuccessFault → RawSuccess → Except String RawSuccess
CabolPrefixObs.writeRawSuccessExclusive : System.FilePath → RawSuccess → IO Unit
CabolPrefixObs.writeRawFailureExclusive : System.FilePath → RawFailure → IO Unit
CabolPrefixObs.writeRawSuccessFixture :
  System.FilePath → RawSuccess → CabolRawEmitFault → IO Unit
```

`SerState.init` first freezes every non-let local `FVarId` and its position, but
serializes binder entry `i` using `allowedFVarsExclusive = i`; an fvar mapped to
position `>= i` raises exactly `CABOL_PREFIX_ERR_BINDER_FORWARD_REF`. Event and
identity roots use `allowedFVarsExclusive = binders.size`. A local let raises
`CABOL_PREFIX_ERR_LOCAL_LET` before its value/type is serialized. Production
uses the ordinary structural hasher; the fixture supplies a constant hasher to
exercise collision rechecks. Every bucket candidate is compared by exact
`PNode` equality before reuse.

`constructors` is never iterated directly into public bytes. At prefix
finalization, convert every map entry to `ConstructorCount`, encode its `Name`
with the exact raw `Name` grammar in §6, sort by those encoded Name bytes using
unsigned lexicographic byte order, reject duplicate Names, and only then store
the resulting array in `CabolPrefix.constructors`. Lean raw emission preserves
that array order. Python independently requires strict increasing encoded-Name
order and recomputes every count from the prefix node tables; any mismatch is
`CABOL_PREFIX_ERR_CONSTRUCTOR_CENSUS`. Thus `HashMap` iteration order never
crosses the raw/public boundary.

The census meaning is also exact: count each newly appended distinct `PNode`
record once, never cache hits or root references. The eleven public Names are
`CabolPrefixNode.sort`, `CabolPrefixNode.const`, `CabolPrefixNode.app`,
`CabolPrefixNode.lam`, `CabolPrefixNode.forallE`, `CabolPrefixNode.bvar`,
`CabolPrefixNode.letE`, `CabolPrefixNode.fvarIdx`, `CabolPrefixNode.litNat`,
`CabolPrefixNode.litStr`, and `CabolPrefixNode.proj`, mapped one-to-one to the
same-named `PNode` constructor. Emit only nonzero entries. Python derives the
same eleven counts from the emitted node records, requires no unknown/zero entry,
and applies the bytewise Name order above.

The private raw grammar is fully frozen here. Let `A(bytes)` be decimal byte
length, `:`, exactly that many UTF-8 bytes, then `,`. Let
`L(tag; x...) = (` + `A(tag)` + each encoded `x` + `)`. There is no whitespace,
alternate integer form, escaping, or trailing data. Let
`F(name,x) = L("field"; A(name), x)`. Structures use the exact keyed fields
below in exact order; missing, duplicate, reordered, or unknown fields reject.
Inductive constructors are positional and reject a wrong arity/tag.

Lexical and container productions:

```text
Nat(n)       = A(canonical ASCII decimal n)  # 0 only as "0"; no leading zero
Bool(true)   = A("true")
Bool(false)  = A("false")
String(s)    = A(UTF-8 bytes of s)
Array[X](xs) = L("array"; Nat(length xs), X(xs[0]), ..., X(xs[n-1]))
Option[X](none)   = L("none")
Option[X](some x) = L("some"; X(x))
BinderInfo(default)        = L("default")
BinderInfo(implicit)       = L("implicit")
BinderInfo(strictImplicit) = L("strictImplicit")
BinderInfo(instImplicit)   = L("instImplicit")
Name(anonymous) = L("anon")
Name(str p s)   = L("str"; Name(p), String(s))
Name(num p n)   = L("num"; Name(p), Nat(n))
Id(i)           = Nat(i)
```

Levels and nodes:

```text
Level(zero)      = L("zero")
Level(succ l)    = L("succ"; Level(l))
Level(max a b)   = L("max"; Level(a), Level(b))
Level(imax a b)  = L("imax"; Level(a), Level(b))
Level(param n)   = L("param"; Name(n))
Node(sort l)     = L("sort"; Level(l))
Node(const n ls) = L("const"; Name(n), Array[Level](ls))
Node(app f a)    = L("app"; Id(f), Id(a))
Node(lam t b i)  = L("lam"; Id(t), Id(b), BinderInfo(i))
Node(forallE t b i) = L("forallE"; Id(t), Id(b), BinderInfo(i))
Node(letE t v b d)  = L("letE"; Id(t), Id(v), Id(b), Bool(d))
Node(bvar i)     = L("bvar"; Nat(i))
Node(fvarIdx i)  = L("fvarIdx"; Nat(i))
Node(litNat n)   = L("litNat"; Nat(n))
Node(litStr s)   = L("litStr"; String(s))
Node(proj n i e) = L("proj"; Name(n), Nat(i), Id(e))
NodeRecord(i,n)  = L("NodeRecord"; F("id",Id(i)), F("payload",Node(n)))
```

Stop, shape, and event constructors:

```text
Stop(halt) = L("halt")
Stop(terminalError) = L("terminalError")
Stop(selectedError r) = L("selectedError"; String(r))
Stop(fuelExhausted) = L("fuelExhausted")
Stop(semanticError s) = L("semanticError"; Name(s))
Stop(residualHelper h n) = L("residualHelper"; Name(h), Nat(n))
Stop(structuralSuspension s k n) =
  L("structuralSuspension"; Name(s), Name(k), Nat(n))
Shape(haltShaped) = L("haltShaped")
Shape(errorShaped) = L("errorShaped")
Shape(residualApp h n) = L("residualApp"; Name(h), Nat(n))
Shape(structuralState k) = L("structuralState"; Name(k))
Shape(unsupported) = L("unsupported")
Typed(e,t) = L("TypedRoot"; F("exprRoot",Id(e)), F("typeRoot",Id(t)))
Event(next n s) = L("next"; Nat(n), Typed(s))
Event(branch c) = L("branch"; Typed(c))
Event(join c t f j) = L("join"; Typed(c), Typed(t), Typed(f), Typed(j))
Event(done r t s) = L("done"; Typed(r), Stop(t), Shape(s))
Event(nested i) = L("nested"; Nat(i))
```

Structures and top-level productions:

```text
BinderEntry(p,b,t) = L("BinderEntry";
  F("position",Nat(p)), F("binderInfo",BinderInfo(b)), F("typeRoot",Id(t)))
ConstructorCount(c,n) = L("ConstructorCount";
  F("constructor",Name(c)), F("count",Nat(n)))
Prefix(q,bs,ns,es,cs,r,is) = L("CabolPrefix";
  F("requestedFuel",Nat(q)), F("binders",Array[BinderEntry](bs)),
  F("nodes",Array[NodeRecord](enumerate(ns))), F("events",Array[Event](es)),
  F("children",Array[Prefix](cs)), F("finalOpenRoot",Typed(r)),
  F("constructors",Array[ConstructorCount](is)))
OpFailure(s,m) = L("CabolOpFailure";
  F("site",Name(s)), F("message",String(m)))
Pin(c,r) = L("Pin"; F("component",Name(c)), F("revision",String(r)))
Origin(d,t,q,ps,r,v) = L("Origin";
  F("declaration",Name(d)), F("declarationType",Id(t)),
  F("requestedFuel",Nat(q)), F("pins",Array[Pin](ps)),
  F("runnerIdentity",String(r)), F("invocationId",String(v)))
Identity(o,c,s,i,ts) = L("IdentityBundle";
  F("openRoot",Typed(o)), F("closedRoot",Typed(c)),
  F("submittedRoot",Typed(s)), F("installedRoot",Typed(i)),
  F("telescope",Array[BinderEntry](ts)))
Success(sc,o,p,i,k,s,c,n) = L("cabol-cek-prefix-v1";
  F("schema",String(sc)), F("origin",Origin(o)), F("prefix",Prefix(p)),
  F("identity",Identity(i)), F("installedDeclarationKind",String(k)),
  F("installedSafety",String(s)), F("complete",Bool(c)),
  F("newValidOrFalsifiedClaim",Bool(n)), L("end"))
Failure(sc,d,q,ps,r,v,f) = L("cabol-cek-prefix-failure-v1";
  F("schema",String(sc)), F("originDeclaration",Name(d)),
  F("requestedFuel",Nat(q)), F("pins",Array[Pin](ps)),
  F("runnerIdentity",String(r)), F("invocationId",String(v)),
  F("failure",OpFailure(f)), L("end"))
```

`enumerate(ns)` emits IDs `0..n-1` in order; production requires them unique
and contiguous. The typed raw-fixture writer alone may violate this to exercise
the separately frozen alias, structural-duplicate, forward-reference, and
dangling-reference controls. The schema strings must equal the tags.
This grammar is the only raw encoding; Python cannot synthesize fields, and
names, levels, or expressions reconstructed from pretty text reject.

### 5.2 Frozen run APIs and overlay insertion order

After the observation core is inserted, change the action type exactly to:

```lean
inductive cabolCekAction where
  | done (result : Expr) (stop : CabolPrefixObs.CabolStopTag)
  | next (remaining : Nat) (state : Expr)
  | branch (condition : Expr) (onTrue onFalse : cabolCekAction)

abbrev cabolStepFn := Nat → Expr → CabolPrefixObs.ObsCtx →
  TermElabM cabolCekAction

partial def cabolRunCekObservedWith
  (stepFn : cabolStepFn) (remaining : Nat) (state : Expr)
  (obs : CabolPrefixObs.ObsCtx) : TermElabM (Expr × CabolPrefixObs.CabolPrefix)

partial def cabolRunCekObserved
  (remaining : Nat) (state : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM (Expr × CabolPrefixObs.CabolPrefix)

partial def cabolRunCek
  (remaining : Nat) (state : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM Expr

def cabolSelectedError
  (remaining : Nat) (reason : String) (context : Expr) :
  TermElabM cabolCekAction
def cabolUnsupportedFallback
  (remaining : Nat) (sigma : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM cabolCekAction
partial def cabolRunCekStep
  (remaining : Nat) (sigma : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM cabolCekAction
partial def cabolRunEval
  (remaining : Nat) (stack env term : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM cabolCekAction
partial def cabolLookupVar
  (stack env name : Expr) (obs : CabolPrefixObs.ObsCtx) : TermElabM Expr
partial def cabolRunReturn
  (remaining : Nat) (stack value : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM cabolCekAction
partial def cabolRunForceFrame
  (remaining : Nat) (stack value : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM cabolCekAction
partial def cabolRunRightApplication
  (remaining : Nat) (stack fn value : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM cabolCekAction
partial def cabolRunLeftApplication
  (remaining : Nat) (stack argValue fnValue : Expr)
  (obs : CabolPrefixObs.ObsCtx) : TermElabM cabolCekAction
partial def cabolApplyBuiltinValue
  (remaining : Nat) (stack builtinValue value : Expr)
  (obs : CabolPrefixObs.ObsCtx) : TermElabM cabolCekAction
partial def cabolRunConstructorArgument
  (remaining : Nat) (stack frame value : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM cabolCekAction
partial def cabolRunCaseScrutinee
  (remaining : Nat) (stack branches env value : Expr)
  (obs : CabolPrefixObs.ObsCtx) : TermElabM cabolCekAction
partial def cabolRunConstantCase
  (remaining : Nat) (stack branches env constValue : Expr)
  (obs : CabolPrefixObs.ObsCtx) : TermElabM cabolCekAction
partial def cabolEvalBuiltinAndRun
  (remaining : Nat) (stack b values : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM cabolCekAction
partial def cabolEvalBuiltinArgsAndRun
  (remaining : Nat) (stack b : Expr) (args : Array Expr)
  (obs : CabolPrefixObs.ObsCtx) : TermElabM cabolCekAction
partial def cabolRunUnConstrData
  (remaining : Nat) (stack d : Expr) (obs : CabolPrefixObs.ObsCtx) :
  TermElabM cabolCekAction
partial def cabolRunDataProject
  (remaining : Nat) (stack d : Expr) (kind : String)
  (obs : CabolPrefixObs.ObsCtx) : TermElabM cabolCekAction
```

Every function in §4.3 receives `obs : ObsCtx` as its final parameter and every
call passes it unchanged. `cabolRunCekObserved` is exactly
`cabolRunCekObservedWith cabolRunCekStep`; `cabolRunCek` calls the observed API,
pushes exactly its completed prefix to `obs.childRuns`, and returns the same
`Expr`. The root allocates the only `ObsCtx` and calls the observed API directly.

`cabolSelectedError` intentionally has no `obs`: its only information product
is the mandatory `.selectedError reason` action tag, and it never records an
operational failure or nested run. Existing helpers such as `cabolRunInteger2`
and `cabolRunFstPair` therefore keep their signatures. Line `564` no longer
calls `cabolSelectedError`; it constructs `.done cabolMkStateError
.fuelExhausted` directly.

The overlay applies in this exact order, each at a unique source anchor:

1. insert all types, serializer, raw writer/parser test helpers, and `ObsCtx.new`
   immediately before patch line `531`'s `inductive cabolCekAction`;
2. replace `cabolCekAction` at `531-534`; replace the complete unique helper
   region from `def cabolUnsupportedFallback` at `543` through the final line of
   `cabolSelectedError` at `551` with the two signatures/bodies frozen in
   §5.2/§4.4; then replace the entire mutual CEK block `553-1378` in one
   generated-source transformation so there are no forward declarations or
   duplicate old/new helpers or dispatchers;
3. insert `cabol_prefix_selftest.lean.fragment` immediately after that mutual
   block's unique `end` and before `cabolOptimizePrepSpecialized`;
4. replace `cabolOptimizePrepSpecialized` / wrapper at `1380-1394` with the
   observed capture API below; and
5. replace the unique checked declaration seam in `preprocessImp` only after
   anchors for `withoutModifyingEnv`, `propDef`, checked `addDecl`, and installed
   lookup have each matched exactly once.

Any zero/multiple match, changed order, remaining old signature, duplicate
declaration, or use-before-definition aborts overlay generation before Lean.

Use one fresh `ObsCtx` allocated at the root preparation invocation and shared
through the root and all nested runs. It contains only invocation-local typed
operational failure and completed-child queues. No `initialize`, process-global
state, dynamic scope, or log parser.

Use the two exact APIs frozen in §5.2:

```lean
cabolRunCekObserved : Nat -> Expr -> ObsCtx ->
  TermElabM (Expr × CabolPrefix)

cabolRunCek : Nat -> Expr -> ObsCtx -> TermElabM Expr
```

The root calls `cabolRunCekObserved`; each of the five nested sites calls the
wrapper, which invokes the observed dispatcher and pushes exactly one completed
child prefix into the shared context. Do **not** allocate a hidden fresh
`ObsCtx` inside each observed dispatcher. A nested child must drain/embed all
grandchildren before it is pushed to its parent. Drain atomically using
`modifyGet` after each step, preserving single-threaded push order.

Keep worklist events and interning as dispatcher-local `let mut` state. Add a
mandatory stop field to `.done` so an untagged producer is a compile error.
Use explicit tags for Halt, terminal Error, selected Error, fuel exhaustion,
source-site semantic Error, recognized residual helper, structural suspension,
exactly as mapped in §4.4. Any additional/other suspension or `.done` producer
is source drift and aborts generation; Luna may not name or classify it.

The semantic `results` stack and `cabolMkStateIte` call are the pinned
computation. Observation may read and serialize values; it must not change
branch polarity, work scheduling, result order, or returned `Expr`.

## 6. Structural expression and identity contract

Serialize live `Lean.Expr` structurally while the local context exists. Never
use `reprStr`, `toString`, pretty output, source locations, pointers, hashes,
digests, or encounter-order identifiers as semantic identity.

Required nodes: sorts and exact levels, constants with levels, applications,
lambdas, foralls, lets, bvars, indexed supported live fvars, Nat/String
literals, and projections. Erase binder names but retain `BinderInfo`.

Build the complete live-local fvar map before serializing **any** binder type.
Each binder entry records position, `BinderInfo`, and exact type. Binder types
may reference only earlier entries. Reject local let declarations unless a
complete exact representation is separately reviewed. Reject mvars, level
mvars, loose bvars, unknown fvars, `.mdata`, unsupported literals, and every
unsupported constructor.

Intern bottom-up with exact structural equality after every hash-bucket hit.
Raw IDs may be encounter-order inside the private payload only. Python assigns
content-stable published IDs independent of traversal order. Infer/deduplicate
types at semantic event and identity roots; do not recursively type every type
node.

Record real `.next`, `.branch`, `.join`, `.done`, and `.nested` events. The
validator replays the LIFO scheduler, reconstructs true/false/join ordering,
checks successor relations, and reconstructs the recorded `cabolMkStateIte`.

Record enough compared structure to recheck:

1. final open prefix root = open `bodyOpen`;
2. closed root = exact abstraction of `bodyOpen` over the telescope;
3. closed root = checked declaration value submitted to `addDecl`;
4. submitted root = post-install `DefinitionVal.value`; and
5. installed FQN/type/body = live anchor identity.

Boolean claims without the compared structures are insufficient.

Freeze the declaration transport as follows. `CabolOpenCapture` is an internal
ordinary return value, never global state:

```lean
structure CabolPrefixObs.CabolOpenCapture where
  closedExpr : Expr
  serializer : CabolPrefixObs.SerState
  prefix : CabolPrefixObs.CabolPrefix
  openRoot : CabolPrefixObs.TypedRoot
  closedRoot : CabolPrefixObs.TypedRoot
  telescope : Array CabolPrefixObs.BinderEntry

def cabolOptimizePrepSpecializedObserved
  (stx : Syntax) (plutusScript : Expr) (totalFuel : Nat)
  (obs : CabolPrefixObs.ObsCtx) :
  TermElabM CabolPrefixObs.CabolOpenCapture
```

Before entering the protected computation, the command performs these exact
pure/preparatory bindings in order:

```lean
let baseName := stx[1].getId
let propName := Name.append baseName `prop
let totalFuel ← runTermElabM fun _ => parseMaxSteps ⟨stx[4]⟩
let obs ← CabolPrefixObs.ObsCtx.new
```

`validNewDef` on the pinned source is exactly `return f.getId`, so this is the
same live declaration name; the protected body reuses `baseName`, `propName`,
and `totalFuel` and must not recompute or shadow them. A syntax/fuel error before
these bindings completes is an ordinary command error, not a fabricated CEK
operational-failure receipt. The command then enters the existing
`withoutModifyingEnv` computation and passes `obs` and `totalFuel` into the
observed optimizer. Inside that computation, prefix mode returns
`CabolOpenCapture`; non-prefix mode continues to return exactly the existing
closed `Expr`. The enclosing command therefore carries
`Option CabolOpenCapture` alongside that same `Expr`. It constructs the checked
`propDef` from `capture.closedExpr`, captures the exact submitted value/type and
live declaration name, calls the existing checked `addDecl`, fetches the live
installed `ConstantInfo`, requires a safe `DefinitionVal`, then structurally
interns submitted and installed value/type into `capture.serializer`. Only then
does it replace the root prefix's binder/node/census arrays with the finalized
serializer arrays, construct `Origin`, `IdentityBundle`, and `RawSuccess`, and
exclusive-write `BLASTER_CEK_PREFIX_RAW_PATH`. Every `ExprId` in origin,
identity, and root events therefore indexes that one finalized root node table;
children retain their own self-contained tables.

The same live pattern match writes `installedDeclarationKind = "defn"` and
`installedSafety = "safe"`; every other ConstantInfo constructor or safety
value rejects before success emission. Python requires those exact values and
the submitted/installed structural equality. This is an independent consumer
recheck of the live-emitted declaration boundary, not a new kernel proof.

The writer is unreachable before successful checked `addDecl` and installed
lookup. No payload `IO.Ref` crosses `withoutModifyingEnv`; only the ordinary
capture return does. On a typed operational failure, the command-level catch
reads the same root `obs.failure`, constructs live `RawFailure` including the
same derived runner identity and pins, exclusive-writes
only `BLASTER_CEK_PREFIX_FAILURE_RAW_PATH`, and rethrows the original error. It
must not write or retain a success payload. If the failure slot is empty, the
catch rethrows without inventing a typed failure receipt.

`RawFailure.originDeclaration` and `.requestedFuel` come only from the
precomputed `propName` and `totalFuel` above. Thus a lookup/unsupported throw in
the root or any nested observed run occurs after both origin values and the root
failure slot exist; the catch never guesses a name or uses zero/default fuel.

The fixture must exercise this same capture/checked-add/install/fetch path in a
fresh test declaration. A Boolean equality is supplemental only: the raw graphs
and roots must let Python independently recheck open-final, abstraction,
closed/submitted, submitted/installed, name, type, and safe-definition status.

## 7. Raw payload and Python publication contract

Lean emits a one-to-one length-prefixed S-expression/netstring payload to a
unique private path opened with `writeNew`, then flushes/closes it. It includes
schema/version, live origin/pins, requested and stop fuel, binders, exact
nodes/types, every event/child, stop tags plus independent shapes, constructor
census, identity roots/abstraction, `complete=false`,
`newValidOrFalsifiedClaim=false`, and an end marker. Lean does not emit
canonical JSON or implement cryptography.

Python strictly parses, replays, rechecks, canonicalizes by structural content,
and publishes canonical JSON. It may reject/reorder/format but may not add any
semantic event, origin, or equality fact absent from the raw payload.

### 7.1 Frozen canonical artifact and content IDs

The JSON value mapping is exact: raw Nat/Bool/String become JSON integer,
Boolean, and string; Array becomes a JSON array after validating its encoded
count; `Name` becomes `{"tag":"anon","args":[]}`,
`{"tag":"str","args":[parent,string]}`, or
`{"tag":"num","args":[parent,nat]}`; every other inductive becomes
`{"tag":<exact raw tag>,"args":[<mapped positional args>]}`; every keyed raw
structure becomes a JSON object with exactly its declared field names. No raw
semantic field is dropped. JSON object keys are serialized lexicographically.

Content-stable node IDs are assigned independently within each prefix. First
require the raw node records to have unique contiguous IDs `0..n-1` and require
every child reference to be smaller than its parent record ID (the bottom-up
interner invariant). Define a node content key recursively as the exact raw
`Node` grammar, except every child `ExprId` is replaced by
`L("childKey"; A(the already-computed child content-key bytes))`; non-child Nat
payloads such as `bvar`, `fvarIdx`, literal, and projection index remain Nat.
Exact equal keys are structurally rechecked and unified. Sort unique content-key
byte strings by unsigned lexicographic byte order and assign canonical IDs
`0..k-1`; remap every node child, binder/type/event/root/identity reference to
the assigned ID. Preserve event and child-prefix execution order; recursively
canonicalize each child prefix without sorting children. Hashes are never used
for content-ID order or equality.

The artifact at `BLASTER_CEK_PREFIX_ARTIFACT_PATH` is exactly:

```json
{
  "payload": "<the fully mapped and canonical-ID-remapped RawSuccess object>",
  "rawPayloadBytes": 0,
  "rawPayloadSha256": "<lowercase 64-hex>",
  "schema": "cabol-cek-prefix-artifact-v1"
}
```

The quoted placeholder above denotes the JSON object value, not a string; the
other placeholders denote the derived live integer/string. No other key is
allowed. Canonical bytes are exactly Python
`json.dumps(value, ensure_ascii=False, allow_nan=False, sort_keys=True,
separators=(",", ":"))` encoded as UTF-8 with **no trailing newline**.

### 7.2 Frozen receipts and rejection codes

The accepted receipt at `BLASTER_CEK_PREFIX_RECEIPT_PATH` is exactly the same
canonical JSON encoding of this key set:

```json
{
  "artifactBytes": 0,
  "artifactSha256": "<lowercase 64-hex>",
  "installedBodyCanonicalSha256": "<lowercase 64-hex>",
  "instrumentedOlean": null,
  "invocationId": "<exact payload invocationId>",
  "pins": "<exact payload Origin.pins JSON array>",
  "preservedBodyRecheck": "fixture-not-product",
  "rawPayloadBytes": 0,
  "rawPayloadSha256": "<lowercase 64-hex>",
  "runnerIdentity": "<exact payload runnerIdentity>",
  "schema": "cabol-cek-prefix-receipt-v1",
  "status": "accepted"
}
```

Again, `pins` is the exact five-element JSON array value and order frozen in
§4.5, not a string. S1-S4 fixtures require
`instrumentedOlean = null` and `preservedBodyRecheck =
"fixture-not-product"`. A later separately authorized S5 must replace them
with `{"bytes":N,"sha256":"<hex>"}` and `"pass"`; null/not-product is then
rejected.

`installedBodyCanonicalSha256` has exactly one reproducible preimage. Starting
from `identity.installedRoot.exprRoot` and
`identity.installedRoot.typeRoot`, compute the union of transitively reachable
nodes in the already validated root-prefix node table. Preserve the content-key
byte order from §7.1, discard every node outside that union, and reassign the
remaining nodes dense local IDs `0..m-1` in that order. Remap child references
and both roots to those local IDs. The preimage value is exactly:

```json
{
  "nodes": [
    {"id": 0, "node": "<the fully mapped PNode JSON value with local child IDs>"}
  ],
  "schema": "cabol-installed-body-v1",
  "typeRoot": 0,
  "valueRoot": 0
}
```

The quoted node placeholder denotes its JSON object value, not a string; the
array contains one such object for every reachable local ID in ascending ID
order, and the two root placeholders are their actual local integer IDs. No
other key is allowed. Encode this value with the exact canonical JSON rule in
§7.1 (UTF-8, sorted object keys, compact separators, no newline), then SHA-256
those exact bytes. The validator must independently derive this object from the
raw installed roots and nodes; Lean does not emit this digest or a claimed
preimage.

The failure receipt at `BLASTER_CEK_PREFIX_FAILURE_RECEIPT_PATH` has exactly:

```json
{
  "failure": "<fully mapped RawFailure.failure JSON object>",
  "invocationId": "<exact RawFailure.invocationId>",
  "originDeclaration": "<fully mapped RawFailure.originDeclaration Name>",
  "pins": "<fully mapped RawFailure.pins JSON array>",
  "rawFailureBytes": 0,
  "rawFailureSha256": "<lowercase 64-hex>",
  "requestedFuel": 0,
  "runnerIdentity": "<exact RawFailure.runnerIdentity>",
  "schema": "cabol-cek-prefix-failure-receipt-v1",
  "status": "operational-failure"
}
```

Mapped placeholders are JSON values, not strings. A failure receipt never
creates or names an artifact/accepted receipt.

The parser/validator exposes only these stable rejection codes (with optional
non-authoritative detail after `:`):

```text
CABOL_PREFIX_RAW_EXPECTED_ATOM
CABOL_PREFIX_RAW_LENGTH
CABOL_PREFIX_RAW_UTF8
CABOL_PREFIX_RAW_EXPECTED_LIST
CABOL_PREFIX_RAW_TAG
CABOL_PREFIX_RAW_ARITY
CABOL_PREFIX_RAW_FIELD_MISSING
CABOL_PREFIX_RAW_FIELD_DUPLICATE
CABOL_PREFIX_RAW_FIELD_ORDER
CABOL_PREFIX_RAW_FIELD_UNKNOWN
CABOL_PREFIX_RAW_NAT
CABOL_PREFIX_RAW_BOOL
CABOL_PREFIX_RAW_TRUNCATED
CABOL_PREFIX_RAW_TRAILING
CABOL_PREFIX_RAW_END
CABOL_PREFIX_RAW_SCHEMA
CABOL_PREFIX_RAW_NODE_ID
CABOL_PREFIX_ERR_PIN_COMPONENT
CABOL_PREFIX_ERR_PIN_REVISION
CABOL_PREFIX_ERR_RUNNER_ID
CABOL_PREFIX_ERR_INVOCATION_ID
CABOL_PREFIX_ERR_SUCCESS_FUEL
CABOL_PREFIX_ERR_DECL_KIND
CABOL_PREFIX_ERR_DECL_SAFETY
CABOL_PREFIX_ERR_COMPLETE
CABOL_PREFIX_ERR_CLAIM_FLAG
CABOL_PREFIX_ERR_FAILURE_ORIGIN
CABOL_PREFIX_ERR_FAILURE_FUEL
CABOL_PREFIX_ERR_FAILURE_SITE
CABOL_PREFIX_ERR_FAILURE_MESSAGE
CABOL_PREFIX_ERR_JOIN_POLARITY
CABOL_PREFIX_ERR_BRANCH_SUCCESSOR_MISSING
CABOL_PREFIX_ERR_CHILD_MISSING
CABOL_PREFIX_ERR_CHILD_ORDER
CABOL_PREFIX_ERR_TAG_SHAPE
CABOL_PREFIX_ERR_RESIDUAL_IDENTITY
CABOL_PREFIX_ERR_ABSTRACTION
CABOL_PREFIX_ERR_DECL_IDENTITY
CABOL_PREFIX_ERR_NODE_DUPLICATE
CABOL_PREFIX_ERR_NODE_UNREACHABLE
CABOL_PREFIX_ERR_NODE_ID_ALIAS
CABOL_PREFIX_ERR_NODE_FORWARD_REF
CABOL_PREFIX_ERR_NODE_DANGLING_REF
CABOL_PREFIX_ERR_CONSTRUCTOR_CENSUS
CABOL_PREFIX_ERR_MDATA
CABOL_PREFIX_ERR_LOOSE_BVAR
CABOL_PREFIX_ERR_UNKNOWN_FVAR
CABOL_PREFIX_ERR_BINDER_FORWARD_REF
CABOL_PREFIX_ERR_MVAR
CABOL_PREFIX_ERR_LEVEL_MVAR
CABOL_PREFIX_ERR_LOCAL_LET
CABOL_PREFIX_ERR_UNSUPPORTED_LITERAL
CABOL_PREFIX_ERR_UNSUPPORTED_EXPR
CABOL_PREFIX_ERR_UNSUPPORTED_LEVEL
CABOL_PREFIX_OPERATIONAL_FAILURE
```

Tests may not invent a future Luna-owned error table or accept an unlisted code.
Validation order and ambiguous cases are frozen as follows. Raw netstring and
typed-grammar parsing runs first and returns the first byte/grammar
`CABOL_PREFIX_RAW_*` failure in input order. After a typed value exists, validate
in this order and stop at the first failure:

1. schema, then the exact five pin component Names/count/order, then their
   revisions, runner identity, invocation syntax/expected value, success fuel,
   `installedDeclarationKind`, `installedSafety`, `complete`, and
   `newValidOrFalsifiedClaim`;
2. raw node-table aliases, ID-set shape, dangling/forward references, exact
   structural duplicates, reachability, and constructor census;
3. binder/expression-form rules;
4. prefix scheduler, child, tag/shape, and residual-identity rules; and
5. abstraction and declaration identity.

The last four fields in step 1 and steps 2-5 are success-schema checks.
`RawFailure`, after the common schema/pin/runner/invocation checks, validates in
this exact order: expected origin declaration, expected requested fuel, allowed
failure site, then the site-specific message grammar. Only after all four pass
does it yield the non-rejection operational-failure outcome below.

The exact mappings are: wrong pin count/name/order/duplicate/extra component →
`CABOL_PREFIX_ERR_PIN_COMPONENT`; wrong pin revision, including the workspace
snapshot value → `CABOL_PREFIX_ERR_PIN_REVISION`; wrong runner →
`CABOL_PREFIX_ERR_RUNNER_ID`; malformed or unexpected invocation ID →
`CABOL_PREFIX_ERR_INVOCATION_ID`; on `RawSuccess`, require
`origin.requestedFuel == prefix.requestedFuel == managerExpectedFuel`, otherwise
→ `CABOL_PREFIX_ERR_SUCCESS_FUEL`; non-`defn` →
`CABOL_PREFIX_ERR_DECL_KIND`; non-`safe` →
`CABOL_PREFIX_ERR_DECL_SAFETY`; `complete != false` →
`CABOL_PREFIX_ERR_COMPLETE`; `newValidOrFalsifiedClaim != false` →
`CABOL_PREFIX_ERR_CLAIM_FLAG`. For `RawFailure`: wrong declaration →
`CABOL_PREFIX_ERR_FAILURE_ORIGIN`; wrong fuel →
`CABOL_PREFIX_ERR_FAILURE_FUEL`; site outside the exact three-entry table in
§4.4 → `CABOL_PREFIX_ERR_FAILURE_SITE`; message failing its site grammar
below → `CABOL_PREFIX_ERR_FAILURE_MESSAGE`.

For nodes, grammar parsing owns lexical Nat validity: a negative/non-Nat node ID
is `CABOL_PREFIX_RAW_NAT`, never `CABOL_PREFIX_RAW_NODE_ID`. Once all IDs are
Nat, first detect two records carrying the same ID →
`CABOL_PREFIX_ERR_NODE_ID_ALIAS`; then require `n` records to have exactly the
ID set `0..n-1`, with any missing/out-of-range/non-contiguous set →
`CABOL_PREFIX_RAW_NODE_ID`. Next, any child/root/binder/event reference outside
`0..n-1` → `CABOL_PREFIX_ERR_NODE_DANGLING_REF`; any node child reference
that is valid but not strictly smaller than its parent record ID →
`CABOL_PREFIX_ERR_NODE_FORWARD_REF`. Two **different** valid raw IDs whose
recursively normalized payloads are exactly equal →
`CABOL_PREFIX_ERR_NODE_DUPLICATE`; a valid unique node not reachable from any
required binder/event/child/root/identity reference →
`CABOL_PREFIX_ERR_NODE_UNREACHABLE`; wrong, duplicate, or unsorted constructor
census → `CABOL_PREFIX_ERR_CONSTRUCTOR_CENSUS`.

The three accepted failure-message grammars are public and byte-exact. For
`cabolUnsupportedFallback`, require ASCII
`unsupported specialized CEK state at remaining=`, one or more ASCII digits,
`: `, and a nonempty UTF-8 suffix. For `cabolLookupVar.unboundVariable`, require
ASCII `[cabol-prep-cek] selected CEK error reason=unbound variable name=` and a
nonempty UTF-8 suffix. For `cabolLookupVar.unknownEnvironment`, require ASCII
`[cabol-prep-cek] selected CEK error reason=unknown environment name=`, a
nonempty UTF-8 name segment, ASCII ` env=`, and a nonempty UTF-8 environment
segment. No other prefix, empty dynamic segment, invalid UTF-8, or site/message
pair is accepted. This is validation of an explicitly untrusted diagnostic
record, not a proof that rendered `Expr` text is semantically authentic.

A fully validated `RawFailure` is not a rejection and reports exactly
`CABOL_PREFIX_OPERATIONAL_FAILURE`. These precedence rules apply even when a
fixture deliberately contains multiple faults; tests intended to exercise a
later code must start from a value passing every earlier category.

Publication is confined beneath a manager-supplied root and must reject
absolute/parent/symlink/directory/pre-existing paths, duplicate keys, and
unknown fields. Reserve same-target access using `O_CREAT|O_EXCL`, write a
same-directory temp, flush/fsync, atomically rename, fsync the directory, and
publish the digest/length-binding receipt last. Acceptance requires a matching
receipt. A post-artifact/pre-receipt crash leaves a visibly unaccepted artifact.
A distinct nonempty failure receipt may derive only from a validated typed raw
failure payload and never touches the accepted artifact name.

## 8. TDD stages and acceptance gates

### S1 — structural core

Write red tests first for loose bvar, unknown fvar, later-binder forward
reference, mvar, level mvar, local let, `.mdata`, same-hash/different-payload
collision, alpha stability, independent node-order stability,
malformed/truncated payload, and exclusive output collision. Then implement the
smallest core and raw writer in `cabol_prefix_obs.lean.fragment`. S1 also
implements the strict Python raw parser, structural validator kernel, and
content-stable canonicalizer needed to consume S1/S3 fixtures; S4 adds atomic
publication and receipts, not the first parser.

The S1 red is connected and has one frozen oracle: generated Lean invokes
`SerState.internExpr` on `.bvar 0` at depth `0`; before the core exists the
compile must fail at that call with unknown identifier
`CabolPrefixObs.SerState.internExpr`. Any other diagnostic is a failed red.
The S1 matrix later requires these exact runtime diagnostics:

- loose bvar / unknown fvar / binder forward reference:
  `CABOL_PREFIX_ERR_LOOSE_BVAR`, `CABOL_PREFIX_ERR_UNKNOWN_FVAR`, and
  `CABOL_PREFIX_ERR_BINDER_FORWARD_REF`;
- mvar / level mvar: `CABOL_PREFIX_ERR_MVAR` and
  `CABOL_PREFIX_ERR_LEVEL_MVAR`;
- local let / `.mdata`: `CABOL_PREFIX_ERR_LOCAL_LET` and
  `CABOL_PREFIX_ERR_MDATA`;
- unequal payload in one forced bucket remains two nodes, while an exact
  duplicate interns once; and
- malformed/truncated/trailing/duplicate/unknown raw fields reject with the
  matching exact `CABOL_PREFIX_RAW_*` code frozen in §7.2.

S1 PASS requires generated Lean compilation on closed/open expressions,
nested lambda, levels, literals, projection, earlier-binder type references;
every structural negative; collision recheck; deterministic canonical fixture
bytes; syntax/static/diff checks; and manager inspection of generated Lean.

### S2 — real dispatcher, provenance, identity

Write compile-failing seams first: all `.done` producers need tags; every
minimal-chain helper needs `obs`; exactly five nested calls use the wrapper;
root/nested APIs cannot be confused; lookup/fallback throws write typed
failure; default/log modes contain no prefix symbols; incompatible mode pairs
reject.

The S2 red applies the accepted S1 action definition to a generated copy of the
real patch while deliberately leaving line `562`'s old `.done sigma` producer
unchanged. It must fail compilation at that exact source anchor because
`cabolCekAction.done` lacks its mandatory `CabolStopTag`; the harness requires
both anchor identity and the constructor-arity/type diagnostic. An unknown
overlay symbol, duplicate declaration, unrelated type error, or substring-only
source check does not satisfy S2 red.

Implement the dispatcher around the pinned computation and the exact
open/closed/submitted/installed seam. S2 PASS requires the complete generated
preparation module to elaborate, unchanged semantic result stack/ite shape,
all producer/failure sites connected, no duplicate/forward declarations or
unprojected pairs, default/log tests unchanged, explicit mode rejection, exact
five-call guard, and fresh Sol-xhigh source review. Do not run bank-09.

### S3 — connected compiled fixture

Parameterize only the observed dispatcher over a test step function; production
uses the real step. One connected compiled fixture must produce next,
branch/join, nested child+grandchild, Halt, terminal Error, selected Error, fuel
exhaustion, semantic Error, residual-helper and data-case suspensions, a live
open binder with dependent earlier binder type, and the complete identity
structure.

The S3 fixture's live checked declaration Name is exactly
`PlutusCore.UPLC.PreProcess.cabolPrefixFixtureProp` and its requested root fuel
is exactly `6`. The test wrapper supplies those two frozen expected values to
the Python validator independently of the raw payload. A future separately
authorized S5 must derive its expected declaration/fuel from the selected live
manifest entry before launch; it may not reuse these fixture constants.

The S3 red runs the compiled fixture through the real
`cabolRunCekObservedWith`, then applies the typed test-only
`CabolFixtureFault.omitFirstBranchSuccessor` mutator to the returned live
`CabolPrefix` before raw serialization. The mutator removes the first `.next`
event expected by scheduler replay after a real `.branch`; it cannot construct
an impossible `cabolCekAction` and production always selects `.none`. The strict
S1 validator must initially accept the resulting live-produced payload
or reject for the wrong reason, causing the harness red; the only satisfying
red-to-green repair is rejection with
`CABOL_PREFIX_ERR_BRANCH_SUCCESSOR_MISSING`. An absent fixture symbol,
hand-authored payload, disconnected serializer, or source-substring failure is
not the oracle.

Every accepted fixture originates in compiled generated Lean. Typed runtime
variants, never substring edits or hand-authored JSON stand-ins, must exercise:

- reversed join polarity;
- missing branch successor;
- dropped child;
- reordered child/grandchild;
- tag/shape mismatch;
- wrong residual helper/fuel/op;
- wrong abstraction relation;
- changed submitted/installed root;
- reordered pins and changed workspace-snapshot revision;
- changed runner identity and invocation ID;
- success origin fuel changed alone, and both success origin/prefix fuels changed
  together away from the independently supplied expected fuel;
- non-`defn` declaration kind and non-`safe` declaration safety;
- `complete=true` and `newValidOrFalsifiedClaim=true`;
- duplicate structural node under a different valid ID, unreachable node,
  forward child reference, dangling child/root reference, and unsorted
  constructor census;
- typed raw node-ID alias assigning one ID to two unequal payloads;
- `.mdata`, loose/unknown variable;
- truncated payload/trailing bytes; and
- typed operational failure which writes only raw failure, then rethrows; plus
  typed failure-record mutations for wrong site, message, declaration, and fuel.

Freeze the expected outcome categories in the same order:

`CABOL_PREFIX_ERR_JOIN_POLARITY`,
`CABOL_PREFIX_ERR_BRANCH_SUCCESSOR_MISSING`,
`CABOL_PREFIX_ERR_CHILD_MISSING`,
`CABOL_PREFIX_ERR_CHILD_ORDER`,
`CABOL_PREFIX_ERR_TAG_SHAPE`,
`CABOL_PREFIX_ERR_RESIDUAL_IDENTITY`,
`CABOL_PREFIX_ERR_ABSTRACTION`,
`CABOL_PREFIX_ERR_DECL_IDENTITY`,
`CABOL_PREFIX_ERR_PIN_COMPONENT`,
`CABOL_PREFIX_ERR_PIN_REVISION`,
`CABOL_PREFIX_ERR_RUNNER_ID`,
`CABOL_PREFIX_ERR_INVOCATION_ID`,
`CABOL_PREFIX_ERR_SUCCESS_FUEL`,
`CABOL_PREFIX_ERR_SUCCESS_FUEL`,
`CABOL_PREFIX_ERR_DECL_KIND`,
`CABOL_PREFIX_ERR_DECL_SAFETY`,
`CABOL_PREFIX_ERR_COMPLETE`,
`CABOL_PREFIX_ERR_CLAIM_FLAG`,
`CABOL_PREFIX_ERR_NODE_DUPLICATE`,
`CABOL_PREFIX_ERR_NODE_UNREACHABLE`,
`CABOL_PREFIX_ERR_NODE_FORWARD_REF`,
`CABOL_PREFIX_ERR_NODE_DANGLING_REF`,
`CABOL_PREFIX_ERR_CONSTRUCTOR_CENSUS`,
`CABOL_PREFIX_ERR_NODE_ID_ALIAS`,
`CABOL_PREFIX_ERR_MDATA`,
`CABOL_PREFIX_ERR_LOOSE_BVAR`,
`CABOL_PREFIX_ERR_UNKNOWN_FVAR`,
`CABOL_PREFIX_RAW_TRUNCATED`,
`CABOL_PREFIX_RAW_TRAILING`, and
`CABOL_PREFIX_OPERATIONAL_FAILURE`,
`CABOL_PREFIX_ERR_FAILURE_SITE`,
`CABOL_PREFIX_ERR_FAILURE_MESSAGE`,
`CABOL_PREFIX_ERR_FAILURE_ORIGIN`, and
`CABOL_PREFIX_ERR_FAILURE_FUEL`.
Prefix faults act on the returned `CabolPrefix`; abstraction and declaration
identity faults act on the complete `RawSuccess` through
`applySuccessFault`; raw node/truncation faults act through the typed fixture
writer; failure-record faults act on the live caught `RawFailure` through
`CabolFailureFault`. These byte-producing variants are selected before emission and Python
rejects the live-produced bytes for the one named category. Text editing or
mutation after emission is forbidden.

The four failure faults are non-overlapping: `changeSite` substitutes the
unlisted Name `CabolPrefixFixture.invalidFailureSite` while leaving the original
message; `changeMessage` keeps the allowed site but substitutes the empty
string; `changeOriginDeclaration` substitutes
`PlutusCore.UPLC.PreProcess.cabolPrefixFixturePropTampered`; and
`changeRequestedFuel` changes `6` to `7`. Apply exactly one fault to an otherwise
valid live-caught failure record.

The two success-fuel faults are also exact and non-overlapping:
`changeOriginFuelOnly` changes only `origin.requestedFuel` from `6` to `7` while
leaving `prefix.requestedFuel = 6`; `changeBothSuccessFuel` changes both fields
from `6` to `7`. The manager independently supplies expected fuel `6`, so both
must reject only with `CABOL_PREFIX_ERR_SUCCESS_FUEL`; together they test both
the origin/prefix equality and expected-value legs of the success gate.

`.mdata`, loose bvar, and unknown fvar are different: the compiled fixture
constructs each live `Expr` and calls the real serializer, which must reject in
Lean with `CABOL_PREFIX_ERR_MDATA`, `CABOL_PREFIX_ERR_LOOSE_BVAR`, or
`CABOL_PREFIX_ERR_UNKNOWN_FVAR` **before any raw path is opened**. Their gate is
the typed Lean rejection plus independently verified absence of success/failure
raw bytes; Python is not claimed to reject bytes that cannot honestly exist.
Typed operational failure instead exclusive-writes only the raw-failure schema,
then rethrows and leaves the success path absent. Python accepts that valid
failure schema, publishes the failure receipt, and reports the non-rejection
outcome `CABOL_PREFIX_OPERATIONAL_FAILURE`.

Forced same-hash/different-payload interning is a positive control, never a
validator rejection: with the fixture's constant `NodeHasher`, both unequal
nodes must remain structurally distinct and the payload must validate. The
negative `NODE_ID_ALIAS` is separately produced by
`CabolRawEmitFault.aliasUnequalNodePayload`; it corrupts explicit raw node-ID
records before byte encoding and does not claim that a hash collision is an
error or that hash buckets are published.

`CabolRawEmitFault.duplicateNodePayloadDifferentId` appends one exact copy of a
reachable node payload under the next valid contiguous raw ID, so the only
earlier-valid failure is `ERR_NODE_DUPLICATE` (checked before reachability).
`aliasUnequalNodePayload` instead gives one unequal record an already-used ID;
alias detection precedes ID-set contiguity, so its exact outcome is
`ERR_NODE_ID_ALIAS`. `forwardNodeReference` changes one child to an in-range ID
not smaller than its parent; `danglingNodeReference` changes one child/root to
ID `n`. No fault constructor is reused for another oracle.

Run twice serially and once concurrently. Full raw payload, artifact, and
receipt bytes are **not** expected to match because `Origin.invocationId`, raw
payload digest, and receipt invocation binding are deliberately volatile and
must remain published. Instead define one test-only determinism projection:
take the fully validated, canonical-ID-remapped `RawSuccess` JSON object used as
artifact `payload`; replace only `origin.invocationId`'s string value with the
literal `__cabol_invocation__`; retain every field/key including the
`invocationId` key; encode with the exact canonical JSON rule in §7.1. Call
those bytes `determinismCore`. `determinismCore` must be byte-identical across
S3-2 through S3-6. For each unprojected artifact, independently require its
actual invocation ID, raw digest/length, path, and receipt binding to match its
own row. The projection is never emitted, published, hashed into a receipt, or
described as artifact bytes.

No invocation may share events, binders, children, failure, or output paths.

Concurrency uses two separately charged manager-launched processes, not an
in-process concurrent `TermElabM` harness and not one shell command hiding two
generated-code invocations. S3-5 and S3-6 each execute exactly one generated
fixture, wait on the same manager-created barrier directory, use distinct
raw/output paths and invocation IDs, and overlap until both barrier tokens
exist. The manager starts both sessions without waiting for S3-5, then waits for
both; each independently records one charge. A bounded pure-Python postcheck
verifies overlap and isolation. Every S3 invocation also emits the same
unmutated positive fixture before its assigned runtime variants, so the exact
`determinismCore` projection is compared across S3-2 through S3-6 without extra
generated runs.

### S4 — publication and receipt policy

The strict parser/validator/canonicalizer accepted in S1 is reused. S4 TDD adds
safe publication, exactly-one-winner same-target race, path
escapes, symlinks/directories/pre-existing targets, injected post-open cleanup,
artifact-without-receipt unaccepted state, receipt failure, validated nonempty
failure receipt, digest/length mismatch, unknown/duplicate fields, content
stable ordering, Python add-nothing, and Wave-11A/B cross-schema rejection.

S4 PASS requires all S1-S4 source/fixture tests from a clean lane, shell/Python
syntax, deterministic bytes, `git diff --check`, prohibited identity/proof/
attribution scans, and a fresh Sol-xhigh review before S5.

## 9. Frozen charged-command ledger

Every Lean, Lake, generated-Lean compilation, or preparation invocation is one
charge even when hidden in a script. A malformed/failed invocation counts.
No command may contain multiple underlying charged invocations. Each test mode
must print its single expanded invocation before launch. The manager will audit
literal subprocesses, not Luna's summary.

All commands use live output (`tee`/line buffering) and a hard outer timeout.
The rejected Wave-10R wrapper is forbidden. Do not run a charged command before
its red source exists. Do not rerun an unchanged failure.

The only authorized S1-S3 charged slots are:

| Slot | Exact top-level command | Intent |
|---|---|---|
| S1-1 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s1-red` | exact connected loose-bvar unknown-API red |
| S1-2 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s1-green` | core generated Lean compile |
| S1-3 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s1-matrix` | consolidated core positives/negatives |
| S1-4 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s1-repair` | one diagnosed post-change repair only |
| S2-1 | `timeout 180 scripts/test_blaster_cek_prefix_trace.sh --charged s2-overlay-red` | one core-only overlay generation, leaving exact line-562 producer untagged |
| S2-2 | `timeout 180 scripts/test_blaster_cek_prefix_trace.sh --charged s2-compile-red` | exact mandatory-stop-tag compile red |
| S2-3 | `timeout 180 scripts/test_blaster_cek_prefix_trace.sh --charged s2-overlay-green` | one complete overlay generation after source repair |
| S2-4 | `timeout 180 scripts/test_blaster_cek_prefix_trace.sh --charged s2-compile-green` | complete generated prep compile |
| S3-1 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s3-red` | connected runtime missing-successor red |
| S3-2 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s3-green` | live fixture compile/run |
| S3-3 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s3-negative-a` | first runtime mutation group |
| S3-4 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s3-negative-b` | second runtime mutation group |
| S3-5 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s3-concurrent-a --barrier /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s3-barrier` | concurrent peer A; one live invocation |
| S3-6 | `timeout 120 scripts/test_blaster_cek_prefix_trace.sh --charged s3-concurrent-b --barrier /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s3-barrier` | concurrent peer B; one live invocation |

The single charged subprocess for each slot is literal below. All Lean rows run
with cwd `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-test-workspace-frozen`.

Every S3 row exports these exact common bindings before its one subprocess:

```text
BLASTER_CEK_PREFIX_RAW_PATH=raw/success.sexpr
BLASTER_CEK_PREFIX_FAILURE_RAW_PATH=raw/failure.sexpr
BLASTER_CEK_PREFIX_ARTIFACT_PATH=artifact/cabol-cek-prefix-v1.json
BLASTER_CEK_PREFIX_RECEIPT_PATH=receipt/cabol-cek-prefix-v1.receipt.json
BLASTER_CEK_PREFIX_FAILURE_RECEIPT_PATH=receipt/cabol-cek-prefix-failure-v1.receipt.json
BLASTER_CEK_PREFIX_PIN_PLUTUSCORE=0cc9b4604afc33eb3df9c1d44faeeadf63044869
BLASTER_CEK_PREFIX_PIN_BLASTER=402f6d22c1fc42e6e26255faac77e15b2450e4ab
BLASTER_CEK_PREFIX_PIN_CARDANO_LEDGER_API=577e3eb03b5be09354cfdb1c0d0c12e9e16541a0
BLASTER_CEK_PREFIX_PIN_LEAN=leanprover/lean4:v4.24.0
BLASTER_CEK_PREFIX_PIN_WORKSPACE_SNAPSHOT=sha256:578a14c4b4a4d43fe643e35408f50ee1a4ffd06cbf8b85ccd8bc11fcd23f389a:161765359:3440
BLASTER_CEK_PREFIX_RUNNER_ID=<the exact sha256:hex:bytes value derived by §4.5, atomically recorded in the prelaunch ledger>
```

The last value is dynamic only because Luna will edit the runner; its algorithm
and representation are frozen, and the test wrapper must derive/export/record
it before ledger launch. The six row-specific bindings are exact:

```text
S3-1: BLASTER_CEK_PREFIX_OUTPUT_ROOT=/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/output/s3-red
      BLASTER_CEK_PREFIX_INVOCATION_ID=s3-red
S3-2: BLASTER_CEK_PREFIX_OUTPUT_ROOT=/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/output/s3-green
      BLASTER_CEK_PREFIX_INVOCATION_ID=s3-green
S3-3: BLASTER_CEK_PREFIX_OUTPUT_ROOT=/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/output/s3-negative-a
      BLASTER_CEK_PREFIX_INVOCATION_ID=s3-negative-a
S3-4: BLASTER_CEK_PREFIX_OUTPUT_ROOT=/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/output/s3-negative-b
      BLASTER_CEK_PREFIX_INVOCATION_ID=s3-negative-b
S3-5: BLASTER_CEK_PREFIX_OUTPUT_ROOT=/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/output/s3-concurrent-a
      BLASTER_CEK_PREFIX_INVOCATION_ID=s3-concurrent-a
S3-6: BLASTER_CEK_PREFIX_OUTPUT_ROOT=/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/output/s3-concurrent-b
      BLASTER_CEK_PREFIX_INVOCATION_ID=s3-concurrent-b
```

| Slot | Environment | Exact single charged subprocess argv |
|---|---|---|
| S1-1 | `CABOL_PREFIX_TEST_PHASE=red` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/cabol_prefix_obs.lean.fragment` |
| S1-2 | `CABOL_PREFIX_TEST_PHASE=green` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/cabol_prefix_obs.lean.fragment` |
| S1-3 | `CABOL_PREFIX_TEST_PHASE=matrix` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/cabol_prefix_obs.lean.fragment` |
| S1-4 | `CABOL_PREFIX_TEST_PHASE=repair` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/cabol_prefix_obs.lean.fragment` |
| S2-1 | none | `/usr/bin/python3 /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/blaster_cek_prefix_overlay.py --input /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-test-workspace-frozen/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean --base-patch /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/blaster_prep_cek.patch --obs-fragment /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/cabol_prefix_obs.lean.fragment --selftest-fragment /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/cabol_prefix_selftest.lean.fragment --output /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-red/PreProcess.lean --phase core-only` |
| S2-2 | none | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 170 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-red/PreProcess.lean` |
| S2-3 | none | `/usr/bin/python3 /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/blaster_cek_prefix_overlay.py --input /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-test-workspace-frozen/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean --base-patch /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/blaster_prep_cek.patch --obs-fragment /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/cabol_prefix_obs.lean.fragment --selftest-fragment /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/cabol_prefix_selftest.lean.fragment --output /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-green/PreProcess.lean --phase full` |
| S2-4 | none | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 170 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-green/PreProcess.lean` |
| S3-1 | `CABOL_PREFIX_FIXTURE_CASE=missing-successor` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-green/PreProcess.lean` |
| S3-2 | `CABOL_PREFIX_FIXTURE_CASE=positive` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-green/PreProcess.lean` |
| S3-3 | `CABOL_PREFIX_FIXTURE_CASE=negative-a` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-green/PreProcess.lean` |
| S3-4 | `CABOL_PREFIX_FIXTURE_CASE=negative-b` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-green/PreProcess.lean` |
| S3-5 | `CABOL_PREFIX_FIXTURE_CASE=concurrent CABOL_PREFIX_FIXTURE_PEER=a CABOL_PREFIX_FIXTURE_BARRIER=/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s3-barrier` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-green/PreProcess.lean` |
| S3-6 | `CABOL_PREFIX_FIXTURE_CASE=concurrent CABOL_PREFIX_FIXTURE_PEER=b CABOL_PREFIX_FIXTURE_BARRIER=/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s3-barrier` | `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 110 -- lake env lean /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/s2-green/PreProcess.lean` |

The source fragment is directly compilable Lean; S1 performs no generation.
S2-1/S2-3 each perform the only generation for their output, and S2-2/S2-4
compile the already-generated file. S3 reuses the accepted S2-green file and
performs no generation. Each mode may then perform bounded pure-Python
validation. No charged mode may call `run_blaster_manifest.sh`,
`lake update`, dependency resolution, a second generator, a second Lean/Lake
process, or a product preparation. Default/log compatibility and manifest
mode-rejection checks are bounded pure shell/Python S2 checks after S2-4 and
launch no Lake/Lean/generator.

Before S1-1, the runner must verify without mutation that the manager-supplied
`BLASTER_CEK_PREFIX_TEST_WORKSPACE` (frozen for this lane as
`/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-test-workspace-frozen`)
has a pre-resolved `lake-manifest.json`, the
frozen Lean toolchain, and dependency revisions matching the preserved Stage-0
manifest. It must refuse the slot before ledger launch if any are absent. Test
sources and the generated `PreProcess.lean` live only in the lane's ignored
`.blaster-lake-cache/bank09-t0-r3-runtime/` copy; never patch the frozen
workspace. If implementation
cannot meet this literal expansion, stop and ask the manager to revise the
ledger **before** consuming a slot.

This setup is already completed in S0: the exact workspace is a lane-private
physical copy, not a symlink, and every copied file/directory is non-writable;
`.gitignore:47` ignores `.blaster-lake-cache/`. Its complete non-`.git` tree is
bound by the workspace-snapshot pin and algorithm in §4.5. Its
`lake-manifest.json` SHA-256 is
`70832b9f56de67e116987903aa35d55a4031b390722160234f9451a8b12ec8aa`,
its `lean-toolchain` SHA-256 is
`42779d67b81608af8a12aa4328d2ab47ca201925b3b2bd68369587b5340bb434`,
and its three HEADs are the exact source pin values above. Its intentionally
patched dependency sources and every existing `.olean` are therefore bound by
the complete snapshot digest rather than falsely described as clean commit
trees. Luna may verify/read but must neither replace permissions nor write into
the snapshot. The overlay reads its frozen input there and writes only to the
ignored runtime output paths. A changed byte, entry count, file-byte count,
symlink count, pin, or writable snapshot entry refuses the slot before ledger
reservation; do not repair the snapshot in place.

Caps:

- S1: 4 charges, 120 seconds each, 360 seconds cumulative;
- S2: 4 charges, 180 seconds each, 600 seconds cumulative;
- S3: 6 charges, 120 seconds each, 600 seconds cumulative;
- S1-S4: 14 charges, 1,560 seconds cumulative;
- S4: no charged invocation; bounded pure Python/shell only.

Run every charged top-level command through a lane-local atomic prelaunch
ledger owned by the test runner. Under an exclusive ledger lock, atomically
record: schema, slot, stage, exact top-level command, expanded underlying argv,
UTC prelaunch timestamp, per-command limit, charge count `1`, stage charge and
elapsed totals before launch, global charge and elapsed totals before launch,
and `launched=false`; atomically switch to `launched=true` immediately before
execution. After the process, atomically append start/end timestamps, elapsed
milliseconds, exit/status, expected-oracle category, oracle match, stage totals
after, and global totals after. Refuse duplicate slots, unlisted modes, an
underlying argv containing `lake update` or `run_blaster_manifest.sh`, and any
launch which would exceed a stage/global charge or elapsed cap. The ledger
belongs under ignored `.blaster-lake-cache/bank09-t0-r3-runtime/`, not evidence or tracked files.

Concurrency has an additional atomic reservation gate. Before either S3-5 or
S3-6 starts, one exclusive transaction reserves **two charges and 240 seconds**
of pending S3/global budget and creates both pending slot records. If the
remaining stage or global budget cannot cover the full pair, neither launches
and S3 stops. S3-5 and S3-6 may only flip their pre-reserved record to launched;
ordinary prelaunch accounting treats all pending reservations as already
consumed, so a race cannot overbook. After both end, one transaction converts
the two 120-second reservations to their actual elapsed totals and releases
only the unused difference. If either peer never launches or its outer timeout
fires, preserve both records and stop S3; do not start a replacement peer.

S5 is not authorized by this work order. Do not run bank-09 preparation,
`run_blaster_bank09_prefix_trace.sh`, Theorems, PreparedDeep, PropSpecDeep,
Obligations, UniversalLift, or any product replay.

Lightweight commands may include bounded `bash -n`, `python3 -m py_compile`
with a temporary cache, pure Python tests, `git diff --check`, `rg`, hashes,
and status/diff inspection. They may not generate or compile Lean.

## 10. Attempt, commit, and reporting law

This is Luna attempt 1 of at most 2; outer dispatcher cap is 1,800 seconds per
attempt and 3,600 seconds total. Do not recursively dispatch another model or
agent. Do not commit: linked-worktree Git metadata may be outside the worker's
sandbox, and the manager owns commits only after independent gates.

Implement by stages; stop at the first cap or exact frontier. Never weaken an
existing test. Every bug gets a red/green regression where a seam exists.

At completion report:

- exact start/end HEAD, branch, status;
- all changed/untracked paths and ACL check;
- each charged slot with expanded invocation, time, exit, and whether its
  expected red/green reason matched;
- every lightweight command with cap/exit;
- generated Lean paths inspected;
- positive and negative results individually;
- source/fixture/payload hashes where produced;
- first exact frontier and remaining dirt; and
- explicit confirmation of no bank-09 replay, push, deployment, or commit.

Dispatcher exit 0 is not acceptance. The manager and fresh Sol reviewers decide
whether any result passes. Never add `Co-authored-by`, `Generated-by`,
`Assisted-by`, or analogous attribution.

## 11. Absolute prohibitions

- no R2 source reuse;
- no controller implementation;
- no global observation state or log parsing;
- no pretty/pointer/hash/digest expression identity;
- no fabricated stop, Error reason, origin, equality, or event;
- no hard-coded live facts when the live value is available;
- no lossy `.mdata` handling;
- no hand-authored accepted fixture disconnected from Lean;
- no unsafe declaration, unchecked `addDecl`, `sorry`, `admit`, axiom,
  `native_decide`, native oracle, solver/model proof, or `blasterProven`;
- no old trace/legacy-list composition;
- no Isolation-A or theorem/hypothesis weakening;
- no unbounded Lean/Lake or command-accounting evasion;
- no resource claim through the rejected wrapper;
- no unrelated cleanup/reset/deletion;
- no push, deployment, force-push, or attribution trailer.

Formal honesty dominates apparent progress.

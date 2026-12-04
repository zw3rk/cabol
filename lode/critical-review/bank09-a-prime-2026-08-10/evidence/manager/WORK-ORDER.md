# WORK ORDER: Blaster Wave-12 bank-09 A-prime staged refinement

Issued: 2026-08-11

Controller base: `84f3ec863f0c4991f04e7f795f99b743e5d7018a`

Lane: `/Users/angerman/Projects/zw3rk/cabol-bank09-a-prime`

Branch: `blaster/bank09-a-prime-20260810`

Implementer: `gpt-5.6-luna`, mode `impl`, effort `high`

This is the only implementation lane. Do not work in the controller or any
B-T0 worktree. Do not push or deploy.

## 1. Result sought

Build the smallest kernel-checked chain from the untouched imported bank-09
product declaration through its exact root `cabolRunDataListOpResidual` and
the two representative/pin NullList reductions. First test exact starting-state
equality. If it is false or does not close within its cap, continue with bounded,
fuel-consuming named CEK cutpoints. Attempt the exact 3x2 success-congruence
theorem only if the chain reaches it within the frozen limits.

T0 remains `DEFERRED-MEASUREMENT`. It is diagnostic only and is not a proof
premise. Do not retry, copy, patch, resume, or otherwise reuse any B-T0
implementation source or worktree.

Do not build a symbolic CEK. Do not run `Theorems`, `TheoremsDeep`,
`PreparedDeep`, `PropSpecDeep`, full generated `Obligations`, or
`UniversalLift`.

## 2. Immutable claim boundary

- `productClosed = 24/24`.
- residual Universal Lift = `6/7`.
- bank-09 Universal Lift = `trusted-digest-only`.
- bank-09 free leaf = `hard-deferred-by-proof`.
- Wave-9/H1 = `DEFERRED`, not falsified.
- B-R0 still requires a user-approved containment architecture.
- B-T0-R3 = `DEFERRED-MEASUREMENT`; no prefix artifact exists.
- B-C1 is incomplete.
- symbolic CEK is not started.
- `.prop`/`.exec` bridge is absent.

A timeout, cap crossing, implementation error, unsupported helper, or failed
tactic is `DEFERRED`, never falsification.

## 3. Frozen anchor and tool inputs

Imported declaration:

```text
CabolBlaster.Prepared.
  applied_bank_09_twin_bank_double_satisfaction_defect.prop
```

Exact type:

```lean
CardanoLedgerApi.V3.ScriptContext ->
  PlutusCore.UPLC.CekMachine.State
```

Anchor requirements:

- body repr: 4,456,457 bytes;
- body SHA-256:
  `5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917`;
- `Prepared.olean` SHA-256:
  `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005`;
- root helper/fuel/op: `cabolRunDataListOpResidual`, `9776`, natural `2`;
- allowed axioms: `{propext, Classical.choice, Quot.sound}`;
- pins: PlutusCore `0cc9b4604afc33eb3df9c1d44faeeadf63044869`,
  Blaster `402f6d22c1fc42e6e26255faac77e15b2450e4ab`,
  CardanoLedgerApi `577e3eb03b5be09354cfdb1c0d0c12e9e16541a0`,
  Lean `leanprover/lean4:v4.24.0`.

Use this frozen compiler binary only for the one project-generation charge:

```text
/Users/angerman/Projects/zw3rk/cabol/_build/default/src/cabol.exe
SHA-256 983621dcee47b19989cad3b558e5926ac4a35bc1b942b4b633891328f5b8cbd1
```

Use this already-realized dependency closure directly:

```text
/nix/store/1agwazg9ib5dsi0qwicjwq6irn506qk9-cabol-blaster-lean-deps-v4.24.0
lake-manifest SHA-256
7dde29d39d9d783694e000fdbcf3675945e87c66007037cb47ea0b07469ab192
```

Use this Lake binary:

```text
/nix/store/9yqfk4j4ax9npy258c7sf0jmwipz36dv-cabol-blaster-proof-tools/bin/lake
SHA-256 e31f24a67f16a10b9f1a296831e73426d27bc482bc411e13d2e8849be749729d
```

Never run `lake update`. Never use `run_blaster_manifest.sh` in the semantic
lane: it hides both `lake update` and `lake build` and would violate the
ledger. Copy the realized `vendor/`, root `lake-manifest.json`, and
`lean-toolchain` into the private generated project, make them writable, and
write the same path-dependency lakefile shape used by the product runner. All
subsequent semantic commands are one direct, bounded `lake build` each.

The single generated project must live outside the repository in a unique
manager-visible directory named by the runner. It may persist for review.
Never operate in a pre-existing path. Record its path and full source hashes.

The effective local semantic inputs are also frozen. Verify these hashes
before setup and record them in the setup receipt:

```text
scripts/blaster_prep_cek.patch
  f3a8d7905b5789c27555935de2fefc2755bcb283c4ecd1f8315055645dcd5b97
scripts/cabol_residual_eq_lemmas.lean.fragment
  d42d893c11562d72cfe8f111a1551ffa655cc8000aa9bbded783953d0dfe9ee6
scripts/cabol_cek_runsteps_succ.lean.fragment
  b4befb7111bacd53f58195661ca11c0ba0f05972ad910b613d4d3b37966f05ec
scripts/cabol_cek_step_lemmas.lean.fragment
  263569c02c580901c961e0ce5ff6929d2343cddc922d2ef233760109774b3220
scripts/cabol_cek_data_list_eval.lean.fragment
  4719c43d53393c9bd7279a184c01f2066e8a8ba3674e45ad612ee212db70fa0c
```

The realized dependency sources must match:

```text
PlutusCore/UPLC/CekMachine.lean
  e09807d4b428fee77938340129b5ebed59caf73455ffba4d2c0f628046ef5a2a
PlutusCore/UPLC/PreProcess.lean
  a3a3d658195d11949d051c60226d37331cede423432f592938678eaacb2c8b98
PlutusCore/UPLC/CekValue.lean
  368d23f5cfc9b9ed533a861aa34e5176887f9017d6f9bb1524050615f5a5fba4
PlutusCore/Data.lean
  5c0f71fc4845a12c42605cc71f43fc9a8667e1b096be1efee211b071a072e23e
CardanoLedgerApi/V3/Contexts.lean
  82012978d3b449700ce57ef3ff10031575abbe23a1c5c89466abbb4db38d3341
```

After the one `cabol compile --blaster` generation, and before the first Lake
command:

1. verify the generated source manifest pins and FQN;
2. require generated `Prepared.lean` to be byte-identical to the preserved
   Stage-0 `Prepared.lean`;
3. copy the preserved `Prepared.olean` only if its complete dependency hashes
   load under the direct path-dependency project; otherwise build the
   byte-identical source once in A1 and require the new olean digest to equal
   the frozen digest;
4. reject any source, olean, body, type, module, safety, pin, or digest drift.

Do not call a merely equivalent fresh declaration the anchor. The theorem LHS
must remain the exact origin-qualified imported FQN.

## 4. Frozen repository ACL

Luna may modify only:

```text
scripts/run_blaster_bank09_a_prime.sh
scripts/test_blaster_bank09_a_prime.sh
test/blaster_bank09_a_prime/Common.lean
test/blaster_bank09_a_prime/ObservationEquations.lean
test/blaster_bank09_a_prime/RootEmitter.lean
test/blaster_bank09_a_prime/ImportedRoot.lean
test/blaster_bank09_a_prime/RootQualification.lean
test/blaster_bank09_a_prime/NullListRefinement.lean
test/blaster_bank09_a_prime/StartStateShortcut.lean
test/blaster_bank09_a_prime/RunStepsAdvance.lean
test/blaster_bank09_a_prime/ContinuationLadder.lean
test/blaster_bank09_a_prime/AxiomAudit.lean
test/blaster_bank09_a_prime/All.lean
```

The A4/axiom/all paths may remain absent when an earlier gate stops.
No other repository path may change. Generated project files, raw logs, and
ledger entries live under the untracked manager directory
`.glm-wo/bank09-a-prime/` or the unique external generated project. Managers,
not Luna, own durable dossiers, receipts, and status documents.

Do not modify the existing deep-pin fixtures. Copy these unchanged into the
private generated project as needed:

```text
test/blaster_bank09_deep_pin/PinnedConversion.lean
test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean
```

Do not import `DecisionDagCore`; it is not part of the proof chain.

## 5. Frozen module and runner contract

The test modules form one forward chain:

```text
Common -> ObservationEquations
  -> RootEmitter -> ImportedRoot -> RootQualification
  -> NullListRefinement
  -> StartStateShortcut
  -> RunStepsAdvance (only if needed)
  -> ContinuationLadder (only after A3)
  -> AxiomAudit
  -> All
```

`scripts/run_blaster_bank09_a_prime.sh` must support exactly these bounded
manager operations:

```text
setup
build <slot> <target> <wall-seconds>
status
```

`setup` performs only the one frozen `cabol compile --blaster` generation,
dependency-closure copy, source/provenance checks, and fixture copies. It must
atomically reserve `a0-setup` before launch.

`build` must atomically reserve the named unused ledger slot before directly
executing exactly one Lake command through:

```text
scripts/run_lake_timeout.sh <wall-seconds> --
  /nix/store/9yq...-cabol-blaster-proof-tools/bin/lake build <target>
```

It must record exact argv, target, start/end timestamps, cap, exit, elapsed,
project path, base/tip, and log path. It must reject an unknown/used slot,
wrong target, wrong cap, missing setup receipt, changed tool/input hash, or
pre-existing output. No command grouping, `sh -c`, `make`, nested runner,
second Lake command, background job, or implicit update is allowed.

`status` is read-only and prints the ledger and lane dirt.

The runner and test must fail closed if one Lake command launches another
top-level Lake command. Ordinary child `lean` processes of that one Lake build
do not add charges; a second explicit Lake/Lean/preparation/generator argv does.

The manager will add the self-documenting Make target after independent
acceptance. Luna must not edit `Makefile`. The script's default mode must run
only the structural/static suite. A live mode may execute only an explicit
unused semantic or V slot.

## 6. Exact charge ledger

The semantic ceiling is 18 commands / 2,900 seconds. Stage caps are inclusive
of setup, red, green, mutation, emitter, and proof work. The first limit stops
the lane. Slots cannot move between stages.

```text
A0  a0-setup       generated project                        120s
    a0-build       A0 consolidated build                    120s
    cap: 2 commands, 200s cumulative

A1  a1-red         red qualification of absent/rejecting emitter 180s
    a1-green       root emitter + theorem + in-module negatives  180s
    a1-revision    one diagnosed source revision (optional)      180s
    a1-audit       consolidated provenance/mutation/axiom build   60s
    cap: 4 commands, 600s cumulative

A2  a2-red         red two-sided/spine controls              180s
    a2-green       two-sided NullList refinement             180s
    a2-revision    one diagnosed revision (optional)         180s
    a2-audit       consolidated mutation/axiom build          60s
    cap: 4 commands, 600s cumulative

A3  a3-red         fixed-target reachable-state mutation     120s
    a3-attempt     exact whole-state theorem or checked no-go 180s
    cap: 2 commands, 300s cumulative

A4  a4-seam        direct seam or qualified `advance`        240s
    a4-first       first representative cutpoint             240s
    a4-first-fix   one diagnosed first-cutpoint revision     240s
    a4-pin         corresponding pin cutpoint                240s
    a4-branch      first real gate/branch and mutations       120s
    a4-finish      optional exact theorem / final A4 audit    120s
    cap: 6 commands, 1,200s cumulative
```

The listed maxima sum to all 18 slots. Unused slots remain unused. A stage may
finish early. Do not borrow them. Do not rerun unchanged source. The setup
charge resolves the architecture review's accounting correction: no hidden
project-generation or `lake update` invocation exists outside these 18 slots.

Final verification has separate slots and cannot borrow from A0-A4:

```text
v1-clean     one direct consolidated clean A-prime Lake build 300s
v2-mutation  one consolidated live mutation matrix if needed 240s
v3-axioms    one authoritative collectAxioms build            180s
v4-reserved  one diagnosed verification repair only           180s
```

V cap: 4 commands / 900 seconds. Cleaning may remove only A-prime module
oleans in the private generated project; never the imported Prepared olean or
dependency closure. Static shell/JSON/digest/git checks do not consume V.

## 7. TDD and negative mechanism

Write every stage's red source and structural assertions before its product
implementation. Each red command must fail for the intended exact reason and
its log must name that reason. Missing imports, syntax errors, timeouts, and
unrelated elaboration failures are not accepted red results.

Prefer same-invocation in-module metaprogram rejection tests (`#guard_msgs` or
an equally checked command) so the consolidated green build checks mutations
without spending extra commands. All semantic mutations must hold the imported
LHS and theorem target fixed.

No string grep alone can establish a semantic mutation. Static grep is only a
supplementary prohibition or path guard.

## 8. A0: observations and premise role

Before importing `CabolBlaster.Prepared`, prove at symbolic `b0 b1 w`:

- exact values of all nine observations on representative and pin;
- first eight component equalities when true;
- both input balances are `some b0`;
- both output balances are `some b1`;
- whether attacker payment is definitionally equal for all parameters;
- whether full `bank09ObsEq` is equivalent to attacker-payment equality;
- retain `bank09_obs_eq_3x2_witness`;
- if full equality is not definitional, test observation-only `(0,0,1001)`.

Required theorem when true:

```lean
theorem bank09_rep_pin_obs_iff_attacker (b0 b1 w : Integer) :
  bank09ObsEq (bank09Rep b0 b1 w) (bank09Pin b0 b1 w) <->
    (bank09ProgramObs.ofContext (bank09Rep b0 b1 w)).attackerPayments =
    (bank09ProgramObs.ofContext (bank09Pin b0 b1 w)).attackerPayments := by
  ...
```

If it does not close, preserve exact components, retain full `hObs`, classify
only this shortcut `DEFERRED-SHORTCUT`, and continue. If all nine are
definitionally equal, record that `hObs` is non-load-bearing for this family;
do not fake a delete-premise negative.

## 9. A1: imported-root copy-then-rfl

Use `getConstInfoDefn` and `findModuleOf?`. Reject wrong FQN/type/module/safety,
current-module or shadow sources, levels, metavariables, loose bvars, changed
source/olean/body anchors, or regeneration drift.

Derive only these RHS factors from the imported `DefinitionVal.value`:

```lean
Bank09Root.stack  : ScriptContext -> Stack
Bank09Root.inputs : ScriptContext -> List Data
```

Emit safe, transparent, checked definitions. Then kernel-check:

```lean
theorem bank09_product_root (ctx : ScriptContext) :
  CabolBlaster.Prepared.
      applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx =
    cabolRunDataListOpResidual 9776
      (Bank09Root.stack ctx) 2 (Bank09Root.inputs ctx) := by
  rfl
```

Never generate both sides, recreate or alias the source, accept only
`isDefEq`, or use `addDeclWithoutChecking`. If hashing is absent, record a
source audit proving no hash-identity path. If hashing is present, use it only
as a bucket and exact-normalized recheck every hit.

In-module negatives must reject changed helper, fuel, op, stack, inputs,
shadow/current source, metavar, loose variable, unresolved level, and
same-hash/different-expression when hashing exists.

## 10. A2: independent two-sided helper refinement

Prove exact representative and pin nonempty spines independently. Use only
`bank09_product_root`, those spine theorems, and the durable
`cabolRunDataListOpResidual_null_cons` theorem to prove origin-qualified:

```lean
theorem bank09_rep_root_continue ... :
  productFQN.prop (bank09Rep b0 b1 w) =
    cabolContinueValue 9776 (Bank09Root.stack (bank09Rep b0 b1 w))
      (CekValue.VCon (Const.Bool false)) := by ...

theorem bank09_pin_root_continue ... :
  productFQN.prop (bank09Pin b0 b1 w) =
    cabolContinueValue 9776 (Bank09Root.stack (bank09Pin b0 b1 w))
      (CekValue.VCon (Const.Bool false)) := by ...
```

The actual statements must spell the full imported FQN.

Negatives: `[]` must not retain false and must select true when checked;
changed op/fuel/reachable stack/input breaks the fixed equality. Untested
categories are reported untested. If either side cannot cross, stop before A3.

## 11. A3: exact state shortcut (expected negative)

Define the exact starting states after helper reduction and first write the
fixed-target reachable-state mutation red control. Attempt:

```lean
theorem bank09_start_state_eq (b0 b1 w : Integer)
    (hObs : bank09ObsEq (bank09Rep b0 b1 w) (bank09Pin b0 b1 w)) :
  Bank09Start.rep b0 b1 w = Bank09Start.pin b0 b1 w := by ...
```

The architecture review expects this to be false: the existing closed
`(0,0,1)` observation witness relates a two-output representative to a
three-output pin, while the root stack retains raw encoded context/output
structure. Treat exact kernel rejection or a checked counterexample as
`NOT-APPLICABLE`, not an architecture failure, and proceed to A4. First try to
prove the closed inequality
`Bank09Start.rep 0 0 1 != Bank09Start.pin 0 0 1` at one exact differing
reachable position. If that checks, do not spend the second slot on the
universal equality. If the inequality is too expensive, classify only the
shortcut `DEFERRED-SHORTCUT` and continue. Never weaken this to equal
head/hash/text.

Only if exact equality checks may you derive run congruence with `congrArg` and
skip A4 after closing all relevant theorem/mutation/axiom gates.

## 12. A4: bounded continuation ladder

Use the pinned concrete CEK and checked equations already provided by the
product bridge fragments. Never state the false nested equation

```lean
runSteps sv s (m+n) = runSteps sv (runSteps sv s m) n
```

Prefer direct checked equations

```lean
runSteps sv s (remaining + consumed) = runSteps sv s' remaining
```

or introduce transparent terminal-aware `advance` only if it reduces actual
proof work and prove its general bridge. Qualification must check zero
preservation, Halt/Error absorption, pinned nonterminal zero-fuel Error, and a
positive constant example distinguishing the false nested equation.

Do not import or invoke `scripts/cabol_cek_force_crush.lean.fragment`: it
contains prohibited `native_decide`. Reuse only the safe force-step theorems
from `cabol_cek_step_lemmas.lean.fragment` and other individually audited safe
equations.

Every accepted checkpoint must be tied transitively to both A2 imported
chains, record exact states/fuel, consume positive fuel or discharge a named
suspension, preserve branches and Halt/Error, and kernel-check independently
of generator output.

Hard A4 caps:

- 1,024 proven fuel decrement per root-to-leaf path per side;
- 32 checkpoints;
- 16 symbolic branches;
- 128 leaves;
- 4 MiB generated Lean;
- chunk size initially <= 200; halve only after diagnosis;
- stage ledger above, no cap increase.

A4 `PASS-SCOPED` needs helper elimination, positive checked fuel on both
sides, and at least one named real bank-09 gate/observation boundary on both
sides with the same derived machinery. Mutate each reached category; mark
absent categories untested. Record deterministic alpha/reordering controls,
sizes/depths, fuel, branches, leaves, and axioms.

Stop `DEFERRED` at the first missing semantic equation, cap, unstable gate,
superlinear branch growth, or checkpoint failure after one diagnosed revision.
Do not implement symbolic CEK.

If all ten gates and the exact theorem naturally close within the same A4
slots, the final theorem must use the full origin-qualified product on both
sides and explicitly transport through full `hObs`. A checked Halt/Error tree
is a decision tree, not a free-leaf result.

## 13. Trust scan and acceptance

For every exported definition and theorem, use authoritative
`Lean.collectAxioms` and require a subset of
`{propext, Classical.choice, Quot.sound}`. Reject `sorry`, `admit`, new axioms,
unsafe declarations, `native_decide`, native oracles, `blasterProven`,
`addDeclWithoutChecking`, generated full/source hypotheses, forbidden imports,
external solver/model acceptance, hand-authored predicates on both sides, or
hash/JSON/trace evidence as proof.

Run `git diff --check`, ACL, trailer, unsafe/prohibited-proof, import, and dirt
scans after every candidate. Do not commit until the manager independently
accepts a gate. Luna may make focused commits, but dispatcher exit 0 and a
self-report are not acceptance. No attribution trailers.

Final manager checks include the smallest applicable bounded commands from the
active goal. Default static targets do not spend semantic/V slots. Report every
skipped live target and its exact reason.

## 14. Required Luna report

Return:

1. start/end timestamps, base/tip, commits, and exact changed paths;
2. exact setup path, tool/input hashes, generated source/olean/body hashes;
3. every ledger slot, argv, cap, exit, elapsed, and log;
4. A0/A1/A2/A3/A4 classifications and first frontier;
5. exact theorem names, axiom sets, mutations, deterministic controls, and
   measurements;
6. full `git status --short`, `git diff --stat`, and residual dirt;
7. explicit no-push/no-deployment/no-attribution confirmation.

Stop and report instead of guessing if any source, provenance, ledger, ACL, or
trust condition is ambiguous.

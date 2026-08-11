## Verdict: CONDITIONAL PASS

The A-prime architecture is sound through A0–A2. A4 uses the correct pinned CEK semantics. A3 is an expected negative: whole-state equality is structurally false for the witnessed representative/pin pair. Dispatch Luna only after the manager corrects the setup/command ledger and freezes the narrow ACL below.

### 1. Pinned boundary and provenance

The reviewed anchor is exactly:

```text
CabolBlaster.Prepared.
  applied_bank_09_twin_bank_double_satisfaction_defect.prop
```

with type `ScriptContext → State`, body size 13,645, depth about 146, representation size 4,456,457 bytes, representation SHA-256 `5b9034…5917`, and `Prepared.olean` SHA-256 `9385d3…005`. These values and the dependency pins are recorded in [the Stage-0 closeout](</Users/angerman/Projects/zw3rk/cabol/lode/critical-review/bank09-symbolic-cek-2026-08-08/README.md:52>) and [the preserved observation record](</Users/angerman/Projects/zw3rk/cabol/lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/controller-observations.json:37>).

Important qualification: the raw anchor-inspection transcript was not preserved; the dossier says so explicitly at `controller-observations.json:5-8,37-39`. A1 must therefore revalidate the installed declaration, not accept the hashes alone.

Exact pins:

- PlutusCore `0cc9b4604afc33eb3df9c1d44faeeadf63044869`
- Blaster `402f6d22c1fc42e6e26255faac77e15b2450e4ab`
- CardanoLedgerApi `577e3eb03b5be09354cfdb1c0d0c12e9e16541a0`
- Lean 4.24.0

The local preparation patch is also part of the effective semantics. At review time, `scripts/blaster_prep_cek.patch` had SHA-256 `f3a8d7905b5789c27555935de2fefc2755bcb283c4ecd1f8315055645dcd5b97`, introduced in its current trampoline form by commit `5cb90c553`. The work order must pin all applied local patch/fragment hashes, not only the three upstream Git revisions. The current `.blaster-lake-cache` dependency trees are modified by bridge patches and are not a pristine provenance source.

T0 remains diagnostic only. The active prompt explicitly decouples A-prime from it at [lines 1–12](</Users/angerman/.codex/attachments/51757548-3772-4ed2-b510-f6a099840471/pasted-text-1.txt:1>) and [215–218](</Users/angerman/.codex/attachments/51757548-3772-4ed2-b510-f6a099840471/pasted-text-1.txt:215>). Commit `5f21048e2` records the T0 no-artifact boundary; `ab9fa8970` repairs its evidence manifest.

### 2. A0–A4 assessment

| Stage | Decision | Assessment |
|---|---|---|
| A0 observations | PASS expected | Small, independent, and definition-driven |
| A1 imported root | PASS feasible | Use a bank-09-specific direct spine extractor and ordinary `rfl` theorem |
| A2 NullList | PASS expected | Both input lists are definitionally nonempty |
| A3 whole state | FAIL as universal shortcut | Raw output structures differ despite `hObs` |
| A4 continuation | CONDITIONAL PASS | Sound with direct fixed chunks or proved `advance`; expected execution path |

#### A0: exact expected equations

From [the representative definition](</Users/angerman/Projects/zw3rk/cabol/test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean:126>), [the pin](</Users/angerman/Projects/zw3rk/cabol/test/blaster_bank09_deep_pin/PinnedConversion.lean:78>), and the bounded address-count definition at [src/blaster_gen.ml:8990](</Users/angerman/Projects/zw3rk/cabol/src/blaster_gen.ml:8990>), the exact records should reduce to:

| Observation | Representative | Pin |
|---|---:|---:|
| `bankInputs` | 2 | 2 |
| `bankOutputs` | 1 | 1 |
| `accountInputs` | 1 | 1 |
| `accountOutputs` | 1 | 1 |
| `accountInputTokens` | 1 | 1 |
| `accountOutputTokens` | 1 | 1 |
| `accountInputBalance` | `some b0` | `some b0` |
| `accountOutputBalance` | `some b1` | `some b1` |
| `attackerPayments` | `if 1000 ≥ w then 1 else 0` | 1 |

The representative redeemer names the 1,000-lovelace bank continuation address as the attacker address (`ObsCongruenceProbeBase.lean:145-160`). The pin instead creates a separate attacker output containing exactly `w` lovelace (`PinnedConversion.lean:104-120`). Thus:

- the first eight components should be definitionally/propositionally equal;
- `bank09ObsEq rep pin` should be equivalent to attacker-payment equality;
- `hObs` is load-bearing at the observation boundary;
- `(0,0,1)` is the existing positive witness (`ObsCongruenceProbeBase.lean:176-184`);
- `(0,0,1001)` is the correct observation-level negative because `1000 ≥ 1001` is false while the pin’s `w ≥ w` is true.

Do not call the last item product divergence until the product chain reaches it.

#### A1: copy-then-`rfl` is feasible with a narrower design

The imported body is a single `ctx` lambda whose root is the four-argument application:

```lean
cabolRunDataListOpResidual 9776 stack 2 inputs
```

The preserved body and Wave-11C inventory establish this at [bank09-cek-trace README:19-58](</Users/angerman/Projects/zw3rk/cabol/lode/critical-review/bank09-cek-trace-2026-08-09/README.md:19>).

Use a bank-09-specific command that:

1. calls `getConstInfoDefn` for the exact FQN;
2. requires `findModuleOf? = CabolBlaster.Prepared`;
3. checks safe status, empty/expected levels, exact type, and no metavariables or loose variables;
4. opens the one lambda with `lambdaTelescope`;
5. checks the exact application head and exact fuel/op structure;
6. extracts only the stack and inputs arguments;
7. wraps each with `mkLambdaFVars`;
8. checks exact result types and closure;
9. installs only `Bank09Root.stack` and `Bank09Root.inputs` with safe `addDecl`;
10. leaves the theorem as ordinary source:

```lean
theorem bank09_product_root (ctx : ScriptContext) : ... := by
  rfl
```

This is safer than constructing the equality theorem in metaprogram code.

Do not copy the rejected Wave-10 generic factorizer. Its defects included a wrong `Eq`/`Eq.refl` construction, weak negative controls, missing provenance/axiom gates, and no progress invariant; see [the rejection at lines 33–50](</Users/angerman/Projects/zw3rk/cabol/lode/critical-review/bank09-symbolic-cek-2026-08-08/README.md:33>). Those failures did not test this much smaller two-factor hypothesis.

Avoid hashing entirely in A1. Then the hash-collision category is honestly absent.

#### A2: independently feasible on both sides

`txInfoInputsToListData` maps every input to Data at [V3 Contexts:478-496](</Users/angerman/Projects/zw3rk/cabol/.blaster-lake-cache/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V3/Contexts.lean:478>). Both contexts have the same three inputs `[bankIn0, bankIn1, accountIn]`; see `ObsCongruenceProbeBase.lean:136-160` and `PinnedConversion.lean:85-120`.

The exact helper semantics are:

- op 2 + empty list → `Bool true`
- op 2 + nonempty list → `Bool false`

at [blaster_prep_cek.patch:402-409](</Users/angerman/Projects/zw3rk/cabol/scripts/blaster_prep_cek.patch:402>), with the durable theorem at [cabol_residual_eq_lemmas:66-75](</Users/angerman/Projects/zw3rk/cabol/scripts/cabol_residual_eq_lemmas.lean.fragment:66>).

Separate representative and pin spine theorems followed by the two origin-qualified continuation equations should therefore be cheap and sound.

#### A3: whole-state equality should not be treated as a viable positive route

The active prompt already warns that the stack may retain the raw context and outputs at [lines 543–546](</Users/angerman/.codex/attachments/51757548-3772-4ed2-b510-f6a099840471/pasted-text-1.txt:543>). The preserved residual inventory is stronger: it records a large environment holding the full encoded context at [GAPS.md:539-550](</Users/angerman/Projects/zw3rk/cabol/lode/GAPS.md:539>).

The representative has two outputs. The pin has three. `IsData TxInfo` includes the complete output list at [V3 Contexts:538-558](</Users/angerman/Projects/zw3rk/cabol/.blaster-lake-cache/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V3/Contexts.lean:538>), and `IsData ScriptContext` includes the complete TxInfo and redeemer at [lines 618–628](</Users/angerman/Projects/zw3rk/cabol/.blaster-lake-cache/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V3/Contexts.lean:618>). The preserved root stack contains raw `txInfoOutputsToListData` occurrences.

Consequently, even the closed `(0,0,1)` pair has `hObs` by `rfl` while retaining different raw output lists. Equality of the nine observations cannot make those constructor spines equal.

Required correction:

- retain A3 as a red-first diagnostic;
- first try to prove the closed inequality
  `Bank09Start.rep 0 0 1 ≠ Bank09Start.pin 0 0 1` at one exact differing position;
- if that checks, classify A3 `NOT-APPLICABLE` and skip the universal equality attempt;
- if the inequality proof itself is too expensive, classify only the shortcut `DEFERRED-SHORTCUT` and continue to A4;
- never let A3 failure block A4.

#### A4: pinned fuel seam is sound

Pinned `runSteps` is terminal-absorbing and maps zero fuel on a nonterminal state to Error at [CekMachine.lean:241-247](</Users/angerman/Projects/zw3rk/cabol/.blaster-lake-cache/.lake/packages/PlutusCore/PlutusCore/UPLC/CekMachine.lean:241>). The nested monoid-like `runSteps` equation is false.

The prompt’s terminal-aware `advance` theorem is sound. Prefer the existing direct fixed-step equations where possible. The eight-step IfThenElse theorems already express the correct shape:

```lean
runSteps start (n + 8) = runSteps selectedState n
```

at [cabol_cek_runsteps_succ:99-179](</Users/angerman/Projects/zw3rk/cabol/scripts/cabol_cek_runsteps_succ.lean.fragment:99>).

Do not import or invoke `cabol_cek_force_crush.lean.fragment`: it calls prohibited `native_decide` at [lines 300–322](</Users/angerman/Projects/zw3rk/cabol/scripts/cabol_cek_force_crush.lean.fragment:300>) and [360–388](</Users/angerman/Projects/zw3rk/cabol/scripts/cabol_cek_force_crush.lean.fragment:360>). Reuse only the safe force-step theorems in `cabol_cek_step_lemmas.lean.fragment`.

A4 has a realistic PASS-SCOPED target: consume the initial false NullList result through the existing eight-step branch selection on each side and land at the first genuine bank-09 gate. Exact theorem completion inside 1,024 steps is possible but should not be predicted.

### 3. Required ledger correction before dispatch

This is the blocking work-order defect.

The A0–A4 maxima sum exactly to the global 18 charges. A fresh project also requires a counted generated-code invocation. The standard patched runner, in `BLASTER_LAKE_REUSE=0` mode, unconditionally runs:

1. `lake update`
2. each `lake build`

at [run_blaster_manifest.sh:9340-9356](</Users/angerman/Projects/zw3rk/cabol/scripts/run_blaster_manifest.sh:9340>). Specialized CEK patching forbids shared reuse at [9448-9461](</Users/angerman/Projects/zw3rk/cabol/scripts/run_blaster_manifest.sh:9448>). A script invocation must not be recorded as one charge when it launches both Lake commands.

Before dispatch, freeze:

- the exact pre-resolved dependency/project setup;
- every `cabol compile`, patch-generator, `lake update`, and `lake build` charge;
- the stage to which each charge belongs;
- the remaining proof-command allowance after setup;
- the exact first-build and clean-verification commands.

A workable shape is A0 command 1 = project generation and A0 command 2 = one direct bounded build against an already materialized, exact pre-resolved dependency snapshot. If that snapshot is absent or requires extra Nix/Lake/preparation commands, account for them and reduce later stage allowances. Do not place setup outside the ledger.

### 4. Frozen module and ACL recommendation

Luna write ACL:

```text
test/blaster_bank09_a_prime/**
scripts/run_blaster_bank09_a_prime.sh
scripts/test_blaster_bank09_a_prime.sh
```

Manager-only after review:

```text
Makefile
lode/critical-review/bank09-a-prime-2026-08-11/**
test/blaster_evidence/<new-a-prime-receipt>.json
lode/FULL-COMPLETION-STATUS.md
lode/BLASTER_NEXT.md
lode/GAPS.md
```

No edits to:

```text
test/blaster_bank09_deep_pin/**
scripts/blaster_prep_cek.patch
scripts/cabol_cek_*.lean.fragment
scripts/run_blaster_manifest.sh
.blaster-lake-cache/**
existing T0 dossiers/evidence/worktrees
src/**
language-family or Midnight paths
```

Recommended fixture modules:

```text
test/blaster_bank09_a_prime/
  Common.lean
  ObservationEquations.lean
  RootEmitter.lean
  ImportedRoot.lean
  RootQualification.lean
  NullListRefinement.lean
  StartStateShortcut.lean
  RunStepsAdvance.lean          # only if needed
  ContinuationLadder.lean       # only after A3
  AxiomAudit.lean
  All.lean
```

`RootEmitter.lean` must be bank-09-specific and emit only the two RHS factors. `ImportedRoot.lean` contains the ordinary origin-qualified `rfl` theorem. `RootQualification.lean` consolidates fixed-LHS negative checks in one Lean process without collapsing infrastructure failures into “expected rejection.”

The accepted Make target should be:

```text
test-blaster-bank09-a-prime
```

Its runner must print every underlying charged command, cap, start/end time, exit, project path, and ledger index.

### 5. Required mutation controls

- A0: positive `(0,0,1)` and false observation equality at `(0,0,1001)`.
- A1: fixed imported LHS with helper, fuel, op, stack, and input mutations; source-module/shadow rejection; metavar, loose-variable, and unresolved-level rejection. Record hashing as absent.
- A2: empty spine selects the true NullList branch; op/fuel/reachable stack/input mutations break the fixed equality.
- A3: closed reachable-state mutation and, preferably, the real representative/pin inequality at `(0,0,1)`.
- A4: pinned zero-fuel regression, terminal absorption, fixed-chunk fuel decrease, and mutations for every branch/helper/terminal category actually reached.
- All exported declarations: authoritative `Lean.collectAxioms`, not log inference, with subset `{propext, Classical.choice, Quot.sound}`.

### 6. Stale assumptions to exclude

- The quota/reset notes in `FULL-COMPLETION-STATUS.md:57-65` are stale by the user’s explicit current confirmation.
- The older B-T1 work order’s “accepted T0 first” dependency is superseded by the active A-prime prompt.
- The existing `ObsCongruenceProbe.lean` is historical only: it uses an unqualified product name and clears full `hObs` at [lines 27–41](</Users/angerman/Projects/zw3rk/cabol/test/blaster_bank09_deep_pin/ObsCongruenceProbe.lean:27>).
- The old Wave-10 factorization source is rejected forensic evidence, not reusable implementation.
- Current controller HEAD observed during review was `84f3ec863f0c4991f04e7f795f99b743e5d7018a`, not the older `ab9fa897` ledger checkpoint. Re-read HEAD immediately before lane creation.
- The existing `/Users/angerman/Projects/zw3rk/cabol-bank09-factorization` worktree is unrelated historical evidence. Do not reuse it.

Final classification: **CONDITIONAL PASS**. Freeze the corrected command accounting and the narrow module/ACL packet, then dispatch Luna. Expect A0/A1/A2 to pass, A3 to close as a negative shortcut result, and A4 to be the actual proof-producing experiment.

# R2: tactic `createPredQualifierAppAux` failure on opaque ScriptContext -> PubKeyHash external (upstream Blaster reproducer)

## Symptom

`CabolBlaster/Theorems.lean:107:4` — the `blaster (timeout: 3)` call —
fails fast with rc=1 (no Counterexample, no solver verdict):

```
error: CabolBlaster/Theorems.lean:107:4: createPredQualifierAppAux:
predicate declaration expected for
Lean.Expr.const `CardanoLedgerApi.V1.Credential.PubKeyHash []
```

Reproduced under the merged lane-93 branch (lane 95 + lane 97 codegen):
`evidence.log`, Theorems build 109 s wall, rc=1. Same site and text as
rounds r2/r3 (byte-identical failure).

The failure is inside upstream Blaster tactic preprocessing of
ledger-API model terms, not in our generator: the fixture is a
bare-ACCEPT program whose theorem is true except through the (now
lifted) S-02A datum-None slice.

## Trigger

The kept source hypothesis `hSource1`:

```
cabolTxSignedBy (cabolPubKeyHash_expected_signer ctx) ctx
```

with (generated `project/CabolBlaster/Spec.lean`):

```
opaque cabolPubKeyHash_expected_signer : ScriptContext -> PubKeyHash
```

(`cabolTxSignedBy` wraps it as a `Data.B` signer.) The tactic cannot
build a predicate qualifier for an uninterpreted function into the
structure type `Credential.PubKeyHash`. Legal Lean, true theorem; not a
generator defect. A generator-side workaround (opaque at ByteString and
wrap) exists but is a design choice, not a fix owed.

## Minimal input

- `source.cabol` — `test/contracts/blaster_external_parameters_theorem_test.cabol`.
- `project/` — the archived generated project as CABOL emitted it
  (bounds in `manifest.json`: prep-fuel 10000, solver-timeout 3,
  maxHeartbeats 80000000).
- `external-parameters.uplc` — the compiled validator.
- `evidence.log` — the full failing log.

## Exact command and wall-clock

```
cabol compile test/contracts/blaster_external_parameters_theorem_test.cabol \
  -o proj.uplc --blaster proj \
  --blaster-prep-fuel 10000 --blaster-solver-timeout 3
scripts/run_blaster_manifest.sh proj \
  CabolBlaster.Prepared CabolBlaster.Obligations CabolBlaster.Theorems \
  CabolBlaster.Diagnostics
```

Bounds: per-module lake bound 1200 s (`BLASTER_LAKE_TIMEOUT_SECONDS=1200`).
Observed: Theorems fails fast at the `blaster` call (109 s wall including
a warm Prepared/Obligations; the tactic error itself is immediate).

## Pristine deps (pins)

No CABOL patch was applied to the vendored Blaster: the runner's
`BLASTER_LAKE_*` patch flags default off. Vendor-tree sha256 from the
r4 generation provenance record:

- PlutusCoreBlaster rev `0cc9b4604afc33eb3df9c1d44faeeadf63044869`,
  tree sha256 `4f9a5bd036d65482ae43bb0d4339dc3d4871692649ac0291c1843b4781e53`
- CardanoLedgerApiBlaster rev `577e3eb03b5be09354cfdb1c0d0c12e9e16541a0`,
  tree sha256 `ebeeaaddc5b5b0a7846f8c19425d5f4a1c5d81349ec8119cda5b1ddba`
- Lean-blaster rev `402f6d22c1fc42e6e26255faac77e15b2450e4ab`,
  tree sha256 `09aa60ae8bbbe940a5c9efa160e12e216267ad3c97a93f48230e0c`
- Lean toolchain `leanprover/lean4:v4.24.0` (see `project/lean-toolchain`).

CABOL generator revision that emitted the project: `b71fa12b8`
(keeps-hypotheses proof scripts; generator byte-identical to r4's
`9d9ebff80`, plus a pins-only re-pin commit for merged lane-92/95
sources/codegen). Repo pins unchanged:
`src/blaster_scaffold_internal.ml:6-13`.

## Status

Not filed upstream. Do not file anything upstream (user decision
2026-11-14: keep them local).

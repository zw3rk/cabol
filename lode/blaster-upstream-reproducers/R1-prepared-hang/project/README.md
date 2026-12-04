# CABOL Blaster Project

Contract: `BLASTER-POLICY-ID-ACCEPTS-THEOREM-TEST`
Purpose: `MINTING`
Source: `/Users/angerman/Projects/zw3rk/cabol-btriage/test/contracts/blaster_policy_id_accepts_theorem_test.cabol`

This directory was generated from in-source CABOL `VERIFICATION DIVISION`
/ `BLASTER SECTION` theorem annotations.

## Source Theorems

- `POLICY-ID-IMPLIES-ACCEPTS` -> `policy_id_implies_accepts` (`FOR MINTING`, explicit, at `/Users/angerman/Projects/zw3rk/cabol-btriage/test/contracts/blaster_policy_id_accepts_theorem_test.cabol:28:7-33:19`)

## Theorem Parameters

- No explicit theorem parameters.

## Generated Artifacts

- `artifacts/blaster_policy_id_accepts_theorem_test.uplc`
- `artifacts/blaster_policy_id_accepts_theorem_test.flat`
- `artifacts/blaster_policy_id_accepts_theorem_test.single-cbor.hex`
- `manifest.json`
- `CabolBlaster/Spec.lean`
- `CabolBlaster/Prepared.lean`
- `CabolBlaster/Obligations.lean`
- `CabolBlaster/Theorems.lean`
- `CabolBlaster/Diagnostics.lean`
- `CabolBlaster/Optimize.lean`

## Commands

Required tools for proof builds: `lake`, `git`, `cvc5`, and `z3`.
From the CABOL repository root, `scripts/run_blaster_manifest.sh` can
fall back to `nix develop . --command lake` when ambient `lake` is
unavailable. Set `BLASTER_LAKE_TIMEOUT_SECONDS` to adjust the
per-command wall-clock timeout.

From the CABOL repository root, prefer the manifest-driven runner:

```sh
scripts/run_blaster_manifest.sh path/to/blaster-project
```

The runner reads `lean.buildTargets` from `manifest.json`, applies the
configured Lake timeout, and can fall back to the CABOL flake dev shell
when ambient `lake` is unavailable.

Inside this generated project, the equivalent raw Lake commands are:

```sh
lake update
lake build CabolBlaster.Spec
lake build CabolBlaster.Obligations
lake build CabolBlaster.Theorems
lake build CabolBlaster.Diagnostics
lake build CabolBlaster.Optimize
```

To build the package root that imports every generated module:

```sh
lake build CabolBlaster
```

Default `#prep_uplc` fuel: `10000`
Default `blaster` solver timeout: `3` seconds

The prepared validator is nonrecursive under the current CABOL proof-preparation profile.
UPLC text profile: `5673` bytes, `100` lines, `17` builtin occurrences.

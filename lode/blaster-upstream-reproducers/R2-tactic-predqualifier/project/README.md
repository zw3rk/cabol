# CABOL Blaster Project

Contract: `BLASTER-EXTERNAL-PARAMETERS-THEOREM-TEST`
Purpose: `SPENDING`
Source: `/Users/angerman/Projects/zw3rk/cabol-btriage/test/contracts/blaster_external_parameters_theorem_test.cabol`

This directory was generated from in-source CABOL `VERIFICATION DIVISION`
/ `BLASTER SECTION` theorem annotations.

## Source Theorems

- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` -> `external_parameters_imply_accepts` (`FOR SPENDING`, explicit, at `/Users/angerman/Projects/zw3rk/cabol-btriage/test/contracts/blaster_external_parameters_theorem_test.cabol:15:0-35:12`)

## Theorem Parameters

- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `EXPECTED-SIGNER` (`USAGE PUBKEY-HASH`, Lean `cabolPubKeyHash_expected_signer : PubKeyHash`)
- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `MIN-FEE` (`USAGE INTEGER`, Lean `cabolInteger_min_fee : Integer`)
- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `POOL-SCRIPT` (`USAGE SCRIPT-HASH`, Lean `cabolScriptHash_pool_script : ScriptHash`)
- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `EXPECTED-DATUM` (`USAGE DATA`, Lean `cabolData_expected_datum : Data`)
- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `EXPECTED-DATUM-HASH` (`USAGE DATUM-HASH`, Lean `cabolDatumHash_expected_datum_hash : DatumHash`)
- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `BENEFICIARY-ADDRESS` (`USAGE ADDRESS`, Lean `cabolData_beneficiary_address : Data`)
- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `ASSET-POLICY` (`USAGE BYTESTRING`, Lean `cabolBytes_asset_policy : CurrencySymbol`)
- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `ASSET-NAME` (`USAGE TOKEN-NAME`, Lean `cabolTokenName_asset_name : TokenName`)
- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `EXPECTED-UTXO` (`USAGE UTXO-REFERENCE`, Lean `cabolUtxoRef_expected_utxo : TxOutRef`)

## Generated Artifacts

- `artifacts/blaster_external_parameters_theorem_test.uplc`
- `artifacts/blaster_external_parameters_theorem_test.flat`
- `artifacts/blaster_external_parameters_theorem_test.single-cbor.hex`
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
UPLC text profile: `12604` bytes, `181` lines, `21` builtin occurrences.

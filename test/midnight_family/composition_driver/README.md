# Native map composition qualification

`map_accounting_cases_v1.json` maps the CABOL fixture and its four source
entries into `scripts/test/midnight_composition_native.py`. The driver follows
the existing production SDK path: frontend check and compile, production
descriptor validation, runtime opt-in refusal, SDK proof generation, and strict
local ledger verification. It uses the exact source names from the mapping;
it does not infer behavior from a fixture filename.

The native cycle requires twelve accepted and strictly verified state-cycle
calls for the mapped initialize/credit/debit/read path, including actual
full-width `0 + UINT64_MAX`, `UINT64_MAX - UINT64_MAX`, `UINT64_MAX + 0`, and
`0 - 0` transactions. It also proves and checks an uncommitted alternate
credit amount. Twelve missing-key or arithmetic-boundary calls, including
zero-delta credit/debit on absent keys before and after seeding, must classify
as product rejections during unproven preparation, leave the complete ledger
snapshot unchanged, and make no proof-provider call.

Run source-only mapping and validator controls with:

```sh
python3 test/midnight_family/composition_driver/test_composition_driver.py
python3 scripts/test/midnight_composition_native.py \
  --cases test/midnight_family/composition_driver/map_accounting_cases_v1.json \
  --validate-only
```

The native run requires an already built CABOL CLI, production descriptor
checker, installed Midnight SDK runtime, source-pinned native verifier, local
profile that pins that verifier and points to a loopback proof server, and an
optional matching service `build-info.json`. The pinned SDK WASM omits contract
proof checking; the separate official native verifier enables `proof-verifying`
and checks the actual SDK transaction against its reference ledger state.
Use fresh private and report paths:

```sh
python3 scripts/test/midnight_composition_native.py \
  --cases test/midnight_family/composition_driver/map_accounting_cases_v1.json \
  --profile /path/to/local-profile.json \
  --runtime-root /nix/store/<runtime>/share/cabol/midnight \
  --descriptor-checker /path/to/Direct_package_check \
  --native-verifier /path/to/cabol-midnight-native-verifier \
  --build-info /path/to/proof-server-build-info.json \
  --private-dir /tmp/cabol-map-composition-private \
  --report /tmp/cabol-map-composition-report.json
```

The private directory must be new or empty, outside Git checkouts, and is
forced to mode `0700`; its files use mode `0600`. It contains compiler and SDK
logs, witnesses, and raw proof payloads. The report records public identities,
exact executed argv, proof outcomes, and local ledger readback only. All
proofs stay local; the driver never submits a transaction or enrolls the
fixture in an audit registry.

The `map_private_accounting_*`, `map_transfer_*` and
`map_cross_cell_transfer_*` JSON files are plain entry/cell/key mappings for C3,
C4 and C5. Their source names are exact; emitted circuit and ledger property
names come from the checked ABI. They do not use the C2 cases wrapper.
`scripts/test/midnight_composition_family_native.py` replays these scenarios
through the existing public source drivers in a serial proof queue, while
source development and review can run independently. Select any repeated
`--case c3|c4|c5` and `--language cabol|adabasic|pascard|karda|cardalog`, or omit
selectors for all fifteen combinations. The Make target and required local
paths are documented in [USAGE.md](../../../USAGE.md).

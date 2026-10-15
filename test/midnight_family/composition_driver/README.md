# Native map composition qualification

`map_accounting_cases_v1.json` maps the CABOL fixture and its four source
entries into `scripts/test/midnight_composition_native.py`. The driver follows
the existing production SDK path: frontend check and compile, production
descriptor validation, runtime opt-in refusal, SDK proof generation, and strict
local ledger verification. It uses the exact source names from the mapping;
it does not infer behavior from a fixture filename.

The native cycle requires twelve accepted and strictly verified state-changing
proofs for the mapped initialize/credit/debit/read path, including actual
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
checker, installed Midnight SDK runtime, local profile that points to a
loopback proof server, and an optional matching service `build-info.json`.
Use fresh private and report paths:

```sh
python3 scripts/test/midnight_composition_native.py \
  --cases test/midnight_family/composition_driver/map_accounting_cases_v1.json \
  --profile /path/to/local-profile.json \
  --runtime-root /nix/store/<runtime>/ \
  --descriptor-checker /path/to/Direct_package_check \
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

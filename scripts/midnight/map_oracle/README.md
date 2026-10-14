# Map oracle: independent upstream verify-mode VM execution harness

Owner lane: `midnight/workflow-m3-oracle-20261014`. Controller owns shared
Dune/Make declarations, dependency locks, and package/schema decisions: this
directory is self-contained and requests no shared changes yet (see §7).

## 1. What this is

An independent upstream operation/VM/check/replay harness for C1 map
insertion/read. It starts from the executed upstream operation oracle in
`lode/critical-review/midnight-membership-reverse-eng-2026-10-04/captured/upstream-aligned-2026-10-13/`
(which records `Op<ResultModeVerify, InMemoryDB>::field_vec` vectors only)
and goes one step further: it **executes** the operation programs in the
pinned upstream VM in verify mode via
`onchain_vm::vm::run_program::<ResultModeVerify, InMemoryDB>` and records
per-case outcomes plus measured gas.

It covers C1 insertion, present reads, repeated inserts, and wrong
state/claim/cell/order negative controls. It is field-vector-plus-execution
evidence, not map proof/preimage parity and not public admission.

## 2. What this is not

- No CABOL encoder, builder, transcript, or expected output is imported or
  referenced. Expected results are outcome classes (ok vs error variant),
  never hand-written bytes.
- No VM execution result is claimed until the harness actually runs (see §6).
- Old evidence under `lode/.../captured/upstream-aligned-2026-10-13/` is
  preserved verbatim; nothing there is edited.
- New captures go in a separately named directory only after real execution
  (proposed: `scripts/midnight/map_oracle/captures/<date>/`, §6).

## 3. Pins recorded independently by the harness

- Upstream ledger revision: `b3551952593f44e82308ca4802bfb849453ea199`
  (source: `/nix/store/4v9r9l2jxgh1s8x0pprix1qr25n83r12-source`,
  `build-info.json` in the `midnight/n2-proof-server-bootstrap-20261013`
  checkout records the same revision and Cargo.lock `c24063a5f…`).
- onchain-vm crate: `midnight-onchain-vm 3.1.0`.
- ZKIR 2.1.0 / serialized IR 2.0: unchanged context pins, restated in output.
- Rust toolchain: 1.95.0, `--edition=2024` (same as the field_vec oracle).

## 4. Gas convention (recorded independently)

- Cost model: `onchain_vm::cost_model::INITIAL_COST_MODEL`
  (generated `onchain-vm/gen/const_declaration.rs`; the same constant the
  JS `CostModel.initialCostModel()` wraps and upstream
  `onchain-runtime/src/test_utilities.rs` uses with `gas_limit = None`).
- Measurement runs use `gas_limit = None` and record the resulting
  `RunningCost` (`readTime`/`computeTime` picoseconds, `bytesWritten`,
  `bytesDeleted`).
- Determinism control (implemented in-harness): the same present-read
  program re-run with `gas_limit = Some(measured)` must accept identically
  (`gas-reread-measured-limit`, `gasControl: measured-limit`).
- Tiny-limit control (implemented in-harness): the same program with
  `gas_limit = Some(RunningCost::ZERO)` must fail distinctly with
  `OutOfGas` (`gas-tiny-limit-out-of-gas`, `gasControl: tiny-limit`).
- Resource/semantic separation: `OutOfGas` in an unbounded run is a harness
  defect, never a semantic verdict; `ReadMismatch`/`TypeError`/etc. are the
  semantic verdicts. The checker enforces this distinction (only the
  flagged tiny-limit row may report `OutOfGas`).

## 5. Case matrix

See `fixtures/cases.json` (outcome classes) and `fixtures/keys.json` (raw
public vectors). Programs are built with exact upstream constructors
(`Op::Dup/Idx/Popeq/Push/Ins`, `Key::Value`, `StateValue::Cell/Map/Array`):

| case | class |
| --- | --- |
| c1-insert-ascending-max | ok, threads S0 → S1 |
| c1-read-ascending-max | ok vs S1 |
| c1-second-insert-descending-171205 | ok, S1 → S2 |
| c1-read-descending-171205 | ok vs S2 |
| c1-reread-ascending-max | ok vs S2 (coexistence) |
| c1-read-wrong-claim-43-for-42 | err:ReadMismatch (pinned) |
| c1-read-vs-wrong-value-state | err:ReadMismatch (pinned) |
| c1-read-vs-absent-key-state | err:ExpectedCell (pinned; absent key → Null ≠ claim) |
| c1-read-wrong-cell-index-1 | err:TypeError (pinned, never Ok) |
| c1-read-wrong-op-order | err:Decode (pinned, never Ok) |
| gas-reread-measured-limit | ok (`gasControl: measured-limit`) |
| gas-tiny-limit-out-of-gas | err:OutOfGas (`gasControl: tiny-limit`) |

State model: one-field `Array([Map])`; the empty-bytes width-1 key addresses
array index 0, the 32-byte key addresses the map entry. Logged error detail
is the upstream variant name only; stack-top debug is recorded for ok runs.
All vectors are public fixtures; no witnesses or private material exist.
Negative variants above are pinned in `fixtures/cases.json` (`expectErr`)
and enforced both by the Rust `run_case` execution assertion and by
`check_map_oracle.py` (exact `err:<Variant>` match plus exact gas-row
name/flag pins); `OutOfGas` is a resource control and can never satisfy a
semantic negative. `test_check_map_oracle.py` covers the three historical
false-success probes.

## 6. Execution status: NOT YET RUN

No heavyweight build or run has been performed in this lane (shared heavy
gate pending). The proposed commands for controller scheduling are:

1. Verify pinned rlib hashes (read-only):
   `sha256sum <proof-server-checkout>/build/midnight-proof-server/target/debug/deps/libmidnight_{base_crypto,transient_crypto,serde_json→libserde_json,onchain_vm,onchain_state,storage}-*.rlib`
   against `cabol-midnight-oracle-ops-executed-provenance.json` rows, plus
   `libblst.a`.
2. Compile (one `rustc`, timeout 180, same shape as the provenance
   `compileCommand` with identical `--extern` set):
   `rustc --edition=2024 --crate-name cabol_midnight_map_oracle_vm
   scripts/midnight/map_oracle/map_oracle_vm.rs -L dependency=<deps>
   -L native=<blst-out> --extern base_crypto=… --extern transient_crypto=…
   --extern serde_json=… --extern onchain_vm=… --extern runtime_state=…
   --extern storage=… -o /tmp/cabol-midnight-map-oracle-vm`
3. Run (timeout 60): `/tmp/cabol-midnight-map-oracle-vm | tee
   scripts/midnight/map_oracle/captures/<date>/map-oracle-vm.json`;
   exit nonzero on any case failure.
4. Check: `python3 scripts/midnight/map_oracle/check_map_oracle.py
   scripts/midnight/map_oracle/captures/<date>/map-oracle-vm.json
   --cases scripts/midnight/map_oracle/fixtures/cases.json`.
5. Record provenance (commands, hashes, exit statuses) next to the capture.

## 7. Direct dependencies / lock requirements (report; no changes made)

- Required rlibs: `midnight_base_crypto`, `midnight_transient_crypto`,
  `serde_json`, `midnight_onchain_vm`, `midnight_onchain_state`
  (as `runtime_state`), `midnight_storage`, native `libblst.a` — exactly the
  six-plus-one set the executed field_vec oracle already used. `rustc`
  resolves `INITIAL_COST_MODEL` and `run_program` from the `onchain_vm`
  rlib; **no additional crate is needed**.
- `src/midnight_audit/proof_adapter/Cargo.toml` and `Cargo.lock` are
  untouched. No new upstream crate, no version bump, no lock change is
  requested by this lane.
- No Dune, Makefile, package, or schema change is requested at this time.
  If later integration wants a `make` target or dune wiring for this
  harness, that is a controller-owned shared-declaration change and will be
  requested via lane report first.

## Files

- `map_oracle_vm.rs` — harness source (unexecuted until §6 runs).
- `check_map_oracle.py` — structural outcome-class checker (no expected bytes).
- `fixtures/keys.json` — raw public key/value vectors.
- `fixtures/cases.json` — required case matrix with outcome classes.

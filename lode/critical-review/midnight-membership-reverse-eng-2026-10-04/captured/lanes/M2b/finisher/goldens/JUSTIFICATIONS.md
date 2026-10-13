# Lane M2b finisher — regenerated / new goldens, one-line justifications

All regenerations ran as scoped sequential OUnit runs of the named suite
with the lane's opt-in write env vars; nothing outside the lanes's blast
radius moved (`git status test/golden/midnight` shows exactly the rows
below plus the two new family dirs).

## New family goldens (created by the write env vars, no prior bytes)

- `map_insert_twice/contract.midnight-exec.json.golden` — new exec-IR
  golden for the two-distinct-key insert family (per-generation wires at
  the exec layer); created via
  `CABOL_MIDNIGHT_EXEC_GOLDEN_WRITE=1` on `exec-IR goldens match`.
- `map_insert_twice/contract.midnight-abi.json.golden` — new ABI golden
  (two-key linkage shape); created via `CABOL_MIDNIGHT_ABI_GOLDEN_WRITE=1`
  on `map insert twice ABI matches golden (Lane M2b)`.
- `map_data_insert/contract.midnight-exec.json.golden` — new exec-IR
  golden for the MAP-OF BYTESTRING TO DATA family (Field-widened value);
  same exec write run.
- `map_data_insert/contract.midnight-abi.json.golden` — new ABI golden
  (USAGE DATA linkage value boundary); same ABI write run.

## Modified goldens

- `map_insert_abi/zkir.update_balance.bzkir.golden` (+ minor1 twin) —
  map inserts now lower transcript-bound (idx{pushPath}/push/push/ins/ins
  program; public-input key/value fields) instead of the legacy
  adapter-grouped key/value proof outputs, so the serialized candidate
  bytes changed; regenerated through the same
  `Zkir_binary_emit.serialize_json_text` path the bzkir suite uses
  (scratch `bzkir_write.exe`), sha256 re-pinned in
  `midnight_bzkir_pinned_digests` (minor0 `3bae38a3…`, minor1
  `aa22c133…`).
- `mzk_p_replay/mzk-p-map-abi-contract.json`, `mzk-p-map-proof-spoof.json`,
  `mzk-p-map-lookup-fail-closed.json` — the pinned
  `artifactDigests.officialDirectMapLookupEvidence` row moved
  (byteLength 51971 → 65935, digest `af9a80ee…` → `4a655701…`) because
  the ledger-map-lookup evidence artifact now embeds the Ready ir-source
  candidate (transcript program) instead of the retired phantom
  commitment/membership fields; new digest recomputed independently via
  `Replay_file.ledger_map_lookup_artifacts` (scratch
  `evidence_digest.exe`: byteLength 65935, sha256 `4a655701…`) and all
  three fixtures replay `ok`/`exactReplay=1` via `cabol replay`.
- `privacy_bulletin_board/package.index.js.golden` (+ pure_hash_commitment
  twin) — the bundled executor gained the M2b `ledger()` map accessors
  (`mapMemberProgram`/`mapSizeProgram`/`mapIsEmptyProgram`,
  `[Symbol.iterator]` iter, canonical `mapCountType`/`mapPredicateType`
  codecs) and the executor sha256 header line moved to the new digest;
  regenerated via `CABOL_MIDNIGHT_PACKAGE_GOLDEN_WRITE=1` on
  `midnight-js package emitted`.
- `privacy_bulletin_board/package.contract-info.minor1.json.golden` (+
  pure_hash_commitment twin) — `entrypointDigestSha256` and the
  executor `digestSha256` row moved to the accessor-cell bytes (the
  executor digest is computed over the embedded literals); same package
  write run.

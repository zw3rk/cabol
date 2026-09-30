# WORK ORDER — Lane D: compactc-free DEPLOY milestone (gate G2)

**Date:** 2026-09-30 · **Implementor:** mus · **Controller:** kimi (architecture + supervision)
**Plan of record:** `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` v2, §"Lane D" (lines ~156-178), gate **G2**.
**Requires (all GREEN, committed):** Lane K dossier
`lode/critical-review/zkir-ir20-compat-2026-09-30/` — read its EVIDENCE.md first.
**G1 artifacts (your inputs):** `build/midnight-direct/layout/bboard/` —
`zkir/{clear_message,post_message}.bzkir`, `keys/{clear_message,post_message}.{prover,verifier}`,
`SHA256SUMS` — produced compactc-free (CABOL direct texts → zkir-v2 `jsonIrToBinary`;
keys via bundled zkir CLI). Re-verify against SHA256SUMS before use.

## Mission

Deploy the privacy bulletin board to the **local docker devnet** with **no
compactc anywhere in the pipeline** — a hand-written minimal Contract-class
shim + the G1 artifacts + the devnet-proven midnight-js/wallet-sdk plumbing.
This is the first gate that puts CABOL-direct bytes on a chain.

Route (per plan): midnight-js `deployContract` over a minimal shim —
`initialState` + `getProvableCircuitIds` + verifier-key embedding only, **no
circuit executors** (viable because deploys carry no proofs; review item 15).

## Reference material (read before writing code)

- `build/midnight-devnet-spike/` or the committed copies at
  `lode/critical-review/midnight-devnet-deploy-2026-09-30/harness/` — the
  devnet-proven harness (endpoints, wallet build, tx submission, readback
  patterns; EVIDENCE §6.5: `withCompiledFileAssets` is required by compact-js).
- `build/midnight-testnet-spike/compact-out-ref/contract/index.js`
  (compactc's own executor — the shape to mimic): initial-state construction
  at lines ~153-252 (3-cell ContractState: null array + six push/ins init
  programs), constructorContext requirements (`initialPrivateState`,
  `initialZswapLocalState.coinPublicKey`; lines ~161-178).
- VK embedding pattern: compact-js
  `dist/esm/effect/ContractExecutable.js:73-92` (in the spike dapp's
  node_modules).

## Tasks

1. **Devnet up.** Recreate the local docker devnet (node 0.22.3 / indexer
   4.0.1 / proof-server 8.0.3 — same images as the devnet spike). Verify
   health endpoints. Fresh genesis wallet from the devnet genesis seed
   (devnet-only, no faucet needed).
2. **Minimal Contract shim.** Hand-write the Contract-class object:
   `initialState` producing the bulletin board's 3-cell ContractState via
   public onchain-runtime APIs (mirror compactc's init programs exactly),
   `getProvableCircuitIds` = `["clear_message","post_message"]`, and verifier
   keys from `layout/bboard/keys/*.verifier` embedded into the ContractState
   operations per the ContractExecutable pattern. NO circuit executor
   functions — document that this is safe because deploy txs carry no proofs.
3. **Assemble, balance, sign, submit** on the local devnet with the
   devnet-proven plumbing (intents/offers/TTL/DUST balancing/signing/
   `sendMnTransaction`). Use `withCompiledFileAssets` pointing at the G1
   layout if compact-js requires the assets directory.
4. **Verify on-chain.** Indexer `queryContractState` returns our initial
   cells (status=0, message empty, author key zeroed); confirm the deployed
   contract's verifier-key bytes match `layout/bboard/keys/*.verifier`
   (digests in evidence). Record contract address + deploy tx + block.
5. **Honesty note (required in EVIDENCE):** G2 proves deploy assembly +
   submission + readback with our VK bytes embedded. It does NOT exercise
   key/proof verification on-chain — that is G4. Say this explicitly.
6. **Dossier:** `EVIDENCE.md` in this directory — shim code listing,
   assembly trace, tx/block/address, VK byte comparison, G2 verdict table,
   reproduction commands.

## Acceptance (gate G2, quoted from the plan)

compactc-free deploy on devnet: deploy assembles, submits, confirms, and
indexer readback shows our initial state with our VK bytes embedded (no
compactc anywhere). Key/proof verification is NOT exercised yet (that is G4).

## Boundaries

- Scratch under `build/midnight-direct/deploy/` (untracked); harness copies
  into this dossier at closeout (secret scan before writing them — devnet
  genesis seed is well-known/public, but no wallet files).
- **NO source changes this lane** (`src/**` is frozen for you — the bzkir
  serializer + binaryZkirOutputPolicy fix is explicitly deferred to Lane X;
  the G1 layout from Lane K is your input as-is).
- Never touch: `examples/**/*.uplc`, `corpus-idiomatic/`, `CLAUDE.md`,
  `migration-ledger.json`, other campaigns' dossiers.
- **No git commits** — controller reviews and commits.
- Load discipline: `dune build -j 1` if you build at all; check
  `sysctl -n vm.loadavg`, hold heavyweight steps if 5-min avg > 40.
- Stop+remove all docker containers you create at closeout.

## Report

Stop and report when G2 is GREEN (or on a hard blocker — e.g. compact-js
refusing a shim without executors, or initial-state cell encoding
mismatches). Report: verdict per task, contract address + tx + block, the
shim's code size (lines), and anything Lane E (executor) must know.

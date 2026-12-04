# WORK ORDER — Gate G4: compactc-free full cycle on devnet with real proofs

**Date:** 2026-10-01 · **Gate:** G4 of `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md`
("compactc-free full cycle on devnet: deploy + POST positive + BB-POST-001
negative + CLEAR, readbacks, proofs via 8.0.3 — **first real on-chain
acceptance test of direct-produced keys/proofs**").
**Implementor:** mus · **Controller:** kimi · **No commits** (working tree
only; controller commits after verification).

## Why this gate exists

Every prior lane proved a layer in isolation. G4 is the first end-to-end
acceptance test: a contract whose circuits, keys, and proofs are produced
entirely by the CABOL direct backend (zero compactc anywhere in the
producer chain), deployed to devnet, and exercised with real proofs that
the on-chain VM verifies against our direct-produced verifier keys. A tx
that confirms IS the proof verification succeeding on-chain.

## Assets you may use (all proven in prior lanes)

- **layout-v2 key material** (Lane S, SHA256SUMS 9/9):
  `build/midnight-direct/layout-v2/` — bboard + phc zkir/bzkir/prover/
  verifier, all per-circuit proven against proof-server 8.0.3
  (`lode/critical-review/midnight-circuit-shape-2026-09-30/`, EVIDENCE §4).
- **Lane D shim pattern** (`build/midnight-direct/deploy/`): 182-line
  hand-written Contract-class shim (initialState + VK embedding). Lane D's
  deployed VKs are from the pre-Lane-S producer chain and CANNOT verify
  real proofs — you MUST re-embed the layout-v2 VK bytes and deploy a
  FRESH contract. Do not reuse Lane D's contract address.
- **Lane E executor**: `build/midnight-direct/executor/cabol-compact-executor/`
  — 7/7 conformance vs compactc oracle; module accepted by real
  compact-js machinery (CompiledContract.make + withWitnesses +
  withCompiledFileAssets + levelPrivateStateProvider).
- **Lane P plumbing**: `build/midnight-direct/proving/` — wired
  NodeZkConfigProvider + httpClientProvingProvider against
  `midnightntwrk/proof-server:8.0.3`; `lane-s-per-circuit.mjs` shows the
  per-circuit evidence-capture pattern (persist parsed pi_skip JSON, raw
  check bytes, proof bytes, digests).
- **Devnet recipe**: Lane D + the Preprod spike dossiers
  (`lode/critical-review/midnight-testnet-deploy-2026-09-30/`) — docker
  devnet, wallet funding from the devnet genesis, dust registration
  (15s settle + retry; Lane D lesson: registration races fresh coins).

## Required cycle (all evidence-recorded)

1. **Deploy.** Fresh shim embedding layout-v2 VK bytes; deploy to docker
   devnet; confirm; indexer readback shows initial state and the VK bytes
   on-chain byte-identical to layout-v2 (4/4: post/clear verifier keys +
   commit where applicable). Record contract address, tx id, block
   height.
2. **POST positive.** Via the Lane E executor module through real
   midnight-js providers; real proof from proof-server 8.0.3 against
   layout-v2 post_message keys; submit; confirm; indexer readback shows
   the message cell populated with the posted value. Record proof bytes
   sha256, tx id, block.
3. **BB-POST-001 negative.** The contract's assertion path (empty-message
   reject or the pinned negative family semantics) must short-circuit
   CLIENT-SIDE with zero proof-server contact (count server /check and
   /prove requests before/after; must be unchanged) and zero submitted
   txs.
4. **CLEAR.** Real proof via layout-v2 clear_message keys; submit;
   confirm; readback shows the message cell cleared. Record proof bytes
   sha256, tx id, block.
5. **Honesty ledger.** Every claim above gets tx id + block + digest +
   verbatim artifact on disk. Anything not demonstrated is written down
   as not demonstrated — no green-by-assumption, per-circuit and per-tx.

## Boundaries

- **No `src/**` changes, no `test/**` changes.** If you believe a source
  change is required, STOP and report — that is a controller decision.
- Scratch only in `build/midnight-direct/g4/` (new) plus targeted reuse of
  the Lane D/E/P harnesses (you may extend scripts under
  `build/midnight-direct/` — git-ignored — but not src/test).
- **No commits.** Controller commits the dossier after verification.
- Dossier: `lode/critical-review/midnight-direct-fullcycle-2026-10-01/EVIDENCE.md`
  (create the directory; WORK-ORDER.md is already there).
- Docker discipline: name containers `g4-*`; remove them and the devnet
  at the end; leave no dangling containers/volumes.
- Load discipline: check `sysctl -n vm.loadavg` before heavyweight steps;
  if the 5-min average is above 40, wait and retry. `dune build -j 1`
  only if you must rebuild (you should not need to).
- Other campaigns share this repo and host: touch nothing outside your
  scratch + dossier paths; never signal unrelated processes.

## Acceptance (controller verifies HARD)

- 3 confirmed devnet txs (deploy, POST, CLEAR) + indexer readbacks with
  the expected state at each step, VK bytes byte-identical to layout-v2.
- 2 real proofs (POST, CLEAR) produced via proof-server 8.0.3 with
  per-circuit digests; on-chain acceptance demonstrated by tx confirmation.
- Negative case: client-side short-circuit with server counters unchanged.
- Dossier complete with honesty ledger; containers removed; tree clean
  except dossier.

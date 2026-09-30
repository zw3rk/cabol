# Devnet deploy spike — Compact-managed route (privacy_bulletin_board)

**Date:** 2026-09-30 · **Implementor:** mus · **WO:** `WORK-ORDER.md` (this dossier)
**Result:** ALL acceptance criteria 1–7 GREEN. `privacy_bulletin_board.cabol`
compiled → compactc 0.31.1 → deployed on a local 3-container devnet →
POST/CLEAR exercised with state readback, including the BB-POST-001
negative. No `src/midnight` changes; no commits (controller-owned).

## 0. Acceptance verdicts

| AC | Verdict | Key evidence |
|----|---------|--------------|
| 1 compile | GREEN | `COMPILE_EXIT=0`, `COMPACTC_EXIT=0`, 2 circuits, keys + TS |
| 2 stack | GREEN | 3/3 containers healthy, master genesis NIGHT, test funded + dust |
| 3 deploy | GREEN | addr `17173c79…dae`, block 107, readback status=0 empty |
| 4 post + | GREEN | `HELLO FROM CABOL`, block 111, readback status=1 + payload |
| 5 post − | GREEN | fails `BB-POST-001: BOARD IS OCCUPIED`, state unchanged |
| 6 clear | GREEN | block 115, readback status=0 empty |
| 7 dossier | GREEN | this file + `harness/` + `build/midnight-devnet-spike/logs/` |

Run evidence (JSONL, one row per step):
`harness/spike-run.jsonl` (copy;
live original `build/midnight-devnet-spike/evidence/spike-run.jsonl`).
Harness scripts: `harness/{config,wallet,bboard,spike}.mjs`,
`harness/package.json`, `harness/compose.yml`.

## 1. Compile leg (AC1)

```
CABOL_MIDNIGHT_COMPACTC=build/midnight-tools/compact-0.31.1/compactc \
  _build/default/src/cabol.exe compile \
  examples/midnight/privacy_bulletin_board.cabol \
  -o build/midnight-devnet-spike/compile-out
COMPILE_EXIT=0
```

- CABOL binary: `_build/default/src/cabol.exe`, sha256 `c560ebc0…`
  (first 16 hex), built at repo HEAD `81e95a325`. No rebuild needed.
- Compiler log (`logs/01-cabol-compile.log`):
  `[MIDNIGHT-TOOLCHAIN-COMPACTC] Generated Compact-managed contract,
  ZKIR, and key artifacts with compactc.` — the env-var handoff fired;
  no `MIDNIGHT-TOOLCHAIN-MISSING` warning.
- Emitted `contract.compact` (77-line CABOL → pragma
  `language_version >= 0.23`, ledgers `board_status: Uint<64>`,
  `current_message: Bytes<64>`, `author_public_key: Bytes<32>`,
  circuits `post_message` / `clear_message`).

Direct compactc acceptance:

```
build/midnight-tools/compact-0.31.1/compactc \
  build/midnight-devnet-spike/compile-out/contract.compact \
  build/midnight-devnet-spike/compact-out
COMPACTC_EXIT=0   # "Compiling 2 circuits:"
```

Artifacts: `compiler/contract-info.json`
(`compiler-version 0.31.1`, `language-version 0.23.0`,
`runtime-version 0.16.0`), `contract/index.{js,d.ts}`,
`keys/{post_message,clear_message}.{prover,verifier}`,
`zkir/{post_message,clear_message}.{zkir,bzkir}`.

Toolchain probes (recorded location): `0.31.1 / 0.23.0 /
ledger-8.0.2 / 0.16.0`; zip sha256
`57af9b04…cce2` (matches the R12 dossier value).

## 2. Devnet stack (AC2)

Reference: `midnightntwrk/midnight-local-dev` `standalone.yml`
(fetched 2026-09-30; upstream has since moved to node 1.0.0 /
indexer 4.3.3 / proof-server 8.1.0). Adapted with WO-pinned tags;
compose at `harness/compose.yml`; chain data bind-mounted under
`build/midnight-devnet-spike/devnet/data/`.

Images (pulled, digest-recorded):

| image | digest |
|-------|--------|
| `midnightntwrk/midnight-node:0.22.3` | `sha256:7489838b…eb35c` |
| `midnightntwrk/indexer-standalone:4.0.1` | `sha256:fe64c7c5…56f0` |
| `midnightntwrk/proof-server:8.0.3` | `sha256:8e6c36c3…e17ab` (matches WO) |

- `docker compose up -d` → all three `healthy` (node gates on
  block #1; indexer on its running-marker; proof-server on TCP 6300).
- Node RPC `system_health`: `peers 0, isSyncing false`;
  indexer logs show `block indexed, caught_up true, protocol
  V0_22(22000)`; indexer `/ready` → 200. Indexer GraphQL (used by
  the dapp): `http://127.0.0.1:8088/api/v4/graphql` (+ `ws://…/ws`).
- Environment note: Docker Desktop was down on arrival (daemon
  socket absent); started via `open -a Docker`, stack re-`up`ed,
  all healthy again. Recorded, not a spike defect.

Wallet (WO route: midnight-js 4.0.4 + wallet-sdk-facade 3.0.0):

- Genesis master seed `0000…0001` (local-dev
  `GENESIS_MINT_WALLET_SEED`) via HD role derivation
  (`wallet-sdk-hd`, see §6 deviation 2): master synced with
  **500,000,000,000,000 NIGHT** — proves derivation matches the
  genesis allocation.
- Master DUST: already registered on this chain
  (`registered: 0`, dust balance > 0).
- Test wallet (fixed seed `cabad00d…00d`) funded with
  100,000,000 NIGHT, tx
  `005b26ee…fecf5e`; DUST registered (first run tx
  `000079bb…d5c0bd0`; green run found it already registered —
  same seed, on-chain state persists across runs).

## 3. Deploy leg (AC3)

Dapp: `build/midnight-devnet-spike/dapp/` (pinned `package.json`;
providers per the midnight-js 4.0.4 README/testkit pattern:
`levelPrivateStateProvider`, `indexerPublicDataProvider`,
`NodeZkConfigProvider(compact-out)`,
`httpClientProofProvider`, facade-backed wallet/midnight
provider; `setNetworkId('undeployed')`).

- Deploy tx `00b8de7c…493d1`, block **107**.
- Contract address:
  `17173c793ebeabb11db54a5bb0eaec8ce0789ce6eb84d1dee53368f79cf39dae`
- Initial readback (`queryContractState` + generated `ledger()`):
  `board_status 0`, `current_message ""` (64 zero bytes),
  `author_public_key` 32 zero bytes. AC3 assertions pass.

## 4. Call legs (AC4–AC6)

- **AC4:** `callTx.post_message("HELLO FROM CABOL"` padded to
  64 bytes) → tx `00a56650…5de6a`, block 111. Readback:
  status `1`, message `HELLO FROM CABOL` (raw hex
  `48454c4c4f…` + zero pad), author key
  `3c748f9c…4a8a7` (derived, nonzero).
- **AC5:** second `post_message` while occupied → throws, no
  chain tx: `Error: Unexpected error executing scoped
  transaction '<unnamed>': Error: failed assert: BB-POST-001:
  BOARD IS OCCUPIED`. Readback after: status still `1`,
  payload unchanged. The occupied-board semantics surface
  **client-side at circuit simulation**, before submission.
- **AC6:** `callTx.clear_message()` (same author witness) → tx
  `004c6745…caaca`, block 115. Readback: status `0`, message
  empty, author key zeroed. Auth path (`BB-AUTH-001`) not
  separately exercised — same witness posted and cleared.

Total spike runtime 97s (`[done] elapsedMs 97475`).

## 5. Contract behavior note (CABOL-side observation, no defect)

The emitted Compact enforces exactly the WO-described
semantics plus one extra guard worth recording: `clear_message`
additionally asserts the caller's derived key equals
`author_public_key` (`BB-AUTH-001: NOT THE AUTHOR`), so only
the poster can clear. No compiler change proposed in this
spike (boundary); flagging for controller awareness. No other
CABOL-side defects observed.

## 6. Deviations from the WO (all evidence-backed)

1. **`compact-runtime 0.16.0`, not 0.15.0.** The compactc
   0.31.1 output hard-requires it: importing the generated
   contract under 0.15.0 throws `CompactError: Version
   mismatch: compiled code expects 0.16.0, runtime is 0.15.0`
   (reproduced in `logs/08-spike-run.log` of the failing run).
   `contract-info.json` self-reports `runtime-version 0.16.0`.
   Bumped to exactly 0.16.0 (npm-verified); 0.15.0 is
   incompatible with this toolchain output.
2. **Three added npm deps** (official Midnight / standard
   libs, exact-pinned): `@midnight-ntwrk/wallet-sdk-hd@3.0.3`
   (HD role derivation — required to reach the genesis seed's
   keys; correctness proven by the 5e14 NIGHT master balance),
   `ws@8.18.1` (apollo WS transport, per official sources),
   `rxjs@7.8.2` (wallet state streams, per official sources).
3. **Transitive resolutions differ from WO informational pins:**
   `@midnight-ntwrk/ledger-v8@8.1.2` (WO names protocol
   8.0.3; npm line is `^8.0.2`) and
   `onchain-runtime-v3@3.1.1` (WO names 3.0.0; `^3.0.0`
   resolves 3.1.1). Both transitive only; full integrity
   table in §7.
4. **Reference compose drift:** upstream `standalone.yml` now
   pins newer images; WO tags kept. Indexer 4.0.1 bundles
   ledger-8.0.2 (log path `midnight-ledger-8.0.2`) while
   proof-server is 8.0.3 — patch-level split inside major
   line 8, no interop issue observed.
5. **Fix journey (executed, not pre-planned):** compiled
   contract copied into `dapp/src/contract/` (byte-identical,
   sha256 `efe35f22…`; ESM cannot resolve packages from
   outside the dapp tree); `deployContract` needs the
   `CompiledContract.make(...).pipe(withWitnesses,
   withCompiledFileAssets)` wrapper (bare instance throws in
   compact-js); `transferNight` receiver must be the bech32
   object, not its string form. All per official sources.

## 7. Version / digest record

Direct deps (exact): `compact-js 2.5.0`, `compact-runtime
0.16.0` (§6.1), `midnight-js-{contracts,
http-client-proof-provider, indexer-public-data-provider,
level-private-state-provider, network-id,
node-zk-config-provider, types} 4.0.4`,
`wallet-sdk-facade 3.0.0`, `wallet-sdk-hd 3.0.3`, `rxjs
7.8.2`, `ws 8.18.1`.

Selected `package-lock.json` integrities (`sha512-` prefix):

| package | version | integrity head |
|---------|---------|----------------|
| compact-js | 2.5.0 | `vCLbndc3GtSTjZE30NtN` |
| compact-runtime | 0.16.0 | `UR8+MI5zol+gkne17ZZr` |
| ledger-v8 | 8.1.2 | `H8r5J892bltVtplh1bq9` |
| midnight-js-contracts | 4.0.4 | `lu9A45upwvPSy/YohU0T` |
| midnight-js-http-client-proof-provider | 4.0.4 | `G6q7uPqKhCGZyKUo21Mh` |
| midnight-js-indexer-public-data-provider | 4.0.4 | `mCUy9VYg1islt5m6/2wb` |
| midnight-js-level-private-state-provider | 4.0.4 | `/qjvkxZWkkaAxFXqqhAQ` |
| midnight-js-network-id | 4.0.4 | `bieKcN9ybIf+HoaHPjCJ` |
| midnight-js-node-zk-config-provider | 4.0.4 | `7Knmnuak0gD2+ZEmwm/m` |
| midnight-js-types | 4.0.4 | `/roDMGA7WgSXyNZPc0Xh` |
| onchain-runtime-v3 | 3.1.1 | `3H5soWI8fWrngV/BzFpZ` |
| wallet-sdk-facade | 3.0.0 | `UrMHh0JI5eBKI6NcyWQ8` |
| wallet-sdk-hd | 3.0.3 | `h4Y6isqsTuOe1tQd0Gdy` |
| wallet-sdk-shielded | 2.1.0 | `Qy0jeBqFso0hc2clpv5G` |
| wallet-sdk-unshielded-wallet | 2.1.0 | `d+IZLTAQ0rJzqvJraaix` |
| wallet-sdk-dust-wallet | 3.0.0 | `7xkaOyPby5uVPfZ16X06` |

Host: node v24.21.0, npm 11.19.0, docker 29.8.1.
Logs: `build/midnight-devnet-spike/logs/01-cabol-compile.log`,
`02-compactc.log`, `03-pull-{node,indexer}.log`,
`04-devnet-up.log`, `05-npm-install.log`,
`06-approve-scripts.log`, `07-npm-hd.log`, `08-spike-run.log`.
Reference clones (untracked, under `build/.../refs/`):
`midnight-js@v4.0.4`, local-dev `wallet.ts`/`config.ts`/
`index.ts`/`funding.ts`.

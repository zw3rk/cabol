# WORK ORDER — Midnight PREPROD testnet deploy spike (Compact-managed route)

**Issued:** 2026-09-30 · **Implementor:** mus · **Controller:** this agent
**Dossier:** `lode/critical-review/midnight-testnet-deploy-2026-09-30/`
**Builds on:** `../midnight-devnet-deploy-2026-09-30/` (devnet spike, all 7
AC GREEN — read its EVIDENCE.md first; this spike reuses its harness and
hard-won fixes, see its §6 deviations).

## Mission

Deploy `examples/midnight/privacy_bulletin_board.cabol` to the official
**Midnight Preprod testnet** via the Compact-managed route and exercise it
end-to-end (deploy → POST-MESSAGE positive → occupied negative →
CLEAR-MESSAGE → state readbacks), evidence-recorded to the same standard as
the devnet spike.

**Target network: Preprod** (dress-rehearsal for mainnet; stable). Preview
is the fallback if Preprod proves unhealthy.

## Human-in-the-loop protocol (important)

The one step expected to need a human is **faucet funding**. Protocol:

1. First investigate whether `https://faucet.preprod.midnight.network` has a
   programmatic API (check docs.midnight.network, the faucet site itself,
   midnight-js/testkit sources). If a working API exists — use it and record
   the request/response as evidence.
2. If it needs human interaction (web form, captcha, Discord): stage
   EVERYTHING else first (wallet built, address derived, endpoints
   configured, scripts ready to run the moment funds land), then STOP and
   report to the controller: the exact unshielded address
   (`mn_addr_preprod1…`), the faucet URL, and precise instructions for the
   human. The controller will relay to the user and resume you.

Do not improvise account creation on any third-party service.

## Verified facts (do not rediscover)

- Public Preprod endpoints (official compatibility matrix 2026-09):
  - Node RPC `https://rpc.preprod.midnight.network`
  - Indexer GraphQL `https://indexer.preprod.midnight.network` (API path:
    verify against the live indexer — devnet indexer 4.0.1 used
    `/api/v4/graphql` + `/ws`; do not trust older guides' `/api/v3`)
  - Faucet `https://faucet.preprod.midnight.network`
  - Public proof server `lace-proof-pub.preprod.midnight.network`
    (prefer our LOCAL container instead — see below)
  - Explorer `https://explorer.preprod.midnight.network`
  - Network ID string: `preprod`
- Network runs: node 0.22.2, ledger-v8, indexer 4.0.0, on-chain runtime
  3.0.0, proof-server 8.0.3 — all match our local pins.
- Proof server: reuse the local `midnightntwrk/proof-server:8.0.3`
  container (already pulled, digest-verified `sha256:8e6c36c3…`) on port
  6300. The public endpoint is the fallback only.
- compactc 0.31.1 output hard-requires **`@midnight-ntwrk/compact-runtime`
  0.16.0** (NOT 0.15.0 — devnet spike §6.1). Pin 0.16.0 from the start.
- Genesis-seed derivation does not apply on testnet: generate a FRESH
  random seed via `@midnight-ntwrk/wallet-sdk-hd@3.0.3` (the devnet spike's
  `wallet.mjs` already has the derivation pattern).
- After funding: NIGHT UTXOs must be registered for DUST generation
  (`registerNightUtxosForDustGeneration` or equivalent in the current SDK);
  DUST accrues over ~minutes. Deploy/call txs need DUST. Do not confuse
  zero-DUST with failure — wait and poll.
- Remote wallet sync against the public indexer is slower than local —
  poll with backoff, log sync progress, allow tens of minutes.
- npm pins (exact): `compact-js 2.5.0`, `compact-runtime 0.16.0`,
  `midnight-js-* 4.0.4` (contracts, types, network-id,
  http-client-proof-provider, indexer-public-data-provider,
  level-private-state-provider, node-zk-config-provider),
  `wallet-sdk-facade 3.0.0`, `wallet-sdk-hd 3.0.3`, `rxjs 7.8.2`,
  `ws 8.18.1`.

## Layout

- Harness: `build/midnight-testnet-spike/` (untracked; `/build/` is
  gitignored). Fresh npm project with the pins above; adapt copies of the
  devnet spike scripts (`harness/*.mjs` in the devnet dossier) with a
  preprod config module. Keep the devnet spike tree pristine.
- **Secrets discipline:** the fresh wallet seed/keys live ONLY under
  `build/midnight-testnet-spike/` (gitignored). Never write them into the
  dossier, logs destined for the dossier, or git. The bech32 address and
  tx IDs are public data and belong in evidence.
- Dossier: this directory — EVIDENCE.md + `harness/` copies of the final
  scripts/config (seed redacted).

## Acceptance criteria

1. **Compile leg:** unchanged artifacts OK — reuse the devnet spike's
   `compact-out` (byte-identical recompile acceptable; record hash).
2. **Wallet leg:** fresh HD wallet; address derived; sync against public
   indexer evidenced (sync progress logs).
3. **Funding leg:** tNIGHT received via faucet (tx ID recorded) or
   clean-handoff human pause per the protocol above; DUST registration tx
   recorded; DUST balance > 0 evidenced before deploy.
4. **Deploy leg:** deploy tx confirmed on Preprod (tx ID + block height);
   contract address recorded; initial readback status=0/empty; explorer
   cross-check if the explorer is queryable programmatically.
5. **Call legs:** POST-MESSAGE positive (readback shows payload), second
   POST negative with `BB-POST-001`, CLEAR-MESSAGE, readback after each.
6. **EVIDENCE.md:** commands, versions, digests, tx IDs, timings, honest
   failure record. Note anything that differs from devnet behavior.

If blocked: document precisely what failed, what was tried, what is
needed. A documented blocker is a valid outcome; a faked verification is
not.

## Boundaries

- Write only: `build/midnight-testnet-spike/` and this dossier directory.
- Never touch: `examples/**/*.uplc`, `corpus-idiomatic/`, `CLAUDE.md`,
  `src/backend/`, `src/kernel/`, `src/midnight/`, `migration-ledger.json`,
  `lode/critical-review/defect-remediation-r1/`, and any other campaign's
  in-flight files (blaster-completion, language-family).
- No git commits (controller-owned). No attribution trailers anywhere.
- Load discipline: hold heavyweight steps while 5-min loadavg > 40.
- Stop the local proof-server container when the run completes (or on
  final-blocker stop), and record final stack state in EVIDENCE.md.

## Report back

Final status per AC 1–6, paths, tx IDs, faucet outcome (API vs human
handoff), stack state, and any deviations. Controller reviews, relays any
human step to the user, then commits.

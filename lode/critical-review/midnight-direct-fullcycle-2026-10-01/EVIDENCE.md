# EVIDENCE — Gate G4: compactc-free full cycle on devnet with real proofs

**Date:** 2026-10-01 · **Gate:** G4 of `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md`
**Implementor:** mus · **Controller:** kimi · **No commits** (working tree only).
**Work order:** `WORK-ORDER.md` (this dir).

**Verdict: GREEN.** A contract produced entirely by the CABOL direct backend
(exec-IR + Lane E executor + Lane S layout-v2 keys, zero compactc anywhere)
was deployed to a fresh docker devnet and exercised end-to-end: deploy,
POST with a real proof-server 8.0.3 proof, BB-POST-001 negative with zero
server contact, CLEAR with a real proof — all confirmed on-chain with
indexer readbacks. This is the first on-chain acceptance test of
direct-produced keys/proofs: every confirming tx IS the on-chain VM
verifying against our VKs.

## 1. Cycle record (all confirmed)

Scratch: `build/midnight-direct/g4/` (compose + dapp + evidence; git-ignored).
Run log: `evidence/g4-run.jsonl` (24 rows; copy in `harness/`).

| step | tx id | block | status | readback |
|---|---|---|---|---|
| fund test wallet | `00bac909…47ec24cd8` | — | submitted | 100M NIGHT observed (note §5.3) |
| deploy (fresh) | `00baa60b…45400e3` | 75 | SucceedEntirely | status 0, empty msg, zeroed author |
| POST `HELLO G4` | `00d17ad9…bf2ef232` | 79 | SucceedEntirely | status 1, `HELLO G4`, author `3c748f9c…` |
| negative POST | — (none submitted) | — | BB-POST-001 client-side | unchanged (status 1, payload intact) |
| CLEAR | `0045abaf…9a8a033` | 83 | SucceedEntirely | status 0, empty msg, zeroed author |

Contract: `e3861e614e6a58d74615e4353841189655b75880410fdecf97586dfcd6ea0ca0`
(fresh — Lane D's `be85e3e7…` contract was NOT reused).
Total runtime 107s.

## 2. Deploy + VK bytes (4/4)

Fresh shim path: Lane E executor `Contract` class (real circuit bodies) +
`NodeZkConfigProvider` over `build/midnight-direct/layout-v2/bboard/`
(Lane S SHA256SUMS 9/9, re-hashed into row `g4-input`).

| circuit | layout-v2 sha256 | deploy-side | indexer-side |
|---|---|---|---|
| post_message | `defe80d0…096158` | MATCH | MATCH |
| clear_message | `91638395…1903dcd0` | MATCH | MATCH |

`commit`: N/A — a pure circuit, not a contract operation, so no VK is
embedded on-chain (per-circuit commit proof evidence: Lane S dossier §4).

## 3. Real proofs (per-circuit, via 8.0.3)

Captured at the proving seam by a wrapper with exactly the stock
`httpClientProofProvider` semantics (`proveTx` → `unprovenTx.prove` with the
initial cost model), attributed per keyLocation. Raw bytes on disk under
`build/midnight-direct/g4/evidence/`.

| circuit | check | prove | proof sha256 | proof bytes |
|---|---|---|---|---|
| post_message | 12 nulls, 10ms | 1992ms | `6deebe6c…5b62238` | 4508, `midnight:proof-versioned:` magic |
| clear_message | 15 nulls, 30ms | 2552ms | `ee86ac26…4a3fb3ac` | 4508, versioned magic |

- `g4-post_message.prove.bin` / `.preimage.bin` (245 B preimage
  `758b22e3…e55b8`); `g4-clear_message.prove.bin` / `.preimage.bin`
  (272 B, `7deabe5c…6395`). File shas match the JSONL rows.
- Server counters (docker logs) around POST: /check 0→1, /prove 3→5.
  Around CLEAR: /check 1→2, /prove 5→7. The +1 /check and +1 attributed
  /prove per phase are ours; the second /prove in each phase is
  wallet-side zswap balancing through the wallet's own proving URL
  (outside the capture wrapper — recorded here, not attributed).
- The three pre-existing /prove counts at POST time are wallet balancing
  from fund/dust-register/deploy (deploy carries no contract proofs).

## 4. Negative (BB-POST-001, zero server contact)

Second `post_message` while occupied threw client-side at circuit
simulation: `failed assert: BB-POST-001: BOARD IS OCCUPIED` (same error
shape as the compactc spike). Server counters before/after: /check 1→1,
/prove 5→5 — **unchanged**. No tx submitted. Follow-up readback identical
(status 1, `HELLO G4`, author unchanged).

## 5. Honesty ledger

1. **Attempt 1 failed (recorded, resolved):** dust registration needed 3
   tries (1010/138 race, the documented Lane D pattern), then deploy
   balancing failed `InsufficientFunds` — 100M NIGHT had not yet generated
   spendable dust. Fix: fund 1B NIGHT (10×, config deviation noted in-file)
   + InsufficientFunds retry (30s backoff ×6) around deploy/post/clear.
   Retry is submit-safe: balance-time failures never reach submit. Log:
   `harness/g4-run-attempt1.jsonl`. Attempt 2 passed every step first try.
2. **Attempt 2 reused attempt 1's chain** (same devnet, same seeds): the
   test wallet held attempt 1's 100M coin plus the new 1B transfer; dust
   was already flowing (`test-dust: registered 0`). All G4 txs (deploy,
   POST, CLEAR) are attempt-2's own on block 75/79/83.
3. **`test-funded` shows 100M, not 1B:** `waitForFunds` fired on the
   already-present attempt-1 coin before the new transfer landed. Dust
   sufficed regardless; no step depended on the 1B figure.
4. **Cross-lane witness check (unplanned, positive):** the derived author
   key `3c748f9c…4a8a7` exactly matches the compactc spike's — same
   witness secret through the Lane E executor reproduces compactc's
   derivation on-chain.
5. **Not demonstrated:** BB-AUTH-001 (same wallet posted and cleared, as in
   the spike); commit on-chain (pure circuit, no contract operation);
   multi-contract or upgrade flows.

## 6. No-compactc statement

`grep -rin compactc` over compose + dapp src + package.json + run log: the
only hit is the prose word "Compactc-free" in a comment. No `compactc`
binary, npm package, `.compact` source, or `compact-out` directory in the
G4 path (artifact scan clean). SDK libs are the spike-pinned runtime/deploy
libraries (compact-js 2.5.0, compact-runtime 0.16.0, midnight-js 4.0.4,
wallet-sdk 3.0.x — `dapp/node_modules` symlinks the spike tree, Lane D
pattern). Producer chain: CABOL exec-IR → Lane E executor + Lane S layout-v2
→ zkir CLI keys.

## 7. Environment

Devnet `g4-node` / `g4-indexer` / `g4-proof-server`, all healthy:
`midnight-node:0.22.3` (`7489838b…`), `indexer-standalone:4.0.1`
(`fe64c7c5…`), `proof-server:8.0.3` (`8e6c36c3…`) — digests identical to
prior lanes. Indexer GraphQL 200 + node RPC 200 before the run. Host node
v24.21.0. Containers + devnet removed at closeout; no dangling
containers/volumes (verified §8).

## 8. Dossier copies + secret scan

`harness/`: compose.yml, package.json, config/wallet/board/run.mjs,
g4-run.jsonl, g4-run-attempt1.jsonl. The only 64-hex secrets are the
public-by-design devnet genesis seed, the spike-fixed test seed, and the
spike-fixed witness secret (all three already committed in prior
dossiers); plus the dev-default compose secret/beneficiary (Lane D
identical). No wallet files, level-db stores, or private keys copied.
Evidence rows contain only digests/addresses/tx ids; proof binaries stay
in git-ignored `build/` (shas in the JSONL).

## 9. Reproduction (from repo root; ~2 min + dust timing)

```bash
cd build/midnight-direct/g4 && docker compose up -d   # node/indexer/proof-server
cd dapp && node src/run.mjs                            # fund -> deploy -> post -> neg -> clear
# expect: 3x SucceedEntirely; vk 4x true; negative counters unchanged; [done]
cd .. && docker compose down                           # closeout
```

## 10. Acceptance verdict

| Criterion | Result |
|---|---|
| 3 confirmed devnet txs + readbacks, VK bytes identical | GREEN (§1, §2) |
| 2 real 8.0.3 proofs with per-circuit digests, confirmed on-chain | GREEN (§3) |
| Negative short-circuits client-side, counters unchanged | GREEN (§4) |
| Dossier + honesty ledger; containers removed; tree clean | GREEN (§5–§8) |

**Gate verdict: GREEN.**

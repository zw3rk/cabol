# EVIDENCE — Flip gate (b): second-family devnet parity (confirmatory)

**Date:** 2026-10-02 · **Lane:** LANE 2 of the flip+verify campaign ·
**Implementor:** mus · **Controller:** kimi · **No commits** (working
tree only). **No `src/**` / `test/**` changes** (all green — no
divergence bug, nothing to stop for).

**Verdict: PARITY HOLDS on every applicable equivalence-basis row.**
Same CABOL source, one fresh devnet, direct leg first (default backend,
NO `--midnight-backend` flag — this lane also exercises the flip),
managed leg second (compactc 0.31.1): identical state transitions
0→7→42→100, identical single-cell ledger shape, proofs accepted
on-chain on both, fees exact 2/3 steps with the third fully reduced to
tx-size variance (same size ⇒ same fee across routes), VKs
self-consistent on both. Reject/witness rows are N/A for the
WO-suggested family (recorded honestly in §2, not faked).

## 0. Inputs (same both legs)

- Family: `disclosed_scalar_ledger_write` (the WO's suggestion).
  CABOL source:
  `test/golden/midnight/disclosed_scalar_ledger_write/disclosed_scalar_ledger_write.cabol`.
  One `Uint<64>` ledger cell `counter`, one circuit `set_counter`
  (unconditional disclosed write, no witnesses, no assert).
- Family justification: deployable + callable with ledger-state
  readback; compactc-accepting non-loop family per the FU2 list; NOT
  `map_insert_abi` (open exec-crosscheck blocker); NOT an R7 loop
  family (compactc depth wall — no managed leg possible).
- Same `.compact` both routes: `direct-pkg/contract.compact`,
  `direct-pkg0/contract.compact`, `managed-pkg/contract.compact` are
  byte-identical (sha256 `22937881…106f683`).
- Set values: 7, 42 (main runs), 100 (fee-recheck §4). Wallet seeds:
  genesis master + G4/spike-identical test seed. Fund 1B NIGHT per leg
  (G4/Lane V lesson).
- Devnet: fresh `gateb-*` containers, same images/digests as G4/Lane V
  (node 0.22.3 `7489838b…`, indexer 4.0.1 `fe64c7c5…`, proof-server
  8.0.3 `8e6c36c3…`), all healthy before the runs.

## 0b. Key provenance + the fail-closed gate (read before §2)

The direct compile (no flag, post-flip default) emits the Lane X
package (`contract/index.js`) and the text IrSource
(`set_counter.zkir`, 35 lines) but carries
`MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED` with empty `keys/`:
the serializer/key/proof-runner gate chain cannot complete because
**no proof-tool delegation is configured in this environment**
(`CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL` unset; no pinned tool contract
is shipped in the repo — backend.ml:5454). This is environmental,
not family-specific: the control compile of the Lane V
bulletin-board family in the same shell fails the gate identically
(`build/midnight-gateb-parity2/control-bboard-pkg/`, keys/ empty,
`control-compile.stderr`). A fully-trusted compile is therefore not
operable in this lane for ANY family; the lane follows the Lane V
assembly protocol (backend package + fresh `zkir compile` keys over
the backend text IR), anchored as Lane V was:

- Fresh `set_counter.bzkir` is **byte-identical to the checked-in
  golden** `test/golden/midnight/disclosed_scalar_ledger_write/zkir.set_counter.bzkir.golden`
  (`cmp`, no diff).
- Second fresh keygen (`rekeygen/`, `zkir compile`, k=7 rows=90)
  reproduces prover (41317 B), verifier (1351 B) AND bzkir (91 B)
  **byte-identically** — the keygen step is deterministic.
- Downstream acceptance: proof-server 8.0.3 check+prove 200 on every
  call, all txs SucceedEntirely, VKs match deploy-side AND
  indexer-side (§2 row —).

The managed leg likewise ran compactc manually
(`MIDNIGHT-TOOLCHAIN-MISSING` in `managed-pkg/` — compactc not on
PATH; `compactc.bin <src> <targetdir>` over the identical
`.compact` → `compact-out/`), the spike/Lane V pattern.

## 1. Cycle records (8 txs, all SucceedEntirely)

Scratch: `build/midnight-gateb-parity2/` (compose, direct-pkg0,
compact-out, both dapps, zkconfigs, evidence; git-ignored). Run logs:
`evidence/gateb-direct-run.jsonl`, `evidence/gateb-managed-run.jsonl`,
`evidence/gateb-{direct,managed}-recheck.jsonl`, per-call
`gateb-*-set_counter-{2,4}.{prove,preimage}.bin`.

Direct leg (`047eb5d9…`, 187 s, first try every step):

| step | tx id | block | readback |
|---|---|---|---|
| deploy | `000c53eb…5ade15dd` | 31 | counter 0 |
| SET 7 | `00c86f5b…62ac32b` | 35 | counter 7 |
| SET 42 | `00acd340…80e5523` | 38 | counter 42 |
| recheck SET 100 | `0037dff6…7d83c3` | 73 | counter 100 |

Managed leg (`57674fe9…`, 96 s, first try every step):

| step | tx id | block | readback |
|---|---|---|---|
| deploy | `0015415a…35f0` | 53 | counter 0 |
| SET 7 | `00c7fb42…ab841` | 56 | counter 7 |
| SET 42 | `00011b60…b470b2` | 59 | counter 42 |
| recheck SET 100 | `002c7995…3578b` | 78 | counter 100 |

## 2. Parity table (equivalence basis §1–6, Lane V vocabulary)

| # | Row | Direct | Managed | Verdict |
|---|---|---|---|---|
| 1 | State transitions (indexer readback each step) | 0→7→42→100 | 0→7→42→100 | **MATCH** |
| 1 | Decoded ledger shape | single cell `counter` | single cell `counter` | **MATCH** |
| 2 | Reject semantics | no circuit reject exists (no assert/require) | same — 4/4 SucceedEntirely both | **N/A** (family admits none; Lane V proved rejects for the route pair) |
| 3 | Witness derivation | no witnesses (`{}`, no private inputs) | byte-identical `{}` | **N/A-vacuous** (Lane V proved witnesses for the route pair) |
| 4 | Proving behavior | 2940 B versioned proofs, check+prove 200, txs confirm | 2940 B versioned proofs, check+prove 200, txs confirm | **MATCH** (bytes differ = proof randomness, per WO) |
| 4 | Prove timings | 1121/163/153 ms | 264/206/178 ms | **DIVERGE** — wall-clock noise (see §3) |
| 4 | Proof-server counters/phase | +1 check / +2 prove per call (1 attributed + 1 wallet zswap) | identical +1/+2 pattern | **MATCH** (G4 counter semantics both legs) |
| 5 | Fees (surfaced: paidFees=estimatedFees) | deploy 91000000001, set7 12996000001, set42 12998000001, set100 12998000001 | deploy 91000000001, set7 12996000001, set42 13010000001, set100 12996000001 | **MATCH exact** deploy+set7; set42 **DIVERGE-technical** 0.092% fully reduced to tx size (see §4) |
| 6 | Payload integrity | readbacks 0/7/42/100 exact | byte-identical values | **MATCH** |
| — | VK self-consistency | 1/1 deploy+indexer vs package keys | 1/1 deploy+indexer vs compactc keys | **MATCH** (each route internally consistent) |

WO-acceptance tension, recorded not hidden: the WO asks for
"identical reject shape" and "derived-key comparison" but suggests a
family with no reject path and no witnesses. Manufacturing a reject
(e.g. a client-side type error, identical SDK both legs) would test
nothing about the routes, so rows 2–3 are N/A with the Lane V
coverage cited. No STOP: this is a WO/family mismatch, not a route
divergence.

## 3. Expected divergences (stated reasons)

- **Proof bytes / tx ids / blocks / contract addresses differ** —
  proofs randomize and the legs are distinct on-chain contracts
  (WO-anticipated; not behavior).
- **Circuit text + artifacts differ by design**: text zkir direct 35
  lines (`aa6a096c…`) vs compactc 28 lines (`beca67a7…`); bzkir
  direct 91 B (`b6f175e5…`, = golden) vs compactc 77 B
  (`fa75eadb…`); prover keys 41317 B vs 41304 B (+13 direct);
  verifier keys 1351 B BOTH routes (digests differ). Same shape
  class, different producer — the WO's stated premise.
- **Prove/check wall-clock timings differ** (153–1121 ms direct,
  178–264 ms managed) — server-side scheduling noise, no
  behavioral content.
- **Preimage bytes differ** (121 B both legs main runs, 123 B both
  rechecks, different hashes) — randomized proof inputs, same sizes.

## 4. The set-42 fee delta (0.092%, fully reduced, not just bounded)

Direct set42: `12998000001`; managed set42: `13010000001` (Δ 12M).
Same-route rerun experiment (recheck SET 100 per leg via
`findDeployedContract`):

| call | direct fee | direct tx size | managed fee | managed tx size |
|---|---|---|---|---|
| set(7) | 12996000001 | 6572 B | 12996000001 | 6572 B |
| set(42) | 12998000001 | 6573 B | 13010000001 | 6579 B |
| set(100) | 12998000001 | 6573 B | 12996000001 | 6572 B |

(Tx sizes = largest extrinsic per block via node RPC
`chain_getBlock`, blocks 35/38/73 + 56/59/78; other extrinsics
367/53/11 B system calls in all six blocks.)

The size→fee mapping is **identical across routes**: 6572 B →
12996M (3 samples, both routes), 6573 B → 12998M (2 samples),
6579 B → 13010M (1 sample). Same size ⇒ same fee across routes,
exactly. The 12M delta is fully explained by the managed set-42 tx
being 7 bytes larger — run-to-run tx-content variance (proof
randomness downstream), demonstrated within-route (managed's own
sizes: 6572/6579/6572; direct's own: 6572/6573/6573). Stronger
than Lane V's standing (which bounded its 0.012% delta by
same-route noise without isolating it): here the delta reduces to
zero given size. Recorded DIVERGE-technical with this analysis;
NOT a route inequivalence, NOT a bug (no STOP).

## 5. Gate-(b) standing (recommendation input only — decision is the controller's + user's)

This lane is the flip's gate-(b) evidence, run post-flip as
confirmation. It contributes: (a) a second family through the full
parity protocol with PARITY HOLDS; (b) the direct leg compiled with
NO backend flag, i.e. through the new default — the flip is
exercised end-to-end on devnet, not just in the suite; (c) the fee
row is now the strongest in the campaign (exact size→fee reduction);
(d) the fail-closed gate is observed working as designed (clean
refusal + empty keys/ under undelegated env, identical for both
families — §0b), with the Lane V assembly + golden anchor as the
operable protocol until a tool contract is pinned.

## 6. Honesty ledger

1. **Gate FAILED on both direct compiles** (§0b) — environmental
   (no proof-tool delegation), control-confirmed on the Lane V
   family. Keys are fresh `zkir compile` over backend text IR,
   golden-anchored + determinism-proven. No gate was bypassed to
   get a green: the refusal is documented and the assembly matches
   the Lane V precedent exactly.
2. **Same-devnet sequential legs**: managed leg reused the funded
   test wallet (G4-attempt-2 / Lane V precedent); each leg's
   fund-tx is its own and logged.
3. **Fee-recheck scripts** (`recheck.mjs` per leg) attach via
   `findDeployedContract` — a second independent VK check per leg
   (attach verifies local VKs against deployed state; both
   attached clean).
4. **Not demonstrated**: circuit-level rejects / witnesses on THIS
   family (none exist — §2); map shapes; loops; mainnet.

## 7. Environment

`gateb-node` / `gateb-indexer` / `gateb-proof-server`, all healthy,
same image digests as G4/Lane V (node 0.22.3 `7489838b…`,
indexer 4.0.1 `fe64c7c5…`, proof-server 8.0.3 `8e6c36c3…`).
Stopped + removed at closeout (see §8). Host node v24.21.0. CABOL
binary `_build/default/src/cabol.exe` at HEAD `0851e64b7` (plus
uncommitted LANE 1 flip work — controller commits). compactc
0.31.1 + zkir 2.1.0 (`build/midnight-tools/compact-0.31.1/`).

## 8. Dossier copies + secret scan + reproduction

`harness/`: compose.yml, both dapps (`config/wallet/counter/run/
recheck.mjs` + package.jsons; `contract/index.js` referenced by
digest — direct `a7fd266f…133b2`, managed `72aa5827…1c8b` —
reproducible via §0b, not copied), both run JSONLs + both recheck
JSONLs, `sizes.json` (fee/size table), `digests.txt` (artifact
shas). Proof/preimage `.bin` files stay in build/ (sizes + shas in
JSONLs). No wallet files, no seeds, no secrets in the dossier
(spike-fixed public values only, same as Lane V). Devnet
`docker compose down` at closeout; `data/` (chain bind-mount) left
in build/ untracked.

Reproduction: build CABOL at the recorded HEAD + LANE 1 flip,
compile `disclosed_scalar_ledger_write.cabol` with no flag,
`zkir compile` over `set_counter.zkir`, compactc 0.31.1 over the
managed `.compact`, `docker compose up`, `node src/run.mjs` per
leg, `node src/recheck.mjs <addr>` per leg.

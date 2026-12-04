# EVIDENCE — Lane V: parity & semantic equivalence (managed vs direct)

**Date:** 2026-10-01 · **Lane:** V of `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md`
(last lane before G5) · **Implementor:** mus · **Controller:** kimi ·
**No commits** (working tree only). **No `src/**` / `test/**` changes**
(all green — no divergence bug, nothing to stop for).

**Verdict: PARITY HOLDS on every equivalence-basis row.** Same CABOL
source, same devnet instance, direct leg first (backend-emitted Lane X
package), managed leg second (compactc 0.31.1): identical state
transitions, identical reject shape with zero server contact on both,
byte-identical derived author key, proofs accepted on-chain on both,
fees surfaced on both (exact match 2/3 steps; 0.012% clear delta
analyzed below), identical payload round-trip.

## 0. Inputs (same both legs)

- CABOL source: `test/golden/midnight/privacy_bulletin_board/privacy_bulletin_board.cabol`
  (the Lane X golden-pinned copy; the `examples/` twin differs by
  leading whitespace only — verified by diff).
- Message bytes: `HELLO PARITY`; witness secret: spike-fixed
  `01234568…` (`AUTHOR_SECRET_HEX`, public by design); wallet seeds:
  genesis master + `cabad00d…` test seed (G4/spike identical).
- Fund 1B NIGHT both legs (G4 lesson; spike's 100M starved deploy).
- Devnet: fresh `parity-*` containers, same images/digests as G4
  (node 0.22.3 `7489838b…`, indexer 4.0.1 `fe64c7c5…`, proof-server
  8.0.3 `8e6c36c3…`), all healthy, endpoints 200 before the runs.

## 1. Cycle records (6 txs, all SucceedEntirely)

Scratch: `build/midnight-direct/parity/` (compose, direct-pkg,
compact-out, both dapps, evidence; git-ignored). Run logs:
`evidence/parity-direct-run.jsonl` (attempt 2; attempt 1 preserved as
`parity-direct-run-attempt1.jsonl`, see §6.1),
`evidence/parity-managed-run.jsonl`.

Direct leg (`d41316a8…`, 107 s):

| step | tx id | block | readback |
|---|---|---|---|
| deploy | `00b806a4…4a41b29` | 233 | status 0, empty msg, zeroed author |
| POST `HELLO PARITY` | `008fecf8…3e65995` | 237 | status 1, `HELLO PARITY`, author `3c748f9c…` |
| negative POST | — (none) | — | BB-POST-001 client-side, state unchanged |
| CLEAR | `00275b79…10569d11` | 241 | status 0, empty msg, zeroed author |

Managed leg (`db7f2c5c…`, 110 s, first try):

| step | tx id | block | readback |
|---|---|---|---|
| deploy | `001da6f3…68df4e` | 260 | status 0, empty msg, zeroed author |
| POST `HELLO PARITY` | `003a9f4d…711291` | 264 | status 1, `HELLO PARITY`, author `3c748f9c…` |
| negative POST | — (none) | — | BB-POST-001 client-side, state unchanged |
| CLEAR | `00ea4244…819f128d` | 268 | status 0, empty msg, zeroed author |

## 2. Parity table (equivalence basis §1–6)

| # | Row | Direct | Managed | Verdict |
|---|---|---|---|---|
| 1 | State transitions (indexer readback each step) | 0→1→1→0, shapes match | 0→1→1→0, shapes match | **MATCH** |
| 1 | Decoded ledger shape | board_status/current_message/author_public_key | same three cells | **MATCH** |
| 2 | Reject semantics | `failed assert: BB-POST-001: BOARD IS OCCUPIED`, counters 1→1 / 5→5 | byte-identical error shape, counters 3→3 / 11→11 | **MATCH** |
| 3 | Witness derivation | author `3c748f9c7c567a20…` (full-hex in JSONL) | byte-identical full hex | **MATCH** |
| 4 | Proving behavior | 4508 B versioned proofs, check+prove 200, txs confirm | 4508 B versioned proofs, check+prove 200, txs confirm | **MATCH** (bytes differ = proof randomness, per WO) |
| 4 | Prove timings | post 2139 ms, clear 2487 ms | post 3224 ms, clear 2790 ms | **DIVERGE** — wall-clock noise (see §3) |
| 4 | Proof-server counters/phase | +1 check / +2 prove (1 attributed + 1 wallet zswap) | identical +1/+2 pattern | **MATCH** (G4 counter semantics both legs) |
| 5 | Fees (surfaced: paidFees=estimatedFees) | deploy 264400000001, post 17120000001, clear 16484000001 | deploy 264400000001, post 17120000001, clear 16482000001 | **MATCH exact** deploy+post; clear **DIVERGE-technical** 0.012% (see §4) |
| 6 | Payload integrity | `current_message_raw` hex | byte-identical hex | **MATCH** |
| — | VK self-consistency | 4/4 deploy+indexer vs package keys | 4/4 deploy+indexer vs compactc keys | **MATCH** (each route internally consistent) |

## 3. Expected divergences (stated reasons)

- **Proof bytes / tx ids / blocks / contract addresses differ** — proofs
  randomize and the legs are distinct on-chain contracts (WO-anticipated;
  not behavior).
- **Circuit text + artifacts differ by design**: text zkir lines
  direct 144/188 vs compactc 88/104 (post/clear); bzkir direct
  350/449 B vs compactc 242/279 B; prover keys ~2.81 MB both (direct
  +119/+328 B); verifier keys 2119 B BOTH routes; all digests differ.
  Same shape class, different producer — the WO's stated premise.
- **Prove/check wall-clock timings differ** (2.1–3.2 s range both
  legs) — server-side scheduling noise, no behavioral content.
- **Preimage bytes differ** (253/272 B both legs, different hashes) —
  randomized proof inputs, same sizes.

## 4. The clear-fee delta (0.012%, analyzed, not assumed)

Direct clear: `16484000001`; managed clear: `16482000001` (Δ 2M).
Isolated as far as the lane can take it:

- Same-route rerun experiment (managed contract, `SECOND` post +
  clear, `evidence/parity-fee-recheck.jsonl`): managed clear #2 fee =
  `16482000001` — EXACTLY reproduces. Managed post #2 fee =
  `16560000001` vs post #1 `17120000001` — same route, same circuit,
  **3.3% run-to-run variance** (560M).
- On-chain tx sizes (node RPC `chain_getBlock`): post#1 8290 B →
  17120M vs post#2 8283 B → 16560M (size-correlated within post);
  but deploy 8089/8090 B → identical 264400M and post#1 ±1 B →
  identical 17120M, while clear 8317/8316 B → 2M apart. Cross-step
  fee/size runs inverse (smallest tx, highest fee). Conclusion: fee
  is NOT a pure size formula (±1 B moves nothing elsewhere); the 2M
  clear delta is consistent with estimator quantization near a
  boundary, per-block dust/state inputs, or coin-selection content
  effects — cause not isolated to one element.
- Standing: the delta is **dwarfed by demonstrated same-route noise**
  (2M vs 560M post variance) and carries no behavioral content (same
  status, same transitions, same acceptance). Recorded DIVERGE-technical
  with this analysis; NOT a route inequivalence, NOT a bug (no STOP).

## 5. Advisory-gate flip proposal (recommendation only — decision is the controller's + user's)

**Question:** should `official-direct-zkir` become the default backend
mode (replacing `compact-managed-zkir`)?

**Evidence FOR:**

1. This lane: behavioral parity with the compactc route on every
   observable row — same transitions, same reject shape, identical
   derived keys, proofs accepted on-chain, fees surfaced and equal
   class. The direct route is no longer "experimental" in behavior.
2. Provenance chain is end-to-end CABOL-owned and audited: OCaml
   serializer byte-equal to the reference (Lane X), transcript
   discipline source-cited to pinned upstream (Lane S), per-circuit
   8.0.3 acceptance (G4), keys deterministic (this lane: fresh keygen
   byte-identical to pkg-real).
3. The managed route remains available as fallback; the promotion
   machinery (Lane X item 4) already implements selectable + default
   separately, so a flip is a one-line default change with the gate
   intact.

**Evidence AGAINST (flip blockers, in order):**

1. **MZK-K map membership is upstream-blocked** (CURRENT-LIMITATIONS
   §1): any contract needing map lookups fails closed on the direct
   route while compactc… also cannot do it officially (same upstream
   hole) — parity, not a direct-route deficit, but a default flip
   must not imply broader coverage than exists.
2. **R7 unrolled loops are an OPEN BUG** (§6): unrolled
   `PERFORM VARYING/UNTIL` never converges. The bulletin board has no
   loops so parity is unaffected, but a default flip promotes a
   backend that miscompiles loop-family contracts. This is the
   strongest single blocker.
3. **Legacy carve-outs** (§7): map-insert and index-access-over-
   transcript circuits stay on the legacy path. flipping the default
   makes the carve-outs the default experience for those shapes.
4. **Mainnet untested** (both routes; direct route additionally has
   exactly one devnet family proven end-to-end).
5. **Fail-closed UX**: outside the supported subset the direct route
   errors (correct) where a user might expect compilation (managed
   route compiles more shapes via compactc, minus officiality).

**Recommendation:** DO NOT flip the default yet. Gate the flip on (a)
the R7 loop-convergence fix + a zkir-VM/exec-IR convergence test, and
(b) one more contract family (with a map insert on the legacy path)
proven through the same parity protocol, so the flip record covers
both emission paths. Revisit at G5: if (a)+(b) land, the evidence in
this dossier plus Lane X supports flipping with the managed route kept
as `--midnight-backend compact-managed-zkir` fallback.

## 6. Honesty ledger

1. **Direct attempt 1 hung in first deploy** (no rows after
   `deploy-dust-balance`, node at 200%+ CPU ~13 min; log preserved as
   `parity-direct-run-attempt1.jsonl`, 7 rows). Killed, reran: attempt
   2 passed every step first try in 107 s. Same standing as G4's
   attempt-1/attempt-2 (fresh-chain dust/coin-maturation pathology in
   wallet-side balancing; no package or harness change between
   attempts). Root cause not isolated beyond that — no evidence
   points at the shipped package (identical bytes passed two smokes
   and attempt 2).
2. **Managed compile `contract/` dir is mixed provenance**: CABOL's
   `index.js` + compactc's `index.js.map`/`index.d.ts`; `keys/`+`zkir/`
   are compactc's (byte-identical to direct `compactc` invocation —
   verified by cmp). Out of Lane V scope (no src changes); flagged
   for the controller. The managed leg used pure `compact-out`
   (spike pattern), so parity is unaffected.
3. **Same-devnet sequential legs**: managed leg reused the funded
   test wallet (2B total, `registered: 0` dust) — G4-attempt-2
   precedent; each leg's fund-tx is its own and logged.
4. **Not demonstrated**: BB-AUTH-001 (same wallet posted and cleared,
   as in all prior lanes); commit on-chain (pure circuit); second
   contract family; mainnet.

## 7. Environment

`parity-node` / `parity-indexer` / `parity-proof-server`, all healthy,
same image digests as G4. Host node v24.21.0. CABOL binary
`_build/default/src/cabol.exe` built at HEAD `b9562d6b8` (sha
`57804db0…`). compactc 0.31.1 (`build/midnight-tools/`); zkir 2.1.0
(compactc-bundled) for the fresh direct package (pins reconstructed
from pkg-real's recorded values; fresh keys byte-identical to
pkg-real; index.js + bzkir byte-identical to goldens).

## 8. Dossier copies + secret scan + reproduction

`harness/`: compose.yml, both dapps (`*.mjs` + package.jsons;
managed `contract/index.js` referenced by digest
(`efe35f22…5b134b`, = `compact-out/contract/index.js`, reproducible
via compactc 0.31.1 over the §0 source), not copied; direct `index.js`
= pinned golden bytes),
pins/*.json (public pinned values only), both run JSONLs,
fee-recheck script + JSONL, attempt-1 JSONL. No wallet files,
level-db stores, or private keys. 64-hex strings are tx ids,
addresses, digests, the public test seed/secret, and dev-default
compose values only.

Reproduction (from repo root):

```bash
cd build/midnight-direct/parity && docker compose up -d
cd direct-dapp && node src/run.mjs     # fund -> deploy -> post -> neg -> clear
cd ../managed-dapp && node src/run.mjs # same cycle, compactc route
cd .. && docker compose down           # closeout (see §9)
```

## 9. Acceptance verdict

| Criterion | Result |
|---|---|
| Both legs full cycles on-chain with readbacks (6 txs) | GREEN (§1) |
| Parity table complete; every DIVERGE reasoned | GREEN (§2–§4) |
| Flip proposal written and evidence-backed | GREEN (§5 — recommendation only) |
| Containers removed; tree clean except dossier | GREEN (parity-* containers + network removed, none remain; no src/test changes) |

**Lane verdict: GREEN.**

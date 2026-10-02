# EVIDENCE — LANE 3: R7 512-unrolled loop on preprod (STOP-and-report)

**Date:** 2026-10-02 · **Lane:** LANE 3 of the flip+verify campaign ·
**Implementor:** mus · **Controller:** kimi · **No commits.** **No
`src/**` / `test/**` changes** (honest-failure STOP per WO — platform
proving constraint, fix is src-side and out of lane).

**Verdict: STOP — stateless circuits are UNPROVABLE on proof-server
8.0.3, so the R7 on-chain demo cannot complete.** Deploy of the
512-unrolled native package SUCCEEDS on preprod (`SucceedEntirely`,
VKs match 3-way); the first call's `/check` 400s with a server-side
`Public transcript input mismatch` whose root cause is isolated to a
platform discipline + a backend soundness gap (below). The
`r7_dyn_varying` fallback is declined by construction (equally
stateless — same mechanism, would burn fees to re-prove it).

## 0. Funding gate (PASS — no shortfall)

G5 `balance-check.mjs` recipe (restored sync state,
`waitForUnshieldedAndDust`), same wallet
`mn_addr_preprod12mekyplhc3s8k6z762mjv2jvcslkn7exhw43twgcu6d03j2zgwms2g8hu7`:

- Gate (06:07 UTC, terminal-observed): NIGHT 5000000000, dust
  `7005993154999993993`, 1 coin. (The JSON file was later
  overwritten by the dust-after reading — §7; gate values are quoted
  from observed output, not reconstructed.)
- Dust after (06:31 UTC, `evidence/dust-after.json`):
  `7065019534999991991` — accrual exceeds the 2-deploy spend (G5
  upper-bound honesty note applies).

Gate PASSED, run authorized.

## 1. Inputs and pins

- Contract source:
  `test/golden/midnight/r7_dyn_until/r7_dyn_until.cabol`
  (`PROBE-DYN-UNTIL`: `PERFORM UNTIL COUNTER > LIMIT-VALUE`,
  `GOBACK RETURNING COUNTER`; no ledger cells, no witnesses).
- Compile: post-flip DEFAULT backend, no `--midnight-backend` flag
  (`pkg-default/`), digest-compared vs explicitly-flagged
  (`--midnight-backend official-direct-zkir`, `pkg-flagged/`):
  `contract/index.js`, `contract.compact`, `contract.midnight-exec.json`,
  `contract.midnight-abi.json`, `contract.midnight-ir.json` all
  **byte-identical**, same file set. The deployed package is the
  default's bytes.
- IR minor: default emits minor-1; the controller-verified keys are
  minor-0. Recompile with `CABOL_MIDNIGHT_IR_MINOR=0` (still no
  backend flag, `pkg-minor0/`): text IR **byte-identical** to the
  keys' IR (6172 lines; the minor-1 diff was the version line only),
  and `contract/index.js` **byte-identical** to the minor-1
  package's — the deployed package is minor-independent.
- Keys (`build/midnight-r7-guard-range/keys/`, controller-verified):
  `r7_dyn_until.{bzkir 25103 B, prover 16914526 B, verifier 1351 B}`,
  k=16, rows=48229. Fresh `zkir compile` re-run (`rekeygen/`)
  reproduces bzkir + prover + verifier **all three byte-identically**
  (determinism anchor, Lane V style). zkconfig carries them renamed
  to `run.*` (circuit compactName): bzkir `95f8a2ce…`, prover
  `29d6ee40…`, verifier `483f59e3…` (full shas in `r7-run.jsonl`
  row `r7-input`).
- Local semantic probes (`probe/`, no chain): `run(3)→4`,
  `run(511)→512`, `run(512)` and `run(1000)` throw
  `failed assert: PERFORM-UNTIL-UNROLL-LIMIT: PERFORM UNTIL did not
  reach its UNTIL condition within 512 unrolled iterations`. Return
  value lands in `proofData.output`; `publicTranscript` is empty
  (no ledger ops — the shape that matters in §3).
- Proof server: `midnightntwrk/proof-server:8.0.3` digest
  `sha256:8e6c36c3…` (same as G4/G5/Lane 2), container
  `midnight-testnet-proof-server`, port 6300, `/` 200 before runs.
- git HEAD at run: `0851e64b7` (+ uncommitted LANE 1 flip work).

## 2. Preprod transcript (deploy green, call blocked)

Scratch: `build/midnight-onchain-r7/` (pkgs, dapp, zkconfig,
rekeygen, pure-control, evidence; git-ignored). Machine log:
`evidence/r7-run.jsonl` (12 rows; the failed first deploy attempt
is row-class `deploy-attempt ok:false`, preserved).

- `deploy-attempt` #1 (first run): `Transaction submission error`
  (transient preprod submission hiccup — NOT InsufficientFunds).
  Retry predicate widened to
  `/InsufficientFunds|SubmissionError|submission error/i`
  (harness-side, this lane's file only); second run attempt #1 OK.
  (A standalone `deploy-probe.mjs` also deployed cleanly first try
  mid-diagnosis: tx `00006ba2…f30` `SucceedEntirely` — orphan
  deploy, address unrecorded, dust only; see §6.)
- `deploy` — contract
  `d5e2efe65ee0ce9d3e5adbbbdc73ce1f0a44b30e32c10218e63b5dd788779106`,
  tx `003762e7b7e30d8a4a8513e2e2ee457ef9aefbb5cd6a61fe18c82ab85267a79f73`,
  block 2800696, status `SucceedEntirely`. paidFees/estimatedFees
  `1` (preprod fee-display quirk, same class as G5).
- `readback-deployed` — contract visible on the indexer (`present:
  true`; stateless, no cells to decode).
- `vk-compare` — `run`: zkconfig sha == deploy-side sha ==
  indexer-side sha (`483f59e3…`, all `true`).
- `call-attempt` #1 (`run(3n)`): FAILED —
  `'check' returned an error: Failed Proof Server response:
  url="http://127.0.0.1:6300/check", code="400", status="Bad
  Request"`. No retry (not a funds/submission shape — a proving
  rejection). Run aborted per honest-failure rule; trap step never
  reached on-chain (its client-side semantics are proven locally
  in §1).

## 3. Root cause (isolated, src-side fix out of lane)

Server log (`docker logs midnight-testnet-proof-server`):

```
ERROR midnight_zkir::ir_vm: Public transcript input mismatch
  idx=0 expected=None computed=Some(03)
  memory=[03, 01] pis=[-, e90375fb…, 03]
```

Mechanism, source-cited to the pinned upstream
(`implementer/midnight-r4/upstream/ledger/`):

1. The R7 zkir consumes its public input with
   `declare_pub_input(var 0)` + `pi_skip{guard:1, count:1}`
   (text-IR lines 7–8; guard var 1 = `load_imm 01` = always-true).
2. `pi_skip` with a true guard cross-checks each consumed input
   against the preimage's `public_transcript_inputs`
   (`zkir/src/ir_vm.rs:425-449`): `expected =
   preimage.public_transcript_inputs[idx]` vs `computed =
   pis[…]`. Here expected=None (list empty) vs computed=Some(03).
3. Client-side, `public_transcript_inputs` is serialized ONLY from
   transcript ops (`ledger/src/construct.rs:527-541`:
   `guaranteed_public_transcript + fallible_public_transcript`
   programs' `iter_deref`). The input leg (`inputs=field_vec(input)`,
   :520) feeds `pis` — which is why 03 reaches `pis[2]` — but NOT
   the transcript list.
4. The executor produces ZERO transcript ops for `run` (no ledger
   queries; §1 local probe: `publicTranscript: []`). Captured
   `/check` preimage (`/tmp/r7-check-preimage.bin`, 101 B, via a
   stub provider — zero chain contact) confirms the empty
   transcript section against the 121 B working set_counter
   preimage with its 16 B transcript block.

So: **every zkir public-input consumption requires a matching
transcript entry, and transcript entries only arise from ledger
interactions.** A stateless circuit's inputs can never match —
`/check` 400s deterministically. (Outputs fail symmetrically:
`public_transcript_outputs` comes from `Popeq` ops, also absent.)

Platform confirmation — compactc agrees this class is unprovable:
compiling the equivalent pure Compact circuit
(`export circuit run(limit_value: Uint<64>): Uint<64> { return
limit_value; }`, `pure/pure.compact`) with compactc 0.31.1 yields
`contract-info.json` `"pure": true, "proof": false`,
`provableCircuits = {}`, and NO zkir/keys (control: the same
invocation on the ledger-backed set_counter emits zkir+keys
normally). This matches the already-recorded §8 note ("the pinned
toolchain assigns `proof:false` to stateless circuits"); this lane
contributes its runtime half: **forcing keys anyway (native keygen
over the text IR) produces artifacts the proof server rejects at
`/check`** — keygen success does NOT imply provability.

Backend soundness gap (controller-owned, NOT fixed in this lane —
no src changes allowed): the backend emits proving artifacts
(exec-ready `provableCircuits={run}`, IrSource Ready, keygen-able
text IR) for a circuit the platform cannot prove, instead of
refusing à la compactc's `pure/proof:false`. The fail-closed gate
does not cover this: its key link passes (keygen is pure crypto),
and unprovability only manifests at `/check` time. Suggested shape
(not implemented): refuse keys / mark non-provable for circuits
with no transcript-producing operations.

## 4. The "compactc cannot compile this" paragraph (corrected)

The WO asked for the depth-wall context (CURRENT-LIMITATIONS §8,
controller re-confirmed): pinned compactc 0.31.1 spins
exponentially on deep unrolled const chains (N=10 → 0.3 s, N=20 →
timeout; chain-10 exit 0 in 1.2 s, chain-20 timeout at 45 s,
R7-until-512 timeout at 90 s), so the 512-unrolled families cannot
be compiled by the pinned toolchain on EITHER route. That premise
stands — but the demo is blocked by a SECOND, deeper constraint
this lane proved on preprod: even with native-compiled artifacts
in hand (25103 B bzkir, k=16 keys), the platform cannot PROVE a
stateless circuit (`proof:false` class; `/check` 400 §3). The R7
on-chain demo needs a loop family WITH ledger effects (transcript
ops binding the inputs), or a backend pure-circuit refusal so the
failure surfaces at compile time instead of `/check` time.

## 5. Fallback declined (by construction, not by attempt)

`r7_dyn_varying`: exec golden shows `cells: []`, circuit `run`
returning `Uint<64>` — equally stateless, so its zkir consumes
public inputs against an equally empty transcript (§3 mechanism
applies identically). Attempting it would spend preprod fees to
re-prove the same 400. Declined with this reasoning recorded; no
STOP-rule violation (the WO's fallback targets a shape constraint
on `until`, and the blocker is class-wide purity, not an
until-shape).

## 6. Honesty ledger

1. **First-run deploy `Transaction submission error`** — transient
   preprod hiccup; retry predicate widened (harness-only change);
   rerun clean. Both attempts preserved in `r7-run.jsonl`.
2. **Orphan probe deploy** (`deploy-probe.mjs`, tx `00006ba2…f30`,
   `SucceedEntirely`) — spent dust only; address unrecorded (probe
   printed txId only). Notified here so the controller is not
   surprised by an extra deploy from this wallet.
3. **Gate-balance file overwritten** — `step0-balance.json` now
   holds the dust-after reading (same script, rerun); gate values
   in §0 are terminal-observed. `dust-after.json` is a copy of the
   final reading.
4. **`r7-run.jsonl` second-run rows append** — the file contains
   run 1 (deploy-fail) + run 2 (deploy-ok, call-400) rows, 12 total.
5. **Not demonstrated**: any R7 call on-chain (blocked §3);
   ledger-backed loop family (does not exist in corpus — future
   work); mainnet.

## 7. Environment + closeout

- Proof-server container stopped AND removed (`docker stop` +
  `docker rm midnight-testnet-proof-server`; filter shows none).
  Image retained. Wallet stopped; no background processes left.
- `pkg-{default,flagged,minor0}/diagnostics.json` all carry
  `MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED` with empty `keys/` —
  the Lane 2 environmental standing (no proof-tool delegation in
  this shell; control-confirmed family-independent). The lane
  used controller-verified + determinism-reproduced keys (§1).
- Writes: `build/midnight-onchain-r7/` + this dossier only. No
  dune invocations. `migration-ledger.json` untouched. No commits.
- Dossier `harness/`: `dapp/src/{r7,run}.mjs`,
  `dapp/src/contract/index.js` by digest
  (`sha256` in `digests.txt`, = `pkg-minor0` bytes, reproducible
  per §1 — file not copied to keep the dossier lean),
  `r7-run.jsonl`, `dust-after.json`, `digests.txt`,
  `sizes.txt` (key sizes + k/rows), `pure/pure.compact` +
  its `contract-info.json` (proof:false evidence). Proof/preimage
  bins: none produced (no /prove reached). No wallet files, no
  seeds, no secrets in the dossier (spike-fixed public values
  only). Balance script is G5's byte-copy (`cmp` in §8 note).

## 8. Reproduction

Build CABOL at `0851e64b7` + LANE 1 flip; compile
`r7_dyn_until.cabol` with no flag (+ `CABOL_MIDNIGHT_IR_MINOR=0`
for the keys' IR); `zkir compile` over the text IR (or copy
`build/midnight-r7-guard-range/keys/`); start proof-server 8.0.3
as `midnight-testnet-proof-server`; `node dapp/src/run.mjs` →
deploy `SucceedEntirely`, VKs match, `run(3n)` → `/check` 400
with the §3 server log. Pure-control: compile
`harness/pure/pure.compact` with compactc 0.31.1 → `"proof":
false`, no zkir/keys.

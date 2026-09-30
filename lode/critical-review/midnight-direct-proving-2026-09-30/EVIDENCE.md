# EVIDENCE — Lane P: proof plumbing (G4 rehearsal)

**Date:** 2026-09-30 · **Implementor:** mus · **Controller:** kimi
**Work order:** `WORK-ORDER.md` (this dossier)
**Verdict: STOP with precise mismatch (per WO boundaries).** The provider
wiring is proven end-to-end (a real 4508-byte proof came back in 4.0s
through it), the Lane E preimage is proven valid, and the negative path
is proven to short-circuit — but **no proof can be produced from G1
layout bytes**: both bboard circuits' `.bzkir` + `.prover` key material
are rejected by proof-server 8.0.3. Root cause is characterized to the
instruction level below. G4 is blocked on a G1 key-material follow-up
(controller-owned), not on plumbing.

## 1. Wiring (small, as required)

`build/midnight-direct/proving/rehearse.mjs` (the whole route):

```js
const bundle = CompiledContract.make('BulletinBoard', E.Contract).pipe(
  CompiledContract.withWitnesses(witnesses),
  CompiledContract.withCompiledFileAssets(LAYOUT.pathname)   // G1, SHA256SUMS 9/9 re-verified
);
const zkConfigProvider = new NodeZkConfigProvider(LAYOUT.pathname);
const proofProvider = httpClientProofProvider('http://127.0.0.1:6300', zkConfigProvider);
// … Lane E executor scripts S0/S1, initialize, createUnprovenCallTxFromInitialStates …
const provenTx = await proofProvider.proveTx(callTx.private.unprovenTx);
```

Container: `lane-p-proof-server` ← `midnightntwrk/proof-server:8.0.3`
(image `8e6c36c3c175`, present locally), `-p 127.0.0.1:6300:6300`,
recreated for the lane, stopped + removed at closeout. No `src/test`
changes, no compactc anywhere in the route, no commits.

## 2. The mismatch (exact)

`/check` with G1 `post_message.bzkir` + a valid Lane E preimage →
**HTTP 400 `bad input`** (provider surfaces code/status; bodies captured
via curl replay). Bisection matrix (same 253-B Lane E preimage throughout
unless noted):

| IR bytes | Keys | /check | /prove |
|---|---|---|---|
| G1 layout bzkir (150 B, `b0326b1b…`) | G1 | 400 | (gated) |
| compactc bzkir (242 B, `a8ff5f23…`) | — | **200, 0 failed instrs** | — |
| re-derived `jsonIrToBinary(G1 text)` (242 B `= compact`) | — | **200, 0 failed instrs** | — |
| re-derived (242 B) | G1 `.prover` | — | **400** (1.4 s, structural) |
| compact bzkir + compact keys | compact | — | **200, 4508-B `midnight:proof-versioned:` proof, 4.0 s**, sha256 `cc43ced1…` |

`clear_message` repeats the pattern exactly (G1 190 B → 400; compact
279 B + Lane E clear preimage → 200). Systematic across bboard, not one
bad file. `commit` (phc) is NOT affected: its layout bzkir equals
`jsonIrToBinary` output (82 B, match) — consistent with Lane K task 4,
which proved /check+/prove for `commit` only.

Root cause, to the instruction: the layout bzkir files faithfully encode
the CABOL-backend-emitted IR text
(`minor0/bboard/direct-zkir/official-text/*.ir-source-v2.zkir` —
`jsonIrToBinary` of it reproduces the layout bytes exactly), but that IR
is a **different circuit shape** from compactc's for the same circuit:
`num_inputs` **6 vs 3**, 43 vs 81 instructions, using `copy`/`not`/
`output` (17/2/6×) which compactc's circuit never uses, and lacking
`public_input`/`private_input` (compactc: 1+2) — 4 `declare_pub_input`
vs 45. The 8.0.3 server parses it (no version error) but cannot bind a
real preimage to it → 400. (The `minor0/bboard/zkir/*.zkir` texts are
byte-identical to compactc's — comparison copies, not the layout source;
that red herring cost one step.) The G1 `.prover` keys are likewise
unusable (400 even with good IR), so they are bound to the bad IR or the
wrong line — and the G1 `.verifier` Lane D deployed is suspect by the
same producer chain (same size as compactc's proves nothing).

Minimal repro: `/tmp/lane-p-check-payload.bin` (438 B, captured
`createCheckPayload` output) POSTed to `:6300/check` → 400; swap the IR
for compactc's 242 B → 200. Payloads + preimages + the compact-key proof
bytes are preserved under `/tmp/lane-p-*` for the follow-up.

## 3. What IS proven (banked for G4)

- **Executor preimage validity:** a Lane-E-executed transcript yields a
  real server proof (compact key material as oracle backend) — the
  executor→compact-js→ledger preimage path is prove-worthy.
- **Provider path:** `proveTx` through `httpClientProofProvider` works
  against 8.0.3 (per-circuit /check+/prove, no /prove-tx).
- **Negative short-circuit** (`negative.mjs`): occupied-board post throws
  `failed assert: BB-POST-001: BOARD IS OCCUPIED` out of circuit execution
  (before unproven-tx assembly — verified in
  `midnight-js-contracts/dist/index.mjs:918-951` ordering); server
  /prove 3→3 and /check 6→6 across the window: **zero proof-server
  contact**. NEGATIVE GREEN.
- Prior confusion killed along the way: `initialContractState` for the
  call path must be the full `ContractState` (initialize envelope),
  not the executor's `ChargedState` (`.serialize is not a function`
  otherwise); the occupied envelope is built by re-wrapping S1 data with
  the initialize operations/authority.

## 4. Route A note (WO task 4, no work)

The in-process Route A prover (`src/midnight_audit/proof_adapter/`)
remains the audit-line-only path: it supports exactly the certified
`PURE-HASH-COMMITMENT`/`commit` circuit (`COMMIT_CIRCUIT` const, pinned
certified digests that must be re-certified if the circuit is re-emitted)
and is IR-2.1-capable per the plan record. Generalizing it beyond
`commit` is still the documented small/medium follow-up. Nothing in this
lane changes that status.

## 5. G4 readiness statement

G4 needs exactly one thing this lane could not supply: **G1 bboard key
material the 8.0.3 server accepts** (IR + prover + verifier regenerated
from a backend IR the server can bind — i.e. the compactc-conformant
shape, or a backend fix plus re-proof). Everything else G4 needs is
demonstrated: provider wiring, Lane E preimage validity, negative
short-circuit, address derivation, off-chain assembly. Recommended
follow-up order: (1) backend IR-shape fix or re-emission through the
compactc-conformant path; (2) regenerate bboard keys via the deployed
line (`jsonIrToBinary` + `zkir compile` — the commit recipe that works);
(3) re-run this lane's rehearsal verbatim against the new layout;
(4) G4 devnet cycle (note: Lane D's deployed verifier may need
redeployment if the verifier bytes change).

## 6. Reproduction

```bash
docker run -d --name lane-p-proof-server -p 127.0.0.1:6300:6300 \
  -e PORT=6300 midnightntwrk/proof-server:8.0.3
cd build/midnight-direct/proving
node rehearse.mjs   # happy path: currently 400s at /check (the mismatch)
node negative.mjs   # NEGATIVE GREEN (G1-independent)
docker rm -f lane-p-proof-server
```

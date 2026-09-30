# EVIDENCE — Lane E: cabol-compact-executor (gate G3)

**Date:** 2026-09-30 · **Implementor:** mus · **Controller:** kimi
**Work order:** `WORK-ORDER.md` (this dossier) · **Normative schema:**
`lode/critical-review/midnight-exec-ir-2026-09-30/SCHEMA.md` (Lane R,
committed `6312c97cd`)
**Verdict: G3 GREEN.** Golden transcripts AND gasCost match compactc's
executor on every bulletin circuit + input family; midnight-js accepts the
module (bundle + initialize + unproven deploy tx + unproven call tx, all
off-chain). No schema gap encountered — no STOP was needed.

## 1. Conformance suite (Phase 1 — frozen FIRST)

`build/midnight-direct/executor/conformance/` (untracked scratch):

| Case | Circuit + family | Oracle assertion |
|---|---|---|
| 00-init | `initialState` | vacant snapshot + private state |
| 01-post-happy-ascii | post, `HELLO LANE E` | full proofData + gasCost + witness log |
| 02-post-occupied-negative | post on occupied | BB-POST-001, state unchanged, partial transcript+gas |
| 03-clear-not-author-negative | clear, wrong secret | BB-AUTH-001, state unchanged, partial transcript+gas |
| 04-clear-happy | clear by author | full proofData + gasCost; state == vacant |
| 05-clear-vacant-negative | clear on vacant | BB-CLEAR-001, state unchanged, partial transcript+gas |
| 06-post-happy-binary | post, 64B incl `0x00`/`0xff` | full proofData + gasCost + witness log |

Oracle: compactc 0.31.1's own executor, vendored verbatim
(`harness/compactc-executor/contract/index.js`,
sha256 `efe35f22…5b134b` == `compact-out-ref`). Negative-path partials come
from a throw-instrumented copy (`make_observed.py`, 2-try/catch delta, fully
auditable); the pristine and observed chains are cross-asserted
byte-identical on all 7 cases before freezing, so the instrumentation is
proven behavior-neutral. Suite is byte-reproducible across reruns
(`DIGESTS`; `MANIFEST.json` records runtime 0.16.0, node v24.21.0, fixed
coin key, test secrets A/B). Witness invocation points are logged per case
(target + result hex + next private state).

Example oracle values (case 01): gas
`{readTime 85000000, computeTime 1233942932, bytesWritten 308,
bytesDeleted 242}`, 12 public-transcript ops, 1 privateTranscriptOutput.
Negative gas is state-dependent (occupied-read costs 2x vacant-read), so
the differential replays the identical chained states.

## 2. The interpreter (Phase 2)

`build/midnight-direct/executor/cabol-compact-executor/` (npm package
shape, private): `src/descriptors.mjs` (SCHEMA §1 + zeros + validation),
`src/runner.mjs` (all 8 step kinds, all 11 expr kinds), `src/contract.mjs`
(`loadExecIr` → `{Contract, ledger, pureCircuits,
contractReferenceLocations}`), `src/index.mjs`.

Fidelity points: query programs are compactc's exact `dup/idx/popeq` and
`push/push/ins` shapes; `initialState` keeps the two-pass
(structure+init) shape; `ledger()` getters mirror compactc's context
construction; `fail` goes through `RT.assert` (identical
`failed assert: CODE: reason`); witness steps push
`privateTranscriptOutputs` + update `currentPrivateState`; `return` sets
the output leg (unit → `{value: [], alignment: []}`); `checkRuntimeVersion`
uses the version parsed from the artifact's own `costModel.runtime`;
returns propagate out of `if` arms (`read_status` proves the need);
ledger-role wires stay unbound by design (a direct eval reference fails
closed instead of reading stale initials — no golden does this).
Unavailable circuits load as stubs that throw the artifact's own
reason/detail (verified: `map_insert_abi::update_balance`).

Semantics decisions (all exercised; none contradicted by the oracle):
`equal` dispatches on value shape (strict for scalars, elementwise for
bytes, mirroring compactc's per-type `_equal_N`); `pad-bytes` right-pads
zeros (SCHEMA §2 convention), overlong fails closed; `slice` is
bounds-checked, out-of-range fails closed; `conditional` selects between
pre-evaluated wires. `dcell` is resolved lazily: cell-less (pure/R7)
families carry no `dcell` and load fine; a query without it fails closed.

Deviations from compactc (documented, all out-of-gate): arg/witness
`typeError` locations read `exec-ir circuit <name>` (CABOL has no
`contract.compact` line numbers); multi-arg input legs use ordered concat
(inference — no compactc oracle above one arg; only `r7_dyn_varying`
needs it); `pureCircuits` is `{}` (no exec-IR purity signal; exactly
compactc's value for bboard).

## 3. G3 differential run (Phase 3)

`harness/differential.mjs` replays the frozen chain through the
interpreter (bboard exec-IR golden, read-only) and diffs result,
proofData, gasCost, error identity, negative partials, witness logs, and
pre/post states per case:

```
G3 DIFFERENTIAL GREEN: 7 cases, transcripts + gasCost match
```

Log: `executor/logs/g3-differential.log`.

## 4. Module acceptance (Phase 3)

`harness/acceptance.mjs`, fully off-chain (G1 layout re-verified 9/9
SHA256SUMS; fixed hex keys pass key-parse through):

- **A.** `CompiledContract.make('BulletinBoard', E.Contract)` +
  `withWitnesses` + `withCompiledFileAssets(layout)` → provable ids
  `[clear_message, post_message]`.
- **B1.** `initialize` through the real `makeContractExecutableRuntime` —
  embedded VKs byte-equal the layout `.verifier` files per circuit.
- **B2.** `createUnprovenDeployTxFromVerifierKeys` → valid contract
  address + unprovenTx.
- **C.** `createUnprovenCallTxFromInitialStates` for `post_message` runs
  the interpreter's circuit through compact-js machinery —
  input/output/private/public transcript legs all equal frozen oracle 01.
- **D.** `levelPrivateStateProvider` (local store) private-state
  roundtrip OK — the spike pattern's third piece.

Log: `executor/logs/acceptance.log`.

## 5. Cross-family smoke + R7 unroll finding (stretch, no oracle)

`harness/smoke.mjs` runs every ready circuit of all 14 families with
synthetic zero inputs: **10 ok, 4 threw, 1 unavailable-stub**
(`executor/logs/r7-smoke.log`, `r7-smoke/RESULTS.json`). Pure circuits
show exactly zero gas (consistent with SCHEMA §6 query-only accrual).
The `clear_message` throw is correct (BB-CLEAR-001 on vacant); the
`PERFORM-ZERO-STEP` throw is correct (step=0).

**Finding (semantics note, NOT a Lane E defect, NOT a schema gap):**
the unrolled `PERFORM VARYING`/`UNTIL` exec-IR never converges, for ANY
inputs — even `r7_dyn_varying [9,1,5]`, where COBOL TEST-BEFORE semantics
runs zero iterations and returns 0. Mechanism (traced to values): body
step 10 samples `idx` (still its constant 0; the `FROM start` assign is
step 12); step 14 tests `(0 > limit)`; step 15 negates it into the
loop-invariant `wire-3091`; all 512 unrolled iterations AND their
active-flags against that invariant, so the counter marches 0→512 and
the final `PERFORM-UNROLL-LIMIT` guard always fires (verified:
`wire-4627=512`, `wire-3084=true`). `r7_dyn_until` (one `>`) and
`r7_dyn_if_defer` share the shape. The interpreter is exonerated by
construction — every value above is forced by the IR dataflow under the
normative sequential reading; no interpretation choice is involved.
**Handoff question for the controller:** is the stale-sample
single-test unroll the backend wire program's genuine shape (unroller
limitation, affecting the ZKIR side equally) or a Lane R interleaving
mis-order (the `>` row's closure emitted before the idx-init assign)?
Minimal repro: `r7_dyn_varying` with `[9,1,5]` (or any inputs) via the
smoke harness. No STOP: the schema describes the program completely;
nothing is missing, and the G3 gate (bboard) is unaffected.

## 6. Reproduction

```bash
cd build/midnight-direct/executor
node harness/run-conformance.mjs     # re-freeze oracle suite (7 cases + MANIFEST + DIGESTS)
node harness/differential.mjs        # G3: interpreter vs oracle
node harness/acceptance.mjs          # A/B/C/D midnight-js acceptance
node harness/smoke.mjs               # 14-family robustness smoke
```

## 7. Boundaries

No `src/**` changes, no golden/test changes, no commits. All Lane E code
and data live under untracked `build/midnight-direct/executor/`; the only
tracked file added is this dossier's `EVIDENCE.md`. The `git status`
`M migration-ledger.json` entry belongs to another campaign (untouched
here). No devnet/Docker used (G3 is off-chain by design); host load
stayed within discipline (node-only steps).

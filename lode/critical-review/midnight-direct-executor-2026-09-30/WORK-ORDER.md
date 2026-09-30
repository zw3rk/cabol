# WORK ORDER — Lane E: the generic JS executor (gates G3; the LARGE lane)

**Date:** 2026-09-30 · **Implementor:** mus · **Controller:** kimi (architecture + supervision)
**Plan of record:** `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` v2, §"Lane E"
(lines ~189-206), gate **G3**.
**Read first, in this order:**
1. `lode/critical-review/midnight-exec-ir-2026-09-30/SCHEMA.md` — **normative**
   for what you interpret (Lane R, committed `6312c97cd`).
2. `lode/critical-review/midnight-exec-ir-2026-09-30/EVIDENCE.md` §5 — Lane E
   handoff notes (synthetic `#k` wires, exec-neutral disclosure, inferred
   pure-expression JS semantics — prioritize R7 shapes in differential
   testing; output-encoding correspondence is open).
3. `lode/critical-review/midnight-direct-deploy-2026-09-30/EVIDENCE.md` §10 —
   executor template sites in compactc's output and witness shape.
4. Conformance source: `build/midnight-testnet-spike/compact-out-ref/contract/index.js`
   (compactc 0.31.1's own executor for the bulletin board).

## Mission

Implement **`cabol-compact-executor`**: a generic JS executor that interprets
`contract.midnight-exec.json` against `@midnight-ntwrk/compact-runtime@0.16.x`
public APIs — the piece that replaces compactc's per-contract generated
`index.js`. One interpreter, all contracts; no per-contract code generation.

## Phase 1 — freeze the conformance suite (do this FIRST)

Before writing the interpreter, build the conformance harness that compactc's
executor must answer to (gate G3 fails closed):

1. Golden **transcripts** AND **gasCost/running-cost values** per circuit +
   input family, captured by running compactc's own executor
   (compact-out-ref) against a QueryContext on a scripted ledger state.
   Circuits: `post_message` (happy path; occupied-board negative — the
   BB-POST-001 assert must surface client-side with state unchanged), and
   `clear_message` (happy; not-author negative if exercised — check the
   contract). Input families per Lane R's note: prioritize R7 loop shapes in
   differential testing once bboard passes.
2. Witness invocation points recorded per transcript.
3. This suite is the G3 gate artifact — store it under
   `build/midnight-direct/executor/conformance/` with digests.

## Phase 2 — the interpreter

`build/midnight-direct/executor/cabol-compact-executor/` (npm package shape):

1. Descriptor construction from exec-IR §1 (`uint` →
   `CompactTypeUnsignedInteger(BigInt(max), bits/8)`, `bytes` →
   `CompactTypeBytes(length)`, `boolean`, `field`; composite tuple inputs via
   ordered `toValue` concat per SCHEMA §1).
2. Generic `Contract` factory: `initialState` from cells §2 (same programs as
   Lane D's shim — reuse its pattern), `ledger()` decoder, `provableCircuits`
   keyed by circuit id.
3. Circuit runner over `QueryContext`: interpret `body` steps in order —
   `eval` (single linear pass over the wire env; expr kinds per SCHEMA §3.1),
   `query-read`/`query-write` (emit compactc's exact `dup/idx/popeq` resp.
   `push/push/ins` programs via `queryLedgerState`, cell index via the `dcell`
   descriptor), `witness` (host call + `privateTranscriptOutputs` push +
   `currentPrivateState` update), `fail` (`assert(false, 'CODE: reason')` —
   surfacing must match BB-POST-001 client-side semantics), `if` (structured
   arms), `assign` (env bind; `disclosure:true` is exec-neutral), `return`
   (partialProofData.output per SCHEMA §3.1). Honor the normative
   interleaving + per-encounter rules (SCHEMA §3.1 end).
4. `checkRuntimeVersion` compatibility: present the same baked version string
   contract compactc's modules present ('0.16.0'-compatible), so
   midnight-js/compact-js accept the module interchangeably.
5. Wiring proof: `CompiledContract.make('BulletinBoard', Contract).pipe(
   withWitnesses, withCompiledFileAssets(layoutDir))` + levelPrivateStateProvider
   with walletProvider encryption — the devnet-spike pattern (all three
   pieces required, devnet EVIDENCE §6.5).

## Phase 3 — G3 conformance run

Run the Phase-1 suite against BOTH executors (compactc's and yours) on the
same scripted ledger states. **G3 criterion (plan quote):** golden transcripts
AND gasCost/running-cost match compactc's executor for every bulletin circuit
+ input family; midnight-js accepts the CABOL executor module. Record any
divergence with a minimal repro — do not tune the interpreter into
byte-matching by special-casing; divergences trace to schema/semantics notes.

Out of scope (later lanes): on-chain calls with real proofs (G4), packaging
(Lane X), the R7-shape differential campaign beyond the conformance suite.

## Boundaries

- Scratch/code under `build/midnight-direct/executor/` (untracked).
  **NO `src/**` changes, no golden/test changes** — if the exec-IR schema is
  insufficient somewhere, STOP and report the gap precisely (controller owns
  Lane R follow-ups); do not patch around it.
- Never touch: `examples/**/*.uplc`, `corpus-idiomatic/`, `CLAUDE.md`,
  `migration-ledger.json`, other campaigns' dossiers. **No git commits.**
- Load discipline: this host is shared and currently hot — check
  `sysctl -n vm.loadavg` before heavyweight steps; hold if 5-min avg > 40;
  never parallel test runners.
- Docker devnet only if a phase genuinely needs chain interaction (G3 is
  off-chain by design — prefer QueryContext scripting). Stop+remove any
  container you create.

## Dossier + report

`lode/critical-review/midnight-direct-executor-2026-09-30/EVIDENCE.md`:
conformance-suite inventory, per-circuit verdicts with transcript/gas
diff evidence, the module-acceptance proof, deviations, reproduction
commands. Report on G3 GREEN or on a precise schema gap / divergence.

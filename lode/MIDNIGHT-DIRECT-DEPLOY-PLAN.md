# CABOL → Midnight direct deployment (drop compactc) — programme plan

**Current continuation — 2026-10-02:** the recorded devnet/preprod programme
has advanced through G5 and the direct-default flip; see `lode/STATE.md` for
current evidence and limits. The v2 text below is preserved as the historical
programme. Product compilation, CLI deployment/check/calls, and walkthrough
work now follow [the product workflow plan](MIDNIGHT-PRODUCT-WORKFLOW-PLAN.md).

**Date:** 2026-09-30 · **Status:** v2 — revised after adversarial review
(verdict REVISE, 15 items, all addressed); G0 experiments not yet run.
**Author:** controller, from three evidence-preserved analysis lanes.
**Analysis dossier (read first):**
`lode/critical-review/midnight-direct-deploy-analysis-2026-09-30/` —
`A-runtime-consumption.md`, `B-emitter-gap.md`, `C-protocol-path.md`,
`REVIEW.md`, `probe-ir-version.{mjs,log}`.
**Related:** `lode/CURRENT-LIMITATIONS.md`,
`lode/critical-review/midnight-devnet-deploy-2026-09-30/`.

## Goal and non-goals

**Goal:** deploy and call CABOL-compiled Midnight contracts with **no
compactc in the pipeline** — CABOL's direct-ZKIR backend plus official
lower-level tooling only — proven end-to-end on devnet, then Preprod.

**Non-goals (explicit):**

- Not dropping the official **`zkir` tool**: prover/verifier key derivation
  is full PLONK-style keygen over the Midnight SRS; reimplementing it is
  out of scope. "compactc-free" ≠ "official-tool-free". (Two zkir binaries
  are available: our b355195-built one, and compactc 0.31.1's bundled one
  at `build/midnight-tools/compact-0.31.1/` — see Lane K.)
- Not reimplementing ledger-v8 transaction semantics: the official
  `ledger-v8` WASM + `wallet-sdk` JS packages stay as dependencies for
  assembly/balancing/signing/submission (contract-agnostic; Lane C Q6).
- Map-membership-proof contracts: upstream-blocked
  (`CURRENT-LIMITATIONS.md` §1). Bulletin board and the other promoted
  golden families are in scope.

## What the analysis established (dossier-backed)

1. **compactc's real contribution is the JS executor, not the ZKIR.**
   `contract/index.js` is fully self-contained per-contract code (type
   descriptors, `Contract` class, per-circuit executors producing
   transcripts + proof data + `gasCost`, `ledger()` decoder); it never
   reads the zkir/keys assets. Those flow as raw bytes: verifier keys into
   the deploy tx via compact-js (`dist/esm/effect/ContractExecutable.js:73-92`),
   prover key + bzkir to the proof server via the HTTP proof provider.
   Nothing in the deploy/call path parses `.bzkir` locally;
   `contract-info.json` and `.zkir` text are read by nothing at runtime.
   (Lane A Q1/Q2.)
2. **Two version gates, not one.** The compact-runtime gate is a JS-side
   semver-ish check against a string baked into `index.js`
   (`compact-runtime/dist/version.js:3-16`: equal major; equal minor for
   0.x; expected patch ≤ actual — so `'0.16.0'` accepts runtime 0.16.x).
   The IR gate is binary-side: `midnight:ir-source[v2]:` magic + serde
   version. Recorded probe (dossier `probe-ir-version.log`):
   `@midnight-ntwrk/zkir-v2@2.1.1` (npm) accepts exactly IR **2.0**;
   rejects 2.1/2.2/3.0 ("Unhandled version"); `jsonIrToBinary(.zkir)`
   reproduces compactc's `.bzkir` byte-for-byte (sha256 head
   `a8ff5f23cca0ff5d` both).
3. **Landmine — the recorded pin hides an IR mismatch.** CABOL's direct
   emitter hardcodes IR `{major:2, minor:1}`
   (`src/midnight/direct_zkir_emit.ml:11906-11907`) because our pinned zkir
   binary was built from a post-8.1.0/pre-8.2 master rev (b355195) whose
   `IrMinorVersion` defaults to V1. The **deployed** line predates
   `IrMinorVersion`: proof-server 8.0.3 (server-side) accepts only IR 2.0
   (`ir-source[v2]`) — *inferred* from the upstream changelog ("proof-server
   support for ZKIR 2.1" is Unreleased, after 8.1.0) plus compactc's
   observed minor:0 emission; **proven at G0** (Lane K probes). The
   devnet-proven *client* stack is ledger-v8@8.1.2 / onchain-runtime-v3@3.1.1
   / compact-runtime 0.16.0. The same pinned zkir tool emits V0-tagged
   artifacts when fed `minor:0` JSON (`ir.rs:502-509`), so the flip is one
   line — but the VM has version-conditional instruction arms
   (CondSelect/ConstrainBits/ReconstituteField; `nr_pow2range_cols` 1 vs 4,
   `ir_vm.rs:607-635,864-866`), and CABOL's 12-op inventory (`assert,
   cond_select, constrain_bits, copy, declare_pub_input, less_than,
   load_imm, not, output, persistent_hash, pi_skip, test_eq`) **does**
   include `cond_select`/`constrain_bits` — the very arms that differ. Our
   usage is plausibly inert (boolean select bits; range checks, per
   upstream's "functionally identical to 2.0" changelog note), but Lane K
   step 3 must **verify**, not assume.
4. **The protocol side is nearly free.** Assembly, intents, offers, TTL,
   binding, balancing, DUST fees, signing, submission
   (`midnight.sendMnTransaction(tx.serialize())` over node WS 9944) are
   contract-agnostic and reusable from the devnet-proven packages.
   Tx-context binding comes **free** with ledger-v8 WASM's
   `Transaction.prove` in the loop: `binding_input` is computed in Rust
   (`ledger/src/prove.rs:355-363`, impl `verify.rs:1884-1926`) and
   forwarded to the proving provider by the WASM shim
   (`ledger-wasm/src/tx.rs:410-432`). Consequently the replay-bundle
   schema-v2/tx-context extension is **de-scoped** — not needed on this
   architecture. Deploy transactions carry **no circuit proof** — only
   verifier keys + initial `ContractState` (`prove.rs:245`).
5. **What CABOL already has:** real v2.1 `.zkir`/`.bzkir`/`.prover`/
   `.verifier` via the pinned zkir tool (its loaders accept both tag
   families), the Route A in-process prover (IR-2.1-capable but hardcoded
   to the `commit` circuit — `src/midnight_audit/proof_adapter/src/lib.rs:43-78`),
   the fail-closed CLI/policy gates (`src/midnight/backend.ml:92,15352-15377`),
   and statement-level IR JSON per contract (see §"Architecture" for the
   sufficiency caveat).

## Architecture decision (v2, per review item 1)

**One CABOL-owned generic JS executor, driven by a new purpose-built
structured artifact — not by today's `contract.midnight-ir.json`.**

The review established that `contract.midnight-ir.json` is declaration-
plus-string-bodies only (no structured expression AST, no ledger-op
programs, no descriptor/alignment tables, no cell indices, no transcript
ordering) and cannot drive an executor. Therefore:

- **Lane R (new, backend)** emits `contract.midnight-exec.json` — a
  structured execution artifact generated from the backend's own AST:
  type-descriptor tables, ledger cell layout (indices in declaration
  order), per-circuit statement/op programs (the `push`/`ins`/`dup`/`idx`/
  `popeq` query programs over encoded `StateValue`s), witness invocation
  points, transcript op ordering, public-input declaration order, and the
  gas/cost structure — everything compactc's emitter embodies, derived
  from the same backend IR that feeds the ZKIR emitter (single source of
  truth; the JS↔ZKIR semantic lock becomes a shared-AST property).
- **Lane E** then implements the interpreter once against compact-runtime
  0.16.x's public API, consuming `midnight-exec.json`.

Rejected alternatives: per-contract JS templates (a second emitter to
maintain forever, and per review it shares the same core correctness risk
while adding per-contract drift); parsing the emitted `contract.compact`
in JS (reimplements compactc's frontend — absurd); interpreting the
current IR JSON (insufficient — review item 1).

## Lanes (maximally parallel)

Each lane = one mus work order, work under `build/midnight-direct/`
(untracked), dossier per lane under `lode/critical-review/`.
`∥` = can run concurrently.

### Lane K — IR-2.0 compatibility & keys (SMALL; unlocks everything)

1. Flip the emitter's IR minor to 0 behind a flag
   (`src/midnight/direct_zkir_emit.ml:11906-11907`; keep 2.1 for the audit
   line until the comparison story exists).
2. Regenerate bulletin-board + `pure_hash_commitment` candidates; run
   `mock-compile`/`compile` with **both** zkir binaries at minor:0 — the
   b355195-built one and compactc 0.31.1's bundled binary
   (`build/midnight-tools/compact-0.31.1/`, built against ledger-8.0.2,
   producer of the keys the deployed 8.0.3 provably accepts) — and
   digest-compare. Prefer the bundled binary for deployment artifacts if
   they differ; no source build unless both fail (review item 7).
3. Verify op-set behavior under V0 semantics: VM trace/constraint
   comparison minor:0 vs minor:1 per circuit (watch `cond_select`,
   `constrain_bits`, `pi_skip` arms); identical logical behavior required.
4. **Acceptance probes against the running proof-server 8.0.3 container:**
   (a) `POST /check` with a replay preimage + the minor-0 IR;
   (b) `POST /prove` for the `commit` circuit (the only circuit with an
   existing replay bundle — say so in evidence) regenerated at minor:0 —
   this is the only probe that exercises **prover-key** acceptance, since
   `/check` sees only the IR (review item 3). Record both responses.
5. Emit the midnight-js-consumable binary layout directly from the
   backend: `zkir/<circuit>.bzkir` + `keys/<circuit>.{prover,verifier}`
   (moved here from v1 Lane X — no executor needed; review item 6).
6. Dossier: `zkir-ir20-compat-<date>/`.

### Lane D — compactc-free DEPLOY milestone (SMALL; needs K; ∥ E, P)

Route: midnight-js `deployContract` over a **minimal hand-written
Contract-class shim** — `initialState` + `getProvableCircuitIds` + VK
embedding only, no circuit executors (viable because deploys carry no
proofs; review item 15). Zero dependency on Lane E's protocol freeze.

1. Initial-state builder: the bulletin board's 3-cell `ContractState` via
   public onchain-runtime API (null array + the six push/ins init
   programs, mirroring `compact-out/contract/index.js:153-252`), plus the
   constructorContext requirements (`initialPrivateState`,
   `initialZswapLocalState.coinPublicKey`; `index.js:161-178`).
2. Embed direct `.verifier` bytes into `ContractState` operations
   (pattern: `ContractExecutable.js:75-86`).
3. Assemble + balance + sign + submit on the local devnet (reuse devnet
   harness patterns; `withCompiledFileAssets` is required by compact-js —
   EVIDENCE §6.5).
4. Verify: indexer `queryContractState` returns our initial cells; record
   address + tx. **Note honestly:** this proves deploy assembly +
   submission + readback with our VK bytes embedded; it does **not**
   exercise key/proof verification on-chain (that is G4) (review item 2).
5. Dossier: `midnight-direct-deploy-<date>/`.

### Lane R — backend exec-IR emitter (MEDIUM; OCaml; feeds E; ∥ D, P)

1. Specify `contract.midnight-exec.json` schema (descriptor tables, cell
   layout, per-circuit op programs, witness points, transcript ordering,
   gas-relevant structure) from compactc's executor semantics — the
   conformance source is `compact-out/contract/index.js` behavior.
2. Implement the emitter in `src/midnight/` deriving from the same AST
   that feeds the ZKIR emitter; golden-test it.
3. Dossier: `midnight-exec-ir-<date>/`.

### Lane E — the JS executor (LARGE; needs R + K; can start protocol
    freeze ∥ against the VM)

1. Freeze the executor protocol as a conformance suite derived from
   compactc's executor behavior: golden transcripts **and
   gasCost/running-cost values** per circuit+input family (review item 5),
   witness invocation points, assert-failure surfacing (`BB-POST-001`
   client-side semantics).
2. Implement `cabol-compact-executor` (JS, pinned compact-runtime 0.16.x
   public API): descriptor construction from exec-IR, generic `Contract`
   factory, circuit runner over `QueryContext`, `ledger()` decoder,
   `checkRuntimeVersion` compatibility.
3. Wire into midnight-js exactly as the devnet spike did:
   `CompiledContract.make(...).pipe(withWitnesses,
   withCompiledFileAssets(dir))` — all three required (EVIDENCE §6.5) —
   plus `levelPrivateStateProvider` with `walletProvider` encryption.
4. Dossier: `midnight-direct-executor-<date>/`.

### Lane P — proof plumbing (SMALL; ∥ D, E; needs K for the live probe)

Wire the **installed, devnet-proven** providers — `NodeZkConfigProvider`
(reads `keys/`+`zkir/` layout from Lane K) + `httpClientProofProvider`
(forwards preimages + WASM-computed binding input to proof-server 8.0.3).
This is configuration, not implementation (review item 6). Note the Route
A fallback (in-process, IR-2.1-capable, currently commit-only;
generalization = small/medium) as the audit-line-only path. Dossier:
`midnight-direct-proving-<date>/`.

### Lane X — packaging & policy (SMALL; needs E)

1. Backend emits the full midnight-js-consumable package:
   `contract/index.js` (executor + bundled exec-IR), `zkir/`, `keys/`
   (from K), honest `compiler/contract-info.json` with CABOL-valued
   version fields.
2. CLI/policy: promote `official-direct-zkir` availability
   (`src/midnight/backend.ml:92,15352-15377`) — controller decision, only
   after G4.
3. Docs: `CURRENT-LIMITATIONS.md`, `STATE.md`.

### Lane V — parity & semantic equivalence (MEDIUM; needs E+K)

1. Define the semantic-equivalence basis (controller-owned per
   CURRENT-LIMITATIONS §4): same source → both routes → same on-chain
   observable behavior (state transitions, rejects, gas-relevant events)
   on devnet; transcript-level comparison where byte-equality is
   impossible.
2. Full bulletin-board cycle on both routes; record divergences honestly;
   advisory-gate flip proposal per policy.

## Gates (all evidence-recorded, dossier per gate)

| Gate | Criterion | Lanes |
|------|-----------|-------|
| **G0** | Experiments done: minor-0 bulletin + commit circuits compile under both zkir binaries; proof-server 8.0.3 `/check` **and `/prove`** accept; op-set behavior identical under V0 | K |
| **G1** | Direct IR-2.0 artifacts (zkir/bzkir/prover/verifier) digest-recorded for bulletin board + commit, official-tool-validated, in `zkir/`+`keys/` layout | K |
| **G2** | **compactc-free deploy on devnet**: deploy assembles, submits, confirms, and indexer readback shows our initial state with our VK bytes embedded (no compactc anywhere). NB: key/proof verification is NOT exercised yet | K,D |
| **G3** | Executor conformance: golden transcripts **and gasCost/running-cost** match compactc's executor for every bulletin circuit + input family; midnight-js accepts the CABOL executor module | R,E |
| **G4** | **compactc-free full cycle on devnet**: deploy + POST positive + BB-POST-001 negative + CLEAR, readbacks, proofs via 8.0.3 — **first real on-chain acceptance test of direct-produced keys/proofs** | E,P,K |
| **G5** | Same cycle on **Preprod**; parity record vs managed route; policy flip proposal + docs | X,V |

Sequencing: **K first** (everything depends on it); then **D ∥ R ∥ P**;
**E** once R's schema is stable (protocol freeze can start in parallel);
**V** after G3; **G5** last.

## Risk register

1. **IR-2.0 semantic delta** (cond_select/constrain_bits arms): Lane K
   step 3 verifies before any on-chain use; if a delta bites, either avoid
   the op in 2.0 mode or target the post-8.1.0 line (ZKIR-2.1 support is
   Unreleased upstream; inferred 8.2) and re-pin.
2. **Key/proof compatibility vs the 8.0.x server line**: probed at G0
   (`/prove`) and definitively answered at G4. Fallback if b355195 keys
   misbehave: use compactc's bundled zkir binary (already on disk,
   ledger-8.0.2-built) for deployment keygen — no source build.
3. **Executor transcript/gas drift** (the deep one): JS execution must
   produce exactly the transcripts + costs the ZKIR constrains. G3's
   conformance suite fails closed.
4. **compact-runtime version lock**: executor pins 0.16.x; a new line
   means a conformance re-run (cheap, suite exists).
5. **Scope creep into map contracts**: out of scope until the upstream
   membership instruction exists (CURRENT-LIMITATIONS §1).

## Immediate next actions

1. Record the IR-2.1/deployed-8.0.3 mismatch in `CURRENT-LIMITATIONS.md`
   (true regardless of this programme).
2. Commit this plan + the analysis dossier (lane reports, review, probe).
3. On approval: dispatch Lane K to mus (after the in-flight Preprod spike
   settles — one implementor, serialized), with D/R/P work orders prepared
   for parallel dispatch once G0/G1 land.

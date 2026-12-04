# Review of MIDNIGHT-DIRECT-DEPLOY-PLAN.md (v1) — REVISE

**Provenance:** adversarial review subagent, 2026-09-30. Verdict: **REVISE**.
Preserved per the repo evidence law. The plan's core technical narrative
verified cleanly; one load-bearing architectural overstatement (Lane E
unexecutable as scoped), one internally contradictory gate claim (G2), and
evidence-hygiene/citation problems. All items addressed in plan v2.

---

**1. BLOCKER — `contract.midnight-ir.json` is not rich enough to drive the
executor; no lane owns fixing that.** The actual artifact
(`test/golden/midnight/privacy_bulletin_board/contract.midnight-ir.json.golden`)
contains declarations + statement-level bodies with every expression as an
**unparsed human-readable string** (`"compact":
"persistentHash<[Bytes<10>, Bytes<32>]>([domain_separator, secret_key])"`
line 238; `"!(board_status == 0)"` line 193). No structured expression AST,
no ledger-op (`push`/`ins`/`dup`/`idx`/`popeq`) programs, no
descriptor/alignment tables, no cell-index assignment, no transcript op
order — vs compactc's executor
(`build/midnight-devnet-spike/compact-out/contract/index.js:274-397`) which
embodies exactly those. A generic JS interpreter cannot derive them from
string expressions without (a) parsing a pseudo-Compact string dialect
(fragile) or (b) a backend work order enriching the IR into a structured
circuit-body AST — **which appears in no lane**. This also falsifies the
v1 rationale "the risk is identical for both options": option (a)
(per-contract templates) generates from the backend's own AST (full
execution knowledge); option (b) additionally carries an IR-sufficiency
risk. Fix: add a backend lane (or expand Lane E) to emit structured
bodies/op programs. **Resolve before Lane E dispatch.**

**2. MAJOR — G2's evidentiary value internally contradictory.** Deploy
transactions carry no circuit proof (verified:
`midnight-js-contracts/dist/index.mjs:436`; verifier keys embedded as
opaque bytes). The node never verifies a proof against those keys at
deploy; VK-vs-node compatibility is first exercised at **G4**. Fix:
reattribute; downgrade G2 to "deploy assembles/submits/readback with our
VK bytes embedded."

**3. MAJOR — Lane K's `/check` probe does not exercise prover-key
acceptance on 8.0.3.** The HTTP provider sends only the IR to `/check`
(`midnight-js-http-client-proof-provider/dist/index.mjs:67-70`); the prover
key travels only in `/prove` (:73-77). Whether 8.0.3 accepts
`prover-key[v7](ir-source[v2])` from the pinned tool would otherwise first
surface at G4. Fix: add a `/prove` probe to Lane K using the
`pure_hash_commitment` replay bundle regenerated at minor:0 — the only
circuit with replay inputs today; name it.

**4. MAJOR — the "two empirical WASM probes" had no recorded artifacts.**
Repo evidence law violated (preserve probe evidence verbatim). **Resolved
2026-09-30:** probe script + output now recorded in this dossier
(`probe-ir-version.mjs`, `probe-ir-version.log`) — zkir-v2 npm 2.1.1:
compactc bzkir deserializes (k=13, byte-equal reserialize);
`jsonIrToBinary` reproduces compactc's `.bzkir` byte-for-byte
(sha256 head a8ff5f23cca0ff5d both); IR {2,1}/{2,2}/{3,0} rejected
("Unhandled version").

**5. MAJOR — gas/cost-model fidelity absent from Lane E / G3.** compactc's
executor returns `gasCost` per call (index.js:104,118,132,141) and
`ledger()` uses `CostModel.initialCostModel()` (:416); midnight-js consumes
these in offer/balancing. Transcript-perfect but cost-drifting executor can
fail at G4 in ways G3 won't catch. Fix: add gasCost/running-cost equality
to G3 conformance criteria.

**6. MAJOR — Lane P mis-scoped.** `httpClientProofProvider(url,
zkConfigProvider)` + `NodeZkConfigProvider(dir)` (installed, devnet-proven)
already implement "serve keys/+zkir/ bytes, forward preimages + binding
input to proof-server." The bridge is configuration, not implementation —
but only once artifacts exist in the `keys/`+`zkir/` layout, which v1
assigned to Lane X (gated on E). Yet G4 needs E, P, K — not X. Fix: move
layout emission into Lane K (no executor needed); shrink Lane P to "wire
installed providers + Route-A fallback note"; leave only
`contract/index.js` bundling + contract-info.json in X.

**7. MAJOR — missed the cheapest deployed-line keygen tool:** compactc
0.31.1's distribution contains an official `zkir` binary built against
ledger-8.0.2 (`build/midnight-tools/compact-0.31.1/`; dossier
zkir-compact-toolchain-2026-09-29 §"contents") — the binary that produced
the keys the deployed 8.0.3 provably accepts. Risk 2's fallback (building
zkir from the ledger-8.0.3 tag) is heavier and less authoritative. Fix:
evaluate the bundled binary in Lane K before scheduling any source build;
dual-run both binaries at minor:0 and digest-compare. (Consistent with the
compactc-free goal: the non-goal keeps the official zkir tool.)

**8. MINOR — "ledger 8.0.x" imprecise.** Devnet-proven client stack:
ledger-v8@8.1.2 / onchain-runtime-v3@3.1.1 (EVIDENCE §6.3; installed
package.json confirms). Only server-side containers are 8.0.x. Name
client 8.1.2 / server 8.0.3 accurately.

**9. MINOR — "ZKIR-2.1 support lands in 8.2" overstates the citation.**
Upstream CHANGELOG places it under **Unreleased**, after 8.1.0. "8.2" is an
inference. 8.0.3 "accepts only IR 2.0" is likewise inferred (changelog +
compactc behavior). Fix: "inferred from changelog + compactc behavior;
proven at G0."

**10. MINOR — `checkRuntimeVersion` mischaracterized.** It's a semver-ish
numeric gate (equal major; equal minor for 0.x; expected patch ≤ actual) —
`'0.16.0'` also accepts runtime 0.16.5. "Exact only" is wrong.

**11. MINOR — citation imprecisions.** `backend.ml` →
`src/midnight/backend.ml` (line numbers :92 and :15352-15377 verified).
Binding input is computed at `ledger/src/prove.rs:355-363`
(`binding_input` impl verify.rs:1884-1926); `ledger-wasm/src/tx.rs:410-432`
is the JS-provider shim forwarding it. `ContractExecutable.js:73-92`
verified (esm path `dist/esm/effect/`). `compact-out/contract/index.js:153-252`
initialState span verified (six push/ins programs). Route A hardcoding
verified at `proof_adapter/src/lib.rs:43-78` (incl. COMMIT_ZKIR_MINOR=1 —
IR-2.1-capable, commit-only).

**12. MINOR — op inventory and version-arm wording.** The emitter emits
**12** ops (v1 omitted `test_eq`). And "does not obviously hit those arms"
is wrong on its face: `cond_select` and `constrain_bits` ARE the
version-conditional arms. Correct statement: CABOL hits those arms with
inputs where the V0/V1 delta is plausibly inert (boolean select bits;
range-check semantics preserved per upstream's "functionally identical"
note) — exactly what Lane K step 3 must verify. Don't pre-clear it.

**13. MINOR — analysis lanes not preserved.** Fixed: this dossier preserves
all three lane reports + this review + probe artifacts.

**14. MINOR — Lane E wiring recipe incomplete.** Devnet spike recorded that
bare `make`+`withWitnesses` throws in compact-js — `withCompiledFileAssets`
required (EVIDENCE §6.5). Also unmentioned: `levelPrivateStateProvider` and
constructorContext requirements (`initialPrivateState`,
`initialZswapLocalState.coinPublicKey`, index.js:161-178) that Lane D's
initial-state builder must satisfy. Replay-bundle schema v2 for tx context
correctly NOT needed (WASM-side binding) — plan should say so explicitly.

**15. MINOR — Lane D deploy route under-specified.** "Assemble via
ledger-v8 WASM + wallet-sdk" reads like hand-assembly; the devnet-proven
pattern is midnight-js `deployContract` over a `CompiledContract`, which
needs a Contract-class-shaped object with `initialState`/
`getProvableCircuitIds`. A minimal hand-written shim (initialState + VK
embedding only, no circuit executors) is viable — plan must say which
route, since it determines whether D truly has zero dependency on E's
protocol freeze.

### Claims verified correct

1. Executor self-containment / asset flow — verified (zero zkir/keys
   references in index.js; assets flow as raw bytes; `.zkir` text +
   contract-info.json read by nothing at runtime).
2. Emitter hardcodes minor:1 at `src/midnight/direct_zkir_emit.ml:11906-11907`;
   fail-closed gates at `src/midnight/backend.ml:92,15352-15377`.
3. Binding free via WASM `Transaction.prove`; deploys proofless —
   `prove.rs:355-363`, `tx.rs:347,410-432`, provider chain.
4. Lane K pinned-tree mechanics — `IrMinorVersion` default V1
   (`ir.rs:100-103`), V0 → old tag (`:52-84,502-509`), JSON loader accepts
   0..=1 (`:542-546`), version-conditional arms (`ir_vm.rs:607-635,864-866`),
   compactc's zkir output is minor:0.
5. Plan usage of CURRENT-LIMITATIONS.md and devnet EVIDENCE — accurate.

**Bottom line:** fix #1 (IR-JSON sufficiency / Lane E scope) before any
dispatch. Fix #2/#3 before G0 is declared. #4-#7 are cheap edits that save
Lanes K/P real time. Programme direction (minor:0 flip + reuse of installed
midnight-js/ledger-v8/proof-server plumbing) is well-grounded.

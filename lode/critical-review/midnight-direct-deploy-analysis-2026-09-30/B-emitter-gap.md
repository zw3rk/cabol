# Lane B — CABOL direct-ZKIR emitter vs compactc-managed output

**Provenance:** explore subagent analysis, 2026-09-30, question set B
(emitter gap). Preserved per the repo evidence law.

Fixtures note: `test/golden/midnight/privacy_bulletin_board/` holds the
CABOL goldens (`contract.compact.golden`, `contract.midnight-abi.json.golden`,
`contract.midnight-ir.json.golden`) plus the managed-reference family, but
**no committed direct-mode output bytes for the bulletin board** — direct
outputs are asserted structurally at test time
(`test/test_midnight.ml:1801-1989`); the only full real-tool direct output
tree on disk is `build/midnight-official-audit/` for the **commit** circuit
(Makefile:241 runs the audit only on `pure_hash_commitment.cabol`).

## Q1 — Direct-mode artifact inventory and per-artifact delta

Root-level files (all modes emit the first three):

| File | Format | Anchor |
|---|---|---|
| `contract.compact` | Compact source text (every mode) | backend.ml:15408/15423/15440 |
| `contract.midnight-ir.json` | CABOL mid-level IR JSON | golden |
| `contract.midnight-abi.json` | `cabol-midnight-abi` v1, schema 3 | golden; backend.ml:3606-3624 |
| 13 × `contract.direct-zkir-{plan,boundary,draft,wire-program,encoder-input,official-emitter,.map,official-text,raw-preview,raw-encoder,raw-text,raw-artifact,comparison}.json` | internal analysis/handoff | backend.ml:730-746 |
| `contract.proof-artifacts.json` | proof-artifact index | mzkr_readiness_inventory.ml:254 |
| `contract.midnight-artifacts.json` | artifact manifest | backend.ml:30, 15777+ |
| `contract.midnight-proof-runner-replay.json` | replay artifact v1, official mode only | backend.ml:16553-16569 |
| `diagnostics.json` | diagnostics | backend.ml:16550-16552 |

Per-circuit tree under `direct-zkir/` (observed for `commit`; same paths
asserted for the bulletin circuits in tests):

| Path | What | Anchor |
|---|---|---|
| `raw-preview/<c>.zkir.preview` (+sidecars) | draft text preview | backend.ml:6905 |
| `raw-encoder/<c>.zkir.encoder.json` | encoder sidecar | backend.ml:6906 |
| `raw-text/<c>.zkir.candidate` | comment-headed draft (`official-zkir=false`) | backend.ml:2869 |
| `raw-artifact/<c>.zkir.experimental` | byte-compared against managed zkir | backend.ml:6908 |
| `official-text/<c>.ir-source-v2.zkir` | **real official IrSource JSON candidate, IR {2,1}** | direct_zkir_emit.ml:11903-11912 |
| `official-text/<c>.ir-source-v2.bzkir` | side effect of pinned zkir tool (`maybe_bzkir`) | upstream zkir/src/main.rs:83-95 |
| `official/<c>.zkir` | promoted official text (byte-identical copy) | backend.ml:1837 |
| `official/<c>.bzkir`, `.prover`, `.verifier` | `zkir compile <zkir> <prover> <verifier>` | official_external_contract.ml:134-140; main.rs:234-267 |
| `official/<c>.proof.json`, `.verification.json` | Route A outputs (`midnight:proof[v5]`, `{verified:true}`) | official_external_contract.ml:176-183 |
| `official/replay-inputs/NNN-<circuit>.json` | expanded replay bundle members | backend.ml:10341-10348 |

Delta vs managed set (`managed-reference-compact-0.31.1-ledger-8.0.2/`):

| Managed | Direct | Delta |
|---|---|---|
| `zkir/<c>.zkir` (IR **2.0**) | `official/<c>.zkir` (IR **2.1**) | version field + instruction modeling; `byte-mismatch-present` recorded |
| `zkir/<c>.bzkir` (`ir-source[v2]`) | `official/<c>.bzkir` (`ir-source[v2-generic]`, version byte 01) | hexdump-confirmed; different tag family |
| `keys/<c>.prover` (`prover-key[v7](ir-source[v2])`) | `prover-key[v7](ir-source[v2-generic])` | different tag; both load by official loaders |
| `keys/<c>.verifier` (`verifier-key[v6]`) | `verifier-key[v6]` | **same tag family**; only bytes differ |
| `compiler/contract-info.json` (compactc shape) | nearest: `contract.midnight-abi.json` | **completely different schema** |
| `contract/index.js` + `.d.ts` + map | **nothing** | no JS emission exists anywhere in `src/` |

## Q2 — What v2.1 vs v2.0 actually is

From the pinned upstream tree (`implementer/midnight-r4/upstream/ledger/zkir/`,
crate midnight-zkir 2.1.0, rev b355195):

- **Wire/serde:** `IrSource` gained `version: IrMinorVersion`
  (`ir.rs:39-48`), enum `{ V0, V1 }` default V1 (`ir.rs:97-104`). JSON
  loading accepts `{major:2, minor:0..=1}` (`ir.rs:529-564`). The zkir
  2.1.0 **tool consumes both v2.0 and v2.1 JSON** — in the pinned master
  rev. (Released zkir-2.1.0/2.1.1 tags predate `IrMinorVersion` and accept
  v2.0 only — see Lane C.)
- **Binary (real structural break):** V0 → tag `ir-source[v2]` (old shape,
  no version field; `ir.rs:52-84,502-509`); V1 → `ir-source[v2-generic]`.
  Prover keys: V0 → `prover-key[v7](ir-source[v2])`; V1 →
  `prover-key[v7](ir-source[v2-generic])` (`ir.rs:511-527`). Official
  **loaders accept both tags** (`load_from_tagged` ir.rs:484-500;
  `load_prover_key_from_tagged` ir.rs:145-167; proof-server
  `versioned_ir.rs` tries zkir_v2 first). Verifier keys are
  `verifier-key[v6]` in both worlds.
- **Semantic (why keys differ):** `IrMinorVersion` changes circuit
  synthesis in `ir_vm.rs`: CondSelect (607-620), ConstrainBits (622-634),
  ReconstituteField (732+), and `nr_pow2range_cols` = 1 for V0, 4 for V1
  (864-866). Same logical circuit → different constraint layout →
  different self-consistent keys. Both sound; not interchangeable.
- **Which version the pinned tool produces:** `zkir compile` echoes the
  input's version (`maybe_bzkir`, main.rs:83-95). compactc 0.31.1 emits
  v2.0 text; CABOL's emitter hardcodes {2,1}
  (direct_zkir_emit.ml:11906-11907).
- **Op-vocabulary difference:** managed v2.0 fixtures use
  `public_input`/`private_input` transcript ops; CABOL's v2.1 emitter
  never emits those, modeling inputs as `num_inputs` memory slots +
  `constrain_bits`, with public/ledger inputs via `declare_pub_input` +
  constant-true-guarded `pi_skip` (direct_zkir_emit.ml:4990-5042) and
  disclosed effects as `output` ops. Upstream `pi_skip` semantics:
  false guard ⇒ last `count` declared public inputs dropped (kept
  private); true guard ⇒ equality-asserted against
  `public_transcript_inputs` (ir_vm.rs:425-443). Direct emitter op set
  observed (12): `assert, cond_select, constrain_bits, copy,
  declare_pub_input, less_than, load_imm, not, output, persistent_hash,
  pi_skip, test_eq`.

## Q3 — The v1 replay bundle and the tx-context gap

Schema (frozen, CABOL-owned): `cabol-midnight-replay-input` v1 — required
`format, version, target, contract, backendMode, circuit`; sections
`entryArguments, ledgerSnapshots, witnessReturns`; digest fields
(official_external_contract.ml:298-315; replay_file.ml validation).
**No tx-context field**; the Route A adapter parses with
`deny_unknown_fields`, so adding one is a schema-v2 change by design.

The adapter builds `ProofPreimage { inputs, private_transcript: [],
public_transcript_inputs, public_transcript_outputs: [], binding_input,
communications_commitment, key_location }` (upstream
transient-crypto/src/proofs.rs:713-729) with **`binding_input` fresh from
`OsRng`** — "the v1 replay contract carries no transaction context to bind,
so the proof is self-contained" (adapter lib.rs:835-856).

Real binding: the ledger overwrites the preimage's binding input with
`intermediate_call.binding_input(binding_commitment)`
(ledger/src/prove.rs:346-361), hashing `"midnight:binding-input[v1]"` ++
contract address ++ entry point ++ transcript gas ++ … ++ the tx's
Pedersen binding commitment (ledger/src/verify.rs:1884-1896+). Computed by
official ledger code at prove time. To add to CABOL's direct path: (a)
replay schema v2 with tx-context fields, and (b) call the official
ledger-v8 binding function (what midnight-js does implicitly) rather than
reimplementing the hash. Proof bytes are `midnight:proof[v5]` in both
worlds.

## Q4 — Fail-closed surfaces (location + safe-opening condition)

1. **CLI mode gate:** `unavailable_backend_modes = [ Official_direct_zkir ]`
   (src/midnight/backend.ml:92); every non-successful official compile emits
   `MIDNIGHT-BACKEND-MODE-UNAVAILABLE` (15352-15377). Standing policy gate.
2. **Per-compile success predicate:** `official_direct_success`
   (16522-16536) = mode ∧ serializer promotion ∧ proof-tool lifecycle ∧
   proof-runner `proof-runner-prove-and-verify-succeeded-verified` ∧ zero
   failures ∧ digest binding. Plus recorded policy: full success stays
   fail-closed "until backend availability is explicitly promoted"
   (15736-15744) and until every proof-required circuit has verified replay
   (6520-6524).
3. **Env pins** (off ⇒ fail-closed): `CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_*`,
   `CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL*`,
   `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER*` (incl. `_CONTRACT_VERIFIED`),
   `CABOL_MIDNIGHT_OFFICIAL_REPLAY_INPUT`, `CABOL_MIDNIGHT_COMPACTC`
   (15246), adapter-side `CABOL_MIDNIGHT_SRS_PARAMS` (lib.rs:41, k13,
   sha256 pinned).
4. **Stale-artifact guard:** refuses to validate/promote/run against
   pre-existing `direct-zkir/official/` outputs
   (`not-invoked-stale-artifacts-present`, backend.ml:4151,4812,5937-5941).
5. **Fake-lifecycle distrust:** fake tool evidence recorded, never trusted
   (backend.ml:3849,5044-5046,5571,6510-6514).
6. **membershipProof hardcoded unbound** — fail-closes with
   `blocked-map-membership-proof-witness-not-lowered` etc.
   (direct_zkir_emit.ml:11214-11585). Upstream-blocked
   (CURRENT-LIMITATIONS §1).
7. **SRS requirement:** `zkir compile` fetches k-params on demand via
   MidnightDataProvider (main.rs:255-259); adapter requires local dir via
   env (verification self-contained via compiled-in PARAMS_VERIFIER).
8. **Replay bundle mode lock:** rows must say
   `backendMode: official-direct-zkir` (10305-10308).

## Q5 — Existing emitters and the witness model

- Compact source: real, deployment-proven (`src/midnight/compact_gen.ml`;
  golden; R12 Item 3 verified byte-identical input to compactc 0.31.1).
- **JS emission: none.** No `index.js`/`index.d.ts`/`contract-info.json`
  generator; only expectations about compactc's outputs
  (direct_zkir_comparison.ml:81-148, backend.ml:1746-1766,13886-13898).
- Witness model: `WITNESS-STORAGE SECTION` → Midnight_ir `Witness`
  declarations; compact_gen renders Compact `witness` declarations
  (compact_gen.ml:106-183,550-551). In the **direct** backend, witness
  returns become **private proof inputs** (`witness_private_input_lowering_json`,
  direct_zkir_emit.ml:11617-11730; statuses
  `private-input-bound-proof-semantics-promoted` /
  `blocked-witness-private-input-not-bound`; asserted promoted for both
  bulletin circuits). **CABOL never executes witnesses** — values arrive
  externally (replay `witnessReturns`, width-checked). No analogue of
  compact-runtime's witness execution exists (managed side: user-supplied
  JS functions; devnet harness supplies `get_local_witness` from a
  private-state store).

## Q6 — Verdict: what the direct backend must ADD/CHANGE

**Small**
1. Package layout shim: map `direct-zkir/official/<c>.*` into
   `zkir/<c>.*` + `keys/<c>.*` (NodeZkConfigProvider layout; managed shape
   pinned at backend.ml:1746-1766). Bytes already produced; both tag
   families load through official loaders.
2. `compiler/contract-info.json` renderer from CABOL's ABI data into the
   compactc shape (honest CABOL-valued version fields).
3. IR version decision: keeping v2.1 is zero-code and the pinned toolchain
   round-trips it; switching to `minor:0` is one line
   (direct_zkir_emit.ml:11907) but changes circuit synthesis — regenerate
   keys + re-verify, never just relabel.
4. Promotion-policy flip for `official-direct-zkir` availability — small
   code, mostly policy, after replay coverage + release decision.
5. Broaden the certified-tool envelope beyond `commit`: Route A adapter
   hard-fails any contract/circuit except PURE-HASH-COMMITMENT/`commit`
   (hardcoded digests, lib.rs:43-78). Mechanical but required. Also: the
   bulletin IrSource candidates have **never** been through real
   `zkir mock-compile`/`compile` — only `commit` has (Makefile:241).

**Medium**
6. Tx-context binding: replay schema v2 + binding via official ledger-v8
   (prove.rs:346-361; verify.rs:1884+) — realistically by driving official
   ledger JS/wasm during assembly, not reimplementing the hash.
7. Verifier/deploy compatibility verification: VK tag identical, proofs
   `midnight:proof[v5]` in both worlds, but a full midnight-js deploy+call
   with non-compactc artifacts has never executed; the devnet harness is
   the reuse vehicle.

**Large**
8. **`contract/index.js` executor emission** — the single biggest gap.
   compactc's index.js is the off-chain circuit executor (descriptors,
   Contract class, per-circuit functions building CircuitContext, running
   against compact-runtime, invoking witnesses, producing
   transcripts/preimage material; 31 KB for two circuits). Two options:
   (a) generate per-contract JS mirroring compactc's output against pinned
   compact-runtime 0.16.x; (b) one generic JS interpreter driven by a
   structured IR artifact. Both require reimplementing the onchain-runtime
   transcript/ledger-op encoding rules in JS — the thing compactc's
   emitter embodies. **This, not ZKIR emission, is the real compactc
   dependency.**
9. Map membership proofs stay upstream-blocked — irrelevant for the
   bulletin board, hard wall for map-lookup contracts.

**Bottom line:** the direct backend already produces byte-real
`.zkir` (v2.1), `.bzkir`, `.prover`, `.verifier`, and verified proofs for a
certified single-circuit subset, in formats the pinned official stack
loads. Missing deployability concentrates off-circuit: the JS executor
(large), compactc-shaped metadata (small/medium), tx-context binding
(medium), tool certification beyond `commit` (small/medium). The
v2.0/v2.1 divergence itself is minor — pinned tool + proof-server accept
both tag families — the risk concentrates in the never-executed
midnight-js deploy path with v2-generic tags.

**Could not determine:** whether the compact-runtime JS / midnight-js
zk-config path is byte-tag-agnostic end-to-end (npm packages, not in the
pinned Rust tree — needs a live run); whether managed-v2.0 vs direct-v2.1
are semantically equivalent for identical circuits (no equivalence basis
exists — controller-owned); exact binding_input preimage layout beyond
verify.rs:1884-1896's head (moot if official ledger APIs are used).

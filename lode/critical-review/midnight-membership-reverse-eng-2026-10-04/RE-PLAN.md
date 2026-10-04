# RE-PLAN — Map-membership reverse engineering (stop-gap spike) — GLM-5.3 handoff

**Issued:** 2026-10-04, controller (kimi). **Executor:** GLM-5.3
(fresh context; this document is self-contained). **Campaign dir:**
`lode/critical-review/midnight-membership-reverse-eng-2026-10-04/`
**Scratch:** `SCRATCH/midnight-membership-re-2026-10-04/`
**Parent WO:** `WORK-ORDER.md` (same dir) — read it first.

---

## 0. Mission, in one paragraph

Midnight's official example contracts (election, private-bid,
fungible-token) read ledger maps and check `Map.member()` — compiled
by **compactc**, they work on-chain. CABOL's direct (compactc-free)
route emits ZKIR itself and **cannot officially promote any map
read**: the membership witness fields exist in the schema but are
hardcoded unbound, and the pinned ZKIR `Instruction` enum has no
membership vocabulary. The user has directed a **stop-gap reverse
engineering spike**: determine exactly how compactc binds map
membership end-to-end (circuit inputs → prover envelope → on-chain
verification), and produce one of three determinations:
**(A)** an emission/prover-driving-only stop-gap exists (spec it),
**(B)** only an upstream prover patch unlocks it (spec the minimal
patch, file:line), or **(C)** infeasible (evidence).

**Rule override scope (binding):** the standing rule
(`MIDNIGHT_ZKIR_TARGET_DESIGN.md:1472-1479` — "CABOL must not invent
a private map proof contract and call it official") is suspended by
the user **for investigation only**. Nothing from this spike ships as
"official" without the user's explicit sign-off on your
determination. If you reach determination A, the stop-gap design MUST
be fail-closed by default, opt-in via env var, and its diagnostics
must never claim official status.

---

## 0a. M1 REFRAME (2026-10-04, supersedes the phantom-binding premise)

M1 completed same-day (three parallel agents; synthesis
`EVIDENCE-M1.md`, verbatim reports `EVIDENCE-M1-R1/R2/R3.md`):
**the `membershipProof`/`selectedValueMembershipBinding` fields do
not exist anywhere upstream — they are CABOL-internal staging
contracts. Ledger `Map` reads are replay-verified** (transcript ops
`Idx`/`Popeq`/`Member` + values as circuit `PublicInput`s + on-chain
re-execution with `ReadMismatch` rejection), the same mechanism our
scalar reads already use officially. **No soundness alarm** — the
chain enforces reads by re-execution independent of the prover.
Consequences for the phases below:

- **Phase 1:** DONE (EVIDENCE-M1.md). GLM spot-verifies the
  load-bearing claims (§0 of EVIDENCE-M1 lists them) instead of
  redoing them.
- **Phase 2 (M2) objective sharpened:** the goal is no longer "find
  the binding carrier" — there isn't one. It is: **capture the exact
  op conventions compactc emits for map operations** so our direct
  emitter can replicate them: (a) transcript ops for map read /
  `Member` check / insert (op sequence, key-path encoding, order);
  (b) how read values + dynamic keys are threaded into circuit
  `PublicInput`s and how that lines up with
  `public_transcript_outputs` at preimage construction; (c) the
  C1-vs-C0 IR diff now isolates *convention*, not a hidden binding.
  C2 (`.member()` guard) becomes the highest-value artifact: capture
  how the `Member` op's boolean result reaches the circuit.
- **Phase 4 determination re-scoped:** A′ = "official-capable via
  emission-only work" (spec the emission changes per EVIDENCE-M1 §4);
  B = "M2 reveals a convention our emitter cannot express without
  upstream change" (spec it); C = infeasible. The user decides
  ship/no-ship on A′ exactly as before.
- The standing rule is fully honored by A′ (replicating official op
  conventions is the opposite of inventing a private one).

---

## 1. Environment inventory (verified 2026-10-04 — do not re-acquire)

| asset | where | notes |
|---|---|---|
| compactc 0.31.1 | `build/midnight-tools/compact-0.31.1/compactc` (+ `compactc.bin`, original zip) | also 0.30.0 alongside; NOT on PATH — invoke by absolute path or `export PATH="$PWD/build/midnight-tools/compact-0.31.1:$PATH"` |
| zkir CLI (ships with compactc) | same dir — `ls build/midnight-tools/compact-0.31.1/` | the 0.30.0/0.31.1 zkir binaries are byte-identical, `midnight-zkir 2.1.0`, sha256 `38977b5859da…` |
| proof-server 8.0.3 | docker image `midnightntwrk/proof-server:8.0.3` (present) | run on **:6300** as before; container name convention `midnight-lanek-proof-server` |
| local chain (optional) | docker images `midnightntwrk/midnight-node:0.22.3`, `midnightntwrk/indexer-standalone:4.0.1` (present) | only if Phase 4 needs a full local tx; prefer proof-server-only |
| pinned upstream tree | `implementer/midnight-r4/upstream/ledger/` | midnight-ledger @ `b3551952593f44e82308ca4802bfb849453ea199`, ~1178 files; orientation: `../tree-files.txt`, `../grep-map-vocab.txt` |
| prior membership audit | `implementer/midnight-r4/REPORT.md` | the 15-map-surface audit table; every lookup ≥2 semantic blockers → `ir_source_ready=false`; `membershipProofBound` / `selectedValueMembershipBindingBound` hardcoded false |
| Instruction enum | `implementer/midnight-r4/upstream/ledger/zkir/src/ir.rs:204-444` | 26 variants, zero membership vocabulary (audited) |
| reference Compact sources | github.com/midnightntwrk/midnight-examples, branch `import-examples` @ `7401d37617abb10507e8ae8398bcd8a4efc02953` | `examples/private-bid`, `examples/election`, `experimental/q2-ledger9/fungible-token` — Compact lang 0.23, compactc 0.31.1 |
| our direct-route map artifacts | `test/golden/midnight/map_insert_abi/` (+ 14 more surfaces in the r4 audit table) | `map_insert_abi.cabol` currently promotes officialText + IrSourceJson candidates post-FIX1 |
| proof-server harness procedure | `lode/critical-review/zkir-ir20-compat-2026-09-30/EVIDENCE.md` §Task 4 (lines ~125–160, ~248–254) | exact curl + body-construction procedure incl. the preimage helper; Task 5 = zkir-v2 npm 2.1.1 bzkir deserialize/reserialize procedure |
| zkir-v2 npm deserializer | used in ir20-compat task 5 | for decoding proofs/envelopes |

**M1 pre-work already in flight (controller, 2026-10-04):** three
read-only explore agents are tracing (R1) binding population sites,
(R2) on-chain verifier/VM enforcement, (R3) unpatched entry points,
in the pinned tree. Their synthesized results land at
`EVIDENCE-M1.md` in this dossier. **If EVIDENCE-M1.md exists when you
start:** read it, spot-verify its 3–5 load-bearing file:line claims
yourself, then extend. **If it does not exist yet:** perform Phase 1
below in full yourself.

---

## 2. Guardrails (binding, all phases)

1. **Read-only:** `src/`, `test/`, `build/`, `implementer/`,
   `implementer/midnight-r4/upstream/ledger/`, all codex-owned files.
   Write ONLY this dossier dir + the scratch dir above.
2. **No preprod submissions.** Local docker sandbox only. Stop
   containers when idle.
3. **No git mutations.** You never commit; the dispatcher verifies
   and commits named paths. No attribution trailers anywhere.
4. **Load discipline:** this host is shared by multiple campaigns.
   `uptime` before any heavy run; heavy only when 5-min load < 40;
   no parallel docker stacks beyond what a phase needs.
5. **STOP conditions (report, don't improvise):**
   - **SOUNDNESS ALARM (immediate report, highest priority):** any
     evidence that a map-reading proof with EMPTY membership binding
     would VERIFY on-chain. That means the binding is not
     chain-enforced and a stop-gap would be a soundness hole, not a
     stop-gap. Stop and report the evidence verbatim.
   - compactc fails to compile the minimal contracts after 3
     documented attempts (report exact errors; continue other
     phases).
   - Any step seems to require editing `src/` or upstream files to
     answer (report; dispatcher decides).
6. **Evidence standard:** every claim in EVIDENCE files carries the
   verbatim command + output (or file:line + excerpt). No
   unevidenced assertions. Hash artifacts (sha256) so the dispatcher
   can re-verify byte-identity.

---

## 3. Phase 1 — binding archaeology in the pinned tree (M1)

Answer with file:line evidence (skip/verify-extend if EVIDENCE-M1.md
already covers it):

1. **Field lifecycle.** `membershipProof`,
   `selectedValueMembershipBinding` (also try snake_case and
   `membership_proof`): every definition (struct/schema/serde),
   every construction, every population, every hardcoded-empty site.
   For each: which crate/binary (zkir prover? ledger? compact
   runtime? proof-server? tests?). Command shape:
   `grep -rn "membershipProof\|membership_proof\|MembershipProof\|selectedValueMembershipBinding" implementer/midnight-r4/upstream/ledger/`
2. **Population caller chain.** For each real population site, trace
   callers to the public API entry point: who calls it, with what
   arguments, and where the Merkle path data comes from (ledger DB?
   indexer? wallet-side?).
3. **Verifier/VM enforcement (the soundness question).** Find the
   onchain-VM `Member` state op and the transaction-execution path
   for map-reading circuits. Determine: does on-chain verification
   check membership against the actual map root INDEPENDENT of
   prover-supplied envelope data? Locate the accept/reject decision
   point for a map-reading tx with empty binding fields. Where does
   the map root enter (ledger state commitment? public inputs?
   transcript binding)?
4. **Unpatched driving options.** Enumerate public prover/encoder
   entry points in `zkir/`, `zkir-v3/`, `zkir-precompiles/`,
   `zkir-wasm/` + any proof-server/encoder crates: signatures,
   config structs, feature gates, test-only paths. Which (if any)
   can carry membership data without patching?
5. **compactc's own route.** How does compactc's pipeline (driver in
   this tree or referenced) invoke proving for map-reading
   contracts — which entry point, and does it exist in the pinned
   public API?

Deliverable: `EVIDENCE-M1.md` (or `EVIDENCE-M1-GLM.md` if extending
the controller's) with §§1–5 and a bottom-line paragraph per section.

---

## 4. Phase 2 — compactc reference artifacts (M2)

Goal: capture, byte-exact, what compactc emits for membership-using
contracts at every layer.

### 4.1 Minimal Compact contracts

Author three MINIMAL contracts (crib syntax from midnight-examples
`import-examples` branch — fetch raw files via
`https://raw.githubusercontent.com/midnightntwrk/midnight-examples/7401d37617abb10507e8ae8398bcd8a4efc02953/examples/private-bid/contract/src/…`
etc.; Compact language 0.23 for compactc 0.31.1):

- **C1 `map_rw`** — one `Map<Bytes<32>, Uint<64>>` ledger field;
  circuits: `insert(k, v)` + `read(k)` returning the value. The
  smallest possible map read.
- **C2 `member_guard`** — same map; circuit with
  `assert(map.member(k))` (the absence-check pattern that election/
  private-bid/fungible-token use).
- **C3 `absent_read`** — read of a key never inserted (documents
  default/absent semantics in the artifacts).

Keep each contract < 40 lines. Save sources under the scratch dir.

### 4.2 Compile + capture

For each of C1–C3:
```
export PATH="$PWD/build/midnight-tools/compact-0.31.1:$PATH"
compactc <contract>.compact <outdir>/          # exact flags: mirror midnight-examples' package.json compile scripts
```
Capture and sha256: the `.zkir` IR (JSON), the compiler's keys if
emitted, and the full compiler stdout. Then:
1. **IR diff vs scalar contract.** Also compile a C0 control
   contract (identical but with a scalar `Uint<64>` cell instead of
   the map). Diff C1-vs-C0 IR JSON (`jq` + `diff`): which
   instructions/fields exist ONLY in the map version? This isolates
   the membership carrier at IR level.
2. **IR diff vs our direct route.** Compare C1's IR against our
   direct-route map artifacts (`implementer/midnight-r4/REPORT.md`
   audit table points at the 15 surfaces; the
   `test/golden/midnight/map_insert_abi/` golden is the canonical
   one). Report exactly which fields/instructions compactc emits
   that we don't, and vice versa.
3. **Keygen.** If the shipped `zkir` binary supports keygen for
   these circuits, produce prover/verifier keys; record commands.

### 4.3 Proof + envelope capture (local proof-server 8.0.3)

Follow the established harness (ir20-compat EVIDENCE §Task 4 —
container on :6300, body construction incl. preimage helper,
`curl -X POST http://localhost:6300/check` / `/prove`):
1. `/check` + `/prove` for C1/C2 read circuits. Capture HTTP status,
   the proof bytes (expect ~4.5 KB versioned proofs — bboard
   reference: 4508 B), and — critically — **the request body
   structure**: does the /prove request carry map root / key /
   membership path data? Dissect with `jq`.
2. **Decode the proof envelope** with the zkir-v2 npm 2.1.1
   deserializer (ir20-compat task 5 procedure). Locate
   `membershipProof` / `selectedValueMembershipBinding` (or
   equivalents) in the decoded structure: populated? with what
   shape (path elements? root? siblings?)?
3. **Negative control:** craft/modify a /prove request with the
   membership fields emptied. Does /prove accept? Does /check
   accept? Record verbatim. (This is NOT the on-chain soundness
   test — that's Phase 1.3/Phase 4 — but it maps the proof-server's
   own enforcement surface.)

Deliverable: `EVIDENCE-M2.md` + all artifacts under the scratch dir
(sources, IR, keys, bodies, proofs, decoded dumps), every artifact
sha256'd.

---

## 5. Phase 3 — synthesis: the binding mechanism (input to M3)

Write `ANALYSIS.md` answering, with cross-references to evidence:
1. The complete data-flow of a map read in compactc's pipeline:
   circuit input declaration → IR encoding → keygen → /prove
   request → proof envelope → (hypothesized) on-chain check.
2. Exactly which bytes/fields/instructions constitute "the binding",
   layer by layer.
3. What of that is EMITTABLE by CABOL's direct route today (we
   already emit IR 2.0/2.1, keys, /check+/prove-compatible bodies),
   what is emitTABLE with new emission code, and what lives only in
   upstream code we don't control.
4. The soundness verdict: what does the chain enforce (Phase 1.3),
   and would the stop-gap be chain-enforced or trust-me-bro?

---

## 6. Phase 4 — determination (M3)

Write `DETERMINATION.md` — exactly one of:

- **A — stop-gap feasible without upstream patch.** Full spec:
  emission changes (which CABOL modules, what new IR/envelope
  fields), prover-driving changes (request body construction),
  feature-gate design (env var `CABOL_MIDNIGHT_MAP_BINDING_STOPGAP=1`
  or similar; fail-closed default; diagnostics NEVER say "official";
  golden tests pinning the emitted binding), soundness argument
  anchored in Phase-1.3 evidence, and the breakage matrix if the
  pinned toolchain advances.
- **B — requires upstream patch.** The minimal patch: exact
  file:line in the pinned tree, the diff sketch (what the
  instruction/binding variant or populating function must do), how
  compactc's equivalent works (evidence), and the upstreaming
  assessment (which repo, which release line, relation to the frozen
  ledger-v9/ZKIR-2.2 retarget in `lode/current-limitations.md` §3).
- **C — infeasible.** The evidence.

---

## 7. Dossier + handoff protocol

- Files you own (write freely): `EVIDENCE-M1-GLM.md`,
  `EVIDENCE-M2.md`, `ANALYSIS.md`, `DETERMINATION.md` in the
  campaign dir; everything under the scratch dir.
- Every EVIDENCE file: verbatim commands + outputs, sha256 of every
  artifact, file:line for every code claim.
- You never commit. Report back with: (1) the determination letter,
  (2) the 5 strongest evidence pointers, (3) any STOP conditions
  hit, (4) your confidence + the weakest link in your own chain of
  evidence. The dispatcher independently re-runs your key commands
  before committing.

## 8. Definition of done

`DETERMINATION.md` contains A, B, or C with evidence strong enough
that the user can decide ship / upstream-patch / abandon from the
dossier alone — and every load-bearing claim in it re-verifiable
from the recorded commands and hashes.

<!-- CORRECTION 2026-10-04 (final dossier review, finding 2): the
     MIDNIGHT_ZKIR_TARGET_DESIGN.md rule cited above at lines 1472-1479 has
     moved to lines 1636-1637; the quoted substance is unchanged. -->

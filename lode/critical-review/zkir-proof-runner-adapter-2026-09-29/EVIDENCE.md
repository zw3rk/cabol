# Proof-runner adapter — Route A in-process (MUS-R12 Item 4)

**Date:** 2026-09-29
**Decision:** Route A — in-process `prove-and-verify` adapter
(`src/midnight_audit/proof_adapter/`, 0.7.0) against the pinned
ledger-8 tree (b355195). Supersedes the archived 0.6.x request-format
adapter on branch `feature/midnight-zkir-field-vector-index`
(different CLI shape, toy-only boundaries, unpublished envelope).
**Result:** full official audit **exit 0, `officialZkir:true`**
(promotion-decided, not hardcoded; first honest true). Runner
evidence row flipped to executed-with-digests.

## 1. Route choice (evidence)

Two honest routes per controller latitude note; the frozen v1 replay
schema, the frozen 5-positional CLI shape, and the container
pull/digest verification hold either way.

**Route B (container POST /prove) — analyzed, superseded.** Verified
firsthand from the pinned tree
(`proof-server/src/endpoints.rs`, `versioned_ir.rs`,
`transient-crypto/src/proofs.rs`, `zkir/src/ir_vm.rs`):
`/prove` takes tagged `(ProofPreimageVersioned,
Option<ProvingKeyMaterial>, Option<Fr>)` and returns tagged proof
bytes; `/check` takes `(ProofPreimageVersioned, Option<WrappedIr>)`
and returns `Vec<Option<u64>>`; there is NO `/verify` (client-side
against the verifier key). The commit-circuit preimage is FULLY
constructible from the v1 replay bundle — the anticipated tx-context
gap does not materialize for this pure circuit:

| Preimage field | Source | Verdict |
|---|---|---|
| `inputs` [v0,v1] | `passing_secret` bytes via pinned `Fr::from_le_bytes` (exact inverse of the VM's `bytes_from_field_repr` for `bytes(32)`; unit-tested against the pinned forward fn) | derivable |
| `private_transcript` [] | circuit has no `PrivateInput` ops (verified in `.zkir`) | empty |
| `public_transcript_inputs` [v0,v1] | copies of inputs (2× `declare_pub_input` + true-guarded `pi_skip` asserts equality; exact-consumption enforced by the VM) | derivable |
| `public_transcript_outputs` [] | no `PublicInput` ops | empty |
| `binding_input` | fresh `OsRng` (policy; v1 outputs don't carry it; CABOL never validates it; unconstrained in-circuit) | policy choice |
| `communications_commitment` | `transient_commit(inputs ++ outputs)` over pinned fns; outputs are a pure function of inputs (`persistent_hash` = SHA-256) | derivable |
| `key_location` | `"commit"`; server ignores it when `data=Some` (verified in `endpoints.rs`) | arbitrary |

Route B needs the IDENTICAL local machinery (preimage construction,
local k13 SRS params for proving, local verifier params +
statement derivation for verification) PLUS container lifecycle,
server-side params fetch, HTTP, and trust in an opaque
digest-pinned-but-unaudited server binary: a strictly larger TCB for
zero transparency gain (`/prove` returns only proof bytes; every
verification input is client-derived identically in both routes).
Superseded with the analysis recorded here so the choice can be
revisited with eyes open.

**Route A (in-process port) — implemented.** Same pinned rev, same
crates, proven 0.6.0 pattern (preimage → local prove → local verify
→ JSON outputs), new frozen-CLI main, single certified `commit`
boundary, v1 output shapes. Smaller TCB, fully transparent, no
container or network at prove time.

## 2. Container verification (stays in the dossier either way)

- `docker pull midnightntwrk/proof-server:8.0.3` → manifest digest
  `sha256:8e6c36c3c175ef6e1b337952155b30470f252af79a20c3f65153a86a983e17ab`
  ✓ (matches dispatch pin).
- `docker manifest inspect`: linux/arm64 platform digest
  `sha256:0ba5c3feab1e9d141aec31f28eca21e4ad71e78e6d12fa47d7af2c667b855627`
  ✓ (matches dispatch arm64 pin); local image arm64/linux ✓.
- No container was ever started (Route A needs none). Asserted post-run:
  zero `proof-server:8.0.3` containers exist; the one running host
  container (`ubuntu:24.04 farsee-trace-repro`) is unrelated and was
  untouched.

## 3. Adapter design (0.7.0)

CLI (frozen shape): `adapter prove-and-verify <abi> <proof-index>
<replay-in> <proof-out> <verification-out>` (+ `--version` probe);
exit 0/1/2 with the 0.6.0 JSON error envelope on stderr
(`cabol-midnight-proof-adapter-error` v1).

1. Parses the v1 replay input strictly (`deny_unknown_fields`) and
   enforces the exact commit boundary (contract
   `PURE-HASH-COMMITMENT`, circuit `commit`, mode
   `official-direct-zkir`, one `passing_secret` Bytes<32> argument,
   empty snapshots/returns); anything else fails closed as
   `request-boundary-unsupported`.
2. Resolves `.bzkir`/`.prover`/`.verifier`/`.zkir` from the proof
   index (`officialDirectProofArtifacts.circuits[]`) against the ABI
   file's directory (out-dir-relative paths only; absolute or `..`
   refused). Verifies per entry: `present`, `trustedForCurrentCompile`,
   `!stale`, exact `generationStatus` (`generated-current`, except
   the serializer-promoted text: `promoted-current`), byte length +
   stated md5, AND the hardcoded certified sha256 (Item 1 digests,
   re-verified live: bzkir `915bab14…`, prover `45695a20…`,
   verifier `873cd0a6…`, text `d7f8d21a…`).
3. Analyzes the `.zkir` text for the certified shape (IR 2.1,
   2 inputs, comm enabled, 17 instructions, declares [0,1], one
   `persistent_hash` with alignment exactly
   `[bytes(10), bytes(32)]`, one `pi_skip` covering 2 with a
   constant-true guard, 2 outputs) and derives the hash domain
   separator from the circuit's own `load_imm` table — never
   hardcoded (true value `0x6361626F6C3A7A6B3A76`,
   `"cabol:zk:v"`).
4. Encodes the secret, hashes (`persistent_hash` over separator ++
   secret), cross-checks the digest fields against the pinned
   `FromFieldRepr` inverse, commits
   (`transient_commit(inputs ++ outputs)`), samples fresh binding +
   opening (`rust-os-rng`, mirroring 0.6.0; the v1 contract carries
   no tx context, so the proof is self-contained — documented, not
   hidden).
5. `preimage.check(&ir)` (requires all `pi_skips` None),
   in-process `prove` with file-resolved key material + k13 SRS
   params (`CABOL_MIDNIGHT_SRS_PARAMS`, new env gate), explicit
   `verify` against the derived statement
   `[binding, comm, v0, v1]` with the pinned static verifier params
   (good to k=14; commit is k=13 — verification is fully
   self-contained, zero param files).
6. Writes the frozen v1 outputs (`{circuit, proof(hex of tagged
   `midnight:proof[v5]` bytes), returnValue}`,
   `{circuit, verified:true}`; destinations must not pre-exist)
   and a one-line JSON run summary to stdout (proof/statement
   digests, skips, policy labels) for the audit evidence.

Self-checking structure: the VM re-derives the outputs from the
inputs and checks the communications commitment during proving, so a
wrong separator/encoding/output fails LOUDLY there — a successful
prove+verify certifies the emitted return value. The return value
(`71551781…`, i.e. SHA-256(`"cabol:zk:v"` ++ `00..1f`)) was
additionally reproduced independently in Python (BYTE-MATCH).

## 4. Trust basis + provenance

- Ledger crates: git deps at rev
  `b3551952593f44e82308ca4802bfb849453ea199` (same form as 0.6.0;
  shared proof-stack pins mirrored:
  circuits=6.2.0/curves=0.2.0/proofs=0.7.1/zk-stdlib=1.2.0).
  The on-disk audit tree was verified BYTE-IDENTICAL to a fresh
  `b355195` tarball (`diff -rq` silent; tarball sha256
  `242b4b1edba70b1fbff491ffc4f8d9659f5d549d461213933a6e504d730f2748`),
  so the fetched deps equal the audited source. `Cargo.lock`
  committed.
- Toolchain: rustc/cargo 1.95.0 + cmake 3.31.6 via the pinned nix
  dev shell (`nix develop
  /private/tmp/cabol-midnight-zkir-tools`, same lineage as Item 1's
  audited zkir build). No flake changes anywhere.
- SRS params: `bls_midnight_2p13` (1,573,252 B) from
  `https://srs.midnight.network/bls_midnight_2p13`, sha256
  `d3324910969c4cc54143b8045b649e5c3a4bd5fb7b8f85fe1b770f640ce1c803`,
  at `build/midnight-srs-params/` (gitignored).
- Binary (release, `--locked`):
  `4cca6d372b8a784967a61c6682168e2d90d94a84075a07b372c6442c78d9518d`
  (same rebuild caveat as Item 1's zkir: cargo release builds embed
  absolute paths, so rebuilds are byte-distinct; behavior is what's
  pinned — by the locked deps + the executed run).
- Worktree `scratch/midnight-r12-proof-adapter`
  (`/private/tmp/cabol-midnight-r12-adapter`, 3 commits: scaffold →
  debug green → generation-status fix green); final source copied
  byte-identical to `src/midnight_audit/proof_adapter/` (dune
  ignores it — no `dune` file — so default builds are unaffected).
- CABOL-side honesty notes: (a) CABOL never reads the `proof`
  string itself (only circuit/ledger/return sections) — proof
  authenticity rests on the adapter's internal prove-self-check +
  explicit verify + this dossier, not on CABOL shape checks;
  (b) the adapter enforces no file modes (deviation from 0.6.0's
  0600 policy: the v1 contract doesn't pin modes and the adapter
  must accept CABOL-written inputs; operator responsibility);
  (c) `releaseEligibility` stays
  `not-release-eligible-without-audited-runner-evidence` (a
  conditional that remains true; release is S7-controller-owned);
  (d) binding/comm randomness is fresh per proof, so proof bytes
  are randomized per run — only the return value is deterministic.

## 5. Execution record

Shakedown (standalone, release): exit 0 in 1.8s; `piSkips:[null]`;
proof `midnight:proof[v5]` magic, 5413 bytes, sha256
`88af2b485b559ddae30ff87e2f65f4ffd4a2df2a32e1d86b286c717f86f2619f`
(sample — randomized per run, NOT pinned); returnValue `71551781…`
(deterministic, pinned in the runner row); statement digest
`0de61184…` (sample).

Full audit runner leg (clean out dir;
`CABOL_MIDNIGHT_OFFICIAL_ZKIR` + `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER`
+ `CABOL_MIDNIGHT_OFFICIAL_REPLAY_INPUT` (freeze-golden copy) +
`CABOL_MIDNIGHT_SRS_PARAMS`): **exit 0, `AUDIT RESULT: success`**;
`officialZkir:true`, `rawZkirEmitted:true`;
`proof-runner-prove-and-verify-succeeded-verified`;
`proof-runner-success-trusted` / `promoted-official-direct-zkir` /
`officialSuccessAllowed:true`; `commit.proof.json` +
`commit.verification.json` emitted. The promotion logic decided;
nothing was hardcoded.

Reproduce:
```
nix develop /private/tmp/cabol-midnight-zkir-tools --command bash -c \
  'cargo build --release --locked'   # in src/midnight_audit/proof_adapter/
CABOL_MIDNIGHT_SRS_PARAMS=<dir with bls_midnight_2p13>
make midnight-official-audit \
  CABOL_MIDNIGHT_OFFICIAL_ZKIR=/private/tmp/zkir-2.1.0-result/bin/zkir \
  CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER=<adapter release binary> \
  CABOL_MIDNIGHT_OFFICIAL_REPLAY_INPUT=<v1 replay-input.json>
```

## 6. Deviations from the dispatch

1. In-process Route A instead of the dispatched HTTP shim / proof-server
   container route — controller-latitude choice with evidence (§1);
   the container was still pulled + digest-verified (§2).
2. New env gate `CABOL_MIDNIGHT_SRS_PARAMS` (params dir): the frozen
   5-positional CLI leaves no room for a params flag, and ~1.5MB of
   SRS data cannot live in-repo; explicit + digest-recorded (§4).
3. The adapter binary itself lives in worktree scratch (same precedent
   as Item 1's zkir out-link); the committed source + lockfile +
   this recipe are the reproducibility basis.

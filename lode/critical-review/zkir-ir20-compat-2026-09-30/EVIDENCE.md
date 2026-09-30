# Lane K EVIDENCE — IR-2.0 compatibility & keys (gates G0/G1)

**Date:** 2026-09-30 · **Implementor:** mus · **Work order:** `WORK-ORDER.md` (this dir)
**Plan of record:** `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` v2, Lane K.
**Source changes (uncommitted, controller reviews):** `src/midnight/direct_zkir_emit.ml`,
`src/midnight/backend.ml` — and nothing else (other working-tree modifications
present are other campaigns'; untouched).
**Scratch:** `build/midnight-direct/` (minor0/, minor1/, probes/, preimage/, layout/, logs/).

## Tool identities (exact paths)

| Role | Path | sha256 (short) | Version |
|---|---|---|---|
| zkir CLI "bundled" | `build/midnight-tools/compact-0.31.1/zkir` | `38977b58…` | `midnight-zkir 2.1.0` |
| zkir CLI 0.30.0 | `build/midnight-tools/compact-0.30.0/zkir` | `38977b58…` (BYTE-IDENTICAL to above) | `midnight-zkir 2.1.0` |
| b355195-built zkir | — DOES NOT EXIST on this host (see task 2 deviation) | — | — |
| zkir-v2 npm | `build/midnight-testnet-spike/dapp/node_modules/@midnight-ntwrk/zkir-v2` | package 2.1.1 | `jsonIrToBinary` + `Zkir` |
| proof-server | docker `midnightntwrk/proof-server:8.0.3`, container `midnight-lanek-proof-server` | — | 8.0.3 |
| probe helper | `build/midnight-direct/preimage/target/release/lane-k-preimage` (scratch-built, ledger crates at pinned rev `b3551952…`) | — | — |

Upstream source tree: `implementer/midnight-r4/upstream/ledger/` (pinned rev
`b3551952593f44e82308ca4802bfb849453ea199` per `src/midnight_audit/proof_adapter`).

## Task 1 — Flag-guarded IR-minor flip: DONE

- `src/midnight/direct_zkir_emit.ml`: new `CABOL_MIDNIGHT_IR_MINOR` read
  (`ir_minor_version_from_env`, default `1`); the hardcoded
  `("minor", `Int 1)` at old line 11906-11907 now emits the flag value.
  `=0` selects minor 0; unset/anything-else keeps 1 (audit line unchanged).
- `src/midnight/backend.ml`: official-text shape check accepts
  `` `Int 2, (`Int 0 | `Int 1) `` (was `1` only), so flag-on candidates validate.
- `dune build -j 1` GREEN after the change.

## Task 2 — Regenerate at minor:0, dual binaries: DONE (with documented deviation)

Regenerated bulletin-board (`clear_message`, `post_message`) and
`pure_hash_commitment` (`commit`) candidates with `CABOL_MIDNIGHT_IR_MINOR=0`.
All three `.zkir` texts carry `{"major":2,"minor":0}`; minor0-vs-minor1 JSON
diff is the version field ONLY (54 instructions each for clear_message, etc.).

mock-compile + compile results (both runs, all circuits k=13):

| Circuit | Rows | Run A (`minor0/b355195/`) | Run B (`minor0/bundled/`) |
|---|---|---|---|
| clear_message | 2731 | GREEN | GREEN, byte-identical keys |
| post_message | 2997 | GREEN | GREEN, byte-identical keys |
| commit | 2325 | GREEN | GREEN, byte-identical keys |

Key digests (A == B for all six files):

| File | sha256 |
|---|---|
| clear_message.prover | `c6f7f97a…48a3e8` |
| clear_message.verifier | `6cd0e1ea…1473c` |
| post_message.prover | `cb08e7c3…42cd9c5` |
| post_message.verifier | `aa0d3051…1c974` |
| commit.prover | `348ede08…10ea0` |
| commit.verifier | `6d5aad3a…07586` |

**DEVIATION (dual-binary clause):** run A and run B used the same distinct
binary. Forensics: no b355195-built `zkir` exists anywhere on this host
(`find implementer build` + PATH + nix store show only the two compactc
copies); the compactc-0.30.0 and 0.31.1 `zkir` files are BYTE-IDENTICAL
(sha256 `38977b5859da…` both, `midnight-zkir 2.1.0` both); no Rust toolchain
is installed (`~/.cargo` holds only registry caches; only a nix bootstrap
cargo exists), so a source build per "unless both fail" is infeasible
in-lane. The A/B comparison therefore proves keygen DETERMINISM (two runs,
11 s apart, identical bytes), not cross-binary agreement — and `zkir-v2`
npm exposes no keygen to substitute. **Compensating cross-implementation
evidence:** (i) proof-server 8.0.3 (independent binary, ledger 8.0.x line)
accepts the IR + keys (/check AND /prove, task 4); (ii) zkir-v2 npm 2.1.1
deserializes + reserializes all three `.bzkir` byte-identically with k=13
(task 5). The /prove acceptance is strictly stronger end-to-end evidence
than a second keygen binary. Controller decides whether a source-built
second binary is needed later; it is not blocking for G0's intent.

Excluded from this table: `minor0/bboard/{zkir,keys}/` — those are
COMPACTC-MANAGED artifacts (compactc was on PATH for the 01-compile run;
`logs/01-compile-bboard.log` says so), i.e. compactc-generated IR + keys,
tainted for compactc-free claims. All digests above come from CABOL
direct-ZKIR official-texts through the zkir CLI.

## Task 3 — V0 op-set semantics check: DONE, no delta

Observed op inventory across the three minor-0 circuits (11 ops):

| Op | clear_message | post_message | commit |
|---|---|---|---|
| assert | 2 | 1 | 0 |
| cond_select | 1 | 0 | 0 |
| constrain_bits | 5 (8,8,64,248,248) | 6 (8,16,64,248,248,248) | 2 (8,248) |
| copy | 16 | 17 | 7 |
| declare_pub_input | 3 | 4 | 2 |
| load_imm | 12 | 4 | 2 |
| not | 4 | 2 | 0 |
| output | 6 | 6 | 2 |
| persistent_hash | 1 | 1 | 1 |
| pi_skip | 1 (guard 5, count 3) | 1 (guard 6, count 4) | 1 (guard 2, count 2) |
| test_eq | 3 | 1 | 0 |

`less_than` (12th op in the WO list) occurs in NONE of the three circuits.
Analysis is static-source (every executable tool on this host — zkir CLI,
zkir-v2, proof-server line — REJECTS IR 2.1 with "Unhandled version", so no
dynamic V1 trace exists to compare against): `zkir/src/ir_vm.rs` in the
pinned tree:

1. `CondSelect` (ir_vm.rs:607-620): V0 `select(is_zero(bit), b, a)` ≡ V1
   `select(bit, a, b)` — both compute `bit ? a : b` with the bit bound.
   EQUIVALENT (constraint-encoding only).
2. `ConstrainBits` (622-631): our bits ∈ {8,16,64,248}, all < FR_BITS = 255
   (Fr = `midnight_curves::Fq` = BLS12-381 scalar, NUM_BITS 255,
   midnight-curves 0.2.0). V0 bit-decomposition ⟺ V1
   `assert_lower_than_fixed(var, 2^bits)`: same predicate. EQUIVALENT.
3. `PiSkip`: NO version conditioning in this snapshot (preprocess 425-431,
   synthesize 647 is a no-op) — the WO's cited pi_skip arm does not exist
   at this rev (WO lines 864-866 are `nr_pow2range_cols` here).
   Version-independent by construction.
4. `ReconstituteField` (732): version-conditional but ABSENT from our
   circuits. Irrelevant.
5. `nr_pow2range_cols` V0=1 vs V1=4 (865-866): chip allocation/layout only,
   not logic; all our keys are consistently V0. No semantic effect.

**Verdict: identical logical behavior under V0 for our inventory. No STOP.**

## Task 4 — Live /check + /prove vs proof-server 8.0.3: DONE, both accept

Method: `build/midnight-direct/preimage/` helper `lane-k-preimage`
(Rust, pinned ledger crates) mirrors `src/midnight_audit/proof_adapter`
field-for-field (separator from first `persistent_hash` input immediate =
`6361626f6c3a7a6b3a76` ("cabol:zk:v"), secret→Fr pair, persistent digest,
transient_commit communications commitment, `KeyLocation("commit")`,
`ProofPreimageVersioned::V2`), minus the adapter's minor:1 version gate.
**No positive replay bundle exists for `commit`** (only the negative
`test/golden/midnight/pure_hash_commitment/replay.malformed.json`), so the
preimage is synthesized per adapter logic. Round 1 used an unrecorded fresh
secret; round 2 (re-run by implementor for reproducibility) used recorded
secret `000102…1f` (32 bytes `0x00..0x1f`). Both rounds accept.

Container: `midnight-lanek-proof-server` ← `midnightntwrk/proof-server:8.0.3`
(recreated for the lane; stopped + removed at closeout).

### (a) POST /check — HTTP 200, decoded `[None]` (both rounds, byte-identical)

Request: `probes/commit.check-body` (320 B) / `commit.r2.check-body` (318 B):
tagged `(ProofPreimageVersioned, Option<WrappedIr>)`.
Response `probes/commit.check-resp` (28 B, sha256
`1d17ec14…0977b`), verbatim:

```
00000000: 6d69 646e 6967 6874 3a76 6563 286f 7074  midnight:vec(opt
00000010: 696f 6e28 7536 3429 293a 0400            ion(u64)):..
```

= tagged `Vec<Option<u64>>` of length 1 holding `None` (SCALE `04` = len 1,
`00` = None): zero failed instructions. Decoded with the real
`tagged_deserialize` (`lane-k-preimage decode-check` → `[None]`).

### (b) POST /prove (commit) — HTTP 200, 4508-byte versioned proof (both rounds)

Request: `probes/commit.prove-body` (2,819,560 B) / r2 (2,819,558 B): tagged
`(ProofPreimageVersioned, Option<ProvingKeyMaterial{prover,verifier,ir}>, None)`.
Response `probes/commit.prove-resp` (4508 B, sha256 `8c7ab71d…4976`; r2
`b86ff0fd…1c79` — proofs randomize), verbatim head:

```
00000000: 6d69 646e 6967 6874 3a70 726f 6f66 2d76  midnight:proof-v
00000010: 6572 7369 6f6e 6564 3a01 0146 a489 c3f5  ersioned:..F....
```

`midnight:proof-versioned:` + proof bytes. Full bytes on disk at
`build/midnight-direct/probes/commit{.r2,}.prove-resp`.

## Task 5 — Binary layout emission: DONE (assembled; backend-gap noted)

Canonical compactc-free layout at `build/midnight-direct/layout/`:

```
layout/bboard/zkir/{clear_message,post_message}.bzkir
layout/bboard/keys/{clear_message,post_message}.{prover,verifier}
layout/phc/zkir/commit.bzkir
layout/phc/keys/commit.{prover,verifier}
layout/SHA256SUMS
```

SHA256SUMS:

```
dd21129891af1a3c0705fa1eb20d37bd5d29f8badc4946a2358adc5b4a7533e7  bboard/zkir/clear_message.bzkir
b0326b1be847df6f0499d86b040617981280682647ce81c9687f9b8430244b07  bboard/zkir/post_message.bzkir
c6f7f97af32176172fb50d37cb112e336b59b8f3cec9f57a18d69c1d2f48a3e8  bboard/keys/clear_message.prover
6cd0e1ea86acf1f1b162fdf3b9ae216c8677563af5afa552a884ad7bb2b1473c  bboard/keys/clear_message.verifier
cb08e7c3cdf5b79cb06e2c5830a4482b9b97156c83c72909684edf86442cd9c5  bboard/keys/post_message.prover
aa0d3051de2c839d508beee6ffb5d313a27ac972ca76de4b2f02cbdf7481c974  bboard/keys/post_message.verifier
984cb8059c0b032041ec83ab3c7c457be2a9678f125c28fb9260d7bac64a2023  phc/zkir/commit.bzkir
348ede08cbd29acaf27e56bfea91fbd498bccddcef331f2451d68046e7510ea0  phc/keys/commit.prover
6d5aad3a0d7bc050c3e05702c315fe23755f9f8e5cfde796eea49cc434b07586  phc/keys/commit.verifier
```

Producer chain (all compactc-free): `.zkir` ← CABOL backend (flag on);
`.bzkir` ← `@midnight-ntwrk/zkir-v2@2.1.1` `jsonIrToBinary` (deployed line,
not compactc) — **re-derived by the implementor 2026-09-30, byte-equal for
all three circuits**, plus `Zkir.deserialize→serialize` round-trip
byte-equal, k=13 each; keys ← `zkir compile` (bundled binary; identical to
run-A bytes).

**SCOPE NOTE on "directly from the backend":** the backend cannot do this
today, and lane scope (2 files, SMALL) forbids building it. Concretely:
(1) no OCaml JSON→bzkir serializer exists (only metadata plumbing;
`direct_zkir_emit.ml:12899` explicitly disclaims that CABOL candidates "do
not replace Compact-generated .zkir/.bzkir artifacts"); the in-backend
route needs a serializer tool behind `CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL`
+ verified serializer pin, then the promotion gate at
`backend.ml:16460-16475`; (2) the proof-tool keygen plumbing EXISTS
(`official_external_proof_tool_lifecycle`, `backend.ml:5696-6240`, env
`CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL` + pin
`CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL_CONTRACT_PIN`, default template already
matches the real CLI) BUT its contract expects the tool to write
`<circuit>.bzkir` beside the text (`backend.ml` "binaryZkirOutputPolicy"
≈ line 5869, `requiredOutputs` includes `binary-zkir`) while the real
`zkir compile` emits keys only — wiring the real tool in yields
lifecycle-failed until that policy is fixed. Lane D work: serializer
(jsonIrToBinary-equivalent) + bzkir-policy fix + pins. The layout CONTENT
above is Lane D's shim input regardless of assembler.

## Gate verdicts

| Gate | Criterion (plan quote) | Result |
|---|---|---|
| G0 | minor-0 bulletin + commit compile under both zkir binaries | GREEN with deviation: compile GREEN under the one distinct deployed-line binary (deterministic across runs); second binary absent from host (see task 2). |
| G0 | /check AND /prove accept (8.0.3) | GREEN: /check 200 `[None]` ×2 rounds; /prove 200 + 4508-B proof ×2 rounds. |
| G0 | op-set behavior identical under V0 | GREEN: static-arm proof, no delta (task 3). |
| G1 | direct IR-2.0 artifacts digest-recorded for bulletin + commit | GREEN: 9 files + SHA256SUMS (task 5). |
| G1 | official-tool-validated | GREEN: zkir CLI (keys) + zkir-v2 (bzkir round-trip) + proof-server (acceptance). |
| G1 | in zkir/+keys/ layout | GREEN: `build/midnight-direct/layout/`. |

**Lane verdict: GREEN (G0 + G1 met; one documented deviation on the
dual-binary letter, compensated by stronger /prove evidence).**

## Reproduction (from repo root)

```bash
# texts (needs dune build -j 1; compactc OFF path for purity)
CABOL_MIDNIGHT_IR_MINOR=0 dune exec -- <midnight-compile>  # → official-text/*.ir-source-v2.zkir
# keys
build/midnight-tools/compact-0.31.1/zkir compile <t>.zkir <t>.prover <t>.verifier
# bzkir (from dir where zkir-v2 resolves, e.g. build/midnight-testnet-spike/dapp)
node -e "import('@midnight-ntwrk/zkir-v2').then(m=>require('fs').writeFileSync('t.bzkir',Buffer.from(m.jsonIrToBinary(require('fs').readFileSync('t.zkir','utf8')))))"
# probes (container midnightntwrk/proof-server:8.0.3 on :6300; H=preimage helper)
SECRET=000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f
$H preimage <commit>.zkir $SECRET p.preimage
$H check p.preimage <commit>.bzkir p.check-body
$H prove p.preimage <commit>.prover <commit>.verifier <commit>.bzkir p.prove-body
curl -X POST http://localhost:6300/check --data-binary @p.check-body  # → 200 [None]
curl -X POST http://localhost:6300/prove --data-binary @p.prove-body   # → 200 proof
```

## Suite gate (2026-09-30)

`dune build -j 1` GREEN. `test_midnight.exe`: 709 tests, **708 pass, 0 errors,
0 failures, 1 timeout** — `Midnight backend:31:official direct external proof
tool lifecycle` exceeds ounit's 600 s per-test timeout (worker #02 killed at
exactly 600.0 s; suite wall 650-683 s). **Pre-existing, not lane-caused:**
the identical hang reproduces on the pristine baseline (lane diff
scoped-stashed, suite killed at 400 s with no completion vs ~83 s healthy
time), and the lane diff cannot alter that test's path (no `CABOL_MIDNIGHT_IR_MINOR`
in the test ⇒ flag default 1; no minor:0 input ⇒ the `0|1` shape widening is
inert; no sleeps/network/real-tool invocations in the test body — fake shell
scripts only). Hang point inside the (very large) test body not diagnosed —
referred to the test owner; out of lane scope.

## Notes for the controller / Lane D

- Minor-1 `.bzkir` files under `minor1/*/official-text/` (tag
  `ir-source[v2-generic]`, genuine ledger serialization per `zkir/src/ir.rs:38`)
  predate this session's verification pass; their producer is unidentified
  (neither zkir-v2 nor the zkir CLI accepts 2.1 — both reject "Unhandled
  version"). Immaterial to the gates (G1 is IR-2.0 only); left as-is.
- `zkir compile` has no `.bzkir` side effect (verified: empty /tmp run dir
  after compile); the backend's "tool-writes-bzkir" policy (task 5 note)
  does not match the real CLI — Lane D must fix or route around it.
- `less_than` is in the WO's 12-op inventory but in none of the three
  circuits; if a later lane emits it, extend the task-3 arm analysis
  (it is not version-conditional in this snapshot — no V0 gate matched it —
  but confirm at use).

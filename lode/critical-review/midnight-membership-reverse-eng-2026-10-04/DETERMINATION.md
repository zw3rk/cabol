# DETERMINATION — verdict A′: official-capable via emission-only work

**Phase 4 (M3) determination for the map-membership reverse-engineering
spike. Author:** controller (GLM-5.3). **Evidence base:** EVIDENCE-M1.md,
EVIDENCE-M2.md (controller [C] + verified workflow [W] sections),
ANALYSIS.md. **Status:** FINAL — signed off by the final dossier review run
(`SCRATCH/midnight-membership-re-2026-10-04/reviews/final-review.md`,
verdict ACCEPT, 2026-10-04); its four minor findings are resolved in this
version (findings 1/3/4 reworded here and in EVIDENCE-M2.md; finding 2
disclosed as citation drift in EVIDENCE-M2 §4 item 0). Controller
verification: `CONTROLLER-VERIFY.md`.

## 0. Verdict

**A′ — official map reads for CABOL's direct route are achievable with
emission-side engineering only. No upstream patch is needed. No private
encoding is involved: the mechanism to replicate IS Midnight's official
mechanism (public transcript ops + public inputs + on-chain replay), the
same one our scalar reads already use officially on preprod.**

The original stop-gap framing is superseded (M1 reframe, §0a of RE-PLAN):
there never was a membership-binding envelope to fake. What remains is
ordinary compiler work in `src/midnight/`: emit map-typed exec cells, emit
the map op programs + IR public-input wiring, and build transcript-bearing
preimages in the proof adapter. Determination B/C do not apply: nothing in
the M2 capture shows a compactc convention our emitter cannot express —
every ingredient is public API + data tables we now possess byte-exactly.

## 1. The evidence in five points

1. **The fields we thought were blocking do not exist upstream** —
   `membershipProof` / `selectedValueMembershipBinding` appear ONLY in
   CABOL's tree (M1 §1, grep-verified; ProofPreimage schema is exactly
   `transient-crypto/src/proofs.rs:697-729`). Our fail-closed gates were
   guarding against a phantom requirement.
2. **Map reads are replay-verified, exactly like scalar reads** — `Idx`/`Popeq`
   transcript ops; claimed==actual enforced on-chain (`result_mode.rs:47-59`,
   ReadMismatch → `TransactionInvalid::Transcript`); `.member()` is the
   `Member` VM op (`ops.rs:160`, exec `vm.rs:671-698`) whose boolean is
   popeq-claimed like any read (M1 §2; EVIDENCE-M2 §0.2).
3. **The exact conventions are captured byte-exactly** — op programs for
   read/member/insert/absent + constructor init (ANALYSIS §2.1), the
   field_repr opcode table for `public_transcript_inputs` (§2.2), the
   circuit-side public-input wiring incl. C1-vs-C0 isolating diffs
   (EVIDENCE-M2 §1 [W]).
4. **The full chain works locally through public APIs only** — compactc →
   official compact-runtime 0.16.0 gather → ledger-v8 8.1.2 preimage/bodies
   → proof-server 8.0.3 /check+/prove accept (EVIDENCE-M2 §0.3–0.4), with
   no patched code anywhere.
5. **Soundness is chain-side and holds** — fully-consistent lying preimages
   prove fine off-chain (as designed; the server has no state) and die on
   verify-mode replay (`mismatch ... read`, §0.3/§0.5); internally
   inconsistent ones are rejected by /check itself; and an asserted
   member-claim lie is rejected by BOTH endpoints (400) via the IR's
   in-circuit assert (Run A s3). No M2 step produced a soundness alarm.

## 2. Emission-change spec (A′)

Ordered work items; every one is in our tree, read-only-verified today:

**E1 — exec/IR layer: map-typed cells** (`src/midnight/direct_zkir_emit.ml`
+ the exec-IR cells builder feeding `contract.midnight-exec.json`). Today:
`unknown-compact-type: Map<Bytes<32>, Uint<64>>` (golden map_insert_abi
circuits[0].status). Needed: a Map cell descriptor (key/value alignment from
our existing CompactType alignment code) + state-array layout matching
compactc's (one array slot per ledger field; maps initialized by the §2.1
constructor op triple).

**E2 — transcript op emission (gather-side programs)** — emit, per
circuit, the exact op programs of ANALYSIS §2.1 into our runtime-driver
artifacts (the direct route's equivalent of compactc's `contract/index.js`
gather functions): read = `Dup;Idx(field);Idx(key-as-value);Popeq{cached:false}`,
member = `Dup;Idx(field);Push(key);Member;Popeq{cached:true}`,
insert = `Idx{pushPath};Push;Push;Ins;Ins(cached)`. Key-as-VALUE path
encoding requires the disclosed key's AlignedValue; stack keys (`tag:'stack'`)
were NOT observed for these minimal contracts (if a future surface emits
one, capture it before shipping — open point in EVIDENCE-M2 §4).
**Mandatory lowering rule (from the C3 capture): absent-key lookup ABORTS
the gather in the official stack (`expected a cell, received null`; no
default-value path; `StateMap` cannot hold null values) — our emitter must
member-guard possibly-absent reads exactly like election/private-bid do,
or replicate the same fail-closed abort semantics.** Note also the gas
convention: full guarded-insert transcript replay needs a multiple of the
gather's own gasCost (Run A s3: >1x, OK at 10x).

**E3 — IR public-input wiring** — under the existing Lane S
transcript-binding model (`direct_zkir_emit.ml:4135-4141`), wire the
transcript outputs as public inputs in the exact order the preimage's
`public_transcript_outputs` will carry them (popeq results, in op order;
`construct.rs:549-554`), keys as public inputs via the `Idx` path
field-reprs, and `num_inputs`/`pi_skip` counts per compactc's C1 reference
IR (29-instruction get; EVIDENCE-M2 §2.3 + Run A ir-diffs). Fix the two
known emission bugs while there (per-generation output wires for unrolled
inserts; DATA-valued map lowering — already prescribed for codex,
EVIDENCE-M1 §4).

**E4 — proof-adapter transcript builder**
(`src/midnight_audit/proof_adapter/src/lib.rs:850-852`; correction per
LANES.md: no OCaml preimage mirror exists — the OCaml side of E4 is
replay-bundle fields in `replay_file.ml`, the preimage serializer itself is
the Rust adapter + the JS gather side):
extend the preimage constructor from empty/hashed transcripts to full op
lists: `public_transcript_inputs` = field_repr encodings per the §2.2
opcode table (Popeq 0x0c/0x0d + result, Push 0x10/0x11 + value, Member
0x18, Dup 0x30|n, Idx 0x50–0x80|(len-1) + path entries, Ins 0x90|n/0xa0|n),
`public_transcript_outputs` = claimed results. Then /check+/prove bodies
via the existing createCheckPayload/createProvingPayload-compatible
serialization (the Rust adapter already emits the tagged tuple; ir20-compat
task 4).

**E5 — replay bundles + goldens** — positive replay JSONs for the map
surfaces (today only `replay.malformed.json` exists), golden transcripts +
IR for C1/C2/C3-analogues pinned in `test/golden/midnight/` with sha256s,
and golden tests asserting our emitted op programs equal compactc's
captured ones (the M2 artifacts under `SCRATCH/.../analysis/` are the
pinning source; copy the load-bearing ones into the dossier/goldens at
implementation time — the controller commits, this spike does not).

**E6 — un-gate maps honestly** — replace the phantom-field gates
(`failure_surface_inventory.ml:556-557`) with real gates keyed on E1–E5
landing: `ir_source_ready` for map lookups flips only when the golden op
programs + positive /check+/prove + (for full official status) a replayed
verify-mode match exist. Keep the duplicate-key boundary policy
(MIDNIGHT-INPUT-004). Diagnostics must state "map read via official
transcript-replay convention, verified against compactc 0.31.1 capture"
— and only claim official status after the user signs off on this
determination (per the WORK-ORDER directive).

**Feature-flag design:** no NON-OFFICIAL stop-gap env var is needed — no
private encoding exists. The gating is our existing promotion machinery
(officialText shape checks, replay bundles, goldens), fail-closed by
default exactly as today. (If the user prefers an explicit
`CABOL_MIDNIGHT_MAP_READS=1` opt-in during rollout, it is a one-line gate
in the same inventory module — recommended for the first landing wave.)

## 3. Soundness argument (anchored)

Chain-enforced re-execution: the verifier pushes its own state
(`semantics.rs:1382-1383` → `context.rs:981-987`), re-runs the exact op
program bound into the proof via `public_inputs()` (`verify.rs:1844-1882`),
`popeq` rejects claimed≠actual (`result_mode.rs:47-59`), absent keys return
Null (`vm.rs:203-212`) and fail cell-claims, effects must match
(`semantics.rs:1401-1406`). Off-chain, /check additionally rejects
internally-inconsistent preimages (EVIDENCE-M2 §0.5). A CABOL emitter that
replicates the op programs inherits precisely this enforcement — the proof
adds zero trust assumptions beyond what scalar reads already carry.

## 4. Breakage matrix (pinned toolchain advances)

| advances | breaks | mitigation |
|---|---|---|
| compactc > 0.31.1 (Compact lang > 0.23) | op-program shapes may change (new ops, flags, cached conventions) | goldens pin current shapes; CI diff vs re-captured reference on any pin bump |
| proof-server / ledger 8.x → 9.x (ZKIR 2.2 retarget, `lode/current-limitations.md` §3) | IR minor/serialization, ProofPreimage versioning, endpoint bodies | our IR-minor flag + serializer tool already abstract this (ir20-compat); re-run the M2 capture harness (scratch scripts are reusable as-is) |
| compact-runtime 0.16.x bump | gather wrapper/context shape (`costModel` field etc.) | gather scripts version-check via checkRuntimeVersion already |
| zkir CLI/npm major | keys/bzkir bytes | byte-identical pinning + cross-implementation checks (ir20-compat pattern) |

The M2 capture harness itself (scratch gather/doctor scripts + Run A
workflow) is the regression tool: re-run on any pin bump and diff.

## 5. What we are NOT claiming

- No full local chain tx was exercised (per WO: proof-server only, local).
  The verify-mode replay controls run the same VM code path the chain runs
  (`runTranscript` = ResultModeVerify binding), but a future preprod
  bulletin-board-style confirmation of one map surface is the final
  official stamp — that is CABOL roadmap work under this verdict, not part
  of the spike.
- The capture records that absent-key reads ABORT client-side with NO
  claimed shape (no popeq result exists; EVIDENCE-M2 §1 s5/s6) — E1/E2 must
  member-guard possibly-absent reads or replicate the same fail-closed abort
  (see the mandatory lowering rule in E2; corrected per
  reviews/final-review.md finding 3).
- Provenance: workflow cells ran on GLM-5.3-Flash (mechanical capture) with
  controller-authored briefs and a GLM-5.3 verification pass before any [W]
  claim entered evidence; controller sections are [C]-marked with
  re-runnable commands.

## 6. Decision requested from the user

1. Accept verdict A′ and authorize the E1–E6 roadmap as regular (non-stop-gap)
   compiler work, first landing wave behind the recommended opt-in flag; or
2. redirect (e.g. prioritize the upstream ledger-v9/ZKIR-2.2 retarget first —
   E-items then land on the new pin with a fresh capture).

Nothing in this dossier requires an upstream contribution or a protocol
fork. Ship/no-ship of map-read promotion remains fail-closed in our gates
either way.

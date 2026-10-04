# CONTROLLER-VERIFY — independent verification of the MRE determination

**Date:** 2026-10-04 · **Verifier:** kimi (controller pane 0:3.1) ·
**Subject:** GLM-5.3 zcode run of RE-PLAN.md — DETERMINATION.md (verdict
A′), ANALYSIS.md, EVIDENCE-M2.md, REPORT.md, plus scratch evidence pack
`SCRATCH/midnight-membership-re-2026-10-04/` (306-file INVENTORY.sha256).
**Review state:** `reviews/final-review.md` verdict **ACCEPT** with four
minor findings; all four confirmed resolved in the committed versions
(1/3/4 reworded; 2 disclosed as citation drift in EVIDENCE-M2 §4 item 0).
DETERMINATION status line flipped DRAFT→FINAL by the controller.

## What I re-ran independently (not trusting the dossier's word)

### 1. compactc capture reproduction — PASS, byte-exact

Re-compiled C1-map-rw from the scratch source with the pinned compiler:

```
build/midnight-tools/compact-0.31.1/compactc \
  SCRATCH/midnight-membership-re-2026-10-04/contracts/C1-map-rw/src/c1_map_rw.compact \
  /tmp/mre-verify-c1/
```

sha256 of all 12 emitted artifacts joined against the pack's
INVENTORY.sha256 rows for `contracts/C1-map-rw/out/**`: **12/12 MATCH** —
compiler/contract-info.json, contract/index.{d.ts,js,js.map},
keys/{insert,read}.{prover,verifier}, zkir/{insert,read}.{zkir,bzkir}.
The captured compactc output GLM's analysis rests on is exactly
reproducible from source.

### 2. C0.read instruction count (final-review finding 1) — PASS

Independent parse of `C0-scalar-control/out/zkir/read.zkir`: top-level
`instructions` array length = **20** (all `op` entries). EVIDENCE-M2 §1
now states 20; no `21 instr` string remains anywhere in the dossier.

### 3. Op-table spot-checks against upstream ledger @ b355195 — PASS, 3/3

- **C2 member-guard row** (op-tables.json): `dup{n:0}`, `idx{cached:false,
  pushPath:false, path:[field 0]}`, `push` (Bytes<32> key cell), literal
  `'member'`, `popeq{cached:true, result:undefined}`. Upstream
  `onchain-vm/src/ops.rs`: `Op::Member` (line 160), `(member) => Op::Member`
  (238), byte encoding `0x18` (437); `popeqc` macro emits
  `Popeq{cached:true}` (227). Row matches.
- **C1 read row**: `dup` → `idx` (ledger field 0) → `idx` (map key arg)
  → `popeq{cached:false, result:undefined}` — the claimed-value read
  transcript `Dup;Idx{path};Popeq{claimed}` from EVIDENCE-M1. `Op::Dup`/
  `Op::Idx`/`Op::Popeq` definitions at ops.rs:164/178/114 match the
  recorded parameter shapes.
- **Replay enforcement point**: `onchain-vm/src/result_mode.rs` —
  `ResultModeVerify::process_read` returns
  `Err(OnchainProgramError::ReadMismatch{expected, actual})` when
  `expected != actual` (verified verbatim in the cited 47-59 region).
  The soundness load-bearing claim of the whole spike holds: on-chain
  re-execution rejects a wrong claimed map read.

### 4. No-private-encoding rule citation (finding 2) — PASS

`lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md`: the sentence "CABOL must not invent
a private map proof contract and call it official" spans lines 1636-1637
exactly as the reviewer stated. Historical 1472-1479 citations in
WORK-ORDER/RE-PLAN/EVIDENCE-M1 left as-is with the drift disclosed in
EVIDENCE-M2 §4 item 0 — acceptable per the reviewer's own alternative
("or add 'now at 1636-1637' notes").

## Guardrail audit — PASS

- `git log --oneline -5`: no GLM-authored commits (GLM was scratch/dossier
  only); recent history is gap-closure lane work.
- `git status --porcelain`: modifications confined to this dossier's
  files; zero `src/`, `test/`, or toolchain changes from the spike.
- No `.git/MERGE_HEAD` at verification time.
- No new preprod/testnet submission claims: DETERMINATION references
  preprod only as the historical fact that scalar reads already run
  there officially, and defers "full official status" confirmation to
  future roadmap work (§line 156). Proof-server interaction was local
  docker :6300 only (final-review §6).

## Soundness tripwire — NOT TRIGGERED

Nothing in M2 contradicts the NO-ALARM verdict: the absent-key capture
shows fail-closed abort (`expected a cell, received null`, no default
path), member-lie is caught in-circuit by assert/cond_select, and the
verifier-side `ReadMismatch` check is confirmed present upstream.

## Verdict

**The dossier is FINAL and the determination A′ is verified
reproducible.** Recommendation: **ship the determination** — i.e. accept
verdict A′ (official-capable via emission-only work, no upstream patch,
no private encoding) and authorize an implementation work order for the
E1-E6 emission roadmap in `src/midnight/` (map-typed exec cells, map op
programs + public-input wiring, transcript-bearing preimages in the proof
adapter), sequenced against codex's in-flight
`lode/MIDNIGHT-PRODUCT-WORKFLOW-PLAN.md` worktrees since E-items touch
adjacent glue. The E1-E6 spec, op tables, and negative controls in this
dossier are the implementation contract. Ship/no-ship of map-read
promotion stays fail-closed in gates until that work lands and passes
the same class of verification performed here.

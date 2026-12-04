# WORK ORDER — Lane K: IR-2.0 compatibility & keys (compactc-free pipeline, gate G0/G1)

**Date:** 2026-09-30 · **Implementor:** mus · **Controller:** kimi (architecture + supervision)
**Plan of record:** `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` v2, §"Lane K" (lines ~130-155), gates **G0**/**G1**.
**Analysis dossier (read first):** `lode/critical-review/midnight-direct-deploy-analysis-2026-09-30/`
— especially `C-protocol-path.md` (version gates) and `probe-ir-version.{mjs,log}` (recorded probe method).
**Context:** Preprod spike done (`../midnight-testnet-deploy-2026-09-30/`, all 6 AC GREEN) — the
managed route works; this lane starts removing compactc from it.

## Mission

Prove that CABOL's direct-ZKIR backend can emit **IR 2.0** artifacts that the
**deployed** tooling line (proof-server 8.0.3, zkir-v2 npm semantics) accepts,
and produce the midnight-js-consumable binary layout (`zkir/` + `keys/`)
**without compactc**. This lane unlocks everything else in the plan.

The recorded landmine: `src/midnight/direct_zkir_emit.ml:11906-11907` hardcodes
IR `{major:2, minor:1}`; proof-server 8.0.3 (deployed) accepts only IR 2.0
(inferred from changelog + compactc's minor:0 emission — **you prove it here**).
The zkir VM has version-conditional arms (`cond_select`, `constrain_bits`,
`pi_skip`; `nr_pow2range_cols` 1 vs 4) and CABOL's op inventory includes the
first two — so step 3 is a **verification**, not an assumption.

## Tasks

1. **Flag-guarded IR-minor flip.** Add an env flag following the existing
   `CABOL_MIDNIGHT_*` convention (see `src/midnight/backend.ml:37-61`),
   e.g. `CABOL_MIDNIGHT_IR_MINOR=0`, default unchanged (2.1 — the audit line
   keeps current behavior until the comparison story exists). The ONLY source
   file you may touch is `src/midnight/direct_zkir_emit.ml` (+ the flag read
   in `src/midnight/backend.ml` if plumbing requires). Keep it minimal.
2. **Regenerate at minor:0, dual zkir binaries.** Regenerate the
   bulletin-board and `pure_hash_commitment` candidates with the flag on.
   Run the official tool steps (mock-compile/compile/keys) with BOTH:
   (a) our b355195-built zkir binary (locate it; the upstream source tree is
   `implementer/midnight-r4/upstream/ledger/`, rev b355195 — record the binary
   path you find), and (b) compactc 0.31.1's bundled binary
   `build/midnight-tools/compact-0.31.1/zkir` (ledger-8.0.2-built — producer of
   the keys the deployed 8.0.3 provably accepts). Digest-compare outputs
   (sha256, recorded). If they differ, prefer the bundled binary for
   deployment artifacts. No source build unless both fail.
3. **V0 op-set semantics check.** Per circuit, compare VM behavior
   minor:0 vs minor:1 — trace/constraint comparison; watch `cond_select`,
   `constrain_bits`, `pi_skip` arms specifically (`ir_vm.rs:607-635,864-866`
   in the upstream tree). Required outcome: identical logical behavior for our
   12-op inventory (`assert, cond_select, constrain_bits, copy,
   declare_pub_input, less_than, load_imm, not, output, persistent_hash,
   pi_skip, test_eq`). If a delta bites, STOP and report — do not route around.
4. **Live acceptance probes against proof-server 8.0.3** (local docker
   container `midnightntwrk/proof-server:8.0.3`; it was removed at spike
   closeout — recreate it; stop+remove again at the end):
   (a) `POST /check` with a replay preimage + the minor-0 IR;
   (b) `POST /prove` for the `commit` circuit (the only circuit with an
   existing replay bundle — locate it, record the path; say so in evidence)
   regenerated at minor:0. `/prove` is the only probe exercising **prover-key**
   acceptance; `/check` sees only the IR. Record both HTTP responses verbatim
   in the dossier.
5. **Binary layout emission.** Emit the midnight-js-consumable layout directly
   from the backend: `zkir/<circuit>.bzkir` + `keys/<circuit>.{prover,verifier}`
   (mirroring compact-out's layout; no executor needed — that is Lane D's
   shim's input).
6. **Dossier:** write `EVIDENCE.md` in this directory: per-task results, all
   digests, both probe responses verbatim, the exact binary paths used, and an
   explicit G0/G1 verdict table against the plan's gate criteria.

## Acceptance (gates G0 + G1, quoted from the plan)

- **G0:** minor-0 bulletin + commit circuits compile under both zkir binaries;
  proof-server 8.0.3 `/check` **and** `/prove` accept; op-set behavior
  identical under V0.
- **G1:** direct IR-2.0 artifacts (zkir/bzkir/prover/verifier) digest-recorded
  for bulletin board + commit, official-tool-validated, in `zkir/`+`keys/`
  layout.

## Boundaries

- Scratch/build output under `build/midnight-direct/` (untracked) only.
- Source changes: ONLY `src/midnight/direct_zkir_emit.ml` (+ flag read in
  `src/midnight/backend.ml` if needed). Never touch: `examples/**/*.uplc`,
  `corpus-idiomatic/`, `CLAUDE.md`, other `src/**`, `migration-ledger.json`,
  other campaigns' dossiers (`lode/critical-review/blaster-completion-2026-09-30/`,
  `lode/critical-review/defect-remediation-r1/`, …).
- **No git commits** — controller commits your dossier after review.
- Load discipline: heavyweight builds `dune build -j 1`; check
  `sysctl -n vm.loadavg` before kicking off anything heavy; hold if 5-min
  avg > 40.
- Keep the existing test suite green: run the midnight golden tests you touch
  (`dune build -j 1` then the relevant test targets) before reporting.
- Secrets stay in `build/`; none are expected here.

## Report

Stop and report when G0+G1 are GREEN (or on a hard blocker — especially any
op-set delta in task 3 or a `/prove` rejection in task 4b). Your report lists:
verdict per task, digest table, probe responses, artifact paths, and anything
the controller must know before dispatching Lane D (deploy shim).

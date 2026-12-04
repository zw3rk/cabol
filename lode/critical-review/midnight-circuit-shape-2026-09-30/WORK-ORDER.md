# WORK ORDER — Lane S: direct-backend circuit-shape conformance (unblocks G4)

**Date:** 2026-09-30 · **Implementor:** mus · **Controller:** kimi (architecture + supervision)
**Trigger:** Lane P STOP finding — G1 bboard key material is unprovable by
proof-server 8.0.3. **Read first:**
`lode/critical-review/midnight-direct-proving-2026-09-30/EVIDENCE.md` §2
(bisection matrix + root cause), §5 (follow-up order). Repro payloads:
`build/midnight-direct/proving/repro/` (12 files, preserved off /tmp).
**Also read:** Lane K dossier §3 (op inventory) and Lane R SCHEMA §3
(the emitter's program model you may need to mirror in ZKIR space).

## The problem (measured)

For the same `post_message` circuit: CABOL direct-ZKIR emits
`num_inputs` **6**, 43 instructions, `copy`/`not`/`output`-based, zero
`public_input`/`private_input`, 4 `declare_pub_input`. compactc 0.31.1
emits `num_inputs` **3**, 81 instructions, `public_input`×1 +
`private_input`×2, 45 `declare_pub_input`. Proof-server 8.0.3 parses our
IR (no version error) but 400s `/check` with a valid Lane E preimage —
it cannot bind preimages to our shape. The pure `commit` circuit works
(proven in Lane K); the deficiency is specific to how ledger-interacting
circuits declare and consume inputs.

The layout-source texts are
`build/midnight-direct/minor0/bboard/direct-zkir/official-text/*.ir-source-v2.zkir`
(Lane P warning: `minor0/bboard/zkir/*.zkir` are compactc-comparison
copies, byte-identical to compactc's — do not confuse them).

## Tasks

1. **Instruction-level diff** of our `post_message`/`clear_message` IR
   vs compactc's (compact-out-ref `zkir/*.zkir` texts). Tabulate:
   num_inputs basis, input-binding instructions, per-op-inventory
   histogram, communications-commitment handling.
2. **Binding requirements from source.** From the pinned upstream tree
   (`implementer/midnight-r4/upstream/ledger/`) and/or the proof-server's
   observable behavior: what exactly must a circuit contain for `/check`
   to bind a preimage (the roles of `public_input`/`private_input`
   vs `declare_pub_input`, num_inputs semantics, expected input order)?
   Answer with file:line citations, not folklore.
3. **Emitter reshape** in `src/midnight/direct_zkir_emit.ml` (this lane
   MAY modify it beyond the Lane K flag; keep `CABOL_MIDNIGHT_IR_MINOR`
   working). Goal is NOT byte-parity with compactc — it is a circuit the
   8.0.3 prover binds and proves, with semantics preserved (the
   exec-IR↔ZKIR shared-AST lock must survive: Lane R's cross-check test
   must stay green). If two shapes are plausible, pick the one closer to
   compactc's proven shape; document why.
4. **Regenerate + re-prove (per-circuit, this time):** bboard
   `post_message` AND `clear_message` at minor:0 → keys via bundled zkir
   CLI → bzkir via `jsonIrToBinary` → `/check` (Lane E preimages from
   the conformance cases) AND `/prove` against a fresh local 8.0.3
   container. Both must 200 (check: zero failed instructions; prove:
   `midnight:proof-versioned:` payload). Record digests + responses
   verbatim. Also re-run `commit` to confirm no regression.
5. **Goldens + suite:** if `.zkir` texts change, midnight golden files
   update (allowed this lane). `dune build -j 1` + midnight targets
   green (known pre-existing test-31 600s timeout excepted).
6. **Dossier:** `EVIDENCE.md` here: the diff tables, the binding-rules
   answer with citations, the reshape description, per-circuit probe
   evidence, digest tables, suite state.

## Acceptance (G1-revised, per-circuit — the tightened wording)

- `/check` 200 + zero failed instructions AND `/prove` 200 + versioned
  proof, **recorded separately for `post_message`, `clear_message`, and
  `commit`** — no circuit may be green-by-assumption.
- Lane R cross-check + full midnight goldens green.
- New layout under `build/midnight-direct/layout-v2/` with SHA256SUMS.

## Boundaries

- May touch: `src/midnight/direct_zkir_emit.ml`, `src/midnight/backend.ml`
  (only if the reshape needs plumbing), midnight golden files under
  `test/golden/midnight/`, `test/test_midnight.ml` (additive).
  Never: other `src/**`, `examples/**/*.uplc`, `corpus-idiomatic/`,
  `CLAUDE.md`, `migration-ledger.json`, other campaigns' dossiers.
- Scratch `build/midnight-direct/shape/`; **no git commits**; docker
  cleanup; loadavg discipline (host is shared, hold heavy steps > 40).

## Report

Stop and report on acceptance, or on a shaping fork with real tradeoffs
(e.g. conformance requires changing what the exec-IR assumes — that's
architectural; surface it, don't decide it alone).

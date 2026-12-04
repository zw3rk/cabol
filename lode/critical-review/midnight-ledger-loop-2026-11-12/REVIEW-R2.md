# Independent Senior Review — Stateful R7 Ledger-Effect `PERFORM` Loop Contract (Round 2)

- **Reviewer**: GPT-6 Astra (`codex exec -m gpt-6-astra -s read-only`)
- **Commit Reviewed**: `723c2acbba85c439d746434e64d3ccaab3652b7f` (`c2c0f558b5..723c2acbba`, cumulative `3ef080a659..723c2acbba`)
- **Branch**: `midnight/ledger-loop-20261112`

---

**Verdict: REVISE**

Independent reviewer: **GPT-6 Astra**. Reviewed Round 2 `c2c0f558b5..723c2acbba`, with cumulative context `3ef080a659..723c2acbba`. No new contract defect was demonstrated; two requested regression guarantees remain incomplete.

| R1 finding | Verification |
|---|---|
| **#1 — Behavioral convergence** | **Partially resolved.** The new tests verify lowered-IR behavior, but do not execute emitted exec-IR through the production executor. |
| **#2 — Map generations, bindings, duplicates, versions** | **Partially resolved.** Generation wires, shared map-cell identity, successive values, and duplicate-key schema validation are covered. Both entry points have candidate and serialization tests for all three versions. Emitted key bindings remain insufficiently checked. |
| **#3 — Provability wording** | **Resolved.** Both documents distinguish candidate readiness from native proving and an on-chain demonstration. |

**Remaining findings**

1. **[P2] Production execution remains untested.**  
   [test_midnight_ledger_loop.ml:722](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/test/test_midnight_ledger_loop.ml:722) implements a test-local interpreter over `Midnight_ir.body`. It bypasses emitted wire generations, exec-IR guards, and production ledger operations. Downstream emission errors can therefore leave these value tests passing. Run the requested scenarios through the production executor and assert resulting scalar/map state. The existing [R7 convergence driver](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/test/test_midnight.ml:69614) provides an integration pattern. Missing runtime dependencies are a verification limit, not equivalent execution evidence.

2. **[P2] Equal map key wires do not establish correct bindings.**  
   [test_midnight_ledger_loop.ml:1191](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/test/test_midnight_ledger_loop.ml:1191) checks only that both inserts use the same `keyWire`. Both could reference the same incorrect wire and pass. The subsequent resolver checks values `1` and `2`, but never traces either key to the `ACCOUNT-KEY` public input. Add that assertion or verify the emitted bindings through production execution.

The manually constructed proof-output JSON establishes schema and duplicate-key policy coverage; it is not execution evidence.

**Checks and limits**

- Existing executable, sequentially with `-no-output-file -no-cache-filename`, selecting tests **0 and 8–14**: **8 passed**, 9 skipped, **2.15 seconds**.
- Selecting tests **1–5 and 7** under `timeout --kill-after=5s 180`: v2.1 and v2.0 candidate tests completed successfully; the run then timed out (**exit 124**). Remaining selected checks are inconclusive.
- `git diff --check c2c0f558b5..723c2acbba`: passed.
- No fresh build, file-writing tests, native proof, or on-chain execution. Working tree unchanged.

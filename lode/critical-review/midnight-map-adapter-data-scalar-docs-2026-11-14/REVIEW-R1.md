The OCaml suite is still running (heavy lifecycle cases); I'll finish the report when it completes.

# Independent review: Midnight commits `48f878d752..HEAD`

**Reviewer:** Claude Fable (model `claude-opus-5-5`)
**Branch:** `midnight/rebased-uplc-20261110`, HEAD `b243f8aaad`
**Scope:** `e88473686a`, `323f2edbab`, `b243f8aaad`

## Verdict: **ACCEPT**

I found no blocking defects. Every fail-closed claim holds, though for some cases a different layer than the one the docs name does the refusing (D1). Nothing weakens the `MAP-READ-JS` validation. The digests reproduce exactly from repository bytes. The full `test_midnight` suite has 2 failures. Both come from a subtract-policy change that is older than this range (details below), and neither is caused by these commits.

## Findings by slice

### `e88473686a`: Rust proof adapter

**What I verified:**
- **Registry order and contents.** `enrolled_map_boundaries()` returns 4 rows in this order: `insert_and_read` (index 0), `read_balance` (1), `update_balance` (2), `update_registry` (3). The two `MAP-READ-JS` rows are byte-for-byte unchanged in the diff.
- **`update_balance`:** profile `c1-bytes32-uint64-v1`, ops `insert5`, return `[]`, widths 32/8.
- **`update_registry`:** profile `c1-bytes32-field-v1`, ops `insert5`, return `[]`, widths 32/32.
- **Digests.** I recomputed all 16 new digests independently and every one matches:
  - source, ABI and exec for both rows are the SHA-256 of the golden files;
  - the layout digests are `sha256("0:balances:d2;")` = `4d3cfeb9…` and `sha256("0:registry:d2;")` = `795a3ab6…`;
  - the `update_balance` bzkir digest is `sha256(zkir.update_balance.bzkir.golden)` = `3bae38a3…`; the `minor1` file is correctly not enrolled;
  - all 7 placeholders equal `sha256("cabol-midnight-map-adapter:v1:pending-controller-certificate-digest:<contract>:<circuit>:<slot>")`, with `<slot>` one of `bzkir`, `zkir-text`, `prover-key`, `verifier-key`. They are deterministic, and they fail closed because no real artifact can match a label hash.
- **Row coherence.** `assert_enrollment_row_complete` now checks that widths match the profile (`c1-bytes32-uint64-v1` ↔ 32/8, `c1-bytes32-field-v1` ↔ 32/32) and that ops match the return type (`read4`/`insert5-read4` ↔ `Uint<64>`, `insert5` ↔ `[]`). Lookup is by exact triple, so swapped profiles fail with `map-enrollment-missing`.
- **Shape binding.** `check_circuit_shape_binding` keeps `check_c1_public_shape` for the read circuits. Inserts bind through `check_insert_segment`: `idx{pushPath,!cached}`, `push{!storage}`, `push{storage}`, `ins{!cached,n=1}`, `ins{cached,n=1}`. That is the 0x70/0x10/0x11/0x91/0xA1 sequence. A 5-op program never passes as `insert_and_read` (tested).
- **Typed programs and replay.** The typed programs are compared exactly against the code-owned rows. Replay runs the insert, then an adapter-built read-back in verify mode against the post-state. A lying read-back is rejected with `map-replay-failed` (tested).
- **Claim binding.** Inserts require empty `public_transcript_outputs`. The return boundary requires `returnValuePresent=false`, `returnType="[]"`, and a byte length that is absent or 0. `proof_return_bytes` rejects a claim on a `[]` row.
- **Stage order** in `prove_map_and_verify`: lookup → shape → artifacts → typed programs → claim binding → replay. This is unchanged in kind.
- **ABI ordering.** The golden ABI has `payload: Field` as argument 0 and `account_key: Bytes<32>` as argument 1. The adapter takes arguments by name and never builds a positional argument vector. Binding goes through the transcript inputs (the key push and the value push), so no ordering bug is possible here.

**Non-blocking findings:**
- **R1 (docs).** The module docs say `<slot>` but never name the four slot labels. The "reproducible by recomputing" claim needs those spellings. List them, or add a unit test that recomputes the placeholders.
- **R2 (tests).** No test ties the golden-derived digests to the golden files. If a golden is regenerated, the runtime fails closed silently instead of a unit test going red.
- **R3 (accuracy).** The comment on `check_call_arguments` says "unknown extras stay ignored as before". In fact, a *malformed* `payload` or `insertValue` on the read circuits is now rejected with `map-callargs-malformed`; before, it was ignored. This is stricter, not weaker, but the comment and the "byte-identical parsing" line in the commit message are slightly off.
- **R4 (pending risk).** The Field value is encoded with an `AlignmentAtom::Bytes{32}` alignment. That matches CABOL's bytes-only `transcript_repr` vocabulary. Whether the real SDK `/check` preimage agrees will only be settled by the pending certificate run. Until then the row fails closed, so this is a note, not a defect.

### `323f2edbab`: scalar `USAGE DATA` (`Field`) lowering

**What I verified:**
- The DATA public input now gets `[32]` slots only when `field_public_input_native_only` holds. That requires every consumer to be a native receiver: identity, conditional, branch return or branch reject, direct return with declared `returnType = "Field"`, disclosed ledger write, branch-selected disclosed write, `==`/`<>`, `includes` needle, disclosed map insert, or a recursive working reference/assign. Otherwise the input is blocked with `official-irsource-data-boundary-semantics-not-lowered`, or gets no slots when it feeds a constructor extraction.
- `returnType` is a required `wire.return` payload key (`direct_zkir_encoder_input.ml:70`). The new `wire_return_declared_field_type` predicate therefore cannot silently drop legitimate `COMPUTATIONAL-X` returns.

**Soundness probes.** I ran these through a throwaway executable on the real `parse → lower_program → render_official_text` route, then deleted it.

| Probe | Result |
| --- | --- |
| Disclosed DATA → DATA ledger, direct / via working copy / via `IDENTITY` | Ready, no blockers, 1 input |
| Undisclosed DATA → ledger | Frontend `MIDNIGHT-DISCLOSURE-001` |
| DATA → `PIC 9(18)` working/ledger; `IDENTITY(DATA)` → Uint | Frontend `MIDNIGHT-TYPE-002` / `MIDNIGHT-TYPE-001` |
| `IDENTITY(DATA)` → `data-constr-tag` | Blocked with `official-irsource-data-constr-semantics-not-lowered` (`lower_data_constr_call_instruction` always adds it) |
| `DATA + DATA`, `IDENTITY(DATA) + DATA`, `DATA > DATA`, `IDENTITY(DATA) > DATA` | No candidate circuit; the plan rejects with `unsupported-binary-numeric-operand-type`. The emitter's binary-op arithmetic is Uint-only anyway |
| Uint widening `PIC 9(3)` → `PIC 9(18)`, literal `MOVE 5` (regression check for the new type-mismatch blockers) | Unchanged: ready / pure-gate only |

I found no way to bypass the gate.

**Non-blocking findings:**
- **O1 (gate depth).** The DATA receiver gate only checks the first hop for leaf receivers (identity, conditional, equality); outputs of those are not rechecked. Arithmetic, ordering, constructor extraction, cross-type and undisclosed cases still fail closed, but through the plan, the frontend and the Uint-only binary-op lowering. This mirrors the existing `COMPUTATIONAL-X` structure. It is fine, just worth knowing for later changes.
- **O2 (undocumented scope).** Beyond the documented list, DATA is now also admitted as an `includes` needle on `Vector<Field>`, in branch-selected disclosed ledger writes, and in branch-return-reject. All of these are equality- or copy-based and consistent with the rest, but none has a DATA-specific test.
- **O3 (new blockers).** `official-irsource-assign-type-mismatch` and `official-irsource-return-type-mismatch` apply to *all* wires, not just DATA. I found no regressions from this (probes plus the full suite), but the docs don't mention it.

### `b243f8aaad`: docs and status sync

**What I verified:** 38 named identifiers exist at HEAD. They include:
- the CLI flags (`--ir-major`, `--zkir-version`, `--ledger-version`, `--profile`, `--json`, `cabol check`);
- all 7 env vars and aliases;
- the functions `resolve_version_selection`, `version_selection_of_env_exn`, `v3_canonical_imm`, `serialize_json_text` and `zkir_v3_type`, plus the `midnight:ir-source[v3-generic]:` envelope tag;
- the version defaults `2.1.0` / `8.0.3`, IR minor 1 on v2 and 0 on v3, and the `9.1.0.1` pin;
- the fixture, example and golden paths, `test_midnight_map_insert_positive_bundle` and its label;
- `CABOL_MIDNIGHT_MAP_READS` and `official-duplicate-output-wire`;
- the stated absences (no `src/midnight/main.ml`, no `src/midnight/loop_unroll.ml`).

The "4 enrolled rows" description matches `map_registry.rs` exactly.

**Non-blocking findings:**
- **D1 (precision).** The docs attribute fail-closed arithmetic/ordering and cross-type behaviour to the two `official-irsource-*` codes. A source author actually hits `unsupported-binary-numeric-operand-type` (plan) or `MIDNIGHT-TYPE-001/002` (frontend). The emitter codes only defend against IR-level inputs.
- **D2.** USAGE calls `official_external_contract.ml` "the single authority". But `CABOL_MIDNIGHT_IR_MINOR` is read in `direct_zkir_emit.ml` (`ir_minor_version_env_var`) and in `src/cabol.ml`, not there.
- **D3.** The O2 and O3 scope items are not documented.
- **D4.** The v3/Ledger-v9 USAGE section goes beyond the commit's stated scope. It is accurate.

## Verification evidence reviewed

- `git show` of all three commits, plus the surrounding code in `direct_zkir_emit.ml` (gates, receivers, binary-op, data-constr, assign/return lowering), `transcript_repr.ml`, `map_adapter.rs`, `map_request.rs` and `map_registry.rs`.
- `shasum -a 256` over the `map_insert_abi` and `map_data_insert` goldens, the layout freeze strings and the placeholder labels; ABI argument order read from the golden JSON.
- `make test-midnight-proof-adapter`: **106 lib + 2 binary tests passed**, 0 warnings.
- `dune build -j 1 test/test_midnight.exe`, then `test_midnight.exe -runner sequential`: **783 run, 781 pass, 2 fail** (1470 s, host load around 38). The 2 failures:
  - `R7 guard-range:3:GR subtract refused` (`test/test_midnight.ml:71613`);
  - `official irsource blocks wide guarded uint decrement` (`test/test_midnight.ml:29830`).

  Both expect the `…uint-arithmetic-range-policy-not-pinned:subtract` blocker, which the checked-Uint64 subtract from `fa077ac6e2` (2026-10-15, an ancestor of `48f878d752`) no longer emits. The reviewed diff touches neither test nor any subtract code. I attributed them by diff and probe analysis; I did not build the base commit to confirm empirically. They belong in the existing backlog as pre-existing assertion drift.
- 18 source-level probes, archived at `/private/tmp/fable-review-20261114/probe.ml`. The probe directory was removed from the worktree.

I made no changes to the repo. `lode/critical-review/midnight-map-adapter-data-scalar-docs-2026-11-14/REVIEW-R1.md` was already present and empty; I left it untouched.

Those two notifications were just my background waiters exiting. Their results are already in the review above, and the verdict stands: **ACCEPT**.

- **Rust proof adapter:** all 108 tests pass (106 library, 2 binary).
- **OCaml `test_midnight` suite:** 781 of 783 tests pass. The 2 failures (`GR subtract refused` and `blocks wide guarded uint decrement`) both expect a subtract refusal that commit `fa077ac6e2` removed on 2026-10-15, before this review range. The reviewed commits touch neither those tests nor any subtract code. I traced that by reading the diff and probing; I didn't build the base commit to confirm it.

No background jobs are still running.

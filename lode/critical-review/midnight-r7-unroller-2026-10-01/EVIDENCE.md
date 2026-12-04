# EVIDENCE — R7 unroller investigation (CURRENT-LIMITATIONS §6)

**Date:** 2026-10-01 · **Implementor:** mus · **Controller:** kimi · **No commits**
(work order: `WORK-ORDER.md` in this directory).

## 1. Verdict

Two independent defects inside `src/midnight`, both fixed. The shared
CPS/wire upstream and the loop unroller are **exonerated** (STOP condition
not triggered — details in §2).

| # | Layer | Defect | Fix |
|---|-------|--------|-----|
| D1 | `src/midnight/direct_zkir_plan.ml` | Expression identity = type + compact text. The 512 unrolled per-iteration tests are textually identical, so all 512 parents share ONE test child node. | Per-generation identity: expressions mentioning a reassigned name are keyed with the program-point clock (§4). |
| D2 | `src/midnight/exec_ir_emit.ml` | `emitted_exprs` reuses an already-emitted row whenever `skipped_row_is_pure` holds. Purity ≠ value stability: a `reference` to a reassigned wire reuses the stale first sample. | Stability-based reuse: re-encountered rows re-emit into fresh wires when an assign to a direct input falls in `[emission_op, current_op)`; freshness propagates to consumers (§5). |

Both fixes are zero-churn by construction outside reassigned-name circuits:
D1 appends an empty suffix when no reassigned name is mentioned; D2 fires
only on cross-assign re-encounters. Suite result: only 4 exec goldens
change (the 3 dynamic families + 1 second miscompile, §6); all plan
projections and every other family are byte-identical.

Separate finding (§11, new follow-up R7-FOLLOWUP-2): compactc 0.31.1
rejects the emitted R7 `.compact` on range-inference grounds, so no
official-route ZKIR execution exists for these families — pre-existing,
orthogonal (bytes identical pre/post fix), and out of scope here. ZKIR
side is blocked, not miscompiled.

## 2. Root cause (file:line)

### Lane E's trace, verified

Lane E (`midnight-direct-executor-2026-09-30` EVIDENCE §5) traced
`r7_dyn_varying [9,1,5]` to values: body step 10 samples `idx` (still its
constant 0; the `FROM start` assign is step 12); step 14 tests `(0 >
limit)`; step 15 negates it into the loop-invariant `wire-3091`; all 512
iterations gate on that invariant; the counter marches 0→512 and
`PERFORM-UNROLL-LIMIT` always fires. Re-verified step-for-step against
`test/golden/midnight/r7_dyn_varying/contract.midnight-exec.json.golden`
at HEAD: steps 10/14/15 are exactly as reported, and every iteration's
active flag ANDs against `wire-3091`.

### Handoff question: unroller shape (a) or Lane R interleave (b)?

**Neither, as framed — the unroller output is correct on both sides; the
defects are downstream of it:**

- **Midnight_ir op order is correct.** In the R7 probe plan
  (`build/midnight-direct/r7/probe/contract.direct-zkir-plan.json`),
  op 4 is `assign idx` (FROM init) and op 5 is the first test use.
  Per-iteration tests exist as distinct roots (`expr-0005`,
  `expr-0009`, … each re-testing `!(idx > limit_value)`).
- **The Compact backend's unroll SHAPE is correct** (SSA versions
  `idx__1` … `idx__513`, per-iteration re-tests, FROM-init first, the
  guard `assert(false, "PERFORM-UNROLL-LIMIT…")` at line 2064–2065) —
  **but compactc 0.31.1 rejects the file** on range-inference grounds
  (CORRECTION added during §11 work: `Uint<64> + Uint<64>` infers
  `Uint<0..2^65-1>`, failing the emitted `: Uint<64>` ascriptions).
  The rejection is pre-existing and orthogonal to this bug: fresh
  post-fix `.compact` is byte-identical to the pre-fix probe
  (`cmp` clean; probe written 09:30, fix landed 12:25 — §11).
- The upstream is therefore exonerated **structurally** (two
  independent lowerings agree on shape/order), not executionally —
  no official-tooling execution of our bytes exists (§11). No STOP:
  both defects are in `src/midnight`, found by direct tracing with
  file:line evidence, and the fixes demonstrably converge (§8).

### D1: plan child-edge sharing

`expression_id` (`src/midnight/direct_zkir_plan.ml:2327`; pre-fix `:2277`)
keys by `expression_key` (`:1832`) = `type ^ "\031" ^ compact`. The test
subterm `!(idx > limit_value)` is textually identical in all 512
active-flag parents, so all 512 share ONE child id: verified,
`expr-0005` children = `[expr-2059, expr-2060]` and `expr-0009` children =
`[expr-2062, expr-2060]` — `expr-2060` shared. Children register at the
post-walk fixpoint (`expression_rows`, `:3014`), so all generations
collapse to the first-registered node. The single node flows 1:1 into one
draft wire + instruction (`direct_zkir_draft.ml:203` `build_wire_data`,
`:235` `expression_instruction_json`), one wire-program row, one exec row —
emitted once, inside op 4's closure, reading the pre-FROM sample. That is
the stale sample AND the single invariant test.

### D2: exec once-globally reuse

`emit_eval_closure` (`src/midnight/exec_ir_emit.ml:928`; pre-fix `:872`)
emits each row once globally (`emitted_exprs`) and `skipped_row_is_pure`
(`:808`) treats a `reference` to any non-ledger wire as reusable. A
reference to a reassigned wire is pure but not stable: the step-10 sample
(emitted as the FROM-assign's else-arm) is reused by all 512 test closures.
Same defect class, independent trigger: it fires for ANY shared row across
an assign boundary, including single-assigned wires (see the second
miscompile, §6).

### Corpus survey (fix can be surgical)

Across all 14 golden families' exec-IR, exactly the three R7 dynamic
families reassign a wire (`r7_dyn_varying`: `wire-0004` ×513,
`wire-0005` ×512; `r7_dyn_until`: 1 wire; `r7_dyn_if_defer`: same shape).
No other family has a multi-assigned wire, so generation-keyed identity
cannot churn them.

## 3. Pre-fix behavior (locked)

Via the Lane E interpreter (`run-one.mjs` scratch driver in
`build/midnight-direct/r7/trap/`, driving the untouched
`build/midnight-direct/executor` harness):

| Case | COBOL TEST-BEFORE | Pre-fix |
|------|-------------------|---------|
| varying `[9,1,5]` (zero iter) | `0` | THREW UNROLL-LIMIT |
| varying `[1,1,5]` | `15` | THREW UNROLL-LIMIT |
| until `[0]` (minimal) | `1` | THREW UNTIL-UNROLL-LIMIT |
| until `[5]` | `6` | THREW UNTIL-UNROLL-LIMIT |
| if-defer `[0]` (minimal) | `0` | THREW UNTIL-UNROLL-LIMIT |
| if-defer `[5]` | `5` | THREW UNTIL-UNROLL-LIMIT |
| trap `[1,1,2]` / `[1,2,1]` (§7) | `1` / `2` | `2` / `0` |
| replacing `SEARCH="A"` (§6) | `ZBZBZBZBZBZB` | `ABABABABABAB` |

 UNTIL/id-defer note: with `COUNTER` starting at 0 and a Uint limit, the
strict zero-iteration case (`0 > limit`) is unexpressible; `limit=0` is the
boundary-minimal case (one iteration). TEST-BEFORE is still what is tested:
the test evaluates before each iteration, including the first.

## 4. Fix D1: generation-keyed plan identity

`src/midnight/direct_zkir_plan.ml` (+ `.mli` record/sig updates):

- `expression_context` gains `gen_clock`, `multi_names`, `row_gen`,
  `gen_override`.
- `operation_json` (`:3444`) advances `gen_clock` once per planned
  operation (wrapper around the renamed `operation_json_inner` `:3249`;
  branch recursion passes through the wrapper).
- `expression_key` (`:1832`) appends `"\031g<N>"` iff the compact mentions
  a reassigned name (`expression_identifier_candidates` ∩ `multi_names`,
  precomputed per circuit by `multi_assigned_names` (`:2092`), mirroring
  the `valueWrites` inventory: Assign targets, MapInsert map names,
  HostCall returning names). `N` is the live clock during the walk, the
  row's captured clock (`row_gen`) during node expansion
  (`with_row_generation` `:2999` in
  `expression_rows`/`expression_table_json`).
- Soundness: same key ⟺ same text + same generation ⟺ same values
  (pure expressions; over-splitting from conditional assigns or shadowed
  identifiers is sound — only finer identity). Circuits without
  reassignment produce byte-identical keys.
- Fail-closed: `with_row_generation` verifies the captured key reproduces
  the row's own id (generation mismatch raises, never silently shares);
  `expression_table_json` raises if the fixpoint did not converge.

Effect on R7 varying: 3599 → 7187 plan expressions; the 512 iteration
tests are distinct nodes; remaining sharing is same-op diamonds only
(e.g. the `total` leaf shared ×2 by a conditional's then/else arms —
verified same expansion, same value).

## 5. Fix D2: stability-based exec reuse

`src/midnight/exec_ir_emit.ml` (ctx is module-private; no `.mli` change):

- `circuit_ctx` gains `emitted_at` (instr → op index at first emission),
  `assign_points` (wire → sorted 1-based assigning row positions, from
  `assign_target_wire` + `host_return_wire`), `cur_op` (advanced by
  `expect_row` `:983` in row-consumption order, aligned with
  `assign_points`).
- `row_is_stale` (`:907`): a re-encountered row is stale iff an assign to
  a direct input wire falls in `[emission_op, current_op)`, or any direct
  input was stale-duplicated in this closure (propagation to consumers).
- Stale rows duplicate into fresh wires via the extracted `dup_emitted_row`
  (`:876`; the pre-existing ledger-dup code, verbatim, plus a `~stale`
  flag that records into the new closure-local `subst_stale` table).
  Ledger dups pass `~stale:false`: ledger behavior is bit-identical,
  including the pre-existing no-propagation rule.
- Stable sharing (no intervening assign) still emits once — verified by
  `test_midnight_exec_stable_sharing_unsplit`, which pins rendered-vs-golden
  `#`-wire counts per family.
- `emit_eval_row` takes `~stale_subst` and rewrites dynamically resolved
  conditional arm wires through it (ladder-found, §7). `subst_wire` moved
  above `emit_eval_row`; the only other dynamic lookup (pad-bytes width
  verification) resolves no wires. Ledger arms intentionally keep prior
  behavior (adjacent pre-existing shape, unexercised by goldens).

## 6. Golden changes (4 files)

`CABOL_MIDNIGHT_EXEC_GOLDEN_WRITE=1` refresh; every other family (exec,
ABI, bzkir, compact, IR) and ALL FIVE plan projections are byte-identical.

- `r7_dyn_varying`, `r7_dyn_until`, `r7_dyn_if_defer`
  `contract.midnight-exec.json.golden`: per-iteration tests materialized
  (≈2× rows). Behavior: §8.
- `r7_inspect_replacing/contract.midnight-exec.json.golden` (+17/−4
  lines): **second miscompile fixed.** The `run` circuit returned the
  pre-`INSPECT` text: step 0 sampled `target_text` (wire-0002) for an
  early closure, step 87 assigned the replaced text, and the return
  reused the step-0 sample. The fix emits a fresh post-assign read
  (`wire-0028#1`) for the return. Verified behaviorally (§3 table):
  `SEARCH="A"` now returns `ZBZBZBZBZBZB`. Note `target_text` is
  single-assigned: this is the single-assign cross-boundary shape (Bytes
  initial values are not init-propagated), reachable only via D2 — the
  plan fix alone does not change this file (ladder §7).

## 7. Fix-attribution ladder

Each fix reverted independently (cp-backup under
`build/midnight-direct/r7/ladder/state/`, no stash — shared host with
other agents' stashes present), test binary rebuilt `-j 1`, exec goldens
re-rendered to `ladder/{planonly,execonly}/` and diffed behaviorally
(Lane E interpreter). Working goldens restored from `ladder/both/` after
each state (integrity re-verified by `cmp`).

- **P (plan only):** all three dyn families byte-identical to both-state
  (`cmp` clean) and converging (`[9,1,5]→0`, `[1,1,5]→15` re-verified on
  P bytes); replacing == HEAD bytes (still stale `ABAB…`). The exec fix
  is unobservable on R7 post-plan-split (zero `#` wires in all three dyn
  goldens, verified by grep).
- **E (exec only):** 9/9 §8 matrix green — each fix is independently
  sufficient for R7 exec convergence. E-state emits thousands of fresh
  `#N` wires (per-iteration stale dups) instead of P-state's distinct
  plan nodes: same values, different shape. Replacing returns `ZBZB…`
  (exec fix required: single-assigned shape, untouched by D1).
- **Ladder-found hole (fixed in-lane):** the first E-state run converged
  the zero-cases but returned `0` for `[1,1,5]` — conditional arm wires
  resolve via `expr_by_id` lookup in `emit_eval_row`, bypassing the
  closure `subst` rewrite, so re-emitted conditionals kept stale arms
  (e.g. step 9228's `else` read pre-loop `wire-3088`). Fixed by threading
  `~stale_subst` into `emit_eval_row` and rewriting dynamically resolved
  arm wires through the stale table only (ledger arms keep prior
  behavior exactly). Post-fix E-state is 9/9. Eval-order audit:
  `ordered_expressions` (`direct_zkir_draft.ml`) is DFS post-order, so
  single-pass child-before-parent propagation is sound.
- **New-test authentic failures:** in E-state, all three
  `no cross-generation sharing` tests FAIL (sharing present) while trap,
  stale-dup, and convergence legs PASS; in P-state the mirror holds
  (stale-dup leg would fail — replacing has no `#` wire; verified by
  P==HEAD bytes). The trap-split leg passes under either fix (end-to-end
  shape guard, fails only with neither).
- **B (both):** §8 matrix; R7 group 19/19 green (§10).

## 7b. Suite triage: IrSourceJson NumInputs 7→3 (one assert)

The first full-suite run failed exactly one assert:
`test_midnight_source_inspect_replacing_lowers_to_direct_handoff` —
`officialIrSourceJsonCandidateNumInputs` changed 7 → 3. Bisected to D1
(plan-only state reproduces; HEAD passes).

Mechanism: the test's circuit assigns `text_data` twice (MOVE, INSPECT).
At HEAD one shared `text_data` plan row served both the INSPECT slices
(pre-INSPECT value) and the return (post-INSPECT value); the byte-split
check (`fixed_bytes_wire_supported_byte_split_receiver_with_seen`,
`direct_zkir_emit.ml:3672`) saw the merged consumer set [5 slices +
return] and reported byte-split-only (split path exists, all receivers
supported) → 5+1+1 = 7 scalarized inputs. Post-split there are two
reference chains; the return-only chain has no byte-split path, so the
check (correctly per its structure — the return IS a whole-array use the
merged wire hid) reports false → whole-array allocation → 3 inputs, 82
instructions (was 97). The check needs no change: it sees precise wires
now; HEAD's 7 was the artifact of generation-merging.

Soundness evidence (not just validity): both v2.0 candidates compile to
keys through the official `zkir` CLI 0.31.1 — H: `(k=9, rows=269)`,
prover 139461 B; P: `(k=8, rows=224)`, prover 74175 B, both exit 0 with no
errors; `mock-compile` clean on both. (v2.1 has no accepting CLI on this
host — all three `zkir` binaries reject `2.1` identically for H and P —
so validation ran on the suite's second config `CABOL_MIDNIGHT_IR_MINOR=0`;
the minor-version delta is orthogonal to input allocation.) The P
candidate is internally consistent (`ready=true`, DEF-E-20
allocated==declared holds, no new blockers) and smaller. The assert now
pins 3 with this justification inline; the label was renamed to
`records whole-array inputs` (the old `scalarized` label would lie).
All sibling asserts in the test (incl. `fieldByteWidths [1,1,1,1,1]`
internal splits and the no-blocker asserts) pass unmodified.

## 8. Post-fix behavior

Lane E interpreter over the blessed goldens (9/9):

| Case | Result |
|------|--------|
| varying `[9,1,5]` | `0` (TEST-BEFORE zero iterations) |
| varying `[1,1,5]` | `15` |
| varying `[1,1,99999]` | THREW PERFORM-UNROLL-LIMIT (guard as guard) |
| until `[0]` / `[5]` / `[99999]` | `1` / `6` / THREW PERFORM-UNTIL-UNROLL-LIMIT |
| if-defer `[0]` / `[5]` / `[99999]` | `0` / `5` / THREW PERFORM-UNTIL-UNROLL-LIMIT |
| trap `[1,1,2]` / `[1,2,1]` | `1` / `2` |
| replacing `SEARCH="A"` | `ZBZBZBZBZBZB` |

The trap (`build/midnight-direct/r7/trap/probe-reassign.cabol`: two
textually identical `W = N` tests around a `MOVE`, no loop) is the minimal
surface repro of the defect class; it stays a dossier artifact (its source
is embedded in `test_midnight_r7_trap_tests_split`, which asserts the two
tests lower to distinct condition wires).

## 9. Committed tests (`test/test_midnight.ml`)

In `midnight_mzk_o_r7_tests`:

1. `R7 {varying,until,dyn-if} no cross-generation sharing` (×3,
   hermetic): every plan child mentioning a reassigned name and shared by
   >1 parent resolves to a single generation's operations (reverse-BFS to
   roots → ops union is a singleton). Fails pre-fix (512 reaching ops).
2. `R7 reassign trap tests split` (hermetic): embedded trap source
   lowers to two `if`s with distinct condition wires.
3. `exec-IR stale dup fires` (hermetic): replacing's return reads a
   `#`-suffixed fresh wire.
4. `exec-IR stable sharing unsplit` (hermetic): rendered-vs-golden
   `#`-wire counts equal per family (ledger dups pinned, no over-dup).
5. `R7 exec convergence (Lane E)` (behavioral, skip-guarded): renders
   the three execs in-process, runs all 9 §8 cases through the Lane E
   harness in one bounded node invocation (300 s), asserts values/throws.
   Skips when `node`, the executor harness, or compact-runtime modules
   are absent (fresh checkouts).

## 10. Suite results

Default config: **725/725 OK** in 2559 s, sequential runner, 2026-10-01
13:10 KST window (load 15–40 during run; nothing timing-sensitive —
behavioral asserts + golden bytes only). Includes the 7 new R7 tests
(R7 group 19/19) and the repinned NumInputs assert (§7b).

`CABOL_MIDNIGHT_IR_MINOR=0`: **725/725 OK** in 1892 s, sequential
runner, 2026-10-01 13:10–13:42 KST window (load 17–27 during run).
Same binary, same tree — both WO §4 configs green, no test-31
exceptions needed beyond the WO-excepted convention.

## 11. ZKIR side (WO mission-3 fallback: executor only — stated honestly)

Fresh `cabol.exe compile` of the three golden `.cabol` sources into
`build/midnight-direct/r7/compact/<family>/` (exit 0 ×3; the
`MIDNIGHT-TOOLCHAIN-MISSING` warning is expected — compactc is not on
PATH). Direct `compactc 0.31.1` acceptance then attempted per the
devnet-spike recipe (`compactc contract.compact managed/`):

| Family | Result |
|--------|--------|
| varying | exit 255: `line 17 char 9: mismatch between actual type Uint<0..36893488147419103231> and declared type Uint<64> of const binding` (i.e. `total + idx__1` infers `Uint<0..2^65-1>`) |
| until | exit 255: `line 10 char 9: ... Uint<0..18446744073709551617> ...` (`counter + 1` infers `Uint<0..2^64+1>`) |
| if-defer | exit 255: `line 12 char 9: ... Uint<0..18446744073709551617> ...` (same shape) |

The rejection is pre-existing and orthogonal to the stale-sample bug:
fresh post-fix varying `.compact` is byte-identical to the pre-fix
probe (`cmp` clean; probe 09:30, fix 12:25 — mtimes §11-evidence), and
neither fix touches the compact emitter or anything upstream of it.
R7 is plausibly the first Uint-arithmetic `.compact` ever fed to
compactc (the bboard spike that passed has no Uint arithmetic).

Further routes exhausted (all 2026-10-01, host tooling as found):

- `compactc 0.30.0`: `language version 0.22.0 mismatch` — the file
  requires `>= 0.23`, so 0.31.1 is the only compatible toolchain.
- Annotation-strip probe (mechanical, semantics-preserving: `sed`
  removing `: Uint<64>` from SSA `__`-consts in scratch
  `compact/r7_dyn_until/contract.stripped.compact`): the failure moves
  to the `return` — `actual return type Uint<0..18446744073709552128>
  vs declared Uint<64>`. Ascription tweaks cannot fix this; the
  emitter needs a real typing strategy (separate WO, §12). Probe kept
  as scratch evidence of the attempt.
- `zkir` CLI 2.1.0 (both `zkir` and `zkir-v3`): subcommands are
  `mock-compile` / `compile` (keygen) only — **no evaluator/VM**.
- `@midnight-ntwrk/zkir-v2` 2.1.1 wasm: exports `prove`, `check`,
  `provingProvider`, `jsonIrToBinary` only — proving needs keys from
  accepted ZKIR, which neither route produces for R7.
- Direct serializer path: `officialZkir: false`,
  `blocked-official-zkir-format-unimplemented` (fresh compile-out
  `contract.direct-zkir-official-text.json`) — nothing executable.

`build/midnight-direct/r7/ladder/r7-rehearse.mjs` (Lane P off-chain
prove pattern: Lane E values + local proof-server 8.0.3 `/prove`
acceptance per case, guard cases asserting no `/prove` request) was
written for this leg but **NOT RUN** — no compactc-accepted layouts
exist to point it at. It stays as scratch documenting the intended
protocol for the follow-up WO. No docker containers were started (none
needed; `docker ps` empty throughout).

**Honest statement (WO mission 3):** runtime convergence is
demonstrated through the Lane E executor over blessed exec-IR
rendered from the fixed plan (§8 matrix + committed test #5) — the
"executor against the wire program" fallback leg. Official-ZKIR
execution (compactc → zkir → proof-server) is out of host-tooling
reach for R7 until the emitter produces compactc-accepted arithmetic.

**Mission 1(a) answer:** the plan-layer defect (D1) *did* reach toward
the ZKIR side — pre-fix, the direct-zkir candidate's test wires were
the same collapsed single node (D1 splits them; §12). But no
executable ZKIR exists for R7 on either route, so the ZKIR side is
**blocked, not miscompiled** — the equal-affection question is
answered structurally (unroll shape correct, §2) plus by attribution
(D1 spans plan consumers; D2 is exec-only, §7).

## 12. Open follow-up (not this WO)

**Direct-ZKIR candidate value wires (R7-FOLLOWUP).** D1 fixes the
candidate's *test* wires (distinct per generation), but value wires stay
collapsed: `role_for_value` (`direct_zkir_plan.ml:3483`) labels any
`Working` decl with an initial value `"constant"` without consulting
assignments (`idx`/`total` are `role=constant` with 513/512
`wire.assign` defs in `run.zkir.candidate`), and `build_wire_data`
(`direct_zkir_draft.ml:203`) keeps one wire per compact name. A future
serializer fed this candidate would miscompile or reject. Nothing executes
the candidate today (`official-zkir=false`, IrSourceJson refused via
`official-irsource-source-perform-varying-dynamic-unroll-not-lowered`,
`direct_zkir_emit.ml:13392`), so this blocks no runtime — but the direct
backend cannot flip R7 until value wires are SSA-versioned (or the direct
path refuses dynamic loops loudly). Proposed: value-version threading in
draft + role fix in plan, as a separate work order.

**Compactc-acceptance of emitted arithmetic (R7-FOLLOWUP-2, found by
§11).** The compact emitter ascribes `: Uint<64>` to SSA consts bound
to `+` results, which compactc 0.31.1 rejects under range inference
(and the `return` cannot be ascribed either once inference widens past
`2^64`). No official-route ZKIR evidence for R7 — and no closure of
the flip gate (a) ZKIR-side — is possible until the emitter adopts a
typing strategy compactc accepts (casts, restructure, or whatever
idiom the Compact type system intends for accumulators; the strip
probe in §11 shows ascription removal alone is insufficient). The
stale-sample fix in this WO is independent of and unaffected by that
work (`.compact` bytes identical pre/post fix).

## 13. Boundaries and load

- Writes: `src/midnight/direct_zkir_plan.{ml,mli}`,
  `src/midnight/exec_ir_emit.ml`, `test/test_midnight.ml`, 4 exec
  goldens, this dossier, `build/midnight-direct/r7/` scratch
  (`probe/`, `trap/`, `ladder/`, `fixed/`, `pinned/`, `compact/`).
  No commits. No docker containers started or left behind.
  The `lode/language-family/.../migration-ledger.json` working-tree
  modification is not mine (left untouched).
- All builds/tests `dune -j 1`, sequential OUnit (`-runner sequential`).
  Load discipline: light single-threaded steps (incremental builds,
  targeted renders/tests, node-only runs) proceeded during the 40–100+
  peak because no verification here is timing-sensitive (behavioral
  asserts + golden bytes; contention slows but cannot invalidate them);
  heavy items (full 725-test suite ×2 configs, family compiles)
  held for a window — see §10/§11 for actual run conditions (no docker
  proof-server was needed: §11 found no compactc-accepted layout to prove).
- No `src/**` changes outside `src/midnight`, no harness changes (Lane E
  code only executed, never modified).

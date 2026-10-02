# R7-on-direct: guard-trap lowering + Uint range pin — EVIDENCE

Date: 2026-10-02. Lane 2 of the two-lane sequential order (after G5
preprod). No commits (controller commits after hard verification).

Verdict: **PASS** — all three R7 loop families now reach IrSource Ready
with zero blockers (was: guard + range-policy + cascade refusals);
guard traps present as genuine conditional asserts (never elided);
Uint `+`/`*` pinned exact-or-abort with the abort adjacent to every
add; exec-IR byte-identical (9/9 convergence still authoritative);
official serializer + keygen accept all three circuits.

## M1 — Upstream idiom study (no STOP)

Pinned trees verified: `implementer/midnight-r4/upstream/ledger/` is
midnight-ledger @ `b3551952593f44e82308ca4802bfb849453ea199`
(fetch.log: curl of that ref); `zkir` 2.1.0 == bundled
`build/midnight-tools/compact-0.31.1/zkir --version` →
`midnight-zkir 2.1.0`.

Canonical IrSource abort idiom — there is NO Abort/Fail opcode (full
`Instruction` enum read, `zkir/src/ir.rs:204-444`); the idiom is:

- `zkir/src/ir.rs:204-211` — `Instruction::Assert { cond }`:
  "Assert that `index` has value `1`. UB if `index` is not `0` or `1`.
  No outputs."
- `zkir/src/ir_vm.rs:323-327` (preprocess / non-ZK run): violated
  assert bails `Failed direct assertion`.
- `zkir/src/ir_vm.rs:606` (synthesis): `Assert` becomes
  `std.assert_non_zero` — a genuine circuit constraint.
- `zkir/src/ir.rs:111-116` (`check` → `preprocess`) and `:118-139`
  (`prove` → `preprocess` then prove): a violated assert fails BOTH
  `/check` and `/prove`. Abort semantics, no silent drop possible.
- Parity in zkir-v3: `zkir-v3/src/ir.rs:334-340` (same `Assert`),
  `zkir-v3/src/ir_vm.rs:362` (same bail).

Range-assert idiom for M3:

- `zkir/src/ir.rs:223-231` — `ConstrainBits { var, bits }`.
- `zkir/src/ir_vm.rs:268-292` (`idx_bits`): over-wide value bails
  `Bit bound failed: {val} is not {n}-bit` in preprocess.
- `zkir/src/ir_vm.rs:630-635` (synthesis): `assert_lower_than_fixed`.

Lane S citations verified (`2a4e131b5`): `ir_vm.rs:221`
(preprocess input-count gate), `ir.rs:111-116` (check→preprocess),
`ir.rs:194` (field hex decode), `ir.rs:430/439`
(Public/PrivateInput), `onchain-vm/src/ops.rs:427-430` (onchain-VM
Push/Branch/Jmp opcode bytes — ledger query side, not IrSource),
`fab.rs:504/581/588` (transient-crypto alignment serialization;
coin-structure fab.rs is only 217 lines, so the citation is
transient-crypto's). The ops/fab lines concern ledger/query
serialization, not the trap idiom — verified but not applicable; the
abort + range idioms above are what M2/M3 implement.

STOP rule not triggered: a faithful lowering exists.

## M2 — Guard-trap lowering

Finding: the emitter ALREADY contained the faithful lowering —
`lower_branch_reject_guard_instruction`
(`src/midnight/direct_zkir_emit.ml:9477`) lowers `If cond [Reject] []`
to `Assert(!cond)` (and `If cond [] [Reject]` to `Assert(cond)`),
i.e. exactly the M1 idiom; bare `Reject` lowers to `assert(false)`
(`lower_reject_instruction`, :10345). What refused the R7 families was
the R7-FOLLOWUP M3 source-shape blockers
(`...-perform-varying/until-dynamic-unroll-not-lowered`), kept as the
fail-closed default.

Change (this WO): the blockers are KEPT and lift only via the new
`source_shape_blocker_promoted_by_reject_guard`, which requires ALL
of: (a) `reject_guard_assert_lowered` — a reject-arm guard lowered to
a genuine conditional assert during THIS circuit's lowering (flag set
in both `lower_branch_reject_guard_instruction` and
`lower_branch_return_reject_instruction`, the only two sites that
emit conditional asserts for reject arms); (b) no
`official-irsource-branch-arm-shape-unsupported` recorded; (c) the
full blocker set otherwise empty (readiness still requires zero
blockers, so an unbound guard condition or any other gap keeps the
circuit refused). Soundness argument: a guard-shaped branch
(`[Reject]/[]`) cannot lower through any other dispatch arm
(assignment-merge needs assignment pairs, working-tree-merge needs
selected targets, ledger-write/return shapes don't match), and a
branch-arm `Reject` skip is sound exactly when its branch emitted the
assert — otherwise the branch itself blocks. The M3 comment at the
refusal site is updated to record this allowed revisit (never
deletion).

Guard presence proof (probe3, default minor-1):

| family | asserts | provenance (map) | cond producer |
|---|---|---|---|
| varying | 2 | instr-2054 = `If` then=[op-2055] (`wire.reject`, code `PERFORM-UNROLL-LIMIT`, reason "...within 512 unrolled iterations") + instr-0003 (pre-loop `PERFORM-ZERO-STEP` guard) | `not` both |
| until | 1 | instr-1025 (unroll guard, last instruction) | `not` |
| if_defer | 1 | instr-2561 (unroll guard, last instruction) | `not` |

The trap is present with genuine abort semantics — not elided.

## M3 — Uint `+`/`*` pinned exact-or-abort

New `lower_exact_uint_arithmetic_instruction` in the scalar path of
`lower_binary_op_instruction` (after constant-fold and bounded-delta,
which keep precedence): strict type getters (payload/wire mismatch
refuses); uniform `Uint<w>` `+`/`*` within the field-safe limit emits
field `Add`/`Mul` + `constrain_bits(result, w)`. Limits:
add w≤252, mul w≤126 (true result cannot wrap the ~253-bit field, so
in-range computes exactly; overflow aborts via the M1 `ConstrainBits`
semantics). New `emit_add`/`emit_mul` helpers. `FU2 compact_checked`
parity: per-operation placement, abort on overflow, no silent wrap.

`uint_arithmetic_policy_blocker` narrowed to match: uniform-safe
`+`/`*` → no blocker (lowered); over-limit → new honest
`...-uint-arithmetic-width-unsupported`; non-uniform Uint →
`...-uint-arithmetic-width-mismatch`; `subtract`/`divide` UNCHANGED
(still `range-policy-not-pinned`, fail-closed); non-Uint UNCHANGED
(`unsupported:<op>`). The deferral classifier inherits the narrowing,
so a stalled add now reports the true stall (`wire-memory-unbound`)
instead of the stale policy reason.

Pin proof (probe3): every `add` immediately followed by
`constrain_bits(var=its own output, bits=64)` — varying 1024/1024,
until 511/511, if_defer 1022/1022, zero exceptions (mechanical
adjacency audit; also pinned in-suite by the GR structure tests).
Corpus note: all CABOL-emitted Uint wires are `Uint<64>` (golden +
probe survey), so the mismatch/over-width arms are unreachable from
source — defense-in-depth, verified by inspection.

Fail-closed witnesses kept green: `range-policy-not-pinned:subtract`
pins (27532/27640/29383), new GR subtract test (dynamic `L - R`
refuses, emits no field arithmetic), E-21 plan test untouched (plan
module unchanged; its reason is now conservative for `+`/`*` —
follow-up, fail-closed direction).

## M4 — Per-family readiness + serializer + exec audit

| family | before (FU1 §5) | after | IrSource |
|---|---|---|---|
| varying | guard + range:add + unbound | **Ready, []** | 10786 insns, 3 inputs |
| until | guard + range:add + unbound + cycle | **Ready, []** | 6165 insns, 1 input |
| if_defer | guard + range:add + unbound + cycle | **Ready, []** | 15895 insns, 1 input |

FU1 §5 cascade readings resolved: `wire-memory-unbound` and
`dependency-cycle` CLEARED (they were the range-policy stall
cascading through version wires, exactly as FU1 diagnosed). One
further gap surfaced and fixed within this WO's lowering scope:
**declaration seeds never bound** — `01 IDX PIC 9 VALUE 0` produces
a producer-less working wire (`wire-0004`, const 0) that no lowering
bound; `initialize_constants` only bound `Constant`-role wires.
Fix: bind working-role + has-constant + producer-less wires at init
(both oracles agree: Lane E initializes working storage from
declarations; compact declares VALUE as the initializer). The
producer-less gate is load-bearing (a produced wire's binding belongs
to its producer). Seeds bound: varying wire-0004/0005, until
wire-0002, if_defer wire-0002/0003 (pinned in-suite).

Adjudication note (fail-closed repair during M5): the first form of
the seed fix hard-blocked on unparseable seed constants (e.g. a
structured OCCURS default under a Uint-typed wire:
`official-irsource-uint-constant-json-unsupported`), flipping 14
previously-Ready occurs-vector/search tests to refused. Repaired the
same day: seed binding NEVER blocks — parse/type failures drop their
blockers (all seed error paths are emission-free, so truncation
restores the exact pre-fix state) and the wire stays unbound, i.e.
refused only if read. All 14 returned to green with no test changes;
the R7 families (parseable seeds) are unaffected.

Serializer validation (Lane X recipe, minor-0 re-emission per the
ir20-compat dossier — zkir-v2@2.1.1 `jsonIrToBinary` rejects the
default minor-1 encoding with `Unhandled version: 2.1`, a
tool-interface fact, not a candidate defect):

- official `jsonIrToBinary` (zkir-v2 2.1.1, testnet-spike tree):
  SERIALIZER-OK ×3, `Zkir.deserialize→serialize` round-trip
  byte-identical ×3, `midnight:ir-source[v2]` magic ×3.
  bzkir: varying 45106 B `513be2a6…95064b`, until 25103 B
  `95f8a2ce…65a9e96`, if_defer 66064 B `82312d6e…e8c7af`.
- official `zkir compile` (bundled 2.1.0): keys OK ×3 —
  until k=16/48229 rows, varying k=17/84786 rows, if_defer
  k=17/96804 rows. Tool-emitted `.bzkir` is byte-identical to the JS
  `jsonIrToBinary` bytes ×3 (two independent serializer
  implementations agree). Zero compactc (only `zkir` + `zkir-v2`
  invoked; `compactc` never run).
- Artifacts: `build/midnight-r7-guard-range/{serializer,keys}/`.

Oracle limits (honest): no compactc comparison possible (0.31.1 depth
wall per CURRENT-LIMITATIONS §8 — unchanged); exec convergence 9/9
over byte-identical exec-IR remains the semantic authority; the
compile-level product gate still reports
`blocked-no-public-official-zkir-contract` (pre-existing unpinned
public serializer contract — the IrSource CANDIDATE is Ready; the
trusted-official-ZKIR product promotion is out of scope).

Exec-IR audit: `contract.midnight-exec.json` byte-identical to
committed goldens ×3 (`cmp` clean; sha varying `60a3ccee…`,
until `708f8943…`, if_defer `aa020bad…`). Full-suite golden pins
extend the audit to all families (M5).

## M4b — Bonus flip: r7_inspect_tally also Ready

`r7_inspect_tally` (INSPECT TALLYING, not a loop family) was IrSource
refused on the same dynamic-Uint-add gap and now emits Ready with
zero blockers (11 adds + 12 `constrain_bits`, 0 asserts — straight
line, no guard; exec `fail` count 0 matches). Validated to the same
M4 bar: exec-IR byte-identical, official `jsonIrToBinary` OK (333 B,
round-trip identical), official `zkir compile` OK (k=10, 830 rows).
Its cross-check skip entry is removed; per-family locks hold.

## M5 — Suite green both configs

- Default config (5-min load 4.97 at launch, 09:11→09:42): **750/750
  OK** in 1856.37 s, sequential runner.
- `CABOL_MIDNIGHT_IR_MINOR=0` config (5-min load 28.66 at launch,
  09:45→10:38): **750/750 OK** in 3174.10 s, sequential runner.
- All builds `dune build -j 1`. No STOP triggered (no shared-substrate
  change needed). Pre-existing failures noted in the WO
  (`generated-model-positive-renderers`, lexer `*` quirk) did not
  appear — no failures at all in either final run.
- Writes: `src/midnight/direct_zkir_emit.ml` (+1 `.mli` field),
  `test/test_midnight.ml`, `build/midnight-r7-guard-range/` scratch,
  this dossier. No commits. `migration-ledger.json` untouched by this
  lane (working-tree `M` flag predates it — other session).

First full run (default config): 731/749 — 18 failures, all
adjudicated: 14 seed-regression ready-flips (repaired in the emitter,
§M4, zero test changes), 4 intended flips with updated expectations
(`blocks_uint_arithmetic_policy` split emit/refuse incl. a new
synthetic width-mismatch test; FU1 ×3 refusal→emission;
observed-pointer + STRING POINTER + wide-increment →emission;
exec/zkir skip set shrunk by the 4 newly Ready families, whose
count-locks pass). New `R7 guard-range` group (5 tests): per-family
assert/add counts + add→constrain adjacency + inverted-cond + branch
provenance + seed binding, subtract fail-closed, mismatch fail-closed.

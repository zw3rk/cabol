# EVIDENCE — replay-schema iter-72 root-cause (Lane B)

## 0. Outcome: honest STOP (WO mission 3)

The evidence convicts a **Lane S emitter regression** (`src/midnight/`,
fix belongs gate-side): under transcript binding, a vector-typed ledger
wire's widths are unrecoverable downstream, so the
`verified-ledger-vector-success` candidate can never reach Ready and the
gate chain FAILEDs. Per WO mission 3 / boundaries, **no src change is
made here** — controller reviews before any gate-behavior change. A
model-side "fix" (stop returning the vector) would mask the regression
and delete the only ledger-vector-return coverage (§6); it is rejected
as weakening. No code was changed in this lane (instrumentation all
reverted, §7); the existing scenario (index 76) is itself the
regression test — it fails now, passes when the emitter is fixed.

## 1. Narrow repro (Mission 1)

Full framing: `--seed 0xCAB0 (=51888) --count 73` reaches loop
iteration 72 → index `(51888+72) mod 119 = 76` →
`Verified_ledger_vector_success` (`scenario_for_iteration`,
`test_generated_properties.ml:2914`, `scenario_count = 119`).

Narrow repro (pin + target scenario only, no full harness):

```
dune exec -j 1 test/property/test_generated_properties.exe -- \
  --seed 76 --shrink-limit 0 --target MIDNIGHT-ZKIR-V1 \
  --backend-mode official-direct-zkir --count 1 \
  --property midnight-proof-runner-replay-schema
```

Loop iteration 0 → index `(76+0) mod 119 = 76` → same scenario.
Result on `eb6705724` (Lane A committed): pin
`static-readiness` ok; then

```
GENERATED-PROPERTY-FAILED property=midnight-proof-runner-replay-schema
  seed=76 iteration=0 ... phase=verification
  code=proof-runner-prove-and-verify-succeeded-verified
Failure("compileResult.hasErrors expected false for scenario
  verified-ledger-vector-success but got true")
```

## 2. Reconciliation: L6 dump vs structural blockers (controller-directed)

Both observations are **true simultaneously** — they inspect different
phases/outputs of the same compile (verified by dumping the compile
directory for the seed-76 repro; temp dump, since reverted):

| Phase | Artifact | Content |
|---|---|---|
| Compile diagnostics | `diagnostics.json` (what L6 dumped: "Dumped errors") | EXACTLY the gate pair: `MIDNIGHT-BACKEND-OFFICIAL-DIRECT-AVAILABILITY` (info) + `...-FAILED` (error). No validation errors. |
| Candidate rows | `contract.direct-zkir-official-text.json` (what the Lane A courtesy probe read via `render_official_text`) | Circuit `read_keys`: `officialTextCandidateReady=true` (text emitted), `officialIrSourceJsonCandidateReady=false`, blockers `official-irsource-type-unsupported`, `official-irsource-vector-return-length-missing`, `official-irsource-wire-memory-unbound`. NO purity blocker. |

L6 never inspected the artifact candidate rows, so "the program
itself is clean" was an over-read of a diagnostics-only dump:
structural IrSource blockers live at the artifact level, not in
compile diagnostics. Conversely the courtesy probe never saw
diagnostics. The reconciliation: **the candidate-level structural
blockers are the cause; the gate FAILED is the downstream symptom**
(candidate not ready → `officialSuccessPromotionStatus=
blocked-before-binary-key-lifecycle` → gate chain FAILED). This
re-ranks the suspects (§4): scenario-program drift (in the
emitter-lowering sense) over mock drift.

## 3. Root cause, convicted (Mission 2)

**Mechanism** (all sites `src/midnight/direct_zkir_emit.ml`):

1. Lane S (`2a4e131b5`, 2026-10-01) skips proof-input initialization
   for ledger-read wires under transcript binding (`if not
   ctx.transcript_binding_model`, lines ~5101–5106; blame-confirmed
   Lane S): ledger reads bind via prologue PublicInput ops, never as
   static input slots.
2. The `read_keys` reference lowering (`wire-0001` ledger source →
   `wire-0003` return wire) queries `wire_widths` for the source
   wire. No memoized widths (init skipped) → fallback
   `field_byte_widths_for_type wire.typ` with
   `typ = Vector<Bytes<32>>` (length-less type string) → the
   scalar-only fallback fails → **`type-unsupported`**.
   (`wire_vector_return_field_byte_widths` could use
   `occurs_count=3`, but the fallback path never consults the wire
   record — only the type string.)
3. Reference lowering fails → `wire-0003` never gets memory.
4. Return lowering queries `wire_memory(wire-0003)` → unbound →
   `vector_public_input_return_blocker` on the return wire (no
   occurs) → **`vector-return-length-missing`** (added instead).
5. **`wire-memory-unbound`** added via the defer path.
6. (Trace also shows `uint-constant-json-unsupported` during
   lowering; it is filtered from the final row — cascade noise, not
   pursued; the 3 row blockers fully explain `irReady=false`.)

**Sibling control** (same fixed mocks, same environment, mocks
exonerated): `verified-ledger-success` (seed 4) PASSES —
1 diagnostic (AVAILABILITY info only), promotion
`promoted-official-direct-zkir`, `read_value` irReady with zero
blockers. The vector case differs ONLY in the program (vector
vs scalar ledger read). The generated runner script differs per
scenario but is never invoked (promotion stops
before-binary-key-lifecycle; version probe never runs) — mock drift
is excluded. Scalar ledger reads work because the same fallback
succeeds on scalar types (`Bytes<32>` → widths).

**Pure-vector control** (seed 74, `verified-vector-return-success`):
candidate carries ONLY the purity blocker — no length/type/memory
blockers. OCCURS propagation works for entry-arg vectors; the
ledger-storage return path is what regressed.

**Regression proof** (pre/post control): the SAME seed-76 command in
a worktree at `2a4e131b5^` (pre-Lane-S) is GREEN (pin +
`verified-ledger-vector-success` both ok). At HEAD it fails.
`git log -S transcript_binding_model` shows exactly ONE introducing
commit (Lane S); blame pins the init-skip lines to Lane S. The model
program is unchanged since July (`71b1035cb` is the only commit
touching `midnight_ledger_keys_vector_declaration`).

## 4. Re-ranked suspects

1. **Lane S emitter regression (CONVICTED, was #2):** transcript
   binding skips ledger-wire init; vector widths unrecoverable
   downstream. Evidence: §3 mechanism + sibling/pure/pre-post
   controls.
2. **Mock-delegation drift (DEMOTED, was prime):** identical fixed
   mocks pass the scalar sibling; failure is pre-runner. Dead.
3. **Environmental dependency (still disfavored):** same environment,
   siblings pass.

## 5. Fix direction (for the controller)

The fix belongs in `src/midnight/**` (not attempted here). Natural
shapes (controller's call): (a) make the width fallback
vector-aware (consult `occurs_count` + element type from the wire
record, not just the type string); (b) bind vector widths in the
transcript prologue; (c) don't skip init for vector-typed ledger
wires. Any of these restores the July behavior (static vector
returns, `ea2533ee7`) under the transcript model. The existing
scenario (index 76) is the regression test — no new test needed.

## 6. Why no model-side fix (no-weakening record)

Changing the model program (e.g. return an element/length instead of
the vector) would turn the only ledger-vector-return coverage green
by redefinition while the emitter still can't lower a construct it
supported 2 days ago and still supports for entry-args. That masks
a convicted product regression (users can't return ledger vectors)
— rejected as weakening. The program is proven-good (green
pre-Lane-S); the emitter regressed.

## 7. Masked-behind status + honesty ledger

- Iterations 0–71: green per L6 (it reached 72). Behind-72 status is
  UNKNOWN — the fail-fast runner cannot proceed past 72; further
  masked failures may exist (WO mission 4 anticipates this).
- Temporary instrumentations (harness phase dump,
  `add_ir_source_blocker` trace, candidate marker) ALL reverted and
  grep-verified absent; final tree builds clean and reproduces the
  failure identically without instrumentation.
- Pre-Lane-S worktree (`/tmp/laneb-pres`) removed; `git worktree
  list` confirms. No commits. No `src/` or `test/` modifications
  remain (`git status` clean for those paths).
- Lane A commit `eb6705724` landed before this lane; no
  interference (Lane A exonerated independently: the failing
  candidate carries no purity blocker, and the pre-Lane-S control
  predates Lane A too).

## 8. Run log

- Narrow repro (HEAD `eb6705724`): exit 1, hasErrors failure (§1).
- Sibling control (seed 4): exit 0, both ok.
- Pure-vector control (seed 74): exit 0; candidate = purity blocker
  only.
- Pre-Lane-S control (`2a4e131b5^` worktree): exit 0, both ok.
- Post-revert rebuild: `dune build -j 1` clean; repro re-confirmed
  failing identically.

## 9. Fix attempt: shape (a) implemented, proved insufficient → scope STOP

**Outcome:** fix shape (a) implemented exactly as signed off; seed-76
still red with the identical assertion → honest STOP. The signed-off
scope ("do NOT touch the transcript prologue") excludes the edit that
the evidence now convicts as load-bearing. No weakening attempted; no
commits; `src/` diff is the shape-(a) fallback only.

**Implemented** (`src/midnight/direct_zkir_emit.ml`, `wire_widths`
~:4290): on scalar-path failure for a vector-typed wire, consult the
wire record via the init-planner-parity helper
`wire_vector_field_byte_widths` (element type + occurs through the
existing `vector_field_byte_widths`); any fallback failure keeps the
scalar reason, so occurs-absent wires keep current errors and
return-only wires keep their dedicated blocker path untouched. The
fallback is additionally gated on vector-typed `typ` strings, which
structurally preserves the symmetric site
`wire_widths_for_scalarized_vector_element_output` (:4299) and both
Field-identity catches (:5419, :5573): their wires are Field-typed,
`vector_element_type (Some "Field")` is `None`, so they observe
byte-identical behavior — checked, no change required at any of the
three sites.

**Empirical result:** `dune build -j 1` clean; seed-76 narrow repro
still exit 1 with the identical
`compileResult.hasErrors expected false ... but got true` assertion;
seeds 4/74 controls byte-identical pre/post (`diff` clean, exit 0).
Full midnight OUnit suite post-shape-(a), pre-amendment:
`OUNIT_RUNNER=sequential dune exec -j 1 test/test_midnight.exe` →
759 tests, OK, 1049.71s. This is the shape-(a)-kept justification:
the fallback moves no green (golden/digest assertions in-suite all
hold) — it only ever converts a would-be `type-unsupported` failure
into widths for vector-typed memo-miss wires.

**Correction to §3 step 2 (misattribution, mine):**
`type-unsupported` does NOT surface from reference lowering's
`wire_widths` query. `lower_reference_instruction` (:5285-5307)
matches `(wire_memory, wire_widths)` with first-error-wins, and the
memory half fails first for transcript-bound wires → `Ir_source_deferred`
(:4219-4221) → retry loop (:11231+) exhausts → that instruction
contributes `wire-memory-unbound`, never `type-unsupported`. The
scalar-only defect at :4290 is real but masked, not load-bearing.

**Convicted load-bearing site:** `transcript_query_widths` (:12486),
type-string-only (`Some "Field" → [32]`, else
`field_byte_widths_for_type`), called from exactly three sites, all in
Lane S transcript-skeleton emission:
1. prologue `widths_or_blocker` for `Q_read` (:12528-12543) — adds
   `type-unsupported` IMMEDIATELY for `Vector<Bytes<32>>` and skips
   binding, so wire-0001 never gets memory;
2. prologue `widths_or_blocker` for `Q_witness` (:12556) — same
   exposure for vector witness returns;
3. epilogue for `Q_write` (:12589-12590) — same exposure for vector
   ledger writes (epilogue takes `_circuit`, ignored).
The prologue never calls `wire_widths`, so no edit within the
signed-off scope (fallback + symmetric site) can prevent its immediate
blocker or bind the wire. The cascade after the prologue failure is
unchanged: reference defer-exhaustion → `wire-memory-unbound`; return
lowering on unbound wire-0003 → `vector-return-length-missing`.

**Why STOP, not extend:** the required edit threads a wire-record
lookup (by the `ledger_wire_id`/`wire_id` every query already
carries) into `widths_or_blocker` — a closure INSIDE
`emit_transcript_skeleton_prologue` — and into the epilogue (needs
`_circuit` un-ignored). That is unambiguously "the transcript
prologue", explicitly out of scope. Acceptance (seed-76 green) is
unreachable without it — proved, not presumed.

**Amendment proposal (concrete, emission-shape-preserving):** add
`transcript_query_widths_for_wire circuit wire_id typ` with the same
shape as (a) — scalar first, vector-record fallback via
`wire_vector_field_byte_widths`, scalar reason kept on failure — and
use it at the three call sites. Emission shape untouched: same ops,
same layout algorithm; scalar queries identical by construction; only
previously-failing vector queries can newly succeed. `Q_read`
construction (:12305-12317) already holds the wire record, so a
query-carried alternative exists, but use-site lookup is the smaller
diff (no `transcript_query` type change).

**Shape-(a) disposition:** KEPT (correct init-parity for memo-miss
vector wires; suite-green + identical controls prove no green moves).
Dormancy note: once the prologue binds ledger/witness vector wires,
`set_wire_memory` memoizes widths too, so the fallback rarely fires —
defense-in-depth, not the cure. Controller may revert it with the
amendment if preferred lean.

**Deferred pending amendment:** OUnit regression test (a ledger-vector
`irReady` test would pin red today — not added), long profile
`--count 118`, GAPS → RESOLVED. The long profile stays red until the
prologue edit lands; running it now would only re-prove the red.

## 10. Amendment: prologue/epilogue record-aware widths → GREEN

**Approval:** controller approved the §9 amendment proposal as
proposed (independently verified :12486 + the three call sites
before ruling). Shape (a) KEPT as defense-in-depth with the §9
dormancy note — not reverted.

**Implemented** (`src/midnight/direct_zkir_emit.ml`):
- new `transcript_query_widths_for_wire circuit wire_id typ`
  (:12497): scalar first via `transcript_query_widths`; on failure
  for vector-typed `typ`, wire-record lookup + `wire_vector_field_byte_widths`
  (init-planner parity); scalar reason kept on any failure (missing
  wire, missing occurs, unsupported element all keep it);
- prologue `widths_or_blocker` gains the wire id (:12549), used at
  the `Q_read` (:12561) and `Q_witness` (:12577) sites;
- epilogue `emit_transcript_skeleton_epilogue` un-ignores `circuit`
  (:12597) and uses the helper at the `Q_write` site (:12609).
Invariance contract holds by construction: scalar queries take the
identical first branch; vector queries that fail record consultation
keep the identical scalar error; emitted ops and the layout algorithm
are untouched (same `set_wire_memory` binding kinds, same
constrain/emit call sequence) — only previously-blockered vector
queries newly bind.

**Results:**
- seed-76 narrow repro: exit 0, BOTH scenarios ok
  (`verified-ledger-vector-success` + `static-readiness`).
- seeds 4/74 controls: byte-identical pre/amendment (`diff` clean,
  exit 0) — scalar ledger success and pure-vector purity pin
  unmoved.
- OUnit regression pin (added per approval — this escaped 2 days
  because only the long property covered it):
  `test_midnight.ml`, `read_only_ledger_vector_program` +
  `read_only_ledger_vector_runner_script` +
  `read_only_ledger_vector_replay_input`, compiled in the
  `official direct external proof tool lifecycle` test with
  `expect_official_success`, asserting promoted text/binary,
  proof-runner `prove-and-verify-succeeded-verified`,
  `officialIrSourceJsonCandidateReady: true`,
  `officialIrSourceJsonCandidateBlockers: []`,
  `NumInputs: 0`, `ledger-read-public-input` binding, and
  per-element chunking `[1, 31, 1, 31, 1, 31]`. Focused run:
  `-only-test "Midnight backend:36:official direct external proof
  tool lifecycle"` → 1 tried, 0 errors, 0 failures (758 skipped).
- Full midnight OUnit suite post-amendment:
  `OUNIT_RUNNER=sequential dune exec -j 1 test/test_midnight.exe`
  → 759 tests, OK, 1009.63s (count unchanged — the pin adds
  assertions inside the existing lifecycle test). Golden/digest
  assertions in-suite all hold: no green output moved.
- Long profile `--count 118` replay-schema (seed `0xCAB0`, covers
  all indices but 99): exit 0, 119 ok lines, zero
  `GENERATED-PROPERTY-FAILED`. Behind-72 findings: NONE — no
  further masked failures in the covered range; the amendment
  greens the whole range including index 76.
- Uncovered-index probe (index 99, the one index `--count 118`
  from `0xCAB0` misses): exit 0, both ok
  (`boolean-vector-index-count-mismatch` + `static-readiness`) —
  all 119 indices now green.
- Full property harness (Makefile recipes, run with `-j 1`):
  `test_compiler_properties.exe` exit 0; fast `--count 24
  --property all` exit 0, 60 oks; midnight trio exit 0, 73 oks —
  replay-schema(59) + replay-file + `cabol replay`
  (120/120 valid, exact), direct-comparison(9) + replay-file +
  `cabol replay` (18/18 valid, exact), invalid(56) +
  replay-file + `cabol replay` (122/122 valid, exact); zero
  `GENERATED-PROPERTY-FAILED` anywhere.

**Newly reachable emission + validation net (recorded per
approval):** vector transcript emission (ledger vector reads via
prologue `PublicInput` ops, vector witness returns via
`PrivateInput` ops, vector ledger writes via epilogue declares) is
newly reachable — pre-amendment every vector query blockered before
binding. Its validation net is: JSON schema conformance of the
emitted IrSource/text artifacts (asserted in-suite), replay-file
roundtrip determinism (`midnight-proof-runner-replay-file` +
  `cabol replay` over the retained replays), and lifecycle mocks
(fake serializer/proof-tool/runner with verified contract pins).
The proof-server `/check` stays environmental, same as all
direct-route artifacts — no new live dependency is introduced by
this fix.

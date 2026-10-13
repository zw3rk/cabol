# Lane M1 REVIEW — E1: map-typed exec cells

**Reviewer:** lane-reviewer subagent (GLM-5.3, fresh context, not the author).
**Date:** 2026-10-04. **Reviewed state:** working tree at
`integration/corpus-idiomatic-translation-20260917`, content byte-identical to
commit `e850b3a6e` for all three lane files (see F6 — the lane was committed
mid-review by a parallel campaign).

**Verdict: REVISE** — one medium code finding (F1) on the new map-read arm;
everything the lane exercised (map cells, insert step, golden, skip removal,
fail-closed JS) verifies clean.

## Checks run (this session)

1. **Normative sources read:** LANES.md E1 + wire-row vocabulary;
   ANALYSIS.md §2.1–2.3; `SCRATCH/.../analysis/info-diff.md`;
   `lanes/M1/REPORT.md`; `lanes/M1/golden.diff`.
2. **Code read in full:** post-lane `src/midnight/exec_ir_emit.ml` (1987
   lines) + `git diff HEAD` for it; `exec_ir_emit.mli` (diff empty —
   unchanged, only the three pre-existing exports, consistent with build).
3. **Producers verified against the consumers:**
   `midnight_ir.ml:465-473` (wire type string is `Map<%s, %s>` — space after
   comma; `MapInsert.map_name`; `map_write_operation_json_fields`
   :118-129), `direct_zkir_plan.ml:3405-3442` (op row fields,
   `reads:[key_id; value_id]`), `direct_zkir_draft.ml:517-560,600-606,759-777`
   (payload field names incl. `keyExpressionInputWireId`/
   `valueExpressionInputWireId`), `direct_zkir_wire_program.ml:178-208`
   (sourceInstruction wrap), `backend.ml:572-575`.
4. **Build (separate dir, per instructions):**
   `direnv exec . dune build -j 1 --build-dir _build-mre test/test_midnight.exe`
   → exit 0, no warnings.
5. **Ask's check 1:** `OUNIT_RUNNER=sequential
   _build-mre/default/test/test_midnight.exe -only-test 'Midnight backend:249:exec-IR goldens match'`
   → `Ran: 759 tests in: 8.18 seconds.` / `OK: Cases: 759 Skip: 758`, exit 0.
6. **Ask's check 2:** same runner, `-only-test 'Midnight backend:251:exec-IR/ZKIR cross-check'`
   → `Ran: 759 tests in: 38.91 seconds.` / `OK: Cases: 759 Skip: 758`, exit 0.
7. **Supplementary (not the gate; run because the report leans on it):**
   `-only-test 'Midnight backend:250:exec-IR schema invariants'` → `OK: Cases:
   759 Skip: 758`, exit 0. Test names confirmed via `-list-test` (249/250/251
   spellings above are the `-list-test` forms).
8. **Golden honesty:** pre-lane golden read from `git show e850b3a6e~1:…`
   (the `partial`/`unknown-compact-type` pin); `golden.diff`'s old side
   matches it and its new side matches the on-disk golden byte-for-byte;
   `git status`/`git diff` on `test/golden/` show only
   `map_insert_abi/contract.midnight-exec.json.golden` touched.
9. **Skip-entry removal:** `git diff HEAD -- test/test_midnight.ml` is
   exactly one removed entry + a 3-line comment; the other 9 entries
   unchanged; the cross-check test body (`test_midnight.ml:45182-45270`)
   read to confirm the map circuit now takes the lock path (exec
   `status="ready"` + zkir candidate ready → else-branch asserts execute).
10. **JS fail-closed:** `midnight_js_package.ml:353-354` (`runSteps` default
    throws `unknown step '${s.step}'`), `:79-80` (`zeroValue` default throws
    on descriptor kind), `:95-96` (`constantValue` default throws on constant
    kind); grep finds no `query-map-read`/`query-map-insert`/`map-initial`
    anywhere in the JS sources. Fail-closed confirmed (see F5 for a
    precision note on which throw fires first).

## Fidelity vs LANES E1 items 1–4

- **Item 1 (parse/intern)** — `map_type_parts` (`exec_ir_emit.ml:334-354`) is
  a faithful shape mirror of `Direct_zkir_emit.top_level_comma`/
  `map_type_parts` (`direct_zkir_emit.ml:2413-2442`, compared side by side);
  the trim handles the producer's `Map<%s, %s>` space (`midnight_ir.ml:470`).
  Recursive interning (`:459-499`) interns key → value → map through the
  same table; memoized by `by_compact`. **Termination:** structural — every
  recursive call is on a strictly shorter substring; additionally, real CABOL
  input can never nest maps at all (`map_type` has exactly three scalar
  constructors, `midnight_ir.ml:465-468`), so depth ≤ 1 in practice. Unknown
  key/value strings still fail `unknown-compact-type` through the recursion.
- **Item 2 (descriptor JSON)** — key/value sub-descriptor refs
  (`:414-440`) mirror the compactc contract-info `storage:"Map"` + `key`/
  `value` shape (`info-diff.md:43-54`) in this schema's ref vocabulary.
  Field order in the golden (`compactType, kind, id, bits?, max?, length?,
  key, value, note, synthetic`) matches `descriptor_json`'s prepend+rev
  construction exactly. The schema-invariant walker's recursive
  `exec_json_strings "descriptor"` does cover the nested refs (verified
  `test_midnight.ml:45040-45051`).
- **Item 3 (map cell initial)** — `VMapInitial` (`:205,:211`), emitted
  `{"kind":"map-initial"}`; `resolve_initial` (`:566-577`) yields it only in
  the no-operand branch; explicit operands on a map still fail closed through
  the existing typed arms. The `mapInitial`-marker option is one of the two
  options LANES item 3 names; the justification (§2 of the report) is sound.
- **Item 4 (map-insert step)** — payload fields read in `op_row_of_json`
  match the plan/draft producers exactly (checked field-by-field);
  `mapWrite` object vocabulary and field order equal
  `Midnight_ir.map_write_operation_json_fields` (`midnight_ir.ml:118-129`,
  optional `readModifyOperator` included); the `MapInsert` lockstep arm
  (`:1505-1521`) mirrors the Assign arm including the target-mismatch check,
  with `map_name` the compact-name vocabulary on both sides.
- **Map-reference bind vs scalar reads (ask's explicit question)** — for
  scalars, the ledger reference row itself emits `query-read`
  (dup/idx(field)/popeq). For maps that shape would be wrong: per ANALYSIS
  §2.1 the C1 read program is `dup; idx{path:[field]}; idx{path:[key]};
  popeq` — both `Idx` entries belong to the consuming `query-map-read` step,
  so the reference row must not add a scalar query touch. Folding is
  correct; scalar references (`desc_key = None`) are untouched. Two
  consequences of the chosen bind shape are findings F1/F2 below.

## Golden honesty

`golden.diff` contains only E1 consequences: top-level `partial→ready`,
descriptors `[]→[d0,d1,d2,dcell]`, cells `[]→[BALANCES]` with
`map-initial`, circuit `update_balance` unavailable→ready with
publicInputs/wires/body/transcriptOrder filled, and the
`unknown-compact-type` note dropped to `[]`. The `costModel` hunk is
unchanged context. No unrelated churn; no other family's golden changed.
The `disclosure: true` and insert-semantics `mapWrite` in the golden match
the fixture (`MOVE NEW-BALANCE TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE`).

## Test edit

The single controller edit is exactly as claimed: `("map_insert_abi",
"update_balance")` removed from `midnight_exec_crosscheck_skipped`
(`test_midnight.ml:45153-45167`) with a dated comment; no other entry
changed. The 251 suite now runs the per-circuit locks for the map circuit
(exec ready + zkir candidate ready), and passes — the removal is justified,
not a silent skip.

## Findings

- **F1 (medium — the revise reason): stale-substitution asymmetry in the
  map-lookup arm.** `emit_eval_row`'s new `map-lookup` arm
  (`exec_ir_emit.ml:979-981`) takes the key from the raw payload
  (`row.key_wire` = `keyInputWireId`) and applies only `stale_subst`. But
  `emit_eval_closure` pre-rewrites `row.input_wires` through the **full**
  closure `subst` — which includes ledger-dup substitutions — at `:1172`,
  and for a map-lookup row `inputWireIds` *is* `[mapWire; keyWire]`
  (`direct_zkir_draft.ml:517-523,559`: `direct_input_wires` =
  `child_expression_input_wires`; `first_child_wire`/`second_child_wire`
  are drawn from the same list the payload fields use). Every other
  consuming arm (binary-op, persistent-hash, slice) reads the pre-rewritten
  `row.input_wires`. Net effect: when the key is a ledger-read expression
  re-encountered in a later closure (ledger dup → fresh wire recorded only
  in `subst`), the emitted `keyWire` points at the pre-dup wire bound by
  the *earlier* transcript query, diverging from compactc's re-query-per-
  use-site semantics. Unexercised today (no map-read fixture — report §5
  says so), and it follows the conditional arm's precedent, but the module
  convention (pre-rewritten input wires) was available and is what the arm
  should use. Fix: take the key from the rewritten `row.input_wires`
  (second element), or thread the full `subst`; land it with the map-read
  golden (M2/M4) at the latest.
- **F2 (low): the map-reference eval emits a shape the runner's env model
  documents as a schema gap.** The new reference arm (`:691-708`) binds
  `into` with `expr = reference → ledger map wire`. The JS runner
  deliberately leaves ledger-role wires unbound ("any direct eval reference
  to one is a schema gap and must fail closed", `runCircuitBody` comment)
  and `envGet` throws `unbound wire`. So a map-read circuit's body will
  contain a step M2's executor cannot execute as-is (today `query-map-read`
  throws `unknown step` first, so the artifact still fails closed — no
  soundness issue). M2 must define this step's meaning (skip the row, or
  bind a non-readable placeholder) or the emitter should not emit it; the
  report's rationale covers only the spurious-transcript-query argument.
- **F3 (low): SCHEMA.md drift.** The normative exec-IR schema
  (`lode/critical-review/midnight-exec-ir-2026-09-30/SCHEMA.md`) does not
  define descriptor kind `"map"`, the `map-initial` value kind, or the
  `query-map-read`/`query-map-insert` steps, and was not updated. It is
  outside the lane's ACL (like `test_midnight.ml` was), but unlike the skip
  entry it was not recorded as an escalation in the report. Controller
  follow-up before M2 consumes the vocabulary.
- **F4 (low): the schema-invariant walker does not validate `keyWire`.**
  `test_midnight.ml:45129-45133` checks wire refs for
  `wire/into/valueWire/targetWire/conditionWire` — the new steps' `keyWire`
  (both map step kinds) is uncovered. Outside lane ACL; extend when the
  walker is next touched.
- **F5 (low): report precision on which throw fires first.** §1/§"Not done"
  says `constantValue`/`runSteps` throw on the new kinds. For a map cell the
  constructor's pass 1 throws earlier: `zeroValue` on descriptor kind
  `'map'` (`midnight_js_package.ml:79-80`) runs before pass 2's
  `constantValue` would see `map-initial` (`:95-96`). Same net effect
  (CompactError, fail-closed); the claim is right in kind, off in site for
  the constructor path.
- **F6 (medium, process — not a code defect): the lane was committed
  mid-review by a parallel campaign under an unrelated message.** Commit
  `e850b3a6e` ("gap-closure: verdict parser accepts bold line-start
  verdicts too") includes `src/midnight/exec_ir_emit.ml` (336 lines), the
  map_insert_abi exec golden (163) and `test/test_midnight.ml` (4) — i.e.
  the entire M1 lane, byte-identical to the working tree I reviewed
  (`git diff e850b3a6e -- <lane files>` is empty; line stats match the
  pre-commit diff exactly). Reviewed content unaffected, but the campaign
  ledger now buries the M1 lane inside a gap-closure commit; the controller
  should record this provenance when booking the lane.

## Positives worth recording

- Golden field ordering, `mapWrite` vocabulary, transcript entries, and the
  lockstep error style (`exec-ir-map-insert-target-mismatch` mirroring
  `exec-ir-assign-target-mismatch`) all match pre-existing module
  conventions precisely; `Result.Error _ as problem -> problem` and the
  `|> fun check -> let* () = check` idioms are pre-existing in this file.
- No debug leftovers: the 18 `Printf.sprintf` uses are the module's
  established formatting style; no `printf`/`prerr`/debug prints.
- `.mli` untouched and still accurate (nothing new exported; build clean,
  no warnings, `-j 1`, separate `_build-mre`).
- Intern order (key d0, value d1, map d2) is deterministic because the
  cells fold runs before any circuit emission.
- The report is honest about the unexercised read path (§5) and about the
  out-of-ACL skip-entry fix.

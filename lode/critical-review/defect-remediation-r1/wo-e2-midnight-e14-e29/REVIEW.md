# WO-E2 defect-remediation r1 review — Midnight DEF-E-14..E-29 (substrate, main checkout)

**VERDICT: ACCEPT**

- Reviewed range: `6c64678d4..1422ac6e4` — exactly 16 commits, one per DEF
  (E-14 `dfba85fe4`, E-15 `b3f8e0bac`, E-16 `4975a065d`, E-17 `58e9ca792`,
  E-18 `c8d54b898`, E-19 `7466b0160`, E-20 `3e53f9105`, E-21 `24725a4ae`,
  E-22 `77dd850f9`, E-23 `6a44e8361`, E-24 `2e75c8ca6`, E-25 `46e04e9fa`,
  E-26 `b940c45f7`, E-27 `397ad03b6`, E-28 `969ac0540`, E-29 `1422ac6e4`).
  Range scope check: the WO's diffstat covers ONLY `src/midnight/*` (10 files)
  and `test/test_midnight.ml` — `git diff --stat 6c64678d4..1422ac6e4 --
  examples/ Makefile scripts/ ':!examples/corpus-idiomatic'` is empty, so no
  out-of-scope writes and no golden-regeneration claims to audit.
- Audit pin for all citations: `4bb9e39c4e750112415365345b379ce2a02b9e9f`
  (packet §1), checked via `git show <pin>:<path>` (file hashes recorded in
  SHA256SUMS).
- Base `6c64678d4` is the tail of the first Midnight batch (DEF-E-01..E-13);
  this WO's 16 DEFs were untouched by that batch, so pin citations were still
  accurate at the WO base.
- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/
  GLM-5.3`), reasoning max, fresh context — review provider per the user's
  2026-09-28 direction after the Kimi allowance was exhausted (fourth
  substitution, CLAUDE.md); date 2026-09-28; defect-remediation r1 per-WO
  review (packet §2 rule 1). Reviewer is not the author.
- Controller decisions D-1..D-7: only D-5 (plan/emit readiness) touches this
  WO, via DEF-E-21. See the E-21 entry and Finding 2 for the adjudication.
- DEF-E-30/E-31 (gained from WO-G's probe) are out of scope per the review
  ask; not reviewed here.

## Per-DEF verification

### DEF-E-14 [MEDIUM] blanket `with exn ->` misreports internal bugs as "invalid-json" — verified-fix+test
- Citation at pin: `git show <pin>:src/midnight/backend.ml` — `with exn ->`
  wrapping parse+body in the replay-input validator (~:10552), `with _ ->` in
  `verifier_result_from_output` (~:10748) and `proof_output_validation_json`
  (~:11695); the M53-hardened sibling at ~:10226-10230 catches only
  `Yojson.Json_error`/`Sys_error`. All four citations real.
- Fix (`dfba85fe4`, backend.ml): at all three sites the `Yojson.Safe.from_file`
  call is wrapped in a narrow `try Ok … with Yojson.Json_error msg | Sys_error
  msg -> Error msg`; the schema walk now runs outside any catch. Exactly the
  packet's fix and the M53 law.
- Regression tests (`test_defect_e14_{verifier_output,proof_output,replay_input}_verdicts`):
  pin verdict classification for all three exported validators — unparseable →
  invalid-json; parseable non-object/mismatched → its own schema code, never
  invalid-json; valid → accepted; plus a Sys_error case (a directory path)
  staying invalid-json. Fail-before: **honestly absent and justified** — the
  commit discloses that these tests pass pre-fix too because every body helper
  is total (verified by the worker's scan), so the pre/post difference is
  observable only for genuine internal bugs, not synthesizable through the
  public seam. This satisfies the review law's "absence honestly justified"
  clause; the tests still pin the classification the fix establishes.

### DEF-E-15 [MEDIUM] partial IrSource promotion wedges the output directory — verified-fix+test
- Citation at pin (backend.ml:4385-4479): `promote_one` rolls back only the
  failing circuit's text artifact; the outer `with exn ->` calls
  `no_promotion "promotion-failed"` without removing circuits already promoted
  by earlier `List.map promote_one` steps. Real.
- Fix (`b3f8e0bac`): `promoted_paths_ref` records each successful circuit's
  two artifact paths (updated only after both atomic copies succeed); the
  failure handler does `List.iter remove_file_if_exists !promoted_paths_ref`.
  Minimal and exactly the packet's fix.
- Test (`test_defect_e15_partial_promotion_rolls_back`): circuit b's candidate
  map is a directory (preflight's `Sys.file_exists` accepts it; the atomic
  copy raises Sys_error reading it) after circuit a promoted; asserts
  promotion-failed, zero leftovers via `official_direct_existing_artifacts`,
  then repairs b and asserts the retry reaches promotion-succeeded with 4
  promoted paths. Fail-before statically verified: pre-fix, a's two artifacts
  survive → the `[]` leftovers assertion fails.

### DEF-E-16 [MEDIUM] trailing-slash `output_dir` spurious failure — verified-fix+test
- Citation at pin (backend.ml:183-197): `relative_path` prefix is
  `root ^ Filename.dir_sep` while `files_under` builds paths with
  `Filename.concat`. Real.
- Fix (`4975a065d`): strips all trailing separators from root (a bare "/"
  stays the single separator) before building the prefix. Exactly the packet's
  fix.
- Test (`test_defect_e16_trailing_slash_output_dir`): asserts
  `relative_path`/`files_under` return `contract/contract.uplc` under a
  trailing-slash root, plain root unchanged, and `root:"/"` on `/bin/sh` →
  `bin/sh`. Fail-before statically verified: pre-fix the doubled separator
  never matches, so the first assert_equal receives the unstripped absolute
  path and fails.

### DEF-E-17 [LOW] toolchain stdout/stderr captures leaked, stderr discarded — verified-fix+test
- Citations at pin: `version_probe_json` (~:14725) deletes only the stdout
  capture (`_err_path` leaked, 8 probes/compile); `run_compact_command`
  (~:14902) and `run_compactc_command` (~:14935) abandon both `_compact_out`
  and `_compact_err`. Real.
- Fix (`58e9ca792`): both captures read and deleted on every path in all
  three functions; new `tool_failure_message` surfaces trimmed stderr
  (bounded 2000 chars) in the failed-toolchain report. Exactly the packet's
  fix.
- Test (`test_defect_e17_toolchain_temp_files_cleaned`): redirects
  `Filename.set_temp_dir_name` (the captures use
  `Filename.temp_file "cabol-midnight-tool-…"/"cabol-zkir-validator-…"`,
  confirmed at backend.ml:3905/3987-3988), runs a failing and a succeeding
  fake compact plus a version probe, asserts "compact boom" reaches the
  manifest, exit code text retained, and zero capture-named leftovers.
  Fail-before statically verified on both axes (leak + missing stderr).

### DEF-E-18 [LOW] timeout SIGKILLs only the shell — verified-fix+test (with Finding 1)
- Citation at pin (backend.ml:3896): the deadline path is
  `try Unix.kill pid Sys.sigkill with _ -> ()` — shell only. Real.
- Fix (`c8d54b898`): before killing the shell, captures its live descendants
  via `pgrep -P`, kills the captured tree bottom-up (bounded depth 4), then
  kills the shell; pgrep unavailability degrades to the plain shell kill.
  The packet's preferred process-group option is not reachable (no
  `Unix.setpgid` binding in this toolchain, no C-stub surface in
  src/midnight) — credible; the best-effort limitation is documented
  in-code. This implements the packet's fallback intent (kill the real
  tool) by another mechanism; the "document the simple-command limitation"
  arm alone would have been weaker than what shipped.
- Test (`test_defect_e18_timeout_kills_process_group`): unique-length
  backgrounded sleep under `… >/dev/null 2>&1 & wait`, bounded at 2s,
  asserts exit 124 and polls `/usr/bin/pgrep -f 'slee[p] N'` for absence.
  Fail-before: the sleep survives pre-fix → the pgrep poll finds it →
  assert_bool fails; the commit also honestly reports the pre-fix run left
  an orphan that had to be killed manually. Genuine, mechanism-consistent.
- See Finding 1: the test's header comment describes the rejected
  setpgid/process-group design, not the shipped pgrep-based one.

### DEF-E-19 [LOW] unbounded recursion / quadratic blowup from source-controlled widths — verified-fix+test
- Citations at pin (backend.ml:437-448, 8410-8423): non-tail `repeat_int`;
  `decimal_power_of_two` builds 2^bits by repeated `decimal_double`;
  `decimal_string_fits_uint_bits` constructs the full table. Real.
- Fix (`7466b0160`): `repeat_int` iterative; widths above a 1 MiB cap
  (`proof_field_width_cap`) degrade to `None`; `decimal_power_of_two`
  memoized; `decimal_string_fits_uint_bits` decides arithmetically when
  `bits >= (10*digits)/3 + 2`. I checked the bound: an L-digit literal is
  < 10^L ≤ 2^bits whenever bits ≥ L·log2(10) ≈ 3.322·L, and
  floor(10L/3)+2 ≥ 3.333·L+1 > 3.322·L for all L ≥ 1 — the shortcut is sound.
- Test (`test_defect_e19_source_controlled_widths_bounded`): 500k iterative
  repeat_int, 100M width → None, 69 → Some [7;31;31], exponent-100k fit
  check under 1s, plus exact boundary cases (max uint64 fits 64, 2^64 does
  not, 2^63 vs 63 bits). Fail-before statically verified: pre-fix the 100M
  width drives `repeat_int` ~3.2M frames → Stack_overflow; the 100k-exponent
  check is quadratic pre-fix and blows the 1s bound.

### DEF-E-20 [HIGH] witness-callback return width divergence → memory-slot aliasing — verified-fix+test
- Citations at pin (direct_zkir_emit.ml): count side ~:11468-11547 builds
  `num_inputs` from `proof_input_widths` where witness returns contribute the
  tuple's `widths`; `initialize_proof_inputs` ~:4698 allocates by a separate
  arm walk; the returned count is `ignore`d at ~:11547. Real.
- Fix (`3e53f9105`): new `wire_proof_input_plan` (arms: static-length-only /
  byte-split-only / vector collection / vector return / map-shaped /
  native-field / raw-data / scalar) shared by both sides —
  `wire_proof_input_plan_widths` feeds the count, `initialize_wire` feeds the
  allocator (with the `public-input-byte-split` binding override preserved);
  witness-return rows now charge the plan's widths, not the tuple's chunked
  widths; and `official_ir_source_candidate_json` fails closed with
  `official-irsource-proof-input-count-mismatch:declared=D:allocated=A` when
  `initialize_proof_inputs`' returned count ≠ `num_inputs`. I verified the
  `~public` flags agree between the count side (public/ledger `true`,
  witness returns `false`) and the allocation call sites
  (direct_zkir_emit.ml:4784, 4861-4865), and that `initialize_proof_inputs`
  has exactly one caller (the checked site). Exactly the packet's fix.
- Test (`test_defect_e20_witness_bytes64_split_only_num_inputs`): hand-built
  circuit — host call returning Bytes<64> consumed only by an index-access
  byte receiver — asserts ir-source `num_inputs = 65` and 64 `fieldIndices`
  under the byte-split binding rows. Fail-before statically verified: pre-fix
  the count charges the chunked tuple widths (3) + native index (1) = 4 ≠ 65.

### DEF-E-21 [MEDIUM] plan/emit readiness disagreement — verified-fix+test (D-5; with Finding 2)
- Citations at pin: `direct_zkir_plan.ml:795-817`
  (`data_constr_call_unsupported_reasons` can return `[]`) and :1489-1503
  (`binary_op_unsupported_reasons` reports Uint<64> `+ - * /` supported) vs
  emit-side unconditional `official-irsource-data-constr-semantics-not-lowered`
  (pin emit :4382/:8045-8047, still unconditional at HEAD
  direct_zkir_emit.ml:4385-4387, :8052) and the range-policy blocker (pin
  :7420, HEAD :7429). All real.
- Fix (`24725a4ae`): new `expression_emit_refusal_reasons` in the plan walk
  (data-constr calls → the unconditional blocker; Uint<64> arithmetic outside
  the constant-fold / bounded ±delta shapes → the range-policy reason, shape
  analysis in `uint64_arithmetic_shape_reasons`), and `emitterReadiness` gains
  `emitAlignedUnsupportedReasons` + `emitAlignedAllExpressionsSupported`
  (false when any staged expression would be refused), while the staging
  partition is deliberately unchanged. The worker documents why folding the
  refusals into the staging reasons de-stages circuits and breaks the staged
  evidence chain (18 existing tests) — the packet's D-5 intent (plan reports
  the same unsupported reasons) is delivered via the emit-aligned fields.
  Adjudication in Finding 2: this is a defensible but partial reading of
  D-5's decided text.
- Tests (`test_defect_e21_data_constr_plan_matches_emit`,
  `test_defect_e21_plan_reports_generic_uint_arithmetic_refusal`): real CABOL
  sources lowered and rendered; assert the refusal reason string, the flipped
  emit-aligned flag, AND the preserved staging claim. Fail-before statically
  verified: pre-fix the plan JSON has no `emitAligned*` fields at all.

### DEF-E-22 [MEDIUM] comparison top-level `status` ignores byte mismatches — verified-fix+test
- Citation at pin (direct_zkir_comparison.ml:1704-1720): `top_status` derives
  only from `states` (pipeline position). Real.
- Fix (`77dd850f9`): takes the packet's option 1 — a recorded
  `comparisonResult = "byte-mismatch"` on any row makes top status
  `byte-mismatch-present`, taking precedence over pipeline position; rows keep
  state and verdict separately.
- Tests: the existing mixed-bulletin test is updated from pinning the
  defective `ready-for-byte-comparison` to `byte-mismatch-present` (the old
  expectation was the bug), plus a dedicated test
  (`test_defect_e22_top_status_surfaces_byte_mismatch`) that renders the same
  fixture with matching vs swapped managed zkir and asserts
  match → ready-for-byte-comparison, mismatch → byte-mismatch-present with the
  row still recording position and verdict. Fail-before statically verified.

### DEF-E-23 [LOW] retry loop re-emits producers — verified-fix+test
- Citation at pin (direct_zkir_emit.ml:10512, 10564-10612):
  `lower_expression_dependencies_for_operation` creates its dedupe Hashtbl
  fresh per call, and `lower_ir_source_instructions`' retry loop re-runs
  deferred operations. Real.
- Fix (`6a44e8361`): one table per `lower_ir_source_instructions` run,
  threaded through `lower_ir_source_operation` →
  `lower_expression_dependencies_for_operation` via an optional `~lowered`
  parameter, declared in the .mli. Exactly the packet's fix ("persist the
  lowered table across passes").
- Test (`test_defect_e23_retry_pass_does_not_reemit_producers`): uses the
  existing `guarded_uint_delta_source` fixture (helper confirmed at
  test_midnight.ml:28909) in the reversed-add shape that forces a deferred
  retry pass, and pins the deduped stream at 25 instructions / 9 `load_imm`
  (pre-fix sizes 27/10 documented in the test). Fail-before: count
  assertions fail pre-fix per the worker's verified run; mechanism-consistent
  (I did not re-run it).

### DEF-E-24 [LOW] `render` drops `?source_raw_artifact` — verified-fix+test
- Citation at pin (direct_zkir_comparison.ml:2385-2395 vs :2137): at the pin,
  `render` has no `?source_raw_artifact` while `to_yojson` accepts it. Real.
- Fix (`2e75c8ca6`): adds and forwards the parameter; declared in the .mli.
  Exactly the packet's fix (one line of plumbing).
- Test (`test_defect_e24_render_forwards_source_raw_artifact`): renders with a
  custom raw-artifact name and asserts `rawArtifactArtifact` carries it.
  Fail-before is the typecheck failure (the label does not exist pre-fix —
  confirmed at the pin) — a legitimate and honestly-stated fail-before for a
  plumbing fix.

### DEF-E-25 [LOW] `expr_read_reasons` stub — verified-fix+test (packet option 2)
- Citation at pin (direct_zkir_boundary.ml:236, :248):
  `expr_read_reasons _witness_names _expr = []` and
  `assignment_target_reasons ledger_names _witness_names …`. Real.
- Fix (`46e04e9fa`): the packet's second option — witness reads are
  intentionally direct-eligible (consistent with `host_call_return_reasons`,
  where a witness reference is the eligible outcome), so the misleading
  parameter is dropped from both functions (all call sites updated, .mli
  updated) and the intent documented in .ml/.mli.
- Test (`test_defect_e25_witness_reads_are_direct_eligible`): pins the
  semantics — witness reads/writes contribute no ineligibility reasons
  (`direct_ineligibility_reasons` returns `[]` for the witness-only circuit),
  and a ledger target without disclosure still yields `ledger-state`.
  Fail-before is impossible by construction (behavior unchanged by design) —
  honestly disclosed in the commit; the test guards the documented intent.
- The worker honestly flags the uncited twin stub at
  direct_zkir_plan.ml:258/:270 — see Finding 3.

### DEF-E-26 [LOW] Compact string emission escaping gaps — verified-fix+test
- Citations at pin: compact_gen.ml:63 (`pad(%s, "%s")` with the payload
  spliced raw), :428-429 (`String.escaped` for the reject message),
  midnight_ir.ml:877-887 (`String.escaped` in `literal_to_compact`). All real.
- Fix (`b940c45f7`): new shared `Midnight_ir.compact_string_escaped`
  (backslash, quote, control and non-ASCII bytes as `\xHH`; printable ASCII
  verbatim), exported in midnight_ir.mli, used at all three sites. Exactly the
  packet's fix ("one shared Compact-literal escaper used at all three sites").
- Tests (`test_defect_e26_compact_string_escaping`): unit pins for the escaper
  (quote, backslash, `\xe9`, printable passthrough) and `literal_to_compact`
  outputs, plus an end-to-end fixture (VALUE literal with embedded quote,
  MOVE with backslash, REJECT with quotes) pinning the emitted pad/assert
  lines. Honest note in the commit: the end-to-end assertions use
  printable-ASCII inputs where old `String.escaped` coincidentally agrees, so
  they also pass pre-fix; the distinguishable inputs (control/non-ASCII) are
  pinned at the unit level, where pre-fix the build fails (the function did
  not exist). Fail-before is therefore build-level + unit-level; a
  `literal_to_compact`-level pin on a control character (pre-fix
  `String.escaped` → `\ddd` decimal, post-fix `\xHH`) would have been a
  stronger behavioral fail-before — noted, not blocking.

### DEF-E-27 [LOW] `witness_declarations` keeps first signature for duplicate targets — verified-fix+test
- Citation at pin (compact_gen.ml:124-137): `unique_by (fun (target,_,_,_) ->
  target)` keeps the first call's signature. Real.
- Fix (`397ad03b6`): resolves return types first, then keeps the first
  signature per target and **rejects conflicting signatures** with
  `MIDNIGHT-WITNESS-SIGNATURE-CONFLICT: …` naming both signatures — a blend of
  the packet's options 1 and 3. The compact-level guard raises a bare
  `Failure` (see Finding 6); the primary gate is the source lowering's
  existing located `MIDNIGHT-WITNESS-001` diagnostic.
- Test (`test_defect_e27_witness_signature_conflict_is_rejected`): three
  layers — the source-level MIDNIGHT-WITNESS-001 message for a conflicting
  two-call fixture (exact text asserted), the compact-level refusal for
  `{ ir with diagnostics = [] }` (fail-before statically verified: pre-fix
  `witness_declarations` cannot raise, so the test hits its
  `assert_failure "…were not rejected"` branch), and a consistent two-call
  fixture still collapsing to one declaration.

### DEF-E-28 [LOW] replay skipped counts exclude erroring unsupported files — verified-fix+test
- Citations at pin (replay_file.ml:5437-5442, 5511-5512):
  `skipped_count` requires `artifact_kind = Unsupported && file.errors = []`,
  and `skippedJsonCount`/`skippedFileCount`/`unsupportedFileCount` all project
  it. Real.
- Fix (`969ac0540`): the packet's first option — count by artifact kind
  regardless of errors; `invalid_count` still tracks the error side.
- Test (`test_defect_e28_skipped_counts_include_erroring_unsupported`): a
  directory holding a well-formed non-replay JSON and a malformed JSON;
  asserts total 2, supported 0, skipped 2 (both files), invalid 1 (the broken
  one), supported+skipped partitions the total, and the broken row keeps
  `"status": "invalid-json"`. Fail-before statically verified: pre-fix
  skipped = 1 ≠ 2.

### DEF-E-29 [LOW] nested circuit exit detection — verified-fix+test (honest reframing; see Finding 7)
- Citation at pin (compact_gen.ml:473-487): `has_exit` is a top-level
  `List.exists (function ExitCircuit _ | Return _ -> …)` over `circuit.body`,
  used at :487 to decide the compensating `return [];`. Real.
- Fix (`1422ac6e4`): the packet's first option — recursive
  `has_exit_statement` walking If branches; compensating append stays for
  genuinely exit-less unit circuits; non-unit circuits render exactly as
  before. The worker first implemented the packet's second option (refuse
  non-unit circuits with branch-only returns) and REFUTED it with evidence:
  the replay-schema generated-property pipeline synthesizes choose-style
  Uint<64> circuits with branch-only returns and failed under the refusal.
  I verified the refutation artifacts exist: `GENERATED-PROPERTY-FAILED` at
  test/property/test_generated_properties.ml:26182, and choose-style /
  branch-only-return fixtures at test/property/generated_model.ml:5869
  ("IF SELECTOR EQUAL 1") and :11445-11446 (GOBACK RETURNING only inside
  IF/ELSE). The packet's stated harm direction ("non-unit circuit … emits no
  return") was not reproducible as described — the actual harm was the
  redundant compensating `return [];` on unit circuits with nested exits,
  which is what the fix and test address.
- Test (`test_defect_e29_nested_exit_is_detected`): unit circuit with
  branch-only EXIT-CIRCUIT pins exactly one `return [];` (pre-fix: two —
  fail-before), and a non-unit branch-only-return circuit still renders its
  `return in_value;` (pinning the property-pipeline counterexample).

## WO not_reproduced / withdrawn items

None of DEF-E-14..E-29 was marked NOT-REPRODUCED or withdrawn; all 16 shipped
as fixes. The nearest cases, adjudicated above: E-29's harm was reframed (not
reproduced *as described in the packet*, with concrete refutation evidence —
honest and sufficient); E-14, E-24, E-25, E-26 carry disclosed fail-before
limitations rather than withdrawn fixes. No separate WO report file exists in
the tree (packet §2 rule 7 reports through the lane report; the per-DEF
report is the commit message, each naming its DEF id per rule 4 — all 16
comply, no attribution trailers).

## Gate-claim consistency

- Every per-commit claim I could check statically is consistent with the
  diff: the fail-before mechanisms cited above follow from the pre-fix code
  at the pin/base and the new assertions; the E-27 pre-fix failure message
  quoted in the commit ("conflicting witness signatures were not rejected")
  is the test's own assert_failure text; E-20's pre-fix "4 declared vs 65
  allocated" follows from the chunked-vs-per-byte width arms; E-18's orphan
  narrative matches the pre-fix shell-only SIGKILL.
- Scope consistency: the range touches only `src/midnight/*` +
  `test/test_midnight.ml`; no examples/, scripts/, Makefile, or corpus paths;
  no golden regenerations claimed or present; no commit carries attribution
  trailers.
- Test wiring: `defect_remediation_e2_tests` (test_midnight.ml:64222) is
  registered in the suite under "defect remediation packet 2026-09-27
  (WO-E2)" (:64269) with one entry per DEF (two for E-21, three for E-14) —
  18 test entries total, matching the 16 DEFs.
- All test-called entry points are exported from their .mli files
  (backend.mli:76-77, 155-156, 574, 1016, 2285, 2338, 2766, 3663, 3709, 1820;
  compact_gen.mli:41; midnight_ir.mli:278-279; replay_file.mli:1101;
  direct_zkir_comparison.mli render; direct_zkir_boundary.mli).
- I did NOT re-run the gates (see below); "suite green / verified failing
  pre-fix" remains the worker's claim, internally consistent with everything
  I checked.

## What I did NOT check

- `dune build -j 1` and the midnight package tests / full suite — the review
  rules forbid running them here. Exact commands I would run:
  `dune build -j 1 @src/midnight` and
  `dune runtest src/midnight test -j 1` (or the package equivalent the
  worker used), plus
  `dune runtest test/property` for the E-29-relevant generated properties.
- Re-executing the fail-before demonstrations (checking out the pre-fix
  source and running the new tests against it). All fail-before adjudications
  above are static readings of the pre-fix code vs the assertions; the
  worker's "verified failing against the pre-fix source" claims were not
  independently reproduced.
- The E-21 claim that folding emit refusals into staging reasons breaks 18
  existing tests (the experiment was not re-run; 35 matches for
  allExpressionsSupported/emitAligned in test_midnight.ml are consistent with
  many pinned staging claims).
- E-18's live process-tree behavior (pgrep descendant capture on a real
  compound command) — assessed by reading the code only.
- DEF-E-30/E-31 and any WO-G probe work — out of scope for this WO.
- Working-tree state beyond the reviewed commits (uncommitted modifications
  present in the checkout were ignored, per packet §1's treatment of WIP).

## Findings

1. **E-18 test comment drift** — test/test_midnight.ml:63406 says "The child
   now runs in its own process group (setpgid at spawn) and the deadline kill
   signals the group", but the shipped fix is the pgrep -P descendant-tree
   kill (src/midnight/backend.ml, `run_shell_command_bounded` timeout path);
   the commit message correctly says setpgid is not reachable. Fix the
   comment in a later pass (cosmetic; no behavioral impact).
2. **E-21 implements D-5 additively, not correctively** — the original
   optimistic fields remain: `allExpressionsSupported` still reads true for
   circuits the emitter refuses, and its downstream consumers still read that
   key (src/midnight/direct_zkir_draft.ml:560,
   src/midnight/direct_zkir_comparison.ml:233). The alignment is delivered
   via the new `emitAligned*` pair. Additionally, the plan-side mirror
   (`expression_emit_refusal_reasons` + `uint64_arithmetic_shape_reasons`)
   covers only the unconditional emit refusals: conditional refusals such as
   bounded ±delta range-too-wide (src/midnight/direct_zkir_emit.ml:7452-7460)
   are not mirrored, so `emitAlignedAllExpressionsSupported` can still be
   true for an expression the emitter conditionally refuses. Acceptable as a
   first step with the staging constraint documented, but a future pass
   should either migrate consumers to the emit-aligned fields or derive the
   plan reasons from the emit code directly instead of a hand mirror.
3. **E-25 twin stub left in place** — `expr_read_reasons _witness_names _expr
   = []` and `assignment_target_reasons … _witness_names` remain at
   src/midnight/direct_zkir_plan.ml:258/:270 (same misleading-parameter shape
   as the cited boundary stub). The worker honestly flagged it as uncited by
   the packet and coupled to circuit staging (same coupling as E-21);
   recorded here so it is not lost.
4. **E-14 fail-before absent, honestly justified** — the verdict-classification
   tests pass pre-fix (body helpers are total; the misreporting only
   manifested for genuine internal bugs, not synthesizable through the public
   seam). Disclosed in the commit message and in the test comment. Meets the
   review law's "absence honestly justified" bar; noting it for the record.
5. **E-26 end-to-end assertions are not fail-before** — printable-ASCII
   inputs make old `String.escaped` coincide with the new escaper (disclosed).
   The behavioral difference (control/non-ASCII → `\xHH` vs OCaml `\ddd`/
   named escapes) is pinned only at the unit level; a
   `literal_to_compact "\t"`-style pin would fail pre-fix behaviorally.
   Not blocking; the shared escaper itself is directly pinned.
6. **E-27 compact-level backstop is a bare `Failure`** — the conflict guard
   in `witness_declarations` raises `Failure "MIDNIGHT-WITNESS-SIGNATURE-
   CONFLICT: …"` rather than a located diagnostic. Acceptable as a backstop
   because the source lowering already rejects conflicting calls with the
   located MIDNIGHT-WITNESS-001 diagnostic (primary gate, asserted by the
   test); a render-time raise should ideally flow through the diagnostic
   channel if it ever fires in production.
7. **E-29 packet description vs shipped reality** — the packet's harm
   direction ("non-unit circuit with Return only inside an If emits no
   return") was not reproduced as stated; the mechanism at the pin only
   appends the compensating return for unit circuits, so the real defect was
   the redundant `return [];` on unit circuits with nested exits. The worker
   shipped the packet's option 1 and refuted option 2 with verifiable
   in-tree evidence (test/property/test_generated_properties.ml:26182,
   generated_model.ml:5869/:11445-11446). Honest and sufficient; the packet
   text, not the code, was wrong.

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), reasoning max,
fresh context, dispatched 2026-09-28 as the defect-remediation r1 per-WO
reviewer for WO-E2 per packet §2 rule 1 and the user's 2026-09-28 review-
provider direction (fourth substitution, CLAUDE.md). Reviewer is not the
author of the reviewed commits.

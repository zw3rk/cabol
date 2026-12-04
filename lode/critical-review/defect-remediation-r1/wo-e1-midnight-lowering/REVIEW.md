# WO-E1 (midnight) defect-remediation r1 review — DEF-E-01..E-13

**VERDICT: ACCEPT**

- Reviewed diff range: `e1ba36ea5..6c64678d4` (WO-E1 commits `caaaa1ad5`,
  `dbd1cf293`, `c3e5b826c`, `f6a4720c9`, `6c64678d4`; the interleaved
  `0ecd2b1d0` DEF-B commit is a different work order and out of scope).
- Audit pin: `4bb9e39c4e750112415365345b379ce2a02b9e9f` (packet §1). All
  citation checks below ran `git show 4bb9e39c…:<path>` against the cited
  line ranges.
- Scope actually touched (verified via
  `git diff e1ba36ea5..6c64678d4 --stat -- src/ test/ scripts/ examples/ Makefile`):
  `src/midnight/{midnight_ir.ml,midnight_ir.mli,compact_gen.ml,input_adapter.ml,direct_zkir_boundary.ml,backend.ml,backend.mli}`,
  `test/test_midnight.ml`, and
  `test/golden/midnight/privacy_bulletin_board/contract.midnight-abi.json.golden`
  — exactly the WO's paths, nothing else in scope.
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md); date 2026-09-28; defect-remediation r1 per-WO review
  (packet §2 rule 1). Reviewer is not the author of the WO commits.

## Per-DEF verification

### DEF-E-01 [HIGH] exponential INSPECT/STRING lowering blow-up — VERIFIED (fix + tests)
- **Citation at pin:** real. `runtime_inspect_count_expression` at
  `src/midnight/midnight_ir.ml:10412-10432` inlines `count_from` into BOTH
  ternary branches (`on_hit` embeds `count_from (idx + needle_width)`,
  `on_miss` embeds `count_from (idx + 1)`) → text doubles per position; the
  replacement twin `runtime_inspect_replacement_expression` (:10484-10582)
  and both dynamic-loop twins (:5898-5918, :5938-6028) have the identical
  shape; `runtime_string_width_combinations` (:11018 region) and
  `dynamic_loop_runtime_string_combinations_up_to` (:4661 region) enumerate
  unbounded.
- **Fix (caaaa1ad5):** `runtime_inspect_count_statements` /
  `runtime_inspect_replacement_statements` (+ dynamic-loop twins): scans of
  ≤ `max_inline_inspect_positions = 8` keep the inline expression; wider
  scans bind one `Assign` temporary per scan position
  (`inspect_count_<i>` / `inspect_repl_<i>` via `fresh_loop_temp env`), so
  emitted source grows linearly. All four callers (runtime + dynamic-loop,
  tallying + replacing) thread the prelude statements — read in the diff
  (e.g. `lower_inspect_tallying` now returns `count_prelude @ assign_stmts`;
  `lower_dynamic_loop_inspect_replacing` threads `replacement_prelude`).
  Combination enumeration capped: `runtime_string_width_combinations_bounded`
  / `runtime_string_combinations_up_to_bounded` (+ dynamic-loop twins) with
  `max_runtime_string_combinations = 256`, raising
  `String_combination_cap_exceeded` → located `MIDNIGHT-SIZE-002` diagnostic
  at all four lowering sites (verified call sites at 5117/5223/11895/11937
  in the fixed file). Matches the packet's Fix (temp bindings; cap + fall
  back with a diagnostic — both implemented).
- **Tests:** `test_defect_e1_runtime_inspect_tallying_is_linear` (PIC X(32)
  runtime needle: asserts no diagnostics, temp names `__inspect_count_0_`
  and `__inspect_count_31_` present, exactly 32 `slice<1>(` occurrences,
  output < 50,000 chars) and `test_defect_e1_runtime_inspect_replacing_is_linear`
  (< 80,000 chars). These assert the packet's acceptance verbatim (bounded
  compile, linear growth).
- **Fail-before:** pre-fix width-32/needle-1 recursion inlines 2³² copies —
  the worker's commit message honestly says the E-01 trigger pre-fix *hangs*
  the lowering (not "fails an assertion"); my read of the pin recursion
  confirms the exponential shape, so a pre-fix run cannot complete. Fail-before
  holds in the strongest sense.

### DEF-E-02 [HIGH] STRING/UNSTRING undeclared target silently compiles to nothing — VERIFIED (fix + tests)
- **Citation at pin:** real. `| None, _ -> []` at `midnight_ir.ml:11747`
  (target_type_diags) and the catch-all `| _ -> ([], …)` at :11880; UNSTRING
  arm `| None, _ -> []` in the static path; dynamic-loop arms do diagnose
  (:5122-5126/:5237-5241 region).
- **Fix:** new `string_target_undeclared_diagnostic` (MIDNIGHT-STRING-004)
  and `unstring_target_undeclared_diagnostic` (MIDNIGHT-UNSTRING-005), wired
  into both `None` arms — exactly the packet's Fix (mirror the dynamic-loop
  diagnostics).
- **Tests:** `test_defect_e2_{string,unstring}_undeclared_target_is_diagnosed`
  assert the exact new codes via `has_diagnostic_code`; the codes did not
  exist pre-fix, so both tests fail their assertions pre-fix. Fail-before
  mechanism confirmed by reading (diagnostic codes absent at pin).

### DEF-E-03 [HIGH] uninitialized WS `Bytes<N>` statically modeled as `""` — VERIFIED (fix + tests)
- **Citation at pin:** real. `midnight_ir.ml:1940-1948` —
  `KindBytes _ -> Hashtbl.replace static_values decl.compact_name ""`;
  runtime default is the padded zero default (`compact_gen.ml:47-49`
  `zero_bytes_for_type` = `pad(N, "")`; `compact_default_value_for_decl`
  :78-81).
- **Fix:** `create_privacy_env` stores `String.make width '\000'` — the
  packet's option (a) verbatim.
- **Tests:** `test_defect_e3_uninitialized_bytes_static_width_agrees` (STRING
  of an untouched PIC X(2) source into PIC X(2) target: asserts zero
  diagnostics and `pad(2, "\000\000")` in the Compact). Pre-fix the static
  piece width was 0 vs target 2 → width diagnostic → assertion fails. Also:
  the pre-existing `STRING-POINTER-DYNAMIC-TARGET` test was flipped from
  expecting MIDNIGHT-STRING-003 to expecting no diagnostics + the
  zero-padded rewrite — honestly called out in the test commit message as
  the E-03 symptom (the old expectation pinned the bug). Fail-before holds
  for both.

### DEF-E-04 [MEDIUM] `pic_width "XXX" = Some 1` — VERIFIED (fix + tests)
- **Citation at pin:** real. `midnight_ir.ml:422-438` — paren-less arm
  returns `Some 1` for `pic.[0] ∈ {'X','9'}`; consumer
  `compact_type_of_description` (:466-473) uses it for `Bytes<N>`.
- **Fix:** counts the run of the leading picture char (`count 0`); "XXX" →
  Some 3, "999" → Some 3, "X(4)" unchanged. Matches the packet's Fix.
- **Test:** direct `pic_width` unit assertions (Some 3 / Some 3 / Some 4)
  plus end-to-end `PIC XXX` → `Bytes<3>` declaration check. Pre-fix
  `Some 1`/`Bytes<1>` → `assert_equal` fails. `pic_width` was already
  exported at the pin (mli:235), so the test compiles pre-fix and fails its
  assertion — clean fail-before.

### DEF-E-05 [MEDIUM] lowercase x-pictures mistyped as `Uint<64>` — VERIFIED (fix + tests)
- **Citation at pin:** real. guard `pic.[0] = 'X'` (uppercase-only) with
  fallthrough `| Some _, _ -> Uint<64>`; `boolean_picture` uppercases for
  its own comparison.
- **Fix:** `Char.uppercase_ascii pic.[0] = 'X'` — the packet's Fix verbatim.
- **Test:** `PIC x(32)` → `Bytes<32>`; pre-fix `Uint<64>` → fails.

### DEF-E-06 [MEDIUM/LOW] HostCall RETURNING name drift — VERIFIED (fix + tests)
- **Citation at pin:** real. `midnight_ir.ml:12495-12498` builds the
  returning expression from `compact_name_of_identifier id` while
  `assign_unique_compact_names` (:555-571) uniquifies duplicates and the
  sibling arms resolve via `find_decl`.
- **Fix:** resolve `find_decl declarations id` and use `d.compact_name`
  (fallback to the old spelling when not found) — the packet's Fix verbatim.
- **Test:** two duplicate `SECRET-KEY` decls under different groups; asserts
  the uniquified `group_a_secret_key: Bytes<4> = get_local_witness()` is
  emitted and the raw duplicate spelling absent. Pre-fix the raw source
  spelling was emitted → `assert_contains` fails.

### DEF-E-07 [MEDIUM/LOW] 88-level condition values not padded — VERIFIED (fix + tests)
- **Citation at pin:** mechanism confirmed at the two comparison emitters
  `compact_of_condition` (:1154-1167) and `compact_of_condition_static`
  (:8243-8260), which render `literal_to_compact c.condition_value` with no
  `~expected_type` (`literal_to_compact ?expected_type` at :874 pads when
  given a type). Note: the packet's secondary range :934-944 is line-drifted
  at the pin (it shows the crypto signature table); the primary sites are
  real and are what the fix changes. Minor citation drift, defect real.
- **Fix:** new `condition_value_compact` resolves the condition's field decl
  and renders at the field's Compact type (`pad(N, "…")`) at both emitters.
  Matches the packet's Fix (pad to `bytes_width`).
- **Test:** `88 APPROVED VALUE "Y"` under `PIC X(4)`: asserts
  `== pad(4, "Y")` present and bare `== "Y"` absent. Pre-fix emitted
  `== "Y"` → both assertions fail. Clean fail-before.

### DEF-E-08 [LOW] empty literal STRING delimiter: static accepts — VERIFIED (fix + tests)
- **Citation at pin:** real. `find_substring_from` (`midnight_ir.ml:9462-9466`)
  returns `Some 0` for an empty needle, and `static_string_piece` (:9534)
  then yields `Some ""` with `delimiter_diags`' `Some (DelimitedBy _), Some _ -> []`
  arm accepting silently — read at the pin.
- **Fix:** `lower_string_piece` computes `static_delimiter_is_empty` and
  routes to the existing `string_delimiter_diagnostic` (MIDNIGHT-STRING-001)
  — the packet's Fix (reject empty delimiters uniformly; reuses the existing
  static refusal code).
- **Test:** calls `lower_string_piece` directly with `DelimitedBy (OpLiteral "")`
  and asserts a MIDNIGHT-STRING-001 diagnostic. Pre-fix that arm produced no
  diagnostic → fails. `lower_string_piece` was already exported at the pin
  (mli:1962), so the test compiles pre-fix.

### DEF-E-09 [LOW] no digit-count guard on numeric pictures — VERIFIED (fix + tests)
- **Citation at pin:** real. `compact_type_of_description` fallthrough
  `| Some _, _ -> Uint<64>` regardless of digit count.
- **Fix:** `numeric_picture_digit_count` (handles bare runs, `S` sign,
  `(n)` groups) + `validate_declaration_numeric_width` emitting
  MIDNIGHT-TYPE-007 for >19 digits, wired into `lower_program`'s diagnostic
  list; intentionally-wide shapes excluded by construction (only pictures
  whose compact type already resolved to `Uint<64>` are guarded). The packet
  asked for the check "in `compact_type_of_description`"; it is implemented
  as a sibling validation pass feeding the same diagnostic stream — same
  effect, acceptable.
- **Test:** PIC 9(20) → MIDNIGHT-TYPE-007 present; PIC 9(19) → absent.
  Code did not exist pre-fix → fails pre-fix.

### DEF-E-10 [HIGH] `rewrite_aliases` rewrites inside string literals — VERIFIED (fix + tests)
- **Citation at pin:** real. `compact_gen.ml:243` — `if ch = '"' then loop (copy_string i)`
  calls `copy_string` AT the quote (it returns `i+1` immediately after
  copying the quote), so the body is rescanned as code; sibling
  `identifiers_in_compact` correctly calls `skip_string (i + 1)`.
- **Fix (dbd1cf293):** copy the opening quote into the buffer, then
  `loop (copy_string (i + 1))` — the packet's Fix verbatim; `copy_string`
  was already escape-aware.
- **Test:** `MOVE "cnt" TO MSG` with `CNT` assigned twice (alias `cnt__1`);
  asserts `const cnt__1` exists (alias machinery engaged), the literal stays
  `pad(8, "cnt")`, and — the discriminating assertion —
  `pad(8, "cnt__1")` is absent (note `pad(8, "cnt")` alone would be a
  substring of the broken output, so the `assert_not_contains` is what
  fails pre-fix; it does fail). Clean fail-before.

### DEF-E-11 [MEDIUM] `usage_of_abi_row` field-name drift — VERIFIED (fix + tests)
- **Citation at pin:** real. Reader `input_adapter.ml:391-395` looks up
  `"ByteLengthPolicy"` (producers emit `"byteLengthPolicy"`,
  `direct_zkir_boundary.ml:97`) and the prefixed fallback
  `"return" ^ "usage"` = `"returnusage"` matches nothing; at the pin,
  return-prefixed rows carry `returnByteLengthPolicy` (:1412, from the
  `return ^ capitalize` mapping) but no usage field at all, so raw-data
  Field returns lose their Data usage — exactly the packet's consequence.
- **Fix (c3e5b826c):** reader uses `byteLengthPolicy`/`usage` unprefixed and
  `returnByteLengthPolicy`/`returnUsage` prefixed; producer
  `host_call_json` now emits `"returnUsage"` on witness-return rows — the
  packet's Fix verbatim ("use "byteLengthPolicy" unprefixed and
  "returnUsage" for the fallback; emit usage on witness-return rows").
- **Tests:** `test_defect_e11_usage_of_abi_row_field_names` builds
  producer-shaped rows; the `exact`-policy and return-prefixed `DATA`
  assertions return `None` pre-fix (old spellings match nothing) → fails
  pre-fix.
- **Golden delta:** the commit's claim checks out —
  `contract.midnight-abi.json.golden` gains exactly 10 additive
  `"returnUsage": "OCTET-VECTOR"` lines on witness-return rows (additive
  only; the sibling ir/compact goldens are untouched in the range).

### DEF-E-12 [MEDIUM] proof-runner pin template validated but never executed — VERIFIED (fix + tests)
- **Citation at pin:** real. Validation at `backend.ml:2621-2644` requires
  `prove-and-verify` + five placeholders; `official_proof_runner_command`
  (:10569-10574) hard-codes the argv and never reads
  `pin.proof_runner_prove_and_verify_command`.
- **Fix (f6a4720c9):** `official_proof_runner_command` gains
  `~prove_and_verify_template` (mli updated; single caller at ~12413 passes
  `pin.proof_runner_prove_and_verify_command`), substitutes the five
  placeholders globally, canonical default when absent — the packet's
  decided Fix ("prefer substitution"), mirroring
  `official_proof_tool_compile_command`.
- **Test:** asserts the template body (`--mode=fast`) survives into the
  executed command, the configured binary path is used, placeholders resolve
  to quoted paths, none survive verbatim, and the default keeps
  `prove-and-verify`. Fail-before nuance (not a blocker): pre-fix the
  function lacks the labeled argument, so this test fails by not compiling
  against pre-fix sources rather than by an assertion failure — the commit
  message's blanket "the rest fail their assertions" is imprecise for this
  one test; the suite is nonetheless red pre-fix, so the fail-before
  property holds.

### DEF-E-13 [MEDIUM] substring validation vs whole-token substitution — VERIFIED (fix + tests)
- **Citation at pin:** real. `require_command_token` uses
  `string_contains ~needle:token` (backend.ml:2384-2386) while
  `official_proof_tool_compile_command` (:5519-5540) substitutes only
  whole space-separated tokens — glued `--text=<official-zkir-text>`
  passes validation, survives into the shell command.
- **Fix:** `replace_global` substitutes placeholders everywhere in the
  template body, applied to both the proof-tool compile command and the
  proof-runner command — the packet's preferred option ("substitute by
  global replacement; validation and execution must agree").
- **Test:** glued `--text=<official-zkir-text>` template → asserts
  `--text='/out/contract.zkir'` present and zero surviving
  `<official-zkir-text>` occurrences. Pre-fix whole-token substitution
  leaves the glued placeholder → both assertions fail. Clean fail-before.

## Decisions (D-1..D-7) as applied here

No D-n governs E-01..E-11. Two adjacent notes, for the record:
- The decisions file's D-5 row says "DEF-E-13 (plan/emit readiness)" — that
  description matches **DEF-E-21** (plan/emit readiness, fixed later in
  `24725a4ae`, outside this range); the packet §3 table carries the same
  numbering slip. WO-E1's actual DEF-E-13 (template substitution) needed no
  controller decision and implemented the packet's preferred option. No
  misimplemented decision in this WO.
- DEF-E-12's packet entry carries an inline decision ("prefer substitution"),
  which the fix implements.

## not_reproduced / withdrawn adjudication

None. All thirteen DEFs in scope (E-01..E-13) were fixed; no item was marked
NOT-REPRODUCED or withdrawn, so there is no honesty question to adjudicate.
Every packet citation I re-checked at the pin was real; the only drift is
DEF-E-07's secondary range :934-944 (see above), which does not change the
finding.

## Gate-claim consistency (claims vs diff)

- `caaaa1ad5` claims "dune build -j 1 clean; full midnight suite 591/591 OK
  (sequential)". Consistent with the diff in every respect I can check
  statically: the four renamed `*_statements` builders have all in-tree
  callers updated (runtime + dynamic-loop, tallying + replacing) and the
  mli signatures match; the new validation is wired into `lower_program`.
  I did not execute the build/tests (see below).
- `c3e5b826c` claims an additive 10-line golden delta with the sibling
  goldens unchanged — verified against the range diff (only the abi golden
  changes, +10 additive `returnUsage` lines). The claim that no update
  script exists for the midnight triple-golden is consistent with the commit
  doing the refresh by hand and saying so.
- `f6a4720c9` claims template substitution for both commands — verified in
  the diff; the mli API change is flagged in the commit message as a
  pre-public breaking change per packet §2 rule 5.
- `6c64678d4` claims fifteen regressions, all failing pre-fix by stash-rerun
  (E-01 by hanging). I count exactly 15 new test functions, all registered
  under `"defect remediation packet 2026-09-27 (WO-E1)"` in the suite, plus
  the one documented modification of the STRING-POINTER-DYNAMIC-TARGET test.
  My independent read of each assertion against the pin sources confirms a
  pre-fix failure mechanism for every test (see per-DEF entries; E-12 fails
  by test-compile error pre-fix, noted above).
- Packet §4's "value-level" standard: these are Compact-text/diagnostic-level
  tests, not executed-value tests. For the midnight backend the executable
  artifact is Compact/ZKIR and the pinned zkir toolchain is absent on this
  host (packet WO-E status: DEF-E-31 environment-blocked), so running the
  prover is not possible here; asserting the exact emitted Compact (the
  artifact the prover executes) and the refusal diagnostics matches each
  DEF's own stated acceptance criteria. I assess this as an honest and
  sufficient equivalent for this WO, not a silent weakening.

## What I did NOT check

- I did not run `dune build -j 1` or `dune runtest` / the midnight suite —
  my instructions forbid running builds/tests; the workers ran the gates.
  Exact command I would run to decide the gate claims:
  `dune build -j 1 @midnight/all && dune exec -j 1 test/test_midnight.exe`
  (or `dune runtest -j 1 src/midnight test` as configured) — plus, for the
  fail-before spot-checks, re-running the fifteen tests with `src/midnight`
  stashed at `e1ba36ea5` as the worker describes.
- I did not execute the E-01 trigger contract pre-fix to observe the hang
  (would require a build); the exponential mechanism is confirmed by reading
  the pin recursion.
- I did not verify the runtime behavior of Compact `pad(N, s)` upstream
  semantics (zero-byte vs space padding) — taken from the packet's own
  statement that the runtime default is N zero bytes, which the fix matches.
- Interleaved non-WO commits in the range (`0ecd2b1d0` DEF-B; corpus and
  midnight-docs commits) were treated as out of scope per the review
  instructions and not reviewed.

## Verdict

ACCEPT. All thirteen DEFs' citations are real at the pin, each fix
implements the packet's Fix text (and the applicable decisions), every DEF
has a regression test whose pre-fix failure mechanism I confirmed by reading
the pin sources against the assertions, and the gate and golden claims are
consistent with the diff. The two minor notes (E-12's test fails pre-fix by
compile error rather than assertion failure; E-07's secondary citation line
drift) do not require corrections.

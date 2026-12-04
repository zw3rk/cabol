# WO-J (Karda frontend lane) — defect-remediation r1 per-WO review

**Verdict: ACCEPT** (8/8 fixed DEFs verified; DEF-J-04 withdrawal adjudicated
honest and sufficient; findings below are non-blocking notes)

- Reviewed range: `7d4a1a0ee..d339b78948f80a45d02cd6af20c86c936a000380` on
  `family/karda-defect-r1`, worktree `cabol-karda-defect-r1` (11 commits,
  no merges, all karda-lane, all inside the WO ACL `src/karda` `test/karda`).
- Audit pin for citations: `4bb9e39c4e750112415365345b379ce2a02b9e9f`
  (packet §1). Packet: `lode/DEFECT-REMEDIATION-PACKET-2026-09-27.md` §WO-J.
  Decisions D-1..D-7 (`lode/DEFECT-REMEDIATION-DECISIONS-2026-09-27.md`)
  cover DEF-A/B/E/F/H only — none applies to WO-J; no D-n was required.
  The range base `7d4a1a0ee` is 106 commits past the pin; every fix diff's
  removed lines match the pin code, so each defect still existed at base.
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md);
  date 2026-09-28; defect-remediation r1 per-WO review (packet §2 rule 1).
- Method: citations checked at the pin via `git show 4bb9e39c…:<path>`;
  fixes read in the range diff; regression tests read and their fail-before
  mechanisms assessed against the pin code; gate claims cross-checked against
  the OUnit logs/caches and build artifacts the worker's runs left in the
  worktree `_build`. No builds, tests, or `make` targets were executed by the
  reviewer (per review constraints); manifest digests were re-computed with
  `md5` (read-only).

## Range integrity

- `git log 7d4a1a0ee..d339b7894` = 11 commits, zero merges, all
  `fix/test/revert(karda): DEF-J-…` on this lane. The DEF-J-04 story occupies
  three commits (fix 47bccbdc8 → revert 5ab8a3a79 → test follow-up 762c7a884);
  fix and revert are exact inverse patches — `karda_main.ml` does not appear
  in the net range diff, as a withdrawal requires.
- Net diff confined to `src/karda/` (8 files) and `test/karda/` (3 files +
  dune) — inside the WO-J ACL. `git log --format='%(trailers)'` over the
  range: no `Co-authored-by`/attribution trailers in any commit.
- No golden/example regeneration was required: no karda example contains
  `REDEEMER-IS` at all (`grep -rln REDEEMER-IS examples/karda/` → empty), so
  the J-01/J-02 vector-parser change cannot alter existing example UPLC
  (packet §4 golden rule satisfied vacuously).

## Per-DEF verification

### DEF-J-01 [MEDIUM] escape-aware `strip_line_comment` — VERIFIED (fix + test)
- Citation real at pin: `src/karda/surface.ml:113-125` — `scan` toggles
  `quoted` on every `'"'`, no `\` handling; the canonical lexer
  (`src/karda/syntax.ml`, string_loop ~:166-181) supports exactly `\"` and
  `\\`. Both behavioral claims reproduce by hand-tracing (escaped quote
  before a `%` keeps the comment; `"` state divergence lets a `%` inside a
  still-open string truncate).
- Fix (3d16537c4): adds `| '\\' when quoted && index + 1 < n -> scan
  (index + 2) quoted` — exactly the packet's prescription ("skip the char
  after `\` in-string"); docstring updated. `strip_line_comment` is on the
  vector path (`surface.ml:181`, `:3149`, `:3185` at HEAD).
- Acceptance met: both packet example lines are the suite's first two cases
  (`test_wo_j_remediation.ml:48` `REDEEMER-IS "a\"b" % note` → message `a"b`;
  `:55` `REDEEMER-IS "a\\" % x` → message `a\`). Fail-before: under the pin
  scanner the first line keeps the comment → REDEEMER-IS handler sees an
  unquoted-tail → refuses → `assert_failure` branch; red is real.

### DEF-J-02 [LOW] REDEEMER-IS raw bytes — VERIFIED (fix + test, value-level)
- Citation real at pin: `surface.ml:596-603` recorded
  `String.sub after 1 (n - 2)` raw.
- Fix (3d16537c4): new `unescape_quoted` with the canonical table (`\"`,`\\`
  only; other/trailing escapes refuse with a located `parser_refuse`) —
  matches "unescape with the same table as the canonical lexer", and the
  refusal matches the canonical lexer's own `fail` on other escapes.
- Tests (`:100-141`): `\"`→one quote byte, `\\`→one backslash byte, `\n`
  refuses, trailing `\` refuses, PLUS value-level checks that the compiled
  UPLC contains the `#hex` of `a"b` and not the raw `a\"b` bytes (packet §4
  value-level standard). Fail-before: old code recorded `a\"b`/`a\\` → the
  `assert_equal` on the message and the not-contains raw-bytes check both
  fail. Red is real.

### DEF-J-03 [LOW] fail-open field defaults — VERIFIED (fix + test)
- Citations real at pin: `narrowing_impl.ml:~2163` and
  `script_argument_impl.ml:851-857` (`field_index` → `0` on `[]`) and
  `:1203-1209` (`declared_field` fabricates a `Ele_payment_key_hash` field
  with a dummy span).
- Fix (6eda7fa0e): all three sites raise `invalid_arg` naming the missing
  field — within the packet's allowed "raise (or return a typed internal
  error)". Identical pattern at all three; the two module-level functions are
  directly tested via the pre-existing private-CMI include seam
  (`-I src/karda/.cabol_karda.objs/byte`, the `test_ox_single_route_internal`
  pattern, pre-existing at base). Fail-before: old code returned `0` →
  `| index -> assert_failure` branch. Red is real.
- Note (non-blocking): the third site (`declared_field`, a local closure) is
  not directly test-reachable; verified by reading — same `invalid_arg`
  shape, message names the field.

### DEF-J-04 [LOW] legacy `-o` flag-like value — WITHDRAWN, ADJUDICATED HONEST AND SUFFICIENT
- Citation was real at the pin: `karda_main.ml:1053-1056` takes any token
  after `-o`, while `--map-output`/`--mode`/`--beneficiary`/`--minimum`/
  `--deadline` in the same legacy parser reject a leading `-`. (Packet's
  parenthetical "(the other flags check `is_flag`)" is itself slightly off
  for the legacy parser — they inline-check `value.[0] = '-'`; `is_flag`
  lives in the newer parser at :1126. Substance unaffected.)
- The worker applied the exact packet fix (47bccbdc8, `is_flag` guard +
  `missing_value "-o"`), then reverted at 5ab8a3a79 as NOT-REPRODUCED
  (misdiagnosed) per packet rule 6. Every load-bearing claim in the revert
  message checks out against the pin tree:
  - `parse_legacy_compile_args` docstring: "Parse the original no-flag
    [compile] grammar byte-for-byte" (karda_main.ml:~1000 at pin).
  - `test_k1f_fc05_cli.ml:210/221/353`: `test_legacy_token_compatibility`
    compiles with `-o --x` (output file literally named `--x`) and asserts
    exit 0 + byte-identical artifact (`assert_artifact`).
  - `:241-382`: `test_fc03_flagship_output_compatibility` pins
    `-o --flagship` (args at :256) as an output filename with exit 0.
  - `has_effective_flagship_option` (karda_main.ml:1238 at pin) skips
    `-o :: _ :: rest` — the token after `-o` is deliberately never read as
    the flagship flag; `parse_compile_args` routes on it. The asymmetry is
    designed, pinned end-to-end, not accidental.
  - I traced both pinned tests under the applied fix: both must fail
    (missing-value error → nonzero exit → assertions fire), i.e. exactly the
    "k1f-fc05-cli failed 2 cases" the revert records. The two dropped CLI
    test cases (`J-04 legacy -o refuses/still takes paths`) demonstrably ran:
    they appear by name in `_build/oUnit-wo-j-remediation.cache`.
- The withdrawal follows packet rule 5 (a fix that breaks the pinned legacy
  grammar is a breaking change requiring user sign-off — correctly flagged
  back rather than silently changed) and rule 6 (don't force a patch). Net
  diff leaves `karda_main.ml` untouched; the J-04 suite section records the
  evidence. This is the honest outcome.

### DEF-J-05 [LOW] bare `Not_found` in constr_dispatch — VERIFIED (fix + test)
- Citation real at pin: `constr_dispatch.ml:80,90,98,106-107,124-125` —
  seven bare `List.assoc <index> <binders>` lookups.
- Fix (d132a7411): all seven go through `binder_of ~role ~index`, which
  raises `Invalid_argument` naming the side (datum/redeemer) and the field
  index — the packet's "typed internal error naming the plan/field" (raise
  form). No lookup left bare.
- Test (`:185-236`): builds a `plan` (via the already-exported
  `Constr_dispatch.plan`/`build_fragment` — `constr_dispatch.mli:48,61`,
  unchanged in range, digest-pinned) whose arm's `Sha256_eq` references
  redeemer field 7 while `redeemer_fields = []`; expects `Invalid_argument`
  containing "redeemer" and "7", with explicit `| exception Not_found ->
  assert_failure "the bare Not_found escaped"`. Fail-before: pin code raises
  bare `Not_found` → that branch fires. Red is real.

### DEF-J-06 [LOW] exported partial `fixture_data` — VERIFIED (fix + test; weak red by nature)
- Citation real at pin: `karda_cli_honesty.ml:~295` —
  `| Unsupported _ -> invalid_arg "…unsupported route"`, no stated
  precondition.
- Fix (ac0cb1618) implements the packet's second option verbatim
  ("document + assert the precondition"): docstring stating the precondition
  and the caller routing (`cmd_eval`/`cmd_cost` exit-3; `pluc_apply` guards
  internally), and the assertion message now states the internal contract.
- Test (`:240-248`) pins `Invalid_argument` containing "fixture_data" and
  "Unsupported". Fail-before note (non-blocking): the raising behavior
  pre-existed; the old message ("…unsupported route") fails the new
  case-sensitive "Unsupported" substring check, so the test was red on
  message content only. For a LOW documentation-class fix whose chosen
  packet option is "document + assert", that is the strongest available red
  and is honest.

### DEF-J-07 [LOW] cardinality threading in tuple-evaluated arms — VERIFIED (fix + value-level test)
- Citations real at pin: `reference.ml:579-580` (`Checked_equality_each`),
  `:667-668` (`Checked_mask_where`), `:972-973` (vector
  `Checked_membership`) — all evaluate both operands from the same initial
  `cardinalities`; `Checked_greater_equal` at `:886-891` threads
  deliberately (its comment says so at the pin).
- Fix (ed3c8b5eb): all three cited arms restructured to left-to-right
  evaluation threading `cards` → `final_cards` exactly like `:886-891`
  (result now returns the threaded final state; error precedence matches the
  deliberate arm). No other arms touched. This is the packet's first option
  ("thread the state like :886-891").
- Test (`:260-309`) is value-level through the real pipeline:
  `S.parse` → `T.check_expr` → `R.eval_checked_expr` with a schema whose
  needle `tx\`requested` (Signer axis, cardinality 2) is checked against
  `tx\`signatories` (same axis, cardinality 3): expects `KARD-E2105`
  mentioning the signer axis; agreeing cardinalities (2 vs 2) must still
  evaluate to a 2-element boolean array. Fail-before: pin code restarts the
  haystack from the initial state → no E2105 → `Ok runtime` →
  `assert_failure`. Red is real and behavioral.

### DEF-J-08 [LOW] `Checked_lookup` swapped rendering — VERIFIED (fix + test)
- Citations real at pin: `audit_plan.ml:115` binds
  `T.Checked_lookup (key, source, default)` while the constructor order is
  `(source, key, default)` — confirmed at `typed.ml:~602-610`
  (`Checked_lookup (source_expr, checked_key, checked_default)`). Old render
  therefore printed key-then-source.
- Fix (43e782626): pattern corrected to `(source, key, default)`; body
  unchanged (now renders source,key,default correctly).
  `checked_expr_text` exported in `audit_plan.mli` as the documented
  regression seam; the installed-API manifest digest move
  `9d819e6a… → fba4e7c3…` is recorded in 762c7a884 and is md5-exact
  (`git show d339b7894:src/karda/audit_plan.mli | md5` = `fba4e7c3…`).
- Test (`:328-340`): parses `lookup[rows\`values; rows\`keys; default:7]`,
  checks the text equals `lookup(rows.values,rows.keys,7)`. Fail-before: old
  swapped binding renders `lookup(rows.keys,rows.values,7)` → unequal. Red
  is real.

### DEF-J-09 [LOW] `checked_bound` fallback inconsistency — VERIFIED (fix + test)
- Citations real at pin: `fc05_residual.ml:60-91` — redundant
  `| Some typ -> Some typ | None -> None` at :82-83; and the two callers
  fabricate different bounds for the same broken invariant
  (`prepare_outputs`/`prepare_signers` pass `T.Dynamic {maximum = Z.zero}`
  at :117/:157 while `reference_environment` passes `T.Unbounded` at
  :199-200).
- Fix (4e021b03d) implements the packet's "none — raise" option: the
  `fallback` parameter is removed entirely, a miss raises `invalid_arg`
  naming the binding, the redundant Some/None re-wrap is dropped (direct
  `List.find_map` return), and all four call sites updated.
  `checked_bound` exported in `fc05_residual.mli` with the precondition
  documented; manifest digest move `59ff2c67… → d9c9e2dd…` recorded in
  d339b7894 and md5-exact.
- Test (`:372-389`): on a real FC05 plan lowered by
  `Fc05_residual.lower_source`, the two legitimate names ("credentials",
  "signers") resolve without raising (guards the raise against
  over-eagerness), and `"no-such-binding"` raises `Invalid_argument` naming
  it. Fail-before note (non-blocking): the committed test cannot run against
  the old 3-argument signature at all; the worker's red run necessarily used
  an adapted call (claimed in 4e021b03d "red-verified against the fabricated
  fallback"; the OUnit cache shows J-09 executing across multiple runs), but
  the intermediate red form itself is not preserved in the tree.

## Gate-claim consistency

- Claims in commit messages vs the tree:
  - "red-first verified … every case run red against the unfixed module and
    green after its fix" (8b19331ef): consistent for J-01..J-08 by
    mechanism-tracing against pin code (above); J-09's red form was
    necessarily arity-adapted (noted); J-04's CLI cases demonstrably executed
    (OUnit cache) before being dropped.
  - "gate run 2026-09-29: k1f-fc05-cli failed 2 cases" (revert 5ab8a3a79):
    no persisted log of that failing run survives (later green runs overwrite
    OUnit logs), but code-tracing shows exactly the two named pins
    (`test_legacy_token_compatibility`, `test_fc03_flagship_output_compatibility`)
    depend on `-o <flag-like-token>` and must fail under the applied fix;
    the count and names are consistent with the tree.
  - Manifest deltas: both digest moves are the only manifest changes in the
    range and both are md5-exact against the final `.mli` bytes.
- Surviving run evidence in the worktree `_build` (read-only):
  - `_build/oUnit-wo-j-remediation-…log`: 10/10 green, 0 errors/failures,
    2026-09-28T16:34:47Z (= 01:34:47 +0900, seconds before the follow-up
    commit 762c7a884 at 01:34:56) — the post-withdrawal 10-case suite on the
    final code.
  - `_build/oUnit-karda RT-K1 RT-K2 LD-K4 L40-…log`
    (=`test_kar_rt_ld_k.ml`): 6/6 green at 01:37:27 +0900, just after the
    final commit d339b7894 (01:37:07).
  - The full test tree (~40 executables) was rebuilt 01:22–01:24 +0900 and
    `karda_main.exe` rebuilt 01:35 (after the revert touched it), and the
    manifest-dependent build artifacts were re-copied after the final
    manifest commit — consistent with a final full-gate run having happened.
- `make test-karda` itself (`OUNIT_RUNNER=sequential dune build -j 1
  @test/karda/runtest --force`) was NOT executed by this reviewer; per-suite
  logs for the other ~38 suites do not survive, so their green-on-final-tree
  is inferred from the rebuilt artifacts, not directly logged.

## What I did NOT check

- Did not run `make test-karda`, `dune build`, `dune runtest`, or any test
  executable (review constraints: no builds/tests). To decide the full-gate
  claim first-hand I would run, in the worktree:
  `OUNIT_RUNNER=sequential dune build -j 1 @test/karda/runtest --force`.
- Did not re-execute the red runs; fail-before assessments are code-tracing
  against the pin plus the surviving OUnit cache/log evidence described
  above.
- Did not verify the J-04 failing-gate run's log (overwritten); verified by
  tracing only.
- Did not review commits outside `7d4a1a0ee..d339b7894` on this branch (the
  106 corpus-idiomatic commits between the pin and the range base are out of
  scope for WO-J).
- Did not check other lanes' worktrees or the substrate WOs.

## Reviewer identity

GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction (fourth
substitution, CLAUDE.md); date 2026-09-28; defect-remediation r1 per-WO
review (packet §2 rule 1). Reviewer is not the author of any range commit.

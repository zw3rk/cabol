# WO-G defect-remediation r1 review — Blaster generation + scripts (substrate)

**VERDICT: REVISE**

- Reviewed range: `4bb9e39c4..b8cf96a5d`, scope-limited to the WO's paths
  (`scripts/ src/ test/`, `examples/`/`Makefile` untouched in range). The range
  contains exactly the 15 WO-G DEF commits (one per DEF id, G-01..G-15 in
  reverse order) plus one docs commit (`5a18a5bd6`, packet + decision record —
  out of scope per the review ask). No out-of-scope file changes found in the
  range (verified: `git diff --stat 4bb9e39c4..b8cf96a5d` touches only the 42
  WO files + the two `lode/DEFECT-REMEDIATION-*.md` docs).
- Audit pin for all citations: `4bb9e39c4e750112415365345b379ce2a02b9e9f`
  (packet §1), checked via `git show <pin>:<path>`.
- Reviewer identity: model **GLM-5.3**
  (`account:zai-individual-coding-plan/GLM-5.3`), reasoning max, fresh
  context — review provider per the user's 2026-09-28 direction (fourth
  substitution, CLAUDE.md) after the Kimi allowance was exhausted; date
  2026-09-28; defect-remediation r1 per-WO review (packet §2 rule 1).
  Reviewer is not the author of any WO-G commit.

## Why REVISE (short form)

14 of 15 DEFs verify fully (most re-verified by direct execution, see
"Checks executed by this reviewer"). DEF-G-11 is incomplete: **one of its
listed sub-items, `scripts/rebuild_blaster_universal_lift.sh:305` (xargs -0
word-splitting), was neither fixed nor recorded as not-reproduced/deferred
anywhere in the range** — the citation is real at the pin and the defect is
present verbatim at the range end. That is a silent drop of a packet
deliverable (packet §2 rule 6 requires honest NOT-REPRODUCED evidence, and
this item reproduces by inspection). Everything else the worker claims that
I could re-run checked out; no fabricated or dishonest evidence was found.
Three minor cleanups are also listed below.

## Per-DEF verification

### DEF-G-01 [HIGH] differential green on zero evidence — VERIFIED (fix + executed fail-before/pass-after)
- Citation at pin: `scripts/test_opt_differential.sh:42-54` — `outcomes_at`
  pipes the suite through `tee|sed|grep` with a trailing
  `git checkout -- … || true`; suite exit code masked; empty outcome lists
  diff equal. Confirmed by reading `git show 4bb9e39c4:scripts/test_opt_differential.sh`.
- Fix (commit `24501408b`): pipeline status captured into `rc` via
  `out=$(…) || rc=$?` (script has `set -uo pipefail` at :25, so the suite's
  own nonzero status propagates), plus an explicit empty-outcomes guard and
  `|| exit 1` at both call sites. Matches the packet's fix text.
- Executed by this reviewer in a /tmp sandbox with stub suites:
  pre-fix script (pinned blob) with an instantly-dying suite → prints
  "0 pass / 0 fail … ✅ … agree" and **exits 0** (packet defect reproduced);
  fixed script → **exits 1** with "❌ pluc accept/reject suite failed at -O1
  (exit 1) … no differential evidence". Suite-exits-0-but-no-outcomes →
  exit 1; agreement stub → exit 0; divergence stub → exit 1.
- Regression test: no committed harness (script-level fix); the acceptance
  scenario (pluc removed) was executed by the reviewer as above. Acceptable.

### DEF-G-02 [HIGH] portfolio generator fails every run — VERIFIED (fix; test by generation probe)
- Citations at pin: `generate_family_site_portfolio.py:618` references
  `examples/karda/array_showcase.karda`; `git show 4bb9e39c4:examples/karda/array_showcase.karda`
  → "does not exist" (archived by `7dd992a53`, confirmed via
  `git show 7dd992a53 --stat`: move to `examples/karda/legacy/`); `main()`
  wrote DEST at :661 before `refresh_static_pages()` at :667. All confirmed.
- Fix (commit `0471cac48`): karda showcase now points at the tracked
  `examples/karda/vault_s3_cancel.karda` (exists at pin, verified);
  `replace_example_stack` → pure `render_example_stack`; all page HTML
  (portfolio + 4 language pages + index) collected in `updates` before any
  write; success prints after writes. Matches packet fix ("point at an
  existing sample … make page writes atomic (collect then write)").
- Reviewer probe: parsed the fixed generator at `b8cf96a5d` and checked all
  12 `example_block(...)` sample references against
  `git ls-tree -r --name-only b8cf96a5d` → none missing.
- Worker's "regenerates the committed site unchanged" claim not re-verified
  (running the generator would write `docs/family-site/` — outside this
  reviewer's write ACL). Recorded under not_checked.

### DEF-G-03 [HIGH, conditional] patch scripts can destroy/truncate Lean files — VERIFIED (fix + executed probes)
- Citations at pin all confirmed: `patch_blaster_reduction_core.py:22-44`
  `write_utils` does `p.write_text(<full new content>)`, called from :123
  whenever `"tryCatchSome_ok" not in utils.read_text()`; `patch_blaster_residual_bridges.py:157-163`
  `text[:idx] + body + "\nend PlutusCore.Data\n"` drops everything after the
  last end marker, and `rfind("end PlutusCore.Data")` matches the prefix of a
  tail `end PlutusCore.Data.Tail`; `:203-208` import insertion
  `text.replace("import PlutusCore\n", …)` silently no-ops without the anchor.
- Fix (commit `451e7db0c`): `write_utils` dies unless the file is empty/stub
  or already carries our namespace; `patch_list_lemmas` /
  `patch_data_lemmas` / `patch_isdata_class` anchor on the exact
  `"\nend <ns>\n"` line and preserve the tail (`text[:insert_at] + insert + text[insert_at:]`);
  `patch_v3_contexts` dies when the import replace no-ops. Matches packet fix.
- Reviewer probes (scratch files in /tmp, repo untouched):
  `write_utils` on a file with upstream content → refuses with
  "exists with unrecognized content … refusing to overwrite the whole file";
  `patch_list_lemmas` on a file with a tail namespace → `tailHelper` and
  `end PlutusCore.List.Tail` preserved, bridge lands inside the main
  namespace, exactly one `end PlutusCore.List` line, idempotent on rerun.
- Fail-before: packet mechanism + worker's /tmp demonstration; reviewer
  probes cover the fixed behavior and the pin code was read.

### DEF-G-04 [MEDIUM] audit-gate holes — VERIFIED (all 4 sub-items; self-test + probes executed)
- Citations at pin confirmed: `check_blaster_axiom_allowlist.py:34`
  `SORRY = re.compile(r"^\s*(sorry|admit)\b", re.M)`; `blaster_status.py:381-385`
  non-nested `/-.*?-/` stripper; `blaster_status.py:593-596` `body_core`
  computed at :593 but the decorative-pin check at :594 searches `body`;
  `check_glm_dispatch_docs.py:70` `tokens[-1] in {"&&", "||"}` (no `|`).
  The nesting-aware stripper exists at the pin in the allowlist checker
  (`check_blaster_axiom_allowlist.py:74`, verified).
- Fix (commit `6970a51bc`): anchor dropped → `\b(sorry|admit)\b` with a new
  term-mode self-test case; `strip_lean_comments` delegates to the
  allowlist's nesting-aware stripper; blaster search now on `body_core`;
  `is_continued` accepts trailing `|`. All match the packet.
- Executed by reviewer: `check_blaster_axiom_allowlist.py --self-test` →
  "ok" exit 0 (includes the new term-mode case); direct probes:
  `SORRY.search("theorem t : True := sorry")` → True; match-arm admit →
  True; nested `a /- b /- c -/ d -/ e` → old regex leaves `" d -/ e"`, new
  stripper → `"a  e"` (both demonstrated); `blaster_status.strip_lean_comments`
  delegation confirmed; `is_continued('foo |')` → True, case-arm
  `'a|b) cmd;;'` → False, `'foo &&'` → True.

### DEF-G-05 [MEDIUM] set -e + ((COUNT++)) — VERIFIED (fix + executed fail-before/pass-after)
- Citations at pin confirmed: `compile_all_contracts.sh:4` (`set -e`), `:37`
  `((SUCCESS_COUNT++))`, `:44` `((FAIL_COUNT++))`; `create_golden_files.sh:4`
  (`set -e`), `:20` `((COUNT++))`.
- Fix (commit `5b434c847`): all three → `COUNT=$((COUNT + 1))`, exactly the
  packet's prescribed form.
- Reviewer scratch probes: `set -e` + `((COUNT++))` loop → aborts after
  "item 1", exit 1, no summary; `COUNT=$((COUNT+1))` → all 3 items +
  summary, exit 0. Matches the worker's stub-compiler demonstration and the
  packet's acceptance semantics.
- No committed regression harness (script-level fix); fail-before is plain
  bash semantics, demonstrated by the reviewer. Acceptable.

### DEF-G-06 [MEDIUM] unreachable lake fallback — VERIFIED (fix + executed pattern probe)
- Citation at pin confirmed: `print_blaster_product_axioms.sh:39-47` — the
  guarded subshell runs as a plain command under `set -e`; failure kills the
  script before `local rc=$?` (:47), the `lake env lean` fallback (:50-53)
  and the "produced no listings" diagnostics (:55-58).
- Fix (commit `c0b72668c`): `local rc=0; ( … ) >"$log" 2>&1 || rc=$?` — the
  packet's prescribed form.
- Reviewer scratch probe: old pattern under `set -e` with a failing subshell
  → exit 1, fallback line never printed; new pattern → fallback reached,
  rc captured. Matches the worker's stub-lake demonstration.

### DEF-G-07 [MEDIUM] host_evidence untracked asymmetry — VERIFIED (fix implements the packet's stated decision)
- Citations at pin confirmed: `trusted_inputs.ml:4` emits
  `git_oid=(if oid="" then "untracked:"^sha else oid)`; `wire.ml:59`
  `source_of_json` requires `hex 40 o` (40 lowercase hex);
  `host_evidence/contract.py:234-235` requires `len(git_oid) == 40` +
  lowercase hex. Round-trip broken by construction outside a git checkout.
- Fix (commit `c027580db`): fallback removed; `source_ref` raises
  `Invalid_argument` naming the path when `git hash-object` fails; `parse`
  maps it to `Error`; `.mli` documents the raise. This implements the
  packet's in-item decision ("prefer rejecting at generation").
- Not compiled by this reviewer (needs `dune build`, prohibited); the
  decoder side remains 40-hex-strict by design, so generate-time rejection
  restores the round-trip. The worker's end-to-end demonstration (git
  unavailable → exit 2, no bundle) is plausible against the diff but was
  not re-executed here.

### DEF-G-08 [MEDIUM] bench.sh double improvements flagged — VERIFIED (fix + executed old/new logic probe)
- Citation at pin confirmed: `bench.sh:113-120` — decision keys on
  `sign_cpu` plus directionless `abs_mem != "0"`.
- Fix (commit `c3242997c`): computes `sign_mem`, `cpu_worse`, `mem_worse`
  per axis; REGRESSION only when an over-threshold axis got worse. Matches
  packet fix.
- Reviewer probe (exact decision block extracted, synthetic deltas,
  THRESHOLD_PCT=5): both-improve (-50/-50) old=REGRESSION new=improved;
  mem-only-improve (-2/-50) old=REGRESSION new=improved; cpu-worse (+10/+2)
  and mem-worse (-10/+20) stay REGRESSION in both. Full `bench.sh` run not
  performed (drives the pluc integration suite and regenerates goldens —
  heavyweight + repo writes).

### DEF-G-09 [MEDIUM] shared-workspace lake update swallowed — VERIFIED (fix + executed pattern probe + gate run)
- Citation at pin confirmed: `run_blaster_manifest.sh` is 9581 lines at the
  pin; `:9528-9529` is `run_lake "update" … && : > .deps-resolved` inside
  the `set -e` subshell (a failing non-final AND-list command does not trip
  errexit); contrast the strict loop `run_lake … || exit $?` at :9547-9549.
- Fix (commit `ab1fde626`): `run_lake … update || exit $?; : > .deps-resolved`
  — the packet's prescribed form, with a comment.
- Reviewer scratch probe: old construct with failing `run_lake` prints
  "BUILD RAN (unresolved deps!)" and exits 0, marker never written; new
  construct exits 1 before the build. Matches the worker's stub
  demonstration exactly.
- Gate: reviewer executed `bash scripts/test_blaster_manifest_runner.sh`
  → "✓ CABOL Blaster manifest runner", exit 0.

### DEF-G-10 [MEDIUM] workspace lock / orphaned build subshell — VERIFIED, with the packet's mechanism honestly recorded NOT-REPRODUCED
- Citations at pin confirmed: traps at `run_blaster_manifest.sh:231-239`
  (`cleanup` on EXIT releasing the ws lock; INT/TERM → exit), and
  `build_in_shared_workspace` at :9463 running the build subshell in the
  foreground (`( cd "$ws"; … ) || rc=$?` at :9526-9551) while the parent
  owns the traps.
- Worker's not_reproduced record (commit `3ee702917` message): the packet's
  original mechanism — "killing only the parent releases the lock while the
  subshell keeps building" — does not manifest at HEAD because **bash
  defers the parent's traps until the foreground subshell finishes**; the
  manifesting defect is instead a parent-only SIGTERM leaving the runner
  unresponsive for the whole build. **This reviewer reproduced the bash
  behavior directly**: a parent with EXIT/TERM traps running a foreground
  8s subshell, `kill -TERM $parent` → parent still alive 2s later, cleanup
  (lock release) runs only at subshell completion (event log verified). The
  not-reproduced record is honest and technically correct.
- Fix (commit `3ee702917`): build subshell backgrounded under `set -m` (own
  process group), `BUILD_SUBSHELL_PID` recorded, `wait` before `ws_unlock`,
  and `cleanup` forwards TERM to the subshell's process group (falling back
  to the bare PID) and reaps it before releasing the lock — i.e. the fix
  makes the hazard structurally impossible even under an interruptible
  wait, which is the right hardening.
- Regression test: new parent-only-kill scenario in
  `scripts/test_blaster_workspace_lock.sh` (setsid runner via python,
  blocking fake lake publishing its pgid + grandchild pid, `kill -TERM
  $solo_pid`, asserts prompt exit with status 130/143, dead Lake grandchild,
  released lock). **Reviewer executed the whole script:**
  `bash scripts/test_blaster_workspace_lock.sh` → "Blaster shared-workspace
  lock recovery and signal cleanup passed.", exit 0. The worker's stated
  pre-fix failure ("runner stayed unresponsive for the whole build") is
  consistent with the reviewer's deferral experiment.
- Minor wording defect in the new test's leading comment (finding 3 below):
  it asserts the packet's non-manifesting mechanism as the pre-fix behavior,
  contradicting the honest commit-message record.

### DEF-G-11 [LOW] script hygiene batch — 24 of 25 sub-items VERIFIED; 1 silently dropped (finding 1)
Verified fixed in commit `b8454b492` (each read in the diff; pre-images
match the packet citations at the pin; probes where noted were executed by
this reviewer):
1. `make_envelope.sh` — JSON escaping + control/non-ASCII rejection.
   **Executed**: description `He said "hi" \ back` → output parses as JSON
   with the exact description; TAB-containing and `café` descriptions →
   exit 1 with the refusal message.
2. `lsp_probe.sh` — byte-count Content-Length. **Mechanism executed**:
   multibyte body `${#body}`=11 chars vs `wc -c`=13 bytes; fixed frame
   emits 13.
3. `bench_opt_levels.sh:88` — pluc assignment guarded (`if ! result=$(…)`).
4. `test_single_golden.sh` — compiles into `mktemp -d` scratch, trap-cleans
   it; golden mismatch now `exit 1`.
5. `test_blaster_product_path_demo.sh` — dated `/tmp/cabol-bank04-…-20260727`
   default removed; `CABOL_BANK04_WORKDIR` empty → skip (or fail under
   `CABOL_REQUIRE_BLASTER_LAKE`); shared tree never patched by convention.
6. `check_family_contract_coverage.py:999` — catch-all narrowed to
   `(ValueError, IndexError, KeyError, TypeError)`.
7. `host_evidence/checker/source_bindings.ml` — 98-line inline duplicate of
   `check_host_integrity` deleted, function called (reviewer compared the
   function body against the deleted inline block: same checks;
   `check_source_identity` already pins `host.Wire.source`).
8. `blaster_provenance.py` — reader bound now applies to the newline-stripped
   line (`raw.rstrip(b"\r\n")` at :1095 precedes the check), i.e. the same
   quantity the writer bounds (`format_stamp`/:1058, `format_completion`/:1065).
   Off-by-one at exactly MAX_RECORD_LINE_BYTES removed.
9. `check_residual_bridge_coverage.py` — alias-matched names `continue`
   past the toData/lovelaceOf/valueOf markers (single increment).
10. `nest_scriptcontext_linkage.py` — **executed**: `bump_level` over
    n∈[0,120), steps∈{1,2,3} never lands on {66,77,88} except the identity
    return when the input is already pinned (conservative, keeps pinned
    inputs pinned); `_build_final` + `_build_iso*` in skip set; dead `rest`
    removed.
11. `write_blaster_evidence_receipt.py` — `stored_path(cabol)` fallback for
    trees outside REPO; dead `not-run` choice removed from `--result`.
12. `check_blaster_prep_cek_census.py` — **executed**: truncated stream →
    `ValueError("fake: truncated application")`, not IndexError.
13. `check_golden_sourcemap_candidates.py:285` — always-0 discarded return
    replaced by explicit `return 0` with rationale (every non-monotone case
    raises above). Packet allowed "wire the real status or delete".
14. `generate_family_site_portfolio.py` — `re.subn`/`re.sub` replacements
    via functions (backslash-safe); dead `js_string` removed.
15. `generate_family_site_binding.py` — leading blank lines no longer end
    aiken comment-stripping.
16. `validate_blaster_manifest.py:82` — **executed**: `lineStart: True` →
    ManifestError "must be an integer"; valid ints still accepted.
17. `host_evidence/contract.py:288` — child ids require lowercase hex
    (uppercase hex now rejected at decode). Probe blocked: this host only
    has python 3.9 and the module needs 3.10+ union syntax; read-verified.
18. `blaster_pin_fidelity.py` — `sys.path.insert` hoisted to module level.
19. `extract_blaster_bank09_certificate.py:438` — dead `observations` dict
    removed.
20. `blaster_status.py` — **executed**: `--print --write` → "mutually
    exclusive" on stderr, exit 2 (probe with stubbed `build_registry`).
21. `check_family_diagnostic_protocol.py` — bare asserts → `expect()`.
    **Executed**: PASS under normal python3 AND under `python3 -O`.
22. `locked_surface_occurrence_schema.py` — authority artifact decode
    errors propagate (`errors.extend(decode_errors)`) instead of the
    `sha256(artifact_raw or b"")` fail-open; `qualified_kinds` set fixed
    per field (source_ref→{source}, product_ref→{product},
    input_ref→{source,product}); statically-dead observed branch removed
    with a justification note.
23. `check_locked_surface_write_acl.py` — non-string/empty path entries
    guarded with an error instead of `repo / raw_path` TypeError.
24. `test_ox_d04_qualification.py` — negative tests require the specific
    rejections: "OX-D04 provenance mismatch" stderr; "must contain exactly
    nine rows" / "nine unique transaction hashes" ValueErrors; unrelated
    exception types now fail the test.
25. **NOT DONE — `scripts/rebuild_blaster_universal_lift.sh:305`** (see
    finding 1): citation real at the pin
    (`env $(runner_env | xargs -0)` at :305, with `runner_env` emitting
    NUL-separated `KEY=VALUE` pairs incl. `PATH=`/`LAKE=`), file unchanged
    at `b8cf96a5d` (same line), zero commits in the range touch it
    (`git log 4bb9e39c4..b8cf96a5d -- scripts/rebuild_blaster_universal_lift.sh`
    → empty), and it is absent from the DEF-G-11 commit message and from
    every other record in the range.

### DEF-G-12 [HIGH] reference-input script hash as ASCII hex — VERIFIED (fix + real regression test)
- Citations at pin confirmed: `src/blaster_theorem_model_internal.ml:2107-2111`
  `lean_script_hash_target` used `lean_string hash` for both ScriptHashLiteral
  and resolved ScriptHashBinding; siblings use `lean_bytes_from_hex`
  (`src/blaster_spec_internal.ml:166,177` at the pin); CPS decodes via
  `hex_to_bytes` (`src/cps/transform.ml:4330` at the pin).
- Fix (commit `0631dcebc`): both branches → `lean_bytes_from_hex hash`
  (malformed hex fails loudly in `hex_byte_values`, verified at
  `src/blaster_model_internal.ml:80-106`). Scope confirmed: the theorem
  model file `include`s `Blaster_operand_internal` which `include`s
  `Blaster_model_internal`.
- Regression test (read, fail-before assessed): new
  `test_generated_reference_input_script_hash_bytes_literal` computes the
  expected `{ data := "\xAB\xCD…" }` literal independently (own nibble
  arithmetic) and asserts it present plus `assert_not_contains spec
  "\"abcdef…12\""` — before the fix the spec contained the ASCII form and
  no byte literal, so the test fails before / passes after. The existing
  `test_generated_selected_reference_input_fields` assertion was flipped
  from the ASCII form to the byte literal — additional fail-before
  evidence. Not executed here (needs `dune runtest`, prohibited).
- The commit's "475/475 OK" is consistent with the G-13 commit's 476/476
  (the suite file has 477 `>::` occurrences at range end — count via
  `git show b8cf96a5d:test/test_blaster_theorem.ml | grep -c '>::'` — so
  the claimed magnitude is plausible; the suite was not executed here).

### DEF-G-13 [MEDIUM] lean_string OCaml %S escaping — VERIFIED (fix + regression test; lake parse not evidenced)
- Citation at pin confirmed: `src/blaster_model_internal.ml:46`
  `let lean_string s = Printf.sprintf "%S" s`.
- Fix (commit `7a6a64371`): Lean-specific escaper — `\"`, `\\`, `\n`, `\t`,
  `\r`, printable ASCII verbatim, `\xHH` (uppercase two-digit hex, valid
  Lean 4 string escape) for every other byte. Matches packet fix.
- Regression test (read): `test_generated_nonascii_asset_name_lean_escapes`
  over an ASSET-NAME `"café-pool"` asserts `caf\xC3\xA9-pool` present and
  the raw bytes / `\195\169` / `\233` decimal forms absent. Fail-before is
  solid: OCaml `%S` escapes bytes ≥127 as decimal (`caf\195\169-pool`),
  which the test's `assert_not_contains` would have caught pre-fix.
- Acceptance gap (finding 4): the packet's acceptance is "a Spec.lean that
  `lake env lean` parses"; the test is string-level and no lake parse was
  claimed or run. Not blocking, but the acceptance was not demonstrated.

### DEF-G-14 [LOW] no-op Hashtbl.replace — VERIFIED (fix per packet option)
- Citation at pin confirmed: `src/blaster_validation_internal.ml:1700-1708` —
  the same-kind case-variant branch wrote back `(first_name, first_kind)`,
  exactly the values just read.
- Fix (commit `990d6a1fd`): branch is an explicit `()` with a note (packet
  offered "record the latest spelling or make the branch ()" — either
  accepted). No new regression test; absence honestly justified in the
  commit message (behavior-preserving by construction; existing
  theorem-parameter validation tests exercise the branch). Acceptable for a
  LOW no-op removal.

### DEF-G-15 [LOW] debug driver hard-coded path — VERIFIED (fix per packet option)
- Citation at pin confirmed: `src/test_move_parse.ml:6` hard-codes
  `/Users/angerman/Projects/zw3rk/cabol/test_move_qual_array.cabol`.
- Fix (commit `b8cf96a5d`): takes the file from `Sys.argv`; usage message +
  exit 2 when absent — the packet's first option. Worker verified by
  building and running the driver; not re-built here (dune prohibited).

## not_reproduced / withdrawn adjudication

- The WO reports "15 fixed AND 1 not_reproduced" against 15 packet DEF ids.
  The only not-reproduced record visible in the tree is inside the DEF-G-10
  commit message (the packet's early-lock-release mechanism), which this
  reviewer independently confirmed: bash defers the parent's traps while a
  foreground subshell runs, so the lock is released only after the subshell
  finishes; the manifesting defect (unresponsive parent) was fixed and
  regression-tested instead. That record is honest, evidenced, and the fix
  still removes the packet's hazard structurally. Adjudicated: ACCEPTED.
- If instead the worker's "1 not_reproduced" refers to the
  `rebuild_blaster_universal_lift.sh:305` sub-item, that claim is false: the
  citation is exact at the pin and the defect is present verbatim at the
  range end. Under either mapping of the count, that sub-item is an
  unrecorded gap (finding 1).
- No other DEF or sub-item was withdrawn; the packet's §10 defer list was
  not touched by this WO.

## Gate-claim consistency

- Scope: the range touches exactly the WO's files (42 under
  `scripts/ src/ test/`) plus the packet/decision docs commit — nothing in
  `examples/`, `Makefile`, or any corpus tree. Clean.
- Gates the reviewer re-ran and their results: allowlist self-test (ok),
  diagnostic protocol (PASS, incl. `python3 -O`), glm dispatch docs checker
  on the tree (exit 0), `test_blaster_workspace_lock.sh` (passed — includes
  the new DEF-G-10 scenario), `test_blaster_manifest_runner.sh` (passed).
- Gates claimed by the worker and NOT re-run (dune/build prohibition):
  `dune build -j 1`, `dune runtest` incl. `test_blaster_theorem.ml`
  475→476/476 (suite registration count at range end ≈ 477 `>::`, so the
  magnitude is consistent), `test_blaster_status.sh`, host-evidence checker
  harness, locked-surface ledger (61 tests), D-04 qualification, write-ACL
  checker, generators' site regeneration. Nothing in the diff contradicts
  these claims.

## Findings

1. **[REVISE driver] DEF-G-11 sub-item dropped without record.**
   `scripts/rebuild_blaster_universal_lift.sh:305` — packet fix:
   `mapfile -d '' arr` + `env "${arr[@]}"` instead of `xargs -0`
   word-splitting. Citation real at pin (`git show 4bb9e39c4:scripts/rebuild_blaster_universal_lift.sh`
   line 305: `env $(runner_env | xargs -0) \`); unchanged at range end
   (`git show b8cf96a5d:…` same line); `git log 4bb9e39c4..b8cf96a5d --
   scripts/rebuild_blaster_universal_lift.sh` → empty; not mentioned in the
   DEF-G-11 commit message or anywhere in the range. Correction for the
   fresh lane: apply the prescribed `mapfile -d '' -t arr < <(runner_env)`
   + `env "${arr[@]}"` form (or record honest NOT-REPRODUCED evidence — but
   it reproduces by inspection, so it needs the fix).
2. **[minor] Leftover debug output in the test suite.** The DEF-G-12 commit
   adds a `DUMP2:` print loop to `test_generated_selected_reference_input_fields`
   (present at range end, `test/test_blaster_theorem.ml` ~line 19672-19678;
   `grep -n "DUMP2" → 19678:… print_endline ("DUMP2: " ^ line)`). It prints
   spec lines containing "DatumFromList" on every run. Remove it.
3. **[minor] Misleading pre-fix comment in the DEF-G-10 test.**
   `scripts/test_blaster_workspace_lock.sh` new scenario comment says
   "Pre-fix, the parent's traps released the lock immediately while the
   orphaned subshell kept building" — the packet mechanism the worker
   itself recorded as NOT manifesting at HEAD (bash defers the traps; the
   actual pre-fix failure is the unresponsive runner, as the commit message
   and the failure message in the same test state). Reword to match the
   honest record.
4. **[minor] DEF-G-13 acceptance not demonstrated end-to-end.** The
   acceptance text requires a `lake env lean` parse of the generated
   spec; only the escaped-form string assertions exist. Either add a lake
   parse leg or record the deviation.
5. **[observation, no action required] DEF-G-02 "regenerates the committed
   site unchanged" and DEF-G-07's end-to-end git-unavailable demonstration
   were not re-executed by this reviewer (write/build constraints); the
   diffs themselves are consistent with the claims.**

## What was NOT checked (with the exact command that would decide it)

- `dune build -j 1 && dune runtest` (prohibited for this review; would
  verify the OCaml fixes compile and `test_blaster_theorem.ml` is
  476/476, incl. the DEF-G-12/13 regression tests actually running).
- `lake env lean` on a generated non-ASCII ASSET-NAME spec (DEF-G-13
  acceptance; needs a built tree plus a Blaster lake workdir).
- Host-evidence OCaml build + the git-unavailable generate path
  (DEF-G-07 end-to-end; `dune build` on `scripts/host_evidence`).
- `scripts/blaster_status.sh` full run, host-evidence checker harness,
  locked-surface ledger 61-test suite, D-04 qualification, write-ACL
  checker (worker-reported green; each needs builds or site writes).
- `scripts/generate_family_site_portfolio.py` regeneration of
  `docs/family-site/` (writes outside this reviewer's ACL).
- `scripts/bench.sh` full run (drives the pluc integration suite and
  regenerates goldens — heavyweight repo writes); the changed decision
  logic was verified in isolation instead.
- `scripts/host_evidence/contract.py` executed probes (host python is
  3.9; module needs 3.10+ syntax) — read-verified only.

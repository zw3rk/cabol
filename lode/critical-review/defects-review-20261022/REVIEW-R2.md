verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)
author: muse
round: 2
base: dfc8477a64fa431fbe8040b54a3f6949938363e3
head: 4adc5ab37fa95850b5e795982a8fc9c3c6c74e10
branch: family/defects-review-20261022

## Findings

R1 is repaired. No blocking defect remains in the requested round-2 delta.
Earlier accepted changes are not reopened. The round-1 dossier is unchanged
from commit 94ef37425.

### R1 — buffer source survives the single renderer

`parse_string` snapshots the actual line only in its `Parser.Error` arm.
`Parse.format_error` and `Parse.print_error` pass that snapshot to the same
renderer, which prefers `Some line` to a filesystem read. The summary and
analysis remain separate from rendering. A nonexistent filename and an
existing filename holding different text both display `BOGUS.` exactly once,
one formatted location header, one source block, and one caret with exactly
five spaces after the gutter for column 5. Analysis and contextual help remain.
The existing separate coded preamble from `print_error` remains; there is no
nested formatted header or second caret.

The original `diagnostic_buffer.py`, copied without changes into this round's
probe directory, exits 0 for both cases. Both new committed regressions fail
against dfc8477a6 parser/renderer source replay, specifically at the supplied
source-line assertion (`expected: 1 but got: 0`), with no setup errors. The
installed HEAD suite passes 8/8. Two concurrent processes running only the
two new cases both pass, with no remaining new fixture files on success.

Independent probes cover ten buffers through four routes each: absent-file
`parse_string`, stale-disk `parse_string`, `parse_file`, and `parse_file_raw`.
All 40 HEAD/base pairs preserve filename, line, column, diagnostic code, and
message. All 20 disk/raw renderings are byte-identical to dfc8477a6. The
buffers include CRLF, a leading tab, empty input, EOF after a newline, EOF
without a newline, an invalid last line without a trailing newline, lexical
and grammar-action semantic errors, and COPY text.

The snapshot and renderer also handle an empty source line, negative caret
columns, and unavailable/out-of-range source lines without exceptions.
Synthetic line indices -1, 0, 3 and 100000 on a two-line file retain the
header/details fallback. A source-replayed lexer with an intentionally shifted
line number exercises the extraction's out-of-range branch: `source_line=None`
and no invented source/caret. This is fault injection, not a claim that an
ordinary buffer produces that impossible line index. An explicit snapshot
wins over a readable disk line; `None` still reads the file when available.

No new stale-source behavior appears in another error kind. Lexer and
semantic errors retain `source_line=None` and exactly their previous rendering.
That deliberately bounded statement does **not** claim their pre-existing
unsaved-buffer behavior is fixed: with differing disk text they still display
that disk line, identically at base and HEAD. `parse_string` does not preprocess
COPY; the COPY buffer is a syntax error and now correctly displays its supplied
COPY line. The actual `parse_file` COPY-not-found error is unchanged.

CRLF source is retained as `BOGUS.\r`, producing the normal CRLF source-line
ending, one caret, and unchanged coordinates. The existing analysis that calls
the trailing CR an unknown keyword is unchanged from base. Tabs remain literal;
the caret follows the specified byte-column convention (six spaces for the
leading-tab case's column 6), without tab-stop expansion. These probes establish
the requested layout/count contract, not a new terminal display-width policy.
Empty EOF lines get a real empty source block. The last nonempty line needs no
trailing newline to be displayed correctly.

The installed LSP diagnostic still reports code `CABOL-SYNTAX-ERROR`, start
`(line=2, character=5)` and end `(2,6)` for the original buffer. All ten malformed
CLI cases (two per language) reject with output identical to the saved
dfc8477a6 round-1 HEAD records after normalizing only the probe-directory path.
Those comparisons use recorded base executions, not a newly built base binary;
the CABOL disk parser/renderer is additionally checked by direct source replay.

### Nonblocking — stale-disk regression cleanup is success-only

`test/test_error_ranges.ml:150` uses a PID-qualified name, distinct from the
nonexistent-file case. This isolates the new fixtures between concurrent live
processes. On success the stale file is removed and the nonexistent-file test
creates no file. On an assertion failure, however, control skips the final
`Sys.remove`: the base replay left `r1-stale-48084.cabol` containing the three
disk lines. `base_failure_cleanup.json` records it; the probe driver then
removed it. Thus cleanup is not exception-safe. This is a low-impact test
hygiene issue, not a remaining compiler defect or reason to withhold R1
acceptance. A small follow-up can wrap creation/checking in `Fun.protect`,
close the output channel in a finalizer, and remove the fixture on every exit.
`Filename.temp_file` would also reserve the pathname rather than relying on
the PID. No production change is requested.

### Text corrections

- RESOURCE-1 now names the actual compiler-state mutex then optimizer mutex
  order. `Compile.compile_from_cps` holds `Transform_utils`' lock around its
  body, which invokes the optimizer. The optimizer's locked path acquires no
  compiler-state mutex and introduces no reverse acquisition. Direct optimizer
  callers need not already hold the compiler-state mutex; the comment describes
  the nested compiler route.
- The CORRECTNESS-5 headers and DEBT-DEFECTS-2 now qualify conformance as
  forcing values and explicitly retain the apply-time force-count gap and
  wording differences. They no longer imply full application conformance.
  These are text changes; the accepted evaluator implementation is unchanged.
- DEBT-DEFECTS-1 correctly describes zero-or-more literal `s` matching. A fresh
  installed-helper probe confirms: bare `IDENTIFICATION DIVISION` offers the
  period hint, a trailing space suppresses it, and `DIVISIONs` offers it.
- DEBT-DEFECTS-3 accurately traces AdaBasic's already formatted location/code
  message into a structured diagnostic carrying those fields again.
- DEBT-DEFECTS-4 accurately describes Karda's filename-free positions and syntax
  printer. The malformed CLI probes confirm the existing behavior.
- DEBT-DEFECTS-5 accurately records `test_parser`'s missing expected-AST oracle
  and distinguishes the existing contract/paragraph/reject-reason assertions in
  `test_parse`. No broader TEST-3 repair is claimed.

The corrections cover the round-1 text requests. They do not claim the deferred
behaviors have been implemented.

### Compiled output

Fifteen freshly compiled outputs are byte-for-byte equal to the actual files
in `baseline-r6/measure.work`: FC00, FC02, and FC03 for each of CABOL, PasCard,
AdaBasic, Karda, and CardaLog. Each SHA-256 also matches its saved measure row.
These are output-identity spot checks, not a repeated cost campaign or a new
whole-corpus conformance claim.

## What I checked

All probe source, generated fixtures/artifacts, raw results and exact subprocess
records are under:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/defects-probes/r2/
```

`commands.jsonl` records expanded argv, working directory, explicit timeout,
environment overrides, exit status, stdout and stderr for every probe child
process. `run.py` supplies the existing install tree through `OCAMLPATH` and
disables Python bytecode writes; `ocaml_env.json` supplies existing stubs.
Source replays run in the OCaml interpreter with unchanged installed parser
dependencies. No build command is used. `inventory.json` records the HEAD,
branch, installed compiler hashes, and matching HEAD/built source snapshots for
`parse.ml`, `error_report.ml` and `test_error_ranges.ml`.

Exact driver commands, run from this worktree (`P` is the directory above):

```sh
timeout 20 git diff dfc8477a6 4adc5ab37 -- src/parser/parse.ml src/parser/parse.mli src/parser/error_report.ml src/parser/error_report.mli test/test_error_ranges.ml test/dune
timeout 20 git diff dfc8477a6 4adc5ab37 -- lode/DEBT.md src/backend/eval_reference.ml src/cps/optimize.ml test/backend/test_eval_force.ml
timeout 20 git diff --check dfc8477a6 4adc5ab37
timeout 380 python3 -B "$P/regressions.py"
timeout 60 python3 -B "$P/diagnostic_buffer.py"
timeout 60 python3 -B "$P/lsp_probe.py"
timeout 70 python3 -B "$P/buffer_edges.py"
timeout 230 python3 -B "$P/diagnostics.py"
timeout 620 python3 -B "$P/output_identity.py"
timeout 60 python3 -B "$P/text_and_inventory.py"
```

All driver commands exit 0. Expected child nonzero exits are the two failing
base regressions, ten malformed program rejections, and the already-known LSP
suite failure below. No probe child timed out. The source replay obtains base
files with these exact commands, each with a 15-second subprocess timeout:

```sh
git show dfc8477a6:src/parser/error_report.ml
git show dfc8477a6:src/parser/parse.ml
```

Installed OUnit checks use this command shape, with `TMPDIR=P`, sequential
runner, and a 50-second subprocess timeout:

```sh
_build/default/TEST_PATH -runner sequential -no-output-file -no-cache-filename
```

| TEST_PATH | Result |
|---|---|
| test/test_error_ranges.exe | 8/8 |
| test/reg_C01_column0_error.exe | 4/4 |
| test/reg_C06_copy_diagnostics.exe | 4/4 |
| test/reg_L5_comment_cliff_hint.exe | 3/3 |
| test/reg_ERROR_channel_safety.exe | 10/10 |
| test/lsp/test_compile_helper.exe | 7/8; only recorded case 5 fails, `expected: 1 but got: 0` |

The replay and concurrent-test exact invocations are in `base_error_ranges.json`
and `concurrent_ranges_{1,2}.json`. Replay runs the current committed test source
with only module references redirected to base parser/renderer modules; it
fails precisely cases 2 and 3, while the other six pass. Concurrent HEAD runs
select just those two new cases (six old cases skipped per process).

`buffer_edges.json` and `buffer_edge_rows.json` preserve all 90 diagnostic
records, including 40 base/HEAD pairs and ten additional fallback/snapshot
cases. `diagnostic_buffer.json`, `lsp_probe.json`, `diagnostic_results.json`,
`output_identity.json`, `debt1.json`, and the cleanup records contain the other
results. Each compiler invocation uses the existing installed binary:

```sh
_build/install/default/bin/LANGUAGE compile SOURCE -o PROBE_OUTPUT
```

The timeout is 20 seconds for each malformed program and 40 seconds for each
output-identity compile. Exact source/baseline/output paths and hashes appear
in the JSON records; no golden or saved baseline file was rewritten.

Source inspection also covered all parser entry/error paths, the renderer and
caret implementation, the two regressions' file ownership, the compiler lock
wrapper, optimizer locked body, evaluator Force/application arms, AdaBasic's
structured diagnostic wrapper, Karda's position/printer, and both parser dev
tools. Relevant lock search:

```sh
timeout 20 rg -n 'Mutex|with_.*lock|optimize_at_level' src/cps src/backend/compile.ml
```

Limits: no build, dune, lake, full campaign, release qualification, stash
operation, or commit. Only this dossier and files in the authorized round-2
probe directory were written. The known LSP failure and the unchanged
lexer/semantic unsaved-buffer, CRLF-hint, and tab-display limitations above
are not presented as newly repaired behavior.

# M-V4 attempt 3 manager verdict

Date: 2026-08-12

Verdict: **FAIL — reject uncommitted**.

Base: `5bf7e9500289562156b4ef9e8b08854ddd848345`

Candidate worktree:
`/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a3-20260812`

The candidate's visible self-test passes, but its counterexample ledger is
ceremonial. It does not execute the required production branches:

- Receipt-field controls mutate already parsed dictionaries in the manager
  process. Missing/extra/duplicate/malformed/truncated controls all validate the
  same `{"bad": true}` object. The noncanonical control only compares two local
  serializers. None is a distinct public child whose raw stdout passes through
  the production receipt parser.
- Ignored file/arguments/Unit, Unit token, non-Unit success, and Unsupported
  cases all run the same `python -c 'raise SystemExit(3)'` child. They never run
  a rendered language route or prove binding consumption.
- Exit, signal, timeout, stream-cap, divergence, survivor, cleanup, and
  parallel-signal cases collapse to a child that exits 1 or 3. They do not
  reach the named supervisor branches.
- Every output/inventory case creates the same unexpected regular file. No
  case creates and rejects the named symlink, hardlink, same-inode alias,
  directory, broken symlink, FIFO, socket, absolute, or escaping condition.
- The synthetic matrix assigns arguments to all native samples and an opposite
  binding to every vector. It therefore does not exercise the required
  AdaBasic/PasCard/Karda Unit model, the separate positive/reject source groups,
  or the no-opposite rule for Unit. The claimed `groups=16` and
  `opposite_trials=224` expose these structural errors.
- A process-global `_V3_SELFTEST_LIVE_CACHE` carries the single positive run
  across cases. The per-case positive evidence is not isolated.
- The live runner uses one synthetic tool and forces pretty, compact, and map
  files for every language, including routes whose approved natural sidecar
  policy permits typed Unavailable. This is not the future public route model.
- The Unit source review checks only that cited snippets occur and that
  `--input-unit` occurs somewhere in a file/launcher. It does not bind the
  parser and consumer spans to the language-specific parse action and semantic
  use.

Manager-observed commands:

- Python syntax: PASS.
- Shell syntax: PASS.
- strict duplicate-key JSON parse: PASS.
- `git diff --check`: PASS.
- `timeout 1200 make test-language-sample-parity-self-test`: exit 0; printed
  `negative=104 positive=4 process_executions=37` and synthetic
  `cells=16 samples=16 groups=16 vectors=56 opposite_trials=224
  invalid_routes=16 processes=528`.
- `timeout 1200 make test-language-sample-parity-audit`: exit 0.
- `timeout 1200 make check-language-sample-parity-generated`: exit 0.
- `timeout 1200 make test-family-portfolio`: exit 0; 13 tests.
- `timeout 1200 make test-family-native-identity`: exit 0; 4 tests.
- Direct completeness: exit 1; exactly 16 RED cells.
- Make completeness: exit 2; exactly 16 RED cells.

These green commands preserve the accepted current 0/16 boundary. They do not
qualify the candidate as a safe promotion checker.

No product commit was created. No push occurred. M-V4 has consumed 3/3
authorized Luna attempts and is DEFERRED. There is no attempt 4.

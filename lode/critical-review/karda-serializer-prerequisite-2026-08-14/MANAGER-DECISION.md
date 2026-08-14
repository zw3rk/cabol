# Karda serializer prerequisite cleanup — manager decision

Date: 2026-08-14

Verdict: **REJECT / no commit**

## Boundary

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda`
- Branch: `family/karda-dev`
- Base and final tip: `6c34d334298109ba795a053aaafd3842770f02dd`
- Allowed tracked paths remained exactly:
  - `src/karda/flagship_envelope.ml`
  - `src/karda/syntax.ml`
  - `src/karda/syntax.mli`
  - `test/karda/test_k1_serializer.ml`
- The preserved `.glm-logs/` and `.glm-wo/` trees remain untracked.
- No commit and no push were made.

## Dispatcher result

The first asynchronous adapter invocation exited before producing a byte of
model output and made no additional change. The same work order was then run
synchronously as the single actual GLM repair attempt. `zcode-cli` ran until
the outer 1,800 second timeout and left an in-scope candidate, but its captured
response log is empty. The manager therefore treated the candidate as
unaccepted implementation evidence and reviewed and tested the diff directly.

## Independent verification

- `timeout 600 nix develop -c dune exec test/karda/test_k1_serializer.exe`
  — exit 0; 11 tests passed.
- `timeout 600 nix develop -c make test-karda`
  — exit 2; 241/242 passed and one existing test failed:
  `K1 syntax duplicate binding location`.
- `timeout 600 nix develop -c make examples-karda`
  — exit 0.
- `git diff --check` — exit 0.
- Attribution scan — no `Co-authored-by`, `Generated-by`, or `Assisted-by`.
- Post-test process scan — no surviving Karda serializer or fake-pluc process.

The mandatory review-prep run independently reproduced `make test-karda`
exit 2. Its dossier is `karda-serializer-prereq-cleanup-sync-review.md`.
Complete manager logs and exit records are under `manager-verification/`.

## Exact blocker

The candidate removes duplicate-name rejection from `Karda.Syntax.parse` and
adds a serializer test asserting that duplicate bindings round-trip. This
conflicts with the existing authoritative test in `test/karda/test_karda.ml`,
which requires duplicate immutable bindings to fail at the second binding with
`duplicate binding name \`paid\``. The full Karda gate therefore fails even
though the new focused serializer suite passes.

The narrow work order incorrectly classified duplicate bindings as part of the
accepted parser/serializer domain. Fixing this now would require another
frontend implementation pass: restore parser rejection, remove the contradictory
positive serializer claim, and add a negative serializer/domain test consistent
with the shipped rule. The lane budget allowed one GLM repair attempt and bars
middle-manager frontend edits, so no further repair was attempted.

## Additional review risk

The timeout cleanup candidate now uses `Unix.create_process` and signals
`-pid`, but it does not create a process group whose id is the child pid. Its
new test uses a cooperative shell parent that traps TERM and kills its own
background job. That test does not establish cleanup of an uncooperative
descendant. This is not the first failing gate, but it must be reviewed in any
future repair; no stronger descendant-containment claim is accepted here.

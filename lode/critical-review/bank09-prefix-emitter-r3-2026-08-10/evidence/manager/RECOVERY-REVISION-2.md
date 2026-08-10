# Recovery review 2 disposition

Reviewer verdict: `REVISE`. Original response is preserved verbatim in
`recovery-sol-review-2-response.md`.

Disposition:

1. Staged dirt: the red now requires an empty cached diff in addition to the
   exact unstaged tracked and product-untracked sets.
2. Outer argv: preflight and red refuse copied script paths and query `/bin/ps`
   for their actual parent command, which must equal the absolute frozen
   timeout/interpreter argv. The observed parent command is recorded.
3. Preflight binding: the red pins the preflight script SHA-256 and validates
   the receipt's exact key set, parseable ordered timestamps, exact parent,
   inner/outer argv, closed environment, stdout/stderr, exit, and no-Lean flag.
4. Installed graph red: two complete valid mapped-success payloads now pass the
   unmodified `validate_success`; each uses exact `exprRoot`/`typeRoot` fields
   and a different structural level graph. The real publisher still emits the
   same incorrect installed-body digest, establishing the connected red.

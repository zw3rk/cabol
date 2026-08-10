# Recovery review 1 disposition

Reviewer verdict: `REVISE`. Original response is preserved verbatim in
`recovery-sol-review-1-response.md`.

Disposition:

1. Exact argv: red/preflight now record separate literal absolute outer timeout
   argv and child argv; red rejects any argument or root deviation.
2. Environment: a manager-owned bounded preflight now runs the exact
   `nix develop --command` lookup under a fixed PATH and explicit user/home
   values, with elan/toolchain-affecting variables unset. It uses only
   `command -v` and `elan which`, invokes no Lean/Lake, and exclusively writes
   a fully bound receipt which the red oracle revalidates.
3. Immutable state: red now requires the canonical ledger root and initial row
   set, physical/non-writable complete workspace snapshot, three live package
   HEADs, exact tracked/product-untracked sets, and a hashed manager evidence
   manifest.
4. Connected red: the red oracle imports and executes the rejected validator's
   two publication paths with live temporary fixtures, executes the rejected
   harness in a shadow repository, and invokes the real Makefile dry-run. It no
   longer classifies these defects only by searching source strings.
5. Elapsed/cap: red success now also requires elapsed <= 55,000 ms and uses the
   same frozen `.recovery-s1.lock` protocol required of the repaired runner.
6. Classification: the work order continues to require every repair gate,
   manager inspection, immutable-evidence check, and final complete-diff review
   in addition to red and matrix. Scope remains `RECOVERY-S1-PASS` only.

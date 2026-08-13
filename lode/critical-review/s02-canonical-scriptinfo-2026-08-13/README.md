# S-02 canonical ScriptInfo review evidence

- Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813`
- Reviewed base: `4144ea43729d21211735d19b40c7ccde04d66ce7`
- Reviewed tip: `5d2ffa509a032044397d50be251d3c59413b4437`
- Reviewer model: `gpt-5.6-sol`
- Reasoning effort: `xhigh`
- Review mode: cleared-context and read-only; the reviewer made no candidate edits
- Verdict: `FAIL` before stacking
- Blocking defect: the public `context_var` can equal the reserved free gate-hole marker, so final substitution captures and corrupts the real ScriptContext reference
- Review file: `sol-xhigh-review-1.md`
- Review SHA-256: `90a049740e5ba12b5057e4c249cec593a2a6c17a43fbfe637c1a973e8a187d22`
- Review byte count: `7421`

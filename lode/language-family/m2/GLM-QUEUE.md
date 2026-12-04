# GLM-5.2 job queue (Coding Plan)

**Dispatch status:** Historical record only; not dispatchable.

**Orchestrator:** Grok  
**Runner:** `zcode` (`--cwd` worktree, `--mode yolo` for writes)  
**Worktree default:** `/Users/angerman/Projects/zw3rk/cabol-m2`

## Rails (prepend to every prompt)

```
WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol-m2
NEVER: find /, search outside worktree, Blaster/Midnight/sourcemap goldens
MAX TOOLS: 12 then STOP and summarize
No git push. No Co-authored-by trailers.
```

## Ready jobs

| ID | Type | Status | Output path |
|----|------|--------|-------------|
| W1-R1 | review | **done** | `glm-wave1/REVIEW-types.md` |
| W1-R2 | review | **done** | `glm-wave1/REVIEW-value.md` |
| W1-R3 | review | **done** | `glm-wave1/REVIEW-script-context.md` |
| W1-R4 | review | **done** | `glm-wave1/REVIEW-spending.md` |
| W1-R5 | review | **done** | `glm-wave1/REVIEW-compile-backend.md` |
| W1-I6 | implement | **done** | KERN-006 credentials (see M2-BRIEF-SLICE7) |
| W1-I7 | implement | **done** | KERN-007a schema stub (see M2-BRIEF-SLICE8) |
| W1-T8 | tests | **done via W2-I11** | Value edge tests from VALUE-TEST-MATRIX.md |
| W1-D9 | docs | **done** | FE how-to call compile_from_cps |
| W1-C10 | Class A | **done** | identity report for 5 example contracts |

## Invoke template

```bash
Z=/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs
W=/Users/angerman/Projects/zw3rk/cabol-m2
stdbuf -oL -eL node "$Z" --cwd "$W" --mode yolo --prompt "$(cat PROMPTFILE)" \
  > "$W/lode/language-family/m2/glm-wave1/JOBID.log" 2>&1 &
```

## Integration

Grok merges review findings into `glm-wave1/FINDINGS.md`, applies safe fixes, runs `make build && make test-kernel`.

## Wave 2

| ID | Type | Status |
|----|------|--------|
| W2-T8 | Value matrix tests | **covered by I11** |
| W2-D9 | FE how-to | **done** |
| W2-C10 | Class A report | **done** |
| W2-I11 | Value fold/to_list/pp | **done** |
| W2-I12 | Spending stub flag | **done** |

## Wave 3 (post M2 merge to audit)

| ID | Type | Effort | Status |
|----|------|--------|--------|
| W3-C11 | Class A batch | HIGH | **done** |
| W3-R12 | name-supply design | HIGH | **done** |
| W3-D13 | wire kernel plan | MED | **done** |
| W3-R14 | credential/schema review | MED | **done** |
| W3-T15 | interval/bounds tests | MED | **done** |
| W3-I16 | name-supply implement | HIGH | **done (mutex interim)** |

## Wave 4 (wire kernel + PasCard skeleton)

| ID | Status |
|----|--------|
| W4-purpose_of_string | **done** |
| W4-wire backend | **done** |
| W4-pascard package | **done** |
| W4-FE-HOWTO | **done** |
| W4-review wire | **done** |

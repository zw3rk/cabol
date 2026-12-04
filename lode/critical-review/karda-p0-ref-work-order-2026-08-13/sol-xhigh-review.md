VERDICT: FAIL

The slice is semantically sound and feasible within the two-file ACL, but the work order needs these corrections before dispatch:

1. Error code collision

- `.glm-wo/WO-K-P0-REF.md:74-77` assigns `KARD-E2207` to checked-binding cycles.
- `src/karda/array_ir.ml:135-140` already uses `KARD-E2207` for a missing canonical FC03 binding.
- Use the unused `KARD-E2208`. Freeze the exact message as `binding cycle involving \`%s\`` and the span as the re-entered `Checked_name` expression’s `source.span`.

2. Cardinality threading lacks a decisive test

- The requirement at `.glm-wo/WO-K-P0-REF.md:65-67` is correct, but the test matrix at lines 85-123 does not prove it.
- Current eager binary evaluation starts both operands from the same state and can discard the right operand’s cardinality changes; see `src/karda/reference.ml:838-841`.
- Add a shipped-API test equivalent to:

  ```karda
  first: 0 >= later
  later: +/ rows.amount
  other: rows.flags
  ```

  Give both projections the same declared axis but runtime cardinalities 2 and 0. Evaluation must return `KARD-E2105`. Require deterministic left-to-right threading of memo and cardinality state through all eager operands.

3. Missing-reference and collision compatibility are specified but not tested

- `.glm-wo/WO-K-P0-REF.md:78-80` requires controlled missing projections and duplicate paths.
- Existing tests only cover standalone missing projection and `of_bindings` duplication at `test/karda/test_reference.ml:242-245` and `291-300`.
- Add program-level controls for:

  - source unknown name remains checker `KARD-E2001`;
  - forged missing `Checked_name` returns controlled `KARD-E2101`;
  - missing external `Checked_projection` is not treated as a program binding;
  - an external root path colliding with a program binding remains `KARD-E2106`.

4. Commit, status, and review gates are not executable enough

- Replace `<base>` at `.glm-wo/WO-K-P0-REF.md:143` with the full frozen SHA.
- Current status is exactly `?? .glm-wo/WO-K-P0-REF.md`; explicitly whitelist this manager evidence before and after dispatch.
- For PASS, forbid `TIP: unchanged` and `COMMITS: none` currently allowed at lines 212-215.
- Require a full `git status --porcelain=v1 --untracked-files=all`; `glm-review-prep.sh:53-55` only checks `src test examples`, so it can miss dirty out-of-ACL paths.
- Require the manager dossier to contain a filled verdict, not the script’s default `_pending` state at `glm-review-prep.sh:76-84`.
- Require the fresh Sol review itself to PASS; critical/high findings must trigger repair or DEFERRED.
- The async scripts do not preserve the actual GLM exit requested at work-order line 170: `glm-dispatch.sh:69-77` records only PID metadata, while `glm-wait.sh:52-58` infers failure from log text. Use a bounded synchronous dispatch or otherwise record the real child exit.
- Pin the current home dispatch script. The repository override at `.grok/skills/glm-lane/scripts/glm-dispatch.sh:59-61` copies the attached work order onto itself and can fail; the home copy contains the needed same-path guard.

Everything else is well scoped:

- The forward-reference, source-order, terminal-require, forged-cycle, repeat, and Domain controls use public APIs.
- `reference.ml` and `test_reference.ml` are sufficient; no interface or Dune change is needed.
- All named Make targets exist.
- `timeout 300 nix develop -c dune exec test/karda/test_reference.exe` passed unchanged: 33 tests.
- HEAD is the stated `b7b33059…`; no files were edited.

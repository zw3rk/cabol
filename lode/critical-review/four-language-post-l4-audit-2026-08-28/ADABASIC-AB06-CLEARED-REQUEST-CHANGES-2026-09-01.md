# REQUEST CHANGES

## Blocking finding

- **Medium — typed `TxId` corrupts public `adabasic explain` output.** The checker converts the 64-character hexadecimal literal into 32 binary bytes in [basic_check.ml](/Users/angerman/Projects/zw3rk/cabol-adabasic-d123-r3/src/adabasic/basic_check.ml:658). The explainer then renders every `Bytes_literal` with `Bytes.to_string`, ignoring its nominal type, in [basic_core_explain.ml](/Users/angerman/Projects/zw3rk/cabol-adabasic-d123-r3/src/adabasic/basic_core_explain.ml:85).

  I reproduced this with the canonical FC04 source. Its `11…11` TxId becomes 32 raw `0x11` bytes in the output. Valid TxIds containing `00` or `0a` can inject NULs or newlines. Existing explain coverage tests only `PaymentKeyHash`, not `TxId`, in [test_typed_immutable_const.ml](/Users/angerman/Projects/zw3rk/cabol-adabasic-d123-r3/test/adabasic/test_typed_immutable_const.ml:301).

  Handoff:

  - Render `Bytes_literal` according to `value.typ`.
  - Render `TxId` as canonical 64-character hexadecimal text.
  - Add explain tests for the FC04 TxId and values containing `00` and `0a`.
  - Assert that output contains no raw control bytes.

## Review evidence

All nine commits and the complete `79de5230..4db5cb83` diff were inspected.

- ACL is clean: all 27 changed files are under `src/adabasic` or `test/adabasic`.
- Immutable typed binding identity, including type, kind, name, and span, is preserved.
- Compile-only constant normalization uses exact binding identity.
- Span diagnostics and ABAS error codes pass focused coverage.
- No route dispatch based on source path, filename, or source bytes was found.
- `git diff --check` passed.
- The worktree remains clean. I made no edits, commits, or pushes.

AB-06 API changes match the approved and installed digests exactly:

| Interface | Base | Head/installed |
|---|---|---|
| `syntax_ast.mli` | `6f0b655a97fcea8ab71b4a320c7d8033` | `2680ad4b711bc8ac20bbaff3acdb6174` |
| `basic_core.mli` | `421bc57fdb33ef6666d0f0fcda36ab8b` | `5aa61a9f11ace1fef62a842bd1a435e8` |
| `basic_eval.mli` | `b8305c67afb0f65ae62dd89e3c65cdca` | `9d4a4d5a0b01f3f06822e1b0c4c94c4f` |

## Bounded gate results

- Install/build: passed.
- Typed binding focus: **9/9 passed**.
- Full AdaBasic: main suite **270/270**; only D123 **1/8** and L4 **26/28** were red.
- Controller-source overlays: D123 **8/8** and L4 **28/28**. This verifies that the current reds come only from the intentionally absent controller-owned named sources.
- Examples: **3/3 passed**.
- Portfolio: **27/27 passed**.
- Native identity: **4/4 passed**.
- Installed API client: **4/4 passed**.
- Installed source-truth client: **1/1 passed**.
- Installed family L4 profiles: all four passed.
- Extra `dune build @check` probe is red at both head and the exact base with the same missing controller-module errors. It is not a candidate regression.

The candidate is otherwise sound. Approval is blocked only by the typed-`TxId` explain regression.

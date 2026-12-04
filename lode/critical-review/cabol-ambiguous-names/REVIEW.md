**REVISE**

- **BLOCKING — ambiguous LINKAGE qualifiers escape CBL-77.** [transform_expr.ml:1469](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:1469) skips ambiguity counting for multiple qualifiers; [line 635](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:635) only matches a single qualifier against the outermost ancestor. With LINKAGE declarations `G.A.N` and `H.A.N`, both `N OF A` and `N OF A OF INPUT-DATA` compile on HEAD. The fixed pluc evaluates both to `(con unit ())`, silently selecting G’s declaration. A1 requires CBL-77. [Concrete input](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/ambig-probes/r1/follow-N-OF-A.cabol).

- **BLOCKING — a unique 88 name is falsely refused.** The generated parent read at [transform_expr.ml:9754](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:9754) triggers the new bare-name check:
  ```cobol
  01 G. 05 N PIC 9 VALUE 1. 88 FIRST-READY VALUE 1.
  01 H. 05 N PIC 9 VALUE 2. 88 SECOND-READY VALUE 2.
  ```
  `IF SECOND-READY ACCEPT ELSE REJECT END-IF` compiles and ACCEPTs on BASE2. HEAD reports `24:8: error: [CBL-77] N is ambiguous (N OF G, N OF H); qualify it`. `SECOND-READY` has one declaration, and the procedure contains no reference to `N`. `SET SECOND-READY TO TRUE` also fails. [Concrete input](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/ambig-probes/r1/unique88-second.cabol).

- **NONBLOCKING — candidate qualifications are not always shortest.** [transform_expr.ml:668](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:668) only considers contiguous suffixes. Bare `N` in the first probe reports `N OF A OF G, N OF A OF H`; the shorter `N OF G` and `N OF H` each compile and evaluate correctly.

- **NONBLOCKING — some re-pins lack the required qualified twin.** For example, [reg_CBL57_linkage_readonly.ml:315](/Users/angerman/Projects/zw3rk/cabol-ambig/test/reg_CBL57_linkage_readonly.ml:315) replaces `MOVE 7 TO G-F1`’s CBL-57 assertion with CBL-77 and relies on sibling coverage; it adds no qualified `G-F1` twin.

Reproduction command: `direnv exec "$WT" python3 "$S/final_values.py"`, using the supplied worktree and scratch directory. [Harness and recorded outputs](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/ambig-probes/r1/final_values.json).

Verification: all 31 requested suites passed after correcting fixture working directories—4,280 tests, including CBL-77 48, matrix 3,244 and table-field 70. Register checks passed. Disabling duplicate-88 checking in a scratch copy caused exactly two failures; the mutation was restored. Nine sampled programs were byte-identical to BASE2 at both levels.

The earlier unknown-CALL error being masked by a later CBL-77 was also reproduced; that follows the ordered pre-pass policy. Protected-path diffs and uncommitted `src` diff are empty. The checkout is clean.
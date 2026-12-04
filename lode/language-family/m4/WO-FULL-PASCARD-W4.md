# WO PasCard W4 — close WPs to done

ACL: src/pascard test/pascard examples/pascard · make test-pascard

Mark via implementation + tests (not docs alone):

1. **PASC-0 done:** Document nothing missing for Menhir+pretty+corpus≥50; add one surface syntax feature if gap (e.g. else-if chain or comment).
2. **PASC-2 done:** Ensure Host_eval covers Seq/If/Require/Let/Call; add missing test if any.
3. **PASC-4:** Use residual path that exercises BE-009 list builtins if lower can emit HeadList/NullList fold for fixed list — else strengthen PAdd-fold docs+tests.
4. **PASC-5:** Wire cost_report_json into CLI version or compile stdout once; test.

Commit. Report which WPs you claim DONE with evidence.
No goal-complete for whole goal.

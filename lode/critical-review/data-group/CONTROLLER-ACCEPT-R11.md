# Lane 76: controller acceptance after review r11 (2026-11-12)

Review r11 (codex gpt-6-astra, REVIEW-R11.md) found no compiler defect at
HEAD 37ea6cc54: 1,947 fresh BASE-HEAD mode pairs with no changed runtime
outcome, no BASE-success -> HEAD fault and no false CBL-85; the focused
suite passes 544/544; all 22 sweep DIFFs are alpha-equivalent with equal
FLAT bytes; the one inconclusive sweep cell (CU-229 default) is SAME on an
exclusive rerun; FLAT-byte fees show 0 rises over 5,263 rows.

Its single blocker (B1) concerns the author's scratch evidence analyzer
(T/datagroup/r11/analyze_r11.py), which is not shipped: exception pins do not
validate complete BASE evaluator evidence and refusal comparison drops the
compiler return code. The reviewer's own differential verification is the
evidence for acceptance, so the controller accepts the compiler change
without a further author round (repeated rounds would only refine a scratch
tool).

Correction to the author's reverted-repair report (per review r11): 36 matrix
rows newly revert to exact BASE behaviour in r11 (12 listed handler rows plus
adv-top/alias-loop-partial-data-group, adv-top/alias-loop-whole-data-group,
adv-top/unstring-tally-loop-group, r8-nesting/handler-add-group,
r8-nesting/handler-compute-group, r9-gen/a-strptr-idata-loop-grp,
r9-gen/a-unsptr-idata-loop-grp, r9-gen/a-unstal-idata-loop-grp, each at
def/O0/b0); the eight O0 alias rows were already BASE-parity in r10. The 31
suite reversions are accurate. All reversions are main's behaviour.

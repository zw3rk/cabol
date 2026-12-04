Reviewer: Claude Fable (subagent), lane 75 review r3, 2026-11-12

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-testinfra2, branch
family/test-infra2-20261111, HEAD 754d5a3f1 (controller's fix for r2
B2 on top of 155496fb1). Reviewed `git diff 155496fb1 754d5a3f1`:
scripts/test/midnight_affected.sh (+6/-2), midnight_affected_test.sh
(+8), USAGE.md (+17/-9). Read-only on the lane; tree clean.

# Verdict: ACCEPT

r2 B2 is closed, nothing regressed, and the USAGE text matches the
helper's behaviour. No BLOCKING findings. Lane 75 has no open review
findings from r1-r3 (r1 B1 closed in r2; r2 B2 closed here).

# B2 closure (verified)

Helper path case now reads
`scripts/test/skip_unless.sh|test/property/generated_*.ml|test/reg_M49_bounded_tool_invocations*|test/property/test_generated_properties*`
(midnight_affected.sh:150), and the header comment names the two new
patterns.

My r2 probes (T/testinfra2/review-r2/helper-adv2), new helper:

| Scratch commit | Edit | r2 exit | r3 exit | correct |
|---|---|---|---|---|
| m49 | test/reg_M49_bounded_tool_invocations.ml | 1 | 0 | yes |
| tgp | test/property/test_generated_properties.ml | 1 | 0 | yes |
| rootdune | root dune (env flags) | 1 | 1 | documented exclusion |
| dp | dune-project | 1 | 1 | documented exclusion |

No regressions: r1 adversarial repo (T/testinfra2/review-r1/helper-adv)
A 0, B 0, C 0, D 1, E 0, F0 0, F 0 — identical to r2.
scripts/test/midnight_affected_test.sh: 12/12 PASS (case 11 adds the
two B2 checks, both exit 0).

Real ranges: a8e5dff6e..c81482db2 -> 1 (unchanged); 59ac7b286^..59ac7b286
-> 0; c81482db2..754d5a3f1 -> 1; 155496fb1..754d5a3f1 -> 1 (the fix
commit touches USAGE.md and scripts/test/midnight_affected*.sh only,
none Midnight-affecting).

# USAGE.md "Midnight gate skip" (accurate)

Checked clause by clause against midnight_affected.sh at 754d5a3f1:
- always-affected paths: src/common/, src/parser/, src/validation/,
  src/midnight*, test/test_midnight*, test/golden/midnight/,
  test/reg_M49_bounded_tool_invocations*,
  test/property/test_generated_properties*, test/property/generated_*.ml,
  scripts/test/skip_unless.sh — matches the two `case` arms;
- dune rule: only a test/tests/executable stanza of a known non-Midnight
  test stays unaffected; Midnight stanzas (named or linking
  cabol.midnight / midnight_test_support) and every other stanza kind
  count as affected — matches stanza_map classes M/T/O and the hunk
  match (M or O);
- BASE/HEAD stanza parsing, fail-closed on git or parse failure — matches;
- known exclusion root dune / dune-project with the stated reason —
  matches r2's ruling;
- gate may skip only on exit 1; covered by the helper test — matches.
The stanza-kind list omits `data_only_dirs`, which the code treats as
class O like everything unrecognised; the text's "unknown" covers it.
Nonblocking nit only.

# Nonblocking

None new. The r2 nonblocking notes (N2 10 s wall margin is a host
assumption; N5 helper head-regex fail-closed behaviour) stand as
recorded; no action required.

# What I ran

- `sh scripts/test/midnight_affected_test.sh` at 754d5a3f1: 12/12 PASS.
- Helper against the r1 and r2 scratch repos' commits as listed above,
  and the four real ranges, all exits as listed.
- `git diff 155496fb1 754d5a3f1` read in full (three files; no src/,
  test/*.ml or dune change).
Scratch: T/testinfra2/review-r3/ (this file only; probes reused the r1/r2
scratch repos). Lane worktree untouched at 754d5a3f1.

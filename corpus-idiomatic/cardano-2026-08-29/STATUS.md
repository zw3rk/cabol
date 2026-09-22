# Corpus idiomatic campaign — rolling status

Updated: 2026-09-22. Branch `integration/corpus-idiomatic-translation-20260917`.

## Stage 0

- T-01..T-05 (digests, drift checks, branch, build, HARNESS): done, commit `73e1f5603`.
- T-06..T-10 (style guides, 240-row inventory, CABOL smoke, pilot, templates): done by the
  Stage 0 sprint, commit `29af6b77b`.
- Inventory: 240/240 rows classified. After Qwen review round 1, **134 selected** (CC-0133
  re-dispositioned `deferred-license-unrecorded-pending-user`) / 85 deferred / 20 excluded.
- T-11 Stage 0 exit review (qwen3.8-max, fresh context): **REVISE** round 1 — blocking F-1
  (license-gate inconsistency) and F-2 (HARNESS karda/cardalog commands) fixed by the
  controller; minors F-3 applied, F-4 queued to T-25. Focused re-review round 2 pending.
- Smoke (CU-041, CABOL): senior review **REVISE**, `a6_confirmed: false` — blocking F-1
  (`SCRIPT-PURPOSE.` on the locked tagged linkage, Phase 8 LD-C3); revise round 1 dispatched
  to a fresh lane per L-5; CBL-04 style-guide carve-out applied (root cause). All other five
  rubric classes passed with evidence.

## Queued

- Qwen re-review round 2: T-11 fix verification + revised CU-041 artifact.
- After ACCEPT on both: T-11 exit recorded, coverage row → `accepted-pending-route`, then the
  user go/no-go on the pilot (plan T-18) before wave dispatch (T-12+).
- User-held: license rulings that would flip ~15 deferred rows (GPL-blocked CC-0081/CC-0128;
  unrecorded-license rows incl. CC-0114-17, CC-0160-67, CC-0208, CC-0213, CC-0226/0227, CC-0235-37,
  now joined by CC-0133).
- T-25: qualify Marlowe exclusion wording ("among the row's corpus-attributed files") per
  review F-4.

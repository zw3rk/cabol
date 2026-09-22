# Corpus idiomatic campaign — rolling status

Updated: 2026-09-22 (after Qwen review round 2). Branch
`integration/corpus-idiomatic-translation-20260917`.

## Stage 0

- T-01..T-05 (digests, drift checks, branch, build, HARNESS): done, commit `73e1f5603`.
- T-06..T-10 (style guides, inventory, CABOL smoke, pilot, templates): done by the
  Stage 0 sprint, commit `29af6b77b`.
- Inventory: 240/240 rows classified — **134 selected** (CC-0133 re-dispositioned
  `deferred-license-unrecorded-pending-user` in Qwen round 1; catalogue unit_id nulled in
  round 2) / **86 deferred** / 20 excluded.
- T-11 Stage 0 exit review (qwen3.8-max): round 1 **REVISE** (F-1 license-gate
  inconsistency, F-2 HARNESS karda/cardalog `parse` commands nonexistent) — fixed.
  Round 2 **REVISE** (R2-F1 stale `-- parse` in sections/karda.md + cardalog.md and
  STYLE-GUIDE assembly; R2-F2 dangling CC-0133 unit_id; R2-F3/F4 stale counts) — all
  corrections applied. Reviewer's stated bar: after these fixes the exit "is a re-check
  of four files, not a re-review" — round-3 micro-recheck pending; on ACCEPT, T-11 exits.
- Smoke (CU-041, CABOL): round 1 **REVISE** (`SCRIPT-PURPOSE.` on the locked tagged
  linkage, Phase 8 LD-C3; CBL-04 style-guide root cause carved out) → revise round 1
  applied by a fresh lane → round 2 **ACCEPT, a6_confirmed true**. Coverage state is
  `accepted-pending-route` (A6); re-verifies at each wave integration gate. **The
  campaign's first artifact is fully through the translate → gate → review → revise →
  re-review loop.**

## Review loop state (qwen3.8-max, per the 2026-09-22 review-provider substitution)

- review-log.jsonl: 4 rows (rounds 1 and 2, both reviews).
- Dossiers under `lode/language-family/corpus-translation-2026-09-17/reviews/`:
  stage0-exit (r1, r2), smoke-cu041 (r1, r2).

## Queued

- Round-3 Qwen micro-recheck of the four corrected files → T-11 exit recording.
- After T-11 exit: user go/no-go on the pilot (plan T-18) before wave dispatch (T-12+).
- User-held: license rulings that would flip ~16 deferred rows (GPL-blocked CC-0081/CC-0128;
  unrecorded-license rows incl. CC-0061/0062, CC-0114-17, CC-0133, CC-0160-67, CC-0208,
  CC-0213, CC-0226/0227, CC-0235-37).
- T-25: qualify Marlowe exclusion wording (review r1 F-4); unify
  `deferred-license-unrecorded*` label taxonomy (r2 R2-F7).
- Carried artifact items: aiken.toml Apache-2.0/meshjs lineage note (license hygiene);
  vodka predicate mapping re-verify at wave integration gate.

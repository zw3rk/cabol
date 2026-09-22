# Corpus idiomatic campaign — rolling status

Updated: 2026-09-22 (**Stage 0 exited**). Branch
`integration/corpus-idiomatic-translation-20260917`.

## Stage 0 — EXITED 2026-09-22

- T-01..T-05 (digests, drift checks, branch, build, HARNESS): done, commit `73e1f5603`.
- T-06..T-10 (style guides, inventory, CABOL smoke, pilot, templates): done by the
  Stage 0 sprint, commit `29af6b77b`.
- T-11 exit review (qwen3.8-max, 3 rounds): r1 REVISE (license-gate inconsistency,
  HARNESS karda/cardalog commands) → fixed; r2 REVISE (4 mechanical leftovers) → fixed;
  r3 recheck **ACCEPT** → **Stage 0 exit recorded** in `campaign.lock.json`
  (`stage0_exit` block) and `review-log.jsonl` (5 rows).
- Inventory at exit: 240/240 rows — **134 selected / 86 deferred / 20 excluded**.
- Smoke (CU-041, CABOL): **ACCEPT, a6_confirmed true** — first artifact fully through
  translate → mechanical gate → review → revise → re-review; state
  `accepted-pending-route` (A6), re-verifies at each wave integration gate.

## Next gate: user T-18 go/no-go

The pilot (10 units × 5 languages = 50 artifacts) is selected and the template is
smoke-proven. Wave dispatch (T-12+) starts only on the user's explicit go.

## Queued / user-held

- User-held: license rulings that would flip ~16 deferred rows (GPL-blocked
  CC-0081/CC-0128; unrecorded-license rows incl. CC-0061/0062, CC-0114-17, CC-0133,
  CC-0160-67, CC-0208, CC-0213, CC-0226/0227, CC-0235-37).
- T-25: qualify Marlowe exclusion wording (r1 F-4); unify
  `deferred-license-unrecorded*` label taxonomy (r2 R2-F7).
- Carried artifact items: aiken.toml Apache-2.0/meshjs lineage note (license hygiene);
  vodka predicate mapping re-verify at wave integration gate.

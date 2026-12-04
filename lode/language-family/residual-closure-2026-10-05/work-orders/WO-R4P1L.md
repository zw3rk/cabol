# WORK ORDER — Lane R4-P1/cardalog (parameter surface spelling)

Stage R4 wave 1 (goal SS0.4; the design dossier is BINDING:
`lode/language-family/residual-closure-2026-10-05/R4-parameterization-design/DESIGN-REVIEW.md`
SS3(iv) + SS4 items 3-4; the shared law SUB-PARAM-1 is committed in
STYLE-GUIDE.md). Worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p1l-res01`, branch
`family/r4p1l-res01`; branched from the controller HEAD at dispatch.
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Give cardalog its sanctioned parameter spelling, wired to the R4-P0 seam
(Backend_config.script_params + src/backend/apply_params; the CLI flag
exposure is THIS wave's to wire per the P0 realignment):

- Spell parameters per the dossier sketch: declared `param name/1` deployment facts; answer the baking-vs-runtime-fact posture question with evidence. The spelling
  DECLARES leading binders (names in declaration order); values come
  ONLY from the deployment sidecar at compile time (SUB-PARAM-1).
- Wire the seam: the frontend's compile invocation accepts the sidecar
  flag, threads Backend_config.script_params, and the applied instance
  + envelope (script_params_info) flow per P0.
- DATA ONLY + FAM-2 (the shared law): the channel never carries
  functions; identity literals stay unsanctioned in source AND sidecar.
- Value-level evidence: parameters consumed end-to-end through the
  APPLIED instance (the reference evaluator proves the sidecar value
  changes the verdict); located refusals for spelling malformations and
  the P0 BE-PARAM codes surfacing through the CLI; determinism
  (same sidecar = byte-identical applied artifact).

## Design constraints

Additive-only (the language's 154 rows hold vs sweep-r3-final.jsonl);
the locked fixtures' behavior unchanged (their param lists stay empty
trailing-ctx convention unless the spelling touches them — verify
byte-stable compile); failure-set gate (--force; 17 base, 0 NEW);
pinned-test changes only as disclosed capability flips; serialized
builds; REGISTER PROPOSAL drafted CLG-28 (verify the number is free at
your fork; siblings may race — controller assigns finals) citing
SUB-PARAM-1.

## ACL (write only)

src/cardalog/, test/cardalog/, your report
`lode/language-family/residual-closure-2026-10-05/lanes/R4P1L-REPORT.md`.

## Definition of done

Per COMMON-LAWS (dispositions N/A) plus the value-level applied-instance
evidence above; dispositions N/A (no coverage rows owned).

## Disclosed excursion (controller-recorded at review dispatch)

The lane's report discloses the root Makefile (mechanical golden targets, the COMMON-LAWS-mandated class) and the committed goldens test/golden/params/cardalog_min_total_25.{uplc,sidecar.json}; the reviewer rules on them explicitly.

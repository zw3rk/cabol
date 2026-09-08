# Karda staged implementation handoff

Base d5eb11e31c3c7e07d36e70b0f43202ac23e52605; branch family/karda-astra-completion-20260908. Implementation only, awaiting independent approval/controller integration; no push.

Bounds RED 9e8ed4e8f: `timeout --kill-after=30s 1200s dune exec test/karda/test_enrolled_bounds_purpose.exe` exit 1, 13 cases/5 failures. GREEN d3135cbf9 same command exit 0, 13/13; counters identities10/signatory40/output4/input4/policy4/52 bound walks, separate Cancel1, wrong purposes50, source mutants10. Fixed latent threshold cardinality and branch-artifact alias bugs in old partial RED. Logs `/private/tmp/cabol-completion-20260908/karda-astra/bounds-{red,green}.log`.

CPS RED 39d771faf: `timeout --kill-after=30s 600s dune exec test/karda/test_ox_cps_spans.exe` exit 1, 20 cases/14 failures. Net tests ported, old map digests/name FIFO expectations replaced with exact node-origin regressions. Implementation continues.

## Controller-owned shared blocker identified

`src/backend/residual_sc_fragment.ml:5427` `bounded_value_paid_to_at_least_core` receives a single `~sp`. All four entrypoints pass `span threshold_site` (5925, 5971, 6003, 6055), despite separately accepting loop/projection/filter/sum/threshold/overflow sites and assigning declaration tables accordingly. As a result FC05 live CPS contains no exact `matches` Array_ir span `test/karda/public-fc05.karda:2:9-2:40` (focused RED case6). Giving every variable the declaration location by name would reintroduce the rejected retrofit. Root must thread actual phase spans into the private paid-output core and use them at construction; preserve public helper signatures/semantics, add paired phase-origin tests. Karda supplies the correct filter_site already at src/karda/fc05_live_core.ml:598. Do not claim this slice complete without the root repair and recomposed tests.

Other independent Karda repairs continue. Published maps/goldens/qualification records remain untouched.

## Staged refinement of the shared blocker

After removing the old queues and preserving the three FC01 `matches` node occurrences, the explicit checked-coordinate test proves all three are incorrectly stamped `test/karda/public-fc01.karda:6:13-6:42` (paid_enough) instead of `:2:9-2:40` (matches). Both FC01 and FC05 are blocked by the same shared paid-output core's single threshold span. Current focused suite: 22 cases / 2 failures, all other 20 pass, including early-removal/late-survivor O0–O3, source shift by +3 lines/+4 columns, exact output leaf, explicit declaration override versus node origins, unqualified paths, raw constructors and private residuals. The unchanged public fragment signatures already accept the required phase sites; fix only their private core span threading in root.

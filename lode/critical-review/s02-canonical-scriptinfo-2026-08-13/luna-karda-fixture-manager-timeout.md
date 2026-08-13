VERDICT: DEFERRED
LANE: karda-s02-fixtures
BASE: 9ca7a04bceafcc44958b984d5ae3274dd6ae82db
TIP: 9ca7a04bceafcc44958b984d5ae3274dd6ae82db
GLM_DISPATCH_EXIT: 124
GLM_ACTUAL_EXIT: unavailable
GLM_LOG: /tmp/glm-lane-501/karda-s02-fixtures-20260813-181255/karda-s02-fixtures.log
GLM_META: /tmp/glm-lane-501/karda-s02-fixtures-20260813-181255/karda-s02-fixtures.meta.env
TESTS: Focused gates exit 0: K1B 7, FC01 8, FC03 8, FC05 10, Karda 242, CLI 14. PluC: FC01 CPU=20556294 memory=80603; FC03 CPU=29560977 memory=124661; FC05 Claim CPU=28556538 memory=116831, Cancel CPU=17525340 memory=71955. `make test-karda`, examples, portfolio, backend, validity-arity-PluC, generated parity all exit 0. Parity audit/self-test exit 2 because PasCard was not built. Native identity exit 2: 3/4 passed, controller-owned Karda case failed. Parity honesty exit 2 before producing 0/16, 16/16, 0/16.
COMMITS: none
DIFF: No committed paths. Uncommitted exact six ACL files; 482 insertions, 23 deletions; full diff reviewed; `git diff --check` exit 0.
STATUS: ` M test/karda/test_fc01_live.ml`; ` M test/karda/test_fc03_live.ml`; ` M test/karda/test_fc05_live.ml`; ` M test/karda/test_k1b_semantic_specialization.ml`; ` M test/karda/test_k1f_fc05_cli.ml`; ` M test/karda/test_k1f_fc05_cli.ml`; ` M test/karda/test_karda.ml`; manager-owned `?? .glm-wo/LUNA-MANAGER-KARDA-S02.md`; manager-owned `?? .glm-wo/WO-KARDA-S02-CANONICAL-FIXTURES.md`
TRAILERS: No commits; no forbidden trailers; no committed `.glm-wo` files.
REPAIRS: 0 — timeout and missing actual child exit require DEFERRED.
REVIEW: /tmp/glm-lane-501/karda-s02-fixtures-20260813-181255/karda-s02-fixtures-review.md
RESIDUALS: - GLM turn cancelled after timeout; six edits remain uncommitted. - Required parity count probe did not reach its expected classification.
CLAIM: Karda S-02 fixture migration only; not integrated; parity unchanged
PUSH: none

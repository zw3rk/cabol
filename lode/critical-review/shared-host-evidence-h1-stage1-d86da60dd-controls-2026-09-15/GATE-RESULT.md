# H1 Stage 1 gate result

Candidate: `d86da60dd579af992dc6a0d57ff96487d856cff3`

Command:

```sh
timeout --kill-after=10s 190 python3 -B test/family/host_evidence/h1_contract/run.py --contracts --evidence-dir /Users/angerman/Projects/zw3rk/cabol/lode/critical-review/shared-host-evidence-h1-stage1-d86da60dd-controls-2026-09-15/raw-controls
```

Result: **failed**, exit status 1. The driver ran 45 tests in 9.109 seconds. Forty-four passed and one raised an error.

The failing regression attempted to change the observed Dune output before it called the oracle. Dune had created the `.cmi` as read-only, so the test raised `PermissionError` before it could test the intended semantic rejection:

```text
ERROR: test_later_output_tampering_is_not_a_candidate_fact
PermissionError: [Errno 13] Permission denied:
'/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/h1-stage1-controls-3en0b4db/project/_build/default/dir_collision_a/.collision_a.objs/byte/collision_a__A.cmi'
```

The retained `raw-controls` directory is the successfully published raw compiler and Dune observation bundle. It is not a qualification receipt. This failed test run does not accept Stage 1, H1, H2, or H3.

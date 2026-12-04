Implemented and committed the repair.

Candidate verdict: PASS for the requested work order gates; pending controller review. This is not an independent acceptance or R1-B+ claim.

- Base: `3243e171`
- Prerequisite tip: `5345f71d`
- Repair commit: `2678fbcd`
- No push performed.

Changed paths:

- `src/family_evidence/cabol_family_evidence.ml`
- `src/family_evidence/cabol_family_evidence.mli`
- `test/family/test_receipt_r1.ml`
- `scripts/test/family/test_receipt_r1_api_boundary.sh`

Repairs include length-framed profile transcripts, canonical sets, full nominal validation, deterministic authorization auditing, named mutation checks, and sealed `Accepted` APIs. Plain bytecode/native consumers now depend only on `cabol.family_evidence`.

Red evidence:

- Baseline API probe exited `2`: `Accepted.raw_bytes` compiled unexpectedly.
- Preserved review evidence covered delimiter collisions, invalid internal nominals, case ordering, authorization theater, and discarded mutations.

Final command results:

- All original R1-A commands: exit `0`, except parity completeness: exit `2` as required.
- Parity: `required_cells=16`, `non_example_cells=16` → `0 example / 16 test-only / 0 absent`.
- `make test-common-findlib-link`: `0`
- `make test-backend`: `0`
- `bash -n ...test_receipt_r1_api_boundary.sh`: `0`
- `git diff --check`: `0`
- Installed package: one root CMI, no `.private` or authority-bearing CMI.
- No parity paths changed from base.
- No prohibited trailers.

Residual dirt is only the preserved untracked `.luna-wo/` directory.

**ACCEPT**

Reviewed candidate `bc0ff695b432d092f2ecd11691bd3144b59b5bfb` against exact
production base `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f`. This fresh Astra
review applies only to the closed L01–L08 contract in
`WO-PASCARD-FINITE-RED-ORDINARY-DESTRUCTURING-2026-09-18.md` and
`FINITE-RED-PROTOCOL-2026-09-18.md`, both read from controller commit
`5d256c2eb4981489a8461fd1a763f57456ddda6c`.

The candidate contains exactly the allowed Makefile target and its `.PHONY`
declaration, plus `tests/test_finite_red_ordinary_destructuring.py`.
All five production files are byte-identical to the exact base in both the
author checkout and the independent review clone. The source pair, support,
runner, fixture bundle, fixture commit, registry order, commands recorded from
the design, stream hashes, and literal oracle projections match the committed
table. There are eight rows and no additional specimens or assertions of
language coverage. No broken row IDs were found.

The observer calls the real `src.census.ocaml_facts`, passes its unmodified
facts to `src.census.source_inventory`, obtains fresh facts from
`src.check._checker_facts`, and passes the real rows and fresh facts to
`src.check.validate_ownership_obligations`. The checker rows use the real
`src.check._required_external_call`. Inspection found no replaced functions,
fabricated facts, edited dependencies, or altered rows before validation.
The production validator itself recomputes its required external calls.

Both native commands compiled and ran successfully. The external specimen
returned `external:x\n`; the local sibling returned `local:x\n`. Both compilers
emitted only the pinned warning 8 for the partial `Some` pattern. The local
sibling therefore denies external ownership for the intended semantic reason:
its selected function has local origin. It is valid OCaml, and its empty
ownership lists are the specified successful controls.

The independent run reproduced the complete table:

| ID | Observed result on the exact production base | Result |
|----|----------------------------------------------|--------|
| L01 | Exit 0; stdout `external:x\n`; empty stderr | pass-control |
| L02 | Exit 0; stdout `local:x\n`; empty stderr | pass-control |
| L03 | Dependencies `[]`; status `measured` | fail-for-defect |
| L04 | Dependencies `[]`; status `measured` | pass-control |
| L05 | Required calls `[]` | fail-for-defect |
| L06 | Required calls `[]` | pass-control |
| L07 | Diagnostics `[]`; status `measured`; accepted measured closure `true` | fail-for-defect |
| L08 | Diagnostics `[]`; status `measured` | pass-control |

Only L03, L05 and L07 fail. The actual external application at `[92,104)`
executes, but its ownership dependency and independently required call are
omitted. The unchanged producer row consequently obtains measured closure.
L07 tests this composed admission exactly as the design states; it does not
claim that the base validator independently detects the omission. No setup,
import, tool, timeout, invalid-source, or empty-leaf failure was counted as
semantic red.

All seven author preflight claims were checked against the candidate and raw
evidence. The supplied JSON files parse, identify the exact candidate, and
match their supplied SHA-256 values. Every receipt leaf has its expected
value, complete observation, and verdict. Both receipts' eight raw stdout and
stderr streams match the design's retained streams byte for byte. Native
compiler/run records and successful setup records are retained separately.
The source/AST scan found no forbidden substring, empty mapping, or inferred
form list. The literal sources and bundle were also compared with the pinned
Git blobs, not just with their declarations in the test.

The reviewer left the author checkout read-only and used a separate shallow
clone at `/private/tmp/pascard-finite-red-review-93a5i2a4/candidate`. Commands
and outcomes:

- From `/private/tmp/pascard-finite-red-review-93a5i2a4`,
  `git clone --depth 2 --single-branch --branch family/pascard-stage0-finite-red-astra file:///private/tmp/cabol-pascard-stage0-finite-red-astra /private/tmp/pascard-finite-red-review-93a5i2a4/candidate`:
  exit 0 under a 45-second subprocess deadline.
- In that clone, `git rev-parse HEAD HEAD^`: exit 0; exact candidate and base
  above. `git diff --exit-code HEAD^ HEAD -- src`: exit 0, empty output.
- In that clone,
  `timeout --kill-after=5s 190s make -j 1 test-finite-red-ordinary-destructuring`:
  completed in 5.813 seconds. Make exited 2 because the test exited 1 for
  exactly L03/L05/L07. All eight observation commands, both native compilers,
  both native executions, and all setup commands exited 0 without timeout.
  The target also supplies its own 180-second bound; the helper build uses
  `make -j 1 build` with a 60-second deadline.
- From the controller,
  `timeout --kill-after=5s 60s python3 -B /private/tmp/pascard-finite-red-review-93a5i2a4/audit.py`:
  exit 0, `PASS`. This retained audit compares the committed table, sources,
  production bytes, preflight, receipts, projections and complete raw streams.
- In the author checkout,
  `git diff --check a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f bc0ff695b432d092f2ecd11691bd3144b59b5bfb`:
  exit 0, empty output.

Evidence paths and SHA-256 values:

| Evidence | SHA-256 |
|----------|---------|
| `/private/tmp/cabol-pascard-stage0-finite-red-astra/_build/committed-preflight.json` | `c87392c76f5bc1c5836b53d6df526038aa542bc4c62824f39d59e4a0dbb14b3c` |
| `/private/tmp/cabol-pascard-stage0-finite-red-astra/_build/finite-red-ordinary-lsww68pm/receipt.json` | `29343cff77781c5d686608bfa486a792f017f7589c16e169b0c7c275fc7ca943` |
| `/private/tmp/pascard-finite-red-review-93a5i2a4/candidate/_build/finite-red-ordinary-hm8je2_e/receipt.json` | `aa0d71c46ddd05ff4eab65ff0252bb562c5d9e007599e3bb67c660157c5576ec` |
| `/private/tmp/pascard-finite-red-review-93a5i2a4/commands.json` | `5694e589cc529f76761c588ca315c9e2a1aa51478628fa56f66e6f7ce9e99704` |
| `/private/tmp/pascard-finite-red-review-93a5i2a4/audit.py` | `4e3c30c77a65c15ee1aa8ca58ac2e4b2e7574ba7eb575e4ab2159514177aedf4` |
| `/private/tmp/pascard-finite-red-review-93a5i2a4/audit.json` | `cd842d9e5045dee4ecdc56a5e63660ef6ead9991aff8eed34d7946513dc4bba9` |

The freshly built helper hash is
`5011843998a57f4d2cd5d878c5a2897b7e9c9e17d91ff0f93223304282d05142`, matching
the design. The retained design observer and evidence archive also match
their committed hashes.

The candidate remains at `bc0ff695b432d092f2ecd11691bd3144b59b5bfb` on
`family/pascard-stage0-finite-red-astra`, with empty porcelain status. The
controller was at `5d256c2eb4981489a8461fd1a763f57456ddda6c` on
`integration/four-language-completion-20260908` before this review-only
commit. Its modified `migration-ledger.json` and untracked
`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.goal` and `.plan` were
preserved byte for byte. No production, test, design, held fixture, or
author evidence was changed. Full and heavyweight gates were not run under
this bounded review assignment. No push was made.

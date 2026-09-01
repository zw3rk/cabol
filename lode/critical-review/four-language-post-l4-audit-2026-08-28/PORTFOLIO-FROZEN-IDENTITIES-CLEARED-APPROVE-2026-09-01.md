# Frozen portfolio identities cleared review

**Reviewer:** independent GPT-5.6-sol xhigh review agent

**Base:** `23bcc31a7`

**Candidate:** `4aaedf84d`

**Verdict:** **APPROVE** — no HIGH or MEDIUM finding.

## Exact parent/head comparison

- Parent: 18/27 portfolio selectors passed. Failures were selectors
  `0,1,2,4,7,12,17,23,25`.
- Candidate: 25/27 passed. Only selectors `23` and `25` remain red, for the
  already-separated FC07 cross-language datum-shape and CardaLog grammar
  defects.
- The eight corrected selectors `0,1,2,4,7,12,17,26` pass together.
  Selector 26 also enforces frozen fixture authority.

## Reviewed boundary

- The tests use exact 28-byte beneficiary, attacker, custodian, and owner
  identities and the exact 32-byte `11…11` transaction ID.
- Each case is loaded by exact frozen ID and checked against its frozen
  expected result.
- Spending shape, output reference, transaction ID, datum shape, redeemer,
  and signatories are all checked before use.
- The exact identities are tied to the canonical FC01, FC02, and FC07 source
  files. No route, source path, artifact check, or evaluation function changed.
- The original positive and negative categories remain. FC02 still covers
  absent owner, message mismatches, and non-bytes redeemers, and adds extra-NUL
  and noninterference vectors.
- Dune declares the exact helpers, libraries, frozen JSON, and runtime source
  dependencies.
- The commit changes only `test/family/dune` and
  `test/family/test_portfolio.ml`. It has no production or installed API
  effect.

`git diff --check 23bcc31a7..4aaedf84d` passed and the candidate worktree was
clean. The two remaining portfolio failures are owned by the separately
implemented PasCard/Karda/CardaLog FC07 lanes, not by this fixture correction.

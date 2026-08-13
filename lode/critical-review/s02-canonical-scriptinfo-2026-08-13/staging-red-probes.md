# S-02 dependent staging red probes

Date: 2026-08-13

These probes were run from the reviewed S-02 staging parent
`9ca7a04bceafcc44958b984d5ae3274dd6ae82db`. They establish the exact red
fixture and baseline frontier before the language-owned GLM migrations. They
do not accept S-02 and do not change the 0/16 parity matrix.

## CardaLog

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-s02-fixtures-20260813`
- Branch: `family/cardalog-s02-fixtures-20260813`
- Command: `timeout 1200 nix develop -c make test-cardalog`
- Exit: `2`
- Captured log: `/tmp/cabol-cardalog-s02-fixtures-20260813.log`

Semantic or real-PluC failures owned by the CardaLog fixture work order:

- FC03 same-artifact live matrix and PluC cost;
- FC01 compiled association, live-artifact matrix, and PluC cost;
- bounded authorization eligible-signer live context;
- tooling CLI FC03 direct-native positive runtime evidence.

Separate baseline failures, outside the semantic-fixture ACL:

- FC05 retained-branches artifact;
- tooling representative mapped-site count, expected 62 and measured 59.

The other CardaLog tests completed successfully. The command failed at the
expected staged boundary.

## Karda

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-s02-fixtures-20260813`
- Branch: `family/karda-s02-fixtures-20260813`
- Command: `timeout 1200 nix develop -c make test-karda`
- Exit: `2`
- Captured log: `/tmp/cabol-karda-s02-fixtures-20260813.log`

Semantic or real-PluC failures owned by the Karda fixture work order:

- FC03 live matrix and PluC cost;
- FC01 live matrix and PluC cost;
- FC05 three-way artifact, lazy-dispatch/malformed, bound, duplicate, and
  PluC-cost cases;
- K1B FC01 reference acceptance;
- K1F FC05 public-CLI live matrix;
- aggregate public FC01 and FC05 live matrices.

The remaining Karda tests completed successfully. No baseline update was made.

## Source-site inventory

A structural source search on the staging parent found the retired empty
ScriptInfo shape at exactly the CardaLog and Karda frontend test paths named by
their frozen ACLs, plus one controller-owned Karda helper at
`test/family/test_native_identity.ml:347`. The controller helper has its own
dependent work order. Search hits in Karda malformed-data controls are not
automatically ScriptInfo builders and must be classified structurally before
editing.

## Boundary

The probes support the staged order only:

1. reviewed S-02 controller source;
2. CardaLog and Karda semantic fixture migrations;
3. controller-owned family-native Karda fixture migration;
4. separately measured baseline migrations;
5. complete bounded language, family, backend, and real-PluC gates;
6. fresh cleared-context Sol xhigh acceptance;
7. controller integration.

No frontend source or test file was edited by the controller. No cap,
baseline, business outcome, or parity state changed.

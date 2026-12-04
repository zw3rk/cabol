# Sample-parity M-V6A architecture record

Date: 2026-08-13

## Outcome

M-V6A is **DEFERRED after 2/2 rejected ordinary Luna attempts**. No schema-v3
product code was accepted. The conditional third dispatch was authorized only
after a candidate passed manager gates and a fresh Sol xhigh candidate review
found a bounded defect. Neither candidate passed manager gates, so that
condition was not met and no third dispatch occurred.

M-V6B-E and the downstream sample-parity dependency chain did not start.
Accepted truth remains schema v2, 0 `example`, 16 `test-only`, 0 `absent`,
completeness RED. Equal sample coverage is not falsified. No cell was promoted.
No push occurred.

## Architecture freeze

The user authorized clean-room M-V6 after M-V5A stopped DEFERRED. A fresh
cleared-context Sol xhigh reviewer inspected controller base `63becb98c`, the
accepted schema-v2 boundary, prior failure dossiers, current parser entry
points, and reviewed future work orders.

The reviewer returned **PASS for implementation against the frozen two-file
M-V6A architecture**. This is not product acceptance and promotes no sample
cell. Accepted truth remains schema v2, 0 `example`, 16 `test-only`, 0
`absent`, completeness RED.

The review is preserved verbatim:

| File | Bytes | SHA-256 |
|---|---:|---|
| [`sol-xhigh-architecture-freeze.md`](sol-xhigh-architecture-freeze.md) | 30,041 | `677e9361df88505314541e39b4a399c3e3400bb2097af8bffc9f3abb02a943d9` |

No M-V3, M-V4, or M-V5 rejected product source may be reused. Their verified
counterexample shapes remain mandatory tests. The implementation ACL is exactly
the two new schema files named in the review. Luna remains the implementation
workhorse through a reviewing middle-manager; fresh manager gates and a new Sol
xhigh candidate PASS are still required before integration. No push occurred.

## Worktrees and attempt accounting

- Controller and both clean-room bases:
  `13f2810aad04820753afab6d76f87e4a763fffb5`.
- Attempt 1 worktree/branch:
  `/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv6a-20260813`,
  `audit/sample-parity-mv6a-20260813`.
- Attempt 2 worktree/branch:
  `/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv6a-r2-20260813`,
  `audit/sample-parity-mv6a-r2-20260813`.
- Every model launch used `gpt-5.6-luna`, mode `impl`, effort `high`, and an
  outer 2,400-second timeout.
- Two adapter preflight exits occurred before the first model launch because
  model-fleet supplied obsolete `--full-auto` to Codex CLI 0.147.0. They
  changed no files and consumed no Luna attempt. A manager-local compatibility
  shim mapped only that obsolete flag to current `--approve-for-me`; its final
  SHA-256 was
  `db628beeeb6ac9e3f0d31351718f31e2f7ec552174e329887edb6c972358f4d1`.
- No rejected source was copied between worktrees. Attempt 2 began with both
  authorized files absent at the original base.

## Attempt 1 — rejected

Luna returned exit 0 and committed rejected forensic candidate
`ab2b80e471e6bd27bd317bb7620f28a7339ebd4a`. The diff contained exactly the
two authorized files, 1,502 inserted lines. Its aggregate printed 148 PASS
cases, but manager inspection found ceremonial and aliased tests before Sol
review:

- `source-facts-match-root-bytes` was a literal no-op;
- all 27 required digest cases plus `invalid-case-digest-sensitive` called one
  generic plan mutation that added an unrelated key;
- `unreferenced-vector` executed the duplicate-vector control;
- `invalid-source-reused-across-cells` did not construct two cells;
- `cross-sample-group-lending` executed invalid-source reuse;
- second-sample FC controls did not build the required validated two-sample
  plans;
- distinct arbitrary-argv and derived-map controls executed the same generic
  extra-binding mutation.

This violated the rule that every named case reach and assert its intended
branch. Manager gates failed, so no Sol candidate review was requested.

## Attempt 2 — rejected

The second work order explicitly named every attempt-1 false green and required
an explicit closed registry, separate owning-field digest mutations, and real
cross-cell/two-sample controls. Luna returned exit 0 without a commit because
the isolated worktree initially lacked the repository's ignored local
`dune-project`. The manager supplied an exact untracked copy of the controller
file and ran a bounded `timeout 1200 dune build`, which passed. Thus the local
environment gap did not determine rejection.

The visible test surface improved: aggregate 148/148 passed, all 148 named
cases passed independently, and retained v2 gates passed. However, a separate
manager counterexample harness reproduced seven product false greens:

1. A closed profile object with changed `availability` was accepted.
2. A closed profile object with changed `language_version` was accepted.
3. Standalone Unit input with an arbitrary token was accepted.
4. `ValidatedPlan.cells` was mutable while its stored digest stayed stale.
5. `TrialIdentity.executed_input` was mutable after digest construction.
6. The group digest API accepted a group without complete ordered source facts
   or rendered argv.
7. A repository authority path containing a backslash was accepted.

The stage ACL test was also non-authoritative: it computed its “changed” set by
filtering the repository tree to the two allowed paths, so it could not detect
an out-of-ACL file. These failures violate the frozen closed-profile,
immutability, exact Unit, complete digest, normalized-path, and ACL gates.
Manager gates failed, so no Sol candidate review was requested.

## Independently reproduced gates

The following results characterize candidate 2 but do not accept it:

| Command/check | Cap | Result |
|---|---:|---|
| `python3 -m py_compile` on both candidate files | n/a | exit 0 |
| aggregate v3 case runner | 1,200 s | exit 0; 148/148 |
| every listed case, one process per ID | 1,200 s each | 148/148 exit 0 |
| manager false-green harness | n/a | exit 0; 7/7 false greens reproduced |
| `timeout 1200 dune build` after ignored local setup | 1,200 s | exit 0 |
| `make test-language-sample-parity-self-test` | 1,200 s | exit 0 |
| `make test-language-sample-parity-audit` | 1,200 s | exit 0 |
| `make check-language-sample-parity-generated` | 1,200 s | exit 0 |
| `make test-family-portfolio` | 1,200 s | exit 0; 13/13 |
| `make test-family-native-identity` | 1,200 s | exit 0; 4/4 |
| direct completeness | 1,200 s | exit 1; 16 required and 16 non-example |

The four v2 files remained exactly byte-identical to the architecture freeze.
The direct completeness result remained `SAMPLE-PARITY-COMPLETENESS-RED`.

## Raw evidence ledger

Raw worker output stays outside the repository in the manager evidence root;
the repository records locations, byte counts, and hashes rather than adding
multi-megabyte stderr logs or rejected source.

| Evidence | Bytes | SHA-256 |
|---|---:|---|
| Attempt-1 work order | 5,292 | `bd46dc02ee4a85e3fb19ee8d2dc2b2bbda1d71ba149a3e8c7b1762c5ac44c92a` |
| Attempt-1 response | 716 | `66c3de97d5272b9bd692dd49d585e16299f5aa82410386d05f1b9410933c3da3` |
| Attempt-1 metadata | 266 | `9892b068dbad90bc03e42c4b1fb6d7e1072694f6fb089335ae8ade8dafbab4ba` |
| Attempt-1 stderr | 13,023,696 | `fc204a2927a4de90a322725b8ddf0161469920a0a10b7e70b3d7433cfcb251e3` |
| Attempt-1 rejected diff | 85,389 | `d7f20f45c6a3b2eb32b62f30dca832c2e8d8b15fd68904b5da3b45a53fe2ebbb` |
| Attempt-2 work order | 6,312 | `eb0a8fd4b00bf18866b813d75d8cd806a61cd0916e4a14b1d6baa2d9c9114c10` |
| Attempt-2 response | 824 | `e8d13c03bc926dff591edd77a1670c6166e53e79a7ee9c49946ad867ed0615cc` |
| Attempt-2 metadata | 269 | `7f40a9ee5273683a9745619446f46765a2ec4c01c3f877329b87789b31c45edf` |
| Attempt-2 stderr | 7,214,954 | `47c962c4768bfbd8e7962219f11d1f2ee4e0286aa0511b6877a254bbb6936a3c` |
| Attempt-2 schema diff | 45,332 | `c678ffd35bfd91e68e0e472ca839fe26a60a2d95fb4643bcb11ce7ab5dc6e8d5` |
| Attempt-2 test diff | 50,363 | `d56d0ba89fe943fb5e60d3a3a3d77199ee102b37b70d7f15506b4cd216ea2fc9` |
| Manager counterexample harness | 3,761 | `b92191846c0a3a2b51eebc44e4838b491cf8090513fdc92aae9ee439e0830621` |
| Manager counterexample output | 364 | `5518f4399081b8d0ac907a543219a0961d273a4ca4423445907935d0511fd842` |
| Aggregate output | 4,797 | `6a069742615e9c0fa2995a6e1331e478c9072b924cda711ba16344d1843b4b60` |
| Individual-case output | 6,706 | `4491d233a39e1b3eedc1deec21bb18bbee07133f3e344cc4d5c50f2fa9dbe03d` |
| Completeness output | 7,055 | `07ece736172cab17c027b22d9ec38d1ae1ef4b6f8bf751ce6336f1698417553c` |

Pre-model adapter failure logs are preserved separately:

- obsolete `--full-auto`: 230 bytes,
  `51178ff8919a440f35813ea4d3b98344e42f974e2c0aff4b6424a32417e14273`;
- invalid first compatibility mapping: 206 bytes,
  `a4579eae6ed0babd16921d1d981b791d153330ecd6040053025a71a3cbab52ab`.

## First exact frontier

The first exact remaining frontier is not the route inventory or visible
148-case runner. It is **closed, immutable, digest-complete authority**:

- every supplied `RouteProfile` must equal its frozen registry entry in every
  field;
- validated plans and trial identities must deeply freeze all nested data;
- Unit tokens and POSIX repository paths must validate exactly at their public
  primitive boundaries;
- group/vector/trial digest constructors must accept only complete normalized
  authority objects, including ordered source facts and rendered argv;
- ACL and named-case meta-tests must observe real candidate state rather than
  filter it into a predetermined answer.

M-V6A has not been falsified. Further implementation requires new explicit
authorization because both ordinary attempts are consumed and the conditional
review-directed repair gate was never reached.

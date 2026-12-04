# Sample-parity M-V7A gate-rationalization record

Date: 2026-08-13

After M-V6A stopped DEFERRED, the user explicitly authorized lowering gates
that exceeded or sat outside the real schema trust boundary. A fresh
cleared-context Sol xhigh reviewer inspected the M-V6A architecture, dossier,
rejected attempt-2 source, and recorded manager counterexamples.

The reviewer returned **PASS for the reduced M-V7A architecture**. It retains
complete origin/digest binding and the honest 0/16 boundary while moving
profile closure, Unit tokens, snapshot safety, POSIX paths, and ACL checks to
their narrowest sound enforcement points. This is not product acceptance and
promotes no cell.

The review is preserved verbatim:

| File | Bytes | SHA-256 |
|---|---:|---|
| [`sol-xhigh-gate-rationalization.md`](sol-xhigh-gate-rationalization.md) | 11,438 | `011248bdf9f83f7fed7b64bf41010084454978b1d04a21480ae33887bbe15cf2` |

No rejected product source may be reused. Luna remains the implementation
workhorse through a reviewing middle-manager. Manager gates and a fresh Sol
xhigh candidate PASS remain required. No push occurred.

## M-V7A implementation outcome

M-V7A is **DEFERRED after the one authorized ordinary Luna attempt**. Luna
returned exit 0 and committed candidate `a112717c8`, limited to the exact
two-file ACL. Its aggregate suite reported 31/31 PASS. The reviewing manager
then reproduced five STOP false greens:

1. The PasCard Unit runtime route accepts and emits a second arbitrary token
   after the exact `--input-unit` token.
2. `derive_trial_identity` accepts an opposite execution input for a Unit
   vector, although Unit has no opposite-binding trial.
3. FC file authority validates with only three languages; it does not require
   all four languages for each declared `(cell, vector-id)`.
4. The v2 identity test names absent
   `lode/language-family/SAMPLE-PARITY-REPORT.md` and silently skips it. The
   accepted file is `SAMPLE-CONTRACT-PARITY.md`; its required blob and SHA-256
   still match independently.
5. The schema has a singular `sample` surface. It cannot represent or check
   the required all-occurrence equality across second and later samples.

These defects violate explicit rationalized STOP gates. The ordinary attempt
therefore did not pass manager gates. No Sol candidate review was requested.
The conditional repair was unavailable because it was authorized only after
all manager gates passed and a fresh Sol reviewer found a bounded defect. No
product code was accepted or integrated. M-V6B and later stages did not start.

Accepted truth remains schema v2, 0 `example`, 16 `test-only`, 0 `absent`,
and completeness RED. No cell was promoted. No push occurred.

## Worktree and model accounting

- Controller/base: `9eb50226540e3955270484688e46fb02026cf89e`.
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv7a-20260813`.
- Branch: `audit/sample-parity-mv7a-20260813`.
- Rejected candidate: `a112717c8` (`658` schema lines, `382` test lines).
- Dispatcher: model-fleet `dispatch-codex.sh`, `gpt-5.6-luna`, mode `impl`,
  effort `high`, outer cap 2,400 seconds; exit 0.
- The first adapter preflight exited 2 before model launch because the adapter
  supplied obsolete `--full-auto`. It changed no file and consumed no attempt.
  An evidence-root-only shim mapped that one flag to current
  `--approve-for-me`; SHA-256
  `d20d7a0af22bdc6552e6dd83aa3596ec507402f459597a4211e6a30f1cb81208`.
- The manager supplied an exact ignored copy of `dune-project` after source
  review to run retained gates in the fresh worktree. Its SHA-256 is
  `0fc2a32f9ce731c83f1115b78c9065540a4a99d24ab3194ace81e169554387f1`.

## Independently observed gates

| Check | Cap | Result |
|---|---:|---|
| Python compilation of both files | 1,200 s | exit 0 |
| Aggregate rationalized suite | 1,200 s | exit 0; 31/31 |
| Manager counterexample harness | 1,200 s | exit 0; 5/5 false greens reproduced |
| Real tracked/untracked/ignored ACL comparison | n/a | only the two ACL product files; generated `_build`/`__pycache__` excluded |
| Prohibited-code/import scan | n/a | no process/live-evidence implementation found |
| `git diff --check` | n/a | exit 0 |
| Exact four accepted v2 blob/SHA identities | n/a | PASS, including actual `SAMPLE-CONTRACT-PARITY.md` |
| v2 self-test and audit after bounded clean build | 1,200 s each | exit 0 |
| generated identity | 1,200 s | exit 0 |
| family portfolio | 1,200 s | exit 0; 13/13 |
| native identity | 1,200 s | exit 0; 4/4 |
| direct completeness after bounded clean build | 1,200 s | exit 1; 16 required, 16 non-example, RED |

## Raw evidence ledger

The full worker stderr remains outside the repository. The durable record
stores locations, byte counts, and hashes rather than adding rejected source
or multi-megabyte raw logs.

| Evidence | Bytes | SHA-256 |
|---|---:|---|
| Frozen work order | 11,685 | `c5b53fdfcb4a2bd8427f1a40c0d2b117c555a5f916ed3db4ebbe3e15c1382072` |
| Luna response | 663 | `7c91e9f67d3bc6c1ff8308c0506d529191c51d1105f2ecd1b9b8f91ec58b89a1` |
| Luna metadata | 248 | `6c16bbb6ee1aa949cda82042bc4589c58fa3b60c5089195e74e1fcb38ac750d5` |
| Luna stderr | 3,710,763 | `f5c715859dedde47dc5b04b868750f057bb778a8bf4d00accce0c94799774c9d` |
| Dispatcher prompt copy | 11,684 | `846461bd76a879d34079399d9dc3d9d97e9b7545bd337ec50560263d16653ff1` |
| Manager counterexample harness | 2,814 | `770008879a3ff997d4ebc6946fda25fdb70301f8308d17c1eef3c7986afce7ad` |
| Manager counterexample output | 295 | `c6ca6ec7a86ff569e958f5bdd34e8df4e0a526f6d5cebfe0741e899fbd56b725` |
| Manager core gates | 4,557 | `bee612b431f6cbe23c517c86b4265c171608b0a8d91b629fe3eb11287b312dee` |
| Manager ACL/import scan | 635 | `ea16f5c63fc680bbdcc374c727c1400ce485e50dde5724988c4efc2a6a564ba6` |
| Retained gate log before full build | 6,103 | `3903ef08e2ec6443f888138543648de66725a4cfbefc82e3191db210648a569f` |
| Retained parity gates after build | 140 | `31c9d85a047a1d7914074aa23bba3494c4fe654d5854e64850d818b54cf37fb6` |
| Direct completeness output | 7,062 | `a1f168a1f87494ddd6ca1af5508a36609774db9f4b7c271c5f24b5688caae808` |

The evidence root is
`/Users/angerman/Projects/zw3rk/cabol-mv7a-manager-evidence-20260813`.

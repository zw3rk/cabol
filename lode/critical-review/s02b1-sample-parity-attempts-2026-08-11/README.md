# S-02B.1 sample-parity attempts: DEFERRED

Date: 2026-08-11

Programme base: `204b14f5db67f9f075e0f4434b79fdc6c2c6539f`

Evidence-only base: `125dae73be6ff50a84151f15e237bc4bb289e93b`

## Outcome and claim boundary

Three bounded Luna implementation attempts did not satisfy the complete
S-02B.1 acceptance gate. No candidate was accepted, integrated, or committed.
S-02B.1 is **DEFERRED**, not Valid and not Falsified.

The last candidate correctly rejected malformed Spending `ScriptInfo` values
in the focused runtime routes, but it failed immutable size gates and retained
source-level correctness and test-coverage blockers. Therefore it establishes
no new product or four-language sample-parity claim. No broad acceptance
matrix, final cleared-context Sol acceptance review, dependent lane, push, or
deployment followed.

The separate architecture review is preserved at
[`../s02b1-sample-parity-architecture-2026-08-11.md`](../s02b1-sample-parity-architecture-2026-08-11.md).
That review proposes a materially different future design. This dossier does
not authorize or perform that retry.

## Baseline

The manager created both implementation lanes from
`204b14f5db67f9f075e0f4434b79fdc6c2c6539f`.

| Lane | Branch | Worktree |
|---|---|---|
| attempt 1 | `substrate/s02b1-parity-r3-20260811` | `/Users/angerman/Projects/zw3rk/cabol-s02b1-parity-r3-20260811` |
| attempts 2–3 | `substrate/s02b1-parity-r4-20260811` | `/Users/angerman/Projects/zw3rk/cabol-s02b1-parity-r4-20260811` |

The manager baseline command was:

```text
set -o pipefail; timeout 1200 nix develop -c dune exec \
  test/backend/test_residual_sc_fragment.exe -- -runner sequential \
  2>&1 | tee .manager-s02b1/baseline-focused.log
```

It exited 0 with 24/24 tests. Baseline M8 pretty/compact/map was
`104011/49473/30799`. The compact limit was strict `<50000`, leaving 526 bytes
of admissible growth. The preserved log is 1,702 bytes with SHA-256
`c780844dcc7dd7ec916680810afe121ab9fe41e36a42f42bb67303fda7ff178b`.

The red semantic fact was independently reproduced during attempt 1: a
canonical outer `ScriptContext` tag 0/arity 3 and `TxInfo` tag 0/arity 16 with
the wrong `ScriptInfo` tag 0/arity 2 returned `Success(unit)`.

## Dispatcher record

Every implementation dispatch used:

```text
PATH="/etc/profiles/per-user/$USER/bin:$PATH" KICKBACKS_TMUX=1 \
timeout 2400 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
  --model gpt-5.6-luna --mode impl --effort high \
  --cwd <worktree> --prompt-file <work-order> --logdir <attempt-logdir>
```

| Attempt | Dispatched | Exit | Result |
|---|---|---:|---|
| 1 | `2026-08-11T13:23Z` | 124 | Outer timeout; empty response; rejected |
| 2 | `2026-08-11T14:03Z` | 0 | Focused green candidate; manager rejected |
| 3 | `2026-08-11T14:35Z` | 0 | Honest three-failure response; manager rejected |

Dispatcher exit 0 was never treated as acceptance. Attempt 1's `meta.env`
ended before it recorded `EXIT`; exit 124 is the manager-observed outer command
status.

### Attempt 1 raw evidence

Root:
`/Users/angerman/Projects/zw3rk/cabol-s02b1-parity-r3-20260811/.manager-s02b1/`

| Path relative to root | Bytes | SHA-256 |
|---|---:|---|
| `WORK-ORDER.md` | 5,227 | `0debb524ff624b9e4c709c0160650a596772795f0508fee6b6129f51889c712f` |
| `luna-attempt1/prompt.md` | 5,226 | `af374dfd28c0a6a8a1545d40f16dc19b66bc12addb9968b8041fbc0048e25a97` |
| `luna-attempt1/response.md` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `luna-attempt1/meta.env` | 246 | `a245cfa84d78c546335599572aeac636502943bc7dae6f79b5bf1c0d9b8fcb31` |
| `luna-attempt1/stderr.log` | 8,602,688 | `17679bd53d7c9557ae791816f6c57ba98add76b49740851ae1584fbec3debd83` |
| `luna-attempt1/candidate.diff` | 34,031 | `ecfab869ed80aee7c5daf6eab004cc1392827f08b6e34c9bbef95a86d4775e61` |

Attempt 1 explored inline and hoisted validators. The inline candidate measured
M8 `120797/52451/33560` and failed nine of 25 focused tests. The hoisted form
captured a gate/binder and produced `Failure("applied non-function (constant)")`.
Later partial variants crossed the size cap or still accepted malformed values.
The timeout did not produce an accepted final candidate.

### Attempts 2–3 raw evidence

Root:
`/Users/angerman/Projects/zw3rk/cabol-s02b1-parity-r4-20260811/.manager-s02b1/`

| Path relative to root | Bytes | SHA-256 |
|---|---:|---|
| `WORK-ORDER-ATTEMPT2.md` | 7,137 | `62b79183c4f2bad21f453ccb35e0e12e315512648b72109d9b04c87940285039` |
| `luna-attempt2/prompt.md` | 7,136 | `e9177bf48fb03ab3aa32dcac451b4d75b73654884c03d9a91dc7b8e30c1c8ab3` |
| `luna-attempt2/response.md` | 1,309 | `490138202488cd8695548d9c4e8abfd6fedc280ef3800277b2937bbfd9a16ecf` |
| `luna-attempt2/meta.env` | 253 | `912c730ee41e46ef1b50ae6b607ca7acefb23985c3c37030b28d620fbb90c388` |
| `luna-attempt2/stderr.log` | 9,088,175 | `f57c5cf2981311c179d115afd4fb2c94920d940c95713d3fb88da229a5a227af` |
| `manager-attempt2-focused.log` | 1,795 | `70e13f604a9ff644591655b3a8190727f885da63e6f6032d09dab2ef8d1e67fa` |
| `WORK-ORDER-ATTEMPT3.md` | 4,974 | `a817b0e7621a1493098e20d59bce16b40b1bad0c7ad132eb302330ed6e3932a3` |
| `luna-attempt3/prompt.md` | 4,973 | `1a25ae52a83c6da3c69f8c2646fdb84ac4dcbbf8bd773533c0a3c8af9d8a7111` |
| `luna-attempt3/response.md` | 802 | `da2e57df2c3173810a1abed762a0d8810e86315c8b64b10f10d549cad44aa79a` |
| `luna-attempt3/meta.env` | 253 | `fbc593d7deb4cf9c9fc04c2a9d39df7e45e98760412567b225aefa5923b30f3d` |
| `luna-attempt3/stderr.log` | 4,088,198 | `4d76a5d3d38e4f8ed82bb1b6c2560b56b607075bbc93f1b88f178a8eb51418f7` |
| `manager-attempt3-focused.log` | 4,061 | `efc61f08b48f4f78c57b2d566e6b5de3214745520e2e25b015fd3151497c1251` |
| `manager-attempt3-build.log` | 597 | `2dd29f00f89cfa34a2c6946e5e2e3ea1bca51fd0247a9a0a0d450413705a1a52` |
| `manager-attempt3-diff-check.log` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |

The manager captured the attempt-2 diff SHA-256 as
`9a91f073c211737664affec134206fab66660202136fd8725ba2d79cfd6c87b1`
before attempt 3 modified the same worktree. Its byte count and a standalone raw
diff were not preserved. The final attempt-3 binary diff remains reproducible
in the r4 worktree: 63,555 bytes, SHA-256
`2454c22062a62dcc3c2873ef574027836365e9cd30c992da788d37d8aa8c89d0`.
It changes only `src/backend/residual_sc_fragment.ml` and
`test/backend/test_residual_sc_fragment.ml` (892 insertions, 108 deletions).

## Attempt results and manager checks

Attempt 2's candidate passed its focused suite with 26/26 tests and M8
`109966/49638/31372`. It was rejected on review because it shortened existing
public `shape_script_context_*` names, weakened the direct pretty overhead cap
from 51,000 to 60,000, could assign compact `a1` twice when public `a0` was
blocked, rewrote `TLetCont` under the wrong continuation scope, retained stale
gate metadata, and lacked the required structural controls. The manager did
not run the broad matrix after this source rejection. The manager's focused
rerun used the same bounded `nix develop -c dune exec` command shown for the
baseline, wrote `manager-attempt2-focused.log`, and exited 0.

Attempt 3 restored the public names and cap, and repaired part of the alpha and
gate logic. The manager independently ran:

```text
set -o pipefail; timeout 1200 nix develop -c dune exec \
  test/backend/test_residual_sc_fragment.exe -- -runner sequential \
  2>&1 | tee .manager-s02b1/manager-attempt3-focused.log
```

It exited 1: 26 tried, 23 passed, three failed.

| Measurement | Result | Gate |
|---|---:|---:|
| M8 pretty | 108,886 | `<=120000` PASS |
| M8 compact | 50,530 | `<50000` FAIL by 531 bytes |
| M8 map | 31,679 | informational |
| Direct whole pretty | 188,873 | overhead gate below |
| Direct whole compact | 87,033 | informational |
| Direct whole map | 52,600 | informational |
| Direct branch pretty | 114,826 + 22,574 | — |
| Direct pretty overhead | 51,473 | `<=51000` FAIL by 473 bytes |

The third failure was the independent size-attribution M8 compact assertion.
All current ScriptInfo focused route semantics passed, including canonical
Spending tag 1/arity 2 and Failure for wrong tag, arities 0/1/3, and non-Constr.

The manager also ran:

```text
set -o pipefail; timeout 1200 nix develop -c dune build @install \
  2>&1 | tee .manager-s02b1/manager-attempt3-build.log
git diff --check > .manager-s02b1/manager-attempt3-diff-check.log 2>&1
```

Both exited 0. These checks do not override the failed acceptance gates. The
13-command broad language-family matrix and final Sol acceptance review were
not run because source acceptance failed first.

## Remaining correctness blockers

The final candidate is not a cap-only near miss:

- `namespace_private_names` rewrites binders during gate coalescing, contrary
  to the no-binder-renaming rule.
- `merge_private_names` and replacement paths silently deduplicate identities,
  so they can hide a logical-private collision instead of rejecting it.
- Metadata checks do not prove exact binder/reference correspondence.
- The required exact structural call-count controls are absent for M8 `=3`,
  callback `=1`, and direct composition `=5`; only the simple paid route has
  an exact call assertion.
- Gate-removal and gate-mutation negatives are absent.
- `Result.get_ok` remains on gate application paths and can escape the module's
  total `Result` API.
- The retained-tail fusion performs the actual field-2 `HeadList` inside the
  gate, so the literal call-after-field-2-value-extraction invariant was not
  established.

## Durable disposition

The r3 and r4 worktrees are forensic evidence. Their dirty product/test diffs
must not be cherry-picked or treated as accepted code. This dossier copies no
candidate source and changes no registry counter or product status.

Any future S-02B.1 implementation requires a fresh worktree and an explicitly
accepted architecture. It must start from the architecture review linked above,
not repair these candidates. Until its complete semantic, structural, size,
broad-test, and independent-review gates pass, the four-language sample-parity
programme remains blocked at S-02B.1.

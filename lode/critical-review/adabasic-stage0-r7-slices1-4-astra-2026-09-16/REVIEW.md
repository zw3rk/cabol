# AdaBasic Stage 0 R7 slices 1–4 Astra review

**REJECT — R7 slices 1–4 in `/tmp/adabasic-baseline-r6-work`.** Do not accept the inventory, resolution, replay, checker, or mutation gates as complete. The timeout is not established as expected scale. Bounded measurements found a substantial preprocessing defect, while the claimed serialization timeout has no reproducible receipt.

I reviewed the frozen authority in commit `be836553d` and the current scratch tools. I made no edits and ran no frontend build or broad gate.

## 1. Replay depends on source spelling and hardcoded results

In `lib/evaluator.py:99–120`, GEN7 uses an invented template selected by `accept_source`. It does not evaluate that function’s body. Callback values explicitly enumerate `REWARDING` and `VOTING`. A4G uses four Python transformations selected by a `CONTRACT RecoveryVault` prefix.

`lib/checker.py:50–69` independently repeats substantially the same templates. Separate modules do not establish independent source truth.

Bounded source controls produced:

| Control | Evaluator | Checker replay requirements |
|---|---|---|
| Pinned GEN7 | Seven instances, six distinct expected values | Six hashes |
| Rename every `accept_source` to `build_contract` | Zero parameterized instances | Zero hashes |
| Change the actual builder’s `"ACCEPT"` element to `"REJECT"` | All seven old values unchanged | All six old hashes unchanged |

Thus the expected GEN7 hashes are present, including two AnyCert instances, but their presence does not prove replay.

A4G has a further cross-host fault: `base` is selected from the accumulated `programs` list. A two-host fixture with one RecoveryVault literal followed by `let unrelated = 42` produced all four transformations under **both hosts**. No corresponding transformation calls exist in the second host.

## 2. Compiler-libs inventory and resolution remain incomplete

`bin/ast_inventory.ml:62–98` exports locations and node kinds. Its “structural paths” are `["root", ordinal]`; they contain no parent/child roles. Applications lack argument-node references, and most expressions lack their semantic payload. Partial applications and invocations remain undistinguished.

`lib/inventory.py:120–143` resolves the last component of a qualified name against every earlier symbol, without scope endpoints. Four small compiler-libs-backed probes demonstrated:

- `String.concat` resolved to an unrelated local `concat`.
- A function-local `f` remained selected after leaving that function.
- The RHS of nonrecursive `let f = f 1` resolved to the new `f`.
- `Fictional.run` was classified as an `external-primitive` without ownership evidence.

Dune ownership is still regex extraction at `inventory.py:176–181`. Interfaces are filename stems, not resolved exported declarations. Opened modules are pooled across hosts.

`_calls` records the stripped starting **line**, rather than the exact application span (`inventory.py:85–92`). The evaluator’s `inventory` argument is unused; extraction proceeds through regexes. Report scope records still use offset zero, and consumer edges still use spelling or distance ≤3 (`report.py:59–71,93`).

## 3. The checker accepts a coherently forged graph

The reviewer read the exact 186 pinned Git blobs and blob IDs. Using those genuine row identities, the reviewer constructed an in-memory document with:

- Empty AST inventory rows, calls, and resolution gaps.
- Only the 16 values required by the checker’s replay templates.
- Invented program and occurrence IDs.
- `nonexistent-host` and unowned `not-owned/forged.abas`.
- Invented parse verdicts.
- Recomputed content hash and consistent source-value links.

Result:

```text
RECONCILED_FORGED_GRAPH_ERRORS []
```

Adding a `direct_construction` product of type `int` that consumed itself also passed:

```text
PRODUCT_CYCLE_ERRORS []
```

The probe exited 0 in 35.748 seconds under a 45-second bound. Raw pinned Git reads were cached within this audit process; checker semantics were unchanged.

The reasons are visible in `checker.py:88–111,151–164`: supplied inventory structure is checked superficially, independently collected `facts` are unused, replay requirements are merely hash-set inclusion, and product references are checked for membership without cycle or type validation.

## 4. Mutation controls remain insufficient

`bin/mutations.py:11–25` still has seven shallow cases. Most leave dependent fields stale. The new parameterized mutation changes the program but leaves its top-level `source_values` record and identities unchanged, so rejection can come from serialization inconsistency.

“wrong-producer-type” changes a producer ID to `"missing"`; it does not test a type substitution. There is no final nonzero exit for an unexpectedly accepted mutation. There are no paired source-change controls for the builder-body and rename failures above.

`fixtures/test_r6.py:8–14` reuses the existing `r7-slice3.json` rather than requiring a report from current tool bytes. Its module-resolution test checks only that a result says `"declaration"`, not that it selects the correct declaration.

## 5. The old R5 extractor is removed; the no-oracle gate remains insufficient

This improvement is real:

```text
current lib/replay_primitives.py:
  3,222 bytes
  6f6119d4c30f287240070c014b13277f635031c66a83f9928b5cbc9182a9ab2e

inputs/preserved-r5-extractor.py:
  43,602 bytes
  75361108a80dd2ac0edaada3082985bc4a952c9e32ba777fda8919d621e94e86
```

The reviewer found no current evaluator call to the old `build()` or old manifest. Do not repeat that R6 finding against these current bytes.

However, the reads-denied fixture imports the generator before patching `builtins.open`, does not cover `Path.read_bytes()` or `io.open`, and does not exercise checking under denial (`fixtures/test_r6.py:41–57`). `bin/no_oracle.py` remains a text search with exclusions. End-to-end runtime independence has not been proved.

## 6. Timeout explanation is unproved; preprocessing is wasteful

There is no new command/output/timing receipt in `logs/commands.log`. It contains only older R6 claims. No production phase timers exist.

Bounded measurements:

| Probe | Measured result |
|---|---|
| Load retained `runs/r7-slice3.json` | 308,829,338 bytes; 6.752 seconds |
| Compact serialization accounting by top-level field | Inventory 102,844,602 bytes / 18.573 seconds; calls 26,503,069 bytes / 3.363 seconds; bindings 13,245,254 bytes / 3.602 seconds |
| Peak RSS of that read/accounting probe | 1,497,169,920 bytes |
| Pinned `test_adabasic.ml` AST extraction | 394,137 input bytes; 31,898 nodes; 0.765 seconds |
| Its `_calls` construction | 4,826 calls; 18.692 seconds |
| Full single-host preprocessing probe | Hit its 35-second limit while constructing symbols, before serialization |

A separate `cProfile` run measured `_calls` at **18.178 seconds**, of which **15.260 seconds** were spent in 9,652 `str.splitlines` calls—about **84%**.

This establishes a specific preprocessing fault. It does **not** identify the cause of the unrecorded 120-second serialization timeout. The retained report predates the latest slice-4 changes, and the reviewer’s field-accounting encoder differs from the production writer. Do not raise the timeout or describe that timeout as normal on this evidence.

## Smallest corrected work order

1. Add small failing paired fixtures for the four resolver errors, builder rename/body edits, cross-host A4G fabrication, forged graph, and product cycle. Require nonzero mutation exit. These fixtures must not regenerate the complete census.
2. Export real AST child relationships and binding scopes. Resolve declarations and module ownership before applying any primitive semantics.
3. Replace GEN7/A4G templates with evaluation of resolved function bodies, arguments, callbacks, and actual replacement operations. Preserve invocation identity. Move expected hashes into tests.
4. Make the checker independently establish occurrence coverage, resolution, evaluation, host ownership, and product types/cycles. First require it to reject the forged graph above.
5. Add default-off phase timers and retain exact commands, exits, tool hashes, durations, and memory. For the measured `_calls` defect, use exact byte spans and avoid splitting the complete host twice per application. Re-measure the same host and check exact expression correctness before broader runs.
6. Prove reads-denied generation **and checking**, including imports and all file-open paths. Then request another bounded Astra review of slices 1–4.

## Decisive replay probe

```bash
cd /tmp/adabasic-baseline-r6-work
PYTHONDONTWRITEBYTECODE=1 timeout 30 python3 - <<'PY'
import sys, json
from unittest.mock import patch
sys.path.insert(0, '.')
import lib.evaluator as E, lib.checker as C
from lib.common import git_show
repo = '/Users/angerman/Projects/zw3rk/cabol'
pin = 'e6827f7ef3aca40b685f08f7de10c36af280540e'
path = 'test/adabasic/test_gen7_purposes.ml'
raw = git_show(repo, pin, path)
for label, source in [
    ('pinned', raw),
    ('rename_builder', raw.replace(b'accept_source', b'build_contract')),
    ('change_builder_body',
     raw.replace(b'      "ACCEPT";', b'      "REJECT";', 1)),
]:
    with patch.object(E, 'git_paths', return_value=[path]), \
         patch.object(E, 'git_show', return_value=source), \
         patch.object(C, 'git_paths', return_value=[path]), \
         patch.object(C, 'git_show', return_value=source):
        values = [p for p in E.extract(repo, pin, {})['programs']
                  if p['kind'] == 'parameterized-builder']
        print(label, json.dumps({
            'count': len(values),
            'hashes': [p['sha256'] for p in values],
            'checker_hashes': sorted(
                h for _, h in C._independent_replays(repo, pin))
        }))
PY
```

## Measured profiling command

```bash
cd /tmp/adabasic-baseline-r6-work
PYTHONDONTWRITEBYTECODE=1 timeout 35 python3 -u - <<'PY'
import sys, cProfile, pstats, io
sys.path.insert(0, '.')
from lib.common import git_show
from lib.inventory import _audit, _calls
path = 'test/adabasic/test_adabasic.ml'
raw = git_show('/Users/angerman/Projects/zw3rk/cabol',
               'e6827f7ef3aca40b685f08f7de10c36af280540e', path)
text = raw.decode()
ast = _audit('./bin/ast_inventory.exe', raw, 'ml', path)
profile = cProfile.Profile()
profile.enable()
calls = _calls(path, text, ast)
profile.disable()
output = io.StringIO()
pstats.Stats(profile, stream=output).strip_dirs().sort_stats(
    'tottime').print_stats(8)
print(output.getvalue())
print('count', len(calls))
PY
```

Reviewed implementation identities:

```text
bin/ast_inventory.ml  01c8198eb932727bcf8737a079b588a4f6ea9abf7b91152156bdebe08c8c4b5c
bin/ast_inventory.exe c0a853e6dc684c9db2a7a12111ed363bcfc4d40bda956a5fbd3950e608e2e946
lib/evaluator.py      861c00dd390a1b26100bd9d0d0d77e6f8932a38519e915703285291016c7e8af
lib/checker.py        e9d4cf02f1e2424b965a512a14368c1511f567b98d1b41d8a3672737b18f4db8
lib/inventory.py      94f420c2dfa3e4adac2a887463315b5eaf81630d977da379c597e04949e5ed22
lib/report.py         9d68b9d1858f01e5c8180de497600142fb7c231de339f1ee4712bcfcd1a3e688
fixtures/test_r6.py   a903360381a61eff856cbda3e13c2442c321d4320b4fe8281383f06ed355b5f8
bin/mutations.py      43cb603c6d9a0801a24dc917d9c34c4d455e24617a43ab120592ec40adf9d0c4
```

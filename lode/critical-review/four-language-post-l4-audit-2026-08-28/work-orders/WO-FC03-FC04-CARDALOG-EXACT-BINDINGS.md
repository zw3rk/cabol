# WORK ORDER — FC03/FC04 exact bindings (CardaLog)

**Lane:** cardalog
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-cardalog`
**Branch:** `family/cardalog-dev`
**ACL (write only):** `src/cardalog/`, `test/cardalog/`, `examples/cardalog/`,
`examples/family/contracts/FC03-multisig-threshold/cardalog/`,
`examples/family/contracts/FC04-nft-mint-one-shot/cardalog/`
**Reviewed dispatch floor:** `a2aa4a7b9` (strengthened WO). Substrate floor:
`bb328072b` must become an ancestor after sync.
**Status:** CLEARED FOR CONDITIONAL DISPATCH by GPT-5.6-sol xhigh. Execution
must stop if baseline sync below fails.

## 0. Baseline sync (mandatory before edits)

Current lane tip is typically `300b8a71d` (~19 commits behind master).
`bb328072b` is **not** an ancestor of that tip.

1. Inspect: `git status -sb` (must be **clean**); `git rev-parse --short HEAD`;
   `git rev-list --count HEAD..master` (or vs dispatch-pinned controller).
2. If dirty: STOP (do not sync over unexpected WIP).
3. Fast-forward only: `git merge --ff-only master`
   (or `git merge --ff-only <dispatch-pinned-controller-head>`).
4. Verify: `git merge-base --is-ancestor bb328072b HEAD` (must succeed).
5. Confirm worktree remains clean.

## 1. Exact binding values (inline; no “approved values” shorthand)

| Alias / field | Exact value |
|---------------|-------------|
| `a1` | `070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3` (56-hex → 28 bytes) |
| `a2` | `36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15` (56-hex → 28 bytes) |
| `a3` | `92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb` (56-hex → 28 bytes) |
| FC04 authority TxId | `1111111111111111111111111111111111111111111111111111111111111111` (64 ones → 32 bytes) |
| FC04 authority index | `0` |

No `sha256(label)`, no ASCII `a1`/`a2`/`a3`/`auth-tx` as qualifying constants,
no hidden label resolver. FC04 current policy comes from Minting ScriptInfo
(dynamic), never a hardcoded checker digest.

## 2. Sources to change

- `examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog`
- `examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog`
- Plus compiler/test files **within ACL** as needed.
**No** controller docs/evidence writes from the lane.

## 3. Public route (qualification requirement)

Exact checked source → public located parser/checker → typed/domain IR →
lowering → shared backend. **No** test-only adapter/selector may qualify.

## 4. TDD acceptance

1. Preserve frozen expectations; never change failing expectations to green.
2. Before correction: show current public FC03/FC04 accepts are red, **or** add
   the smallest public-route regression that fails on the old ports.
3. After green: run **every** applicable FC03/FC04 semantic **and** derived ABI
   case for CardaLog, including wrong purpose.
4. Require exact decoded 28/32-byte constants in artifact/lowering and
   **absence** of ASCII `a1`/`a2`/`a3`/`auth-tx` qualifying constants.

## 5. Evidence command (lane-local temp; never overwrite committed evidence)

```bash
timeout 900 dune exec test/family/emit_cell_evidence.exe -- \
  /tmp/cardalog-fc0304-cell-evidence.json
```

Inspect CardaLog FC03/FC04 `semantic_results` and ABI results in that file.
Retain command + output digest in the handoff. Controller reruns after merge.
**Never** overwrite or commit `test/family/cell_evidence.json` from the lane.

## 6. Bounded lane gate

```bash
timeout 1200 make test-cardalog
```

## 7. Commits / handoff

- Meaningful **trailer-free** lane commits; **no push**.
- Handoff: exact commit(s), source/artifact digests, test commands/outcomes,
  remaining defects.
- Do **not** claim all-language causation.

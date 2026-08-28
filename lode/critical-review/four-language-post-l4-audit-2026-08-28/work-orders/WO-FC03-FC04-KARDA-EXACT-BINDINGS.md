# WORK ORDER — FC03/FC04 exact bindings (Karda)

**Lane:** karda
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-karda`
**Branch:** `family/karda-dev`
**ACL (write only):** `src/karda/`, `test/karda/`, `examples/karda/`,
`examples/family/contracts/FC03-multisig-threshold/karda/`,
`examples/family/contracts/FC04-nft-mint-one-shot/karda/`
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

- `examples/family/contracts/FC03-multisig-threshold/karda/port.karda`
- `examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda`
- Plus compiler/test files **within ACL** as needed.
**No** controller docs/evidence writes from the lane.

## 3. Public route (qualification requirement)

Exact checked source → public located parser/checker → typed/domain IR →
lowering → shared backend. **No** test-only adapter/selector may qualify.

## 4. Karda FC04 semantic acceptance (explicit)

The current proxy (**OR** authority matches; **sum all** mint quantities) is
**not exact** and **cannot qualify**. Required semantics:

1. Count matching authority `TxOutRef`s **== 1** (not OR / “any match”).
2. Select mint assets for the **ScriptInfo current policy**; require
   token-name cardinality **== 1** and quantity **== 1**.
3. Unrelated policies are ignored; an extra **zero**-quantity token under the
   current policy **rejects**.
4. Express this with **general typed operations** available to other policies —
   **not** an FC04 recognizer, hidden specialization, or exact-policy selector.
5. If normal typed Karda **cannot** express these operations: **STOP** with a
   verified blocker; keep FC04 **unqualified** (do not fake a green).

## 5. TDD acceptance

1. Preserve frozen expectations; never change failing expectations to green.
2. Before correction: show current public FC03/FC04 accepts are red, **or** add
   the smallest public-route regression that fails on the old ports.
3. After green (or honest FC04 blocker): run **every** applicable FC03/FC04
   semantic **and** derived ABI case for Karda, including wrong purpose.
4. Require exact decoded 28/32-byte constants in artifact/lowering and
   **absence** of ASCII `a1`/`a2`/`a3`/`auth-tx` qualifying constants.

## 6. Evidence command (lane-local temp; never overwrite committed evidence)

```bash
timeout 900 dune exec test/family/emit_cell_evidence.exe -- \
  /tmp/karda-fc0304-cell-evidence.json
```

Inspect Karda FC03/FC04 `semantic_results` and ABI results in that file.
Retain command + output digest in the handoff. Controller reruns after merge.
**Never** overwrite or commit `test/family/cell_evidence.json` from the lane.

## 7. Bounded lane gate

```bash
timeout 1200 make test-karda
```

## 8. Commits / handoff

- Meaningful **trailer-free** lane commits; **no push**.
- Handoff: exact commit(s), source/artifact digests, test commands/outcomes,
  remaining defects (including any verified FC04 typed-ops blocker).
- Do **not** claim all-language causation.

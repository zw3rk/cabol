# WORK ORDER — FC03/FC04 exact bindings (Karda)

**Lane:** karda
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-karda`
**Branch:** `family/karda-dev`
**ACL (write only):** `src/karda/`, `test/karda/`, `examples/karda/`,
`examples/family/contracts/FC03-multisig-threshold/karda/`,
`examples/family/contracts/FC04-nft-mint-one-shot/karda/`
**Reviewed dispatch floor:** `a2aa4a7b9` (strengthened WO). Substrate floor:
`bb328072b` must become an ancestor after sync.
**Status:** Phase 1 integrated and reviewed at controller
`674d8246c..a6a62b405`. FC03 qualifies. FC04 stopped at the verified typed-
operations blocker required by §4. **Phase 2 is now user-authorized:** add the
general typed operations and finish FC04 without a recognizer or hardcoded
policy.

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

## 9. Phase 1 reviewed outcome (do not regress)

- Controller integration: `674d8246c..a6a62b405`; reviewed lane tip
  `c678e0f16`.
- Karda FC03 qualifies: exact keyhash bytes, threshold 2, unique-authorized
  counting, runtime maximum 8, focused/public evidence green.
- Karda FC04 has exact authority TxId/index and its retained residual artifact
  aligns with 12 semantic + 6 ABI observations, but the source still states a
  weaker OR-any authority / sum-all-mint proxy. It remains unqualified.
- `Hex_literal` decoding is intentionally limited to canonical FC03 authorized
  literals and canonical FC04 authority. Do not widen it to teaching/vector or
  unrelated family routes.

## 10. Phase 2 isolated baseline (mandatory)

Use a fresh isolated worktree based on the dispatch-pinned controller commit,
not the diverged `family/karda-dev` history:

- Cwd: `/Users/angerman/Projects/zw3rk/cabol-karda-fc04`
- Branch: `family/karda-fc04-typed`
- Controller baseline: recorded in the dispatch message; verify it is an
  ancestor before edits.
- ACL remains `src/karda/`, `test/karda/`, `examples/karda/`, and the two Karda
  family-port directories from this work order.

The worktree must be clean before edits. Never merge or reset the historical
`family/karda-dev` worktree. Do not edit controller docs/evidence from the FE
lane.

## 11. Phase 2 required language capability

Implement reusable typed Karda operations sufficient for a normal source to
state all of the following:

1. Read the current policy ID from Minting `ScriptInfo` as a typed scalar.
2. Read mint policy ID, token name, and quantity as aligned Asset-axis fields.
3. Compare/broadcast the current-policy scalar over the Asset axis.
4. Select or mask Asset-axis values by a Boolean Asset-axis predicate.
5. Count matching Input-axis and Asset-axis rows with ordinary typed
   map/reduce operations.
6. Lower those operations from the checked/domain IR through the general Karda
   compiler to real Plutus V3 `ScriptContext` data.

These operations must be available to other Karda policies. Do not add an
FC04-only AST node, source recognizer, exact-policy selector, fixture adapter,
or hidden call to `Residual_sc_pred.compile_minting_legs` for the new port.

The final source must state, in normal typed Karda, the semantic equivalent of:

```text
authority_matches =
  (tx.inputs.txid = AUTHORITY_TXID) & (tx.inputs.index = 0)
authority_once = count(authority_matches) = 1

under_current = tx.mint.policy = script_info.current_policy
current_asset_count = count(under_current)
current_quantity = sum(tx.mint.quantity where under_current)
mint_exactly_one = (current_asset_count = 1) & (current_quantity = 1)

require authority_once & mint_exactly_one
```

Exact surface spelling is a Karda design choice. Use existing projection,
alignment, mask, and reduction idioms where they remain type-safe. The checked
IR must preserve the Input and Asset axes and reject cross-axis misuse with a
located diagnostic.

## 12. Phase 2 TDD and anti-theater acceptance

Add red tests before or with the implementation. At minimum prove:

- exact authority appears zero/one/two times → reject/accept/reject;
- exact one token-name row with quantity 1 under the current policy accepts;
- missing current policy, quantity 0, quantity 2, negative quantity, two token
  names, and an extra zero-quantity token name under current policy reject;
- unrelated policy rows do not affect acceptance;
- one compiled artifact accepts when evaluated with two different current
  policy IDs, proving no policy digest is hardcoded;
- wrong purpose and every applicable malformed ABI vector reject;
- malformed/cross-axis uses of the new projections return located structured
  diagnostics with no artifact;
- public compilation reaches the normal typed/general lowering route. Add an
  anti-specialization assertion that fails if `Family_policy.recognise` or the
  legacy vector minting route handles the final port;
- artifact/source assertions contain the exact authority bytes and no ASCII
  `auth-tx` or checker policy constant.

Run and record:

```bash
timeout 1200 nix develop -c make test-karda
timeout 600 nix develop -c make test-family-portfolio
timeout 900 nix develop -c dune exec test/family/emit_cell_evidence.exe -- \
  /tmp/karda-fc04-typed-cell-evidence.json
```

Inspect all Karda FC04 12 semantic + 6 ABI observations. Do not overwrite
tracked `test/family/cell_evidence.json`. Make small, meaningful trailer-free
commits. Do not merge or push. Stop for GPT-5.6-sol xhigh review with exact
commands, outcomes, artifact/evidence digests, and any remaining blocker.

# REQUEST CHANGES

Reviewed exact range:

- Base: `42a9951d2a28552aa3f29c59f1a879bb3532c06b`
- Head: `65f41abbb5b9e3a5f5449f8409031ea41b6ca237`

## Blocking findings

1. The honesty test has a test-theater bypass.

   `test/cardalog/test_fc0304_exact_bindings.ml:149` treats any raw `":- purpose(minting)."` substring as a native declaration. I added only this comment to an isolated FC04 source:

   ```text
   % :- purpose(minting).
   ```

   With `CARDALOG_FC04_STATUS=/dev/null`, all 6 tests still passed. Thus a comment can bypass the required truthful STATUS statement.

   Add a negative regression for this exact mutant. Detect a real parsed declaration, or require the STATUS statement unconditionally for the current line-only route.

2. The STATUS text is not the exact FL-W1-04 wording.

   FL-W1-04 requires:

   ```text
   purpose implied by residual mint legs + backend Minting gate.
   ```

   `examples/family/contracts/FC04-nft-mint-one-shot/STATUS.md:7` instead says:

   ```text
   Purpose is implied by residual mint legs plus the backend Minting gate.
   ```

   The test pins the alternate wording rather than the checklist text.

3. The shared generated-identity gate regresses.

   - Exact base: `--check-generated` passes.
   - HEAD: `AUDIT-ERROR: GENERATED-MANUAL`, exit 2.
   - The generated C32 block is not corrupted; it is byte-identical at `94854b90620c5d4b6f6b874357f3e53bc222be61364ccda24032144534ee4da3`.
   - The manual hash at `scripts/test/family/check_family_contract_coverage.py:377` is stale.

   This checker is controller-owned. Refresh its hash during D123 integration, after the final exact wording lands.

4. Literal ACL compliance needs controller ownership or an explicit exception.

   The two test changes are under `test/cardalog/`. The shared `examples/family/contracts/FC04-nft-mint-one-shot/STATUS.md` is outside the CardaLog lane ACL and outside its CardaLog-specific family-port directory. FL-W1-04 requires this shared edit, so D123 should own it or record an explicit ACL exception.

## Confirmed behavior

The current four-line CardaLog source has no explicit purpose declaration. Its parsed `authority_spent` and `mints_exactly_one` legs select `compile_minting_legs` at `src/cardalog/surface.ml:1518`. The backend sets `Script_context.Minting` at `src/backend/residual_sc_pred.ml:1339`. The retained Spending-context test rejects at `test/cardalog/test_fc0304_exact_bindings.ml:142`.

RED/GREEN differential is otherwise correct:

- Base focused suite: 5/5 passed.
- RED `7966da7ba35465fe58c1fc9d501bf15732271f21`: 5 passed, exactly 1 failed—only the absent STATUS statement.
- GREEN HEAD: 6/6 passed.
- Range contains two linear commits and only three changed files.
- `git diff --check`: passed.
- No forbidden attribution trailers.
- Final worktree status: clean.

## Verification outcomes

- Focused FC03/FC04: 6/6 passed.
- Full `make test-cardalog`, including CardaLog examples: passed.
- CardaLog public profile: 10/10 passed.
- Atomic public publication: 15/15 passed.
- Installed clients: 2/2 and 3/3 passed.
- Installed four-language public compile: four profiles passed.
- Family portfolio: 30/30 passed.
- Native identity: 5/5 passed.
- Wrong Spending purpose: rejected.
- `check-family-contract-coverage-generated`: failed only at HEAD as described above.

## Identity and API comparison

Exact base-built and HEAD-built FC04 outputs were compiled with identical source/output paths. All bytes matched:

| Output | Bytes | SHA-256 |
|---|---:|---|
| Pretty UPLC | 41,330 | `aedee4ac06c637d23ba329d2babee669660c8c201a9a5aecc493e57be5323504` |
| Compact UPLC | 28,716 | `c986a3368667e5f7ef8a749906553d34f0c2933c1e123a8aa34d00fb6cdb91fd` |
| Source map | 16,141 | `1ccf98124e60168eb34c352aeee78264c64103cb8e9fcd4aa22491ea048cf07b` |
| Fingerprint file | 32 | `3898e4fb7162f877cd9f918e63599a8286a34f595b4e402fe317242ef3322232` |
| Blueprint | 1,516 | `caf41757facd7acef0da25df179972fcc57cfbb8e47dae53ecf3ed93c44f2b8e` |

The source blob is identical at both endpoints: `65808b696745b9318feff066f75141ddbe483324`.

No compiler or public API files changed. Exact installed comparisons found:

- 43 CardaLog `.cmi` files byte-identical.
- 26 installed `.mli` files byte-identical.
- Zero tracked public-API path changes.
- Installed-client gates passed.

## D123 handoff

Do not integrate `65f41ab...` as approved yet.

1. Add a RED regression proving a commented fake declaration cannot bypass STATUS.
2. Make declaration detection parser-aware, or bind this current route unconditionally to the exact checklist statement.
3. Use the exact FL-W1-04 wording.
4. Have the controller own or explicitly authorize the shared STATUS edit.
5. Refresh the controller-owned manual hash only after the final text is fixed.
6. Re-run focused FC03/FC04, full CardaLog/examples, installed profiles/clients, portfolio/native, and `--check-generated`.

No files were edited, committed, globally installed, or pushed during this review.

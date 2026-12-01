The only remaining dependency is the base compile batch (3 of 15 done). I'll finish the byte-for-byte comparison as soon as its completion notification arrives.

# Review of `b5d0e01b71..d7ceaaf8c` (ZKIR v3 / ledger-v9, WP1–WP6)

**Verdict: REVISE.** The WP6 suite passes (26/26, run twice), and the version allowlist gating is fail-closed on the product path. But the v3 emitter produces structurally invalid IR, the gating is bypassed on the legacy route, the WP5 "conformance checks" are unwired helpers, and the default artifacts are not byte-identical to the base commit. No files in the worktree were modified (`git status` clean); builds went to `_build` and a scratch copy of the base commit in `/tmp`, since removed.

## 1. Default preservation (v2 / ledger-v8)

Verified by building `b5d0e01b71` from `git archive` and compiling 15 Midnight sources (examples, `midnight_family` fixtures, `map_read_js`) with both compilers through the legacy `--midnight-summary-json` route, env unset. Result over 733 files:

| Artifact class | Status |
|---|---|
| IR-source candidates, maps, wire programs, bzkir, exec/abi JSON, package files | byte-identical |
| 5 manifests per source (75 files): `contract.midnight-artifacts.json`, `contract.proof-artifacts.json`, `contract.direct-zkir-official-text.json`, `contract.midnight-proof-runner-replay.json`, `contract.direct-zkir-comparison.json`; plus the stdout summary | **changed** |

The change is the pre-release observation rewrite in `src/midnight/official_external_contract.ml:39` and the reason/evidence strings at lines 339 and 393–402, embedded by default via `src/midnight/backend.ml:247-248` and `:284`. It alters `zkirCrateVersion`, `reason`, `preReleaseZkirCrateVersion`, the evidence sentence, and consequently `contentDigest`/`expectedContentDigest`/`byteLength` of embedded documents. `test/test_midnight.ml:3099-3100` had to be edited to accept it. The in-tree `test_byte_identity` (`test/test_midnight_zkir_v3_ledger_v9.ml:832`) cannot catch this because it compares `None` vs `Some 2` inside one binary. The default product route is unaffected (it still fails with "Runtime environment unavailable" without a profile, identically in both). This is deliberate per the commit message, but the claim "byte-identical toolchain checks" is false as stated.

## 2. WP1/WP2 gating and precedence

Sound on the product path:
- Unknown versions and cross-era mixes fail closed in `official_external_contract.ml:126-147` and `direct_toolchain.ml:120-136`; profile parsing requires the v8 or v9 shape exactly (`direct_toolchain.ml:60-97`), and `validate_profile` accepts only the two field sets (`direct_package_check.ml:70-76`). CLI rejects duplicates and `--ir-major` outside 2/3 (`cli_args.ml:310-321`, `midnight_product_cli.ml:98-116`). The machine-tokens Leg 6 fix is correct.

Problems:
- **Legacy-route bypass.** `backend.ml:17446` and the `None` defaults in `direct_zkir_emit.ml:13321`, `:13606`, `:13669` read `CABOL_MIDNIGHT_IR_MAJOR` directly. `cabol.ml:240-248` only forces the product path when env is set *and* `--midnight-summary-json` is absent (`cabol.ml:253-254`). Confirmed: `CABOL_MIDNIGHT_IR_MAJOR=3 cabol compile privacy_bulletin_board.cabol -o out --midnight-summary-json` emitted `"version": {"major": 3, "minor": 1}` candidates with no profile, no ledger version, no allowlist. The files are still named `*.ir-source-v2.zkir` (`direct_zkir_emit.ml:2590-2591`) while the map says `ir-source[v3-generic]`.
- **Three precedence rules for the same env pair.** `Direct_zkir_emit.ir_major_version_from_env` (`:518-537`): `ZKIR_VERSION` beats `IR_MAJOR`. `Direct_toolchain.environment_overrides` (`:140-160`): explicit `IR_MAJOR` wins; this function has zero callers. `Midnight_product_config.toolchain` (`:108-112`): both forwarded, a conflict fails closed. The product path is safe; the legacy path silently picks a different answer.
- Exact-string profile match at `direct_toolchain.ml:134-135`: `--zkir-version 3.1` is allowlisted but rejected against the fixture's `3.1.0`.
- Unverified upstream pins: `v9_runtime` (`direct_toolchain.ml:42`, `wallet_facade` drops from 3.0.0 to 2.0.0), verifier prefix `midnight:verifier-key[v4]:` (`direct_package_check.ml:165`), prover prefix (`:163`). If wrong, a real zkir 3.x bundle cannot pass `Direct_package_check.check`.
- `USAGE.md` does not document the three new flags or env vars.

## 3. WP3/WP4 emitter

The v3 path is a syntactic rewrite of the v2 instruction list (`direct_zkir_emit.ml:576-697`) and is internally inconsistent. From the probe output for `post_message`:
- **Undeclared SSA names.** Inputs are declared `%in0..%in2` (`:676-682`) but no instruction references any `%in`; instructions reference `%v0..` because v2 memory indices 0..n-1 are the inputs (`make_ir_source_context` sets `next_index = num_inputs`, `:4421-4423`). Every input use is an undefined name.
- **Lossy impact fusion.** `v3_extract_impact` (`:635-675`) collapses all `declare_pub_input`/`pi_skip` into one `impact` appended after the last instruction, keeps only the first guard, and sums skips (`skipped: 45`). Interleaving of declared values and skips, and per-group guards, are lost. `test/golden/midnight/zkir_v3/instructions.json` pins this behavior as expected.
- **Outputs.** `v3_typed_outputs` (`:684-693`) always emits exactly one type; the probe circuit has one declared output and zero `output` instructions.
- **Framing and MapKey are unwired.** `Field_policy.field_elements_for_bytes` (`field_policy.ml:86`), `Midnight_ir.zkir_v3_encoded_len` (`midnight_ir.ml:566`), `validate_map_key_for_ledger_v9` (`:591`) have no callers outside tests. Inputs are typed `Scalar<BLS12-381>` regardless of width.
- `zkir_binary_emit.ml:432-452`: the v3 "binary" is a tag, a minor byte, and the JSON text; the comment admits the real ISA encoding is not implemented. `direct_lifecycle.ml:112` feeds this to `zkir compile`.
- Minor: `:13612` reads the minor from env on the v3 validation path instead of the passed value; `product_service.ml:32` calls `official_text_json` without `~ir_major`, so readiness on a v9 profile depends on env.

## 4. WP5 transcript conformance

All six helpers (`transcript_repr.ml:400`, `:408`, `:415`, `:425`, `:436`, `:489`) have no production callers. There is no `Noop` in the `op` type (`:14-22`) and `of_json` never parses one, so "noop 0 rejection" rejects nothing on any path. `validate_canonical_op` is vacuous on `aligned_value` fields (31-byte chunks are always below the modulus). Tag constants match the authority (test asserts it). The error strings at `:404` and `:430` contain runs of eight spaces from wrapped literals.

## 5. WP6 suite

26 tests pass; assertions call real functions with concrete values and the fork-based env isolation is correct. Gaps: no test checks that referenced SSA names are declared (would have caught finding 3); the golden encodes the lossy fusion; `test/test_midnight_zkir_v3_ledger_v9.ml:770-771` is a tautology; the byte-identity test is not a regression check against the base commit; the WP5 tests exercise helpers that nothing calls.

## Required for ACCEPT

1. Fix input naming, impact fusion, and output typing in the v3 emitter, or mark the v3 path experimental and refuse it in `Direct_lifecycle`.
2. Route the legacy summary path through the same allowlist, and name v3 candidates distinctly.
3. Either wire the WP5 and WP3 checks into the emit/validation paths or stop describing them as enforced.
4. State plainly that the pre-release observation rewrite changes five default manifests, or split it into its own commit.

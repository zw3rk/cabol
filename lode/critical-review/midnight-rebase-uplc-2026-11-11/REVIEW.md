**Verdict: ACCEPT.** No UPLC or Midnight change was dropped or corrupted in the rebase, both follow-up commits do what they claim, and I verified the re-pinned digests against the installed artifacts and ran the repaired LSP suite from the prebuilt binary. Four non-blocking notes follow the findings.

## 1. Rebase integrity

I reconstructed the intended result with a three-way merge of the UPLC tip and the Midnight tip on their common base and compared it to the rebased handoff commit.

```
git merge-tree --write-tree --merge-base=82f067e7ae 218d230e1c 3c3b4ad6a1   # -> 53cc1fe16c
git diff --stat 53cc1fe16c ad797577a3
```

- **11 of the 18 overlap files** auto-merge cleanly and are byte-identical to the rebased tree, including `Makefile`, `USAGE.md`, `flake.lock`, `lode/STATE.md`, `lode/GAPS.md`, `src/midnight/midnight_ir.ml`, and the three main.ml/dune/test files that only one side touched structurally.
- **7 files had true conflicts.** For each I compared the set of added and removed lines on both sides. `src/cardalog/cardalog_main.ml` and `src/karda/karda_main.ml` replay the Midnight delta exactly and preserve the UPLC delta exactly. The three dune files are strict unions, for example `src/adabasic/dune:8` keeps `cabol.midnight` while `:10` and `:22` keep the UPLC `basic_spent_ref` and `residual_sc_datum_binds` units, and `src/pascard/dune:135-172` keeps the UPLC private-CMI stamp alongside the Midnight `preprocessor_deps`. `test/cardalog/test_ox_h11_installed_client.ml` differs by one blank line. `test/pascard/test_pc03_installed_api.ml` kept the UPLC digests instead of the Midnight ones, which is correct since neither side's value is valid for the merged tree. Commit `25b61d3991` re-pins them.
- **Non-overlapping files are exact.** Every file that differs between the UPLC tip and the handoff is in the Midnight change set, and vice versa. No conflict markers remain in tracked files. `flake.lock` has no dangling nodes and its root inputs match `flake.nix`. `make -n help` parses.
- **Commit topology.** The rebase kept the three Midnight merge commits. One docs commit, `c93f9d5a69`, was dropped; `git cherry` reports it as already equivalent in the result, so no content was lost.

| Range | Commits |
|---|---|
| Original Midnight range, non-merge | 387 |
| Rebased range, non-merge | 386 |
| Rebased range, preserved merges | 3 |

## 2. Commit 25b61d3991

The test repairs match the producer. The transcript-bound row emitter at `src/midnight/direct_zkir_emit.ml:11611-11665` emits exactly the fields the tests now pin: `loweringStatus`, `transcriptBound`, `mapReadOpProgram`, `mapReadPublicInputOrder`, `proofInputPolicy`, `duplicateKeyPolicyStatus`, `adapterBoundEvidence`, `requiredEvidence`, and `candidateBlockers`. It emits no `membershipProof*` or `selectedValueMembership*` fields, so removing those assertions is not a weakening. Negative controls stay: the forbidden fragments at `test/property/generated_model.ml:2142`, the "no membership blocker" assertions at `test/lsp/test_compile_helper.ml:1084-1110`, and the `assert_not_contains_text` lines at `test/property/test_generated_properties.ml:21644-21652`. Note that the producer already existed at the common base, so this fixes a pre-existing stale test rather than one broken by the rebase; the commit message's attribution is imprecise but the fix is right.

I ran the prebuilt `_build/default/test/lsp/test_compile_helper.exe`, whose source copy matches HEAD. Result: 8 tests, OK.

Installed-API pins verified read-only against the existing `_build/install` tree:

| Pin | Expected | Observed |
|---|---|---|
| PasCard `Lower` CRC via ocamlobjinfo | 73a5cb95… | match |
| PasCard `Pascard` CRC | 162489f3… | match |
| PasCard `Surface_bridge` CRC | 9894734d… | match |
| PasCard `*.mli` delta 218d230e1c..HEAD | +381/-0 | match |
| AdaBASIC four new `.mli` md5 | pinned values | match |
| AdaBASIC public CMI count | 34 | 34 |
| CardaLog facade aliases | one per new module | match |

Pre-existing digests in `test_adabasic_installed_api.ml` and `test_ox_h11_installed_client.ml` are untouched; only entries were added and counts updated.

## 3. Commit fa7e6cb250

Fail-closed semantics hold. Legs 1, 2, 3 and 5 are pre-route checks unaffected by the new environment. Leg 6 passes `--midnight-summary-json`, which forces the legacy route at `src/cabol.ml:250` before the product profile is consulted, so `CABOL_MIDNIGHT_DEFAULT_PROFILE` cannot satisfy its `MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED` assertion. Leg 4 takes the product route and is now provisioned. The nix fetch in `nix/midnight-tools.nix:22-25` is hash-pinned per platform and the install check asserts the tool version.

## Non-blocking notes

- **Stale fixture fields.** `test/property/generated_model.ml:2132-2139` still models blocked membership statuses and `:2432-2441` still validates them, but no test reads them anymore. The fixture name "structured_blocked_map_lookup_fixture" is now a misnomer. Also, no test exercises the negative branch `blocked-map-read-not-transcript-bound` from `direct_zkir_emit.ml:11616`.
- **Leg 6 isolation.** The unset block at `scripts/test/midnight_cli_machine_tokens.sh:96-104` does not unset the two new profile variables. Harmless today because of the route forcing, but worth adding for intent.
- **Docs and gate cost.** `USAGE.md` does not mention `build-midnight-tools` or `test-midnight-cli-tokens`. `verify-midnight-product` at `Makefile:228` now includes a nix build inside its 900 second timeout, and first runs need network.
- **Shipped profile from a test fixture.** `nix/midnight-tools.nix:15` generates the default preprod profile from `test/midnight_product/fixtures/protocol-v1.json`. A fixture edit silently changes the product default.

## 4. ZKIR v3 / ledger-v9 report

The report is well evidenced and its line references still resolve in the rebased tree, for example the v2 envelope at `src/midnight/direct_zkir_emit.ml:13308` and the pre-release observation at `src/midnight/official_external_contract.ml:33-36`. Its WP1-first ordering is right. Additional risks to fold in:

- **Pin sprawl.** The serializer revision `b355195…` is hard-coded in at least 15 files, including `nix/midnight-tools.nix:38`, `runtime/midnight/config.mjs`, `src/midnight/direct_toolchain.ml`, `zkir_binary_emit.ml`, and the proof adapter Cargo files. WP2 should add a single pins manifest with a drift test before any version bump.
- **Stale in-tree observation.** `official_external_contract.ml:33-34` records ledger-v9 as shipping ZKIR 2.2.0. The report finds ledger-v9 ships ZKIR v3. WP1 should reconcile this.
- **Exact-version gates are triplicated.** `direct_toolchain.ml:51` and `:183`, plus the install check in `nix/midnight-tools.nix:52`, all hard-code 2.1.0. A v3 tools derivation needs a parameterized or separate package, and `build-midnight-tools` needs a version parameter.
- **Transcript bounds already match v9.** `src/midnight/transcript_repr.ml:104,108,121` bound dup, idx path length, and ins exactly as ledger-v9 enforces, so WP5 needs only canonical-field and `noop 0` work there.
- **New control-flow forms.** The UPLC side added PERFORM TIMES, WITH TEST AFTER, and EXIT PERFORM CYCLE, which the Midnight target refuses at `midnight_ir.ml:2292-2305`. The v3 emitter plan should list them as explicit non-goals or lowering candidates.
- **Availability of the pinned archive.** Compact 0.36 removed the v2 backend, so the compactc-v0.31.1 release zip is the only source of the ZKIR 2.1.0 binary. Mirror it in a controlled cache.

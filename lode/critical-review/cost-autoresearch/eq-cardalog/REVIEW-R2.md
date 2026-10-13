verdict: ACCEPT
# CardaLog spent-reference strictness — narrow second review
reviewer: gpt-6.1-sol (codex CLI; second round, narrow); author: grok-4.7

## Scope

Reviewed exactly `git diff 087634ef5..HEAD` on `family/eq-cardalog`, HEAD `320e56e4967c0fe90880f452284343ec7599f319`. The two author commits are `7e27e116148f266baeacca681e0a7d2afb010d55` (owning-schema field kinds) and `320e56e4967c0fe90880f452284343ec7599f319` (matched-boundary record lookup). I did not author them. This review closes R1/R2 and checks only the preservation, tests, compatibility, register text, and log qualifications requested by the user. Round-1 accepted points remain accepted.

The diff touches `src/cardalog/locked_lower_common.ml`, `test/cardalog/dune`, `test/cardalog/test_locked_fixture.ml`, and twelve new probe fixtures under `test/cardalog/spent_ref/`. It does not change library text, the fingerprint pin, examples, locked fixtures, or another language. `git diff --check 087634ef5..HEAD` exits 0. The initial worktree was clean.

Read the round-1 dossier, the end of the author's `cardalog-r2-run.log`, the proposed register entry in `cardalog-run.log`, and the relevant author evidence under `eq/cardalog/r2/`. Independently ran the existing built compiler and evaluators; no build, dune, lake, or commit was run. Only this dossier was added in the worktree. Probe programs, runners, and outputs were written outside it, under the user-specified probe directory.

Commands below use these exact definitions:

```sh
REPO=/Users/angerman/Projects/zw3rk/cabol-eq-cardalog
TAKEOVER=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
PROBES="$TAKEOVER/codex/eq/cardalog-probes"
R2="$PROBES/r2"
BASE="$TAKEOVER/bin3"
NEW="$REPO/_build/install/default/bin"
SNAP=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap
```

The installed candidate resolves to `_build/default/src/cardalog/cardalog_main.exe`; both have SHA-256 `125639062169317d0c8fc538f29e5e2f5b9ca2f3f347a5dc8efd0663340d9699`. Base CardaLog has SHA-256 `ed88ff2df8f2c02a258a4269096309c63c0595943afd170cd8b698f756162317`. Evaluator: `pluc version 0.2.0`. The snapshot's pinned parameters have SHA-256 `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

## R1

**Closed.** `scalar_kind_in` at `locked_lower_common.ml:224` resolves named fields in the record's owning schema. `resolve_owned_kinds` at line 273 uses that schema, and does not adopt another import's scalar declaration. Primitive `integer` remains an integer regardless of an imported scalar named `integer`.

Independent replay:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$R2/probes.py"
```

Exit 0; exact compiler/pluc argv, exit codes, and raw results are in `r2/probe-results.json`, with the readable transcript in `r2/probes.log`. The runner uses public `cardalog compile FILE -o OUT`, then actual emitted UPLC with `pluc --costs-stdout OUT --arg ARG`. Each subprocess has a 60-second compile or 30-second evaluation timeout.

Both `scalar_shadow` (collision before the standard library) and `scalar_shadow_after` (collision after it) compile with exit 0. Each accepts `Constr 0 [B #, I -1]` and `Constr 0 [32 bytes, I 0]`. Each rejects `Constr 0 [I 7, I 0]` with pluc exit 1 and `Evaluation error: Encountered error term`, not a builtin fault. Both also reject the named tag/count/non-constructor failures and wrong index/both-field kinds.

Tried exactly four additional collision classes:

| Variant | Result |
|---|---|
| Program's own module declares `:- scalar(tx_out_id, integer).` | Both base and new refuse at line 2 with `CLOG-LC2-E-PARSE`: scalar declarations are not directives of a locked program module. This syntax cannot reopen R1. |
| Imported `:- scalar(integer, bytes).` collides with the reference's index field type | Both compile. New accepts both valid controls and explicitly rejects all six invalid values. The owner's `SInteger` is not replaced by the imported scalar. |
| Two-module re-export chain, `chain_a -> chain_b -> scalar_collision` | Both refuse with `CLOG-E3100` at `chain_a.clog:1:4`: schema modules do not accept `use_module`. This is an existing syntax limit, not a new refusal or runtime success claim. |
| Imported module redeclares `tx_out_ref`'s field list as `(integer, tx_out_id)` and its scalar as integer | Both compile with the foreign module before the standard library. New accepts both valid controls and explicitly rejects all six invalid values. The ignored reference still receives the standard boundary's bytes/integer law. |

The fourth class also received an attempted nested field-binding head. That syntax is refused with `CLOG-E3007` because `spending_script` field 1 is a variable position; it supplies no runtime evidence. Its exact source and result are preserved in `r2/redeclared-field-binding.json`. The primary fourth-class source and runtime evidence use the supported head above.

## R2

**Closed.** `script_info_scalar_record` at `locked_lower_common.ml:323` counts constructors only in the schema supplying the matched `script_info` constructor. The boundary lookup at lines 421–431 follows the checker's first-import constructor resolution. Another imported `tx_out_ref` constructor does not enlarge that local count or turn the check off.

Replayed `extended` and `extended_reversed`, in both import orders. Both compile with exit 0. For each, the two valid controls above accept; `reference_tag_1`, `reference_extra_field`, and `reference_integer` reject by the explicit error term. Integer ID, bytes index, and both fields of the wrong kind also reject by that term. No evaluator fault occurred in these value probes.

The two new ownership refusals are located and actionable:

| Fixture | New result | Reason |
|---|---|---|
| `test/cardalog/spent_ref/ambiguous_kind.clog` | `CLOG-E3103`, `8:25–8:41` | `kind_boundary` owns `only_here`, but does not declare its `borrowed_scalar`; the diagnostic names both foreign declarations and their conflicting representations. |
| `test/cardalog/spent_ref/unresolved_record.clog` | `CLOG-E3103`, `7:25–7:46` | `boundary_spending` owns the matched spending constructor but declares no `tx_out_ref`; the diagnostic identifies the boundary and the two foreign record declarations. |

Machine diagnostics and plain messages were both checked (`probe-results.json`, `diagnostic-controls.json`). In copies under `r2/diagnostic-resolved/`, adding `borrowed_scalar` as bytes to `kind_boundary`, or adding the bytes scalar and two-field record to `boundary_spending`, makes the corresponding program compile with exit 0 while keeping the foreign imports. The refusal therefore follows missing ownership in the boundary, rather than the mere presence of collisions. The implementation's two `Refuse_record` branches have those same conditions; non-scalar payloads and owner-local sums retain their existing paths.

Compared every `.clog` source under `examples/` and `test/family/` through the default public compile route, using the base and new built executables. There are 187 example sources and one test/family source. Each invocation is `COMPILER compile ABSOLUTE_SOURCE -o "$R2/compat.uplc"`, bounded to 60 seconds. Full argv and raw diagnostics are in `r2/compatibility.json`; the saved equivalent runner is:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$R2/compatibility.py"
```

Results: **188 exit-code pairs; 78 `(0,0)`, 110 `(1,1)`, zero changes. No previously successful source in these directories is newly refused.** The complete unchanged refusal list is below. Two existing examples already use `CLOG-E3103` for undeclared `vesting_datum` (CU-041 and CU-164); base and new produce the same message. Neither receives the new ownership refusal. The manifest's three older narrowing profiles were also compiled through their proper `--source` route in the guard run and remained unchanged.

The two authored synthetic ownership-negative fixtures compile on the permissive base and are deliberately refused now; they are outside the requested examples/test-family compatibility inventory and test precisely the new refusal.

## Round-1 results preserved

Independently reran all sixteen CardaLog manifest cases:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$R2/run-matrices.py"
```

The saved runner expands every CardaLog manifest ID into repeated `--case` flags and invokes snapshot `guard.py matrix` with `--bindir "$BASE"` and `--bindir "$NEW"`, followed by `guard.py compare` and `measure.py --case locked-fc01-cardalog`. Exact case IDs are in `r2/matrices/case-ids.txt`; both matrices include compiler hashes and compile argv. Both matrices exit 0: 1,897 measured rows across fourteen cases, with the same two excluded cases (`fc04-cardalog-port`, `fc06-cardalog-port`).

Base-to-new compare exits 1 with exactly `9 flip(s)`. All nine are `locked-fc01-cardalog`, accept to reject with `reject_kind: check`; no other verdict or rejection-kind change:

```text
malformed.reference_extra_field
malformed.reference_integer
malformed.reference_tag_1
mutate.vesting_claim.root.2.0.0:wrong_kind
mutate.vesting_claim.root.2.0.1:wrong_kind
mutate.vesting_claim.root.2.0:extra_field
mutate.vesting_claim.root.2.0:missing_field
mutate.vesting_claim.root.2.0:wrong_kind
mutate.vesting_claim.root.2.0:wrong_tag
```

Also compared the saved independent round-1 candidate matrix against the fresh round-2 matrix:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$SNAP/scripts/cost/guard.py" compare   "$PROBES/matrix-after.json" "$R2/matrices/matrix-after.json"   --out "$R2/compare-round1.json"
```

Exit 0: `no flips`, `[]`. All fourteen measured UPLC SHA-256 values are identical to round 1. Locked fixture digest remains `5ba7e716b1cff395caca6fbd3da31c0a82f7bc387936a2591a3925754ec6fa6c`.

Fresh locked `vesting_claim` measurement exits 0: **CPU 46,006,943; memory 172,497; witness 1,487 bytes**, exactly the required round-1 result. This is pluc execution cost and double-CBOR witness size, not compiler latency. Evidence: `r2/matrices/measure-locked.json`.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test/family/route_sweep.py   --langs cardalog --out "$R2/sweep-r2.jsonl"
```

Exit 0: **155 HOLD, 0 IMPROVE, 0 REGRESS**. The installed executable exists, so the sweep used the direct binary and did not invoke its build fallback. This is a public `check` route result, not proof that all corpus programs compile or evaluate.

## Tests

The four new runtime tests compile actual sources with `Locked_lower.compile` and evaluate actual artifacts using `Eval.evaluate_validator_with_data`. Valid values must return unit; invalid values must return exactly `Failure "error term"`. They are not source-text matches or fabricated evaluator outputs. The two other new tests assert located compile refusals and explanatory messages. The `glob_files spent_ref/*.clog` dependency includes all supporting schemas without weakening an assertion.

Ran the built fixture executable from the probe directory, with writes to OUnit cache/log files disabled:

```sh
"$REPO/_build/default/test/cardalog/test_locked_fixture.exe"   -runner sequential -no-cache-filename -no-output-file
```

Exit 0: `Ran: 19 tests in: 0.17 seconds. OK`.

Applied the new value assertions to the authentic round-1 UPLC already saved at `scalar_shadow-candidate-replay.uplc` and `extended-candidate-replay.uplc`. The scalar-before program still rejects both valid controls and accepts the integer ID: all three ownership assertions fail. The extra-constructor program accepts all six malformed controls: all six rejection assertions fail. Raw replay results and artifact hashes are in `r2/probe-results.json`. Source inspection of the round-1 lowerer also establishes that both constructor import orders disable its singleton check, and that neither new ownership refusal exists there. The scalar-after test is an import-order control that already passes round 1; it is not individually a failing regression. The added suite as a whole discriminates the repair.

### Author's forced-suite failure

I classify the two install-client failures as a **test/install scheduling artefact, not evidence of a defect in this compiler repair**. In the author's `r2/test-3.log` and `r2/test-4.log`, both clients fail during external `ocamlfind ocamlopt` linking because the same installed `family_datums.cmxa` path is missing. These are missing-file failures, not changed API or type errors. Both logs contain 64 `OK` executable summaries, including the 19-case fixture test and 17-case locked M4 test, while package/PasCard rebuild activity is occurring in that forced run.

The clients read the mutable `_build/install/default/lib` tree directly, and their unchanged test stanzas do not declare the installed archive as a dependency (`test/cardalog/dune:274` and `:282`). The author's report says both pass alone after installation settles (two and three tests), and the following build/install logs record `EXIT:0`. The installed archive exists at review time. These observations support an install-order problem; they do not make the forced run green. I did not independently observe archive unlink/restoration times or rerun these clients, because doing so would compile native install clients and exceed the no-build instruction.

The forced logs also contain the separate missing `Cabol_pascard__Product_compile` alias diagnostic at `pascard_main.ml:124`. The author reports successful subsequent builds. That code is unchanged in this diff; this review does not qualify PasCard or claim a successful full forced suite.

## Register text

Read the exact “Register entry (not applied)” in the end of `eq/cardalog-run.log`. **Every sentence is now supported within its stated locked spending-boundary scope.** The library record has tag 0, exactly two fields, bytes then integer; decoding the spending boundary checks it even when the fields are unused. Tag/count/kind mismatches end in the script error term. The rule adds no byte-length or integer-value restriction. R1/R2 imports no longer invalidate these claims, and unresolved ownership is refused instead of compiling an unchecked record.

Ran its exact DO in `register_do.clog`:

```prolog
go(script_context(_Tx, _R, spending_script(_Ref, _D))).
```

Compilation exits 0. Empty bytes with index -1 and 32-byte bytes with index 0 return unit. Each exact DON'T (tag 1, third field, integer replacing the record) exits 1 with `Encountered error term`. Integer ID, bytes index, and both wrong kinds also reject that way. Evidence is in `r2/probe-results.json`. This does not extend the register entry to the separate older canonical route or to heads that never decode spending ScriptInfo; those accepted round-1 limits remain unchanged.

## Findings

None. R1 and R2 are closed. No remaining change is required for this narrow round.

## What I did not check

No build, dune, lake, Lean, native install-client compilation, full-suite rerun, optimization, live-chain execution, deployment, or release qualification. I did not rebuild or rerun a round-1 compiler executable; discriminating round-1 runtime evidence uses its preserved authentic UPLC, with source inspection for the new refusal branches and reversed constructor order. I did not reopen accepted round-1 route, cost-model, library-pin, other-language, or outer-envelope issues. Unsupported own-module scalar and schema re-export syntax are reported as refusals, not completed runtime probes. No implementation, fixture, historical dossier, register, or status file was edited; no commit was made.

## Complete unchanged refusal inventory

These 110 sources all return exit 1 with **both** base and new on `compile FILE -o OUT`. Thus this list includes existing route/schema limitations, and contains no newly refused program. Full diagnostics and argv are in `r2/compatibility.json`. Paths are relative to the worktree:

```text
examples/cardalog/legacy/payment_bare.clog
examples/cardalog/legacy/payment_forbid.clog
examples/cardalog/legacy/payment_rule.clog
examples/cardalog/legacy/payment_threshold.clog
examples/cardalog/legacy/shared_paid_to.clog
examples/cardalog/legacy/shared_signer_count.clog
examples/cardalog/legacy/shared_valid_from.clog
examples/cardalog/legacy/vault_fixture_residual.clog
examples/cardalog/legacy/vault_host_fold.clog
examples/cardalog/legacy/vault_s3_cancel.clog
examples/cardalog/legacy/vault_s3_residual_sc.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.clog
examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.clog
examples/family/contracts/FC01-vesting/cardalog/claim.clog
examples/family/contracts/FC01-vesting/cardalog/port.clog
examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog
examples/family/contracts/FC06-htlc-hashlock/cardalog/port.clog
examples/family/contracts/FC07-gift-simple/cardalog/port.clog
```

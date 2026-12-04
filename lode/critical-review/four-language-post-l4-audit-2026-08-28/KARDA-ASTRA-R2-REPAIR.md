# Karda R2 bounded origin repair

Scope: isolated Karda lane, starting at `1178aa2af383ec39a82115a4317599da072ffb29`. The starting tree already composes reviewed paid-output repair `07d8facbb` with original Karda `fefba12d4`. No nested agents, provider dispatches, other frontend edits, public `.mli` changes, inventory changes, protected maps/goldens, new public API, push, or qualification changes.

Read the root CLAUDE rules, `KARDA-STAGED-ASTRA-CLEARED-REVIEW.md`, controller dossier `PAID-PHASE-SPANS-INDEPENDENT-ASTRA-REVIEW.md`, and compact original handoff. Did not read the giant original log. No applicable CONTEXT.md was found on the root/src/karda/test/karda paths.

## Repair

Private FC01 and FC05 output walks now construct `PEq` and its operands from checked `matches`, and `PAdd` and its operands from checked `paid`. Tag decoding uses `credentials`; selection control remains owned by `selected`. Reduction seeds and result continuations have their reduction origin.

FC05 custodian equality, data extraction, decision operands, and accumulator seed use `custodian_signed`; beneficiary counterparts retain `beneficiary_signed`. The signer list constructor receives its caller's span instead of capturing output selection. FC01/FC05 terminal outcomes use the checked terminal `require` statement through a private `_terminal` construction role; the explicit whole-program anchor remains separate. There is no generated-name-to-location retrofit or use queue.

The private Array_live_impl tagged walker takes projection/filter/sum spans separately. Output_mask_residual passes the actual Array_ir operation spans. The public Array_core raw facade passes its former common synthetic span to all private parameters and still strips locations. Fc05_cps retains its public call shape and strips locations. Runtime operations, constants, names, branching, bounds, and traversal order are retained.

## Tests and RED/GREEN evidence

RED commit `0d0dea566` adds a separate regression suite and Dune test entry. The original 22-case suite is unchanged. RED: 13 tried / 10 failures / 3 passing O0–O3 identity controls. After correcting a new test assumption about UPLC metadata, RED was repeated against exact starting Karda source and again produced 13 tried / 10 failures / 3 passes (`karda-r2-corrected-red.log`). The trace records expected matches `2:9-2:40` against actual selected `3:10-3:40`, and custodian uses inheriting beneficiary `6:20-6:55`.

The new tests read actual CPS primitives and their operands, with exact correct origins and wrong selected/sibling negatives. Two output rows force three statically unrolled filter/sum occurrences. Two signer rows exercise beneficiary/custodian sibling reductions across branches. Terminal origins are checked separately. O0–O3 checks add an unused early `ctx` origin, verify its elimination after O0, and require surviving filter/sum/signer operand origins. UPLC intentionally locates variable leaves, not builtin nodes; the tests inspect variable operands within actual primitive applications. They do not demand an unsupported builtin annotation. Located/stripped pretty bytes, compact bytes, and stripped UPLC AST identity are compared at each level.

All project builds used inherited Nix tools, `dune build -j1` with `timeout --kill-after=5s 300s`, and explicit focused executable targets. All test binaries run sequentially with the same 300-second wall limit. No full @install, full Karda gate, or fresh baseline archive build was started. Logs and exact argv/results are in `karda-r2-*.log`, `karda-r2-focused-results.json`, and `karda-r2-terminal-results.json` beside this report.

## API evidence correction

The old `karda-astra/public-self-crc.json` is preserved unchanged as **invalid proof**. SHA-256 `b5c4efee3f6f5c5ca00fd852970c7612b2b86f8a71db482a5ef951f05c7bd7bb`. It contains literal `Unit` strings rather than hexadecimal self CRCs. **The prior 34/34 CRC stability claim is explicitly retracted.**

The reviewer's actual 34-unit extraction with 12 differing CRCs used the older tree whose CPS/UPLC substrate lacks TLocated. Those differences cannot be attributed to the reviewed frontend range. Neither an FE API failure nor an original-range 34/34 pass is inferred.

R2 captures real installed `ocamlobjinfo` self CRCs for all 34 units before this repair, plus raw objinfo outputs, 86 substrate CMI hashes, 29 public `.mli` hashes, and `src/karda/dune` hash. This is an exact R2-starting-tree baseline, not a rebuilt original `d5eb11e31..fefba12d4` baseline. The full original campaign still requires controller preparation of the original FE source on the same substrate before its API stability can be asserted. No heavy baseline build was attempted.

## Claim limits

This is a bounded implementation handoff for fresh controller review. It does not close the full Karda campaign, full install/lane gates, Wave 6, PREP_CEK, artifact qualification, or publication. Original exact-base API proof remains distinct from R2-local stability evidence. The resource grant file was absent throughout the focused work so far; full install, full Karda, and baseline archive checks remain unscheduled here.

## Final result at 50c3ccbade77ab0761757920645e27247c276ad7

GREEN commit `50c3ccbade77ab0761757920645e27247c276ad7` follows RED `0d0dea5669e46d120530cb7170e30d913a578b4d`. Clean tree. Six changed paths, all within src/karda or test/karda. `git diff 1178aa2af HEAD --check` exits 0. Every changed `.ml` equals its Dune build-source copy; the Dune test configuration has no build-source copy and is reviewed as source. Evidence: `karda-r2-final-evidence.json`.

Final focused build commands, each exit 0, each bounded by `timeout --kill-after=5s 300s`:

```sh
dune build -j1 test/karda/test_residual_operation_origins.exe test/karda/test_ox_cps_spans.exe test/karda/test_fc01_residual.exe test/karda/test_fc05_residual.exe test/karda/test_output_mask_residual.exe test/karda/test_enrolled_bounds_purpose.exe src/karda/karda_main.exe
dune build -j1 test/karda/test_residual_operation_origins.exe test/karda/test_ox_cps_spans.exe test/karda/test_fc01_residual.exe test/karda/test_fc05_residual.exe test/karda/test_enrolled_bounds_purpose.exe src/karda/karda_main.exe
```

The second rebuild follows terminal-origin refinement. The output-mask suite's final run uses the unchanged output-mask implementation from the first build. Makefile's full `test-karda` target was deliberately not used because the resource instruction permits focused checks and explicitly reserves the full gate.

Each test command below is `timeout --kill-after=5s 300s _build/default/test/karda/<name>.exe -runner sequential`. All exit 0 with no skipped cases:

| Name | Result | Log |
| --- | --- | --- |
| test_residual_operation_origins | 13/13 | karda-r2-final-test_residual_operation_origins.log |
| test_ox_cps_spans | 22/22 | karda-r2-final-test_ox_cps_spans.log |
| test_fc01_residual | 6/6 | karda-r2-final-test_fc01_residual.log |
| test_fc05_residual | 7/7 | karda-r2-final-test_fc05_residual.log |
| test_output_mask_residual | 6/6 | karda-r2-final-test_output_mask_residual.log |
| test_enrolled_bounds_purpose | 13/13 | karda-r2-final-test_enrolled_bounds_purpose.log |
| test_fl_w2_installed_client | 10/10 | karda-r2-installed-client.log |

Total 77 focused cases pass. Both original shared paid-phase failures now pass unchanged. Bounds counters remain installed/direct identities 10, signatory 40, output 4, input 4, policy 4, inner-policy 1, unread-field noninterference 4, purpose-positive 10, wrong-purpose 50, diagnosed mutants 10, compiled mutants 0, bound walks 52. The separate Cancel test is preserved. `KARDA_RB01_RETAIN_DIR=/private/tmp/cabol-completion-20260908/karda-r2-retained` retains current installed artifacts.

Replayed the reviewer's **byte-identical** `probe.ml` against the final existing installed package, in `karda-r2-replayed-probe/`. Both copied-client compile and execution exited 0 with 120-second limits. All five original K1 observations now have the correct spans: FC01/FC05 filter `2:9-2:40`, sum `4:6-4:17`, and FC05 custodian `7:18-7:51`; beneficiary stays `6:20-6:55`. Raw provenance/source/library hashes are saved. The unchanged diagnostic probe ends with its old hardcoded sentence about mismatches; that sentence is stale, while the actual operation trace and assertions establish the result. No independent review approval is inferred from replaying a probe.

`karda-r2-signature-comparison.json` confirms equality of 15 records / 39 checks between exact R2-starting Karda source and final source: three stripped CPS programs plus three routes × O0–O3 × stripped UPLC AST / pretty / compact signatures. Signature-set SHA-256: `bc91910d3e20454a85f236d462e7f463b6234b712b55b43aa660d499ec37e46c`. Both small standalone clients used `ocamlfind ocamlopt -package cabol.karda,ounit2 -linkpkg` with candidate install path first in OCAMLPATH, and were run under 120-second timeouts. Scope is the three two-row fixtures, not general formal equivalence.

`karda-r2-api-comparison.json` establishes **R2-local** same-substrate public stability: all 34 actual hexadecimal self CRCs match, public unit inventory matches, all 86 substrate CMI hashes match, and 29 public `.mli` files plus src/karda/dune match. 33/34 installed CMI files are byte-identical. Fc05_cps's own public self CRC is unchanged, but its import of private Fc01_cps has changed CRC; this is the sole raw ocamlobjinfo import delta, preserved in `karda-r2-api-import-diff.txt`. No claim of 34 byte-identical CMI files is made. The original campaign baseline proof limit above remains.

The heavy-slot grant file remains absent at handoff. Full @install, full Karda, and original exact-base baseline build were not run under the explicit resource restriction. Smallest next checks: controller fresh source review, then a scheduled original-FE same-substrate installed baseline comparison and reserved full install/lane gates. No attributable compiler/evaluator/test children remain; all tool sessions completed (`karda-r2-final-process-check.json`, raw process snapshot alongside it). No full campaign completion claim.

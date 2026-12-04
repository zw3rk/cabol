**APPROVE — AdaBasic AB-07 test-only source API repair.**

Cleared Astra review continuation, 2026-09-08. No blocking finding in the exact range:

```text
97c119c40c7d0358bf3e7c7df771645799a5340e..1ac7c8c5e918099d3969858b8b9379668fd9f870
```

This approves the source correctness and approved scope of this one candidate. It does not assert a green full AdaBasic lane, qualify artifacts, promote PREP_CEK, lift Wave 6, authorize a push, or approve a later composed tree.

**Scope and authority.** I read the root `CLAUDE.md` provider/resource override and `lode/critical-review/four-language-post-l4-audit-2026-08-28/APPROVAL-PACKET.md`, especially AB-07 at lines 169–180. AB-07 explicitly replaces the raw `Basic_ir.cmi` SHA-256 pin with the exact public CMI inventory, seven complete inferred interfaces, installed MLI inventory/content, and positive/negative installed source clients. It permits one rebuild boundary for precompiled OCaml clients. It does not permit public API growth.

Git confirms that the candidate's sole parent is the full parent above. The delta is ten files, all under `test/adabasic`: the test, one Dune dependency line, seven full inferred-interface fixtures, and one CMI inventory fixture. No production source, public interface, compiler option, artifact, golden, map, or unrelated test changes. `git diff --check` passes. No applicable `CONTEXT.md` was found at the root or along this test path.

All candidate source inspection used exact Git blobs. I did not inspect mutable source in `cabol-adabasic-astra-ab07-20260908`. The preserved isolated review worktree is at the exact candidate and has no tracked changes:

```text
/private/tmp/cabol-completion-20260908/adabasic/ab07-astra-cleared-review-worktree
```

**Source assessment.** The replacement satisfies the approved boundary:

- The CMI test compares the entire sorted top-level `.cmi` inventory with the historical fixture and asserts that the fixture contains exactly 29 entries. The fixture and both preserved installed inventories agree. Added or removed public CMIs fail; publishing the real private CMIs also fails. The explicit `Basic_cps_spans` absence assertions remain.
- All seven inferred public units are checked using the complete output of `ocamlc -short-paths ... -i` on installed implementation sources. Output is compared byte for byte, with no declaration filtering or normalization. The compiler version is required to be OCaml 5.3.0. An added export is detected in every unit.
- The complete 27-name installed `.mli` inventory check and all existing content digest constants are preserved. I compared the constants with the parent and the bytes with exact historical and candidate Git blobs and both installed trees. All match. MLI addition, removal, and content-change controls fail as intended.
- Both `ocamlc` and `ocamlopt` compile, link, and run the supported source client. It invokes `Basic_ir.compile_program` and requires exit 0 and exact `adabasic\n` output. Findlib resolution is checked by real path against this candidate's installed `cabol.adabasic` package. Compiler, package, compile, and execution failures cannot count as success.
- Retired/private probes now use `struct include ... end`, forcing resolution of the target CMI. They require the exact named unbound-module or dangling-internal-path diagnostic. An unavailable package or a generic compiler failure cannot satisfy those assertions. The 12 names match the production Dune `private_modules` list. Making the real compiled private units visible causes each corresponding negative test to fail because its client successfully compiles.
- Three retired module probes, three `Cps_spans` path probes, and the three unsupported `compile_program` label probes remain. The Cps_spans diagnostics are tightened to the complete path. The full Basic_ir interface comparison also guards the exported module and optional-argument surface.
- The added Dune `glob_files` dependency retains all eight baseline files in the test action. OUnit remains sequential. The `.private` include path is used only for interface inference, never for the supported or negative installed clients.

The seven fixtures are full historical outputs from `504370356ec33af49b12fdfc7c3de79270f61538`, not abridged signatures:

| Unit | Bytes | Lines | SHA-256 |
|---|---:|---:|---|
| basic_eval_validation | 7004 | 170 | `031ff1e33ae2602c83d5c82cb1f8fef0a8c45ab5529108402f5a89c48ba95f44` |
| basic_ir | 5829 | 153 | `cf8c180c59072675ccf9459392513b2472f909e2fe1409404378fab0e0523210` |
| basic_types | 883 | 19 | `ca68d511cc1925d6d904e75de0b559d1e15af9c966abac4e3d9725b7fd1a653d` |
| residual_sc | 1979 | 52 | `4ae3d3d0e4fa2a54047a75d9f6f6021eda79924916e72d916604c2516ce38bcb` |
| residual_sc_surface | 7729 | 227 | `ff7d2d64e99b24217f83e8639b3b998b40af88ebe788e66e1286316dcb540a7d` |
| smoke | 700 | 16 | `26b2e5fd3374129832ec0440c1dff4583ed5038909de0e8b3882b663b71b1234` |
| surface | 6063 | 144 | `50f790e2dd583c1d10d97314d16d6a032521d8289b6d539b7104f6c2417f449e` |

The 29-name inventory SHA-256 is `ccbeb3e069426503c0bd0ef60a851de5546c41633d0afea06bdbd43c67c77a37`. Its exact names are preserved in [scope evidence](adabasic/astra-ab07-review-scope.json) and the candidate's `test/adabasic/installed_api_baseline/public-cmi-inventory.txt`. This continuation independently checked every name against both installed trees.

**Completed execution by the previous independent Astra reviewer — not rerun here.** The prior review timed out at its 1200-second outer session limit before writing a verdict. Its completed build and controls are retained as previous execution evidence. The individual records and logs establish completion; this is not an inference that an interrupted gate passed.

| Command/control | Recorded result |
|---|---|
| `timeout 900 dune build @install test/adabasic/test_adabasic_installed_api.exe` in the isolated candidate | Exit 0; OCaml 5.3.0, Dune 3.18.2; exact HEAD and clean tracked status recorded |
| Historical full interface reconstruction, seven `ocamlfind ocamlc -short-paths -package cabol.adabasic -I <historical-install>/.private -open Cabol_adabasic -i <historical-installed-unit>.ml` commands | All exit 0; complete output equals each fixture; exact commands and diagnostics in historical JSON |
| Exact-parent test compiled with `timeout 180 ocamlfind ocamlopt -package ounit2,unix -linkpkg -o <parent-exe> <parent-source>` and run with `timeout 180 <parent-exe>` against the candidate install | Compile exit 0; test exit 1; 11 tried, exactly one failure: old raw Basic_ir CMI SHA-256 |
| Unmodified candidate installed API suite | Exit 0; 31/31, 39.45 seconds |
| Seven added-export mutations, one per inferred installed `.ml` | Each selected assertion fails as expected |
| Extra/missing public CMI | Both selected inventory assertions fail as expected |
| MLI content/extra/missing | All three selected assertions fail as expected |
| Twelve real private CMIs exposed at package top level | Inventory rejects them; each of the 12 selected import negatives detects successful compilation |
| Restored candidate installed API suite | Exit 0; 31/31, 17.06 seconds; temporary changes restored |

The corrected control harness command was:

```sh
set -o pipefail
timeout 900 dune exec --no-build -- python3 /private/tmp/cabol-completion-20260908/adabasic/astra-ab07-review-controls.py 2>&1 | tee /private/tmp/cabol-completion-20260908/adabasic/astra-ab07-review-controls.log
```

OUnit is sequential. Individual test commands have a 180-second timeout plus the harness's 190-second subprocess limit. The [28 result records](adabasic/astra-ab07-review-controls/results.json) comprise parent RED, two candidate GREEN runs, and 25 rejection controls. For each selected mutation, the harness requires exit 1, its intended diagnostic, exactly one failure, and 30 skipped cases. I checked all 28 records against their per-control logs and inspected the harness's mutation/restoration logic. These are not merely nonzero-exit checks. The raw candidate CMI hash in this independent install is `d1dc1f3d4bb6d2d099f943581f9a0b8da9c8ce06baa512d91f1735d06fa56ca4`, different from the retired `4f19ef25bb65b7b8f022b3e9817f0db6671b37c011940c1797350a87e449357f` pin.

**Bytecode environment failure, preserved and explained.** The first direct harness invocation, outside Dune's execution environment, produced 30/31: the bytecode link step could not find `dllcabol_common_stubs.so`. The failed attempt is preserved in [direct-no-local-stublibs.log](adabasic/astra-ab07-review-direct-no-local-stublibs.log) and its sibling directory. The prior reviewer established that the DLL existed in the isolated install and that the inherited `CAML_LD_LIBRARY_PATH` omitted the local stublibs directory. The bounded command `timeout 30 dune exec --no-build -- python3 -c 'import os; print(os.environ.get("CAML_LD_LIBRARY_PATH"))'` showed Dune prepending that exact directory. Running the unchanged harness through Dune then passed the full controls. No assertion was relaxed. The supplied Dune lane log also contains the 31-case suite passing.

This is adequate for the fixture's Dune-installed test environment. A bare invocation of the test executable without the local runtime-library environment is not established as supported. The new bytecode test exposes that requirement and fails honestly when it is absent.

**Checks performed in this continuation.** I ran only bounded Git/blob/file/evidence comparisons, not a build, compiler invocation, or test rerun. The [r2 read-only checks](adabasic/astra-ab07-review-r2-readonly-checks.json) record:

- Exact parent, candidate, ten-file test-only scope, clean isolated tracked tree, and `git diff --check 97c119c40c7d0358bf3e7c7df771645799a5340e 1ac7c8c5e918099d3969858b8b9379668fd9f870` exit 0.
- Exact 29-name inventories; all 27 parent pins unchanged and all MLI bytes matching historical/candidate blobs and installed files; all seven candidate fixtures byte-identical to the preserved historical outputs and matching the previous reconstruction hashes.
- Installed inferred-unit sources matching exact Git blobs; no leftover `.review-save` files; public inventory and all checked installed sources/interfaces restored; all 28 control logs matching their recorded expected outcomes.
- The four supplied agent logs retain the hashes recorded by the previous reviewer. The JSON also records hashes of the principal independent evidence files for provenance.

**Full lane status and proof limits.** The supplied [full test-adabasic log](adabasic/astra-ab07-full-test-adabasic.log) remains a failed `make test-adabasic` run, reported exit 2. It shows four B05 coordinate failures (Claim, moved-source control, Cancel, Refund) and one `adabasic-public-compile-profile` failure, `malformed and incoherent blueprints are rejected`, at `mismatched-compiled-code retains rejection cause`. The requester identifies the four B05 cases as known and reports a passing focused blueprint rerun. That rerun is handoff evidence, not a new execution by this continuation. The blueprint cause remains unclassified. I do not attribute it to this test-only repair or claim full GREEN. The examples recipe after the failed lane command is not established by this run.

The supplied author GREEN log is 31/31 and the supplied mutation log contains nine expected selected failures; the completed independent controls above provide stronger separate evidence. The parent RED control reuses the candidate install with the exact parent's test source; it is not a second pristine parent build. The candidate has no production-source delta from that parent.

Historical reconstruction used `OCAMLPARAM=_,warn-error=-A` for the historical non-exhaustive `TLocated` walker. The preserved historical diagnostics document that reason. The fixtures are unchanged full compiler output; the candidate test does not add that relaxation. Compiler 5.3.0 is intentionally pinned, so this verdict does not promise printer stability across OCaml upgrades. The checks re-infer installed source interfaces rather than decode binary CMI signatures. With the exact-candidate Dune install and verified installed sources, this meets AB-07's source contract; it is not zero-rebuild binary compatibility, arbitrary install-tamper resistance, or exhaustive runtime behavior proof.

The archived build command did not include an explicit `-j 1`; I do not describe that previous build as serialized or make a timing/performance claim from it. This continuation launched no heavyweight gate. No completed gate needs rerunning merely because the review context changed. Root should schedule any later integration gate with a wall-clock bound, `dune -j 1`, and sequential OUnit; contended or interrupted gates remain inconclusive. No new heavyweight gate is requested for this source verdict.

**Evidence retained.** Build: [JSON](adabasic/astra-ab07-review-build.json), [log](adabasic/astra-ab07-review-build.log). Historical comparison: [JSON](adabasic/astra-ab07-review-historical-baseline.json), [full output directory](adabasic/ab07-glm/base-504370356-inferred-interfaces). Independent controls: [harness](adabasic/astra-ab07-review-controls.py), [summary log](adabasic/astra-ab07-review-controls.log), [per-control results](adabasic/astra-ab07-review-controls/results.json). Previous raw reviewer transcript: [astra-ab07-review.log](astra-ab07-review.log). The historical directory's `ab07-glm` name is provenance only; no provider dispatch occurred in this continuation.

No source implementation, source edits, merge, commit, push, provider dispatch, or qualification promotion was performed. The separate final output is `astra-ab07-review-r2-final.md`.

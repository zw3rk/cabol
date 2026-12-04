# Independent Astra constant-origin repair review — APPROVE bounded source repair

Reviewed head: `613428689eac2831b330cae6f639bd5e694a3e41` in `/Users/angerman/Projects/zw3rk/cabol-constant-origin-repair-20260908`.

Base: `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`. Paired-test RED commit: `16a0c618e`.

## Disposition and scope

**APPROVE the bounded source repair for controller integration. No blocking finding was found in the reviewed delta.** The repair addresses the four concrete constant-ownership failures in the rejected publication-map candidate, preserves the checked executable UPLC bytes, and leaves public source interfaces unchanged.

This is **not publication approval**. It does not accept any map, golden, audit adaptation, package, qualification result, or the rejected patch `20ae95d73ba0f6b52aab3272ca27a777494d7da6276eb24d27eb8a5c167a9292`. A fresh full 169-program regeneration, exact candidate inventory, source-aware publication review, and final composition gates remain controller work after source integration.

The review was limited to benign compiler/source-map behavior: the three changed UPLC implementation files, the new constant provenance test and Dune registration, their direct provenance/optimizer dependencies, and supplied local evidence. No broad repository or security review was performed. The root CLAUDE provider/resource overrides were read; no applicable CONTEXT.md was found along the working paths. Work used Astra only. No tracked file, frontend, source interface, map, golden, audit, or acceptance policy was changed. No push or provider dispatch occurred. The reviewed worktree was clean at both start and final verification.

Inputs were verified by actual SHA256:

- `CONSTANT-ORIGIN-REPAIR-ASTRA-REPORT.md`: `7d79ccbdaf83f60865dd54917029ae35fe60fbc33e4dfcec95358eef5f360c09`.
- `PUBLICATION-MAPS-SOURCE-AWARE-INDEPENDENT-ASTRA-REVIEW.md`: `58fa779bf0e44df82a2b293a50357eadb3f323c70c72a1502d7ecfa58a661308`.

## Source assessment

The exact base-to-head delta has five paths: `src/uplc/codegen_textual.ml`, `src/uplc/optimize.ml`, `src/uplc/span_final_complete.ml`, `test/backend/dune`, and the new `test/backend/test_constant_provenance.ml`. The implementation portion is 95 added/100 removed lines; the complete delta is 357 added/100 removed lines. Existing tests were not edited. The new test source is byte-identical to the RED commit.

**Lowering:** `codegen_textual.ml:247` now attaches the nearest CPS origin to generated constant leaves through the existing UPLC `TLocated`. Variable behavior is retained. Builtin/compound value lowering is not wrapped in new expression nodes. Origin state is a recursive argument; nested origins apply only within their subtree. The independent probe verifies a constant in a nested let argument does not change the sibling constant's inherited origin.

**Substitution:** `optimize.ml:15` keeps a constant replacement's complete producer-wrapper chain. A replacement variable still acquires the retained variable use location. Compound replacements keep the previous unwrapped outer shape and their located descendants. Both public substitution APIs and identity elimination use this rule. The independent probe covers nested constant replacements, different reference origins, retained variable-use precedence, and identity strength reductions.

**Folding:** `optimize.ml:390` inspects through operand wrappers without changing operator/arity patterns or the existing arithmetic, comparison, bytestring, string, Data, boolean-branch, and identity operations. Retained identity operands are passed to recursive folding with their wrappers intact. The fallback recursive descent still rechecks after child rewrites. Existing optimizer and CSE traversals treat leaf locations transparently; the added constant wrappers do not hide application/lambda/force shapes constructed by this lowering route.

A newly folded constant inherits a producer only when both operands have exactly the same nearest complete location record. A common line/column alone is insufficient; the probe checks differing end columns. Nested wrappers choose the nearest constant origin. With distinct producers or only one located operand, the new constant has no fabricated operand origin. An existing enclosing expression `TLocated` survives. This is a reasonable conservative policy for this repair. It does not establish a precise operation origin for every expression combining distinct producers; the remaining structural fallback can be less precise. That explicit limit must remain in subsequent map claims.

**Printing:** `span_final_complete.ml:386` reads each constant occurrence's provenance stack. It removes the integer-value table lookup, same-declaration-location variable lookup, historical line-16 preference, and string-value table lookup from constant ownership. Integers/strings retain literal names. A constant cannot acquire EXPECTED or WS-OVERFLOW-FLAG merely because its value matches a declaration. Variable declaration lookup, explicit use queues, carried variable origins, and their precedence are unchanged. Unlocated legacy constants retain structural fallback without a borrowed variable identity.

No source ownership lookup by numeric/string equality was moved into another part of this delta. No CPS/backend/public record change was needed.

## Actual public-interface proof

The verifier read all **225 tracked `src/**/*.mli` files** from the base Git tree and compared them to the actual reviewed worktree bytes. All are identical. `source-interfaces.json` preserves every path, byte size and SHA256.

In particular, the public interfaces for all three changed implementation modules are unchanged by actual source comparison:

| Interface | Bytes |
|---|---:|
| `src/uplc/codegen_textual.mli` | 1,638 |
| `src/uplc/optimize.mli` | 2,588 |
| `src/uplc/span_final_complete.mli` | 1,846 |

This is source-byte evidence, not a placeholder checksum or inferred CMI compatibility claim.

## Independent verification

Command:

```text
python3 -B /private/tmp/cabol-completion-20260908/constant-origin-independent-evidence/verify_evidence.py
exit 0
```

The verifier checked actual bytes and decoded occurrences:

- All **525** author-manifest files match their recorded byte sizes and SHA256 values.
- All **64** baseline/repaired UPLC pairs are byte-identical, totaling **748,570 bytes per side**. This covers eight fixtures × O0/O1/O2/O3 × compact/pretty. All 128 retained CLI records have the exact expected argv, source path, optimization, layout, zero exit status, size, and output hash.
- All **128** maps agree between a separately implemented VLQ decoder and the unchanged audit decoder. All **64** old/new generated-coordinate sequences and source arrays are identical. Every map has the exact output-file identity.
- All **64** repaired maps pass the unchanged physical original-position and exact generated-position validators. No map normalization or audit adaptation was used.
- All **136** author occurrence records match actual old/new decoded tuples, generated coordinates, emitted bytes, and physical source lines.
- **40** independent source-aware occurrence assertions cover the original R1–R4 failures and retained variable controls in both compact and pretty O1 maps. **44** wrong-owner controls reject, including four swaps of equal-valued MOVE/comparison source tuples whose provenance multisets remain identical.

The semantic occurrence checks deliberately bind source tuples to generated coordinates found through the emitted operation. They do not accept a provenance multiset as ownership evidence. Negative controls replace the tuple at that exact occurrence with the unrelated declaration, later condition, paragraph, or companion occurrence, and must fail the same assertion that accepts the correct tuple. These are private decoded-record controls; no publication map was mutated on disk.

The direct-operation source-aware regex checks are scoped to O1, where the disputed comparison operands are emitted as constants. O0 retains some values in let bindings. All four levels receive exact UPLC/position checks and independent optimizer transparency checks, but this report does not claim equal semantic occurrence coverage at every level.

Actual copied native compiler hashes were also checked:

- Baseline: 15,404,664 bytes, SHA256 `09848eedddeffedde49b9ee31311ee62a2399105a462cb0a947aa81bf3fba27c`.
- Repaired: 15,403,528 bytes, SHA256 `eb06a89f60db8780a42a0c1c4b8b863ac32b2fe003a0e80d44152536458ca59f`, byte-identical to the reviewed worktree's built `src/cabol.exe`.

The retained build records associate these executables with the source revisions. The reviewer did not perform fresh clean CLI builds or repeat the 128 author CLI executions.

## Source-aware results

All positions below are zero-based Source Map v3. Compact O1 generated coordinates are unchanged from the rejected source output.

| Case and emitted occurrence | Generated column | Repaired source `(line,column,name)` | Ownership check |
|---|---:|---|---|
| `array_assign_test`, comparison 42 | 2018 | `(32,38,"42")` | EXPECTED use in IF |
| `array_assign_test`, `iData 42` | 2235 | `(31,11,"42")` | Independent `MOVE 42 TO NUMS(1)` |
| `array_assign_dynamic_test`, comparison 99 | 2042 | `(34,43,"99")` | WS-EXPECTED use in IF |
| `array_assign_dynamic_test`, `iData 99` | 3802 | `(33,11,"99")` | Independent dynamic MOVE |
| `inspect_all_test`, `iData 5` | 4954 | `(35,11,"5")` | MOVE, not subsequent IF |
| `inspect_all_test`, `iData 11` | 5892 | `(33,11,"11")` | Separate MOVE producer |
| `test_replace_directive`, retained WS operand | 1878 | `(35,14,"12345")` | WS-TEST-VALUE use in IF |
| `test_replace_directive`, authored RHS | 1898 | `(35,30,"12345")` | Distinct literal in IF |

The three `size_error_test` protocol tag zeros at generated columns 2075, 3692 and 4273 now have `(29,7,"0")`, the MAIN preamble anchor. They no longer acquire `(15,10,"WS-OVERFLOW-FLAG")`. SEARCH/INSPECT list producers retain their exact separate MOVE lines: SEARCH ALL values 20/10/5 and SEARCH values 17/11/7 are checked against the later-condition error class.

Positive variable controls remain intact: `always_accept` CONTRACT_TRANSACTION's lambda binder maps to its declaration `(12,10)`, while generated CONTRACT_TRANSACTION and SCRIPT_INFO decoder uses map to the preamble `(22,7)`. Declaration/use swaps fail the exact occurrence assertions.

The source lineage remains the one established by the original independent review: array update `new_value` is passed through `PIData` into list updates; preamble zeros come from explicit protocol tag parameters; comparison RHS literals are separate source occurrences. Relevant unchanged source hashes are recorded in `source-review-inventory.json`.

## Controller-scheduled focused execution

The controller explicitly granted the slot after the emitter run released it. Tests were sequential and each compiler/test command had a 120-second wall-clock bound. No Dune invocation or heavyweight build was needed. The slot was released immediately after these checks.

From the reviewed `test/backend` directory:

```text
timeout --kill-after=15s 120s ../../_build/default/test/backend/test_constant_provenance.exe -runner sequential
exit 0; 10/10 PASS; 0.16 seconds

timeout --kill-after=15s 120s ../../_build/default/test/backend/test_uplc_provenance.exe -runner sequential
exit 0; 10/10 PASS; 0.01 seconds
```

A private OCaml probe was compiled with `ocamlfind ocamlopt` against existing Nix-provided libraries and the reviewed build artifacts. The base optimizer implementation was copied verbatim from Git, with one module-opening line added so it can compile as a separate module. Exact compiler argv/cwd/status are retained in `probe-runs.json`; build exit 0. Findlib emitted a duplicate `digestif.cmi` search-path warning, retained in `probe-build.log`.

```text
timeout --kill-after=15s 120s ./origin_probe.exe
exit 0
PASS 17 targeted common/distinct/nested/substitution/identity/codegen checks
PASS 800 deterministic baseline-vs-repaired exact serialization comparisons
```

The 17 checks cover common origin, distinct origin, one-sided origin, enclosing expression origin, nested nearest origin, full-record equality, both substitution APIs for constants and variables, six retained identity operands, and CPS constant sibling isolation. The 800 comparisons use 200 deterministic synthetic UPLC terms × O0/O1/O2/O3. They compare the copied base optimizer on raw terms to the repaired optimizer on leaf-annotated terms with name state reset for each side. These are structural rewrite/text checks, not an independent CEK proof or a claim that all synthetic combinations are well-typed.

`git diff --check f7c6e047e6c42c86daef2795158a3109ce7a8f8e..613428689eac2831b330cae6f639bd5e694a3e41` also exited 0.

## Evidence and remaining proof limits

Independent evidence directory: `/private/tmp/cabol-completion-20260908/constant-origin-independent-evidence/`.

- `verify_evidence.py`, `verification.json`: exact inventory, bytes, decoder, position, source-interface and occurrence checks.
- `source-aware-controls.json`, `mutation-controls.json`: the 40 positive source-aware occurrences and 44 rejected wrong-owner controls.
- `source-interfaces.json`, `source-review-inventory.json`: actual source comparison and reviewed-source hashes.
- `focused-reruns.json` and focused test logs: fresh sequential 10+10 results.
- `baseline_optimize.ml`, `origin_probe.ml`, `probe-runs.json`, `probe-build.log`, `probe-run.log`: independent bounded origin/transparency probe.

The author RED log shows ten behavioral failures before implementation; its GREEN log and this independent rerun show ten passes with the same committed test source. The reviewer did not rebuild or rerun the RED head.

Full backend/CPS/UPLC suites, all 169 publication programs, publication-map generation/acceptance, Flat/CBOR/cost generation, PREP_CEK qualification, and final package composition were outside this bounded review. The smallest next useful controller action is source integration followed by its scheduled final source gates and a fresh exact publication candidate. The former rejected patch remains rejected. Common-origin folding is deliberately conservative; precision for every distinct-producer folded result is not certified by this approval.

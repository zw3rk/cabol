**Independent bounded M1/M2 CPS producer review — 2026-09-08**

**Disposition: REQUEST CHANGES for source candidate `677b2bef329a8f2aa61aca252620e363000d6804`.** The retained outputs fix all 14 occurrences identified by the frozen publication review. The ValueCond/RangeCond repair has no blocking finding in this scope. However, the scalar repair still suppresses a valid producer fallback in two forms of appended continuation. The new walk recognizes only an immediately located TLet as a binding boundary. Extra wrappers, and a located TLetCont with an appended continuation, fall through to the authored-use rule. Both can give a scalar the source of an unrelated statement.

These are **source-level correctness findings**, with explicit constructor traces and a bounded Python transcription of the relevant source subset. They are not claims of a newly executed OCaml or CLI failure. The controller did not release a native execution slot to this review before this report was completed. No compiler, Dune, native test, evaluator, or native probe was run by this reviewer. The prepared native probe and exact argv are retained for the next scheduled check. The source reasoning and the retained-output verification are sufficient to withhold approval of the stated general M1 mechanism; they must not be relabeled as native reproduction.

This is an independent source-review recommendation. It does not accept or apply a source patch, map, golden, occurrence manifest, or publication proposal. The older `20ae95...` and `a4bb9a5...` map proposals remain unapproved and unchanged. No frontend or repository source was edited, no test expectation was changed, no acceptance or promotion occurred, and nothing was pushed. No other provider or subagent was dispatched.

**Exact scope, inputs, and preservation**

Worktree: `/Users/angerman/Projects/zw3rk/cabol-constant-origin-repair-20260908`.

Base: `613428689eac2831b330cae6f639bd5e694a3e41`.

Candidate: `677b2bef329a8f2aa61aca252620e363000d6804`.

The candidate is three commits above the base: RED tests `7e8f59143`, source changes `caede084a`, and additional tests `677b2bef3`. The exact base-to-candidate diff has four paths:

| Path | Reviewed change |
|---|---|
| `src/cps/optimize.ml` | Private scalar-use annotation walk and inherited-origin argument inside the existing optimizer |
| `src/cps/transform_evaluate.ml` | Available selection-object spans replace synthetic dummy locations |
| `test/backend/test_cps_producer_seams.ml` | Seven new local tests |
| `test/backend/dune` | Registration and dependencies for that new suite |

Root CLAUDE.md and its applicable AGENTS.md alias were read. Ancestor and scoped source/test searches found no applicable CONTEXT.md. The full frozen map review, the earlier independent source review, the complete new source-author report, and the built-interface addendum were read. This review was limited to the two repairs, their tests, and the relevant optimizer, parser, transform, codegen, backend source-boundary, and printer paths. It was not a whole-repository or security review.

| Pinned input | Bytes | SHA256 |
|---|---:|---|
| Frozen `REPAIRED-PUBLICATION-MAPS-AND-AUDIT-INDEPENDENT-ASTRA-REVIEW.md` | 33,999 | `4a8687b8266bc03fff8326da34206ae2e27f956683b8c4a824970f5d7bc0ac05` |
| Earlier `CONSTANT-ORIGIN-REPAIR-INDEPENDENT-ASTRA-REVIEW.md` | 14,405 | `6edefcf21cf1946ed3db1d377bcad0a0b53e79ed3fe69c39931e93b89a7b4a96` |
| Author `REPAIR-REPORT.md`, identical to external `CPS-PRODUCER-SEAMS-REPAIR-ASTRA-REPORT.md` | 13,993 | `1fadb5bf49156601574a1348d9dd92c4f849837ac9974e6016eef02c9edbb5c4` |
| Author `MANIFEST.json` | 219,704 | `908c77aaf70f9b2d3b04bd91a788f95d7e505f3f32f06621666ee65bb37321d7` |
| `CPS-PRODUCER-SEAMS-BUILT-INTERFACE-ADDENDUM.md` | 3,754 | `c927086ed2760e2bc5a02083f26b8ecdac2df02e8fdc6a5a914954d4b73b4859` |
| Actual copied baseline CLI | 15,403,528 | `eb06a89f60db8780a42a0c1c4b8b863ac32b2fe003a0e80d44152536458ca59f` |
| Actual copied repaired CLI | 15,404,376 | `a0b3bf0461fa433553fbd61ada98b2c8d7830954c0d2fe0d7722b6e1076a436a` |

All **1,117 files** in the author manifest were independently checked by actual byte length and hash, with an exact file inventory. The 52 files in the separate interface dossier were also checked. The external and internal author-report copies match. All 20 files of the original rejected proposal and all 737 files of the repaired publication proposal still match their frozen manifests. These checks did not rewrite either dossier.

All **585 tracked source files** were compared with the exact candidate Git objects and the base. Only the two scoped ML files differ. All **236 matching cached source copies** were checked directly. The generated cached `parser.conflicts` diagnostic is the previously recorded exception; its tracked source still matches Git. The current built CLI equals the retained repaired CLI byte for byte. This establishes retained source/build association, not a fresh hermetic rebuild.

**Finding R1 — an extra wrapper defeats the scalar binding boundary (P2, blocks M1 approval)**

Location: `src/cps/optimize.ml:359–365`, particularly the immediate pattern `TLocated (loc, TLet (...))` and the generic located-term branch immediately after it.

The intended distinction is sound: a located binding supplies the source for its RHS, while an appended continuation must not automatically become a use of that source statement. The implementation applies that distinction to exactly one leading wrapper. An additional leading wrapper sets `use_origin` before the binding-specific branch is reached. The branch then restores that nonempty context for the appended body. The original scalar reference receives no producer annotation.

The following notation uses source spans A at line 10 and B at line 20, and `L` for TLocated. The two terms differ only by a duplicate of the same B wrapper:

```text
L A (let left = 0 in
  L B (let right = 0 in consume(left, right)))

L A (let left = 0 in
  L B (L B (let right = 0 in consume(left, right))))
```

The first term takes the new binding-specific branch with an empty use context. It annotates `left` with A and `right` with B. The second term enters the generic wrapper branch first and obtains `Some B`. When it reaches the inner located binding, its appended body is walked with `Some B`. The `left` reference remains raw. The subsequent substitutions remove the bindings while preserving B around that raw replacement. Codegen's nearest-origin rule therefore gives **both constants B**. A repeated annotation has not introduced a new authored use, so this is not a legitimate use-precedence choice.

This is also reachable through existing CABOL sequencing. `parser.mly:1697–1699` parses CONTINUE. `transform.ml:2271–2274` lowers it to VUnit, and `transform_stmt` at 1986–1988 wraps it in its statement location. `transform_stmts:3707–3711` and `transform_utils.ml:103–115` replace the terminal unit with the next statement, retaining the CONTINUE wrapper. Thus an ordinary sequence of this form creates the intervening wrapper chain:

```text
MOVE 0 TO COUNTER.
CONTINUE.
MOVE 0 TO TOTAL.
PERFORM UNTIL ...
```

The resulting relevant shape is `L COUNTER (let COUNTER = 0 in L CONTINUE (L TOTAL (let TOTAL = 0 in ...)))`. CONTINUE contains no read of COUNTER. With the existing PERFORM-with-rest lowering, the loop initializer is an unlocated reference, just as in the original M1 fixture. The new helper declines to preserve COUNTER through this shape. I inspected that source path; I did not compile this modified CABOL example or measure a new map tuple for it.

The retained source-step characterization produces `(A,B)` for the single-wrapper control and `(B,B)` for both the duplicate-wrapper and CONTINUE-shaped cases. Its implementation and input/output trees are retained in `trace_binding_scope.py` and `source-step-counterexamples.json`. The Python transcription is clearly labeled and pinned to the actual optimize.ml SHA256 `f3c67b9280c2d41fcba956614d4bcb3a7e70fd7fdaf8acd20f48b81b0d2ad677`.

Required repair: preserve the binding/continuation distinction through a complete leading wrapper chain. Add paired tests for the original single-wrapper control, duplicated identical wrappers, and a CONTINUE between independent scalar assignments. Keep explicit operand and statement uses authoritative. No arbitrary operand producer or public interface change is needed to state this requirement.

**Finding R2 — a located TLetCont attributes its appended continuation to the preceding statement (P2, blocks M1 approval)**

Location: `src/cps/optimize.ml:363–365,370–373`, with the concrete sequencing path in `src/cps/transform.ml:2236–2244` and `src/cps/transform_utils.ml:109–111`.

The helper's TLetCont branch correctly respects **variable scope**: parameters shadow the target only inside `cont_body`, and the outer call arguments remain eligible for substitution. That does not solve **source ownership scope**. A surrounding `TLocated (B, TLetCont (...))` is processed by the generic wrapper branch, which sets `Some B` for both the primitive/application side and the continuation body. An appended later computation is therefore treated as an authored use of statement B.

DISPLAY gives a concrete existing lowering. It constructs `TLetCont(k, [result], VUnit, TPrimApp(PTrace, [value], k))`. Sequencing replaces its continuation body's terminal VUnit with the following computation while retaining the DISPLAY location. If an earlier scalar is used only in that following computation, the DISPLAY statement is not its use or producer.

The relevant constructor example is:

```text
L A (let left = 0 in
  L B (letcont display(trace_result) = halt left in
         PTrace("trace", display)))
```

Here `halt left` represents the appended continuation; there is no authored reference location on it. The source-step result retains the scalar under B, although the available fallback producer is A. The same issue applies when the appended computation is the raw loop-initializer call from M1. This is separate from choosing an owner for a combined arithmetic fold.

The direct scope trace includes a passing TLetCont parameter-shadowing control. It also includes a passing explicit leaf-use control at a separate location. Thus the finding does not ask to ignore continuation binders or erase actual uses. It asks to distinguish a preceding statement's work from its appended continuation. A repair that only matches through multiple leading wrappers around TLet would leave this second case unresolved.

Required repair: retain scalar fallback across this continuation boundary and add a paired DISPLAY/continuation case together with an actual DISPLAY operand-use control. Preserve the existing INSPECT needle, IF use, lambda binder, continuation parameter, and alias-capture policies. The exact private mechanism is for the repair owner to choose. This review makes no source edit.

**Supported mechanism and unchanged scope rules**

The original M1 fixture is repaired for the right reason. The helper runs before the continuation optimizer can remove the later TOTAL binding. It annotates the free raw COUNTER initializer with its own producer. The generated loop's parameter order independently binds the first zero to COUNTER and the second to TOTAL. In both layouts, segment 267 now belongs to COUNTER's MOVE at zero-based 26:11; segment 269 remains at TOTAL's MOVE at 27:11. Both names remain `0`. Equal numeric value is not used to establish argument identity.

The fallback is limited to a raw scalar RHS: VInt, VInteger, VString, VByteString, VBool, or VUnit, under a nonempty filename. Already located replacements and variable aliases keep the existing substitution path. No equal-value lookup or declaration-name borrowing was introduced. The unchanged printer still names constants by their literal representation and derives ownership from occurrence provenance or structural fallback. Unlocated constants do not acquire a WS variable name merely because a declaration has the same value.

The new helper and existing substitute agree on TLet shadowing, lambda-marker binders, and TLetCont parameter scope. The lambda-marker recognizer looks through leading location wrappers on the function and parameter. It does not substitute the parameter token. `substitution_is_safe` remains the existing capture check; the new scalar replacements are closed values, and location wrappers do not change free-variable sets. I found no new capture-avoidance defect in these paths. These source observations do not turn the seven new tests into native coverage of every binder combination.

The prior UPLC repair's conservative distinct-producer rule is unchanged. `src/uplc/optimize.ml` is byte-identical to the approved base, SHA256 `64b24171065f0a2c5a430864a05e19fb4095378d17caad171f6728efb26f33ef`. A newly combined constant inherits an operand producer only when both nearest complete location records agree. Different producers, or only one available operand origin, do not justify selecting an arbitrary one. Existing enclosing expression provenance can survive. Neither R1 nor R2 is a request to change that rule.

**M2 assessment and the 516 range tuple changes**

`parser.mly:1639–1643` already constructs located ValueCond and RangeCond nodes. Their operand payloads do not contain separate spans. The candidate passes `value_or_cond.loc` to the synthetic arithmetic operands, comparison nodes, and RangeCond conjunction. It retains the available whole selection-object span, whose start is the low operand for a range. Explicit Condition clauses and the EVALUATE TRUE path remain unchanged. No dummy span is newly substituted for an available authored span.

`transform_expr.ml:1555,1660` carries those expression/condition spans into CPS. The existing comparison lowering preserves low-versus-high comparison orientation, Data unwrapping, and the short-circuit conjunction. The source diff changes metadata only in this lowering; branch construction, operators, operand order, and callback behavior are unchanged. The retained O0–O3 text identities corroborate that source assessment for the selected sources.

The actual emitted lessThanInteger operands now carry the matching range starts:

| Authored bounds | Zero-based source start | Checked occurrences |
|---|---|---:|
| 0 and 49 | 26:20 | 4 across both layouts |
| 50 and 79 | 28:20 | 4 across both layouts |
| 80 and 100 | 30:20 | 4 across both layouts |

An independent bracket/token parser bound each literal to its generated comparison, then located the common computation containing each low/high pair. For each of the three ranges in each layout, **81 changed tuples lie within that conjunction/comparison computation**, and **five belong to its surrounding conditional structure**: delay, force, application, the forced function, and ifThenElse. The latter function nodes were checked as the exact function of the application whose condition is the parsed range computation. This accounts for **486 internal + 30 surrounding = 516** range changes. Each group of 86 uses its corresponding authored range start. The remaining two of the 518 O1 changes are the COUNTER initializers.

This supports the bounded source construction and the selected output delta. It is not a claim that every structural source-map policy throughout the compiler has been independently proved.

**Paired tests and actual retained evidence**

All seven new tests were read in full, along with the four relevant existing suites. The first four tests' definitions remain byte-identical to their committed RED versions. The RED log has four assertion failures: original scalar loop, shifted/renamed/reordered loop, actual range bounds, and direct ValueCond/RangeCond lowering. The initial missing `~msg:` test-build typo and its correction remain preserved. It was not a semantic expectation change.

The first GREEN stage ran the four new tests plus 39 existing tests. The final test-only commit added three tests and has a retained 7/7 GREEN result. Thus **46 is the number of distinct final focused tests**, not a claim that this reviewer reran 46 tests together at the final head.

| Final suite | Retained result | Main evidence |
|---|---:|---|
| CPS producer seams | 7/7 | Parsed full spans; actual loop argument identity; reordered/shifted source; range operands; scalar types; explicit uses; simple shadowing |
| Constant provenance | 10/10 | UPLC constant producers, unchanged text, equal-value separation, protocol and use controls |
| UPLC provenance | 10/10 | Variable origin precedence and transparent lowering/rewrites |
| Located CPS | 13/13 | Existing representation, rewriting, evaluation/text and map-skeleton checks |
| AST origins | 6/6 | Existing expression/statement origins and binding snapshots |

All five current cached test-source copies match the exact candidate Git sources. Their actual executable sizes/hashes and the retained log hashes are recorded in `remaining-evidence-verification.json`. The executable association is evidence from retained build outputs; it is not independent recreation of the native binaries.

The new fixture test inspects the low-level printer's full spans, while the backend strips origins outside the exact source inventory before publishing a map. This explains the RED test's direct dummy span versus the frozen map review's paragraph fallback. The independent CLI-map checks use actual retained final `.uplc.map` bytes, so the two layers were not conflated.

The new tests do not exercise the R1 intervening wrapper chain or R2 appended located continuation with an earlier scalar reference. Existing nested-wrapper tests mainly check representation or erased semantics. Their GREEN results therefore do not refute these ownership findings.

The independent retained-byte verifier reproduced:

| Check | Independently checked result |
|---|---:|
| Source programs × levels × layouts | 17 × 4 × 2 |
| Exact baseline/repaired UPLC pairs | 136 |
| Raw identical UPLC bytes per side | 4,961,972 |
| Retained zero-exit CLI invocation records, exact argv/source pins checked | 272 |
| Maps checked with two agreeing decoders and unchanged position validators | 272 |
| Identical generated-coordinate sequences | 136 |
| Selected O1 changed tuples | 518 |
| Changed O1 literal/name tuples | 0 |
| Other selected sources with unchanged O1 tuple sequences | 15 |
| Author positive / wrong-owner occurrence controls reproduced | 86 / 86 |
| Additional author multiset-preserving swap cases reproduced | 4 |

All source hashes, exact output paths, optimization/layout flags, exit records, UPLC lengths/hashes, map hashes and retained emitted anchors were checked. UPLC bytes were compared directly without normalization. The differing map `file` fields correctly identify the two separate output paths; they are not executable differences.

The original **58 frozen controls retain their exact expected tuples and emitted anchors**. The eight additional frozen INSPECT controls also retain their expected tuples. These were compared directly to the previous manifests/evidence, independently of the author's `frozen58_preserved` flag. The 86 consist of 58 original + 8 INSPECT + 4 loop initializer + 12 range bound + 4 RESULT/VAL-X protocol controls. The four swaps exchange equal-valued MOVE/comparison owners while preserving the provenance multiset; each rejects both wrong owners. Hence the author's **90 negative cases** are 86 single-owner cases plus four two-owner swap cases, not 90 filesystem mutation audits.

Separately, this review's emitted-UPLC parser established **36 operation-bound positive/negative pairs**: four loop arguments, twelve range literals, eight INSPECT needle/list arguments, four ScriptInfo tag literals, and eight array MOVE/comparison occurrences. These overlap the 86; they are not 36 extra distinct semantic occurrences. It resolved the loop call's lexical binding and the self-lambda's accumulator order, identified iData arguments feeding the specific needle/list-update bindings, separated equalsInteger uses from iData producers, and identified the actual ScriptInfo tag checks. This strengthens the evidence beyond valid positions or a matching provenance multiset.

**Public interfaces and D1 correction**

Every one of the **225 tracked `src/**/*.mli` files** was compared by actual bytes with the base and candidate. All remain identical. In particular, optimize.mli still exposes `optimize_term : Cps_ast.term -> Cps_ast.term`; it does not expose the new private helper. transform_evaluate.mli and its callback/public function signature are unchanged. No source-level public API expansion is present.

The separate retained interface probe used 34 copied actual CMIs. This review checked all 34 copies against their recorded hashes and current original bytes, and checked the exact client source, argv, stdout/stderr and outcomes. The public client succeeded; the private helper client failed with the exact unbound-value diagnostic and produced no negative .cmo. The actual Optimize CMI is 11,896 bytes with SHA256 `86cc94d9064d2b175a72cc663fac806239f0669eb73a0ca805ec6380b91666ca`. This is a checked retained visibility control for that CMI. It is not an independently executed compiler check or qualification of every final installed CMI.

The successor author report correctly fixes D1. `codegen_textual.ml:438–440` makes THalt return its generated child. The surrounding TIf lowering at 361–375 introduces the delays. The printer's structural propagation then gives the relevant delay its located unit child's source. This supports the retained minimal_test explanation. The old report was not edited.

**Independent commands, evidence, and execution limits**

Evidence directory: `/private/tmp/cabol-completion-20260908/m1-m2-cps-producer-independent-evidence`.

Substantive checks used the retained `run_review.py` wrapper, which records exact argv, cwd, UTC start, elapsed time, timeout, exit, raw stdout/stderr, and their byte lengths/hashes. Commands below are the inner argv; each ran under a 60-second subprocess bound, with a shorter script alarm where specified.

```text
python3 -B .../verify_retained.py
exit 0; 4.91s; source/build/pins, all author/frozen files, 136 executable
pairs, 272 maps, exact 518 deltas, 86/86 controls and four swaps

python3 -B .../check_operations.py
exit 0; 1.23s; 36 independently operation-bound pairs and range regions

python3 -B .../trace_binding_scope.py
exit 0; 0.05s; source-step characterization: three passing controls and
three ownership mismatches (duplicate wrapper, CONTINUE, DISPLAY)

python3 -B .../check_remaining_evidence.py
first exit 1; reviewer assertion assumed an ifThenElse builtin's direct
parent was the application; actual parent is its force node
corrected exit 0; 0.38s; 52 interface files, 34 copied CMIs, 46 retained
tests, unchanged original RED tests, and all 516 range structural tuples

python3 -B .../verify_preserved_controls.py
exit 0; 0.34s; all 58 original controls and eight INSPECT controls preserved
```

The first structural-check script and its raw failure are retained as `check_remaining_evidence-first.py` and `remaining-evidence.*`. The corrected check explicitly traverses builtin → force → application and requires that application's condition to be the exact parsed range computation. No candidate tuple or expected source was changed. An exploratory search also named a nonexistent `test/cps/test_shrink.ml`; that read failure is retained and was not counted as validation.

Key result files are `verification.json`, `source-interface-build-association.json`, `verified-author-inventory.json`, `independent-pairs.json`, `independent-O1-deltas.json`, `independent-author-control-checks.json`, `independent-swap-checks.json`, `operation-controls.json`, `source-step-counterexamples.json`, `remaining-evidence-verification.json`, and `frozen-controls-preserved.json`. Numbered source excerpts and complete source/test reads are retained alongside them.

`scope_probe.ml` and `NATIVE-SLOT-REQUEST.json` contain the prepared native check and complete compile/run argv. They were not executed. The proposed smallest compile is a bounded `ocamlfind ocamlopt` invocation linking the current common/validation/CPS archives, with its outputs only in the reviewer evidence directory, followed by the probe and the prebuilt seven-test suite. It needs a controller-scheduled native slot. This is a scheduling limit from the explicit review work order, not a request for source-repair permission.

No broad Dune/lane/install/full40 gate, 169-program regeneration, map/golden update, evaluator run, performance measurement, final installed-interface gate, whole-candidate qualification, or PREP_CEK claim is made. Source and retained proof limits remain explicit. In particular, the Python trace is not a substitute for a later native failing regression test.

**Controller handoff**

Keep this exact source candidate unapproved as a complete M1 repair. Preserve the source and all frozen dossiers. The user has already authorized ordinary repair/integration after independent review; no new permission question is needed. Route a bounded successor repair for R1 and R2, add the failing and positive controls, and schedule the smallest native checks. Preserve the supported M2 change, the original 58 and eight INSPECT controls, exact executable identities, public signatures, and conservative distinct-producer folding.

Review that successor source and its exact evidence before using it to generate a successor publication proposal. The current 17-source matrix proves its stated selected identities; it does not qualify all 169 programs or accept either earlier map proposal. This detailed standalone report is separate from the final conversational output.

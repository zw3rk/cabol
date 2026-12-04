**Independent authored-use construction correctness review — 2026-09-08**

**Disposition: REQUEST CHANGES for exact candidate `c57bd861ccaa00cc141bd82b54fd371bbcb675a7`. Source approval is withheld.** The candidate repairs all 18 previously reported O1 tuples for the dynamic array write and Hydra PHASE replacement. It preserves the original selected M1/M2 controls. However, its construction walk can revisit an already-sequenced child statement list and turn its appended loop initializer into an explicit use of the preceding MOVE. The distinction between authored work and appended work is therefore still incomplete at the actual transform boundary.

The new finding below is established by reviewed source construction, a separately labeled Python source-step characterization, and the requested controller-run real-source CLI controls. Those six native CLI results arrived while the first report draft was being sealed. Independent operation analysis confirms **three new wrong O1 tuples**: one nested-IF COUNTER initializer and both terminal-loop initializers. The unchanged original source supplies the positive control. All three UPLC pairs remain byte-identical. This reviewer did not execute the native commands. The first pre-result draft is preserved separately; its pending-control language is superseded by this report.

The late author seal also records **7,486 O3 tuple changes** on the selected original sources. I independently recomputed that census and checked its 13 source-owner classes and retained shrinker mechanism probe. I have not established correct ownership for every actual O3 computation. Zero O1 changes must not be represented as all-level map identity or complete source approval.

This reviewer performed no source/test edit, build, compiler invocation, native test execution, evaluator invocation, additional-agent dispatch, commit, push, publication, or artifact acceptance. The requested native controls were run externally under controller scheduling and their results were checked read-only. All reviewer writes are in the requested temporary report/evidence paths. All169 publication maps, current40 qualification, installed-interface qualification, Wave 6, and PREP_CEK remain later gates.

**Exact pin, instructions, and scope**

Worktree: `/Users/angerman/Projects/zw3rk/cabol-scalar-authored-use-repair-20260908`.

Base: `6cd19287b129c914e7eacad9727b1698ebfcabbe`, tree `c36f4e3de049dc9a25b5654c09cb75dfe5c63b84`.

Candidate: `c57bd861ccaa00cc141bd82b54fd371bbcb675a7`, tree `4dcad460607ffd5e0d5ca3b4b9fbcb9249a879b0`.

Exact unmodified `git diff --no-ext-diff BASE..CANDIDATE` SHA256:

`a8129dd19398173480fa53e5ff281c1d9ed0acd1f93964e2edc83c0e45618cb6`.

The two commits are `6a3939822a57bd950e77b67da8748978e5e5da14` (actual-source RED regressions) and `c57bd861ccaa00cc141bd82b54fd371bbcb675a7` (construction repair). The exact delta changes three files: `src/cps/transform.ml`, `test/backend/test_cps_producer_seams.ml`, and `test/backend/dune`; 84 insertions and two deletions. The working tree was clean at entry and remained at the frozen candidate during review.

Applicable supplied global rules and root AGENTS.md/CLAUDE.md were read. AGENTS.md resolves to CLAUDE.md. Ancestor/scoped searches found no applicable CONTEXT.md; a repository search found no CONTEXT.md. A root Makefile already exists. The direct Astra-only, no-additional-agents instruction superseded older provider/delegation rules. The direct scope restriction excluded whole-programme historical documents and giant old logs. Review covered shared CPS construction/optimization, the actual CLI/backend/codegen/printer path needed to interpret its evidence, complete relevant interfaces, paired local tests, and the selected retained evidence.

Reviewer evidence directory:

`/private/tmp/cabol-completion-20260908/m1-authored-use-construction-independent-evidence`.

`initial-pins.json`, `exact.diff`, `reviewed-source-pins.json`, and the copied `source/` inputs retain the source association. The candidate transform.ml SHA256 is `c33a2ed5eebba43b924dfee19f6b20604adbaaf9102ada679b5c04c2dbb43377`.

Both full preceding independent reports are preserved unchanged:

| Report | SHA256 |
|---|---|
| M1-M2-CPS-PRODUCER-INDEPENDENT-ASTRA-REVIEW.md | `2309fd552a37f8b557bb137a9afedc27a1cbae7745aee6208e588969bfbc0e8a` |
| M1-CONTINUATION-DELTA-INDEPENDENT-ASTRA-REVIEW.md | `b0bdb381ee49b40f5f399e54fd10b7cb0e47987ac9b15892ce77cfbeba26bc09` |

**Blocking finding R4 — an enclosing statement reclassifies an already-appended child suffix (P2)**

Primary locations: `src/cps/transform.ml:1999–2001` and `2009`. Related paths: `2023`, `2040–2046`, `3602`, `3736–3745`; `src/cps/transform_perform.ml:254–262`, `439–441`, `490`; and `src/cps/optimize.ml:381–382`.

The new pass runs after `transform_stmt_body ctx stmt` has finished. For a simple statement, this is before its caller appends the next statement. For an IF, however, `transform_stmt_body` first calls `transform_stmts` for its branches. Those child lists have already been sequenced when the outer IF's `uses` walk starts. The walk recurses through their TLocated wrappers and carries the nearest child statement location into every TLet body. It does not retain the child construction/append boundary.

An actual producer path that exposes the problem is the original loop fixture's statement list placed inside an IF:

```text
IF LIMIT-VALUE > 0
    MOVE 0 TO COUNTER
    MOVE 0 TO TOTAL
    PERFORM UNTIL COUNTER > LIMIT-VALUE
        ADD 1 TO COUNTER
        ADD COUNTER TO TOTAL
    END-PERFORM
    ACCEPT
END-IF.
```

`transform_perform_until` obtains the initial COUNTER and TOTAL arguments through `make_accumulator_init`. For these working-storage variables, it returns raw identifier references. They are compiler-generated accumulator threading, with no separate authored initializer operand span. The parameterized loop body binds its own COUNTER/TOTAL parameters; those binders do not bind the initial call outside the loop definition.

Inside the IF branch, the nonterminal PERFORM path calls `transform_perform_stmt_with_rest` directly. The branch sequence therefore has the same relevant shape as the passing original M1 case: MOVE COUNTER's located binding encloses MOVE TOTAL's located binding, whose appended body contains the loop definition and raw initial call. Before the enclosing IF's pass, scalar producer fallback can keep the first zero with MOVE COUNTER and the second with MOVE TOTAL.

The enclosing IF then traverses that already-sequenced branch. It enters the MOVE TOTAL wrapper and reaches the raw COUNTER initializer through `uses loc body`. It adds an explicit MOVE TOTAL location to COUNTER. `scalar_substitution_uses` subsequently honors that explicit leaf location, and substitution preserves it. MOVE TOTAL does not read COUNTER; its source location cannot be the authored owner of that initializer. The source pass has recreated the same class of wrong-owner error that M1 was intended to remove, at a nested construction boundary.

This finding does not depend on a generated variable spelling, numeric equality, a fixture coordinate, or a new interpretation of TLetCont. It follows from the actual order of branch construction, sequence splicing, raw accumulator construction, and the unconditional traversal of the resulting TLet bodies. Renaming the two accumulators leaves the reasoning unchanged.

`trace_construction.py` transcribes the relevant construction and append operations. It records:

| Construction path | Explicit origin newly attached to first / second initializer |
|---|---|
| Original top-level PERFORM with following ACCEPT | none / none; distinct producer fallback remains available |
| Same sequence inside enclosing IF | second MOVE / second MOVE |
| PERFORM as final statement | PERFORM / PERFORM |

The final-PERFORM result exposes a second producer-boundary regression, now also confirmed in actual CLI output. `transform_stmts` sends a singleton through `transform_stmt`, while a PERFORM with a suffix takes the special direct path. The new walk therefore pins the same implicit initial arguments differently when the following ACCEPT is removed. The actual paired control shows both 6cd initializers at their separate MOVE producers and both c57 initializers at PERFORM. These are implicit accumulator arguments, with the same source producers and executable call as the passing original source. Removing the following ACCEPT must not manufacture an authored initializer operand. The enclosing-IF case also selects a second MOVE that has no COUNTER use at all.

The characterization is **not execution of Transform, the parser, OCaml optimization, or the CLI**. It is tied to exact source hashes and checks the construction shape, raw/explicit alias handling, wrapped lambda binders, internal continuation use, and nearest real location through a dummy wrapper. Location erasure is unchanged in its structural controls. It does not qualify all constructors or optimizer levels.

Three real source files are prepared in reviewer evidence: `original.cabol`, `terminal-loop.cabol`, and `nested-if.cabol`. They were derived from the existing loop source without changing the repository. The source inputs and their hashes are in `nested-source-inputs.json`. They were parsed and compiled by the requested controller-run CLI control. No repository source or test was changed.

The smallest requested independent CLI control is:

```text
python3 -B /private/tmp/cabol-completion-20260908/m1-authored-use-construction-independent-evidence/run_nested_source_control.py
```

The controller-only script performs six sequential invocations: those three sources against retained 6cd and c57 binaries, O1 compact, each wrapped in `timeout --kill-after=5s 30s`. It uses no Dune build and writes only review evidence. Compiler exits are recorded separately from ownership assessment. `NATIVE-SLOT-REQUEST.json` records the exact request. It was sent asynchronously to the user/controller. All six requested result records arrived during final report sealing; each compiler exited 0. The exact argv, binary hashes, input/output/map hashes, cwd, stdout and stderr were independently verified. The native scheduling restriction is the direct work-order restriction, not an inferred skill permission requirement. No new source-repair approval is requested.

The independent parser resolved each actual call into the fixed-point closure and its COUNTER/TOTAL parameter order, then checked each argument occurrence against its own MOVE source span. The results are:

| Source case | Parameter / segment | 6cd owner, zero-based | c57 owner, zero-based | Outcome |
|---|---|---|---|---|
| Original | COUNTER / 267 | MOVE 26:11 | MOVE 26:11 | positive control passes |
| Original | TOTAL / 269 | MOVE 27:11 | MOVE 27:11 | positive control passes |
| Terminal loop | COUNTER / 267 | MOVE 26:11 | PERFORM 30:11 | regression |
| Terminal loop | TOTAL / 269 | MOVE 27:11 | PERFORM 30:11 | regression |
| Nested IF | COUNTER / 320 | MOVE 27:11 | TOTAL MOVE 28:11 | regression |
| Nested IF | TOTAL / 322 | MOVE 28:11 | MOVE 28:11 | positive control passes |

The terminal arguments are at generated offsets 1862 and 1878; nested COUNTER is at 2140 and nested TOTAL at 2156, all compact line 0. Names remain `0`. The original has zero tuple changes, terminal-loop exactly two, and nested-if exactly one. These three literal changes account for every decoded map delta in the new controls; no surrounding structural tuple changes occur in these cases. Actual baseline and candidate executable bytes match within all three pairs, and all six maps pass source/generated-position checks. These are additional reviewer-designed real-source cases, separate from the author’s 160-pair matrix.

`check_nested_results.py` ran read-only, exit 0, and preserved the six operation-bound positive/negative results and complete deltas in `nested-operation-results.json`. This upgrades the initially source-only finding to an actual source-to-CLI regression with a matched positive control; it does not relabel the Python characterization as native CPS execution.

Required successor behavior: preserve the construction/append distinction when processing nested child statement lists, and define the implicit loop-initializer policy consistently across the terminal and with-rest paths. Add failing/correct real-source and producer-boundary controls for these cases. Keep the successful array/Hydra repair, raw alias policy, nearest explicit spans, and existing binder/capture rules. Do not infer another general continuation rule from constructor shape alone.

**What the exact successor fixes**

The delta does not change optimize.ml. It composes with 6cd's wrapper-chain/dummy-location fixes and its outside-versus-local context handling. The only production change is the local `uses` walk inside `transform_stmt`.

For the dynamic array MOVE, `transform_stmt_body` passes the destination index to `ListUpdate.update_at_dynamic_index`. The initial PIData continuation contains the later PSub conversion from one-based indexing, which is still work of that MOVE. The new construction walk reaches that operand before a later IF is appended and gives it the MOVE location. This survives the optimizer's continuation split.

For Hydra, `replacement_for` selects WS-NEW-PHASE for PHASE; `lift_all` chains the eight field computations. Internal TLet/TLetCont work precedes the PHASE iData operation. Pinning that actual variable operand at construction retains the datum ASSERT location instead of the preceding IF's inherited fallback.

The independent operation check parsed actual retained UPLC in both layouts. It distinguished array write and read by resolving the index-result binder into the applied function and inspecting the bound updater's mkCons/iData-99 computation. It did not select the write by generated-name prefix or occurrence order. For Hydra it resolved the mkCons chain into the eight-field constrData list and identified PHASE as field 5 from the source declaration. It checked the actual iData argument in both inlined datum constructions.

| Operation, in each layout | Literal segment | 6cd owner, zero-based | c57 owner, zero-based | Associated application/builtin segments |
|---|---:|---|---|---|
| Dynamic MOVE index | 492 | declaration 14:10 | MOVE 33:11 | 489, 490 |
| First Hydra PHASE replacement | 1532 | preceding IF 217:11 | datum ASSERT 222:11 | 1529, 1530 |
| Second Hydra PHASE replacement | 4348 | preceding IF 217:11 | datum ASSERT 222:11 | 4345, 4346 |

All six literal occurrences and twelve structural occurrences are repaired. These account for **every one of the 18 selected O1 tuple changes from 6cd to c57**. The independent comparison found no additional selected O1 delta against 6cd. Both array IF read-index controls remain at their explicit read span, 34:14. This distinguishes the equal-valued read and write.

The same data-flow walk checked twelve variable operands across both layouts: VERSION, DIGEST, and DEADLINE in each of the two constructed Hydra datums. Their actual fields, lexical bindings to unwrap/add computations, and ASSERT owners were checked. Thus the alias evidence includes the computed deadline; it does not mistake five unwrapped aliases for all six variable replacement operands in one layout.

`operation-controls.json` retains each operation, actual binder/data-flow association, positive owner, old wrong owner, exact structural segments, twelve alias operands, and eighteen independently checked passing read/M1/M2 operation controls.

**Bindings, aliases, locations, and freshness**

The construction walk changes only location wrappers. It leaves TLet names, continuation names and parameter lists, lambda parameter tokens, primitive operators, operand order, and values unchanged. It does not call fresh_var/fresh_cont, change local overrides, or consume the shared name supply. The existing compiler-state lock and scoped `with_stmt_loc` restoration remain unchanged.

The lambda marker is recognized through leading TLocated wrappers on the function. Its parameter term is retained verbatim. Uses inside its body are annotated, but the parameter token is not treated as a reference. TLet and TLetCont binders are strings, so their tokens are not traversed. Annotation of a bound reference does not change lexical scope. The actual optimizer still respects TLet shadowing only in its body, continuation-parameter shadowing only in cont_body, and lambda shadowing in the lambda body. `substitution_is_safe` and its capture check are unchanged. The existing native scope probe and local tests cover the retained binder/capture controls; they are not a proof of every possible binder combination.

A raw `TLet(name, TVar alias, body)` RHS is deliberately left raw. Wrapping it at the alias statement would put that earlier statement inside later explicit uses during substitution. The retained intermediate alias attempt demonstrates this failure. Existing explicit RHS wrappers are retained: the walk does not erase a genuine earlier origin to force a new use owner. This matches the existing test/policy for already located replacements. The scalar helper remains limited to raw scalar RHS values with a real source filename; variable aliases and already located replacements retain their established substitution route.

Within a walk, a nonempty nested filename replaces the inherited origin. A dummy wrapper preserves the available real origin; it is not removed. The eventual variable leaf is pinned with that real origin when available. No filename, source line, numeric value, declaration name, or fixture identity is used to choose ownership in the implementation. The defect in R4 is the lifetime of that location context across already-sequenced child work, not a new lexical capture or freshness defect.

The actual CLI calls `Transform.transform_program_with_locations`, then `Backend.Compile.compile_from_cps`. The backend optimizes CPS once, generates UPLC, applies UPLC optimization, and prints the map. `Codegen_textual.generate_term_with_origin` uses the nearest nested CPS location for constants and variables. UPLC substitution preserves constant producers and variable-use locations under the existing policy. The backend filters origins against exact source inventory filenames before publishing map bytes. The independent CLI checks therefore examine actual final map output; the local test's separately regenerated full-span mappings are not confused with published backend filtering.

**Composition with the supported M1/M2 controls**

The original M1 loop's two equal zeros were independently associated with the actual fixed-point lambda parameter order, rather than with equal literal text alone. The COUNTER argument remains at its MOVE, zero-based 26:11, and TOTAL at 27:11, in compact and pretty output. Both reject the other producer. This positive control explains why the new enclosing-IF counterexample is a missing boundary case, rather than a claim that the retained original fixture now fails.

The M2 transform_evaluate.ml and its complete interface are unchanged from 677 and 6cd. ValueCond/RangeCond use their authored selection-object loc for synthetic comparisons; explicit Condition clauses retain their existing condition/operand spans. transform_expr carries those spans into CPS. This candidate does not change comparison orientation, range bounds, short-circuiting, or branch construction. Independent operation parsing checked the six actual range comparison bounds in both layouts. The earlier full M2 adjudication is preserved and is not relabeled as a new native run.

All 86 prior owner/wrong-owner expectations and emitted anchors are unchanged from the checked 6cd dossier. Their retained association preserves the original 58 controls, eight INSPECT controls, four M1 loop controls, twelve M2 range controls, and four protocol controls. Four in-memory equal-value swaps preserve the owner multiset but fail the occurrence-specific expectations. No map file was mutated for those negatives.

The three actual CONTINUE/DISPLAY source variants were independently regenerated as text and compared with the retained sources. For O1–O3 and both layouts, the emitted call's arguments were bound to its actual fixed-point closure parameters, including the flattened O2/O3 application. All **36** initializer positive/wrong-owner pairs pass. DISPLAY COUNTER's actual PTrace operand is checked by the local test at optimized CPS; the existing later optimizer removes its unused trace, so final UPLC is not claimed to preserve a trace operation.

**Retained native and executable evidence**

The actual-source RED on 6cd reports twelve passing existing tests and two new failures, exit 1. The dynamic index expected the complete MOVE span but got the declaration span. Hydra expected the complete datum ASSERT span but got the preceding IF span. The intermediate alias-specific native assertion separately fails with the wrong variable owner. These are retained native results, not Python simulations.

Final sequential retained GREEN:

| Suite | Result |
|---|---:|
| CPS producer seams | 14/14 |
| Constant provenance | 10/10 |
| UPLC provenance | 10/10 |
| Located CPS | 13/13 |
| AST origins | 6/6 |
| Total | **53/53** |

The new two fixture tests compile actual parsed sources through the producer/backend seam in both layouts at the default O1. Their expected complete spans come from AST statements. The new Dune dependencies provide those exact source inputs. The native test's fixed-fixture array selector requires both conversions before selecting the second; the independent CLI operation proof resolves their data flow instead. The Hydra test's alias count was corrected from five to six after all actual span assertions passed; independent field analysis confirms three variable replacements in each of two datums. This correction does not adopt a wrong owner.

Recorded focused build example:

```text
timeout --kill-after=30s 900s dune build -j1 test/backend/test_cps_producer_seams.exe
```

Exit 0. Final test runners use `timeout --kill-after=30s 120s <actual-test.exe> -runner sequential`, with their recorded test-directory cwd; all five exit 0. The exact argv, cwd, test source/build association, stdout/stderr and hashes remain in `green4-*`, the sealed `final-test-inputs.json`, and reviewer `retained-native-interface.json`. These commands were checked as retained records, not re-executed.

The unchanged 3,477-byte independent scope probe was linked against the retained candidate libraries and reports all eight ownership cases plus the lambda/capture controls passing. It prints ownership outcomes and asserts erased semantics; its exit 0 is not itself an ownership assertion. The native OUnit RED supplies the nonzero failing result. The c57 production construction change is exercised by the actual parsed-source tests, not by this constructor probe alone.

The independent byte audit checked **136 original pairs** (17 sources × O0–O3 × two layouts) and **24 actual variant pairs**, for **160 byte-identical UPLC pairs** and 320 retained successful final CLI invocations. Both map decoders agreed on all 320 maps, and original/generated position checks passed. Generated coordinate sequences match in all 160 pairs. Raw UPLC bytes were compared directly; no artifact normalization was used.

| Retained executable | Bytes | SHA256 |
|---|---:|---|
| 677 baseline | 15,404,376 | `a0b3bf0461fa433553fbd61ada98b2c8d7830954c0d2fe0d7722b6e1076a436a` |
| 6cd baseline | 15,404,616 | `9c411357c7f58ad0e8a4563d377c2cb4b95ba1742b2ff17d47a4a30a3db3d228` |
| c57 candidate | 15,405,112 | `e904af93a17d8552f4d8d042088db5233f540cc90117a1bf8ec6042c5ab27226` |

The retained candidate executable matches the actual worktree build bytes. The 6cd executable matches the preserved preceding independent dossier. Source and cached-input association was checked; this is not a fresh hermetic rebuild or a proof of every eventual installed artifact.

**O3 census and its unresolved operation-ownership limit**

The original selected sources have zero decoded tuple changes at O0, O1, and O2 versus 677. O3 has 7,486 changes, all with unchanged generated positions and names. The independent token parser classifies them as 2,492 application nodes, 3,046 atoms, 1,872 other parenthesized nodes, and 76 constants across both layouts.

| Source computation class | Changed tuples, both layouts |
|---|---:|
| Dynamic array MOVE | 110 |
| INSPECT NUMS tally | 222 |
| NFT input INSPECT | 124 |
| NFT minted-value INSPECT | 172 |
| AMM output count CALL | 824 |
| AMM first output-value sum CALL | 1,616 |
| AMM second output-value sum CALL | 1,680 |
| AMM mint-value CALL | 1,048 |
| Hydra output count CALL | 434 |
| Hydra tx-valid-to before deadline COMPUTE | 148 |
| Hydra tx-valid-to before deadline comparison | 152 |
| Hydra tx-valid-from before deadline comparison | 132 |
| Vesting value-paid-to-pubkey CALL | 824 |

The class census records changes from later IF/COMPUTE source positions to preceding MOVE/INSPECT/CALL positions. These physical source lines and exact tuple counts were checked against the actual maps. Classification by source-owner pair is an inventory, not proof that every changed node is part of the claimed producer computation. Some classes span duplicated inlined computations and surrounding structural nodes, so a common ancestor or a matching source line alone is insufficient.

The unchanged O3 shrinker provides a supported mechanism: its identity-continuation rule looks through wrappers on the result and reapplies those wrappers with `inherit_locations`; its single-use let rule then substitutes the located produced computation. Construction can now locate an identity-result reference which was previously raw. The retained native `shrink_probe` verifies that difference and that a more precise explicit literal remains authoritative, with erased semantics equal. I checked its source, exact bounded compile/run records, output, and sealed hashes. It is a three-case constructor mechanism probe, not an operation-level adjudication of all 13 real source classes.

`O3-independent-census.json` therefore explicitly sets `full_O3_operation_ownership_adjudicated` to false. This review does not accept the 7,486 tuples, infer correctness from byte identity, or recommend a speculative function-position/helper relocation. The source remains unapproved for R4 independently of this additional proof limit. Any successor approval must account for its final O3 source-to-computation regions with actual paired controls.

**Failed intermediate attempt and evidence integrity**

The alias-pinning intermediate patch, binary, full retained output matrix, maps, owner controls, and raw failures are preserved under `intermediate-alias-*`. I independently decoded its O1 maps against its baseline and reproduced exactly **260** changed tuples across sixteen files. They occur in array assignment, INSPECT, SEARCH/SEARCH ALL, the loop fixture, NFT, AMM and Hydra. This failed attempt is not counted as final-source validation.

The dossier also preserves stale copied-binary runs, the first variant harness's name collision/application-shape error, the incorrect five-alias count, the first array read/write selection error, and the initial all-level map-identity assumption that failed at O3. The final-source claims use the corrected, pinned records. No failing owner expectation was changed to a known wrong program result in the reviewed final tests.

The reviewer initially copied **4,765 files / 137,296,087 bytes** at 07:08:08 UTC, recording `author-snapshot-inventory.json`. The later author seal was checked at 07:20:15 UTC: **4,785 manifest entries / 139,298,547 bytes**. Twenty entries were added; none of the initial copied entries changed. Every listed file size/hash matched the actual author bytes and the retained copy. The author MANIFEST.json SHA256 is `f3e7e88896dcd7289936868ee8568667d1825cf376a15074ac1840dfae4cfcb8`. Its status explicitly leaves O3 source-aware adjudication pending. The author report SHA256 is `ef6c8d5ae4158649122240f5c8291895f32a4a8aaef608b44f74728e362c1206`.

The full prior reports, intermediate attempts, source inputs, native outputs, and final author report are preserved, rather than replaced by this summary. `author-seal-verification.json` records the seal check and late additions.

**Complete interfaces and actual compiled visibility**

The exact delta changes no MLI. The complete 69 interfaces in the relevant common/parser/CPS/backend/UPLC scope were compared byte-for-byte between 677, 6cd, current Git objects, and current source. More broadly, Git contains 225 tracked source interfaces and reports no interface change from 677 to c57. This does not claim an implementation review of unrelated frontend interfaces.

The full Optimize.mli retains the existing compatibility interface, including the complete SSet signature and existing optimization/substitution/shrinking entry points. `scalar_substitution_uses` remains absent. Transform.mli still exposes only `transform_program` and `transform_program_with_locations`. The new `uses` and `is_lambda` functions are lexical locals inside the unexported statement transform. No extra public helper, module, or signature is introduced; no helper relocation is needed to establish this fact.

All 34 copied actual common/CPS CMIs match their recorded source bytes and hashes. The public client referencing Optimize.optimize_term and Transform.transform_program compiles, exit 0. The negative client referencing Optimize.scalar_substitution_uses fails, exit 2, with the exact unbound-value diagnostic and no negative.cmo. Both use `timeout --kill-after=5s 60s ocamlc -I inputs -c <client>.ml` in the sealed interface directory.

| Actual CMI | Bytes | SHA256 |
|---|---:|---|
| Cabol_cps__Optimize | 11,896 | `86cc94d9064d2b175a72cc663fac806239f0669eb73a0ca805ec6380b91666ca` |
| Cabol_cps__Transform | 1,163 | `8c149e0c274bd5422eb0dfe771e49e797a9dcd48407353d6e56e1f2ad7f25a5e` |

These are checked retained compiled-visibility controls for the actual CMIs. They are not a reviewer-executed compiler check or final installed-interface qualification. The conservative distinct-producer constant-folding code in UPLC remains unchanged; no arbitrary single producer is selected for a fold with distinct operand origins.

**Reviewer commands and proof limits**

The following read/Python commands ran successfully, exit 0, with no compiler/native subprocess in them:

```text
python3 -B /private/tmp/cabol-completion-20260908/m1-authored-use-construction-independent-evidence/verify_retained.py
python3 -B /private/tmp/cabol-completion-20260908/m1-authored-use-construction-independent-evidence/check_operations.py
python3 -B /private/tmp/cabol-completion-20260908/m1-authored-use-construction-independent-evidence/check_remaining.py
python3 -B /private/tmp/cabol-completion-20260908/m1-authored-use-construction-independent-evidence/trace_construction.py
python3 -B /private/tmp/cabol-completion-20260908/m1-authored-use-construction-independent-evidence/check_o3_census.py
python3 -B /private/tmp/cabol-completion-20260908/m1-authored-use-construction-independent-evidence/prepare_nested_controls.py
python3 -B /private/tmp/cabol-completion-20260908/m1-authored-use-construction-independent-evidence/check_nested_results.py
```

The first operation-check draft wrongly assumed an unwrapped alias retained only the source identifier plus one unique suffix. It failed, exit 1. Actual lexical binding inspection showed the generated unwrap aliases. The preserved first draft remains `check_operations-first.py`; the corrected check resolves each field operand's lexical producer and does not infer identity from that spelling. No expected owner was changed.

Routine Git pin/status/diff checks, source reads, snapshot copies, complete-interface byte comparisons, and manifest verification also succeeded. `verification.json`, `operation-controls.json`, `remaining-evidence.json`, `construction-boundary-trace.json`, `nested-operation-results.json`, `O3-independent-census.json`, and `retained-native-interface.json` contain the detailed outcomes.

No broad Dune/native/compiler/full40 run, 169-program generation, final publication audit, golden/map update, evaluator test, performance claim, or whole-CPS proof is made. The author-held native-slot rule was honored. The requested six-call source control is complete and its actual loop arguments were independently adjudicated. The smallest next useful check is a paired real-source/producer-boundary regression for the successor repair using these now-confirmed failing cases. Full O3 ownership remains a separate unresolved requirement for source approval. The completed bounded review therefore requests changes and preserves the supported existing repairs without accepting the source or any publication artifacts.

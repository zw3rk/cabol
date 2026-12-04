**REJECT — two P2 corrections remain in the finite pattern package.**

Reviewed immutable range `b24c01116aa9a092bb09058865fed2928bbad1d1..9fccae6483cbb67de7beb812e0484599805c3422`: twelve commits, 32 files, all under `test/family/host_evidence/h1_contract/`. The worktree remained clean. The accepted identity/support-unit prerequisites remain sound; this review does not revoke them.

1. **P2 — The certificate falsely labels explicitly annotated declarations as `Unannotated`.**

   [pattern_certificate.py:29](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/pattern_certificate.py:29) assigns this variant to every source declaration. [pattern_semantics.py:30](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/pattern_semantics.py:30) independently requires the same constant, rather than checking the declaration's actual source annotation. The witness declarations do not retain an annotation association.

   Two exact fresh-compiler examples:

   | Declaration | Actual source annotation node | Span |
   |---|---|---|
   | `let local : a = x` in `pattern_additions.ml` | `structure/5/binding/0/rhs/body/binding/0/constraint/type`, `Ptyp_constr` | `[282,283,false]` |
   | `let outside : a = 1` in `pattern_scope_leaks.ml` | `structure/10/binding/0/constraint/type`, `Ptyp_constr` | `[448,449,false]` |

   Both current certificates return `Accepted` with `declared_type={"kind":"Unannotated"}`. Changing only that semantic fact to the existing `Annotation` variant pointing to the real type node, and recomputing dependent identities, passes strict decoding but returns `PATTERN_DECLARATION_IDENTITY`. These are explicit source annotations, not inferred types. Retaining their nodes and references elsewhere does not make the declaration's `Unannotated` assertion true. Direct annotated pattern binders such as `(x : a)` require the same audit.

   **Correction:** freeze each applicable declaration-to-annotation association from the actual parsed source, construct its existing typed representation, and check it independently. Keep `Unannotated` for declarations that are actually unannotated. Add paired controls for genuine annotations, genuine unannotated declarations, a real wrong annotation target, and an annotated declaration falsely changed to `Unannotated`. Do not infer a component binder's type by assigning an enclosing composite pattern's whole annotation to it.

   Reproduction: `annotation_check.py` in the review directory, run through `subprocess.run(..., timeout=25)`, exit 0. `annotation-results.json` records both accepted false claims and both exact semantic rejections after schema-valid correction; the two submitted corrected certificates are retained.

2. **P2 — The required compiler-derived constructor inventory gate is missing.**

   [test_pattern_contract.py:35](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/test_pattern_contract.py:35) compares coverage only with the hand-maintained `source_schema.CONSTRUCTORS` tuple. Neither this test nor preparation derives `pattern_desc` from the pinned `parsetree.mli`. The existing iterator check proves coverage of nodes present in a selected fixture; it cannot establish that the fixture collection covers every constructor in the installed compiler.

   Frozen design §5.2 explicitly requires deriving and comparing the exact constructor set from that pinned interface. My separate compiler-libs parser confirms that the present set is correct: all 19 constructors are covered. Thus this is a missing durable acceptance check, **not a finding that a current constructor is absent**.

   **Correction:** parse the already pinned `parsetree.mli`, select the actual `pattern_desc` declaration, and compare its constructor names with both the admitted schema set and the enrolled fixture/blocker set. Add a paired omission/substitution control that fails this exact comparison. Do not replace it with a cardinality check or another copied name list.

The following package facts were independently confirmed:

- The same 22-table certificate is retained. All ten frozen certificates pass with fresh controls.
- A separately written compiler-libs probe agrees on all 39 predefined entries and their descriptor facts: 19 types, seven ordinary constructors and 13 exceptions. UIDs, predefined identifiers, exact unlocated positions and source-free origins are preserved. All 33 toolchain/direct/support file pins verify, including the absolute compiler archive and runtime used by preparation.
- The four successful pattern sources contain exactly 127 pattern nodes, 96 source declarations and 100 selected uses. Using the compiler's `pat_bound_idents_full` plus explicit effect/existential handling independently reproduces all 74 logical compiler binding groups. The separate shadow control adds ten patterns, nine source declarations, ten uses and five compiler groups.
- Independent typed observations agree on 60 type/constructor identity records and 48 selected value/module binding associations. The shadowing control actually selects `<predef:Some>` while name lookup selects `Predefined_shadow.3`; the implementation preserves the typed selection.
- `List.(::)` remains imported `Stdlib__List` UID item 2, parent item 0, with compiler-reported `list.mli` span `[1965,1987,false]`. The bare constructor remains predefined. Source imports/support units remain exactly 7/7. The no-standard-library control has only its self unit in both import inventories.
- Extension and incompatible-or-pattern refusals are retained separately from successful typed controls and absence certificates. Effect extensions remain distinct from predefined exceptions. Unpack's module identity remains distinct from the surrounding value alias.
- Fourteen additional coherent certificate mutations all pass strict decoding and reject at their exact semantic diagnostics. They cover omitted unused catalogue declarations, false imported UID/parent/location, false predefined parent UID/role/type, omitted guard reference, changed scope parent/open view, and a source-to-predefined target swap with a matching terminal proof. Candidate bytes and observations remain unchanged.
- The three focused commands collect 80 distinct fully qualified test IDs; there are no duplicated test instances in that count. The submitted bundle's 1,397 manifest entries and all 32 candidate file hashes verify. Its 192 raw command records are retained. The first two submitted test batches have session-summary evidence only; this review retains fresh complete logs for all three batches.

Verification from `test/family/host_evidence/h1_contract`, each test invocation supervised with `subprocess.run(..., timeout=45)`:

| Command | Result |
|---|---|
| `python3 -B -m unittest -v test_predefined_controls test_pattern_identity_controls test_pattern_contract test_pattern_mutations` | 23 passed, 14.469s |
| `python3 -B -m unittest -v test_source_observations test_source_semantics test_source_packages test_stage2_authority test_source_schema test_compilation_inputs` | 34 passed, 35.262s |
| `python3 -B -m unittest -v test_stage2_controls test_compiler_environments` | 23 passed, 2.851s |
| `python3 -B <review-directory>/review_checks.py` | Exit 0 under 45s; independent catalogue, inventory, identities and 14 mutations |
| `python3 -B <review-directory>/selected_bindings.py` | Exit 0 under 10s; 48 selected associations |
| `python3 -B <review-directory>/annotation_check.py` | Exit 0 under 25s; reproduces finding 1 |
| `git diff --check b24c01116aa9a092bb09058865fed2928bbad1d1..HEAD` | Exit 0 |
| Final `git status --short` | Empty |

Every compiler/probe subprocess used a 10-second limit. Two initial reviewer-probe attempts failed because my helper used nonexistent `Path.unique_name`, then expected an incorrect printed prefix for implementation UIDs. Those reviewer errors were corrected; their diagnostics remain separate from package test results.

Review evidence: `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/h1-9fcc-independent-review-mcl2l6wq`.

Final HEAD: `9fccae6483cbb67de7beb812e0484599805c3422`  
Final tree: `a3ffd7f538f2d9b8e5d032c0545fc3a4719e027e`  
Authority manifest SHA-256: `d99bb01ebef953f50d69d0e5c6ff7bd87b29e9b6eae4f9e15f59ca65187e3029`  
Submitted bundle manifest SHA-256: `6ce5ad177043cf904832d4054a89fe398b3c9734f9d350e0f0ef527a29013a92`

No repository edits, commits, Dune/full/heavy gates, push or stage advancement occurred. `M.value` member-view proof, general views/applications/absence certificates, H1 completion and product qualification remain outside this review. Fix the two bounded findings and obtain focused review of the new immutable candidate.

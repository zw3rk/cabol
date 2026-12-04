**ACCEPT — the bounded H1 §5.2 correction package. Both prior P2 findings are closed.**

Reviewed immutable range `9fccae6483cbb67de7beb812e0484599805c3422..ace4b640f1bac45cb60e48395504626e46eedff3`: three commits, 16 changed files, all under `test/family/host_evidence/h1_contract/`. I did not implement H1. The candidate worktree was clean before and after review. No blocking P1/P2 finding remains in this finite package. This acceptance does not qualify general source analysis, complete H1, or any product lane.

1. **The declaration-annotation P2 is closed.** The committed witnesses now retain actual annotation associations. Preparation checks each association against fresh compiler parsing; certificate construction consumes the pinned witness, and semantic checking independently authenticates the declaration's annotation link. The surrounding node check authenticates the physical host, structural address, constructor and byte span before annotation validation. The builder does not supply the oracle's authority.

   A separately written OCaml compiler-libs probe, importing none of the package's annotation or certificate code, found exactly the same 14 annotated declarations among all 105 declarations in the five successful pattern/shadow sources: five in `pattern_matrix`, two in `pattern_additions`, three in `pattern_unpack_use`, three in `pattern_scope_leaks`, and one in `predefined_shadow`. The remaining declarations retain `Unannotated`. The probe associates annotations by actual Parsetree binders and physical name locations, including direct constrained pattern binders, unpacked modules, signature values and record fields.

   The two exact prior failures now return accepted certificates with `Annotation` pointing to their real `Ptyp_constr` nodes:

   | Declaration | Actual annotation address | Span |
   |---|---|---|
   | `local` in `pattern_additions` | `structure/5/binding/0/rhs/body/binding/0/constraint/type` | `[282,283,false]` |
   | `outside` in `pattern_scope_leaks` | `structure/10/binding/0/constraint/type` | `[448,449,false]` |

   All 56 fresh coherent certificate mutations passed strict decoding and were rejected semantically: for each of the 14 annotations, erase the annotation, substitute another real type node, change its span, or replace its constructor. The first two attacks return `PATTERN_DECLARATION_ANNOTATION`; changed node facts fail source inventory authentication. Dependent identities were recomputed. Candidate bytes, authority inputs and retained observations remained unchanged.

   Fresh compiler-valid tuple/alias controls confirm that whole-pattern annotations do not become component types: `left`, `right`, `a` and `b` remain unannotated, while the whole-value alias `all` is annotated. A separate compiler-valid or-pattern with two explicitly annotated occurrences of the same logical `x` binding produces `PATTERN_MULTIPLE_ANNOTATIONS`. The finite-source refusal is real. Nearest-constraint selection is disclosed; the package does not claim a synthesized type or a combined annotation node.

2. **The compiler-derived constructor-inventory P2 is closed.** Preparation invokes the pinned runtime and probe on the exact pinned `parsetree.mli`, retains the full parse and command output, selects its actual `pattern_desc` type declaration, and compares its constructor names with both the admitted schema and enrolled successful/refused pattern sources. Expected constructors are not supplied by the certificate, fixture names, a count, or a second copied list.

   My separate compiler-libs probe selects the root `Psig_type` declaration directly from `Parse.interface`. It independently reproduces all 19 constructors and their exact declaration spans; these agree with the package's structural selectors and the actual parent declaration span. All 76 fresh omission/same-size-substitution controls reject at the expected schema or fixture diagnostic: each of the 19 real constructors is removed or replaced, separately in each compared set. The permanent test also removes the only extension fixture and observes `PINNED_PATTERN_FIXTURE_INVENTORY` during preparation. Observation tampering is detected.

3. **Cumulative boundaries remain sound for the enrolled package.** I audited preparation, authority loading, source-node authentication, annotation construction/checking, pattern inventory/semantics, the compiler probe and compiler-identity projection. Pinned Git source/witness bytes and independently pinned compiler/import/support inputs are established before candidate construction. Fresh parsed and typed controls validate the frozen witnesses; the certificate cannot choose or rewrite those controls. The compiler inventory observation is not inferred from the schema being checked.

   Selected Typedtree identifiers/descriptors and namespace-aware `Ident.same` associations remain the source of binding identity. The predefined-shadow and imported-constructor controls still pass; the correction introduces no name-only re-resolution. Imported descriptor locations remain distinct from independently parsed installed-source locations. All ten registered certificates pass with fresh controls. The 22-table schema, separate extension/incompatible-or refusals, complete source inventories, and unchanged-observation checks remain intact. There is no new hidden copied authority or self-authenticating acceptance path in this correction.

   The README correctly limits the result. General module views/applications, the deferred `M.value` member-view proof, general absence certificates, H1 completion and product qualification remain outside this acceptance. Unsupported multiple annotation associations are refused rather than counted as qualified bindings.

Verification ran sequentially from `test/family/host_evidence/h1_contract`. Each listed Python invocation was supervised with `subprocess.run(..., timeout=55)`; compiler/probe subprocesses used 10-second limits. No Dune/full/heavy gate ran.

| Command | Outcome |
|---|---|
| `python3 -B -m unittest -v test_pattern_annotations test_pattern_inventory test_predefined_controls test_pattern_identity_controls test_pattern_contract test_pattern_mutations` | 31 passed; exit 0; 23.419s |
| `python3 -B <review-evidence>/independent.py` | Exit 0; 12.398s; 14 independent annotation associations, 19 constructors, 56 annotation mutations, 76 inventory mutations, component and multiple-annotation controls |
| `python3 -B -m unittest -v test_source_observations test_source_semantics test_source_packages test_stage2_authority test_source_schema test_compilation_inputs` | 34 passed; exit 0; 33.543s |
| `python3 -B -m unittest -v test_stage2_controls test_compiler_environments` | 23 passed; exit 0; 2.832s |
| `git diff --check 9fccae6483cbb67de7beb812e0484599805c3422..ace4b640f1bac45cb60e48395504626e46eedff3` | Exit 0 |
| `git status --short` | Empty before and after review |

The three test batches contain 88 distinct fully qualified test IDs, without duplicates. Independent preparation retains 193 raw command records and 691 captured files. Reviewer source, full logs, exact mutation outcomes, all annotation addresses, candidate hashes, test IDs and a 716-file evidence manifest are preserved at:

`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/h1-ace4-independent-review-mkp9hw_e`

Final HEAD: `ace4b640f1bac45cb60e48395504626e46eedff3`  
Final tree: `97546fecfc4efc2dd2a6580f2033123b894bca26`  
Authority source pin: `bf20dd20b073d9ef5a8c20936786b8f1b096e849`  
Authority manifest SHA-256: `734d4f7741cc93d8389080e4f37afcf3ed194f745c29069a782533cc19cff85e`  
Review evidence manifest SHA-256: `37e94a0e7572a5c7c8e1be7c38e2f0f30fa5a3e623e2b82b2063623c10348818`

No candidate edits, protected migration-ledger reads or edits, integration, commits, push, deployment, or stage advancement occurred. Only this requested report was written in the controller repository. Accept this bounded correction package; preserve its stated exclusions for the next work package.

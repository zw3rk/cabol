**REJECT — K32 is not an accepted red contract. Keep production ACLs closed.**

Reviewed immutable commit `12e573b4026e5c56ef54afd399d98498e40c3868` in
`/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r32-luna` against production
base `a9e64aaec6a3171a07d260f82526c291637d54e4` and the exact
[K32 work order](../../language-family/locked-surface-migration-2026-09-14/WO-KARDA-K32-RED-DESIGN-2026-09-18.md).
The common Stage 0 acceptance conditions and K31/R30 rejections remain
applicable. No applicable `CONTEXT.md` was found. Focused checks used the
existing Nix tools; no heavy build, install, full gate or push ran.

The explicit adapter dispatch fixes K31's shared-path routing error. All 39
retained sources and forms are authentic. Those improvements do not satisfy
the missing execution, identity, certificate and receipt requirements. The
fresh baseline exits 0 despite an absent installed product and an invalid
supposed positive. An independent harness audit also makes baseline mode
report PASS for a missing executable with **zero completed leaves**.

**Immutable inputs and ACL.** The candidate is clean before and after review.
Its only changes from the production base are `Makefile` and new
`test_r32_red.py`; `git diff --check` exits 0. The source tree, existing tests,
manifest, output artifacts and production code remain unchanged. The protected
tracked-tree digest is identical at base and candidate:

```text
c4e6ed0c2f2aaa29ed8716d9e331b1e7cb7dc2bb9d6374f8eb8c2298842683ee
```

This digest hashes the newline-terminated `git ls-tree -r` rows after removing
only `Makefile` and `test_r32_red.py`. However, the candidate's direct parent is
the production base, **not** the required immutable K31 test tip
`a989d48c807f5968e389a93a1276065ae683eea9`. K31 is not an ancestor, and
`test_r31_red.py` is absent. This violates the work order's branch/preservation
requirement; the K31 worktree itself remains intact.

The copied authentic Surface and installed-source bytes match controller
source authority `e6827f7ef3aca40b685f08f7de10c36af280540e` exactly. Their
SHA-256 hashes are:

```text
source/src/karda/surface.ml
8b32e50c59b0334e77e355cf208c7713120d7b5592f31a3f3ec217a78154c73f
source/test/karda/test_installed_source_truth_client.ml
48755747e1b1bf67cb1d40a6f448710d575a8307140896bb084b7ce6eeb3f8c2
```

1. **The baseline validator accepts invalid and incomplete evidence.**

   `test_r32_red.py:489–514` catches exceptions by test function, then accepts
   any nonempty failure list unless an exception's string contains `setup`.
   It never verifies the actual base, complete leaf set, exact expected failure
   set, reasons or phase completion. The `expected_semantic_red` dictionary and
   `retained_case_count=39` are printed metadata, not validated expectations.
   A single exception within a loop prevents later independent leaves in that
   group from running. Receipts are written only after all functions finish;
   normal red mode never writes the supplied receipt.

   A review-only harness probe replaced the module's test-function registry
   in memory with one function that tries to execute
   `/definitely-absent-karda-k32-review-tool`. The actual subprocess launch
   raises `FileNotFoundError`. The unmodified `main` accepts the resulting
   receipt with every leaf list empty and prints:

   ```text
   PASS K32 baseline tests=1 retained=39 red=1
   ```

   This probe is evidence of a broken baseline validator, not a product red.
   The real six-function run also accepts `incomplete-installed-authority`
   and the compiler-invalid abstract-sibling fixture described below. It
   records 39 retained, 14 execution, three dependency, two installed, eight
   namespace and seven Dune rows, without a unified expected leaf registry.
   Tool identity, cwd, timeout, dependency bytes/interfaces, exact expected
   verdicts and raw/full-checker phase statuses are missing in many rows.
   The supplied `/tmp/karda-r32-red-results.json` has only 13 execution rows,
   while the reviewed commit runs 14; it is not complete exact-commit evidence.

2. **All 39 retained inputs match authority, but their native and observed-call contracts are absent.**

   All ten decoded `_EVIDENCE` objects equal their original R29 evidence.
   Every one of the 39 source/path/adapter/form tuples matches the R30
   `real-adapter-results.json` authority, and the explicit `_CASE_FORMS` map
   equals K31's map, including installed FC01/FC05 and FC05–06 distinctions.
   The fresh authority root copies authentic Surface, installs the selected
   specimen at its physical path, and invokes the real compiler-libs walker.
   `_call_adapter` selects `ADAPTERS[adapter_id]` and checks `EXPECTED` ownership;
   callers supply the selected manifest assertion. Preserve these facts.

   Nevertheless, lines 159–180 only call adapters. They do not replay native
   commands for any of the 39 leaves or assert independently frozen native
   outcomes. The per-leaf receipt stores hashes rather than source/dependency
   bytes and native phases. The forms stored in that receipt come from the
   local table: no forwarding observer records the actual adapter call or
   `_requires` input, and no test compares those observed forms to the table.
   Cardinality/key checks do not enforce frozen tuple equality at runtime.

   The five expected false accepts remain individually visible at R27 indices
   8–12: GEN5, GEN7, GEN10, GEN11 and FC05–06 discarded compiler results.
   The remaining 34 specimens refuse. These real adapter observations cannot
   replace the required native replays and intended-reason assertions.

3. **The dependency and assertion controls encode known wrong outcomes as success.**

   Lines 244–284 now compile a dependency, compile each unchanged client,
   link the dependency object and execute the result. All three fresh native
   compile/link/run chains exit 0, and routing is correct. However, the test
   explicitly requires MODE and LOCATED to **accept**, and treats MIGRATION's
   `missing executable OCaml term: Karda.Surface.compile_auto` form error as
   success. The work order requires external-identity refusal, with the current
   two accepts and insufficient form refusal recorded separately as defects.
   The unused `expected` variable does not repair that inverted oracle.

   The dependency is a newly written no-op stub at line 248, with no retained
   interface/identity proof, consumed-call observation or execution marker.
   The test only requires a non-null `run_exit`; any runtime status passes.
   It does not authenticate the selected declaration/module/interface or
   retain complete dependency build and tool/closure evidence.

   The original twelve runner/value controls do compile and link to real
   OUnit. Direct/alias controls run with exit 1; the ten attacks run with exit
   0. Four attacks still falsely accept: imported suite, local comparison,
   imported comparison and local fake Surface. These are separate real red
   observations. But `fake_imported_runner` is incorrectly counted as a valid
   refusal for `untrusted imported identity: OUnit2.assert_bool`, without
   proving selection of its fake runner.

   The exact required R30 qualified `OUnit2.assert_equal`/`Fake.assert_equal`
   pair is absent. Lines 229–240 invent a different `assert_bool` pair. Worse,
   line 233 requires the native qualified assertion to be refused: changing
   the adapter to accept this correct positive makes the test fail. Fresh
   native execution is a real OUnit failure, exit 1, while the current adapter
   incorrectly refuses `OUnit2.assert_bool`. That regression must remain a red
   positive, not become the test's expected successful state.

   The R30 adjacent completed controls (`renamed_consume`, unqualified fake
   runner/assertion, bound/direct `let _`, `unrelated_ignored_call`, and the
   valid composed argument) are not added. Neither spelling checks nor the
   generic non-null error assertions authenticate all selected runner, suite,
   comparison, assertion and consumed-result occurrences.

4. **The authentic installed writer is not executed, and the required shadow attack is replaced.**

   The candidate does read the authentic two-parameter source and exact
   manifest assertion. Its real adapter regression is reproduced:
   `write_text parameters are not authenticated`. But `_native_installed`
   compiles the entire outer OUnit test as though it were the generated
   installed client; it never runs that outer test or observes its child chain.
   The candidate has no `_build/install/default/lib`, so the observed compile
   exits 2 with `ocamlfind: Package 'cabol.karda' not found` (the actual diagnostic
   uses backticks). The outer test also requires its own OUnit/install-ready
   dependencies and project-root layout, absent from this invocation.

   The `external_client_source` receipt is a source-text split, retaining OCaml
   framing and subsequent source rather than independently decoded client
   bytes. No real writer boundary, exact written bytes, shell child, expanded
   `ocamlopt` argv, selected installed closure, executable hash, seven output
   markers or cleanup is observed. Line 335 accepts either the adapter's
   regression **or any failed native compilation**. Labeling the latter
   `incomplete-installed-authority` does not prevent baseline acceptance.
   The work order explicitly requires stopping before acceptance in this case.

   Lines 315–325 replace R30's exact named-parameter-shadowed source with a
   different labelled-parameter program. The replacement lacks the retained
   installed-client forms and is already refused for the parameter check.
   Exact source hashes demonstrate the substitution:

   ```text
   R30 required source: d766d00ac286ad850e25d289cfa7d66de75a338684fd331b3d52f5463e9b3793
   K32 replacement:     805287a8a46cbfb071d92727a3072c0e3117e50ba2c8493cb6846bed6c41fdf4
   ```

   Fresh review replay of the unchanged R30 source still **accepts**, compiles
   and links with exit 0, and runs real sequential OUnit with exit 0. It creates
   only the zero-byte `unrelated-empty-output`; neither requested client nor
   executable exists. The candidate does not retain this attack or observe
   compiler-child absence. Both older unnamed-parameter negatives and the K31
   historical installed mock are also absent from the new executable matrix.

5. **Namespace checks omit complete certificates and allow invalid/hidden cases to pass unchecked.**

   `_certificate` at lines 351–371 runs `ocamlc -dtypedtree -i` and two raw
   walkers. `_selected_identities` calls only resolver helpers. It never runs
   the complete `scope_graph.py` producer or full independent `check_scope.py`
   certificate validation. There is no independently expected declaration map,
   physical-span/owner/module-chain/signature-view oracle, complete export set
   or hidden-export mutation checked against a genuine complete certificate.
   Line 408 compares only the two `resolution` strings, not selected IDs or
   independently expected declarations. The namespace test unions kind names
   across both records, allowing one record to omit a namespace.

   The nine-namespace and ordinary/destructive fixtures retain K31's exact
   source. Both valid constraints are independently passed to both walkers,
   an improvement over K31. Yet their errors are reduced to `repr`, losing
   stdout/stderr and phase status, and lines 423–425 require the errors to
   remain present even after a correct repair. Fresh independent native
   compile/link/run of each source exits 0. Both raw walkers genuinely exit 2
   with `Pattern matching failed`, at `semantic.ml:505` and
   `independent_scope.ml:676`. Preserve these actual crash results as reds,
   while requiring successful complete certificates after repair.

   The retained nested-hidden and destructive-signature-type sources now run
   through both raw walkers after native rejection. However, lines 400–408
   gate every selected-identity assertion on `compile_exit == 0`. Thus hidden
   exports and bindings are not checked at all, and their native rejection
   reasons are not asserted. No genuine complete hidden certificate is tested
   or mutated.

   The empty-sibling fixture is a replacement with no required module-type
   constraint or hidden `X.M.Empty.f` pair. The abstract-sibling replacement
   has neither the required `M.T`/distinct `U` environment nor its hidden pair.
   It is also invalid: its signature requires `X.P`, while its implementation
   defines `X.M.P`. Native OCaml exits 2 with `The module "P" is required but
   not provided`; the test then skips its semantic assertions. Exact R30
   `constraint_selected_good`, `constraint_empty_hidden` and
   `constraint_other_type_hidden` sources are absent. The required retained
   R25–R28 collision/signature controls with full checker oracles are absent.
   Candidate-valid namespace fixtures are only typechecked, never linked/run.

6. **Dune argv is inferred, and full context/physical-span checks are missing.**

   DUNE-S1 has the exact requested bytes and [58,70) atom. That same text is
   passed to both parser helpers and installed for real `dune describe rules`.
   The command exits 0. Both obligation helpers still report [0,0), so the
   selected-span assertion exposes a real red. Preserve that observation.

   `_dune_case` at lines 439–445 constructs compiler argv from substring tests
   on `dune_text`; it does not parse the real emitted action. For S1 it drops
   `-pp`, `cat; cat`, while the real describe output contains those ordered
   atoms before `-open`, `DoesNotExist`. The subsequent native rejection is
   therefore from a different inferred compilation command. No ordered parser
   result is compared to a real source-compilation action.

   Full producer/checker certificates, complete contexts/global obligations,
   compilation-enabled decisions and physical byte-slice provenance are never
   checked. Each default `src/x.ml` has a `List.length` application; the required
   no-application global-blocker cases do not exist. The `parent-*` fixtures
   put only an `env` stanza in `src/dune`, with no child library. Their real
   describe output contains copy actions only, no inherited compilation action;
   the test nevertheless invents a direct `ocamlc -open` invocation.

   The quoted pair, actual comment and single-atom fixtures have native rows,
   but their parser obligations/ordered atoms are merely recorded. Repeated
   physical atoms, retained UTF-8/comment-before-formula sources, exact
   occurrence spans and the real parent/child inherited context pair are absent.
   Describing a file successfully does not establish any missing certificate
   or context acceptance condition.

**Focused commands and evidence.** Commands ran from the candidate worktree
using already available Nix tools. Per-process native commands remain bounded;
OUnit is sequential, and every Dune describe uses `-j 1`. The focused script
only observes retained sources, compiles tiny native fixtures and audits the
baseline validator. It does not repair production or replace a required test.

```text
git diff --check a9e64aaec6a3171a07d260f82526c291637d54e4 12e573b4026e5c56ef54afd399d98498e40c3868
  exit 0
make -n test-r32-red
  exit 0; emits PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 test_r32_red.py
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 test_r32_red.py --baseline --receipt /tmp/karda-k32-independent-astra-20260918/baseline.json
  exit 0; PASS K32 baseline tests=6 retained=39 red=4
PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$PWD" timeout 120 python3 /tmp/karda-k32-independent-astra-20260918/audit.py
  exit 0; all 39 tuples and ten evidence objects exact; authentic R30 shadow
  accepts; both valid constraint native runs exit 0 and both walkers exit 2;
  missing-tool baseline incorrectly exits 0 with no completed leaves
```

The four real-run failing functions are retained adapters, executable controls,
namespace and Dune. Dependency and installed functions **pass with the wrong
conditions** described above. The normal Make target was dry-run inspected;
its same test functions were executed once through receipt mode. No repeated
full run was needed to establish these defects.

Evidence under `/tmp/karda-k32-independent-astra-20260918` has these SHA-256
hashes; the report records durable findings, since scratch files may expire:

```text
baseline.json  24ae147f20a28f934eafc9804cd31b6d716e1f384f332740d7fdfde5d0792cc4
baseline.log  39df137d36d8b004e027778ce98c4700e85ccd59141ab8343cc481af1029968a
audit.py      7a4ad19e48c2597154fb4b790b9110d19bfdd7f7d1292098157832d904a13e70
audit.json    8d09a32241bd905fcbf34bb2a3c7cd817e893be38c1f448c143ef8fdd5c5c40f
missing-tool-baseline.json
b9a4fa37b00beaef4ccfe09d725e341bb11667a43d81326c68015737567ddfb7
immutability.json
9b80d8d021e6277504fb74177c79421ee7ec740d094f20f699e46a012fe49bdc
```

The review-created untracked `build/semantic` and `build/semantic.stamp` were
removed after evidence capture. Candidate HEAD is unchanged and final
`git status --short` is empty. Only this controller report is committed.

The next useful step is a corrected **test-only** candidate preserving the
K31 tip and implementing the exact work order, plus a controller decision on
the smallest authentic installed-client observation route. An existing verified
install may be reused; this review grants no build/install lease. Acceptance
requires a fresh independent review of a complete exact-commit receipt. This
rejection grants no production ACL, integration, artifact replacement or push.

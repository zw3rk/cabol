**REJECT H1 R7** at `df34856960ec3aa9738673430ce35528c17189a9`.

Reviewed immutable range `3a252fd1f48d7aa9159f9604d313f58e9dff7129..df34856960ec3aa9738673430ce35528c17189a9`, applicable instructions, the frozen work order/design authority, and preserved H1 R2–R6 findings. This review concerns H1 contracts only. H2/H3 implementation remains deferred. No repository files were edited. The build/test lease is **released**.

1. **P1 — All sixteen capability positives now fail with a programming error before completing their H1 assertions.**

   `test/family/host_evidence/r4/test_capabilities_r4.py:174` calls `node_identity`, which is absent from its imports. Independently invoking every committed test method confirms **16 `NameError: name 'node_identity' is not defined` failures**. Each stops at the first declaration-owner reference check from line 218. The later name-occurrence, constructor, application/vector and visibility checks do not execute.

   `unittest.expectedFailure` treats these exceptions as expected failures, so the command exits 0. They are not evidence of the pending H2 visibility gap. With only the missing import supplied in an explicitly labelled, in-memory reviewer adapter, all sixteen positives reach the final visibility assertion. This isolates the regression without changing the reviewed tree.

2. **P1 — Capability visibility, identity and negative contracts still do not establish the required decisions.**

   The new `VISIBILITY` map at lines 115–120 still assigns every capability `decision=public`, `scope=compilation_unit` and `alias=None`. Its `reference` is the selected **declaration ID**, not an exact reference occurrence with a selected declaration and scope proof. In particular, `ordered_defaults` still selects the outer `ordered` declaration, not `first` at its use in the second default. No paired scope entry/exit, recursive/nonrecursive RHS, default-parameter, alias-capture or namespace-lookup decisions have been added.

   `assert_node_reference` compares a reference to another supplied record. It does not freeze that node's source-derived span. After supplying the missing import and the expected visibility dictionary in memory, the positive contract passes for **all sixteen capabilities** in each of these controls:

   - The otherwise unchanged report.
   - Every declaration except the single frozen declaration has a forged name and namespace.
   - Every node/reference span is coherently replaced by **999999–1000000**, beyond the source length.

   The `applications`, `projection_callee` and `metadata_extensions` positives also pass when every labelled argument in their fixture is changed to `~wrong`. These are test-oracle failures; this review does not claim that the public checker accepts those out-of-bounds reports. The positive capability tests do not invoke schema validation.

   The negative methods at lines 268–298 now add the unsupported `visibility` field, mutate its `reference`, and combine that mutation with a declaration rename (and sometimes a callee substitution). All sixteen public rejections are exactly **`host-evidence: unknown field visibility`**. Python likewise rejects the unknown field. An otherwise valid report carrying the *correct* expected visibility dictionary gets the same rejection. Conversely, all sixteen declaration-rename-only controls are accepted by both validators. Therefore removing `expectedFailure` from these negatives has made them green through an unrelated schema refusal; it has not closed the intended decision contracts.

   The optional fixture now calls `optional ~flag:1 1`. OCaml 5.3.0 confirms **`Labelled "flag"`**, not `Optional "flag"`. The required explicit `?flag` vector remains absent. `check_application_vectors` remains unused. The direct and projection paths are retained, but the committed suite never reaches them because of finding 1.

3. **P1 — The Dune positive contracts are unsatisfiable, and the mutations still reject before provenance checking.**

   `test/family/host_evidence/r3/test_future_contracts.py:57–65` requires `context == expected`, then requires six nested fields/types. Every `CASES` expectation at lines 21–53 is a sparse dictionary that lacks at least `ownership`. A JSON dictionary equal to any of those expectations therefore cannot pass the next assertion. Passing `complete_context(expected)` instead fails the equality assertion. Independent controls reproduce both failures for all seven cases. In the generated-input case, the helper also replaces `generated=False` with a dictionary, illustrating the inconsistent shapes.

   No positive report containing `dune_context` is valid under the committed strict schema: that field is rejected as unknown. The new source-byte/SHA-256/Git-object checks in the producer contracts are useful and execute, but cannot establish validity of the future context shape. No product implementation could satisfy the current complete positive contract without changes to the H1 contract itself.

   The checker tests now run all six mutations for each of the seven fixtures, which fixes the prior early-stop execution problem. However, **all 42 mutations** return exactly **`host-evidence: unknown field dune_context`**. The mutations never pass schema decoding. Only the original, context-free report is passed to `strict_bundle`; the mutated reports are not. Adding the context field simultaneously with each semantic mutation means their negative results cannot establish ownership, interface visibility, copy source, generated recipe, flags or command provenance.

   The expected fields still do not authenticate stanza/support-input identities or a complete compilation context. No paired mutation changes private-module status or generated-output identity. `standard=True` plus `[-w, -27]` remains a marker and user flag fragment, not an expectation for effective flags. The installed-client case is still an `ocamlc` rule inside a Dune stanza; no separate command-occurrence/argument/input derivation is established.

   The required remedy is a schema-valid complete positive fixture and isolated, well-formed provenance mutations with specific outcomes. This is H1 contract work; it does not require implementing the deferred Dune analyzer in this correction.

R6 finding disposition:

| R6 finding | R7 result |
|---|---|
| 1: exact capability decisions, identities and vectors | **Open**, with the new `NameError` regression and unrelated-schema negative passes above |
| 2: schema-valid Dune positives and provenance mutations | **Open**; all mutations execute, but reject the unknown field; the positive shapes are contradictory |
| 3: removed private-module fixture | **Physical fixture fixed**: `(private_modules private)` is restored and the exact fixture project builds. The Dune contract still needs an explicit private/public context distinction under finding 2 |
| 4: conditional negative-pattern positive control | **Fixed**: the positive control is a separate passing test and performs its own generate/check calls |

The two negative-pattern expected failures remain precise pending typing checks: both producer and checker currently accept the negative source/report, while isolated OCaml typing rejects it with `Variable "x" must occur on both sides of this "|" pattern`. The independently runnable positive passes. The four unchanged H3 tests call both validators and remain explicitly deferred; they are not a reason to require H3 implementation here.

Both R7 commits, `b29a0d494006c8ed2f1cd6fb27f2d0a6f02ac525` and `df34856960ec3aa9738673430ce35528c17189a9`, change only tests/fixtures within `test/family/host_evidence/**`. They remain inside the work-order ACL. There is no R7 product implementation or red-to-green implementation claim to validate. The newly green capability negatives do not constitute successful TDD for their intended semantic contracts.

Verification ran in the matching existing Nix shell, **OCaml 5.3.0 / Dune 3.18.2**, with serialized gates and explicit Dune `-j1`. No frontend or Lean builds ran.

| Exact command | Outcome |
|---|---|
| `timeout --kill-after=10s 180 make -j1 host-evidence-build` | Exit 0 |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-syntax` | Exit 0; A: 13 tests, two expected failures; B: four tests |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-checker` | Exit 0; one test |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_r2_red.py -v` | Exit 0; 14 tests |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_capability_contracts.py -v` | Exit 0; four tests |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_h1_r3_mutations.py -v` | Exit 0; 39 mutation cases |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r4/test_h1_r4_mutations.py -v` | Exit 0; 12 mutation cases |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r5/test_h1_r5_bundle_integrity.py -v` | Exit 0; 13 tests |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r4/test_capabilities_r4.py -v` | Exit 0; 32 tests, 16 expected failures |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_future_contracts.py -v` | Exit 0; 14 expected failures |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r4/test_negative_patterns_future.py -v` | Exit 0; three tests, two expected failures |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_h3_future.py -v` | Exit 0; four expected failures |
| `timeout --kill-after=10s 90 dune build -j1 @all` in `/tmp/host-evidence-h1-r7-astra-df3485696-review/physical-dune-controls` | Exit 0; exact copied fixture tree |
| `timeout --kill-after=10s 90 dune build -j1 fixtures/copy_origin/copied.ml fixtures/context/generated.ml fixtures/context/generated.sha256 fixtures/installed_harness/client.cmo` in that isolated project | Exit 0 |
| `timeout --kill-after=10s 10 ocamlc -dparsetree -stop-after typing open_cases.ml` in its isolated compiler directory | Exit 0; actual structure/local opens |
| Same compiler command for `optional_application.ml` and `pattern_matrix.ml`, separately | Both exit 0; optional call has `Labelled "flag"` |
| Same compiler command for `negative_patterns.ml` | Exit 2; exact incompatible-or-pattern diagnostic |
| `timeout --kill-after=10s 180 python3 -B /tmp/host-evidence-h1-r7-astra-df3485696-review/execution_audit.py` | Exit 0; 53 committed methods audited; 67 adapter observations; 64 paired schema/checker controls; 14 context-shape controls |
| `timeout --kill-after=10s 10 git diff --check 3a252fd1f48d7aa9159f9604d313f58e9dff7129..df34856960ec3aa9738673430ce35528c17189a9` | Exit 0 |

Evidence is retained in `/tmp/host-evidence-h1-r7-astra-df3485696-review`: `gate-results.json`, `gate-*.log`, `execution-audit.json`, `capability-adapter-audit.json`, `capability-negative-controls.json`, `dune-context-audit.json`, `audit-summary.json`, every submitted negative-control report, and the exact isolated fixture project. The reviewer adapters change imported Python module globals only; no reviewed file was changed. Their observations are explicitly separated from actual public-checker observations.

**H1 remains partial. No H2/H3 progression, A–B acceptance, or later milestone progression follows. The build/test lease is released.**

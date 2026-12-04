**REJECT — PasCard Stage-0 R9 readiness to regenerate/refreeze as an accepted milestone.**

Reviewed commits `1e62f3eac54eed8bd5cca0dd1b091a2e3b05f691` and
`fa22d7a20e363bb387bde254bbb478d85fda4ee7` in
`/tmp/pascard-baseline-r4-work`, against the R8 rejection and corrective work
order at `lode/critical-review/pascard-stage0-census-r8-astra-2026-09-17/REVIEW.md`.
This is a bounded independent Astra review on 2026-09-17. No implementation
file was edited. No full suite or full mutation matrix was run.

R9 fixes the direct `^` expression-tree omission and the two specific R8
underscore-root examples. It does not fix the coherent E11 forgery or the
original nested-concatenation counterexample. Its replacement external-root
catalogue still grants ownership by spelling. Fix these defects before
spending another full gate on a proposed freeze. Scratch regeneration remains
useful evidence; it cannot confer acceptance.

**Reviewed artifact and evidence boundary**

| Item | Verified value |
| --- | --- |
| Source pin | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Fresh candidate | `/tmp/pascard-r9-generated-final.json` |
| Fresh candidate SHA-256 | `8fefb7371794096bdefe4b0b8980290869e6cd16c873a0ca7d84e84488a34d3b` |
| Fresh candidate schema | `pascard.stage0.r8.provenance.v1` |
| Rows / products / routes / refusals | 235 / 19 / 466 / 6 |
| Stale tracked candidate SHA-256 | `952ff6fbc0de33469bb91d4deb0026459a4a9129021273ff5d17ca3da46ff305` |
| `src/check.py` SHA-256 | `9d26603227e6b5f4733df9d243caed32df45d1fe166466a69ab44b7d625b87c0` — unchanged from R8 |
| Protected ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The first commit adds only `tests/test_r9_corrections.py`. The second changes
only `src/census.py`, `src/source_replay.py`, `src/checker_eval.py`, and
`src/ocaml_inventory.ml`. I inspected the complete five-file cumulative
diff. `git diff --check 614a85d..fa22d7a` passed. The candidate worktree was
clean. The tracked `tests/generated.json`, R8 handoff and R8 receipt are stale;
none qualifies R9. The new temporary candidate is the source for the
independent forgery and inventory checks below.

**Disposition of the four R8 blockers**

| R8 blocker | R9 disposition |
| --- | --- |
| Coherent E11 argument/result/graph forgery | **OPEN:** fresh-candidate forgery still passes the public checker |
| Local/unknown underscore roots acquire external ownership | Exact two examples fixed; ownership remains **OPEN** because a global name allowlist replaces the underscore rule |
| Identical recipe evaluators and incorrect nested concatenation | **OPEN:** a second nested-`String.concat` path was added; old recipe evaluation and the original `^` counterexample remain |
| Empty expression tree for direct P3 `^` product | **FIXED within this slice:** raw `^` tree is present and the exact fresh-candidate inventory assertion passes |

**Blocking findings**

1. **P1 — A coherent E11 forgery still passes, and the new regression never
   tests that defect.**

   The independent probe starts from the fresh candidate listed above. It
   changes `ox-e11:wrap:v1`'s candidate `body` argument from terminal `accept`
   to `reject`, then updates its rendered result, SHA-256, byte count, result
   occurrence and graph product node. It leaves all source bytes, source
   hashes, AST identities, expression trees, producer spans and edges intact.
   The public checker returns:

   ```text
   independent PasCard census check: PASS (235 rows, 80 sources, 143 OCaml hosts)
   returncode=0; elapsed=32.23335912497714s; timeout=60s
   ```

   The forged candidate SHA-256 is
   `154aed4323c74c4f85573407b55f8b83b891579620dfd3311b8804b4993b6900`.
   This is a failure to reject the original R8 defect using a fresh artifact.

   No checker source change was made in R9. `check.py:28–40` still replays
   candidate-supplied dynamic arguments; its E11 check establishes no actual
   invocation or formal/actual binding. `check.py:343–344` still copies the
   candidate product into the expected graph. Agreement among these fields
   therefore cannot prove their source origin.

   `tests/test_r9_corrections.py:47–69` changes the v2 product and its result
   occurrence but never updates the graph product node. It also loads the
   stale R8 `tests/generated.json` at line 48 and accepts any nonzero checker
   exit. The test can pass on graph inconsistency or unrelated stale AST
   facts. The retained `/tmp/pascard-r9-red.log` proves that this test already
   passed before the R9 fix; the other three tests failed. Its green result
   provides no red-to-green evidence for independent source binding.

2. **P1 — The old evaluators and the exact R8 concatenation error remain.**

   R9 adds different delimiter-scanning helpers for a nested `String.concat`
   expression. The worker's new positive covers:

   ```ocaml
   String.concat "|" ["outer"; String.concat "," ["inner"; "x"]; "tail"]
   ```

   That narrow case is useful. It is not the original R8 counterexample:

   ```ocaml
   let x = String.concat "|" ["program X;"; "begin" ^ " accept"; "end."]
   ```

   Independently probing the latter gives, from both R9 evaluators:

   ```text
   actual:   program X;|begin| accept|end.
   required: program X;|begin accept|end.
   ```

   `source_replay.evaluate` at line 123 and `checker_eval.evaluate` at line
   131 retain the old recipe body. Removing only the new nested-concat
   dispatch `if` from each function produces identical Python ASTs.
   `literals`, `separator`, `_arg` and `concat_blocks` are also AST-identical.
   Whole-module inequality now reflects the added scanners, not independent
   validation of existing products. The scanners and old evaluator still
   consume text and candidate arguments; neither evaluates the compiler-libs
   expression tree. Name and shape recipes for `body`, `selected`, `word`,
   `BigRange`, `CanonicalClaimV2` and the other R8 cases remain unchanged.

   Preserve unsupported source expressions as located open obligations until
   they can be evaluated faithfully. Do not emit guessed bytes or claim
   source-derived closure because both copies agree.

3. **P1 — External identity is now a global allowlist instead of an underscore
   rule; it is still not proved by the source/build scope.**

   `census.py:432–456` introduces `KNOWN_EXTERNAL_ROOTS`. Despite its comment
   about a pinned build graph, it is a literal global set, including `P`,
   `T`, `V`, `B`, `Pascard` and numerous fixture/helper names. No declaration,
   compilation-unit or interface evidence accompanies membership. The
   resolver does not receive a build ownership context.

   The actual compiler-libs-to-`ocaml_facts` pipeline gives these results on
   small independently pinned repositories without corresponding module or
   build declarations:

   | Source case | R9 resolution |
   | --- | --- |
   | Locally defined arithmetic `Cabol_pascard.Pascard.compile_source 41` | `local-module` — fixed |
   | Unbound `Unknown_pkg.Pascard.compile_source 41` | `unresolved` — fixed |
   | Unbound `Pascard.compile_source 41` | `qualified-module-reference` — false ownership |
   | Unbound `P.Pascard.compile_source 41` | `qualified-module-reference` — false ownership |
   | `module P = Cabol_pascard.Pascard` then `P.compile_source "real"` | `scoped-module-alias` — positive retained |

   The false-ownership paths satisfy the public-compile suffix rule. The
   global set brings back the spelling-based authority rejected in R7.
   `census.py:481` and `542–543` must use proved external ownership scoped to
   the host/build, after local resolution. Unknown ownership must remain
   unresolved. A larger allowlist is not a source-derived module catalogue.

**Verified repairs and test limits**

The raw `^` addition to `ocaml_inventory.ml:176–177` produces a nonempty P3
tree beginning `span(7762,8032,application(^;...))` in the fresh candidate,
with nested applications and located literal operands. I loaded that fresh
candidate directly and invoked the exact existing
`CensusTests.test_source_products_link_to_call_instances_or_direct_producers`
assertion. It passed. I did not invoke its generating `setUpClass` or write
over the frozen R8 artifact.

I independently ran all four `tests.test_lexical_scope` tests under a
30-second subprocess timeout. They passed in 0.421s. The independent source
fixtures also confirm the two narrow underscore fixes and valid alias
control above. These repairs should be retained.

I read the worker's red, green, final lexical, focused and final checker
logs. `/tmp/pascard-r9-red.log` records 4 tests with 3 failures in 29.289s;
the E11 negative already passes. `/tmp/pascard-r9-green.log` records 4/4 in
35.817s. `/tmp/pascard-r9-lex6.log` records 4/4 in 0.268s.
`/tmp/pascard-r9-check-final.log` records the fresh baseline checker PASS.
The earlier focused log includes temporary lexical failures; the final
lexical run and independent rerun supersede those. The retained stale-input
source-boundary failure does not invalidate the raw-`^` repair, but it also
must not be silently presented as an R9 full-suite pass. No full-suite,
determinism, fresh freeze or complete mutation acceptance is established.

**Exact bounded evidence**

The independent probe is retained at
`/tmp/pascard-r9-independent-review/probe.py`, SHA-256
`3858451fe1bb19906e0b2b72c961cea0b26c1b56963f9d2b5433adb640482cc3`.
It runs the five small source fixtures and original evaluator counterexample,
then applies the fully coherent E11 mutation to the fresh R9 candidate.
Its checker subprocess has a 60-second timeout. The exact invocation was:

```sh
cd /tmp/pascard-baseline-r4-work
python3 -u /tmp/pascard-r9-independent-review/probe.py > /tmp/pascard-r9-independent-review/probe.log 2>&1
```

The checker command inside it was:

```sh
python3 src/check.py --repo /Users/angerman/Projects/zw3rk/cabol \
  --pin e6827f7ef3aca40b685f08f7de10c36af280540e \
  --candidate /tmp/pascard-r9-independent-review/coherent-e11-body-forgery.json
```

The log SHA-256 is
`f4b1c96656cbd1afee9132737e7d3113309e10216103ddb56af01a5aa581f446`.
The lexical command was `python3 -B -m unittest -v tests.test_lexical_scope`,
launched with `subprocess.run(timeout=30)`. Its retained `lexical.log` hash is
`bbe69ee07c6393ee45c59b4c3841cbdf9b01c3687a3850deaafa531a5a8c0910`.

The forgery can be rebuilt from the fresh JSON by replacing `accept` with
`reject` in `ox-e11:wrap:v1`'s `body`, recomputing its result through the
current checker evaluator and updating all result identity fields, including
the deep-copied product in `product_graph.nodes`. Source and AST fields must
remain unchanged. This reconstruction is the same semantic control as R8,
now applied to the fresh R9 artifact.

**Smallest next work order and residual gates**

1. Correct the E11 test first. Feed it an explicit fresh candidate, update
   every dependent graph/result field, require the intended source-binding
   diagnostic, and include the unchanged positive. Show the actual red
   failure against this R9 tip. Add the exact R8 `^`-inside-list case and the
   two unbound allowlisted-root cases rather than substitute adjacent cases.
2. Implement the missing declaration-to-invocation-to-consumer proof. Derive
   actual arguments from pinned source/AST bindings; keep closure inputs,
   primitive arguments and result occurrences distinct. The checker must
   reconstruct the expected product independently rather than copying the
   candidate product. Retain located obligations for unsupported evaluation.
3. Replace both old recipe evaluators with source-structural evaluation and
   an independent checker derivation. Preserve the new raw-`^` tree and
   nested-concat positive. Do not solve this by adding more identifier,
   header, operator-text or expected-value special cases.
4. Replace `KNOWN_EXTERNAL_ROOTS` with proved module ownership from the
   relevant source/build/interface scope. Preserve the local-first lookup
   and all passing lexical controls. Do not promote unknown modules.
5. Once those bounded regressions pass, regenerate the candidate in scratch,
   verify unchanged positives plus coherent negative controls, then schedule
   both complete mutation matrices, reads-denied controls, determinism and
   the full scratch suite. Freeze a new candidate, receipt and exact command
   logs together only after those gates. Obtain fresh independent acceptance.

The remaining Stage-0 obligations from R8 stay open: other finite builders
and formatter products, actual/formal and callback resolution, unresolved
call contexts, assertion contracts, purpose/ABI/runtime/publication evidence,
generated/effective hosts, installed clients, Dune/interface ownership,
enforced input boundaries, reproducible full freeze and consumer dispositions.
This review does not promote the migration ledger or establish language
surface/runtime acceptance.

Only this report is authorized for a controller commit. The protected
controller ledger remains at SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.

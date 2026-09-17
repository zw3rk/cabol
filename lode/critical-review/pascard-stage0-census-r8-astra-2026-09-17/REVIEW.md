**REJECT — PasCard Stage-0 R8 freeze.**

Reviewed exact commit `614a85d928449446581e543dac143a5cc477ef46` in
`/tmp/pascard-baseline-r4-work`, against the prior R7 review at
`lode/critical-review/pascard-stage0-r7-astra-2026-09-16/REVIEW.md`.
This is an independent, bounded Astra review on 2026-09-17. No implementation
file was edited and no full suite or full mutation matrix was run.

R8 retains useful source inventory and improves several consistency checks.
It does not establish the claimed source-faithful producer or independent
checker closure. The public checker accepts a coherently forged E11 argument
and result. Module resolution still promotes local or unknown modules through
a spelling rule. The frozen candidate also fails an assertion added by R8.

The controller's baseline, eighteen mutation controls, determinism and freeze
passes remain evidence for those exact checks. They do not override the
counterexamples below. This rejects the bounded R8 freeze, independently of
the larger Stage-0 obligations which the handoff correctly leaves open.

**Frozen identity and scope**

| Item | Independently verified value |
| --- | --- |
| Source pin | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Handoff SHA-256 | `8c1094f1e1c3094cc48854acdbe43c15260ea81f72349e7fa76687dc1f346a27` |
| Receipt SHA-256 | `c3bbc3162ed45e3f2e4a47a3e6039a83a2ea47d316355d3678f70c7412efda64` |
| Candidate SHA-256 | `952ff6fbc0de33469bb91d4deb0026459a4a9129021273ff5d17ca3da46ff305` |
| Receipt tools | All 13 current file hashes match `tool_hashes` |
| Rows | 235: 80 sources, 155 consumers |
| Compiler-libs occurrences / calls | 48,959 / 29,273 |
| Finite operations / source products | 1,564 / 19 |
| Recorded producer kinds | 18 resolved calls, 1 direct construction |
| Routes / refusals | 466 / 6 |
| Graph nodes / edges | 78,486 / 78,251; 19 producer edges |
| Protected controller ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The fourteen changed paths are exactly `Makefile`,
`artifacts/MILESTONE-3-R8-HANDOFF.json`,
`artifacts/MILESTONE-3-R8-RECEIPT.json`, `artifacts/freeze_milestone.py`,
`src/census.py`, `src/check.py`, `src/checker_eval.py`,
`src/ocaml_inventory.ml`, `src/source_replay.py`, `tests/generated.json`,
`tests/test_inventory.py`, `tests/test_lexical_scope.py`,
`tests/test_mutations.py`, and `tests/test_source_boundary.py`.
The review covered their changes. The large generated JSON was inspected as
structured data: only `rows` and `pascard_provenance` change at the top level;
92 rows change; six purpose products change result bytes. The changed
provenance fields are calls, operations, products, hosts, graph, routes and
schema. `git diff --check 614a85d^ 614a85d` passed.

The Makefile selects the R8 candidate and receipt defaults. The freeze helper
adds the evaluator hashes and records counts; it is a receipt writer, not an
independent semantic acceptance gate. The candidate worktree was clean.

**Blocking findings**

1. **P1 — The public checker accepts a coherent false source result.**

   Starting from the exact frozen candidate, the independent probe changed
   only `ox-e11:wrap:v1`'s candidate-supplied `body` argument from its terminal
   `accept\n` to `reject\n`. It recomputed the rendered result, result hash,
   length, result occurrence and graph product node. All pinned source bytes,
   source hashes, compiler-libs calls, expression trees, producer spans and
   ownership edges remained unchanged. The public checker returned:

   ```text
   independent PasCard census check: PASS (235 rows, 80 sources, 143 OCaml hosts)
   returncode=0; elapsed=19.28195433272049s; timeout=60s
   ```

   The mutated candidate SHA-256 is
   `5a80f288b0faa7f9527c81cf9b6c8f87fd34c81c3df8a89a2f506b6b599ec319`.
   This is a failure to reject, not a successful negative control.

   `check.py:28–40` replays a candidate-selected span using candidate-provided
   `ordered_arguments`. `check.py:215–238` proves no E11 actual/formal binding
   from a real invocation. Its extra checks concern the B05 product-name
   suffix and the special P3 replacement. `check.py:343–344` then installs
   the same candidate product as the expected graph product. Thus the graph
   comparison checks agreement between two candidate representations of the
   forged value. It does not reconstruct that value from the pinned source.

   Exact AST argument spans are useful syntax evidence. They do not prove
   the separately supplied dynamic argument values, invocation identity or
   resulting source occurrence. The source definition at
   `test/pascard/test_ox_e11_nongoal_negatives.ml:74–76` is a wrapper taking
   `body`; its primitive call is not itself evidence that this forged body
   was ever passed to that wrapper.

2. **P1 — The two evaluators repeat the same recipes and do not evaluate the
   emitted expression structure.**

   Parsing `source_replay.py` and `checker_eval.py` with Python `ast.parse`,
   removing their first module-docstring expression, and comparing
   `ast.dump(..., include_attributes=False)` gives exact equality. Separate
   modules prevent one direct import; they do not provide independent
   semantic validation of the same assumptions.

   Both evaluators use regular expressions to collect literals and recipes
   involving `body`, `selected`, `word`, `too_small`, `too_big`, `BigRange`,
   `BigNegRange`, `params Context`, `params ctx`, `CanonicalClaimV2` and
   `reordered` (`source_replay.py:68–166`, with the corresponding checker
   code). Neither consumes `expression_tree` to compute a product. A bounded
   adjacent control shows the shared semantic error:

   ```ocaml
   let x = String.concat "|" ["program X;"; "begin" ^ " accept"; "end."]
   ```

   OCaml's expression denotes `program X;|begin accept|end.`. Both evaluators
   return `program X;|begin| accept|end.`. They silently flatten the nested
   concatenation into separate list elements. Unsupported construction must
   remain an explicit obligation; it must not produce invented bytes.

   `census.py:202–276` still supplies the nineteen products' dynamic argument
   values through hardcoded constructions before attaching AST provenance.
   The B05 product still describes a two-argument `String.concat` using three
   entries, records the separator as two characters `\\n`, and calls its
   twelve-element list “ordered 11 line expressions” (`census.py:222–224`).
   Primitive arguments, closure inputs and nested expressions need distinct
   identities rather than this mixed argument list. Removing dispatch on a
   product ID did not remove the name and shape recipes.

3. **P1 — An underscore in a module path bypasses lexical ownership.**

   `census.py:448–456` treats a qualified path as external when any module
   component contains `_`. `census.py:509–510` returns that answer before
   looking up the visible local binding. This is a spelling rule, not an
   OCaml module-ownership rule. The actual compiler-libs-to-`ocaml_facts`
   pipeline produced these results on three small Git-pinned fixtures:

   | Fixture | Observed resolution |
   | --- | --- |
   | Local `module Cabol_pascard = struct module Pascard = struct let compile_source x = x + 1 end end`, followed by `Cabol_pascard.Pascard.compile_source 41` | `qualified-module-reference` |
   | Unbound `Unknown_pkg.Pascard.compile_source 41` | `qualified-module-reference` |
   | `module P = Cabol_pascard.Pascard`, followed by `P.compile_source "real"` | `scoped-module-alias` |

   The first is a local arithmetic function and must not become public
   compiler evidence. The second lacks evidence establishing ownership.
   Both satisfy the suffix rule used to select `public-compile` routes.
   The positive alias still works. The checker imports `census.ocaml_facts`
   at `check.py:150–151`, so its fresh parse repeats this resolver decision.

   R8 adds useful first-class-module, functor, open and same-name-alias
   fixtures. These do not cover this adjacent local-root case. Stripping an
   arbitrary qualified operation down to its last module/value components
   also does not establish the identity of `String.concat` or another
   primitive (`check.py:10–13`, `census.py:693–698`). Keep unresolved
   ownership explicit until declarations and build/interface evidence prove
   the required identity.

4. **P1 — The frozen candidate fails R8's own new source-product assertion.**

   `p3:fc01:original.expression_tree` is the empty string. The corresponding
   compiler-libs call has callee `^`; `ocaml_inventory.ml:172–178` selects
   `(^)` and `.(^)`, but omits raw `^`, which is the
   emitted longident. The canonical tree is therefore not emitted for this
   required direct producer.

   Invoking the exact assertion method
   `CensusTests.test_source_products_link_to_call_instances_or_direct_producers`
   against the hash-verified frozen JSON fails at `tests/test_inventory.py:93`:

   ```text
   AssertionError: False is not true
   ```

   The test method was called directly after loading the frozen candidate,
   without its generation setup. This preserves the reviewed artifact and
   avoids a broad rerun. The checker baseline can pass while this new
   inventory invariant fails. The missing full-suite rerun is therefore
   material, rather than only an unmeasured confidence limit.

**Empty-string fix and mutation evidence**

The added `literal and (...)` condition at `check.py:287` correctly prevents
an empty builder literal from witnessing every string. Product witnesses are
also required to be nonempty at `check.py:127`. Fresh source-byte checks on
builder literals and full graph consistency comparisons close useful R7
representation-forgery cases. These improvements do not prove actual values
or invocation links, as finding 1 demonstrates.

The two matrix methods each contain exactly nine cases. Their inspected
coverage is:

| Case | Semantic matrix | Coordinated matrix |
| --- | --- | --- |
| 1 | Swapped B05 result | Fabricated result with zero hash |
| 2 | Cross-host producer | B05 result and argument swap |
| 3 | Mass direct-construction relabel | Wrong P3 direct call |
| 4 | Omitted call and graph references | Omitted call, graph references and host counter |
| 5 | Invented public route | Forged call callee and public route |
| 6 | Invalid callback index | Invalid callback shape |
| 7 | Invented witness | Promoted unavailable route |
| 8 | Reversed producer argument spans | Missing producer graph edges |
| 9 | Wrong result producer | Same-host unrelated concat with adjusted spans/result producer |

The supplied controller outcomes are baseline PASS in 35.757s, semantic9
PASS in 247.938s, coordinated9 PASS in 249.424s, determinism PASS and freeze
PASS. I inspected the matrix implementation and verified its pinned hash;
I did not rerun these eighteen expensive checks. Several “coordinated”
cases leave dependent graph product nodes or result occurrences stale, and
the fabricated-result case uses an invalid hash. Rejection of those cases
does not establish rejection of a fully coherent source forgery. The new
E11 control changes all dependent result fields and passes the checker.

The handoff openly says it does not claim a full suite or Astra acceptance.
Its first three command entries are descriptions rather than exact commands
or raw-log references. Preserve the controller's exact commands and receipts
on the corrected freeze. No extra broad run is justified on this rejected
candidate.

No direct report or protected-ledger read was found in the inspected
generator/checker flow. The unchanged `test_no_oracle.py` only scans two files
for forbidden strings. It is not an enforced reads-denied boundary covering
imports, I/O APIs or subprocesses; no such gate was independently run here.
Determinism was controller-reported and the frozen hashes were independently
verified. Deterministic output does not establish semantic correctness.

**Bounded commands and retained evidence**

The independent probe is retained at
`/tmp/pascard-r8-independent-review/probe.py`; its source SHA-256 is
`2d93d51b38cad5abb54828f3de6d86d5f5817a425f66365a1c0004abf558f93f`.
It creates three tiny Git fixtures, calls `ocaml_facts`, compares the two
evaluators on the nested-concatenation expression, then builds the coherent
E11 forgery and invokes the public checker with `subprocess.run(timeout=60)`.
The fixture Git commands use ten-second timeouts. The exact invocation was:

```sh
cd /tmp/pascard-baseline-r4-work
python3 -u /tmp/pascard-r8-independent-review/probe.py > /tmp/pascard-r8-independent-review/probe.log 2>&1
```

The bounded checker command within it was:

```sh
python3 src/check.py --repo /Users/angerman/Projects/zw3rk/cabol \
  --pin e6827f7ef3aca40b685f08f7de10c36af280540e \
  --candidate /tmp/pascard-r8-independent-review/coherent-e11-body-forgery.json
```

The log SHA-256 is
`b3a43f429e1ae582af648af988950ffd24208b727834baaa207b2ad9840f9bb9`.
Checker stdout and stderr are retained beside it. The direct inventory-test
trace is `frozen-inventory-test.log`, SHA-256
`c7a33a75048bda75f63842a43ea4866de6624b3fb3e4dbc5079b3e3d5f0a07ba`.

The coherent forgery is reproducible without the temporary script: load the
frozen JSON; find `ox-e11:wrap:v1`; replace `accept` with `reject` in its
argument named `body`; replay through `checker_eval.evaluate` using unchanged
pinned host bytes and source span; recompute `result_b64`, `result_sha256`,
`result_bytes`, and the result occurrence's hash/length; replace its graph
node with a deep copy of the changed product; invoke the command above.
No source or AST identity is changed.

The failed inventory assertion is reproducible by importing
`tests/test_inventory.py` with `importlib.util`, assigning
`CensusTests.doc = json.loads(Path('tests/generated.json').read_text())`, and
calling the named test method directly on a `CensusTests` instance. Do not
call its generating `setUpClass` when checking the frozen artifact.

**Smallest next work order**

1. Add the coherent E11 false-body negative, unchanged E11 positive, nested
   string-concatenation positive, unsupported-expression refusal, local
   underscore-root negative, unknown-root negative and valid alias positive
   as paired bounded regressions. Preserve the exact failing artifacts.
2. Emit a lossless located expression structure for the required producers,
   including raw `^`, and make evaluation consume it. Bind dynamic values
   through actual declaration, invocation, formal/actual and consumer
   identities. Keep primitive inputs separate from closure environments and
   nested operations. Remove product, identifier and literal-shape recipes.
3. Reconstruct products and producer/consumer edges in the checker from
   pinned source and proved invocation arguments. Do not install candidate
   products as trusted expected products. Restore independent producer
   selection for resolved calls: R8's diff removes that comparison while
   retaining it only on the direct branch. Fail closed with located open
   obligations when evaluation or ownership is unsupported.
4. Resolve visible local modules before external ownership; replace the
   underscore and suffix rules with declaration/build/interface evidence.
   Share a neutral compiler-libs fact format if useful, but validate the
   semantic derivation independently of generator decisions.
5. Run the corrected bounded positives/negatives and the frozen inventory
   assertion first. Only after those pass, schedule baseline, both complete
   mutation matrices with coherent dependent fields, enforced input-boundary
   controls, determinism, freeze and the full scratch suite. Record exact
   commands, timeouts, exit codes, hashes and unrun dependencies; obtain a
   fresh independent review before accepting the new freeze.

Keep all declared larger obligations open: remaining finite builders and
formatter outputs, actual/formal and callback resolution, the 29,273
unresolved call contexts, assertion contracts, purpose/ABI/runtime and
publication evidence, generated/effective hosts, installed clients,
Dune/interface ownership, reads-denied enforcement, full reproducible
freeze and Stage-0 consumer dispositions. Inventory presence is not runtime
or language-surface acceptance. Nothing here authorizes compatibility
aliases, spelling-based language behavior, ledger promotion, push or deploy.

Only this review report is authorized for a controller commit. The protected
ledger was read solely to verify its required working-tree hash, which
remained `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.

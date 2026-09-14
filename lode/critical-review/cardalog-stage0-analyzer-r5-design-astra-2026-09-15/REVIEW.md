# CardaLog Stage 0 analyzer R5 — Astra design review

The snapshot needs structural corrections before more source-builder cases are added. The reviewer verified all three supplied hashes. This is design feedback, not acceptance.

1. **P0: Stop false exactness and preserve unresolved calls.**

   Analyzer lines 262–306 walk every binding using the final file environment. Unknown parameters can retain captured bindings. Lines 308–321 delete every dynamic occurrence at a sink span if any exact occurrence exists there.

   Executable probes confirmed:

   | Input | Snapshot result | Required result |
   |---|---|---|
   | Bind `source="OLD"`, parse it, then bind `source="NEW"` | Exact `NEW` | Exact `OLD` |
   | Outer `source="OUTER"`; wrapper parameter `source`; call with `Sys.getenv` | Exact `OUTER` | Unresolved actual input |
   | Same wrapper called with `"KNOWN"` and `Sys.getenv` | Only exact `KNOWN` remains | Preserve both call contexts |

   Use lexical binding identities and sequential structure environments. Every formal must shadow its outer binding, including when its value is unknown. Keep static sink identity separate from call-context identity. Deduplicate source payloads without deleting their consuming calls.

2. **P0: Replace the three inconsistent application binders with one binder.**

   Relevant lines: 54–57, 165–176, 267–300.

   The snapshot drops non-variable parameter patterns, mishandles optional arguments, walks unsaturated functions, and cannot propagate general curried applications. The “curried-call” branch at 286–300 is unreachable: its enclosing pattern already requires `fn` to be an identifier.

   Confirmed:

   ```ocaml
   let wrapper ?(source = "DEFAULT") () = Syntax.parse source
   let case = wrapper ~source:"ACTUAL" ()
   ```

   This records exact `DEFAULT`.

   ```ocaml
   let wrapper tag source = Syntax.parse source
   let case = (wrapper "tag") "ACTUAL"
   ```

   This remains dynamic.

   Represent remaining parameters and captured actuals explicitly. Distinguish omitted optional arguments, supplied `~x:v`, and forwarded `?x:option`. Apply defaults only at OCaml’s optional-argument elimination point. Preserve unknown positional arguments instead of filtering them out. Bind tuple, constraint, alias, wildcard, and constructor patterns without shifting subsequent arguments.

3. **P0: Make sink discovery lexical and independent of evaluation.**

   Relevant lines: 66, 182–216, 224–227, 259–306.

   Sink recognition prefers spelling over lexical identity. Qualified lookup falls back to the final name component. The structure walk visits only top-level value bindings.

   Probes confirmed:

   - Local function aliases, nested module bodies, local modules, local opens, and `Pstr_eval` each produce **zero occurrences**.
   - An unrelated `module Syntax = struct let parse ... end` produces a false CardaLog sink.
   - `Syntax.parse External.source` resolves to an unrelated local `source`.

   First collect all applications and lexical environments across structures, modules, expressions, and patterns. Resolve aliases to symbol identities. Never strip qualification as a fallback. Respect declaration order and shadowing for modules and opens. Unsupported resolution must produce an explicit unresolved edge.

4. **P1: Separate source bytes, product provenance, and external inputs.**

   `source_registry` at 229–239 classifies `Planner.analyze` as accepting a source string. Its pinned interface is:

   ```ocaml
   val analyze :
     bounds:finite_bound list -> Checked.program -> (t, error) result
   ```

   Conversely, the actual string consumer `Planner.plan_source` is absent from `sink_info`.

   The report contains **45 `typed-ast-product` records, 35 `test-source-boundary` records, and 24 `library-source-boundary` records**. These are not equivalent closure outcomes.

   Concrete report errors:

   - `test_bounded_auth.ml:32`, argument `(read fixture)`, is called a test-helper parameter with no finite producer. Lines 24–32 define a concrete fixture path and read it.
   - `test_ox_h11_prolog_nongoals.ml:485`, argument `checked`, is classified as a test source boundary even though it is a `Checked.program`.
   - `test_checked.ml:253`, argument `[ declaration; query ]`, constructs a Syntax AST directly; it must not inherit an assumed “preceding parser” provenance.

   Add product tokens such as `Parsed(source-origin)` and `Checked(parsed-origin)`, plus explicit direct-AST origins. Connect consumers to producer edges. Infer public external input only from an identified exported/API or CLI boundary, not from failure to find an in-file literal.

5. **P1: Remove unsound evaluator shortcuts.**

   Relevant lines: 70–73, 98–164.

   Confirmed: a match whose first matching case has guard `false` evaluates that case and reports its bytes as exact.

   Other concrete defects:

   - `render_auth_source` at 124–140 duplicates project logic by function spelling. A probe defining `render_auth_source () = "ACTUAL"` instead produces the hardcoded 381-byte authorization program.
   - Missing/unknown supplied `layout`, `variable`, and other values can select defaults.
   - `replace_once` assumes positional `base, needle, replacement`; pinned helpers use `~needle ~replacement haystack`.
   - Several branches compress away unknown arguments before selecting positions.
   - The original integer spelling is reused for `%d` and `string_of_int`; this cannot correctly render hexadecimal or underscore-containing OCaml integer literals.

   Keep a small, explicit exact-evaluation domain. Unsupported operations return a reasoned unresolved value. Primitive summaries must bind to resolved library symbols. Project builders should be evaluated from their pinned definitions or replayed by a reviewed adapter bound to their exact definition hash.

6. **P1: Implement dependency resolution and call propagation as a worklist.**

   Lines 335–337 perform two passes and export only `canonical_source` from five hardcoded filenames. This is not cross-file constant/function resolution or a fixed point.

   Index module exports from the pinned build mapping. Resolve references on demand. Propagate abstract arguments through a worklist keyed by function identity and call context. Handle recursive dependency cycles explicitly; do not recursively re-enter indefinitely or silently lose recursive edges.

   Finite `List.iter`/`List.map` inputs need callback parameter binding. The current `List.iter` probe with `["ONE"; "TWO"]` records only a dynamic sink. This directly affects the finite layout/order matrices in `test_bounded_auth.ml`.

7. **P1: Bind every read and assembly to pinned provenance.**

   `read_path` at 20–30 accepts arbitrary existing paths and reads the live filesystem. Relative `port_path` results are interpreted against process cwd. `Filename.concat` can invent `<root>` from an unknown base.

   Route reads through a pinned blob manifest using normalized repository paths, commit identity, and verified hashes. Missing manifest entries remain unresolved. Resolve sanctioned test path selectors from their recorded configuration; never guess an unknown root or substitute a live checkout file.

   The report claims **171 zero-gap hosts**, while **9 assembly records** have `replay.status = "typed-external-contract"`. Examples include:

   - `assembled:src/cardalog/fc03_fixture_plan.ml:source-for-a-b-threshold-2`
   - `assembled:test_scriptcontext:narrow-malformed-56`

   Their asserted result hashes do not establish assembly closure. Also, replaying an already claimed result as a literal verifies payload storage, not its derivation. Require a replayable dependency recipe tied to its consuming call, or retain an unresolved assembly dependency.

The smallest robust closure method is a **static application inventory plus demand-driven source provenance**, not a general OCaml interpreter:

- Collect lexical symbols, applications, source argument slots, and exported boundaries first.
- Follow only values that can reach registered source arguments.
- Support exact literals, pinned reads, required pure string/list operations, closures, and finite callback inputs.
- Carry parser/checker/planner products as provenance tokens.
- Use narrowly reviewed, hash-bound execution adapters for unsupported deterministic builders or pretty-printers.
- Retain every unsupported edge as an owned unresolved dependency. Fail closure whenever an internal dependency remains.

The first regression suite should include all confirmed probes above, plus paired tests for optional forwarding/defaults, reordered labels, partial aliases, unknown argument positions, finite tuple-pattern callbacks, cross-file dependency chains/cycles, pinned-read drift, and two equal-byte calls with different outcomes.

Verification: compiled the immutable snapshot using `ocamlfind ocamlc -package compiler-libs.common,yojson,str -linkpkg`; exit 0. Ran 17 bounded scratch probes. No repository files were edited. Probe evidence is retained at `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r5-design-probes-ca3wh2qt`.

**REJECT — R20 still loses real call obligations, invents external origins,
and authenticates nonexistent exports. Ordinary literal contents can suppress
an obligation in both producer and checker.**

The 32 focused/lexical tests pass. The seven-row non-OCaml control passes and
all eighteen negative row controls reject. These checks do not establish the
source-derived obligation set. Direct producer and fresh `_checker_facts`
checks on 116 tiny hosts find nine exact-set divergences, plus shared errors
that agreement cannot detect.

Keep this candidate outside full inventory/checker, mutation, determinism,
refreeze, corpus, integration, and heavyweight build gates. The fresh finite
product replay timed out at 60 seconds and is **inconclusive**. It was not
retried. Earlier nineteen-product evidence is historical only. The earlier
heavy R9/source-boundary timeouts remain inconclusive and were not rerun.

This review used bounded tiny Git fixtures, function-level checks, two scratch
inspector builds, and small OCaml compile/run controls. It did not modify the
candidate or ledger. The locked five-language goal, applicable Stage 0 work
orders and baseline census contract, Phase 8 authority, global/project agent
instructions, and R19 Astra report govern this decision. No applicable
`CONTEXT.md` was found along the candidate or report paths.

**Identity**

| Item | Identity |
| --- | --- |
| Candidate / branch | `/tmp/pascard-baseline-r4-work` / `master` |
| R20 candidate | `67b6ae49f3300d735472f9e91c0b7f5f8e74dff8` |
| R20 tree | `268315584766377fadd64c6d54a74707da350856` |
| Red commit | `5f68a71b59067f6b8885fc3a8f64e499d33314de` |
| R19 base | `0a956865708de09ba07b0d0f5b4bf2321c42990e` |
| Pinned CABOL source | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Controller during review | `de344aee87e2f41db1b4ce4a1c86008d2990e432` |
| `src/census.py` SHA-256 | `106aadfdfb00733ceeaf61ead3830a89418335f612d028d283365da77fa8db91` |
| `src/check.py` SHA-256 | `877937ac87e537f15660643ee7bb742a9e054efc2341648aa5920d575cc67287` |
| `src/ocaml_inventory.ml` SHA-256 | `93038227b01f0a590f887a6218758bffbbfa82f8543dd0f82d10b0ae4d991bfc` |
| `src/source_replay.py` SHA-256 | `ff7acefd56658ddcbcd9823d92bc6508666f2d3b986105d088c357663531df8d` |
| `src/checker_eval.py` SHA-256 | `856bb0953adf1131c8d4f424460750f8eae212bb32865315ee09cebb1277992e` |
| Existing inspector SHA-256 | `4a200358718e385ef51d451f07b07a26e1446c36e0206cbc3ecac76eaf963cca` |
| Protected ledger SHA-256, before and after | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The range changes five source files and adds `tests/test_r20_corrections.py`.
`git diff --check 0a95686 HEAD` passes. A scratch inspector built from the exact
candidate with OCaml 5.3.0 produces identical wire bytes to the existing
executable on all 116 hosts: 150,359 bytes, SHA-256
`37c1e5d12ac8d5471db20b0f5f43e2f683cb33e47a65f3641580908b530af29d`.
This is a bounded inspector identity check, not a sealed reproduction gate.

**P1 — Literal payloads still control structural decoding.**

This valid OCaml source executes the external function, but both reconstructions
produce an empty obligation set and accept a measured row:

```ocaml
type t={note:string;compile:string->string}
let c={note="(";compile=Cabol_fake.Pascard.compile_source}
let {compile;_}=c
let x=compile "x"
```

The missing call is at `127:138`. Changing only the note to `"ordinary"`
restores the obligation (`134:145`). A note containing `")"` also suppresses
it, as does the ordinary OCaml quoted string `{|ordinary|}` (`136:147`).
All four programs compile and return `external` with the same separately
compiled external stub. The original R19 record-literal injection control
now passes; literal safety as a whole does not.

The generic decoder counts parentheses inside literal payloads as structural
delimiters (`src/source_replay.py:148–175`; the new copy in
`src/checker_eval.py:90–115` does the same). The `"("` control produces
`located expression has trailing bytes`. Quoted OCaml strings are handed to
Python `ast.literal_eval` at `source_replay.py:99,107`, producing
`located literal is not textual`. Both ownership analyses swallow these
failures and treat them as no origin. A decoding failure must not authenticate
an empty expected set. Use a structurally framed, literal-safe wire format
and retain an exact open obligation when reconstruction is incomplete.

**P1 — Record projections and binding composition remain incorrect.**

The direct field route still loses a real call. With a record containing one
external function and one local identity:

| Control | Span | Producer | Fresh checker | Required result |
| --- | --- | --- | --- | --- |
| `c.compile "x"`, external field | `143:156` | empty | dependency | dependency |
| `c.other "x"`, local sibling | `143:154` | empty | dependency | empty |
| Destructure the same record and call `other` | `167:176` | dependency | dependency | empty |
| External field through one record alias | `96:109` | empty | dependency | dependency |
| External field inherited by record update | `133:146` | empty | dependency | dependency |
| Local component through two tuple aliases | `99:104` | dependency | dependency | empty |
| Function parameter shadows external name; call containing function | `86:102` | dependency | dependency | empty |
| Function-case binder shadows external name; call containing function | `116:139` | dependency | dependency | empty |
| Local `let` shadows external name inside called function | `92:96` | dependency | dependency | empty |
| Array pattern binds external function | `60:71` | empty | empty | dependency |
| Lazy pattern binds external function | `62:73` | empty | empty | dependency |

Small OCaml compile/run controls confirm every expectation in this table.
Shared incorrect sets pass the exact ownership validator. Missing shared
sets also pass with an empty measured row; false dependencies are required
by the checker, so deleting them is rejected.

The record decoder stores `field(compile` as the label instead of `compile`
(`source_replay.py:168`, `checker_eval.py:108`). The retained parsed tree in
`wire-diagnostics.json` shows the wrong label directly. Projection lookup
therefore finds no field. Pattern selection then falls back to the whole
record (`census.py:1161–1167`, `check.py:592–602`), allowing an external sibling
to contaminate a local binding. The checker additionally walks all names
inside the callee projection and resolves the whole record at
`check.py:676–679`; the producer's corresponding name walker does not walk
projection nodes. That explains the direct field divergences.

Alias projection resolves only one base before that whole-tree fallback.
Containing-function analysis resolves body references at the value's start,
where inner parameter/case/let binders are not visible. The new case records
fix a direct call inside the case, but not the containing-function origin.
`emit_pattern_bindings` still omits array binders. A lazy binder retains only `node(expression)` for its lazy RHS, so its
valid external origin is lost. These need
structural declaration identities and scoped component origins, not additional
whole-tree name searches.

**P1 — Local module identity and open/include order remain lossy.**

| Valid source form | Span | Incorrect result in both reconstructions |
| --- | --- | --- |
| Outer local `P`, inner `let module P` exports external function | `125:138` | empty measured set |
| Outer external `P`, inner `let module P` exports local identity | `125:138` | false dependency |
| Local `P.compile`, external `P.Q.compile`; call `P.Q.compile` | `108:123` | empty measured set |
| External `P.compile`, local `P.Q.compile`; call `P.Q.compile` | `108:123` | false dependency |
| Outer local value; later `open P` supplies external value | `95:106` | empty measured set |
| Outer external value; later `open P` supplies local value | `95:106` | false dependency |
| `open P` external, followed by `open Q` local | `122:133` | false dependency |
| Outer local value; later `include P` supplies external value | `98:109` | empty measured set |

Actual OCaml runs confirm all eight cases. Each shared incorrect set passes
the fresh ownership validator. The R20 alias/open/include test uses external
origins on both sides of its nested shadow, so it cannot detect reversal.
Its one unqualified call is after both `open` and `include`.

The resolver still discards the resolved local-module identity when retaining
the surface callee (`check.py:486`, corresponding producer loop). Obligation
reconstruction then chooses the first module with the surface head and drops
intermediate path components (`census.py:1187–1194`, `check.py:623–629`).
Thus `P.Q.compile` can select `P.compile`. Open/include handling prefers any
visible ordinary binding before considering the later open/include, and
unions origins from visible opens without implementing their shadow order
(`census.py:1245–1264`, `check.py:645–665`).

Direct local aliases, independent open/include forwarding without competing
bindings, same-module value shadowing, nonrecursive binding-group controls in
both directions, direct match guards, and a direct function-case shadow now
pass. Two retained duplicate-structure-module probes and an ill-typed nested
application are retained as raw observations only; they are excluded from
semantic findings. The nested shadows in the table use valid local modules.

**P1 — Dune exports are authenticated by raw text and incomplete prefixes.**

The new export functions use a line regex over raw `.ml`/`.mli` text
(`census.py:428–448`, `check.py:204–218`). They do not parse declarations,
comments, strings, scopes, signatures, or exported module paths. Both producer
and checker authenticate all of these nonexistent calls with zero obligations:

| Library evidence | Incorrectly authenticated call | Span |
| --- | --- | --- |
| `let compile_source` occurs only inside a multiline comment | `Comment_export_lib.Public.compile_source` | `6:50` |
| Same text occurs only inside a quoted string | `String_export_lib.Public.compile_source` | `6:49` |
| Value is inside `Public.Nested`, not `Public` | `Nested_leak_lib.Public.compile_source` | `6:47` |
| `val compile_source` occurs only in an interface comment | `Interface_comment_lib.Public.compile_source` | `6:53` |
| `Public.Nested` exists but exports only `actual` | `Nested_missing_lib.Public.Nested.compile_source` | `6:57` |
| No source or generator establishes any member | `Source_free_lib.Never_exists.compile_source` | `6:53` |
| Explicit wrapper exports only `Public` | `Explicit_wrapper_interface_lib.Hidden.compile_source` | `8:64` |
| Wrapper `.mli` exports only `Public` | `Wrapper_signature_lib.Hidden.compile_source` | `8:55` |

The exact ownership validator accepts each row and its empty measured set.
The source-free wrapper fallback remains at `census.py:540–543` and
`check.py:249–250`. It is not export evidence. When a source module is found,
its one-level export name becomes a prefix that authenticates arbitrary
unverified descendants. Explicit wrapper sources and their interfaces still
do not restrict the generated member set. Dune explicitly permits the wrapper
module to select its exposed interface. See the
[Dune library reference](https://dune.readthedocs.io/en/stable/reference/dune/library.html).

The same regex fails to authenticate ordinary real exports declared with
`let rec`, a tuple pattern, a second declaration on the same line, or `include
struct`. It also places a same-named wrapper's own values below an extra
wrapper component. Those cases remain open rather than gaining false closure,
but they show that the replacement is not an exact export reconstruction.
The direct `.mli` value control passes.

Default absent members, nonexistent explicit modules, private/excluded/empty
sets, default private sets, ordinary wrapped/unwrapped values, nested ordered
sets, stanza ownership, host `:standard`, and identical internal/public
identity controls pass. The last two repair specific R19 divergences.
An actual Dune include remains an open dependency, not supported resolution.
No Dune build or installed-client qualification is claimed.

**Remaining producer/checker disagreements and public validation**

Five record/projection hosts disagree as shown above. Four retained Dune
contexts also disagree: embedded `%{profile}` inside a comparison operand,
`(wrapped "false")`, `(wrapped auto)`, and `(enabled_if "true")`. The producer
authenticates their calls; the checker requires dependencies. The embedded
variable bug remains the producer's `startswith("%{")` check at
`census.py:382`. Dune comparisons use templates; see the
[Dune Boolean language reference](https://dune.readthedocs.io/en/stable/reference/boolean-language.html).
The quoted/unsupported controls establish disagreement, not an unverified
claim that each context is valid in the pinned Dune version.

Fresh checker facts were reconstructed with producer `ocaml_facts`,
`_dune_host_roots`, and `_dune_library_declarations` simultaneously replaced
by raising sentinels. All seven batches were unchanged. This proves separation
from those producer entry points, not independence from the shared structural
decoder or correctness of the copied decisions. No checker exception occurred.

The public local-module rule is fixed: the actual loop at `check.py:923–928`,
extracted from its AST and executed against fresh tiny facts, accepts the
correct local-module dependency. Its missing-call negative rejects. The lazy
callee and callback exact-set divergences from R19 also now agree. No full
public checker run is claimed.

**Tests, products, and evidence**

The original red commit's five methods all fail. One red is invalid evidence
for its named nonrecursive binding bug: it declares `let external`, which is
an OCaml syntax error. The inspector confirms `ERROR Syntaxerr.Error(_)`.
Green replaces it with a valid paired binding-group example and checks the
exact `run "group"` span. Between red and green, the record/guard count changes
from two to three, and two methods are added. Thus five failing original red
methods followed by seven passing green methods is not an unchanged-test
red/green replay. This review separately checks the relevant exact sets.
The field test destructures a record; it does not test direct field projection.
The new function-case test does not call the containing function.

All 32 R15–R20 focused/lexical methods pass. The independent non-OCaml probe
covers OCaml, Markdown, Dune, grammar, lexer, Pascal, and an empty interface.
Its eighteen cross-host/content, false-open-status, and malformed-entry
negatives reject. These row protections cannot correct a wrong expected set.

The command that recomputes all nineteen finite products from the pinned
source was terminated by its 60-second wall-clock limit before product
completion output. No fresh product byte/hash/length equality is established.
The controller directed no retry. The R19 nineteen-product equality result
remains historical and is not promoted to R20 evidence.

Evidence is retained in `/tmp/pascard-r20-independent-review/`, including
pinned fixture repositories, full source, producer facts, fresh checker facts,
rows, exact dependency sets, validator errors, compiler outputs, inspector
comparison, commands, timings, identity records, and `evidence_manifest.json`.
Probe exit 0 means observations were recorded, not that the candidate passed.

Unless stated otherwise, commands below use:

```text
python3 -B /tmp/pascard-r20-independent-review/bounded.py SECONDS LOG COMMAND...
```

The wrapper terminates only its own process group. Git/compiler subprocesses
inside the independent probes also have ten-second limits. Existing Make test
and census targets run broader gates, so focused methods are invoked directly.

| Command after prefix | Bound | Result / elapsed |
| --- | ---: | --- |
| `python3 -B -m unittest -v tests.test_r15_corrections tests.test_r16_corrections tests.test_r17_corrections tests.test_r18_corrections tests.test_r19_corrections tests.test_r20_corrections tests.test_lexical_scope` | 45 s | 32 pass; exit 0; 16.964 s |
| `make -C /tmp/pascard-r20-independent-review/red build` | 30 s | exit 0; 1.612 s |
| `make -C /tmp/pascard-r20-independent-review/green build` | 30 s | exit 0; 1.186 s |
| `python3 -B -m unittest -v tests.test_r20_corrections` in red archive | 30 s | five expected failures; exit 1; 3.497 s |
| `python3 -B -u probe.py calls` | 40 s | 20 controls; exit 0; 4.901 s |
| `python3 -B -u additional_probe.py calls` | 40 s | 26 controls; exit 0; 5.634 s |
| `python3 -B -u probe.py dune` | 40 s | 16 controls; exit 0; 7.119 s |
| `python3 -B -u additional_probe.py dune` | 40 s | 15 controls; exit 0; 7.228 s |
| `python3 -B -u local_shadow_probe.py` | 25 s | five controls and five compile/run checks; exit 0; 3.801 s |
| `python3 -B -u new_probe.py calls` | 35 s | 18 controls; exit 0; 3.438 s |
| `python3 -B -u new_probe.py dune` | 40 s | 16 controls; exit 0; 5.095 s |
| `python3 -B -u semantic_controls.py` | 30 s | 25 compile/run controls; exit 0; 10.869 s |
| `python3 -B -u exact_probe.py` | 45 s | independence, 116 exact sets, inspector comparison, public loop; exit 0; 20.874 s |
| `python3 -B -u non_ocaml_checker_probe.py` | 30 s | seven rows, eighteen negatives; exit 0; 1.874 s |
| `python3 -B -u /tmp/pascard-r14-independent-review/products_probe.py` | 60 s | **timeout; exit 124; 60.016 s; inconclusive** |
| `git diff --check 0a95686 HEAD` | small read-only check | exit 0 |

Paths in the probe commands are relative to the evidence directory; the
bounded wrapper logs retain their exact absolute invocations. The candidate
remains at the reviewed commit with a clean status. The ledger's pre-existing
modification is preserved and its byte hash is unchanged. No push occurred.

**Smallest next correction**

Keep work in the same isolated lane. First add paired, compiler-valid exact-set
tests for the counterexamples above, including direct projections and opposite
shadow origins. Repair literal framing and decoding failure handling, then
resolve component origins and module paths through exact declaration identities
and ordered environments. Replace regex export authentication with parsed
module/interface exports; remove unproved source-free prefix ownership.
Reconcile the remaining Dune context rules. Preserve the working row/content
negatives and finite-product bytes. Obtain fresh immutable review of those
bounded fixes before any broader census or qualification run. The incomplete
fresh product replay is a separate unclosed check, not a reason to broaden
execution while source correctness is already rejected.

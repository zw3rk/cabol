**REJECT — R21 still cannot establish the exact source-derived obligation set.
It regresses ordinary destructuring, retains incorrect module identities and
wrapper exports, and adds a literal-dependent producer exception.**

The focused checks pass: 17 R19–R21 test methods and four lexical methods,
**21 total**. The writer's reported “19 focused” count has no supplied module
list and remains unreconciled. Seven non-OCaml control rows pass; all eighteen
negative row controls reject. These protections do not correct an incorrect
expected set.

Direct checks cover 116 retained and 22 new tiny hosts. There are five unequal
returned producer/checker sets, plus one valid host where the producer raises
and the checker requires nothing. Several other hosts have matching but wrong
sets that the ownership validator accepts. Twenty-four small OCaml compile/run
controls and nine module/interface compile controls confirm the semantic
counterexamples below.

Keep the candidate outside full inventory/checker, mutation, determinism,
refreeze, corpus, integration and heavyweight build gates. **No R21 finite
product replay was run.** R20's 60-second product timeout remains inconclusive;
earlier nineteen-product equality is historical evidence only. This review
does not authorize a wider run or a build lease.

**Authority and identity**

This decision follows the locked five-language goal, Stage 0 work orders,
`IMPLEMENTATION-WORK-ORDERS.md` baseline census contract, relevant Phase 8
authority, applicable agent instructions, and the R20 Astra report. No
applicable `CONTEXT.md` was found along the candidate or report paths. The
review used only tiny fixtures, function-level reconstruction, scratch
inspector builds and small compiler controls. It did not modify the candidate
or ledger.

| Item | Identity |
| --- | --- |
| Candidate / branch | `/tmp/pascard-baseline-r4-work` / `master` |
| R21 candidate | `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f` |
| R21 tree | `6f6b30a3cbdcadfa371ef5d5fc596a12d08aa7f1` |
| Red commit | `4045540` |
| R20 base | `67b6ae49f3300d735472f9e91c0b7f5f8e74dff8` |
| Pinned CABOL source | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Controller at review start | `bcf8128248b8f2a40b9e9cf181f6a31e1209ab0a` |
| `src/census.py` SHA-256 | `2d13b6a023a319b723f9c9dcf1956ada26e1e406980cde584e6046826ba27323` |
| `src/check.py` SHA-256 | `7558731ff55bf7ee663e15f04332211fefed24b6241342611acfa0e6548ac67d` |
| `src/ocaml_inventory.ml` SHA-256 | `fc11d2e91635c598d7f9cc32eb93fd13b30922a377cf71023ebd7bbe6dbda90c` |
| `src/source_replay.py` SHA-256 | `5b3928012cf96de17dc4f500afd5f9e3463b12c8780a26484e0fab127f8dc5a5` |
| `src/checker_eval.py` SHA-256 | `a121967368f529beccd242575340ffe83bb9fd83c6f933c40e167ebee90e61b9` |
| Existing inspector SHA-256 | `5011843998a57f4d2cd5d878c5a2897b7e9c9e17d91ff0f93223304282d05142` |
| Protected ledger SHA-256, before and after | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The range changes five source files and adds the R21 test file. The candidate
remains clean at the reviewed commit. A scratch inspector built from the exact
candidate with OCaml 5.3.0 matches the existing executable's wire bytes on all
138 hosts: 151,113 bytes for the 116 retained hosts, plus 24,014 bytes for the
22 new hosts. This is a bounded inspector identity check, not a sealed product
or determinism gate. `git diff --check 67b6ae4 HEAD` passes.

**P1 — Component selection now erases ordinary external bindings.**

Both reconstructions produce an empty measured set for this valid source:

```ocaml
let compile, n = Cabol_fake.Pascard.compile_source, 0
let x = compile "x"
```

The missing call is `62:73`. A separately compiled external stub returns
`external`, proving the origin. The fresh ownership validator accepts the
empty set. R20 retained the obligation.

The same regression affects these independently compiled forms:

| Form | Missing call span |
| --- | --- |
| `let Some compile = Some external_function` | `66:77` |
| `let {compile} = {compile=external_function}` | `113:124` |
| Match a `Some external_function`, then call the case binder | `74:85` |
| Match guard calls the externally bound case binder | `97:108` |
| Constructor containing a tuple of functions | `79:84` |
| Tuple destructuring through an alias | `99:104` |
| Nested tuple destructuring | `89:94` |

The exact sources, facts and sets are retained in `calls.json`,
`additional-calls.json` and `local-shadow.json`. Each listed shared empty set
passes the fresh validator. The compiler controls execute the external stub.

The inspector already selects the component when it emits a tuple,
constructor or record binding, but also emits the path to that component
(`ocaml_inventory.ml:288–319`). For example, `compile` has a tree containing
only the external variable and `origin_path=/tuple:0`. R21 applies that path
again, then returns false when selection fails (`census.py:1272–1280`;
`check.py:698–707`). Removing the previous whole-tree fallback therefore
introduces false closure instead of establishing a consistent representation.

The new direct array and lazy controls pass. An array alias does not:

```ocaml
let a = [| Cabol_fake.Pascard.compile_source |]
let [| compile |] = a
let x = compile "x"
```

Both sets are empty; the local-function array control is also empty. The
external program returns `external`. `Ppat_array` substitutes a parameter
placeholder when the RHS is not literally `Pexp_array`
(`ocaml_inventory.ml:323–331`), discarding the alias origin. The analogous
existing tuple-alias cases also remain wrong.

A local function `let fst (_,b)=b` applied to a tuple whose second component is
external is another valid missed call (`78:90`). The opposite local-component
control passes. Do not infer standard projection semantics or safe local
ownership from a callee's spelling; preserve the application and argument
origin obligation when that flow is unresolved.

**P1 — Literal framing is incomplete and literal bytes are decoded wrongly.**

The R21 literal test passes because failed parsing of a component-bearing
binding now returns true. It does not prove that the record was decoded.
Both structural parsers still raise `located expression has trailing bytes`
on a record containing `note="("`. The generic enclosing-node scanner still
counts payload parentheses before the framed literal parser can consume them
(`source_replay.py:163–192`, corresponding `checker_eval.py` loop).

Two valid controls expose the consequences:

| Control | Producer | Fresh checker |
| --- | --- | --- |
| Record has `note="("` and a local identity function; destructure and call it at `104:115` | False dependency | Same false dependency; validator accepts it |
| Record has `note="("` and the external function; call `c.compile "x"` at `109:122` | Unhandled `ValueError` | Empty required set |

Both programs compile. They return `x` and `external`, respectively. The
producer exception comes from the new projection alias traversal calling
`_tree_nodes` without handling its error (`census.py:1339`). The checker
swallows that parse failure and loses the call. The retained plain, quoted,
opening/closing-parenthesis external destructuring controls now produce
obligations, but this agreement does not establish literal-safe structure.
The retained literal injection controls remain negative; they do not cover
these failures.

The new frame decoder uses Python `ast.literal_eval` on OCaml
`String.escaped` payloads (`source_replay.py:81–89`,
`checker_eval.py:39–47`). Their numeric escape conventions differ. For a
literal `"\255"`, OCaml emits byte `ff`, while both decoders produce U+00AD.
For `"é"`, OCaml emits `c3a9`, while both decoders return the characters
represented by Python `\x0195\x0e9`. Small compiler executions confirm the
actual bytes. No product replay is needed to establish this decoder error;
no claim about the unrun nineteen-product output is made.

**P1 — Module identity remains wrong; a new field-lambda disagreement remains.**

R21 repairs the retained ordinary open/include ordering cases, including an
outer binding shadowed by a later open, two competing opens, and a later
include. It also repairs parameter, function-case and inner-let contamination
in the retained containing-function examples. The valid nonrecursive binding
group controls still pass in both directions.

The R20 module identity failures remain unchanged:

| Valid form | Span | Incorrect result in both reconstructions |
| --- | --- | --- |
| Outer local `P`; inner `let module P` exports external function | `125:138` | Empty measured set |
| Outer external `P`; inner `let module P` exports local identity | `125:138` | False dependency |
| Local `P.compile`; external `P.Q.compile`; call `P.Q.compile` | `108:123` | Empty measured set |
| External `P.compile`; local `P.Q.compile`; call `P.Q.compile` | `108:123` | False dependency |

All four compile/run controls confirm the opposite result. Each shared
incorrect set passes the validator. Reconstruction still selects the first
surface head and final value name rather than following the resolved module
identity through every component (`census.py:1299–1307`, corresponding
`check.py` branch). No duplicate structure-module program or ill-typed
application is used to establish these findings.

The new checker projection shortcut creates an additional disagreement:

```ocaml
type t = { compile : string -> string }
let run = Cabol_fake.Pascard.compile_source
let c = { compile = (fun x -> run x) }
let x = c.compile "x"
```

The compact retained fixture's producer set is `{run x@97:102,
c.compile "x"@111:124}`; the checker requires only `{run x@97:102}` and rejects
the producer row. The program returns `external`. The early lambda branch at
`check.py:807–812` searches literal qualified variables, then returns before
resolving the captured alias. Direct external/local field calls, record
aliases and inherited record-update fields now pass their retained controls.

**P1 — Implementation and interface exports are still not exact.**

Compiler-libs parsing fixes several previous implementation-text false
exports: multiline comments, quoted strings, nested values exposed at the
wrong level, and nonexistent nested members now stay open. Ordinary `let rec`,
tuple declarations, second declarations on one line and `include struct`
exports now resolve. Direct interface values and nested signature values also
resolve in their controls.

However, the parsed implementation export collector ignores lexical value
scope and nested signature restrictions. It authenticates all three of these
nonexistent exports with no obligation:

| Implementation form | Falsely authenticated member of `Public` |
| --- | --- |
| `let actual = let compile_source x=x in compile_source "x"` | `compile_source` |
| Local `let module Private = struct ... end` inside a value | `Private.compile_source` |
| `module Nested : sig val actual : int end = struct ... end` | Hidden `Nested.compile_source` |

The source units compile. Separate host compilation rejects every member as
unbound. The collector's containment walk records values whenever no enclosing
module is found, without requiring top-level value scope; the collected scope
field is unused (`census.py:518–538`, `check.py:280–300`). Parsed declarations
alone are not the exported view of a module.

Interfaces are still processed by a hand-written token scanner rather than
the OCaml parser (`census.py:24–65`, `check.py:11–52`). Both reconstructions
authenticate `Public.compile_source` found only in either of these valid
interface comments/attributes:

```ocaml
[@@@ocaml.doc {|val compile_source : string -> string|}]
val actual : int
```

```ocaml
(* "*) val compile_source : string -> string " *)
val actual : int
```

They also authenticate `Public.M.compile_source` when the only declaration is
inside `module M : sig module type T = sig val compile_source : string ->
string end end`. All three interface/implementation pairs compile, and the
corresponding host calls reject as unbound. The exact ownership validator
accepts all six new false-export rows and their empty measured sets.

The real `include sig ... end` interface export and implementation module
alias export go the other way: they remain open although independent host
compilation succeeds. The same-named wrapper's own value remains incorrectly
placed below an extra wrapper component.

R20's explicit wrapper implementation restriction, wrapper `.mli` restriction,
and source-free wrapper fallback also remain broken. Hidden modules and a
nonexistent member of a library with no established source or generator still
receive empty measured sets. R21's test named for wrappers excludes `Hidden`
via `(modules Public)`; it does not test a wrapper source or wrapper interface
that narrows a larger selected module set. The unproved broad root remains at
`census.py:630–633` and `check.py:333–334`.

Default, private, excluded and empty module sets; nested ordered sets;
`:standard`; host stanza ownership; comments; action/string decoys; duplicate
public dependencies; and identical internal/public identity pass their small
controls. Included Dune files remain an explicit open dependency. No Dune
build or installed-client qualification is claimed.

Four retained Dune contexts still disagree exactly: an embedded `%{profile}`
in a comparison operand, `(wrapped "false")`, `(wrapped auto)`, and
`(enabled_if "true")`. In each, the producer authenticates the call and the
checker requires a dependency. The quoted/unsupported forms establish
disagreement, not a claim that every context is valid in the pinned Dune.

**Test evidence and limits**

The original red commit has five failing methods. Four methods change before
green. The original binder test contains invalid `let external` syntax;
the inspector explicitly returns `ERROR Syntaxerr.Error(_)`. Green changes
the list pattern to an array, removes an invalid `Lazy.force` on an already
forced lazy-pattern binder, corrects several expected spans, changes Dune
wrapping, adds interfaces and changes export expectations. Thus the original
five failures are not an unchanged-test red/green proof.

For an additional bounded control, the exact green R21 test file was run
against the scratch red implementation and inspector via `PYTHONPATH`. All
five corrected tests fail there, while the same tests pass at R21. This proves
specific improvements, without accepting the uncovered regressions.

Fresh checker facts for all seven retained batches were reconstructed while
producer `ocaml_facts`, `_dune_host_roots` and `_dune_library_declarations`
raised if called. No sentinel fired. This confirms separation from those
producer entry points; it does not establish independent semantics where both
sides repeat the same flawed representation or decision.

Evidence is retained in `/tmp/pascard-r21-independent-review/`: pinned tiny
repositories, original source, exact facts and sets, row validation results,
exception traces, parser trees, compiler outputs, scratch archives, commands,
timings and identity hashes. `evidence_manifest.json` SHA-256 is
`70fc39707a74b3469cc3f46fd5804f63c75ce65026287128b36dff9f6ddb1d5e`.
Probe exit 0 means observations were recorded, not that the candidate passed.

Unless noted, commands use this prefix, with the evidence directory as the
base for relative script/log paths:

```text
python3 -B /tmp/pascard-r21-independent-review/bounded.py SECONDS LOG COMMAND...
```

The wrapper terminates only its own process group. Independent Git/compiler
subprocesses have ten-second limits. Existing Make test/census targets widen
the run, so focused methods were invoked directly. The exact absolute command
is retained in each log.

| Command after prefix | Bound | Outcome / elapsed |
| --- | ---: | --- |
| `make -C /tmp/pascard-r21-independent-review/green build` | 30 s | Exit 0; 0.804 s |
| `make -C /tmp/pascard-r21-independent-review/red build` | 30 s | Exit 0; 0.582 s |
| `python3 -B -m unittest -v tests.test_r19_corrections tests.test_r20_corrections tests.test_r21_corrections` | 40 s | 17 pass; exit 0; 7.153 s |
| `python3 -B -m unittest -v tests.test_lexical_scope` | 15 s | Four pass; exit 0; 0.478 s |
| `python3 -B -m unittest -v tests.test_r21_corrections` in red archive | 30 s | Five failures; exit 1; 3.005 s |
| `python3 -B /tmp/pascard-r21-independent-review/green/tests/test_r21_corrections.py -v`, with red `PYTHONPATH` | 30 s | Five failures; exit 1; 1.405 s |
| `python3 -B -u retained_probe.py calls additional-calls local-shadow new-calls` | 40 s | 69 hosts; exit 0; 9.364 s |
| `python3 -B -u retained_probe.py dune additional-dune new-dune` | 45 s | 47 hosts; exit 0; 7.011 s |
| `python3 -B -u new_probe.py calls` | 30 s | Producer exception; exit 1; 0.472 s |
| `python3 -B -u extra_calls.py` | 25 s | Ten new hosts, exception isolated; exit 0; 0.698 s |
| `python3 -B -u new_probe.py dune` | 30 s | Twelve new hosts; exit 0; 1.764 s |
| `python3 -B -u non_ocaml_checker_probe.py` | 30 s | Seven rows, eighteen negatives; exit 0; 0.757 s |
| `python3 -B -u semantic_controls.py` | 40 s | 24 call and nine export controls; exit 0; 8.797 s |
| `python3 -B -u retained_probe.py new-dune` | 20 s | Sixteen retained hosts re-recorded after an evidence filename collision; exit 0; 2.398 s |
| `git diff --check 67b6ae4 HEAD` | Small read-only check | Exit 0 |

The evidence filename collision affected only a scratch observation JSON;
the new result was preserved as `adversarial-dune.json`, and the retained
batch was re-recorded. No candidate or previous review evidence changed.
No full inventory/checker, mutation suite, determinism, refreeze, corpus,
integration, heavyweight Dune, or product replay ran. The ledger's existing
modification is preserved with unchanged bytes. Nothing was pushed.

**Smallest next correction**

Keep this work in the isolated PasCard lane. Add compiler-valid paired exact-set
tests for the missing bindings and false exports before changing implementation.
Define one consistent root/component representation and declaration identity;
do not apply already-consumed pattern paths again. Preserve unresolved array
and function argument origins. Make enclosing-node parsing honor literal
framing and decode OCaml bytes exactly. Parse interfaces and enforce lexical
scope, nested signatures and explicit wrapper views. Remove unproved
source-free prefix ownership. Follow resolved module identities and every
path component; repair the checker lambda shortcut and remaining Dune
disagreements. Retain the passing non-OCaml and valid nonrecursive controls.

Obtain fresh immutable review of those bounded fixes before reopening any
broader gate. The unrun R21 product replay remains a separate required check;
source correctness is already rejected and provides no reason to widen it.

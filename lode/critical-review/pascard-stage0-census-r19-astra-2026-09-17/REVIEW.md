**REJECT — R19 still accepts missing call obligations and nonexistent exports,
and still lets literal text invent an external origin. Producer and checker
also disagree on ordinary supported inputs.**

The 21 R15–R19 focused tests pass. Seventeen retained R9/lexical tests pass.
All nineteen finite product byte sequences, lengths, and hashes match R13.
The independent seven-row coverage control passes, and all eighteen negative
row controls reject. These results preserve useful protections but do not
establish the required source-derived obligation set.

Keep R19 outside full inventory/checker, mutation, determinism, refreeze,
corpus, integration, and heavyweight build gates. This review used bounded
function-level checks, tiny scratch inspectors, and small OCaml compiler
controls. It did not run the full public checker or reconsider the earlier
inconclusive R9 timeout.

Reviewed against the locked five-language migration goal, Phase 8 design
authority, `STAGE0-WORK-ORDERS.md`, the baseline census contract in
`IMPLEMENTATION-WORK-ORDERS.md`, and the R18 Astra report. Global and project
agent instructions were read. No applicable `CONTEXT.md` was found along the
candidate or report paths. The candidate was not changed.

**Identity and scope**

| Item | Identity |
| --- | --- |
| Candidate / branch | `/tmp/pascard-baseline-r4-work` / `master` |
| R19 candidate | `0a956865708de09ba07b0d0f5b4bf2321c42990e` |
| R19 tree | `efab30b66ff72284eb4f6d72b9e4bf15610c2b9f` |
| Red commit | `9812477` |
| R18 base | `28b392985fd2d7c23eb04a0c925404fee6aa27e5` |
| Pinned CABOL source | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Controller at initial identity check | `54a61503c00b808bc545284e52028727c67d2bcc` |
| `src/census.py` SHA-256 | `aa8bd2ef6721f6c0a338c3fbfe0c6b1e6c57a7d7c60d19c4d6a2335c983eeae8` |
| `src/check.py` SHA-256 | `989c79c2c3ddab8d96d0eb9e4e13ced7c0039b74e23e815ac13ebb134f660ed0` |
| `src/ocaml_inventory.ml` SHA-256 | `b1af1135233ee8e8f8dee7b40255bf1fc30410ad1b53b289dde7b51067089842` |
| `src/source_replay.py` SHA-256 | `1186fef0e17758bfc6febf1ca8697677b48e494a1a65ddcdef2d8f48966cadee` |
| Existing inspector SHA-256 | `36f85c1e4106d5a8aeec74455d9d97ac766177ec4311583ec7ac456cb5a44dcd` |
| Frozen R13 bundle SHA-256 | `dccbcb2d6260e4ec36455872619e27cc35df6e00f14f24639e4d883815d8cc8a` |
| Protected ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

There are exactly two commits after R18. The range changes three source files
and adds `tests/test_r19_corrections.py`. `git diff --check 28b3929 HEAD`
passes. A scratch inspector built from the exact candidate source using
OCaml 5.3.0 produces identical wire bytes to the existing executable on 111
tiny host files. This is a bounded inspector identity check, not a sealed
reproduction gate.

**P1 — Structural origin and scope reconstruction still loses real calls
and invents external calls.**

All rows below were produced from pinned scratch Git fixtures and checked
with a fresh `_checker_facts` result. The ownership validator accepts each
incorrect source-derived row. For missing obligations it also accepts the
empty measured row. Spans are half-open source byte ranges.

| Source control | Call span | Incorrect result |
| --- | --- | --- |
| Local module exports external `compile`; alias `Q = P`; call `Q.compile` | `91:104` | measured; no dependency |
| Same local export, then `open P`; call unqualified `compile` | `85:96` | measured; no dependency |
| Same local export, then `include P`; call unqualified `compile` | `88:99` | measured; no dependency |
| Outer local `P`, inner `let module P` exports external `compile` | `125:138` | measured; no dependency |
| Outer external `compile`; nonrecursive `let compile x = x and run = compile`; call `run` | `92:99` | measured; no dependency |
| Record field stores external function; call `c.compile` | `143:156` | measured; no dependency |
| Match pattern binds external `compile`; guard calls it | `97:108` | measured; no dependency |
| Outer external `P`, inner `let module P` exports local identity | `125:138` | false dependency |
| `P.compile` is local; only nested `P.Q.compile` is external | `118:131` | false dependency |
| Outer local `compile`; nonrecursive `let compile = external and run = compile`; call `run` | `92:99` | false dependency |
| Tuple `(external, local)` travels through two aliases; destructure and call local component | `99:104` | false dependency |
| Match pattern binds local `compile`; outer name is external; guard calls local binding | `106:117` | false dependency |

For example, this ordinary OCaml program loses its only external call:

```ocaml
let compile = Cabol_fake.Pascard.compile_source
let compile x = x and run = compile
let x = run "x"
```

Both constructors of value visibility use the end of each individual RHS,
rather than the end of the nonrecursive binding group
(`src/ocaml_inventory.ml:325–333`, also the `Pstr_value` loop). The new first
binding therefore becomes visible inside the second RHS. Reversing which
binding is external reverses the error. OCaml evaluates all nonrecursive
RHSs in the prior environment; pattern guards use the bindings established
by their case pattern. The guard scope in lines 393–404 starts at the RHS,
after the guard. See the [OCaml expression reference](https://ocaml.org/manual/5.3/expr.html).

The module failure has a separate cause. Although resolution computes a
local module identity, the retained call keeps only its surface callee
(`src/check.py:432–435`). Origin reconstruction then selects the first module
with that surface name and any matching value textually inside its entire
span (`check.py:545–556`; `census.py:1100–1111`). It does not follow the actual
alias or local declaration, and it can select a member of a nested module.
The open/include path treats a local structure as nonexternal without
following its exported value (`check.py:562`, 581–583). These errors survive
both independent reconstructions.

The retained R17 `record_field` control also regresses: `c.compile "x"` at
`107:120` now has no dependency. `source_replay.py:157–160` retains only
children beginning with `span(`. A record's `field(label;span(...))` children
are discarded, so the parsed record loses its contents. Pattern projection
has a separate textual field search, but direct field access has no equivalent
structural projection. Tuple alias projection resolves only one base alias
before falling back to the whole tree (`check.py:536–543`;
`census.py:1093–1098`), contaminating the local component with its sibling.

Function binders remain incomplete. A `function Some compile -> compile "x"`
case does not emit the case binder; it inherits an unrelated outer external
`compile`. The new ordinary parameter record helps a direct call inside a
function, but analyzing the containing lambda at its declaration position
still resolves body references against outer bindings. The retained
`local_value_outside_scope` and new `function_parameter_outer` cases invent
obligations through this path.

The paired compiler controls used a separately compiled `Cabol_fake` stub
that returns `"external"`. Local identity functions return `"x"`. The actual
OCaml executions confirm the open/include, nonrecursive group, field,
nested-member, tuple-alias, and valid local-module-shadow expectations above.
Separate Boolean controls confirm both guard bindings. A function-case
shadow control returns `"x"`. These are semantic controls, not product-route
or installed-client qualification.

Two initial probes used duplicate `module P` declarations in one structure.
OCaml parses but rejects that form during typing. They remain in the raw
observations and are **excluded** from semantic evidence here. The accepted
counterexamples use valid nested `let module P` shadowing instead.

**P1 — Record literal contents can still fabricate a structural origin.**

The original R18 literal control now passes. This new valid local program
does not:

```ocaml
type t = { note : string; compile : string -> string }
let c = {
  note = "field(compile;span(0,1,variable(Cabol_fake.Pascard.compile_source)))";
  compile = (fun x -> x)
}
let {compile; _} = c
let x = compile "x"
```

The compact fixture records a dependency at `191:202`. Fresh checker facts
require the same invented dependency, and deleting it is rejected. Replacing
only the string with `"ordinary text"` yields the correct empty set. A real
OCaml compile/run confirms the function returns `"x"`.

`check.py:494–501` searches the serialized tree with `tree.find("field(" +
label + ";")`; `census.py:1063–1068` does the same. It finds the marker in the
string field before the real function field, then parses the embedded text
as a variable node. This is a direct continuation of the R18 trust-boundary
failure. Field selection must operate on typed structural children; literal
payloads cannot be searched for serialized syntax.

**P1 — Dune ownership still authenticates exports that do not exist.**

The prior private/default case is fixed, but only when a `modules` or
`private_modules` field is present. Both reconstructions still grant the
entire wrapper root when both fields are absent
(`census.py:503–508`; `check.py:220–224`). The source-module enumeration is
available and then discarded. The producer comment calls this conservative;
the observed result is false ownership.

| Source configuration | Incorrectly authenticated call | Span |
| --- | --- | --- |
| Default wrapped library; no `not_present.ml` | `Default_missing_lib.Not_present.compile_source` | `8:58` |
| Explicit wrapper source exports only `Public` | `Explicit_wrapper_interface_lib.Hidden.compile_source` | `8:64` |
| Default modules with explicit wrapper exporting only `Public` | `Wrapper_no_exports_lib.Hidden.compile_source` | `8:56` |
| Wrapper implementation exports `Hidden`; its `.mli` exports only `Public` | `Wrapper_signature_lib.Hidden.compile_source` | `8:55` |
| Explicit `(modules Public Absent)`; no source or generator for `Absent` | `Explicit_nonexistent_lib.Absent.compile_source` | `8:58` |
| `Public` has only a value; no nested module `Missing` | `Nested_export_missing_lib.Public.Missing.compile_source` | `8:67` |

Every row is measured with no dependency, and the fresh ownership validator
accepts it. An invalid or unsupported module context cannot authenticate a
call either. Dune's library interface may explicitly select exports; default
module membership and private membership are distinct from arbitrary prefix
ownership. See the [Dune library reference](https://dune.readthedocs.io/en/stable/reference/dune/library.html).

The embedded-template Boolean error is still present in the producer:
`(enabled_if (not (= prefix-%{profile} known)))` authenticates the library
without a pinned context. `census.py:376` checks `startswith("%{")` rather
than an embedded variable. The new checker correctly withholds ownership for
this case, so it rejects the producer row. Dune comparison operands are
templates; see its [Boolean language reference](https://dune.readthedocs.io/en/stable/reference/boolean-language.html).
This finding does not assume every variable is valid in every Dune version
or field; invalid or unknown contexts also lack ownership evidence.

Positive and negative controls now pass for ordinary declared/public and
unwrapped libraries, explicit private/excluded/empty sets, default private
sets, nested library ordered sets, quoted module names, disabled hosts,
separate host stanzas, comments, action strings, and the original unknown
condition. An actual Dune include remains an exact open dependency rather
than an authenticated included host. That is conservative, not include
support.

**P1 — The independent checker has remaining reconstruction divergences and
an incompatible public dependency rule.**

The old `_checker_facts` `AttributeError` is fixed. No reconstruction crash
occurred in the 116 host probes. The checker is now called directly in all
new R19 methods. An extra control replaced producer `ocaml_facts`,
`_dune_host_roots`, and `_dune_library_declarations` with raising sentinels,
one at a time. Checker results stayed unchanged across the 111-host batch.
No producer facts were passed to the independent ownership checks. This
establishes separation from those producer entry points, not correctness of
the duplicated origin decisions or the shared syntax decoder.

Nine host controls produce different exact obligation sets:

| Control | Producer | Fresh checker |
| --- | --- | --- |
| `(Lazy.force f) "x"`, with external function in `lazy f` value | dependency only for `55:69` | also requires outer `55:73` |
| Local `apply` receives lambda containing external call | dependency only for inner `44:79` | also requires outer `28:84` |
| Embedded-template condition above | no dependency | dependency at `8:52` |
| Host `(modules :standard)` | declared library owned | dependency at `8:51` |
| Host nested `(:standard \\ (:standard \\ Host))` | declared library owned | dependency at `8:49` |
| Same library internal and public name | one declared owner | dependency at `8:51` |
| `(wrapped "false")` | public unwrapped call owned | dependency at `8:33` |
| `(wrapped auto)` | wrapper owned | dependency at `8:50` |
| `(enabled_if "true")` | library owned | dependency at `8:54` |

The host `:standard` failure is concrete: `check.py:252` passes `dune_path`
where `_checker_source_stems` expects its directory. No host stem matches.
The same-identity failure duplicates one declaration at `check.py:229–230`,
then treats its two entries as ambiguous. The producer deduplicates this
identity. The quoted/unsupported wrapping and condition controls demonstrate
inconsistent classification; they do not qualify an unverified build
context. Library ordered-set nesting itself passes the paired selected and
excluded controls, consistent with the [Dune ordered-set specification](https://dune.readthedocs.io/en/stable/reference/ordered-set-language.html).

There is also a direct public-consumer contradiction. A correctly emitted
external dependency through a local module has `resolution = "local-module"`
(the retained `selected_local_module` control at `78:91`). The exact ownership
validator accepts it, but `main` still rejects every dependency whose call is
not exactly `"unresolved"` at `check.py:845–850`. The public condition was
evaluated on fresh tiny facts; no full checker run is claimed. R19's local
module test stops at the narrower validator and therefore misses this rule.

**Tests and coverage**

The new test file improves independence, but its broad bindings/callback test
mostly compares callee names and producer-checker agreement. It does not
assert exact semantic obligations for each pattern, projection, and local
control. The single-component alias/open/include fixture only invokes an
explicit external value alias, so it does not independently exercise its
unqualified open/include path. Separate retained probes confirm that direct
external one-component alias/open/include is now fixed.

The same-name nonrecursive single binding, direct constructor/record/match
patterns, nested tuple patterns, direct local module export and same-module
value shadowing, direct local identity, and original literal controls pass.
The new failures arise when these forms compose or bind in different scopes.

Tests R15–R18 are unchanged in this range. Between red and green, R19 adds two
methods and changes the expected resolution for `Default.compile_source`
from qualified to unresolved. The latter now correctly withholds an export
that the fixture does not establish. The three original red methods were
not rerun in this review; no independent red-result claim is made.

The non-OCaml control reconstructs fresh OCaml facts and checks all seven
rows: OCaml, Markdown, Dune, grammar, lexer, Pascal, and an empty interface.
All original rows pass. All eighteen negatives reject: cross-host dependency
content forgeries, false open status for an empty expected set, and malformed
dependency entries on each of the six other rows. These row-shape/content
protections do not repair an incorrect expected set derived from source.

**Nineteen retained products**

`finite_source_products` recomputed all nineteen outputs from the pinned
CABOL source. Decoded bytes, byte lengths, and SHA-256 values exactly match
`/tmp/pascard-r13-candidate-final.json`. `products.log` retains every ID,
length, and hash; they are also identical to the nineteen values listed in
the R18 review. This preserves the finite outputs only. It does not qualify
a new census, runtime, assertion, receipt, or installed-client result.

**Commands and evidence**

Evidence is retained in `/tmp/pascard-r19-independent-review/`. Each probe
retains source fixtures or fixture pins, complete producer and fresh checker
facts, rows, exact spans, validator results, and checker exceptions. Probe
exit 0 means the observations were saved, not that R19 met the semantic
expectations. Existing Make targets rebuild or run broader gates, so the
bounded methods and function-level probes were used directly.

All commands below except the Git check used this prefix:

```text
python3 -B /tmp/pascard-r19-independent-review/bounded.py SECONDS LOG COMMAND...
```

The wrapper kills only its own child process group on timeout. No timeout
occurred. Scratch Git and compiler subprocesses also have ten-second limits.
Paths below are relative to the evidence directory unless absolute.

| Command after prefix | Bound | Result / elapsed |
| --- | ---: | --- |
| `python3 -B -m unittest -v tests.test_r15_corrections tests.test_r16_corrections tests.test_r17_corrections tests.test_r18_corrections tests.test_r19_corrections` | 45 s | 21 pass; exit 0; 11.023 s |
| Arguments in `retained-tests-command.json` (13 R9 methods plus `tests.test_lexical_scope`) | 35 s | 17 pass; exit 0; 3.689 s |
| `python3 -B -u probe.py calls` | 45 s | 20 controls; exit 0; 5.618 s |
| `python3 -B -u probe.py dune` | 45 s | 16 controls; exit 0; 8.445 s |
| `python3 -B -u probe.py retained` | 45 s | 16 call and 13 Dune controls; exit 0; 10.681 s |
| `python3 -B -u wire_probe.py` | 20 s | five field/callback comparisons; exit 0; 2.287 s |
| `python3 -B -u additional_probe.py calls` | 45 s | 26 controls; exit 0; 4.750 s |
| `python3 -B -u additional_probe.py dune` | 45 s | 15 controls; exit 0; 4.096 s |
| `python3 -B -u local_shadow_probe.py` | 25 s | five fresh controls and five compiler/run checks; exit 0; 3.753 s |
| `python3 -B -u independent_contract_probe.py` | 60 s | producer sentinel checks, exact-set comparison, 111-host inspector comparison; exit 0; 20.072 s |
| `python3 -B -u non_ocaml_checker_probe.py` | 30 s | seven valid rows; eighteen negatives rejected; exit 0; 1.944 s |
| `python3 -B -u compiler_controls.py` | 25 s | nine compiler/run controls pass; two invalid duplicate-module controls excluded; exit 0; 4.169 s |
| `python3 -B -u /tmp/pascard-r14-independent-review/products_probe.py` | 60 s | all nineteen products unchanged; exit 0; 21.871 s |
| `ocamlfind ocamlopt -package compiler-libs.common -linkpkg -o green/_build/ocaml_inventory green/src/ocaml_inventory.ml` (absolute scratch paths in log) | 20 s | exact source inspector builds; exit 0; 1.140 s |
| `git diff --check 28b3929 HEAD` in candidate | read-only Git check | exit 0 |

The next correction must use declaration identities and lexical environments
through composed aliases, opens/includes, local modules, binding groups,
patterns, guards, lambdas, and projections. Preserve record fields as typed
children and never search literal payloads. Enumerate authenticated module
exports, wrapper/signature visibility, and Dune contexts conservatively.
Make the independent reconstruction and the public consumer use a coherent
obligation contract. Add paired exact-set tests through `_checker_facts` and
the public validation rules, then freeze a clean candidate for fresh review
before broad gates.

Only this review report is committed. No full inventory/checker, mutation
gate, determinism, refreeze, corpus, integration, Dune, Lean, or heavyweight
build ran. The candidate, frozen bundle, and protected ledger are unchanged.
The pre-existing ledger change was never staged. Nothing was pushed.

The final identity check confirms the same candidate commit/tree and all
protected hashes above. Controller HEAD before this report commit was
`54a61503c00b808bc545284e52028727c67d2bcc`.
`evidence_manifest.json` hashes every top-level evidence file, the scratch
inspector source and executable, and the reused product probe.

| Evidence | SHA-256 |
| --- | --- |
| `calls.json` | `605ae4ea8c3a0ff95e40bf705a598d8fbdf824e5bd0eb094dfebc86270327193` |
| `dune.json` | `778f6b96895f79c992ddfadfeeb9dc3812b46c9529e8f1de71af920065cda3de` |
| `additional-calls.json` | `d9e736eba6f36bc7f5013a6a1c7bf593965e1efe47d1cb43b4eabb8dc71c96b6` |
| `additional-dune.json` | `8e61b6cf9c10f0b2bdab4d8ddac85f9c8109cfcef2dd9e0b80b772e6e48ef969` |
| `local-shadow.json` | `e81f609468fc42cf94193289b139da2e40a107616a3f9b4ba3ee9316d61d691c` |
| `independent-contract.json` | `1184f21a5e3ffef9e01a21b99167ad25210b51adc32632c6dbf0abc1e1eca600` |
| `focused.log` | `39482a283776570f60001a892096df5bb9d56b7bf24ad82c901aee6580be3c0e` |
| `retained-tests.log` | `20307c49c6a9f8535a9d389b7986e7e83c89a64fe5632c67ee65044e69402fc6` |
| `non-ocaml.log` | `9a933bc03e81705a9867e76bdc6cd69248228ac6ed9ef6829da8ccf6b8c085b9` |
| `compiler-controls.log` | `7a332c86b106a83b1822ede8c22c8a32f4a78d391f56fb861ed2e8bc079c3217` |
| `local-shadow.log` | `b1346708cb6e3955488c40cc0dc56eb3441a25a497137cbe84e3e8902432ade1` |
| `products.log` | `bfc69d60f6b112a4128b1b25c30198749074d746764093bb87e26400acd4e567` |
| `final_identity.json` | `e314c924be29d8cd66cace75363217a905985ad80367ab1fb8c74d77dfe30612` |
| `evidence_manifest.json` | `b2253a4ba8889bef05e5e84acc8dc8906e956ab9e043405d6c4904374fbcc90b` |

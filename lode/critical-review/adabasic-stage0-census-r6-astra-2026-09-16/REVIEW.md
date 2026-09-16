**REJECT — AdaBasic Stage 0 census R6.**

The 186 owned files have the correct pinned identities. The candidate is not a
checked source census. It runs the rejected R5 analyzer, still requires the R5
path manifest, omits required finite inputs, and accepts coherent false proofs.
Do not integrate its classifications, graph, projection or completion claims.

Reviewed on 2026-09-16 against the complete, updated
[`R6 work order`](../adabasic-stage0-census-r6-design-astra-2026-09-15/REVIEW.md),
the active migration goal, the R5 review and pinned source bytes. The revised
AdaBasic target is the current Phase 8 HTML block, not the old FC01 spelling.

| Item | Frozen identity |
|---|---|
| Source pin | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Candidate | `/tmp/adabasic-baseline-r6.json`, 6,890,342 bytes |
| Candidate SHA-256 | `3f3ac5465327395af57287a8c5128f19ced0fb19644d9b7c1e26e8c1b19a6df1` |
| Tool package | `/tmp/adabasic-baseline-r6-work/` |
| Required shared checker | `4165d737020635cc9ba6d8843b897ef8ef87382a:scripts/test/family/check_locked_surface_migration_ledger.py` |
| Required checker SHA-256 | `5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d` |
| Controller branch | `integration/four-language-completion-20260908` |
| Controller HEAD at audit | `4a1a469ad507bbd5fb6905dbcdd09b6c47e79ada` |

All paths below beginning `lib/`, `bin/`, `fixtures/`, `runs/` or `inputs/`
refer to the scratch tool package. Source line references refer to the source
pin. No frontend build or full 1,800-second verification ran. The scratch
package and candidate were not edited. The only repository change made by this
review is this report; the pre-existing migration-ledger modification is
protected and must not be staged with it.

## Accepted evidence, with limits

An independent `git ls-tree -rz --name-only` selection reproduces exactly 186
owned paths: 111 `.ml`, 28 `.mli`, 33 `.abas`, four `.md`, one `.html`, seven
`.txt` and two Dune files. Independent `git show`/`git rev-parse` checks find no
missing or extra rows, invalid UTF-8, or byte-length, SHA-256 or blob-ID mismatch.

The compiler-libs helper reports successful parsing of all 139 OCaml physical
hosts. A separate existing compiler-libs scanner, inspected before use and run
against 111 source files whose bytes were checked against Git, confirms 51
source-bearing nonliteral `String.concat` expressions. This confirms that
regression denominator, not their evaluation or invocation coverage.

Independent pure OCaml 5.3.0 construction replays confirm the candidate's
223-byte GEN1 value and 65-byte `ForNoTerminal` value. The source strings at
`test_adabasic.ml:433/435` exclude the following assertion labels. The candidate
also has a separate `target_authority` object naming the revised typed `DIM`
target. These are limited improvements. GEN1 still has stale redundant fields,
and the old FC01 semantics remain false, as detailed below.

The checker is a separate Python module and does not import the generator.
That code separation is real. Semantic independence is not established: it
does not independently evaluate or check the source graph. Harmless program
list reordering passes, but unsupported facts pass as well.

## Blockers

### 1. The production analyzer is the R5 analyzer, and its old manifest is required

`lib/replay_primitives.py` and `inputs/preserved-r5-extractor.py` are byte-for-byte
identical, both SHA-256
`75361108a80dd2ac0edaada3082985bc4a952c9e32ba777fda8919d621e94e86`.
This is the full 43,602-byte extractor, including discovery, classification,
route selection and filename-specific tables, not just neutral replay helpers.
`lib/evaluator.py:48–58` imports it and calls `g.build(force=True)`.

There is also a live dependency on `/tmp/adabasic-path-manifest-r5.json`.
The imported `build(manifest=MANIFEST, ...)` captured that path at definition
time. Assigning `g.MANIFEST` afterwards does not change the default argument.
A reads-denied audit of the actual R6 `extract` entry point fails immediately
with `PermissionError: earlier R5 manifest read denied`. Thus even though the
new row manifest is independently derived, program discovery still takes the
old path list as input. This violates work-order §§1, 2 and 8.

`bin/no_oracle.py` is a text search, not a reads-denied test. It explicitly skips
`replay_primitives.py`, `legacy_extractor.py` and `dry_integration.py`, and does
not search for the old manifest path. Its reported zero forbidden reads is not
evidence about actual reads. No rejected-ledger read was observed in this
review; the demonstrated violations are prior-analyzer reuse and old-manifest
dependence.

### 2. Compiler-libs is an aggregate counter, not the required occurrence inventory

`bin/ast_inventory.ml` emits six integers after parsing. It exports no AST node,
byte span, structural child path, pattern, module binding or callee. It counts
only structure-level value/module declarations in its declaration counters.
The stored AST aggregates contain 33,065 application nodes; the report's 1,121
`calls` are produced separately by the fixed name list in
`lib/inventory.py:call_occurrences`. There is no reconciliation showing which
applications matter and why every other application is excluded.

Worse, `_comment_free` deletes comments and shrinks strings to `""`, then treats
offsets in that shortened text as offsets in the original host. Locations and
expressions therefore point at unrelated source. For GEN2 the two reported
`Canonical.compile_source` calls are at lines 56 and 147, with expressions
`"END WITH";` and `let data_constr tag fields = ...`; the actual calls are at
129 and 227. GEN7's `String.concat` is attached to line 28's
`let needle_length = String.length needle in`. This is directly observable
corruption, not merely incomplete support for an unusual syntax form.

The name list also matches references/partial applications as calls and does
not model currying, labels, optionals, pipelines, callback invocation or OUnit
registration. Unsupported relevant forms do not fail a closure gate. The
Markdown/HTML handling remains regex extraction from R5, without document
syntax ownership or decoded-byte maps. Malformed source discovery still uses
an `ACCEPT`/`REJECT`/terminator heuristic plus a special case for
`ForNoTerminal`.

### 3. There is no binding, module or package ownership resolver

`lib/report.py:17–23` implements a prefix regex over `let` and `module` names.
The generator calls it with offset **zero for every program** at line 94.
All 663 program scope records therefore have empty `visible_bindings`.
The `callee_resolution` objects are spelling labels, not declaration links.
Tuple/record/constructor/alias/constrained patterns, cases and guards,
simultaneous/recursive bindings, local modules, opens and includes are not
resolved. The evaluator's global regex environment cannot establish shadowing
or the identity of a local `String`, `parse_error` or `compile_source`.

Dune ownership and `.mli` visibility are not used. The package does not derive
the distinction between installed `cabol.adabasic`, private modules,
`adabasic_test_support`/`Basic_eval`, executable-only modules and external
interfaces, despite those distinctions being explicit in pinned Dune files.
The source trace cannot establish primitive identity, type or ABI without this
work. Adding a `spelling_not_semantics: true` flag does not perform it.

### 4. Required finite builders remain wrong or absent

`_replay_concat` only patches a small subset of the old literal scanner. It
does not evaluate the pinned finite construction language. It gathers string
bindings across a whole host, splits on `^`, and falls back to the old output
when it cannot replay an expression. The R5 extractor still implements
`replace_once` as Python `replace(..., 1)` despite the real helper calling
`Str.global_replace`. Its builder code contains a hardcoded `live_source`
template and deduplicates generated values, erasing distinct invocations.
There is no implementation of the required general finite formatting,
numeric/character operations, substitutions, branch or callback semantics.

Pure `ocaml -noinit -stdin` replays of pinned construction slices produced:

| Construction | Bytes | SHA-256 | Candidate matches |
|---|---:|---|---:|
| GEN1 `any_name_const_source` | 223 | `1a59db7c1178dff8c990cf3fb7a11626b4bc1c62f27404b7bc69383059ba9039` | 1 |
| `ForNoTerminal` | 65 | `5e6e7b38a215b88eccc0da683c8a01212ae1d55a37c8b1436780142aee6f6d8d` | 1 |
| GEN7 `AnyCert` / CERTIFYING | 101 | `d7e92c54f6270f6d80db224717f512babababf43329eb440eb9f25b362a1cd7f` | 0 |
| GEN7 `AnyPropose` / PROPOSING | 103 | `57424a181836975e5214d22eb8474c7d28f7ce9c4b23c77068d0137bf1fcf585` | 0 |
| GEN7 `AnyREWARDING` / REWARDING | 105 | `6231e1e082c0d2e1cbb50deed2800b03735b1254dd98608e809617dc93d4bf09` | 0 |
| GEN7 `AnyVOTING` / VOTING | 99 | `e3cda551ea942f9b232a4471add6d04b7b20be8a5e37f6efee3d2ed06a66bdb6` | 0 |
| GEN7 `AnySpend` / SPENDING | 100 | `3155af8ffe402e771a3d2f7271b82190f30fe28aa50be2c86ad18bd6e9ae7920` | 0 |
| GEN7 `AnyMintEmpty` / MINTING | 103 | `7f0049c1dc2fb44ce3bf55f6e41b813472e5ba817befa7cf163e6f1dfce808ad` | 0 |
| A4G closed-body final source | 628 | `a705e9de4db537387013afeaa8fd05eac2db8609734f223a2938a66f2f4a2272` | 0 |
| A4G other-parameter final source | 687 | `dc4588e97c3007e6b2716a2484cf629ecac9038ea8dcab13782be2a96bd5fba7` | 0 |
| A4G alias final source | 677 | `0b1ef37a9a0d4ddc0c050192e3b0e2944b08d374ae9a4973fb847204c9148660` | 0 |
| A4G non-parameter final source | 701 | `a8c2dea754573a2f109c454ecf45c6800170c325bd60dd4a56fd0308a7215c52` | 0 |

The matching column counts exact values in the corresponding host. GEN7 has
seven concrete invocations of the six distinct values, including two
`AnyCert` invocations through different routes. R6 instead retains the
84-byte builder skeleton with an empty contract name and empty purpose.
Its declaration regex even reports purpose `ACCEPT` by crossing the newline.
The A4G intermediate transformations at 242, 254 and 263 do not replace the
missing final values passed to the checker. The NEXT-mismatch replay does
match; that isolated success does not justify replacing a global replacement
primitive with a first-match primitive.

Even the corrected GEN1 record is inconsistent: its `source_sha256` is now
correct, but `id` still ends in the old `0fbf6bc599df44d2`, `source_preview`
still contains the split empty quoted signer, `assembly_edges` describes the
old components, and `component_count` is 10 while the corrected components
number 9. These fields are not checked.

### 5. Installed clients are not virtual hosts

The two installed-client inner literals are present, but both have the whole
outer `{client|...|client}` span, lines 73–187. Both use a physical-host ID;
there is no declared virtual host, virtual AST, inner byte span, validated
mapping or write/build edge. Both receive the same fake canonical call at
line 71, whose expression is the documentation comment beginning
`(** External client source: ...`.

The honest source's canonical and Surface calls are not resolved separately.
The hostile source's canonical call and its assertions are not connected by
binding flow. Its new refusal outcome is selected by the source-word
`SharedPaidTo`, not by that virtual client's code. Additional generated
clients cannot be ruled out by the supplied inventory.

### 6. Call, product and identity graphs do not establish provenance

`lib/report.py:58–73` attaches a source to calls mentioning the binding name or
within three lines, then falls back to the nearest call. These are proximity
heuristics. They cannot prove that a source is an argument to a particular
call. They also accept the corrupted call positions described above.

All **663 of 663** program `host_id` values fail membership in the declared
`inventory.hosts`: the inventory constructs physical-host IDs with Git blob
IDs, while programs/calls/projection use SHA-256. The report does not declare
the required occurrence/binding/invocation entities with structural paths and
versioned identities. Source occurrences omit invocation identity; inherited
R5 deduplication loses equal-byte instances. References and redundant indexes
are not comprehensively checked.

All 63 typed products are assigned the string type `compiler-result` and
projection `Compile.artifacts/diagnostics`. Pinned `Basic_check.check` and
`check_source` return `(Basic_core.contract, error) result`, not that compile
result. No product has a reconstructed input-product path. There is no proof
from signatures, branch projection or direct construction.

The required A4G chain is absent: parse at 34 → `get_program()` → `program`
at 39 → checker at 47, separately from formatter at 40 → parse at 42 →
`reparsed` → formatter at 46. No original/reparsed typed products distinguish
those flows, and the formatter-produced source has neither exact replay nor
an owned replay dependency. A nearby source/checker pair is not a producer
proof.

### 7. Outcomes are filename/line/source-word tables, with contradictory fields

`lib/report.py:36–47` hardcodes seven refusal line numbers, a filename test for
mandatory END IF, and the word `SharedPaidTo`. Every other concrete value gets
`parse: accepted` and `evidence_kind: source-trace` without a parser trace.
The checker repeats the seven-line table at `lib/checker.py:101–104`. Neither
implementation derives assertion conditions or observations independently.

The old R5 `behavior`, `disposition`, `route` and `invocation` survive when the
new `outcome` is attached. There are 20 parse disagreements between `behavior`
and `outcome`. The hostile installed client simultaneously has lowering
refusal/publication absence in `outcome` and compile/runtime acceptance in
`behavior`. A4G's eight `live_source` parser refusals still say parse accepted
and `supported-positive`; `ordinary` and UP TO 9 remain `supported-negative`.
The actual parser-refusal versus checker-refusal transformations are not
classified from their consuming helpers.

GEN2's two canonical applications have corrupt source locations and no
assertion graph. The `artifacts = None || Diagnostic.has_error ...` condition
is not preserved as a disjunction. GEN7 purpose-specific accepted compilation,
unsupported-lowering diagnostics and runtime-rejecting vectors are not
represented by source/call instances. There is no separation of required test
behavior, proved implementation behavior and observed execution receipts.
An `open` string without an owned obligation also does not establish truthful
Stage 0 coverage.

### 8. Purpose, ABI, routes and the former FC01 input remain unproved

The candidate's `target_authority` correctly mentions `Claim`, Spending,
`Ctx`, `VestingDatum` and the revised typed `DIM`. It does not identify a
pinned authority file/block, its bytes or digest. It is a manually written
summary, not a checked normative input. No replacement evidence is established.

The owned historical `family_vesting_claim.abas` correctly retains its
362 bytes and SHA-256
`4cdc8fc3746a514de3bd4d84b428a7fd63bd7a0cb138356bed9abbc137805ec8`.
But it still has no declared validators, purpose `not-applicable`, accepted
parse in `outcome`, and accepted parse/check/compile/runtime in `behavior`.
The purpose-first header's declared Spending intent and pinned parser
limitation are not represented. Thus the prose distinguishes old input and
new target, while the baseline semantic evidence remains false.

`_semantic` recognizes only a name-first two-token validator header, collapses
purpose across validators, and uses placeholder ABI text. It does not prove
selected validator, checked purpose, parameter order, raw-context handling,
result convention or entry ABI. R5 `route_from_calls` still selects one route
from all mentions in a host. TARGET is not an ABI proof. The old input must
remain a supported migration obligation without a compatibility requirement.

### 9. Finite source/file targets are left open, and dependencies are incomplete

The 33 reported gaps are all `unresolved_call_target`: 23 in
`test_a4j_datum_bound.ml`, four each in
`test_compile_contract_enrolled_bounds.ml` and `test_signer_present.ml`, and
one each in `test_a4k_scriptcontext_record.ml` and `test_a4l_narrowing.ml`.
These are analyzer gaps in pinned finite code, not unavailable external
inputs. For example, A4J has a visible `compile_of` wrapper calling
`Cabol_adabasic.Surface.parse_and_compile`; the signer tests have a visible
`checked_source` wrapper and finite evaluation calls. Work-order §9 explicitly
forbids accepting such gaps as the completed inventory.

A1B's three inputs and A4M's five inputs still have null bytes and
environment-open source references. Pinned Dune binds all eight exact paths
through `setenv` and `%{dep:../../...}`. None has an exact gap in `gaps`.
`lib/inventory.py` scans Dune with a regex and checks raw relative strings
against repository-root paths. It does not parse S-expressions or resolve
working directories, environment bindings, module ownership or paths. It
reports **zero supplementary dependencies** despite real backend/kernel and
family dependencies. There is no containment/symlink proof or reliable
source-read versus diagnostic/output-read distinction.

Many other ABI, formatter, observation and evaluator obligations are also
missing. Gap validation checks only some fields for nonempty values; it does
not require `host_id` or `occurrence_ids`, establish ownership/reference
closure, or distinguish the required reason classes.

### 10. The independent checker does not check source truth

`lib/checker.py:67–71` calculates source facts and then never uses them. It
does not invoke compiler-libs, reconstruct lexical scopes, evaluate builders,
resolve calls, verify virtual sources, infer outcome contracts or derive
types/routes/ABI. Most checks compare candidate fields to other candidate
fields and verify their self-supplied hashes. Separate files do not provide
independent semantic checking.

Fourteen in-memory checks were run against immutable pinned Git inputs.
The untouched candidate and reordered valid candidate passed. All twelve
unsupported variants below also passed with `errors: []` after recomputing
the outer digest and affected supplied data as applicable:

1. Delete all programs, values, assemblies, calls, products and gaps; reconcile
   associated inventory arrays and counts, retaining the 186 file rows.
2. Replace a program's outcome with `{}`.
3. Invent a source preview.
4. Invent invocation and accepted behavior.
5. Replace a consumer expression with `ignore 42`, updating its expression
   digest and every corresponding program/top-level call copy.
6. Change a producer's declared type to `int`.
7. Make a product consume itself.
8. Add an invented dependency with an unowned row and nonexistent host and
   occurrence; update the gap count.
9. Remove the gap list and reconcile its count.
10. Invent route, purpose and ABI parameter order.
11. Replace a program's host mapping with an invented virtual host/span.
12. Change the owned `examples/adabasic/always_accept.abas` program bytes to
    `REJECT "forged"`, update hashes, byte lengths, source-value records,
    program identity/references and preview, leaving the authoritative Git
    blob unchanged.

These are default checker bypasses. They are stronger evidence than schema
acceptance or a same-generator comparison. Raw Git results were cached inside
this one audit process to avoid repeating hundreds of identical subprocesses;
no analyzer or expected report supplied the checker answers.

### 11. Six shallow mutations are not the required paired adversarial suite

`bin/mutations.py` contains only six cases. It does not retain all seven prior
coherent attacks or the work-order §10 matrix. It has no paired source-change
acceptance tests, alternate valid witness, or positive corrections for
installed refusal, GEN1, A4G producer selection and changed assertions.

Its changed-builder case edits only `source_values[0].value`, so it fails on
stale hashes/provenance. The assembly reversal leaves indexes/results stale.
The case called `wrong-producer-type` actually sets a producer ID to `missing`;
it does not change a type. Our actual type mutation passes. Only the outer
content digest is systematically recomputed. The script also lacks a final
assertion/nonzero exit when a mutation is unexpectedly accepted. The three
unit tests merely generate a report, check a few constants and call this weak
checker; they are not independent OCaml replay or scope/provenance tests.

### 12. Shared integration loses facts and reports success after failure

The candidate projection maps only physical rows to hash-derived host IDs;
it has no complete fact/obligation-to-sidecar map. The dry driver does not use
that projection as an independently checked mapping. It creates another
document with every row labelled `source`, and empty `baseline_evidence`,
`replacement_evidence` and `embedded_programs`. Rich facts and gaps disappear.

`runs/dry-integration.json` records shared-checker exit **1**, with:

```text
migration ledger frozen field drifted: reviewed_base
migration ledger frozen field drifted: scope
CardaLog occurrence authority occurrence_authority_path drifted or was omitted
CardaLog occurrence authority occurrence_authority_sha256 drifted or was omitted
migration ledger census id set drifted
```

These are document construction/frozen-envelope failures, not evidence that
faithful AdaBasic projection is impossible. The driver returns zero whenever
the candidate checker reports no errors, regardless of shared-checker exit,
and does not stop before integration if candidate checking fails. This is a
false-success gate (`bin/dry_integration.py:8,13–15,28`).

The driver invokes the controller working-copy script, not the supplied
checker revision, and hardcodes its digest into the receipt. The working-copy
bytes happen to equal the required pinned checker at this audit; there is no
observed digest drift. Nevertheless, revision/digest enforcement is missing.
The document/command/candidate hashes and complete output are not frozen in
the receipt. The acknowledged CardaLog-specific rich occurrence limit does
not permit loss of AdaBasic baseline facts, false positive outcomes or a zero
exit after failure.

### 13. Final-candidate reproducibility and gate receipts are incomplete

`runs/a/report.json` and `runs/b/report.json` match each other, but both are
6,890,244 bytes with SHA-256
`d06698b2656f646a4705b702fa8d85f110099225e386fdd3e72712e06a807859`.
They do **not** match the delivered candidate. Differences include the tool
identity keys and hashes of Makefile, generator and report code. They are
receipts for an earlier tool state, not two fresh reproductions of R6 as
delivered. `run-a.json` does match the delivered candidate.

The ten hashes declared in the candidate match those ten current files, but
the freeze omits the mutation driver, no-oracle driver, dry driver, fixtures,
inventory CLI and compiled helper. `logs/commands.log` lacks durations and
full tool identities; there is no complete retained replay/mutation/correction
receipt set. `freeze` blindly copies a file without checking it. This review
did not regenerate or overwrite the package to repair those evidence gaps.

The reported 663 programs, 1,121 calls, 155 assemblies, 63 products and 33 gaps
are calculated as lengths of heuristic outputs; they are not simply literal
count constants. Their apparent precision does not establish coverage. The
51-expression count is independently correct, but production discovery and
classification contain magic filename/line/helper/source-word tables. Expected
regression constants belong in tests, not the source evaluator or checker.

## Focused command outcomes and reproduction

All Python audit processes used `PYTHONDONTWRITEBYTECODE=1`. Inline audit
processes were bounded with `timeout 120`; each pure OCaml replay had a
30-second subprocess bound. No tool or candidate file was written.

| Command/check | Outcome |
|---|---|
| `git ls-tree -rz --name-only e6827f7ef3aca40b685f08f7de10c36af280540e`, independent path predicate, then `git show PIN:PATH` and `git rev-parse PIN:PATH` for every owned file | Exit 0; exactly 186; zero identity failures |
| `/tmp/adabasic-r5-acceptance-4t1i527k/assembly_ast.exe` on all 111 independently hash-verified pinned `.ml` files | Exit 0; 61 total nonliteral concats, 51 with source-bearing expressions |
| `/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/bin/ocaml -version` | Exit 0; OCaml 5.3.0 |
| `ocaml -noinit -stdin` on isolated pinned GEN1, FOR, GEN7 and A4G construction slices | All exit 0; exact results in the replay table; no arbitrary test modules executed |
| `PYTHONDONTWRITEBYTECODE=1 timeout 120 make -C /tmp/adabasic-baseline-r6-work check REPO=/Users/angerman/Projects/zw3rk/cabol PIN=e6827f7ef3aca40b685f08f7de10c36af280540e CANDIDATE=/tmp/adabasic-baseline-r6.json` | Exit 0; `{"errors": [], "ok": true}` |
| `PYTHONDONTWRITEBYTECODE=1 timeout 30 make -C /tmp/adabasic-baseline-r6-work no-oracle` | Exit 0; reports zero forbidden reads despite the demonstrated dependency |
| Actual reads-denied `lib.evaluator.extract` probe | Expected `PermissionError` on the R5 manifest; audit process exit 0 |
| In-memory checker controls and twelve unsupported variants | All accepted; audit exit 0, approximately 9.5 seconds |
| Compare frozen candidate, `run-a.json`, determinism reports and declared tool hashes | Candidate/run-a agree; a/b agree with each other but differ from candidate; ten declared tool hashes agree |
| Inspect dry-integration driver and retained receipt | Shared exit 1; wrapper/log claim exit 0; not rerun because it writes scratch receipts and creates a checkout |

`make build`, `inventory`, `test`, `generate`, `mutations`, `determinism` and
`freeze` were not rerun: they write into the frozen package and cannot remedy
the architectural failures through a read-only review. No heavyweight gate
is needed to establish this rejection. The smallest next useful check is a
new independent checker rejecting the reconciled empty graph below while
accepting a source-supported positive fixture.

This exact read-only reproducer retains the decisive empty-graph and
old-manifest failures. It can run from the controller checkout:

```bash
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 - <<'PY'
import copy, json, pathlib, sys
sys.path.insert(0, '/tmp/adabasic-baseline-r6-work')
from lib.checker import check
from lib.common import canonical, sha256
from lib.evaluator import extract
repo = '/Users/angerman/Projects/zw3rk/cabol'
pin = 'e6827f7ef3aca40b685f08f7de10c36af280540e'
d = json.loads(pathlib.Path('/tmp/adabasic-baseline-r6.json').read_text())
for key in ('programs', 'source_values', 'assemblies', 'calls',
            'typed_products', 'gaps'):
    d[key] = []
for key in ('calls', 'concat_occurrences', 'dependencies'):
    d['inventory'][key] = []
for key in ('program_instances', 'calls', 'typed_products', 'assemblies',
            'concat_nonliteral', 'gaps'):
    d['counts'][key] = 0
for key in ('ast_calls', 'string_concat_expressions',
            'nonliteral_string_concat_expressions'):
    d['inventory']['counts'][key] = 0
d.pop('content_sha256')
d['content_sha256'] = sha256(canonical(d))
print('EMPTY GRAPH ERRORS:', check(d, repo, pin))
def deny(event, args):
    if event == 'open' and args[0] == '/tmp/adabasic-path-manifest-r5.json':
        raise PermissionError('earlier R5 manifest read denied')
sys.addaudithook(deny)
try:
    extract(repo, pin,
            '/tmp/adabasic-baseline-r6-work/inputs/manifest.json',
            '/tmp/adabasic-baseline-r6-work/lib/replay_primitives.py')
except PermissionError as error:
    print('GENERATOR READ FAILURE:', error)
PY
```

Expected R6 output: `EMPTY GRAPH ERRORS: []` and
`GENERATOR READ FAILURE: earlier R5 manifest read denied`.

## Exact next Luna work order — AdaBasic Stage 0 census R7

**Objective:** replace the R5/R6 extraction/classification architecture with a
source-derived analyzer and an independent proof checker. Complete the updated
R6 work order, with the corrections below. No Stage 0 acceptance is granted by
this report.

**Worker and ACL:** one Luna implementation worker, scratch-only at
`/tmp/adabasic-baseline-r7-work/`; final candidate
`/tmp/adabasic-baseline-r7.json`. Preserve R5 and R6 packages, manifests,
candidates and receipts unchanged. Do not edit the controller, frontend,
protected migration ledger or shared checker. Do not commit, push, build the
frontend or create a compatibility route. Use the repository Nix environment.

**Inputs:** retain source pin `e6827f7ef3aca40b685f08f7de10c36af280540e` and
shared-checker pin/digest above. Use the updated R6 work order and this review
as requirements, never production analyzer/checker data. Independently derive
the 186 owned paths from Git in each implementation. Supplementary source
dependencies must come from the same pin and remain separate. Freeze the
current Phase 8 AdaBasic HTML block as a separately identified target authority
with file/block identity, revision, decoded bytes and SHA-256. Do not substitute
it into historical source bytes.

**Implementation sequence and acceptance tests:**

1. Start with failing paired guards for reconciled empty-graph deletion,
   forged owned source bytes, forged consumer expression, missing/misowned
   dependency and product cycles. Add positive source fixtures and harmless
   reordering. Require nonzero gate exit on an unexpected acceptance.
2. Implement compiler-libs AST export with byte locations and structural paths
   for every application, function, relevant expression, binding pattern and
   module. Independently enumerate all applications before relevance analysis.
   Distinguish declarations, references, partial applications and invocations.
   Reject unhandled relevant syntax; do not replace it with nearest-line links.
3. Build lexical and module resolution, including all work-order pattern/scope
   forms, Dune package visibility, `.mli` signatures and external ownership.
   Test shadowed primitives, nested patterns, aliases, opens, includes,
   local modules, guards, currying, labels/optionals, pipelines and callbacks.
   Resolve declarations before applying primitive semantics.
4. Write new bounded evaluation and separately implemented proof checking.
   Share only JSON types, hashing, raw Git access and compiler-libs parsing;
   do not share semantic evaluation, scope-resolution decisions, classifications
   or closure results. Do not import/copy/execute any R5/R6 analyzer in either
   production path. Do not use report equality or production filename/line/
   helper-name outcome tables. Move required hashes into regression tests.
5. Replay every concrete finite invocation of the 51 expressions and any
   additional builders discovered. Implement the actual required OCaml string,
   formatting, regex, branch and collection semantics. Keep intermediate values
   and occurrence identities even when bytes match. Independently execute pure
   OCaml slices for each distinct builder form. Require every missing GEN7 and
   A4G table value above; retain the two distinct AnyCert invocations. Resolve
   all eight A1B/A4M Dune file inputs and all 33 finite callback targets.
6. Parse generated OCaml clients as virtual hosts from their actual write/build
   flows. Supply inner byte locations, validated outer mappings, content hashes,
   scopes and exact canonical/Surface consumer arguments. Labels/comments must
   fail as calls. Cover additional generated clients or fail closure with a
   located obligation.
7. Use one consistent versioned identity scheme for declared physical/virtual
   hosts, AST occurrences, bindings, invocations, programs, assemblies, products
   and dependencies. Derive product types from pinned signatures, prove branches
   and projections, and reject cycles/type substitutions. Implement the exact
   A4G original-versus-reparsed graph and formatter replay or owned dependency.
   Eliminate stale duplicate data or check every redundant field and index.
8. Derive logical assertion contracts through wrappers/control flow, preserving
   GEN2's `or`. Separate required, proved and observed behavior and every stage.
   Resolve all named R5/R6 outcomes, purposes, selected validators, routes, ABI,
   parameters and runtime vectors. Treat the historical purpose-first FC01 as
   declared Spending with its old-route limitation and a supported migration
   obligation; keep the revised target separate. Leave unexecuted observations
   open with exact dependencies, never fabricated acceptance.
9. Define every legitimate unresolved obligation with all eleven fields from
   work-order §9 and validate owner, host, occurrences, reason and affected
   fields. Finite analyzer work cannot remain an accepted external dependency.
   Resolve Dune paths against their declared base, then test containment,
   symlink escape, environment changes and legitimate sibling paths.
10. Implement a complete 186-row projection plus a checked fact/obligation map.
    Derive a fresh shared-schema envelope from frozen source authorities,
    preserving the required census and frozen fields without reading the dirty
    ledger. Validate graph and projection before invoking the exact frozen
    checker. Hash the executed checker, candidate and generated document;
    retain full command/output/exit receipts. Propagate either checker's
    failure. Do not relabel AdaBasic as CardaLog or fabricate replacement facts.
    Escalate a demonstrated schema limitation as blocked integration, not a
    passing gate or an unauthorized checker edit.
11. Implement all seven prior coherent attacks plus every paired category in
    updated R6 §10: assembly/separator/newline; builder arguments and IDs;
    shadowing; application forms/callbacks; repeats/comments/labels; virtual
    mappings; assertion/guard/exception/Boolean logic; original/reparsed and
    producer/type/cycle; purpose/route/ABI; Dune/path; IDs/indexes/omissions;
    and omitted/invented/misowned dependencies. Recompute all affected hashes,
    indexes and counts. Add source-change positive controls in isolated fixture
    repositories and the four required correction tests. Reject on source or
    proof grounds, not stale serialization.
12. Provide the same Make interface as R6 with paths/schema changed to R7.
    Enforce process-group bounds: build/inventory 120 seconds, individual
    generation/check 300 seconds, isolated replay 30 seconds, full verification
    1,800 seconds. No frontend build. Keep commands, exits, elapsed time and
    tool identities outside deterministic reports. Freeze every production and
    test tool; hash the compiled helper or bind it reproducibly to source/tool
    identities. Run reads-denied generation **and checking** with all old
    manifests/analyzers/candidates/reviews/ledgers inaccessible. Generate twice
    after the final tool edit with independent caches; both canonical reports
    must equal the final candidate byte-for-byte. `freeze` must verify first.

Deliver a section-by-section compliance map to the original R6 work order,
the new tools and fixtures, full occurrence inventory, checked sidecar,
projection/map, exact dependencies, paired mutation results, pure OCaml replay
receipts, final determinism receipts and immutable hashes. A partial delivery
must name its unimplemented gates and remain rejected. Request fresh Astra
review before controller integration. Do not describe 186 paths, 51 concats,
schema acceptance or green shallow checks as completion.

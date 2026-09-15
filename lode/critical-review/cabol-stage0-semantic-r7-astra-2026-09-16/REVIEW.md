# CABOL Stage 0 semantic census R7 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT** of the submitted verifier package.
The original missing-fixture defect, numeric Boolean acceptance and coherent
foundation substitution are repaired. The immutable candidate values and
all 37 submitted semantic mutations check correctly. Two contract gaps
remain: integral floats still pass in AST span arrays, and tool/setup
failures can still satisfy the mutation-refusal predicate. These findings
do not invalidate the correctly pinned source and assembly evidence in
this partial candidate. CABOL Stage 0 remains open.

Reviewed package: `/tmp/cabol-baseline-r4-semantic-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Prior review: `lode/critical-review/cabol-stage0-semantic-r6-astra-2026-09-16/REVIEW.md`.

| Input | Verified SHA256 |
| --- | --- |
| `semantic-tranche.json` | `586e49567b6003f90d0a1af24f76517b6d10782f817dd7aefa7f42ecc33b68eb` |
| `MANIFEST-semantic-r7.json` | `275b3da07cdece085b174caca8f4b1160014c1b13617cd31403d96cf1f19b2fe` |
| `VALIDATION-semantic-r7.json` | `8f297ce494da3f22b06c1ffe2abc5861a2ed9be66daee18238c33af4026ca126` |

All 27 manifest file hashes and all nine receipt evidence links match.
Regeneration in a review copy is byte-identical. The original package was
not edited or used as a build directory by this review.

## Blocking findings

### 1. Exact integer enforcement misses the AST span arrays

`check_semantic_tranche.py` lines 53–65 checks dictionary values named
`byte_start`, `byte_end`, `byte_length`, `body_byte_length` and
`result_byte_length`. It recursively visits list elements, but does not
check scalar elements when it reaches them. The AST offsets are mostly
stored as two-element lists, rather than named `byte_start`/`byte_end`
fields. Those offsets remain subject to Python's `32725.0 == 32725`
equality alias.

A complete review fixture contains the unchanged checker and witness, the
authentic foundation manifest, and the candidate. The unchanged candidate
passes. This fresh one-field mutation also returns exit 0 with the full
independent semantic PASS message:

```python
d["consumer"]["builder_binding"]["identifier_span"] = [32725.0, 32741.0]
```

The shipped span-type mutation at `test_semantic_tranche.py` lines 214–217
converts only `byte_start` and `byte_end`. It does not reach any AST span
array. Consequently, the successful 37-mutation run does not establish the
stated integer policy for all offsets.

The full alias audit below defines the exact remaining coverage. The
submitted integer values are correct; this is a schema-type acceptance
bug. Apply the integer contract to every element of every span array,
including array shape, and add paired integer-positive/integral-float-negative
cases covering each span representation. A body span must be rejected as
a schema error before it reaches Python slicing.

### 2. Setup failures still count as semantic refusals

At `test_semantic_tranche.py` lines 245 and 253, the negative result contract
is:

```python
result.returncode != 0 and "AssertionError" in result.stderr
```

This is a substring test, not an exact semantic-error classification.
Two fresh probes reproduce false semantic-refusal results with the
**unchanged** candidate after a successful positive in the same fixture.

**Missing file with a matching path.** A complete fixture named
`AssertionError-path-setup-probe` first passes. Deleting only its copied
`MANIFEST-r8.json` then produces `FileNotFoundError`. Because the traceback
contains the fixture path, the shipped refusal predicate evaluates to
true. The actual final exception is a missing-file setup error, not an
assertion. This probe uses the original checker and exercises the exact
submitted predicate; it does not claim that the normal fixture names have
this spelling.

**Failed isolated compiler.** A second complete fixture first passes with
the normal tools. Keeping the candidate, checker, witness and foundation
unchanged, prepend a directory containing this executable `ocamlc` to the
negative check's `PATH`:

```sh
#!/bin/sh
echo "forced isolated compiler setup failure" >&2
exit 17
```

The compiler-libs witness still builds through the normal `ocamlfind`
configuration. The subsequent isolated assembly build invokes this
`ocamlc` and fails. `check_semantic_tranche.py` line 409 converts that tool
failure into an assertion:

```text
  File ".../compiler-setup-probe/check_semantic_tranche.py", line 409, in main
    assert built.returncode == 0, built.stderr.decode()
AssertionError: forced isolated compiler setup failure
```

The unchanged candidate returns exit 1, and the shipped semantic-refusal
predicate is true. Matching the final exception name alone would not fix
this second path: tool failure already uses the same exception class as
semantic rejection. Line 412 similarly uses an assertion for the isolated
executable's exit status.

The R7 fixture repair does work in the normal run: cases 1–36 now include
the authentic foundation and run an unchanged positive before each
mutation. The separate missing-foundation guard returns `FileNotFoundError`
and is not added to the mutation count. However, that guard only recognizes
one setup outcome; it does not prove that setup errors cannot satisfy the
semantic predicate. The coherent foundation mutation, case 37 at lines
247–253, also lacks the promised same-fixture unchanged positive. Its
variable named `positive` is the forged negative run.

Give semantic refusals an exact, distinguishable result and keep compiler,
execution, missing-file and timeout failures in a separate setup/tool
category. Do not classify arbitrary stderr text. Run the authentic
unchanged positive in case 37 before changing its foundation and candidate
digest. Add a fault-injection guard showing that an unchanged candidate
with a failed compiler cannot satisfy the semantic-negative contract.
Reissue the manifest and receipt after these focused tests pass.

These probes are fault-injection tests of the claimed rejection contract.
They do not claim that the retained R7 run suffered a setup failure: an
independent replay of all 37 exact submitted mutations confirms real
`AssertionError` outcomes for that run.

## Foundation authentication and Boolean repairs

The checker fixes both the original foundation path and the trusted digest:

```text
/tmp/cabol-baseline-r4-foundation-r8-astra-hard-fix/MANIFEST-r8.json
b6b32d5e0bc812be4617fc86372228d00413bbdf36e4721ae46ce198ce7a6d86
```

The copied manifest and the real file at that original path both have this
digest. The builder authenticates its local copy before constructing the
candidate. The checker requires the exact path/digest record and separately
hashes its local copy against the fixed digest. A candidate path
substitution, a local-copy-only substitution, and a coherent replacement
of both local bytes and candidate digest all return `AssertionError`.
The coherent probe uses the same invented foundation bytes from R6:
`{"schema":"invented-foundation","accepted":true}` followed by a newline,
whose SHA256 is
`ad473898282e5dd93d75d06cb9282e928b951b0e47bc11a35b32dc73fa52fdf7`.
An authentic positive passes before that two-file mutation in the same
review fixture. The earlier consistency-only foundation gap is repaired.

All ten Boolean leaves are explicitly type checked: top-level `accepted`,
the diagnostic formatter's `producer`, four vector `expected` fields and
four `arguments.expected` fields. Numeric substitutions reject before
source or tool work. The immutable positive contains literal JSON Booleans.
Named byte offsets and byte lengths also have explicit exact-integer
checks. The remaining type issue is the AST list representation described
in finding 1.

## Recursive schema audit

The fresh recursive inventory has **635 nodes**: 73 objects, 100 arrays
and 462 scalar leaves (240 strings, 212 integers and 10 Booleans). Collapsing
array indices yields 178 groups: 29 object groups, 32 array groups and 117
scalar groups. Every concrete path is recorded, and every group is mapped
to the checker below. The review independently mutates each group: an extra
key in every object of that group, an extra element in every array of that
group, or an incorrect value in every scalar of that group. A second pass
substitutes numerically equal wrong JSON types for each integer/Boolean
group. These are grouped probes, not 635 isolated tests or an exhaustive
proof over arbitrary JSON.

All **178** incorrect-value/structure groups reject: 177 with
`AssertionError` and one malformed host-list case with `TypeError`. There
is no wrong-value false PASS in that audit. The 40 separate type-alias
groups cover all 212 integers and all ten Booleans:

| Numerically equal type substitution | Groups | Concrete leaves | Outcome |
| --- | ---: | ---: | --- |
| Named byte offsets/lengths: integer → integral float | 18 | 50 | All reject with `AssertionError` |
| Boolean → numeric 0/1 | 4 | 10 | All reject with `AssertionError` |
| AST span elements, except `instances[].producer.body_span`: integer → integral float | 17 | 146 | **All pass** |
| `instances[].producer.body_span` elements: integer → integral float | 1 | 16 | Rejects later with slice `TypeError`, not schema refusal |

The 17 accepting span groups are both assertion span fields; all three
builder binding spans; all five diagnostic formatter spans; the format
literal span; and the six producer spans `argument_zero_span`,
`format_span`, `identifier_span`, `occurrence_span`, `value_binding_span`
and `value_expression_span`. Each group's probe converts every offset in
every repeated member of that group. Thus all 146 listed aliases were
exercised, grouped into 17 runs. No claim is made that the 146 leaves were
mutated one at a time.

| Object groups | Fields and validation |
| --- | --- |
| Root | Exactly `schema`, `accepted`, `source_commit`, `foundation_input`, `scope`, `hosts`, `source`, `consumer`, `route`, `vectors`, `products`, `build`, `open_dependencies`, `projection`. Fixed schema/source pin; literal false acceptance; children covered below. |
| `foundation_input` | Exactly `manifest`, `manifest_sha256`. Both fixed; copied bytes must have the fixed trusted digest. Original external manifest authenticated separately. |
| `scope` | Exactly `name`, `closed_for`, `outside_scope`; complete equality to the intended scope and its two four-entry lists. Scope claims are not execution results. |
| `hosts[]` | Exactly `id`, `path`, `kind`, `source_commit`, `blob_sha256`, `byte_length`; all five complete records independently reconstructed from pinned Git bytes. Distinct canonical IDs/paths and cardinality checked; exact integer lengths. |
| `source` | Exactly `host_id`, `purpose`, `linkage`, `procedure`; canonical contract host and all child records checked. |
| `source.purpose` | Exactly `name`, `evidence`; full comparison to `SPENDING` and its unique complete physical line. |
| `source.linkage` | Exactly `byte_start`, `byte_end`, `sha256`, `layout`; independently located complete section, digest and exact ordered selection of five declaration lines. |
| `source.procedure` | Exactly `evidence`; the complete procedure line, not a source suffix. |
| Six evidence-object groups | `source.purpose.evidence`, `source.procedure.evidence`, `source.linkage.layout[]`, `build.test_stanza`, `route.span`, `vectors[].span` have exactly `byte_start`, `byte_end`, `text_sha256`. Exact integer offsets, physical lines/invocations and hashes independently reconstructed. |
| `consumer` | Exactly `host_id`, `builder_binding`, `format_literal`, `instances`, `assertions`, `diagnostic_formatter`, `assertion_helper`; canonical host and all children checked. |
| `consumer.builder_binding` | Exactly `name`, `identifier_span`, `value_binding_span`, `value_expression_span`; fixed name and independent AST binding records. Span values checked; float aliases remain. |
| `consumer.format_literal` | Exactly `span`, `sha256`, `byte_length`; independent decoded literal with one `%s`, hash and exact integer length. Span float aliases remain. |
| `consumer.instances[]` | Exactly `id`, `producer`, `body_sha256`, `body_byte_length`, `result_sha256`, `result_byte_length`, `result`, `evidence`; eight canonical unique call-based IDs, complete bytes/hashes, exact integer lengths, fixed evidence description and isolated OCaml replay. |
| `consumer.instances[].producer` | Exactly `kind`, `occurrence_span`, `argument_zero_span`, `identifier_span`, `value_binding_span`, `value_expression_span`, `format_span`, `body_span`; entire record reconstructed from the independent AST, including call-to-argument edge and `Printf.sprintf` kind. Span values checked; schema type gap remains. |
| `consumer.assertions[]` | Exactly `span`, `builder_span`, `helper`; entire ordered eight-edge list independently reconstructed. Span float aliases remain. |
| `consumer.diagnostic_formatter` | Exactly `role`, `producer`, `identifier_span`, `value_binding_span`, `value_expression_span`, `occurrence_span`, `literal_span`; entire intended error-formatter record checked, with literal Boolean false. Span float aliases remain. |
| `consumer.assertion_helper` | Exactly `name`, `meaning`, `evidence`, `status`; full comparison to the intended helper and pending parser status. Source inspection confirms the stated success/error behavior; no parser replay occurs. |
| `route` | Exactly `host_id`, `span`, `argv`, `redirections`, `source_argument`, `artifact_argument`, `purpose`, `abi`, `status`; full comparison to the complete pinned compile line, source-level shell words, host edges and pending execution/ABI descriptions. |
| `vectors[]` | Exactly `id`, `span`, `command`, `arguments`, `argument_source_lines`, `expected`, `status`; entire ordered four-record list compared with complete reconstructed three-line invocations and pending replay status. Literal Boolean expectations enforced. |
| `vectors[].arguments` | Exactly `label`, `artifact`, `context`, `expected`; complete comparison to the pinned invocation arguments. Context remains raw shell source; expectation must be Boolean. |
| `products[]` | Exactly `id`, `type`, `producer`, `branch`, `artifact`, `source_host_id`, `consumer_host_id`, `build_host_id`, `route_host_id`, `artifact_host_id`, `status`; exactly one intended product, five canonical host edges and explicit pending artifact link. |
| `build` | Exactly `host_id`, `test_stanza`, `status`; canonical Dune host, complete registration line and occurrence-only status. |
| `open_dependencies[]` | Exactly `id`, `row_id`, `owner`, `work_package`, `question`, `required_evidence`, `evidence_source`, `blocking_fields`, `reason_code`; entire ordered three-row list compared to the prescribed open obligations. |
| `projection[]` | Exactly `row_id`, `host_id`, `projected_kind`, `status`; entire ordered five-row list independently derived from canonical hosts with `candidate-projection` status. |

All span arrays have two expected offsets by full-value equality. Other
array contracts remain explicit: five hosts, eight instances, eight ordered
assertions, five ordered linkage selections, 14 route words, two
redirections, four ordered vectors with three source lines each, one
product, three ordered dependency rows and exact blocking-field lists,
five ordered projection rows, and two four-entry scope lists. Hosts and
instances are unordered identified collections: reversing both passes.
This preserves exact identities and edges. The other listed orders are
checked. No existing string-value leaf remains unread.

## Independently retained source and assembly evidence

The five physical hosts retain exact IDs of the form
`physical:<pinned commit>:<path>:<blob SHA256>`:

| Path | Tranche kind | Bytes |
| --- | --- | ---: |
| `test/contracts/negative_literal_test.cabol` | source | 3601 |
| `test/test_negative.ml` | consumer | 43841 |
| `test/dune` | build-input | 10116 |
| `scripts/test_pluc_integration.sh` | consumer | 359303 |
| `test/golden/negative_literal_test.uplc` | artifact | 25886 |

A separate `splitlines(keepends=True)` scan verifies these zero-based,
half-open boundaries and hashes without trusting candidate offsets:

| Record | Span | SHA256 |
| --- | --- | --- |
| Purpose line | `[164,197)` | `c8257642a9734a3630cdb88c70be18ba6c74a6bcac36ccacdaba80466e27242e` |
| Procedure line | `[1445,1472)` | `508aa9b7ac44f6abaf7c554b003a7cfbec03366f09b91d92681a93094446c004` |
| Dune registration line | `[2860,2882)` | `dd85d11fd08c3a8637fd3ce6563821e5527b1aafa6b229f661cf8032ed7bd9a4` |
| Linkage section | `[1186,1445)` | `877d9d29c536976c86915b4b89b9b2c240f59b55c81dcd37f2cbf2a3b933f30a` |
| Compile-command occurrence | `[187892,188101)` | `fa2b12df9b6308fc0e835a703ef140cdd1298675ba84020bc97f88d2bfd2e4e7` |

The five selected linkage declaration spans are `[1210,1236)`,
`[1236,1261)`, `[1301,1323)`, `[1323,1370)` and `[1370,1393)`, with exact
complete-line hashes. This selection is not a full declaration census.
The Dune record is a registration occurrence, not a test execution.

The separately compiled compiler-libs witness emits **531 records**:
247 literals, 87 bindings and 197 applications. The builder identifier is
`[32725,32741)`, binding `[32721,33470)`, value expression `[32742,33470)`
and format literal `[32764,33465)`. The decoded format is 697 bytes with
SHA256 `d6cc0033e8eb040efee8643e801c55a3fb68df863de4d69c589f23a539c43183`.

| Assertion | Builder call | Body literal | Body bytes | Result bytes |
| --- | --- | --- | ---: | ---: |
| `[33571,33633)` | `[33585,33633)` | `[33603,33632)` | 27 | 722 |
| `[33694,33758)` | `[33708,33758)` | `[33726,33757)` | 29 | 724 |
| `[33859,34006)` | `[33873,34006)` | `[33895,34005)` | 90 | 785 |
| `[34175,34249)` | `[34189,34249)` | `[34211,34248)` | 35 | 730 |
| `[34350,34426)` | `[34364,34426)` | `[34386,34425)` | 37 | 732 |
| `[34692,34761)` | `[34706,34761)` | `[34728,34760)` | 30 | 725 |
| `[34879,34951)` | `[34893,34951)` | `[34915,34950)` | 33 | 728 |
| `[35121,35192)` | `[35135,35192)` | `[35157,35191)` | 32 | 727 |

The separate source probe compiles and executes all eight isolated raw
OCaml literal slices. Complete result bytes, hashes, lengths and exact
assertion/call/argument edges match. Source inspection confirms that
`assert_parses` calls `Parse.parse_string`, accepts `Ok _`, and sends
`Error err` to `assert_failure` through `Parse.format_error`. The diagnostic
identifier, binding, value, application and literal spans remain
`[554,567)`, `[550,758)`, `[568,758)`, `[688,758)` and `[704,732)`.
This establishes source and assembly facts, not CABOL parser acceptance.

The complete compile-command occurrence has these 14 words after `dev_run`:

```text
["dune", "exec", "--no-build", "cabol", "--", "compile",
 "test/contracts/negative_literal_test.cabol", "-o",
 "test/golden/negative_literal_test.uplc", "--source-map",
 "--source-map-file", "$MAP_SINK", "-O", "${OPT_LEVEL:-1}"]
```

The two redirections are `[">/dev/null", "2>&1"]`. These are source-level
shell words with quotes removed; expansion and shell status remain pending.
The four complete three-line invocations retain exact source-line hashes,
labels, artifact arguments, raw context expressions and expectations:

| Span | Redeemer expression | Source expectation |
| --- | --- | --- |
| `[188199,188404)` | `Constr 0 [I -1]` | `true` |
| `[188658,188852)` | `Constr 0 [I 0]` | `false` |
| `[188852,189046)` | `Constr 0 [I 5]` | `false` |
| `[189046,189242)` | `Constr 0 [I -2]` | `false` |

The contexts retain their raw `build_spending_ctx`/`build_txinfo` shell
expressions. No Data construction or evaluator outcome is inferred.
The single product is `product:assembly:negative-literal`; all five host
edges and the pending compiler-artifact link remain exact.

The three open dependencies remain `dep:cabol-parser-execution`,
`dep:cabol-uplc-route` and `dep:cabol-runtime-vectors`, owned by the CABOL
lane under `semantic-replay`. The blocking fields are parser result and
diagnostic; artifact producer, source map and compile status; evaluation
and artifact identity. The first two use `unreplayed-execution`; the third
uses `unavailable-execution`. Their full records and all five projection
rows are checked. The source metadata, source assembly, route occurrence,
retained golden and pending replay claims remain distinct.

## Commands, evidence and limits

All executions used review copies. Only bounded Python checks,
compiler-libs helper builds and isolated literal assemblies ran. There was
no frontend implementation, heavyweight gate, CABOL parser replay, public
compile-route execution or evaluator run.

- SHA256 verification of the three submitted inputs, all 27 manifest files,
  nine receipt links and the named external foundation: PASS.
- `timeout --kill-after=5s 360 make -j1 semantic-test`: exit 0. Regeneration
  is byte-identical. The positive checker, receipt, eight isolated
  assemblies, 37 submitted negatives and separate missing-file guard pass.
- `timeout --kill-after=5s 180 python3 -B review-probes.py`: exit 0.
  Fifteen focused runs establish authentic positives, the float-span
  acceptance, repaired Boolean/foundation checks, both false-refusal setup
  paths and valid unordered collection handling.
- `timeout --kill-after=5s 90 python3 -B source-probes.py`: exit 0. Independent
  physical-line reconstruction, five pinned blobs, 531 compiler-libs
  records and eight raw-literal assembly executions pass. Compiler-libs
  build has a 20-second bound; each helper build/execution has a 10-second
  bound.
- `timeout --kill-after=5s 890 python3 -B inventory-probes.py`: exit 0,
  with a 30-second bound per checker. All 37 exact submitted mutation
  constructors reject with `AssertionError`. The 178 recursive grouped
  mutations and 40 type-alias groups produce the results above. Together
  with one unchanged positive, these are 256 checker runs: 236 assertion
  refusals, two `TypeError` refusals and 18 passes (one positive and the
  17 invalid integral-float span groups).

Raw evidence is retained under
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-semantic-r7-independent-review-ponfm954`.
It includes `immutable-check.json`, `semantic-test-review.log`,
`review-probes.py`, `review-probes.log`, `probe-results.json`,
`inventory-probes.py`, `inventory-probes.log`,
`recursive-inventory.json`, `recursive-inventory-normalized.json`,
`inventory-probe-results.json`, each individual package and stdout/stderr,
`source-probes.py`, `source-probes.log`, `checker-records.jsonl`, pinned
blobs, isolated sources/executables, `independent-source-summary.json` and
`independent-assembly-summary.json`. The findings and reproducers above do
not require those temporary files to understand the rejection.

Candidate-only mutation fixtures intentionally omit the immutable receipt,
as the shipped tests do. The float-alias acceptance does not bypass the
pinned package hash; the review separately authenticates that hash. It
shows that the standalone semantic/schema contract accepts the wrong JSON
type. Fault-injection probes likewise keep the candidate and checker
unchanged and test result classification, not package authentication.

The verified partial evidence remains five physical hosts, eight complete
source assemblies and assertion edges, one complete compile-command
occurrence, four source-level runtime assertions, one retained golden and
five projection rows. `accepted: false` remains appropriate. No parser
acceptance, generated-artifact reproducibility, source-map production, CEK
outcome, shell execution/status propagation, whole-host classification,
global route coverage or Stage 0 completion follows. Exact UPLC/Flat/CBOR
and source-map producers, parser/evaluator replay, and the remaining
source/copybook/consumer/shared-dependency census remain open. This tranche
does not close the 526 source/copybook obligations.

The migration ledger was already modified when the review began. It was
not edited or staged. Its starting SHA256 was
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
The ending ledger digest is identical. All three submitted input hashes,
all manifest files and receipt-linked files were rechecked at review end
and remain unchanged. Only this report is included in the review commit.
No push was performed.

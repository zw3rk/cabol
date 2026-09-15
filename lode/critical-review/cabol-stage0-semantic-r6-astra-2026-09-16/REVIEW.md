# CABOL Stage 0 semantic census R6 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT** of the submitted verifier package.
The R5 metadata omissions are repaired, and the immutable submitted values
match the pinned evidence. The shipped mutation harness, however, rejects
all 32 cases because a required fixture file is missing. It also rejects
an unchanged positive candidate for the same reason. Separate complete
review fixtures show that the checker does refuse the 32 intended semantic
mutations. The claimed schema check still accepts numbers in Boolean
fields. These findings concern the verifier package; they do not invalidate
the correct pinned spans and assemblies in this partial candidate.
CABOL Stage 0 remains open.

Reviewed package: `/tmp/cabol-baseline-r4-semantic-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Prior review: `lode/critical-review/cabol-stage0-semantic-r5-astra-2026-09-16/REVIEW.md`.

| Input | Verified SHA256 |
| --- | --- |
| `semantic-tranche.json` | `06ef290c8da3ecd4eda3aa6b54a9cbe30b814e9ccbcf7bbe1deb79589b8c0a7f` |
| `MANIFEST-semantic-r6.json` | `f4be2fbd3900d0bfacc30ef6c2c09cd432c4e6602d4ee4ff5c4635d33394122b` |
| `VALIDATION-semantic-r6.json` | `29cbbb1d45ef587f569a72e14adb1c84f7f20aea99cee62fa82a83de4ca7d1c1` |

All 27 manifest file hashes and all nine receipt evidence links match.
The copied foundation manifest and the real file named by `foundation_input`
both hash to `b6b32d5e0bc812be4617fc86372228d00413bbdf36e4721ae46ce198ce7a6d86`.
Regeneration in a review copy is byte-identical. The submitted package was
never edited or used as a build directory by this review.

## Blocking findings

### 1. All 32 shipped negative tests fail before semantic validation

`test_semantic_tranche.py` lines 199–207 creates each mutation package with
only `semantic_checker.ml`, `check_semantic_tranche.py` and the candidate.
The new foundation comparison at `check_semantic_tranche.py` lines 174–177
unconditionally reads `ROOT / "MANIFEST-r8.json"`. That file is absent from
every mutation package. The test treats any nonzero exit as a successful
mutation refusal.

I reproduced the exact fixture with the **unchanged** submitted candidate.
It returns exit 1 with:

```text
FileNotFoundError: [Errno 2] No such file or directory: '.../fixture-missing-foundation/MANIFEST-r8.json'
```

I then extracted all 32 mutation constructors from the immutable submitted
test and replayed every candidate in that incomplete fixture. **All 32
return the same missing-manifest error**, before host, source, consumer,
route, vector or dependency checks. The original `make semantic-test`
returns exit 0 and prints its thirty-two-refusals claim despite this defect.
Its retained log and immutable receipt faithfully preserve that test result;
the result does not establish semantic rejection.

In separate complete review fixtures, I added the authentic `MANIFEST-r8.json`
and kept the checker and witness byte-for-byte unchanged. The unchanged
candidate passes, and all 32 intended mutations return exit 1 with
`AssertionError`. Thus the intended R6 comparison fixes work for those
cases. This independent result does not repair the shipped regression test.

Supply every required immutable dependency to the mutation fixture. Run an
unchanged positive candidate through that same fixture before the negative
cases, and distinguish a semantic refusal from fixture/tool failure. Add a
negative fixture-dependency guard so a missing file cannot satisfy the
mutation contract. Reissue the evidence and receipt after the repaired test
runs. No parser, compiler route or evaluator replay is needed for this fix.

### 2. Whole-record equality does not enforce Boolean schema types

The diagnostic dictionary comparison at `check_semantic_tranche.py`
lines 356–364 and vector-list comparison at line 429 use Python equality.
Python considers `0 == False` and `1 == True`. In complete review fixtures,
each of these fresh candidate substitutions returns exit 0 with the full
independent semantic PASS message:

```python
# Fresh candidate, unchanged pinned evidence and complete fixture.
for vector in d["vectors"]:
    vector["expected"] = int(vector["expected"])
    vector["arguments"]["expected"] = int(vector["arguments"]["expected"])

# Separate fresh candidate.
d["consumer"]["diagnostic_formatter"]["producer"] = 0
```

The first accepted document has numeric `1, 0, 0, 0` in both expectation
locations. The second has numeric `0` where the record declares a Boolean
producer flag. These are different JSON types, even though Python equates
their values. A consumer requiring Boolean expectations or a literal
`false` producer flag cannot rely on this schema PASS. The top-level
`accepted` field already uses the stricter `is False` check.

Check Boolean types explicitly throughout the record, with paired valid
Boolean and invalid numeric cases. Define the numeric-field contract too:
separate probes changing all host/assembly/format byte lengths to integral
floats, or all vector offsets to integral floats, also pass. Those probes
preserve the mathematical values and establish a type-policy gap, not a
changed span or length. If integral JSON numbers are permitted for these
fields, state that policy; do not claim exact Python integer types.

## R5 repairs and recursive field audit

The recursive inventory contains **635 nodes**: 73 objects, 100 arrays and
462 scalar leaves (240 strings, 212 integers and 10 Booleans). Collapsing
array indices yields 178 path groups: 29 object groups, 32 array groups and
117 scalar groups. The audit inspected every concrete path and mapped it
to a checker comparison. It also generated one mutation per path group:
an extra key in every object of that group, an extra element in every array
of that group, or an incorrect value in every scalar of that group. This
covers every node, while testing repeated array members together; it is
not 635 isolated tests or an exhaustive proof over arbitrary JSON.

All 178 grouped mutations return exit 1: 29 extra-key cases, 32
extra-element cases and 117 incorrect-value cases. None reaches a false
PASS. One malformed host-array case rejects with `TypeError`; the other
177 reject with `AssertionError`. Every fixture contains the authentic
foundation manifest. The run completed in 328.12 seconds.

No existing string-value leaf remains unread in the R6 candidate. The
following map accounts for all 29 object groups and their fields. `span`
arrays are ordered pairs of offsets. The six shared evidence-object groups
have the exact keys `byte_start`, `byte_end`, `text_sha256`.

| Object(s) | Fields and validation |
| --- | --- |
| Root | Exactly `schema`, `accepted`, `source_commit`, `foundation_input`, `scope`, `hosts`, `source`, `consumer`, `route`, `vectors`, `products`, `build`, `open_dependencies`, `projection`. Schema and source pin are fixed; acceptance is literally false; all children are covered below. |
| `foundation_input` | Exactly `manifest`, `manifest_sha256`. Fixed original path plus hash of the supplied local foundation copy. The original identity was independently authenticated in this review; see the trust-boundary limit below. |
| `scope` | Exactly `name`, `closed_for`, `outside_scope`. Full equality to the intended name, four closed structural claims and four excluded execution claims. These are scope definitions, not execution evidence. |
| `hosts[]` | Exactly `id`, `path`, `kind`, `source_commit`, `blob_sha256`, `byte_length`. All five complete records reconstructed from pinned Git bytes. Canonical IDs, distinct paths/IDs and exact cardinality checked. Kind is the role in this tranche. Numeric-type limit noted above. |
| `source` | Exactly `host_id`, `purpose`, `linkage`, `procedure`. Host identity bound to the pinned contract; all child records checked. |
| `source.purpose` | Exactly `name`, `evidence`. Full comparison requires `SPENDING` and the unique complete physical purpose line. |
| `source.linkage` | Exactly `byte_start`, `byte_end`, `sha256`, `layout`. Independently located complete section, hash and exact ordered selection of five declaration lines. |
| `source.procedure` | Exactly `evidence`. Exact complete procedure line, not a suffix of the contract. |
| Six evidence-object groups | `source.purpose.evidence`, `source.procedure.evidence`, `source.linkage.layout[]`, `build.test_stanza`, `route.span`, `vectors[].span`: exact three-key objects; boundaries and hashes reconstructed from pinned physical lines. |
| `consumer` | Exactly `host_id`, `builder_binding`, `format_literal`, `instances`, `assertions`, `diagnostic_formatter`, `assertion_helper`. Host identity exact; all child records checked. |
| `consumer.builder_binding` | Exactly `name`, `identifier_span`, `value_binding_span`, `value_expression_span`. Fixed builder name and independent compiler-libs binding records. |
| `consumer.format_literal` | Exactly `span`, `sha256`, `byte_length`. Independently visited literal, decoded bytes and one `%s` substitution. |
| `consumer.instances[]` | Exactly `id`, `producer`, `body_sha256`, `body_byte_length`, `result_sha256`, `result_byte_length`, `result`, `evidence`. Eight unique canonical call-based IDs, independently decoded bodies, complete generated bytes, hashes and lengths; fixed assembly-evidence wording. Each assembly also replayed through an isolated OCaml slice. |
| `consumer.instances[].producer` | Exactly `kind`, `occurrence_span`, `argument_zero_span`, `identifier_span`, `value_binding_span`, `value_expression_span`, `format_span`, `body_span`. Entire record compared to the independent AST reconstruction, including `kind: "Printf.sprintf"` and exact call-to-argument edge. |
| `consumer.assertions[]` | Exactly `span`, `builder_span`, `helper`. Entire ordered list of eight independently reconstructed `assert_parses` edges compared. |
| `consumer.diagnostic_formatter` | Exactly `role`, `producer`, `identifier_span`, `value_binding_span`, `value_expression_span`, `occurrence_span`, `literal_span`. Entire record compared against the error-formatter occurrence in `assert_parses`. Role is fixed to the diagnostic consumer; Boolean type omission remains. |
| `consumer.assertion_helper` | Exactly `name`, `meaning`, `evidence`, `status`. Entire intended object compared, including pending parser status. Pinned source inspection independently confirms the success/error behavior; no parser execution follows. |
| `route` | Exactly `host_id`, `span`, `argv`, `redirections`, `source_argument`, `artifact_argument`, `purpose`, `abi`, `status`. Full comparison to the complete pinned compile-command line, source-level shell words, host edges and fixed pending ABI/execution descriptions. |
| `vectors[]` | Exactly `id`, `span`, `command`, `arguments`, `argument_source_lines`, `expected`, `status`. Entire ordered four-record list compared with reconstructed three-line `run_test` occurrences, complete source lines and fixed pending replay status. Boolean type omission remains. |
| `vectors[].arguments` | Exactly `label`, `artifact`, `context`, `expected`. Derived from the pinned invocation text and compared through complete vector equality; context is raw shell source, not evaluated Data. Boolean type omission remains. |
| `products[]` | Exactly `id`, `type`, `producer`, `branch`, `artifact`, `source_host_id`, `consumer_host_id`, `build_host_id`, `route_host_id`, `artifact_host_id`, `status`. Exactly one fully compared intended product, all five canonical host edges and explicit pending compiler-artifact link. |
| `build` | Exactly `host_id`, `test_stanza`, `status`. Exact Dune host, selected registration line and occurrence-only status. |
| `open_dependencies[]` | Exactly `id`, `row_id`, `owner`, `work_package`, `question`, `required_evidence`, `evidence_source`, `blocking_fields`, `reason_code`. Entire ordered list of three prescribed open rows compared. They define remaining obligations, not completed work. |
| `projection[]` | Exactly `row_id`, `host_id`, `projected_kind`, `status`. Entire ordered five-row list independently derived from canonical hosts with `candidate-projection` status. |

All span arrays are compared to two-element AST offset lists. Other array
contracts are explicit: five hosts; eight instances; eight ordered
assertions; five ordered layout entries; 14 route words and two
redirections; four ordered vectors with three source lines each; one
product; three ordered dependencies with their exact blocking-field
lists; five ordered projection rows; and the two four-entry scope lists.
Hosts and instances are treated as unordered identified collections:
reversing both passes and retains all exact identities and edges. This
is consistent with the verified claim; assertion, vector, dependency,
projection and layout order remain checked.

The six false R5 semantic metadata substitutions and the false scope and
foundation records now reject in complete fixtures. A coherent consumer
mutation changing producer kind/evidence, helper name/meaning/evidence/status
and diagnostic role also rejects. Moving all excluded execution work into
`closed_for` while clearing the dependency list also rejects. Exact pending
statuses are therefore enforced, not merely contradicted by an adjacent
open-dependency object as in R5.

## Foundation identity boundary

The immutable R6 submission names and hashes the correct foundation file.
Candidate-only changes to either foundation field reject. The checker does
not, however, authenticate the supplied local `MANIFEST-r8.json` against the
real named external file or a fixed trusted digest. Its comparison derives
the expected digest from that local copy.

A separate **two-file** review probe replaced only the local foundation copy
and candidate digest, keeping the real original path string:

```python
forged = b'{"schema":"invented-foundation","accepted":true}\n'
(package / "MANIFEST-r8.json").write_bytes(forged)
d["foundation_input"]["manifest_sha256"] = hashlib.sha256(forged).hexdigest()
```

The replacement digest is
`ad473898282e5dd93d75d06cb9282e928b951b0e47bc11a35b32dc73fa52fdf7`.
The checker returns exit 0. The actual external manifest still has digest
`b6b32d5e0bc812be4617fc86372228d00413bbdf36e4721ae46ce198ce7a6d86`.
Thus the standalone comparison establishes consistency with a supplied
foundation copy. Its provenance requires an authenticated package input.

This probe deliberately omits the immutable receipt, as the structural
mutation fixtures do. It is **not** a candidate-only bypass or an alteration
that survives the pinned R6 manifest/receipt hashes. This review authenticated
all those hashes separately. Treat the foundation manifest as an explicitly
trusted, authenticated input, or bind its expected digest in the standalone
checker before describing that check as independent foundation identity.
This limit is separate from the two blocking findings above.

## Pinned evidence retained

The five canonical physical hosts remain exact, with IDs of the form
`physical:<pinned commit>:<path>:<blob SHA256>`:

| Path | Tranche kind | Bytes |
| --- | --- | ---: |
| `test/contracts/negative_literal_test.cabol` | source | 3601 |
| `test/test_negative.ml` | consumer | 43841 |
| `test/dune` | build-input | 10116 |
| `scripts/test_pluc_integration.sh` | consumer | 359303 |
| `test/golden/negative_literal_test.uplc` | artifact | 25886 |

A separate physical-line scan using `splitlines(keepends=True)` confirms
these exact zero-based, half-open boundaries and hashes:

| Record | Span | SHA256 |
| --- | --- | --- |
| Purpose line | `[164,197)` | `c8257642a9734a3630cdb88c70be18ba6c74a6bcac36ccacdaba80466e27242e` |
| Procedure line | `[1445,1472)` | `508aa9b7ac44f6abaf7c554b003a7cfbec03366f09b91d92681a93094446c004` |
| Dune registration line | `[2860,2882)` | `dd85d11fd08c3a8637fd3ce6563821e5527b1aafa6b229f661cf8032ed7bd9a4` |
| Linkage section | `[1186,1445)` | `877d9d29c536976c86915b4b89b9b2c240f59b55c81dcd37f2cbf2a3b933f30a` |
| Compile-command occurrence | `[187892,188101)` | `fa2b12df9b6308fc0e835a703ef140cdd1298675ba84020bc97f88d2bfd2e4e7` |

The five selected linkage declaration spans remain `[1210,1236)`,
`[1236,1261)`, `[1301,1323)`, `[1323,1370)` and `[1370,1393)`, in that order.
Each complete-line hash matches its pinned slice. This selection is not an
exhaustive declaration census. The Dune evidence is one exact registration
line and does not claim the test has run.

The separately compiled compiler-libs witness emits 531 records: 247
literals, 87 bindings and 197 applications. The builder identifier remains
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

All eight complete result byte sequences, hashes, lengths and exact
assertion/call/argument edges remain checked. Isolated OCaml executions
reproduce the complete assemblies from the raw pinned literals. Manual
inspection confirms that `assert_parses` calls `Parse.parse_string`, accepts
`Ok _` and routes `Error err` through `assert_failure` and `Parse.format_error`.
The diagnostic identifier, binding, value, application and literal spans
remain `[554,567)`, `[550,758)`, `[568,758)`, `[688,758)` and `[704,732)`.
This is source/assembly evidence, not CABOL parser execution.

The complete compile route still has these 14 words after `dev_run`:

```text
["dune", "exec", "--no-build", "cabol", "--", "compile",
 "test/contracts/negative_literal_test.cabol", "-o",
 "test/golden/negative_literal_test.uplc", "--source-map",
 "--source-map-file", "$MAP_SINK", "-O", "${OPT_LEVEL:-1}"]
```

Redirections remain `[">/dev/null", "2>&1"]`. These are source-level shell
words with quotes removed; runtime expansion is pending. The four complete
three-line `run_test` invocations remain:

| Span | Redeemer expression | Source expectation |
| --- | --- | --- |
| `[188199,188404)` | `Constr 0 [I -1]` | `true` |
| `[188658,188852)` | `Constr 0 [I 0]` | `false` |
| `[188852,189046)` | `Constr 0 [I 5]` | `false` |
| `[189046,189242)` | `Constr 0 [I -2]` | `false` |

Their complete invocation hashes, labels, retained golden arguments, raw
`build_spending_ctx`/`build_txinfo` context expressions and expectations all
match the pinned source. Exact Data construction and evaluator outcomes are
still pending. The R5 three-line/four-line docstring mismatch is corrected.

The single product remains `product:assembly:negative-literal`, with exact
source, consumer, build, route and retained-artifact host edges and pending
compiler-artifact status. The three complete dependency records remain
`dep:cabol-parser-execution`, `dep:cabol-uplc-route` and
`dep:cabol-runtime-vectors`, all owned by the CABOL lane under
`semantic-replay`. Their exact blocking fields remain parser result and
diagnostic; artifact producer, source map and compile status; and evaluation
and artifact identity. The first two use `unreplayed-execution`; the third
uses `unavailable-execution`. All five projection rows remain exact.

## Tests and retained evidence

All executions occurred in review copies. No frontend implementation,
heavyweight gate, parser replay, public compile route or evaluator ran.

- SHA256 verification of the three requested inputs, all 27 manifest files,
  nine receipt evidence links and the named external foundation: PASS.
- `timeout --kill-after=5s 180 make -j1 semantic-test` in the copied package:
  exit 0 in 11.03 seconds. Regeneration is byte-identical; positive checker,
  receipt and eight isolated assemblies pass. Its negative-test claim has
  the fixture defect in finding 1.
- `python3 -B review-probes.py`, with a 570-second batch guard and 30-second
  bound per checker: exit 0. Complete positive fixture passes; all 32 exact
  shipped mutation constructors reject; two coherent false metadata/closure
  cases reject; six additional probes pass with the interpretations recorded
  above (two Boolean substitutions, two integral-float substitutions,
  collection reordering, and the two-file foundation substitution).
- An unchanged positive and all 32 shipped mutations in the exact incomplete
  fixture: each returns exit 1 with `FileNotFoundError` for `MANIFEST-r8.json`.
- `python3 -B inventory-probes.py`, with an 890-second batch guard and a
  30-second bound per checker: exit 0 in 328.12 seconds; all 178 grouped
  mutations reject, covering the 635-node recursive inventory.
- `ocamlfind ocamlc -package compiler-libs.common -linkpkg <copied-semantic_checker.ml> -o <review-witness>`:
  exit 0 under a 20-second bound. Witness execution on the pinned consumer:
  exit 0 under a 10-second bound; 531 records. Separate physical-line and
  assembly-byte checks also pass.

Raw evidence is retained under
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-semantic-r6-independent-review-cagq1yik`.
It includes `immutable-check.json`, `semantic-test-review.log`,
`recursive-inventory.json`, `recursive-inventory-normalized.json`,
`inventory-probes.py`, `inventory-probe-results.json`, `review-probes.py`,
`probe-results.json`, complete individual probe packages and logs,
`positive-missing-foundation.log`, `shipped-incomplete-fixture-results.json`,
`checker-records.jsonl`, pinned blobs, `independent-source-summary.json` and
`independent-assembly-summary.json`. This report preserves the findings and
reproducers independently of those temporary files.

## Limits and protected state

The verified partial evidence consists of five physical hosts, eight
complete source assemblies and assertion edges, one complete compile-command
occurrence, four complete source-level runtime assertions, one retained
golden and five projection rows. `accepted: false` remains appropriate.
No parser acceptance, generated-artifact reproducibility, source-map
production, CEK outcome, shell execution/status propagation, whole-host
classification, global route coverage or Stage 0 completion follows.

Exact UPLC/Flat/CBOR and source-map producers, parser and evaluator replay,
and the remaining source/copybook/consumer/shared-dependency census remain
open. This tranche does not close the 526 source/copybook obligations.

The migration ledger was already modified at review start. It was never
edited or staged by this review. Its SHA256 before and after review is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
The three immutable submitted inputs and all manifest files were rechecked
at review end. Only this report is included in the review commit.
No push was performed.

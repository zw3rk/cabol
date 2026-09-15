# CABOL Stage 0 semantic census R4 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT** of the submitted verifier package.
The R3 route, canonical-host, host-edge, body-length and full-vector repairs
work for the supplied records. All 17 shipped mutations are refused. Seven
additional false records still pass, including a product with a wrong host
edge and incorrect source/build evidence spans. This review does not close
CABOL Stage 0.

Reviewed immutable package: `/tmp/cabol-baseline-r4-semantic-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.

| Input | Verified SHA256 |
| --- | --- |
| `semantic-tranche.json` | `f7905384972298aa2dadf6e421d42584c0730b798dcf2db94b990cceb7b63a36` |
| `MANIFEST-semantic-r4.json` | `036b4ecd139f00189ab81b7f8a7d0fc7f8ffd5ba7f8df35a7ae00a024878273e` |
| `VALIDATION-semantic-r4.json` | `9f613c6c5cf24241580eeabae3e0af267febbfe0896eb78a7c965e111739f09e` |

All 27 manifest file hashes and all nine receipt evidence hashes match.
The receipt reports 17 mutations, consistent with the independent rerun.
The regenerated candidate is byte-identical. The input package was never
edited or used as a build directory by this review.

## R3 corrections verified

`check_semantic_tranche.py` now derives five complete canonical host records
from pinned Git blobs and a separate expected-path/kind map. It compares
count, unique paths, unique IDs, full IDs, kind, commit, hash and byte length.
All five ordered projection rows derive from those canonical records.
The host kind denotes the role in this bounded tranche; it does not establish
whole-host or whole-repository classification.

| Physical path | Tranche kind | Bytes |
| --- | --- | ---: |
| `test/contracts/negative_literal_test.cabol` | source | 3601 |
| `test/test_negative.ml` | consumer | 43841 |
| `test/dune` | build-input | 10116 |
| `scripts/test_pluc_integration.sh` | consumer | 359303 |
| `test/golden/negative_literal_test.uplc` | artifact | 25886 |

Canonical IDs have the exact form
`physical:<pinned commit>:<physical path>:<SHA256 of pinned blob>`.
The source, consumer, build and route host edges match their expected files.
All five host edges on the submitted sole product also match. Product-list
cardinality and additional products are not checked; see finding 2.

The command locator now finds its start and full physical-line end from
pinned shell bytes without reading the candidate span. Independent line
scanning finds exactly one relevant command at `[187892,188101)`:

```sh
dev_run dune exec --no-build cabol -- compile test/contracts/negative_literal_test.cabol -o test/golden/negative_literal_test.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
```

The interval includes its final newline. Its SHA256 is
`fa2b12df9b6308fc0e835a703ef140cdd1298675ba84020bc97f88d2bfd2e4e7`.
The checker compares the whole route object. Its 14 argv words, after the
`dev_run` wrapper, are exactly:

```text
["dune", "exec", "--no-build", "cabol", "--", "compile",
 "test/contracts/negative_literal_test.cabol", "-o",
 "test/golden/negative_literal_test.uplc", "--source-map",
 "--source-map-file", "$MAP_SINK", "-O", "${OPT_LEVEL:-1}"]
```

Redirections are exactly `[">/dev/null", "2>&1"]`. These are source-level
shell words with quoting removed; variable expansion, the wrapper's behavior
and shell status propagation remain pending. No runtime argv is claimed.

Three additional, fully coherent R3 controls now return exit 1: shortening
the command before `--source-map` while recomputing its hash, argv and empty
redirections; changing source kind and its projection together; and replacing
the full source host ID everywhere while retaining the correct blob hash.
The shipped R4 versions of these three tests are weaker: the route mutant
sets a zero hash without recomputing argv, while the kind/ID mutants do not
update dependent references. The independent coherent probes verify that
the fixes themselves work despite those test limitations.

The four vector records now cover complete continued invocations, including
label, artifact, the raw context-expression spelling and final expectation.
Each is three physical lines. The checker's “four-line” docstring is a minor
wording error; its code correctly requires three lines.

| Full invocation span | Redeemer expression | Source expectation |
| --- | --- | --- |
| `[188199,188404)` | `Constr 0 [I -1]` | `true` |
| `[188658,188852)` | `Constr 0 [I 0]` | `false` |
| `[188852,189046)` | `Constr 0 [I 5]` | `false` |
| `[189046,189242)` | `Constr 0 [I -2]` | `false` |

Each references `test/golden/negative_literal_test.uplc` and passes this raw
shell expression, with `N` replaced by the listed signed integer:

```sh
"$(build_spending_ctx "$NL_DATUM" "$(build_txinfo "List []")" "Constr 0 [I N]")"
```

Independent line scanning checks all four full spans, byte hashes, physical
source lines and final Booleans. The checker compares every vector field to
its pinned reconstruction, including IDs, labels, arguments and pending
status. Actual Data construction and evaluator outcomes remain pending.

## AST builder and assertion evidence retained

All spans are zero-based half-open byte intervals in pinned
`test/test_negative.ml`.

| Binding | Identifier | Full value binding | Value expression |
| --- | --- | --- | --- |
| `neg_lit_contract` | `[32725,32741)` | `[32721,33470)` | `[32742,33470)` |
| `assert_parses` | `[554,567)` | `[550,758)` | `[568,758)` |

The builder format literal is `[32764,33465)`: 697 decoded bytes, exactly one
`%s`, SHA256 `d6cc0033e8eb040efee8643e801c55a3fb68df863de4d69c589f23a539c43183`.
The checker independently visits the pinned OCaml AST and binds every exact
call to argument zero and its enclosing assertion. Its pair-set equality
requires all eight distinct assertion/call edges.

| Assertion | Builder call | Argument zero | Body bytes | Result bytes |
| --- | --- | --- | ---: | ---: |
| `[33571,33633)` | `[33585,33633)` | `[33603,33632)` | 27 | 722 |
| `[33694,33758)` | `[33708,33758)` | `[33726,33757)` | 29 | 724 |
| `[33859,34006)` | `[33873,34006)` | `[33895,34005)` | 90 | 785 |
| `[34175,34249)` | `[34189,34249)` | `[34211,34248)` | 35 | 730 |
| `[34350,34426)` | `[34364,34426)` | `[34386,34425)` | 37 | 732 |
| `[34692,34761)` | `[34706,34761)` | `[34728,34760)` | 30 | 725 |
| `[34879,34951)` | `[34893,34951)` | `[34915,34950)` | 33 | 728 |
| `[35121,35192)` | `[35135,35192)` | `[35157,35191)` | 32 | 727 |

All body lengths are now checked, along with body/result hashes, complete
result bytes and result lengths. Eight isolated OCaml slices, compiled from
the pinned raw format/body literal bytes, reproduce all eight complete
assemblies. Each contains the complete NLT envelope and selected body.

The separate error-path formatter remains `producer: false`. Its application
is `[688,758)`, and its literal `"Unexpected parse error: %s"` is `[704,732)`.
Its identifier field is now consistently named `identifier_span`, distinct
from value-binding and value-expression spans. Source inspection confirms
`assert_parses` accepts `Ok _` and sends `Error err` through the diagnostic
and `assert_failure`. This does not execute the CABOL parser.

## Blocking findings

### 1. Exact source/build evidence records remain partially unchecked

Lines 171–184 check only selected source properties; line 312 checks only
that the candidate build interval starts with `(name test_negative)`.
Three coherent mutations each return exit 0 and the full PASS message:

- Extend procedure evidence from `[1452,1472)` to `[1452,3601)` and recompute
  its correct byte hash. It now includes the entire remaining contract.
- Replace the five linkage-layout entries with five copies of the first.
  All individual hashes are valid, but four distinct declarations disappear.
- Extend the build occurrence from `[2861,2882)` to `[2861,10116)` and
  recompute its correct byte hash. It now claims the remaining Dune file.

This repeats the candidate-selected-boundary weakness fixed for the shell
route. The receipt explicitly promises refusal of altered source spans;
the checker prints a purpose/linkage PASS. Neither follows from the checks
above. Independently derive and compare complete intended source/build
records, including boundaries, hashes and exact layout entries. If layout
is intentionally a selected list, specify that list and verify it exactly;
this review does not require a new full language parser or broader census.

### 2. Additional products bypass every host-edge check

Lines 340–345 validate only `doc["products"][0]`. Appending a second product,
with a new ID and its `source_host_id` set to the OCaml consumer's ID, returns
exit 0. The original product remains correct. Thus a graph with an invented
product and wrong source endpoint passes the claimed product host-edge gate.
Require exactly the intended product set and validate each record. The
submitted single product's correct edges do not validate an arbitrary list.

### 3. Assembly identity and assertion helper metadata can contradict the AST

Setting all eight assembly IDs to the first assembly's ID returns exit 0.
Separately, replacing all assertion `helper` values with `assert_rejects`
returns exit 0. The spans and bytes remain correct in both probes.

Lines 213–238 compare occurrence spans and assertion/call pairs but do not
validate canonical assembly IDs or the emitted helper names. A consumer of
the claimed graph can collapse eight assemblies or read the opposite helper
while the checker reports success. Derive canonical IDs from verified
occurrences, require uniqueness, and compare exact assertion records,
including `helper`. Preserve the correct AST and assembly checks.

## Additional open-dependency integrity gap

Replacing the three open dependencies with three copies of the parser
replay dependency returns exit 0. Lines 323–328 only check list length and
nonempty fields. Compiler and runtime dependencies vanish from that list,
although pending prose elsewhere remains. This is a coverage-record failure,
not evidence that execution has happened. Check distinct required dependency
identities and their blocking fields, or explicitly exclude this list from
claims of verified dependency coverage.

## Commands, mutations and retained evidence

All helper builds and probes ran in review copies. No heavy gate, frontend
implementation, parser replay, public compile route or evaluator ran.

- Python `hashlib.sha256` checks of the three requested files, all 27
  manifest entries and all nine receipt evidence links: PASS.
- `timeout --kill-after=5s 180 make -j1 semantic-test` in the copied package:
  exit 0. Positive structural checks, receipt checks, eight isolated OCaml
  assemblies and all 17 shipped mutation refusals passed. Regeneration was
  byte-identical to the pinned candidate.
- `ocamlfind ocamlc -package compiler-libs.common -linkpkg <copied-semantic_checker.ml> -o <review-witness>`:
  exit 0 under a 20-second subprocess bound. Running the witness against
  the retained pinned consumer blob: exit 0 under a 10-second bound.
- Ten additional independent probe packages each ran
  `python3 -B check_semantic_tranche.py` under a 30-second subprocess bound.
  The three coherent R3 probes returned 1; the seven findings above returned
  0 with the full semantic PASS message.

As in the shipped mutation suite, probe packages omit the immutable receipt
and contain only the candidate, checker and its OCaml visitor. Hash checking
would detect every edited candidate; that does not prove semantic checker
soundness. The original receipt is valid and no stale hash was found.

The seven false-pass mutations, each on a fresh deep copy `d`, are:

```python
# source and dune are their respective independently fetched pinned blobs.
s = d["source"]["procedure"]["evidence"]
s["byte_end"] = len(source)
s["text_sha256"] = hashlib.sha256(source[s["byte_start"]:s["byte_end"]]).hexdigest()

# Separate candidate.
d["source"]["linkage"]["layout"] = [d["source"]["linkage"]["layout"][0]] * 5

# Separate candidate.
s = d["build"]["test_stanza"]
s["byte_end"] = len(dune)
s["text_sha256"] = hashlib.sha256(dune[s["byte_start"]:s["byte_end"]]).hexdigest()

# Separate candidate.
p = copy.deepcopy(d["products"][0])
p["id"] = "product:invented"
p["source_host_id"] = d["consumer"]["host_id"]
d["products"].append(p)

# Separate candidate.
for instance in d["consumer"]["instances"]:
    instance["id"] = d["consumer"]["instances"][0]["id"]

# Separate candidate.
for assertion in d["consumer"]["assertions"]:
    assertion["helper"] = "assert_rejects"

# Separate candidate.
d["open_dependencies"] = [d["open_dependencies"][0]] * 3
```

Raw evidence is retained under
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-semantic-r4-independent-review-riujs1pc/`:
`immutable-check.json`, `semantic-test-review.log`, `checker-records.jsonl`,
`independent-source-summary.json`, `review-probes.py`, `review-probes.json`,
pinned source blobs and all ten probe packages. This report preserves the
mutation definitions and results independently of those temporary files.

## Scope and protected state

The immutable candidate is useful partial evidence for five physical hosts,
eight complete source assemblies and eight exact assertion/call span pairs,
one complete compile-command occurrence, four complete source-level runtime
assertions and one retained golden. Its `accepted: false` is appropriate.

No parser acceptance, compiler artifact reproducibility, actual source-map
production, CEK outcome, shell execution/status propagation, whole-host
classification or Stage 0 completion follows. The exact UPLC/Flat/CBOR and
source-map producers, parser and evaluator replay, and the remaining
source/copybook/consumer/shared-dependency census remain open. Five projection
rows do not close the 526 source/copybook obligations.

The protected migration ledger was already modified at review start. It was
never edited or staged. Its SHA256 before and after review is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is included in the review commit. No push was performed.

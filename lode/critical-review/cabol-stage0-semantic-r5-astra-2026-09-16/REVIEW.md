# CABOL Stage 0 semantic census R5 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT** of the submitted verifier package.
All seven R4 findings are repaired, all 24 shipped mutations are refused,
and the immutable receipt is valid. The structural checker still accepts
false values in existing semantic metadata, including the source purpose,
assertion-helper identity and parser-replay status. These gaps prevent
acceptance of the verifier's semantic-record and closure claims. They do
not invalidate the correct pinned spans and assemblies in the submitted
candidate. CABOL Stage 0 remains open.

Reviewed package: `/tmp/cabol-baseline-r4-semantic-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Prior review: `lode/critical-review/cabol-stage0-semantic-r4-astra-2026-09-16/REVIEW.md`.

| Input | Verified SHA256 |
| --- | --- |
| `semantic-tranche.json` | `a0090097634a14248e20d60a34aa24aeb360d57e35558971bd1996d438d4eeac` |
| `MANIFEST-semantic-r5.json` | `b1497bc3e1932273c56c94fb9a8286dd5e5cf258483ff1b0d5b56d75e1ad254a` |
| `VALIDATION-semantic-r5.json` | `c6140a0a6cd948a261ee8bd34372ec305b6b2cb0bf0088892210228a2fcb5e6c` |

All 27 manifest file hashes and all nine receipt evidence links match.
Regeneration in a review copy is byte-identical. The submitted package
was never edited or used as a build directory by this review.

## R4 repairs verified

The checker reconstructs the intended source and Dune physical lines from
pinned bytes without taking their boundaries from the candidate. A separate
review scan using `splitlines(keepends=True)` confirms these exact zero-based,
half-open byte intervals and their hashes:

| Record | Span | SHA256 |
| --- | --- | --- |
| Purpose line | `[164,197)` | `c8257642a9734a3630cdb88c70be18ba6c74a6bcac36ccacdaba80466e27242e` |
| Procedure line | `[1445,1472)` | `508aa9b7ac44f6abaf7c554b003a7cfbec03366f09b91d92681a93094446c004` |
| Dune registration line | `[2860,2882)` | `dd85d11fd08c3a8637fd3ce6563821e5527b1aafa6b229f661cf8032ed7bd9a4` |

These now include the full line indentation and final newline. The Dune
record is the exact `(name test_negative)` physical line, not an entire
Dune stanza or a claim that its test has run.

The linkage section is exactly `[1186,1445)`, with SHA256
`877d9d29c536976c86915b4b89b9b2c240f59b55c81dcd37f2cbf2a3b933f30a`.
Its selected ordered layout records are exactly:

| Declaration | Span |
| --- | --- |
| `01 SCRIPT-CONTEXT.` | `[1210,1236)` |
| `05 D-TRANSACTION.` | `[1236,1261)` |
| `05 D-REDEEMER.` | `[1301,1323)` |
| `10 R-VAL    PIC S9(18) USAGE COMP-5.` | `[1323,1370)` |
| `05 SCRIPT-INFO.` | `[1370,1393)` |

All five hashes match independent source slices. This is a selected layout
list, not an exhaustive list of every declaration in the section. The
checker enforces the exact intended selection. Coherent extension of the
procedure or Dune evidence to the end of its file is refused, including
when the replacement hash is correct. The shipped duplicated-layout
mutation is also refused.

The product list now contains exactly one fully compared record:
`product:assembly:negative-literal`. Its source, consumer, build, route and
artifact edges all match the five canonical hosts. Each of those five
edges was also independently mutated and refused. The shipped extra-product
mutation is refused. The product's pending compiler-artifact link remains
explicit; this edge graph does not establish that the eight builder
assemblies generated the retained golden.

Assembly IDs now have the exact form
`assembly:test/test_negative.ml:<call start>:<call end>`, with eight unique
IDs. The duplicated-ID mutation and a separate unique but incorrect ID
are both refused. Each assertion record is fully compared to the independent
AST reconstruction, including `helper: "assert_parses"`, assertion span and
builder span. Both the shipped helper-name mutation and an independently
changed individual assertion helper are refused. The separate top-level
`consumer.assertion_helper` object is still unchecked; see finding 1.

The three dependency records are now compared in full, with exact identities:

- `dep:cabol-parser-execution`, blocking `parser_result` and `diagnostic`.
- `dep:cabol-uplc-route`, blocking `artifact_producer`, `source_map` and `compile_status`.
- `dep:cabol-runtime-vectors`, blocking `evaluation` and `artifact_identity`.

All have the expected CABOL lane owner and `semantic-replay` work package.
Exact row IDs, questions, required evidence, evidence sources and reason
codes are checked. The parser and compile rows use `unreplayed-execution`;
the runtime row uses `unavailable-execution`. The shipped duplicated-row
mutation and separate metadata mutations of each of the three rows are
refused. These are correct open-dependency records, not completed execution.

## Earlier evidence retained

The five host records still compare in full against pinned Git blobs,
including canonical IDs, kind, commit, hash and length. IDs use
`physical:<pinned commit>:<path>:<pinned blob SHA256>`.

| Path | Tranche kind | Bytes |
| --- | --- | ---: |
| `test/contracts/negative_literal_test.cabol` | source | 3601 |
| `test/test_negative.ml` | consumer | 43841 |
| `test/dune` | build-input | 10116 |
| `scripts/test_pluc_integration.sh` | consumer | 359303 |
| `test/golden/negative_literal_test.uplc` | artifact | 25886 |

The source, consumer, build and route host references are exact. All five
ordered projection rows derive from the canonical host records. Host kind
is the role in this bounded tranche, not whole-host classification.

The independent compiler-libs visitor emitted 531 pinned-consumer records.
The builder identifier is `[32725,32741)`, full binding `[32721,33470)` and
value expression `[32742,33470)`. Its format literal is `[32764,33465)`,
697 decoded bytes, exactly one `%s`, SHA256
`d6cc0033e8eb040efee8643e801c55a3fb68df863de4d69c589f23a539c43183`.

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

Every body hash/length, complete result byte sequence, result hash/length,
call/argument edge and assertion/call edge passes the retained checks.
Eight isolated OCaml slices reproduce the complete assemblies from the
pinned raw format/body literal bytes.

The diagnostic formatter remains `producer: false`, with identifier
`[554,567)`, full binding `[550,758)`, value expression `[568,758)`,
application `[688,758)` and literal `[704,732)`. Manual source inspection
confirms that `assert_parses` calls `Parse.parse_string`, accepts `Ok _`
and sends `Error err` through `assert_failure` and the error formatter.
This inspection does not execute the CABOL parser.

The full compile-command occurrence remains `[187892,188101)`, SHA256
`fa2b12df9b6308fc0e835a703ef140cdd1298675ba84020bc97f88d2bfd2e4e7`.
Its 14 words after the `dev_run` wrapper are exactly:

```text
["dune", "exec", "--no-build", "cabol", "--", "compile",
 "test/contracts/negative_literal_test.cabol", "-o",
 "test/golden/negative_literal_test.uplc", "--source-map",
 "--source-map-file", "$MAP_SINK", "-O", "${OPT_LEVEL:-1}"]
```

Redirections are exactly `[">/dev/null", "2>&1"]`. This records source-level
shell words with quotes removed, not runtime argument expansion.

Independent physical-line scans confirm the four complete three-line
`run_test` invocations, their hashes, labels, artifact arguments, raw context
expressions and source expectations:

| Span | Redeemer expression | Expectation |
| --- | --- | --- |
| `[188199,188404)` | `Constr 0 [I -1]` | `true` |
| `[188658,188852)` | `Constr 0 [I 0]` | `false` |
| `[188852,189046)` | `Constr 0 [I 5]` | `false` |
| `[189046,189242)` | `Constr 0 [I -2]` | `false` |

Each references `test/golden/negative_literal_test.uplc` and passes the raw
expression `$(build_spending_ctx "$NL_DATUM" "$(build_txinfo "List []")" "Constr 0 [I N]")`.
Data construction and evaluator outcomes remain pending. The checker's
“four-line” docstring still disagrees with its correct three-line check;
this is only a wording issue.

## Blocking findings

### 1. Existing semantic metadata can still contradict the verified evidence

`check_semantic_tranche.py` lines 190–210 compare purpose evidence but never
check `source.purpose.name`. Lines 245–254 compare producer spans but omit
`producer.kind`. The complete `consumer.assertion_helper` object is never
read. Lines 291–304 check diagnostic spans and the producer Boolean but omit
its role. Six independent mutations each return exit 0 with the full semantic
PASS message:

```python
# Each mutation starts from a fresh deep copy d of the original candidate.
d["source"]["purpose"]["name"] = "MINTING"

# Separate candidate.
d["consumer"]["assertion_helper"]["name"] = "assert_rejects"

# Separate candidate.
d["consumer"]["assertion_helper"]["meaning"] = "success path rejects a successfully parsed value"

# Separate candidate.
d["consumer"]["assertion_helper"]["status"] = "parser execution complete; all eight sources accepted"

# Separate candidate.
for instance in d["consumer"]["instances"]:
    instance["producer"]["kind"] = "Buffer.contents"

# Separate candidate.
d["consumer"]["diagnostic_formatter"]["role"] = "successful CABOL source builder"
```

These are existing semantic fields, not invented extension keys. All pinned
spans, hashes, assembly bytes, canonical IDs, product records and dependency
records remain intact. A graph consumer can read the wrong script purpose,
helper behavior or producer kind from a candidate that passes the checker.
The helper status can explicitly claim execution that the package did not
perform. Correct adjacent assertion records and open-dependency rows do not
make these contradictory fields correct.

Compare complete intended semantic records, deriving source/AST facts from
the pinned evidence. Require exact pending statuses where execution is out
of scope. Alternatively remove these fields from the checked artifact or
explicitly define an unverified annotation boundary and narrow the success
claim. A whole-record/schema audit is appropriate here; checking only the
newly reported leaves would repeat the partial-record failure pattern.
This repair does not require parser replay, a wider census or a heavy gate.

### 2. Scope and foundation assertions bypass the checker

Two further fresh-copy probes each return exit 0:

```python
# Coherently move the excluded execution work into the claimed closed set.
d["scope"]["closed_for"] += [
    "CABOL parser/checker execution", "UPLC regeneration",
    "runtime CEK evaluation", "shell status propagation",
]
d["scope"]["outside_scope"] = []

# Separate candidate: replace both fields of the claimed foundation identity.
d["foundation_input"] = {
    "manifest": "MANIFEST-invented.json",
    "manifest_sha256": "0" * 64,
}
```

The checker reads neither object. The scope mutation leaves the independently
checked pending dependency rows in place, so the resulting document is
contradictory; the checker does not reject that false closure assertion.
The original submitted scope is accurate and the original foundation digest
matches the real manifest. No stale receipt or false completed execution was
found in the immutable submission itself. These probes establish validation
omissions, not evidence that an immutable receipt can be silently altered.
Bind the intended scope and foundation record as part of the bounded input
contract, or explicitly exclude their claims from verified output.

## Tests and evidence

All execution occurred in review copies. No frontend implementation,
heavyweight gate, parser replay, public compile route or evaluator ran.

- Python SHA256 checks of the three requested inputs, 27 manifest files and
  nine evidence links: PASS, repeated against the immutable inputs at the end.
- `timeout --kill-after=5s 180 make -j1 semantic-test` in the copied package:
  exit 0. Positive checks, receipt verification, eight isolated OCaml
  assemblies and all 24 shipped mutation refusals pass. Regenerated candidate
  bytes equal the pinned candidate.
- `ocamlfind ocamlc -package compiler-libs.common -linkpkg <copied-semantic_checker.ml> -o <review-witness>`:
  exit 0 under a 20-second subprocess bound. The witness against the pinned
  consumer blob returns exit 0 under a 10-second bound; 531 records retained.
- `python3 -B review-probes.py` under a 180-second subprocess bound:
  exit 0. Each of 20 fresh candidate packages runs
  `python3 -B check_semantic_tranche.py` under its own 30-second bound.
  Eight false records above return 0. Twelve controls return 1: unique wrong
  assembly ID; each of five product host edges; metadata of each of three
  dependencies; individual assertion helper; coherent procedure extension;
  coherent Dune extension.

As in the shipped mutation tests, each probe package contains only the
candidate, checker and OCaml witness, without the immutable receipt.
Receipt hashing would detect any edited candidate. Hash authenticity and
semantic validation are distinct checks; valid hashes do not show that the
checker rejects a newly generated false semantic record.

Raw evidence is retained under
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-semantic-r5-independent-review-_3dnbw8a`:
`immutable-check.json`, `semantic-test-review.log`, `checker-records.jsonl`,
`independent-source-summary.json`, `review-probes.py`, `review-probes.json`,
pinned blobs and all 20 probe packages. This report preserves the eight
false-pass mutations and their results independently of those temporary files.

## Limits and protected state

The candidate retains useful verified partial evidence: five physical hosts,
eight complete source assemblies and exact assertion edges, one complete
compile-command occurrence, four complete source-level runtime assertions,
one retained golden and five projection rows. Its `accepted: false` is
appropriate. No parser acceptance, generated-artifact reproducibility,
source-map production, CEK outcome, shell execution/status propagation,
whole-host classification or Stage 0 completion follows.

Exact UPLC/Flat/CBOR and source-map producers, parser and evaluator replay,
and the remaining source/copybook/consumer/shared-dependency census remain
open. This tranche does not close the 526 source/copybook obligations.

The migration ledger was already modified at review start. It was never
edited or staged by this review. Its SHA256 before and after review is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is included in the review commit. No push was performed.

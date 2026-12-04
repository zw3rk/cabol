# CABOL Stage 0 semantic census R2 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT** of the submitted verifier and validation
package. The R1 formatter-selection defect is corrected in the exact R2
candidate. The verifier still accepts false call associations, assertion
coverage, route arguments, and projection rows within its claimed closed scope.
This review does not reopen the quarantined R1 or close CABOL Stage 0.

Reviewed immutable input: `/tmp/cabol-baseline-r4-semantic-work`, pinned source
commit `e6827f7ef3aca40b685f08f7de10c36af280540e`.

| Input | Verified SHA256 |
| --- | --- |
| `semantic-tranche.json` | `45312891be8becc29da4f67f7c36d97cda2851804dba5218215e994416f83ab9` |
| `MANIFEST-semantic-r2.json` | `2728696109d14bd4325df0eef96bb10a8af801ea40b6e3419a7af1fcf371c313` |
| `VALIDATION-semantic-r2.json` | `9f5db38e23c819dcb36784a6dac1fd417fedaefbec440f610979478bbff38de8` |

Every file hash in the R2 manifest matches. The validation receipt itself has
two stale internal hashes, detailed below. All execution and mutation probes
ran in a separate review copy. The submitted package was not edited.

## Verified correction and exact AST evidence

The compiler-libs visitors parse the pinned `test/test_negative.ml` bytes.
`Printf.sprintf` selection is now restricted to `neg_lit_contract`'s value span.
The decoded format is 697 bytes, SHA256
`d6cc0033e8eb040efee8643e801c55a3fb68df863de4d69c589f23a539c43183`.
It contains one `%s`. Its raw `{|...|}` literal occupies 701 bytes.

All spans below are zero-based half-open byte intervals in that pinned file.

| AST occurrence | Span |
| --- | --- |
| `neg_lit_contract` identifier | `[32725,32741)` |
| Full `neg_lit_contract` value binding (`pvb_loc`) | `[32721,33470)` |
| Its value expression | `[32742,33470)` |
| Its `Printf.sprintf` application | `[32749,33470)` |
| Actual format literal | `[32764,33465)` |
| `body` argument to `Printf.sprintf` | `[33466,33470)` |
| `assert_parses` identifier | `[554,567)` |
| Full `assert_parses` value binding | `[550,758)` |
| Its value expression | `[568,758)` |
| Its diagnostic `Printf.sprintf` application | `[688,758)` |
| Diagnostic literal `"Unexpected parse error: %s"` | `[704,732)` |

The candidate's `builder_binding.span` and per-instance `binding_span` contain
the identifier span, not the full value-binding span. The driver emits the
full binding separately, but the candidate discards it. The same distinction
applies to `diagnostic_formatter.binding_span`. Preserve or name these span
kinds explicitly before claiming complete binding-span evidence.

The exact candidate lists all eight direct calls and their correct bodies:

| Call span | Body literal span | Result byte length |
| --- | --- | ---: |
| `[33585,33633)` | `[33603,33632)` | 722 |
| `[33708,33758)` | `[33726,33757)` | 724 |
| `[33873,34006)` | `[33895,34005)` | 785 |
| `[34189,34249)` | `[34211,34248)` | 730 |
| `[34364,34426)` | `[34386,34425)` | 732 |
| `[34706,34761)` | `[34728,34760)` | 725 |
| `[34893,34951)` | `[34915,34950)` | 728 |
| `[35135,35192)` | `[35157,35191)` | 727 |

Every result begins with the exact bytes `\n       IDENTIFICATION DIVISION.`
and contains the full `NLT` program envelope, including SPENDING, storage,
linkage, procedure, the selected body, ACCEPT, and END CONTRACT. The independent
checker compiles and executes eight isolated OCaml slices from raw literal
spans. All stdout bytes match the candidate's full results and hashes.

The diagnostic formatter is correctly classified as an error-path consumer
with `producer: false`. `assert_parses` invokes `Parse.parse_string`; `Ok _`
succeeds and `Error err` reaches the diagnostic formatter and `assert_failure`.
This establishes source-level assertion meaning. It does not establish parser
acceptance by execution.

## Blocking findings

1. **Call-to-body identity is not checked.**
   `check_semantic_tranche.py:121–146` compares only the set of call spans, then
   independently fetches whichever literal each supplied `body_span` names.
   It never checks that this literal is argument zero of that call. Swapping
   the first two bodies together with their body hashes, lengths, results, and
   result hashes leaves the call spans unchanged and returns exit 0. The OCaml
   slice also uses the supplied body span, so it repeats the wrong association.
   Reconstruct each call's argument edge first and compare the complete
   occurrence/body/binding/format/result record. Add this coherent swap as a
   negative test and retain the unchanged candidate as the positive case.

2. **Eight assertion records do not prove eight assertion consumers.**
   Lines 127–133 check length and individual containment. Replacing all eight
   entries with eight copies of the first assertion returns exit 0. Seven
   required consumer edges disappear. Reconstruct the exact assertion-to-call
   edge set from the AST, enforce uniqueness, and compare it with the report.

3. **Exact route and projection claims exceed the checks.**
   Lines 182–191 check an argv prefix and membership of two paths, not the
   command's complete argument vector. Appending `--invented-option` returns
   exit 0. Separately, the projection is checked only for length at line 72.
   Replacing its first row with an invented row and forged host ID also returns
   exit 0. Reconstruct exact argv/redirections and all five projection records
   from pinned evidence, then compare every field and reject duplicates or
   replacements. The shipped projection mutation merely adds a sixth row.

4. **Validation receipt hashes do not identify the submitted Python tools.**
   `VALIDATION-semantic-r2.json:35–36` records these mismatches:

   | Field | Recorded | Actual, also in the manifest |
   | --- | --- | --- |
   | `builder_sha256` | `a3486a75b37feeb495206cac040a12f0fe440cbd56765872ab369bb5a1edd0c1` | `9c25dd2d03c5ee34e6a81fd0f5556475d1b23bce7dac2342c957b2a17bcc435d` |
   | `checker_sha256` | `c23510f29840380f1619622f8039b985cd7f90a3d035e90b40415fc0bcb68ae0` | `53d654f387424c3b9c4a66fba02479519c251f72a3ca82448782e5aa54e91a6e` |

   Its command result at line 27 also says four mutation tests, while the
   actual suite and log contain six. Generate a consistent receipt from the
   final immutable files and exact bounded run, then verify the receipt.

These are observed verifier failures. The correct unmodified R2 assembly is
useful partial evidence, but it does not make these checks sound.

## Commands and outcomes

- `shasum -a 256 semantic-tranche.json MANIFEST-semantic-r2.json VALIDATION-semantic-r2.json`:
  all three requested hashes match. A Python SHA256 comparison of every
  `MANIFEST-semantic-r2.json.files` entry found zero mismatches.
- In a separate copied package,
  `timeout --kill-after=5s 120 make -j1 semantic-test`: exit 0. The candidate
  regenerated byte-identically. The positive checker, eight OCaml slices, and
  six shipped mutation refusals passed, including the nearby formatter and
  coherently hashed forged diagnostic result.
- `ocamlfind ocamlc -package compiler-libs.common -linkpkg semantic_driver.ml -o <review-driver>`
  followed by `<review-driver> <pinned-test_negative.ml>`: exit 0 under 20-second
  and 10-second subprocess bounds. The independent checker visitor also ran
  through the focused target.
- Four additional copied-candidate probes each invoked
  `python3 -B check_semantic_tranche.py` with a 30-second bound. All returned
  exit 0 and the checker's full PASS message, contrary to the intended refusal.
  The original copied candidate was restored afterward.

The extra mutations were exactly:

```python
# Each starts from a fresh deep copy of the unmodified JSON candidate.
a, b = doc["consumer"]["instances"][:2]
for field in ("body_sha256", "body_byte_length", "result_sha256",
              "result_byte_length", "result"):
    a[field], b[field] = b[field], a[field]
a["producer"]["body_span"], b["producer"]["body_span"] = (
    b["producer"]["body_span"], a["producer"]["body_span"])

# Separate fresh candidate:
doc["consumer"]["assertions"] = [doc["consumer"]["assertions"][0]] * 8

# Separate fresh candidate:
doc["route"]["argv"].append("--invented-option")

# Separate fresh candidate:
doc["projection"][0] = {
    "row_id": "cabol:invented.cabol", "host_id": "physical:forged",
    "projected_kind": "artifact", "status": "candidate-projection"}
```

Raw focused output, AST records, and mutation results were retained in
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-semantic-r2-independent-review-yrn1o680/`
as `semantic-test-review.log`, `driver-records.json`, and `review-probes.json`.
This report retains the findings and complete mutations independently of those
temporary files. No heavy gate, compiler product build, runtime evaluation,
or frontend modification was needed for this review.

## Remaining scope and protected state

The submitted tranche explicitly covers five physical hosts, eight direct
builder instances, one public compile command occurrence, four runtime
assertion lines, one retained golden, and five candidate projection rows. It
does not close the 526 source/copybook obligations or the full CABOL Stage 0.
The candidate keeps `accepted: false` and three explicit open dependencies.
That global scope boundary is appropriate.

After the verifier and receipt fixes, parser replay, exact UPLC/Flat/CBOR and
source-map production, four runtime vector evaluations, shell execution/status
propagation, and the remaining source/copybook/consumer/shared-dependency census
remain open. The five-row projection cannot stand for complete classification
of every embedded program in `test/test_negative.ml` or every route in the
integration script. No whole-host or full Stage 0 closure follows here.

The protected migration ledger was already modified when this review began.
It was read only to hash it and was never staged or edited. Its SHA256 before
and after review was
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is authorized for the review commit.

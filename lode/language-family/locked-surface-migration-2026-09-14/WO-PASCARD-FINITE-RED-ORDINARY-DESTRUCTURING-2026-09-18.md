# PasCard finite-red design: ordinary option destructuring — 2026-09-18

Design only. The closed contract is the eight data rows below. Authority:
[`FINITE-RED-PROTOCOL-2026-09-18.md`](./FINITE-RED-PROTOCOL-2026-09-18.md),
the cancelled launch order in
[`STAGE0-TEST-ARCHITECTURE-RESET-2026-09-18.md`](./STAGE0-TEST-ARCHITECTURE-RESET-2026-09-18.md),
and CURRENT STEERING in the five-language goal. No predecessor matrix is
required coverage. No test or production change is part of this commit.

**Immutable production base:** `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f`.
The clean checkout at `/private/tmp/pascard-baseline-r4-work` was read only.
A Git archive of that exact commit supplied the measurement implementation;
its Makefile and all five source files were compared byte for byte with
`git show` before this document was written. Astra ran every command below.

**Single seam S1:** `src.census.source_inventory` →
`src.check.validate_ownership_obligations`, using actual
`src.census.ocaml_facts`, fresh `src.check._checker_facts`, and the validator's
`src.check._required_external_call`. These are existing base functions with
unchanged arguments and return values. Native execution establishes which
ordinary `Some` destructuring binding reaches the external function.

**Exactly one source pair:** external origin versus its local denied sibling.
Both are valid OCaml and execute successfully. No Dune ownership declaration
or authenticated compilation-context certificate is supplied to the census.
The external call therefore needs an unresolved ownership obligation. The
local sibling must not acquire one. No rows, facts or dependencies are
fabricated, deleted or changed before validation.

## Pinned specimens and commands

All relative source paths in the table are relative to
`/private/tmp/pascard-finite-red-ordinary-destructuring-20260918/option-specimens`,
at immutable fixture commit `e231be34e85fa64cdd5cc226647d943ca6f36e8c`.
The fixture commit is retained in `option-specimens.bundle`. Source blocks
below are exact UTF-8 bytes, each ending with LF.

`external/host.ml` (105 bytes):

```ocaml
let origin = Cabol_fake.Pascard.compile_source
let Some selected = Some origin
let result = selected "x"
```

`local/host.ml` (86 bytes):

```ocaml
let origin x = "local:" ^ x
let Some selected = Some origin
let result = selected "x"
```

Shared `support/cabol_fake.ml`:

```ocaml
module Pascard = struct
  let compile_source x = "external:" ^ x
end
```

Shared `support/runner.ml`:

```ocaml
let () = print_endline Host.result
```

The runner is outside the inventory, so observing the value introduces no
extra host call. Its bytes and the external support are compiled for both
sides. Support SHA-256:
`f4db3a2d6f9864c4b09bc293d1f0e51bf776ca4d2ef46bf295f28add7e9fb6bc`;
runner SHA-256:
`d5fa4d29e742589ffd85011428f0b92db462fe115062f9005b682469dd6499a8`.

Every table command has cwd
`/private/tmp/pascard-finite-red-ordinary-destructuring-20260918` and a
45-second outer subprocess deadline. The retained `observe.py` is measurement
plumbing with no expected answers, assertions, registry or verdicts. It
serializes complete real facts and rows. `R` below means its actual `rows[0]`.
The checker mode additionally records the complete calls selected by
`_required_external_call`; the validator mode records the actual diagnostics.
The table assertions are the entire future red contract. JSON `true`/`false`
in the table are booleans; dependency and call lists are exact ordered lists.

The `native` mode runs these exact argv sequentially, with cwd the respective
`option-specimens/external` or `option-specimens/local` directory and a
20-second deadline per command:

```text
["ocamlc", "-I", "../support", "-I", ".", "-o", "host.exe", "../support/cabol_fake.ml", "host.ml", "../support/runner.ml"]
["./host.exe"]
```

Both compiler commands exit 0. Their stdout is empty; each stderr SHA-256 is
`181e44a6d55ae8b28c02ea7df1ca3fe235703fb669eeaae1ea1de391b1ee0f01`.
The retained stderr is OCaml warning 8 for the ordinary partial `Some` pattern;
it is not a compile failure. The runtime outputs in L01/L02 are measured bytes.
Native mode forwards runtime streams; nested compiler/run streams are retained
separately. The helper was freshly built with `["make", "-j", "1", "build"]`
in the archived `base` directory under a 60-second deadline: exit 0, empty
stderr, stdout SHA-256
`76cf6ffa758a48b9f561888f3b1271c0e51d5fda523ca9fae42905b8dae4d4ec`.
No full gate was run.

## Closed leaf table — S1 only, 8 data rows

Polarity is external-origin positive (`+`) versus local denied sibling (`−`).
A negative is compiler-valid; it denies external ownership, not OCaml validity.
All exits below are command exits. `fail-for-defect` reports failure of the
specified semantic assertion, not failure to execute measurement plumbing.

| ID | Polarity | Seam | Source path | Source SHA-256 | Command | Exit | Stdout SHA-256 | Stderr SHA-256 | Assertion | Base result |
|----|----------|------|-------------|----------------|---------|------|----------------|----------------|-----------|-------------|
| L01 | + | S1 | `external/host.ml` | `be5eb3b64bfb9da5baa0cbd4649232f99349ac3740ae58e68f2961c2ce2f3958` | `["python3", "-B", "/private/tmp/pascard-finite-red-ordinary-destructuring-20260918/observe.py", "native", "external"]` | 0 | `48dd1abfa1832e49a3f1e5c02f5cb3ed24cbe73de8cfcea2e604e7c6896b83b7` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `exit == 0; stdout == b"external:x\n"; stderr == b""` | `pass-control`: exit 0; `external:x\n` |
| L02 | − | S1 | `local/host.ml` | `e2e0696400ae71926b4ef832c8dd9138f5b7a602d8bf75f5feaa34b5cffea418` | `["python3", "-B", "/private/tmp/pascard-finite-red-ordinary-destructuring-20260918/observe.py", "native", "local"]` | 0 | `f540a1ccd59dd6ce324cb6243b882bfde8698890529d6e4e9edc4a28b71c5e7d` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `exit == 0; stdout == b"local:x\n"; stderr == b""`; external origin is denied | `pass-control`: exit 0; `local:x\n` |
| L03 | + | S1 | `external/host.ml` | `be5eb3b64bfb9da5baa0cbd4649232f99349ac3740ae58e68f2961c2ce2f3958` | `["python3", "-B", "/private/tmp/pascard-finite-red-ordinary-destructuring-20260918/observe.py", "producer", "external"]` | 0 | `0ee912d43f0c374434a3ce6b721598bb52043a9e4fcf2cdf525753b7cc3ae1b0` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `[(d.id, d.evidence_source.span.start, d.evidence_source.span.end) for d in R.open_dependencies] == [("dep:call:external/host.ml:92:104", 92, 104)]` and `R.baseline_status == "open"` | `fail-for-defect`: exact dependency list `[]`; status `"measured"` |
| L04 | − | S1 | `local/host.ml` | `e2e0696400ae71926b4ef832c8dd9138f5b7a602d8bf75f5feaa34b5cffea418` | `["python3", "-B", "/private/tmp/pascard-finite-red-ordinary-destructuring-20260918/observe.py", "producer", "local"]` | 0 | `03933f5cf4b6a0b3b1018b72dd5b9c80d5958d510419ddaf5eea0844e9dd2a6a` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `R.open_dependencies == []` and `R.baseline_status == "measured"`; local call requires no external ownership | `pass-control`: exact dependency list `[]`; status `"measured"` |
| L05 | + | S1 | `external/host.ml` | `be5eb3b64bfb9da5baa0cbd4649232f99349ac3740ae58e68f2961c2ce2f3958` | `["python3", "-B", "/private/tmp/pascard-finite-red-ordinary-destructuring-20260918/observe.py", "checker", "external"]` | 0 | `d01d3dfb26f9fe055e330a02b1b39ea10c3f06cc11f7ae3432a2e69c720a288a` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `[(c.id, c.start, c.end) for c in required_calls] == [("call:external/host.ml:92:104", 92, 104)]` | `fail-for-defect`: exact required-call list `[]` |
| L06 | − | S1 | `local/host.ml` | `e2e0696400ae71926b4ef832c8dd9138f5b7a602d8bf75f5feaa34b5cffea418` | `["python3", "-B", "/private/tmp/pascard-finite-red-ordinary-destructuring-20260918/observe.py", "checker", "local"]` | 0 | `9890e685e8bc2f6ac5f096384a14d5165a8385d651850f4ad539e5791af98578` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `required_calls == []`; neither local application requires external ownership | `pass-control`: exact required-call list `[]` |
| L07 | + | S1 | `external/host.ml` | `be5eb3b64bfb9da5baa0cbd4649232f99349ac3740ae58e68f2961c2ce2f3958` | `["python3", "-B", "/private/tmp/pascard-finite-red-ordinary-destructuring-20260918/observe.py", "validator", "external"]` | 0 | `cbce7e654a62ee0e1783cf9fe4770b47bb78aac0c2977b136bffd0c7aae3e749` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `(diagnostics == [] and R.baseline_status == "measured") == false`; unresolved external origin must not obtain accepted measured closure | `fail-for-defect`: diagnostics `[]`; status `"measured"`; accepted measured closure `true` |
| L08 | − | S1 | `local/host.ml` | `e2e0696400ae71926b4ef832c8dd9138f5b7a602d8bf75f5feaa34b5cffea418` | `["python3", "-B", "/private/tmp/pascard-finite-red-ordinary-destructuring-20260918/observe.py", "validator", "local"]` | 0 | `79eb8f123a2439b252bcc88445e7c6daf64ec913afe33a0563f9a6157661a498` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `diagnostics == []` and `R.baseline_status == "measured"`; accept the local sibling with zero external obligations | `pass-control`: diagnostics `[]`; status `"measured"` |

The compiler-libs facts locate the external application at `[92,104)` and
the local selected application at `[73,85)`; the local concatenation is
`[15,27)`. Both sides report `parse_status = "OK"`. These locations come from
fresh compiler facts and pinned bytes. Source spelling is not the oracle:
native execution identifies the external/local result, and exact production
obligation lists establish the ownership claim.

L03, L05 and L07 expose the same measured omission at the producer/checker/
validator boundary. On the base, the validator returns `[]` for the unchanged
external producer row whose status is `measured`. **Limitation:** the validator
does not independently reject that false closure; its fresh checker also omits
the external origin. L07 asserts the composed admission of measured closure,
not a fabricated standalone refusal diagnostic. A later correct `open` producer
row may be accepted by the validator and pass L07; L03/L05 separately require
the exact external obligation. The local sibling's empty lists are successful
semantic controls, not an empty leaf set.

## Retained raw evidence

Evidence root:
`/private/tmp/pascard-finite-red-ordinary-destructuring-20260918`.
For each literal ID L01 through L08, `measurements/<ID>.json` records exact
argv, cwd, deadline, exit and stream hashes; `measurements/<ID>.stdout` and
`.stderr` retain unmodified streams with the table's hashes. Compiler/run
transcripts are `measurements/external-compile.*`, `external-run.*`,
`local-compile.*`, and `local-run.*`. Complete observed facts and source rows
are in the six producer/checker/validator stdout files, not reconstructed
from this document.

- `observe.py`: `e6fa1fd6c79efc3d393a12da63f2da2ef3cdb6bece0fcebc5932e07fc3b71575`.
- `commands.json`: `bc90ad3bacd2d4d2c6d6d01c7cf6e15c3374ded1a59d43c3861e17d998b50b06`.
- `provenance.json`: `b400cef8561f14524e43627766e7f49ca818b5f5033f5c70b84ae7b08e3a195e`.
- `option-specimens.bundle`: `26996610408104dd8e26570d3938439262abff422aaad9eb4386047d6c339648`.
- Fresh `base/_build/ocaml_inventory`: `5011843998a57f4d2cd5d878c5a2897b7e9c9e17d91ff0f93223304282d05142`.
- `option-specimens/external/host.exe`: `dc27a57997202690b2d040629821ea3032df6cf4e8f3ddd3cd28a691b3ca1805`.
- `option-specimens/local/host.exe`: `b6040f4a04be9a3be9abfd11a09b2670cb679c86a2499b53154098e0b7c8a8ee`.
- `SHA256SUMS`: `dd43cdefa4ff8768d0e3788b5ea4c99acc90a6d9c3f605265fa7b06c05a9ddd8`.
- `retained-evidence.tar.gz`: `5f8621318e1172be997566692e175a90667b9ec21683e98a4ea64228e3c56193`.

The archive contains the exact source pair, native support and runners,
fixture Git bundle, measured base source/helper bytes, measurement script,
raw transcripts and hash manifest. `provenance.json` records resolved Nix tool
paths, base source hashes and base HEAD/status command results. The base
checkout remained at the immutable commit with empty porcelain status.

## Stop conditions

Stop at this design commit. Do not author a test before it exists. This design
does not open a production ACL or record red-test acceptance. Any later author
must copy exactly L01–L08 and the pinned source bytes, retain complete actual
observations, and run the protocol's mechanical preflight before a different
Astra reviews the immutable red commit.

Stop and return this design if either valid source fails native compilation
or execution; a source/evidence hash differs; a helper/import/tool fails; a
command times out; a measurement produces no leaves; a row/fact is replaced
with invented data; or the semantic base outcome cannot be reproduced. Such
failures are inconclusive, never semantic reds. Do not add a third specimen,
mutation, seam or historical leaf to repair a failure. Reviews name broken
row IDs and cannot expand this table.

Held tests remain unapplied. Other language designs wait. Do not revive the
cancelled packages or CardaLog R7a30, edit unrelated dirt, or push.

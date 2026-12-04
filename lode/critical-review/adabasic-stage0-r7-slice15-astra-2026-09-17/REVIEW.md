# AdaBasic Stage 0 R7 slice 15 — independent Astra review

**REJECT.** The new virtual table catches isolated table mutations and invokes
the real AdaBasic checker, but it does not prove every claimed program. Full
`check()` accepts missing, forged, and unbound program records. It also accepts
a virtual program reconstructed entirely from an OCaml comment, with `ignore`
reported as its producer. Exact literal bytes, HTML coverage, physical-host and
consumer joins, reads-denied checking, and timeout-cache behavior have further
defects. Obligation 1 remains open; obligations 2–8 remain open unchanged.

Reviewed immutable commit `ad49036df260d181e8ba4615e2c1adc8a483b3fe` in
`/tmp/adabasic-stage0-r7-slice15-work`, including the complete seven-file diff
from `cd6ec1a39896654d7fac6be37dfd9695dc4607f6`. The worktree was clean before
and after review. No implementation or candidate was edited. Controller HEAD
at review start was `80bcd50e866920f9a8b98af38c1664cd2f5899ba` on
`integration/four-language-completion-20260908`. Only this report is committed.

The review read the active five-language migration goal and the slice 11–14
reports. Slice 14's accepted physical duplicate-row correction is not revoked.
This review concerns the newly claimed virtual-host boundary. No heavyweight
build, full candidate gate, corpus-wide mutation sweep, or integration ran.

## P1 — programs are not joined to the verified virtual table

`lib/checker.py:614–636` reconstructs an expected virtual table and compares
the submitted table against it. The later program loop at `:717` does not
require a bijection between that table and the actual submitted programs,
source values, or their attached parser evidence. The new
`virtual_host_id`, `virtual_evidence`, and `independent_parser` fields on a
program are not checked against its verified virtual row.

Starting from an accepted, pinned 186-path synthetic candidate, all five of
these separate, freshly rehashed full-check mutations returned `[]`:

1. Delete every `programs` and `source_values` row, retaining `virtual_hosts`.
2. Replace the assembled program's bytes with a never-produced
   `CONTRACT NeverProduced` program; repair its byte count, hashes, embedded
   source value, and source-value row; remove its assembly witness; retain the
   genuine virtual table.
3. Change one program's `independent_parser.outcome` to `invented`.
4. Replace one program's `virtual_host_id` and `virtual_evidence` with invented
   values.
5. Append an additional assembly program with invented program/occurrence IDs
   and an unbound `0:1` host span, plus its matching source-value row, without
   adding a virtual host.

Each check independently ran compiler-libs once and the real AdaBasic checker
three times. These escapes are not stale-parser results. Rechecking genuine
virtual rows does not establish the truth or coverage of the separate program
claims.

Required correction: derive the expected source-occurrence denominator, then
enforce exact unique joins among accepted programs, source values, virtual
hosts, producer occurrences, and parser results. Every extra, missing, or
unbound claim must be refused or retained as an explicit located obligation.
Check every attached evidence projection, not only the standalone table. Add
the five coherent mutations above with repaired digests.

## P1 — an overlapping call turns a claimed value into its own provenance

`lib/virtual_hosts.py:256–271` selects an overlapping application, allowing any
callee for a `String.concat-assembly`. At `:369–386` it copies `program.value`
into a new purportedly source-derived host. It never evaluates the selected
application's arguments or proves that it produces those bytes. At `:397–404`
the submitted program value also replaces the reconstructed literal value.
`_construction_provenance` copies construction claims rather than deriving
their values from resolved source operations.

The production extractor at `lib/evaluator.py:217` scans the original,
unmasked text for `String.concat`. This gives a concrete full-check escape:

```ocaml
let unit_value = ignore (* String.concat "\n" [
  "CONTRACT Ghost"; "TARGET Cardano.PlutusV3";
  "VALIDATOR Claim SPENDING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
  "WITH Ctx.SCRIPT AS SPENDING"; "  ACCEPT"; "END WITH";
  "END VALIDATOR"; "END CONTRACT"; ""
] *) 1
```

The actual probe stores this on one physical line. Compiler-libs finds the
real `ignore` application and its integer argument `1`; there is no executable
`String.concat` application. Nevertheless, extraction produces the comment's
Ghost program, attachment reports `ignore` as `compiler-libs-application`
producer, the real AdaBasic checker accepts the invented program, and full
`check()` returns `[]` with **no obligation**. The producer span is `17:239`;
its sole argument is `constant@238:239`. Source pin:
`1d40ba0f9cd7c0343187a6a91c5e06919399da9f`.

A separate helper control supplies an arbitrary valid program at the span of
`String.length "not source"`. Attachment creates an accepted virtual host with
no obligation. The no-overlapping-call control correctly produces
`missing-source-operation-evidence`; therefore that new guard handles only
the absent-call case, not false producer association.

Required correction: a real overlapping AST node is insufficient proof.
Reconstruct each claimed value from the exact producer node, resolved binding,
ordered arguments, and supported transformation. Unsupported evaluation must
remain a located obligation. Never promote comments, program values, names,
or expected results to source evidence. Full AST evaluation can remain a later
obligation without asserting unsupported values now.

## P1 — compiler locations do not establish exact decoded literal bytes

`reconstruct_literal_hosts` checks the constant's location, then trusts
`scan_literals` and `decode_ocaml` for its bytes. The compiler-libs constant
record in the tested case has an empty `detail`; no decoded constant value is
compared. `decode_ocaml` converts decimal byte escapes to Unicode characters,
then the virtual-host code encodes those characters as UTF-8 again.

For this exact OCaml string:

```ocaml
"CONTRACT Caf\195\169\nEND CONTRACT"
```

the actual OCaml interpreter emits `Caf` followed by bytes `c3 a9`. Extraction
instead emits `Caf` followed by `c3 83 c2 a9` (`CafÃ©`). The independent byte
comparison is false. The stored source hash and the AdaBasic parser rerun
therefore describe bytes that the pinned OCaml operation does not produce.

Required correction: obtain the actual decoded constant bytes from
compiler-libs or an equivalently exact source operation, preserve bytes until
their encoding is explicitly validated, and test decimal/hex escapes,
continuations, raw delimiters, and non-ASCII text with actual OCaml controls.

## P1 — HTML markup can hide programs or become program text

`lib/virtual_hosts.py:146` and the producer extraction use
`<pre><code[^>]*>(.*?)</code></pre>`. Independent controls show:

| Host form | Observed reconstruction |
| --- | --- |
| Plain `<pre><code>CONTRACT …` | One host |
| Entity `&lt;` inside code | Decoded correctly |
| `<span>` around initial `CONTRACT` | No host |
| Attribute on `<pre>` | No host |
| Whitespace between `<pre>` and `<code>` | No host |
| `<span>` around the contract identifier | Literal HTML tags retained in source |

The accepted full baseline includes both a highlighted program and an
attributed `<pre>` program. Neither appears in its virtual table or as an
obligation. The checker shares the same incomplete extraction, so it accepts
that omission.

The new `is_adabasic_source` heuristic also drops deliberately incomplete
source without preserving an obligation. A focused extraction of
`Surface.parse "PROGRAM Bad\nDIM x AS INT =\n"` returns no programs and no
obligations. A source consumer can intentionally exercise a syntax refusal;
requiring a later `VALIDATOR`, `ACCEPT`, `REJECT`, or `END` word cannot establish
its source denominator. Conversely, the predicate does not actually require
the second structural line described by its comment.

Required correction: reconstruct HTML code content through its markup
structure, with exact host-span/decoding provenance, and cover supported
highlighting, attributes, whitespace, and entities. Use source-consumer
evidence to retain negative source inputs; unresolved classification is an
obligation, not silent omission.

## P1 — host and consumer identities are not source-derived joins

All three baseline virtual hosts have a `host_id` absent from
`inventory.hosts`. Virtual literals use the physical source SHA-256 at
`lib/virtual_hosts.py:124,161`; physical inventory uses the Git blob ID at
`lib/inventory.py:255`. The checker reconstructs the same incompatible virtual
ID and accepts it instead of requiring a real physical-host join.

`_consumer_edges` at `lib/virtual_hosts.py:274–294` treats any call within three
lines, or an expression containing a binding name, as a consumer. In the
accepted baseline, `String.length "ordinary text"` is listed as a consumer of
the immediately preceding assembled AdaBasic program. It never receives that
program. A repeated location or proximity fact does not establish value flow.
Attachment also accepts a pre-existing `consumer_provenance` list directly.

Required correction: use the canonical verified physical-host identity and
resolve the actual source-to-argument/binding-to-consumer edges. Keep unresolved
ownership explicitly open rather than labelling adjacent calls as provenance.
The broader consumer-resolution obligation can remain open; false claimed
edges cannot be accepted evidence for this slice.

## P2 — frozen production checking still reads Git and raises on denial

The production `check(doc, repo, pin, source_bundle=bundle)` accepts an already
frozen bundle, but `lib/checker.py:596` still unconditionally calls
`git_blob_oid` to derive each physical host ID. With a real pinned bundle and
all subsequent Git subprocesses denied by a Python audit hook, full checking
raises:

```text
PermissionError: repository reads denied: git -C …/synthetic rev-parse
a2c923e40a010b5ac8ccc96f159828a7048abe46:docs/family-site/adabasic.html
```

No parser or checker response was substituted in this control. The new unit
test denies only `lib.virtual_hosts.git_show` while calling
`reconstruct_literal_hosts`, which never reads Git itself. Its pass does not
establish the production property.

Required correction: finish using authenticated frozen byte/blob identities
through the complete production path, and test generation/checking after the
stated read boundary. An unavailable dependency must produce an explicit
refusal/obligation rather than an uncaught exception. Full no-oracle coverage
remains obligation 6.

## P2 — a cached timeout prevents a later real checker rerun

`rerun_adabasic` keys its cache by tool hash, source hash, and `check`, then
caches timeout results at `lib/virtual_hosts.py:237–244`. Time budget is not in
the key, and a timeout is not an immutable parser fact. Using the actual CLI
and unchanged source/tool bytes, the focused control observes:

```text
first call, timeout=0:             timeout
second call, timeout=30:           timeout (cached, no rerun)
same call after clearing cache:    accepted
```

Required correction: do not cache transient timeouts as semantic results.
Retain the original timeout receipt, and let a later scheduled check execute.
The ordinary returned-dictionary poison test passes, and the separate
valid → altered-parser-result → identical-valid sequence gives
accept → refuse → accept. Those fixes do not prevent this timeout poisoning.

## Additional diff regression — supplementary dependency discovery is empty

`lib/inventory.py:283–288` changes `all_paths` from the complete pinned Git
tree to `set(paths)`, then requires both `candidate in all_paths` and
`candidate not in paths`. That condition is impossible. Every supplementary
Dune dependency is now silently discarded. This is a source-level finding;
no broad dependency gate was run.

Restore complete pinned supplementary-input discovery in the frozen bundle or
retain the exact unavailable edges as obligations. The open dependency-graph
work does not authorize losing already discovered inputs.

## Confirmed positive controls and bounded execution

The added six-test module passes:

```sh
# cwd /tmp/adabasic-stage0-r7-slice15-work
timeout 30 python3 -B -m unittest fixtures.test_virtual_hosts -v
```

Exit 0; six tests in 0.178 seconds. Those tests are narrower than the full
checking properties above. The independent first fixture has one OCaml host,
one HTML host, and 184 empty text hosts, preserving the checker's 186-path
denominator without a corpus-wide run. Its immutable pin is
`a2c923e40a010b5ac8ccc96f159828a7048abe46`.

The complete primary probe contains 11 full checks: one accepted legitimate
baseline, five structured refusals, and the five accepted corruptions in the
first finding. Refusals cover an omitted virtual table, duplicate virtual row,
forged virtual value, wrong virtual parser outcome, and omitted parser-failure
obligation. Each full check clears parser caches and records one compiler-libs
and three AdaBasic processes. Only immutable Git object lookups are cached;
they are restored to the original function for the reads-denied control.

The real AdaBasic executable accepts the two reconstructed legacy positive
programs and refuses the incomplete plain HTML program. The refusal has a
located obligation, and removing it is rejected. When tool resolution is
made unavailable, all three reconstructed hosts have outcome `unavailable`
and located obligations; none is reported accepted. These controls establish
actual tool execution for those reconstructed values, not reconstruction
coverage or locked-language support.

Reviewer commands:

```sh
timeout --kill-after=5s 60 python3 -B /tmp/adabasic-slice15-astra-review-xc35Bo/probe.py > /tmp/adabasic-slice15-astra-review-xc35Bo/probe.out 2>&1
timeout --kill-after=5s 45 python3 -B /tmp/adabasic-slice15-astra-review-xc35Bo/probe.py > /tmp/adabasic-slice15-astra-review-xc35Bo/probe.out 2>&1
timeout --kill-after=5s 35 python3 -B /tmp/adabasic-slice15-astra-review-xc35Bo/supplemental.py > /tmp/adabasic-slice15-astra-review-xc35Bo/supplemental.out 2>&1
```

The initial 60-second command exited 124 before completing. Its exact script,
partial observations, and output were preserved as `initial-probe.py`,
`initial-results.json`, and `initial-probe.out`. It is incomplete evidence,
not a passing gate. The revised primary probe caches only immutable Git
lookups and fixes its subprocess counter's `/tmp` versus `/private/tmp` path
comparison; it does not change the candidate. That 45-second command and the
35-second supplemental command both exited 0 and completed. Their scripts
emit observations; this report assesses each observation rather than treating
exit 0 as a semantic pass.

The supplemental probe creates the separate pinned comment fixture, checks it
through full `check()`, exercises the six HTML forms, invokes `ocaml` on
`literal.ml` with a 10-second subprocess bound, and runs the real-checker
timeout sequence. `git diff --check cd6ec1a..ad49036` also exited 0.

## Retained identities

Evidence directory: `/tmp/adabasic-slice15-astra-review-xc35Bo/`.

| Evidence | SHA-256 |
| --- | --- |
| `probe.py` | `81cc83e99c48b003ecd1d6f4d2ea7e75da6522044e8bbbb8a2236dc4cd486caf` |
| `probe.out` | `786d7553900ffa79c1433456aa5ac814e8e6d3f64a79e4fe626f98b6b6326dcf` |
| `results.json` | `45e825d40d2a43351fcfeda4902f227f613378addef31297f5accf0625994d29` |
| `supplemental.py` | `848c356869d10477d24c1f7f81b888357cc84af5825e38a8cbc0009d3e318e58` |
| `supplemental.out` | `c985bf00c9a02257ee9ccd7e12db46679a57ac351d936148bae0524012ecd493` |
| `supplemental-results.json` | `234ababaf02a2bf3c46d6288d9fc78e94280e2969f004af2c8996232beb33606` |
| `initial-probe.py` | `4351a288ef387ea83262de26dcfeed63737444a65126ba250f885f0ec5ea7476` |
| `initial-probe.out` | `6b7789ab6fdba79a44c0a977387d60bef79c3e87c0a911d2799fe9e337d05151` |
| `initial-results.json` | `ad25b9ffb52d2766a0ba9548739ac8d761d85100df0c9288559d1c96a3edff5e` |

Candidate/tool identities:

| File | SHA-256 |
| --- | --- |
| `lib/checker.py` | `a5bdf72221d2b62dd0c58165fee18854f45a9273c8989c0e64cc1a63c76235c6` |
| `lib/virtual_hosts.py` | `fd3b4b1aff1801a2f20043b755d21978ef3142930385fd6bb27f0a8b5b78b6cf` |
| `lib/evaluator.py` | `e5e7bbe435b0f72125da7f4759fe5589c2880bb1c3c60d2bbb9541d0b3dea51c` |
| `lib/inventory.py` | `f11515de42de9e91e67c2cd83ad3325277e70eeaa57bbc01343c15c23b8788d7` |
| `lib/replay_primitives.py` | `8cf84049de67abc5f26366d74040ecd5f9f0b2154f9b87bee8c5986db6717421` |
| `lib/report.py` | `c7db02392cc8a232fa926dc9f44a042233d3f39dd70d4f8c5c56c9482dc225e4` |
| `fixtures/test_virtual_hosts.py` | `842c2396c5ce26ea61aa2ebcf586a1896b6798c11a2aca524726cec6538bc0ff` |
| `bin/ast_inventory.ml` | `d14f87e5a2f78d9fbcf088aaddfc72cb21e79d0ea77c01d9c687aa9551524c9b` |
| `bin/ast_inventory.exe` | `5a2be8510fd26c4cecf180e2d98863163065adf9a6312753dc95589ec282e77c` |
| Controller `_build/default/src/adabasic/adabasic_main.exe` | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

## Locked authority and residual obligations

The current AdaBasic authority remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and ordinary typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`, exactly as locked in the Phase 8
HTML. Purpose, datum presence, member access, and typing follow declarations
and resolved types; names and statement text cannot supply semantics. The
historical census pin and the legacy positive controls above do not replace
that target. Existing `RecoveryVault`-specific replay and outcome heuristics
remain unqualified; this review grants them no new authority.

Obligation 1, virtual-host reconstruction/provenance/parser rerun, is rejected.
The exact prior residual obligations remain:

2. Full AST evaluation and exact source reconstruction for builders,
   assemblies, generated inputs, and transformed inputs.
3. Semantic case/group and binding resolution beyond the physical structural
   edges already reviewed.
4. Complete source/consumer ownership and behavior classification.
5. Replacement of limited legacy replay assumptions with source-derived proof.
6. Reads-denied/no-oracle coverage across production generation and checking.
7. Producer source/signature proof and the complete typed dependency graph.
8. A complete bounded mutation sweep and full-candidate acceptance/integration
   gate with retained evidence.

The smallest next package is a correction of the demonstrated virtual proof
escapes, with the focused positive/negative controls above. Schedule broad
gates only after those controls pass and the controller grants the shared
heavy-build lease. No full report is qualified by this review.

The protected migration ledger was already dirty and was never edited or
staged. Its SHA-256 before and after review remained
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.

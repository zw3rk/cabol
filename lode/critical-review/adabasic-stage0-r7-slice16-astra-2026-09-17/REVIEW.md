# AdaBasic Stage 0 R7 slice 16 — independent Astra review

**REJECT.** The literal-only full-check controls now refuse the five prior
program-table mutation shapes. Exact compiler-decoded literals, HTML token
extraction, timeout recovery, and a small frozen reads-denied path also improve.
However, the complete checker crashes on a legitimate assembly, accepts forged
attached evidence, loses source obligations, and rejects correctly reconstructed
HTML and escaped literals. Program/host and consumer/value joins remain unsound.
Obligation 1 stays open. Obligations 2–8 stay open; no full report is qualified.

Reviewed immutable candidate `7032cd976a13dc9e1e78613859d16cc765f79cb9`, the
complete seven-file diff from `ad49036df260d181e8ba4615e2c1adc8a483b3fe`, in
`/tmp/adabasic-stage0-r7-slice15-work`. The candidate was clean before and after
review and was never modified. Controller HEAD at review start was
`9a76640bffe51f9ba7ac2bfb29528dbe23e4390a`. Only this report is committed.

Authority read: applicable agent instructions, the five-language locked goal,
`STAGE0-WORK-ORDERS.md`, the baseline census requirements in
`IMPLEMENTATION-WORK-ORDERS.md`, Phase 8's AdaBasic lock, and the full slice 15
rejection report. No applicable `CONTEXT.md` was present on these working paths.
The accepted slice 14 physical duplicate-row correction is not revoked.

## P1 — a legitimate assembly crashes full checking

`lib/virtual_hosts.py:411–430` removed the local `expression` assignment but
still uses `expression` at line 427. Any reconstructed program enclosed by an
application reaches this undefined name through the checker's independently
derived consumer edges.

A real, compiler-libs parsed `String.concat "\n" [...]` producing the legacy
positive program gives:

```text
full-valid-concat: NameError: name 'expression' is not defined
```

The original assembly-based missing/forged/parser/link/unbound mutation controls
also stop at this exception. They are **not** successful structured-refusal
controls. The focused unit test named
`test_full_check_requires_exact_program_source_virtual_parser_joins` calls
`validate_program_graph`, not `check`, so it does not reach this defect.

Required correction: restore complete consumer reconstruction, then run a real
accepted assembly through `check()` before applying the five coherent mutations
with repaired hashes. Do not count an exception on the positive baseline as
proof that corruptions are rejected.

## P1 — attached evidence remains independently forgeable

`lib/checker.py:75–89` checks only the attached virtual evidence's ID and parser.
It never compares its producer, value, hash, consumer, or other provenance with
the verified virtual row. At `:844–845`, the embedded `source_value` checks only
its SHA and optional path; its supplied bytes and value can contradict the
program and standalone source-value table.

Starting from an accepted single-literal 186-path fixture, four separate,
freshly rehashed full checks return `[]`:

1. Replace `program.virtual_evidence.producer` with an invented producer.
2. Replace its value with `CONTRACT NeverProduced\nEND CONTRACT` and its hash
   with `invented`.
3. Replace its consumer with `[{"call_id": "never-existed"}]`.
4. Change `program.source_value.value` to `not the source` and its byte count
   to `1`, retaining the correct embedded hash.

Each full check clears both caches and runs compiler-libs once and the real
AdaBasic CLI once. These are accepted false claims, not stale parser results.
The genuine standalone virtual and source-value tables remain intact.

Required correction: check every field that is exposed as evidence against its
canonical reconstructed row, or remove duplicate evidence projections. Add full
checks for internally consistent IDs/parser fields paired with forged remaining
fields. The new ID joins alone do not meet slice 15's requirement to check every
attached evidence projection.

## P1 — the old ownership checker rejects the new correct reconstructions

The new extractor obtains literal bytes from compiler-libs and HTML text from
`HTMLParser`. The later full-check ownership test still uses
`lib/checker.py:186–201` and `:825–826`: its old literal decoder, unlabelled raw
string regex, and `<pre><code...>` regex are unchanged.

Independent `ocaml` executions prove exact byte agreement for decimal escapes,
hex escapes, continuation lines, labelled raw delimiters, and literal non-ASCII
text. Nevertheless, full checks of the first four produce `source ownership
program:...`. The non-ASCII literal spelling passes.

All six HTML controls reconstruct correctly through the new token extractor.
Full checks give:

| HTML input | Full checker result |
| --- | --- |
| Plain `pre/code` | Accept |
| Entity `&lt;` | Accept |
| Highlight around initial `CONTRACT` | Refuse: source ownership |
| Highlight around identifier | Refuse: source ownership |
| Attribute on `pre` | Refuse: source ownership |
| Whitespace between `pre` and `code` | Refuse: source ownership |

Each HTML program is a real AdaBasic checker positive. The escaped-literal
source examples are incomplete AdaBasic inputs with retained parser-refusal
obligations; the extra ownership error is independent of that legitimate parser
refusal. The census must retain both kinds of source accurately.

Required correction: complete the production migration to the exact
compiler-libs/HTML reconstructions. An obsolete secondary lexical test must not
contradict verified source bytes. Exercise the complete checker for all forms,
not just the reconstruction helper.

## P1 — newly located source obligations can still disappear

For `Surface.parse "PROGRAM Bad\nDIM x AS INT =\n"`, extraction now creates a
located `unclassified-source-input` obligation. This is a useful correction.
But `lib/checker.py:716` only requires `expected_virtual_obligations`; it never
requires `expected_extract["obligations"]`. Full checking accepts both the
genuine report and a report with the sole obligation removed. Neither report
contains a program, and neither invokes the AdaBasic CLI.

There is also no retained obligation for a source-like OCaml byte string that
is not UTF-8:

```ocaml
let s = Surface.parse "CONTRACT Bad\255\nEND CONTRACT"
```

Compiler-libs records the constant bytes. `_compiler_literals` at
`lib/evaluator.py:209–210` silently skips them; reconstruction at
`lib/virtual_hosts.py:245–246` does likewise. The full checker accepts zero
programs and zero source obligations.

Required correction: enforce the complete reconstructed obligation denominator
with located identities. Preserve undecodable source-consumer inputs as byte
evidence and explicit encoding/parser obligations. Unsupported decoding or
classification must not silently remove the source.

## P1 — physical-host and consumer joins remain inconsistent

The new virtual host ID joins `inventory.hosts`, but the accepted program ID
does not. `_program` at `lib/evaluator.py:223` still uses the physical SHA-256
without the canonical blob identity; `lib/checker.py:819` explicitly requires
that old identity. Both a real pinned Git fixture and synthetic frozen fixtures
show that virtual hosts join and programs do not. Changing the program to its
verified virtual host's canonical physical ID is refused with `program
provenance` and `program host identity`.

The nearby unrelated `String.length "ordinary text"` is correctly removed from
the assembly consumer list. However, lexical enclosure still substitutes for
argument value flow. With this source:

```ocaml
let n = String.length
  (let unused = {|CONTRACT Review
... complete legacy positive program ...
END CONTRACT
|} in "ordinary text")
```

the report records `String.length` as a consumer of the discarded program.
`validate_consumer_edges`, supplied the canonical physical-host set, returns
`[]`. The direct positive `String.length {|...program...|}` also returns `[]`.
The former call only receives `ordinary text`; containment cannot distinguish
these cases. These are focused producer/consumer controls; full checking of
enclosed values is independently blocked by the `NameError` above.

Required correction: use the canonical physical-host identity throughout every
program/source-value/virtual projection. Prove the argument's resulting value,
or retain unresolved value flow as an obligation. The broader binding work can
remain open without accepting false consumer edges.

## P1 — assemblies still decode byte escapes incorrectly

The literal correction does not reach supported concatenations.
`lib/virtual_hosts.py:534` calls `_concat`, whose `_term` still uses the old
`decode_ocaml`. For:

```ocaml
let s = String.concat "\n"
  ["CONTRACT Caf\195\169"; "END CONTRACT"]
```

actual `ocaml` output contains `Caf` followed by `c3 a9`. Both the extracted
program and attached source-derived virtual evidence contain `c3 83 c2 a9`.
The real AdaBasic CLI is run on these wrong reconstructed bytes. This is a
direct source-to-virtual-byte discrepancy; full checking is blocked by the
consumer crash and is not claimed to accept this control.

Required correction: evaluate supported operation arguments from their exact
compiler-decoded bytes, including separator and ordered components. If exact
assembly evaluation is deferred under obligation 2, retain the assembly as a
located obligation instead of asserting the wrong value as proven.

## P2 — frozen checking improves, but binding and failure handling are incomplete

The previous unconditional Git lookup is removed. A real pinned tiny fixture
now succeeds through production `generate()` and full `check()` while an audit
hook denies every Git process and source-repository file open. The check clears
caches and invokes compiler-libs once and the actual AdaBasic CLI twice. No tool
response is mocked. This is a positive result for that bounded path, not closure
of production-wide no-oracle obligation 6.

Two bounded negatives remain:

- Removing a host from the supplied bundle makes authentication false, but
  `check()` appends an error and continues into `_raw`, raising `KeyError`.
  Missing dependencies must give a structured refusal.
- The authenticated bundle pin is not joined to the requested checker pin. A
  no-program 186-path fixture with bundle pin `unrelated-pin` and report/request
  pin `fixture-pin` returns `[]`. Its canonical physical inventory is derived
  from the unrelated bundle pin. A self-consistent manifest digest cannot
  replace checking this identity relationship.

Required correction: stop safely on invalid frozen inputs and validate the
bundle's repository/pin authority against the requested checking context before
using its bytes and IDs. Keep the broader frozen-input trust boundary open.

## Supplementary dependencies and cache results

The prior impossible supplementary-path condition is corrected. A Dune control
now emits a frozen edge for an owned file and an explicit
`supplementary-input-unavailable` edge for an out-of-bundle path. This prevents
that specific silent-discovery loss. The production bundle still contains the
owned census rather than the complete pinned tree despite the new comment at
`lib/inventory.py:284`; unavailable supplementary inputs remain open.

Full checking accepts removal of both discovered dependency rows. Complete
dependency coverage and source/signature proof therefore remain obligation 7.
This review grants no dependency-closure acceptance.

Actual CLI timeout/copy controls now observe:

```text
timeout=0: timeout
timeout=30, unchanged source/tool: accepted, real rerun
identical repeat: accepted, returned diagnostic unaffected by caller mutation
```

The timeout/copy sequence executes the CLI twice. The separate full-check
valid → altered-parser-result → identical-valid sequence gives
accept → refuse → accept. These corrections pass the bounded controls.

## Commands, evidence, and limits

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice16-astra-review-63ttyzdl/`.
It retains scripts, outputs, result JSON, the immutable tiny Git fixture, and a
source-identical candidate snapshot used for rebuilding the helper. No Dune,
full mutation sweep, corpus-wide run, or integration gate ran.

The candidate commits new `bin/ast_inventory.ml` but retains the previous tracked
executable. The direct focused command in the untouched candidate:

```sh
timeout 30 python3 -B -m unittest fixtures.test_slice16 fixtures.test_virtual_hosts -v
```

exits 1: 14 tests, three failures due to absent decoded constant bytes. The
Makefile's test target rebuilds first. To honor candidate immutability, the
review copied its source and built only the tiny helper in the evidence
directory with:

```sh
timeout 30 ocamlfind ocamlopt -package compiler-libs.common,yojson -linkpkg \
  -o "$evidence/ast_inventory.exe" "$evidence/ast_inventory.ml"
```

Build exits 0. The same 14 focused tests in the source-identical rebuilt
snapshot exit 0. The findings above use that rebuilt source, so the rejection
does not depend on the stale checked-in executable.

Reviewer scripts, run from the evidence directory:

```sh
timeout --kill-after=5s 45 python3 -B probe.py > probe.out 2>&1
timeout --kill-after=5s 60 python3 -B supplemental.py > supplemental.out 2>&1
timeout --kill-after=5s 45 python3 -B residual.py > residual.out 2>&1
```

All three exit 0 and complete. They emit observations, not semantic pass/fail
exit codes; the report assesses the observations. The first attempted assembly
probe exits 1 at the consumer `NameError`; its script/output are retained as
`initial-probe.py` and `initial-probe.out`. Nothing timed out. Independent
literal/assembly OCaml executions have 10-second subprocess bounds.

The primary accepted fixture is pinned at
`8491da5f5791e57d4e5fe6a90e50993acb79f750`: one OCaml literal host, one plain HTML
host, and 184 empty text hosts. It preserves the 186-path checker's denominator
without a corpus-wide run. Each primary full check clears parser caches and
records one compiler-libs and two real AdaBasic invocations. Five additional
positive/negative table controls also refuse omitted/duplicated/forged virtual
rows, altered virtual parser results, and missing parser-failure obligations.

The five prior program mutation shapes are refused on this accepted literal
baseline: omitted programs/source values, forged program bytes with repaired
hashes, changed attached parser outcome, invented virtual ID/evidence, and an
extra unbound program/source-value row. The original assembly controls remain
blocked by the independently reproduced crash, as stated above.

`git diff --check ad49036..7032cd9` exits 0. Source-identical snapshot hashes and
retained script/output hashes follow:

| Evidence | SHA-256 |
| --- | --- |
| `probe.py` | `8fe5bfdbed13cd30611c2333f3e80d52c8e013000b32f17aa8c15fae1e058e0f` |
| `probe.out` | `74323fc4dc1580bbefeb22c28d4e642eaaa2824c6afdf76742e398abc80ebb22` |
| `results.json` | `57cc905287f30453829484b87fafd1621e88a0c3a0a9fc514e64df71c721164d` |
| `supplemental.py` | `280f4064d4bec55669a3f188636dff9ba90246cd92ec9fcb155deac4a0f87f84` |
| `supplemental.out` | `ce689619d5318705d099b1d3fb84e94d6ebc452292e21c90cd273f12edfc5aa0` |
| `supplemental-results.json` | `5b5fdda72f079cc566b4e12a44faf4f618446768032d79cc37192b5d36fe544b` |
| `residual.py` | `998638dfc8689d72e5aeb5002bf5afdc54e2aba73535e5e9c1219652933a5aef` |
| `residual.out` | `3ddf0e602648d780e34fdefde4acdbbfdf4c1794736d25be18c8d9dc445abe42` |
| `residual-results.json` | `24b926063da50fa31d5fa3955c856c7d2b2f9a1dfc83f34ccf46d907cb28b940` |
| `lib/checker.py` | `240ddc04205bba96ad01e0c0abe09373e1f751fcb58f7418f4eac7fd9be835e9` |
| `lib/evaluator.py` | `db0061c7b7430fe4707e04546a5bc44559c79096d4252b4729e47414b3a7b992` |
| `lib/virtual_hosts.py` | `ecf04884a2e2d9e899530a452d9158fd25077b9e9d6c75bd67b9c7bb63043b38` |
| `lib/inventory.py` | `992ce75d4037666b8495988f3189da237bbe096756bb1c075a66d25a3d452ffa` |
| `lib/report.py` | `7f167d2b58f2b79a18f4cc1f1092f1001085c21a57330ff7a3fb14de48e090c4` |
| `bin/ast_inventory.ml` | `1777390e0cd1056e4e0d7fb2893ab9023953b1d0afe2ceaf0dae4b2598b23d2a` |
| Rebuilt helper | `5df40a8f55e52f229c23ea2df24a11a886d1f3962cfb4cb36373d142c94613d9` |
| Tracked helper | `5a2be8510fd26c4cecf180e2d98863163065adf9a6312753dc95589ec282e77c` |
| Actual AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

## Locked authority and next correction

The current target remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and ordinary typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Source declarations and resolved
types supply purpose, member access, presence, and typing. Names cannot supply
semantics. The actual existing CLI accepts the legacy positive control, refuses
the deliberately incomplete control, and refuses the exact locked fixture at
line 2 with `ABAS-E2101: TARGET requires a dotted target name`. Those actual
parser facts do not change the lock or qualify locked-language support.

Next package: fix the complete virtual proof path above with paired full-check
controls. Start with the accepted assembly crash and canonical host/projection
joins; then enforce exact obligation coverage, eliminate the stale ownership
path, and preserve exact operation bytes. Re-review an immutable correction
before requesting the serialized broad-gate lease.

The eight obligations remain explicit:

1. Virtual-host reconstruction, provenance, and independent parser rerun:
   rejected by this review.
2. Full AST evaluation and exact source reconstruction for builders,
   assemblies, generated inputs, and transformed inputs.
3. Semantic case/group and binding resolution beyond reviewed physical edges.
4. Complete source/consumer ownership and behavior classification.
5. Replacement of limited legacy replay assumptions with source-derived proof.
6. Reads-denied/no-oracle coverage across production generation and checking.
7. Producer source/signature proof and the complete typed dependency graph.
8. Complete bounded mutation and full-candidate acceptance/integration gates.

The protected migration ledger was already dirty. It was never edited or
staged. Its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.

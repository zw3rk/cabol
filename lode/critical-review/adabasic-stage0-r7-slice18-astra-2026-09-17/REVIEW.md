# AdaBasic Stage 0 R7 slice 18 — independent Astra review

**REJECT.** All 27 retained focused tests pass. Several slice 17 counterexamples
now refuse, and split-component byte reconstruction improves. Complete checking
still accepts false consumer evidence, forged or omitted evidence projections,
and incorrect assembly locations. The change also drops previously extracted
transformation results. Obligation 1 remains open; obligations 2–8 remain open.
This is neither full-report nor integration acceptance.

Reviewed immutable candidate `7289bbe6ebf7383dbbdeddc568da4dfb79a54ddd` in
`/tmp/adabasic-stage0-r7-slice15-work`: red `89ceca1`, implementation `4af5be9`,
and retained controls `7289bbe`, against slice 17 `7beb90d`. The complete range
changes `fixtures/test_slice18.py`, `lib/checker.py`, `lib/evaluator.py`, and
`lib/virtual_hosts.py`. The candidate stayed clean and was never changed.
Controller HEAD at setup was `f449d43e29927fa4fbbb1b60cd06e59035e5d2b7`.
Only this report is committed.

Authority read: supplied applicable agent instructions; the locked five-language
goal; `STAGE0-WORK-ORDERS.md`; Stage 0 baseline census requirements in
`IMPLEMENTATION-WORK-ORDERS.md`; Phase 8's exact AdaBasic source and checked
meaning; and the complete slice 17 rejection. No applicable `CONTEXT.md` was
found on these working paths. The earlier physical duplicate-row acceptance
is not revoked.

## P1 — unsupported argument flow still becomes proven consumer evidence

`lib/virtual_hosts.py:418–471` excludes an application argument and handles
`let` through a textual `in` search. Other argument kinds still pass on
containment. The full checker reconstructs the same incorrect relation.

Let `P` be the retained 167-byte legacy AdaBasic positive. Independent real
`ocaml` executions and complete checks establish:

| Expression | Actual result | Claimed consumers of all bytes of P | Check |
| --- | --- | --- | --- |
| `String.length P` | 167 | `String.length` | Accept |
| `String.length (let unused = P in "ordinary text")` | 13 | None | Accept |
| `String.length ((* explanation *) let unused = P in "ordinary text")` | 13 | None | Accept |
| `String.length (String.sub P 0 3)` | 3 | `String.sub` | Accept |
| `String.length (begin ignore P; "ordinary text" end)` | 13 | `String.length`, `ignore` | Accept |
| `String.length (if false then P else "ordinary text")` | 13 | `String.length` | Accept |
| `String.length (ignore "ordinary text"; P)` | 167 | `String.length` | Accept |

The sequence and false-branch controls have no evaluator obligation. Their
outer calls demonstrably receive ordinary text, yet both virtual and program
evidence claim consumption of P. The adjacent positive confirms that banning
every sequence would also lose supported returned values.

Nested assembly ownership remains incorrect. For
`String.concat "" (let unused = <concat producing P> in ["ordinary text"])`,
the inventory has outer span `[8,269)` and inner span `[39,247)`. Extraction
assigns P the **outer** span and its consumer. `evaluator.py:401–407` selects
the first containing `String.concat`, not the exact producer. Full checking
accepts with a reconstruction obligation and no virtual host. Changing this
program's `assembly_id` to an invented ID or deleting its consumer also accepts:
`checker.py:100–104` skips both canonical joins when a virtual row is absent.
The obligation must not exempt other asserted evidence from validation.

Required correction: derive producer and argument-result relations from exact
located AST nodes. Prove only the supported fragment and emit located
obligations for the rest. Apply canonical joins even when reconstruction is
blocked. Retain complete-check positive and negative controls for sequences,
branches, nested producers, returned assemblies, and omitted consumers.

## P1 — evidence projections remain independently forgeable

Starting from accepted complete reports, each following separate mutation
still returns `[]`. Every run repairs the report digest, clears both caches,
and executes compiler-libs and the actual AdaBasic checker.

| Projection | Accepted mutation |
| --- | --- |
| `program.source_value` | Invent `host_id`, replace `span`, set `value_bytes=[0]`, or invent `producer_node_id` |
| `program.source` | Replace the existing evidence with an invented path and line |
| `source_values[].evidence_source` | Replace the existing evidence with an invented path and line |
| Top-level `assemblies` | Omit the table, duplicate its row, replace IDs and components, or invent result hash/byte count |
| Invalid-UTF-8 evaluator obligation | Add an invented `virtual_host_id`, or add an invented diagnostic and matching hash |

The top-level assembly controls include an accepted positive carrying the
actual extracted assembly table. They do not rely on a baseline already
failing another gate. `joins_and_regressions.py` also demonstrates an embedded
host forgery on a production-generated report after repairing only the
independently identified inventory-call host omission described below.

`checker.py:884–893` still checks only selected embedded source fields.
No canonical coverage check exists for the top-level assembly projection.
The obligation comparison at `:772–777` checks a field only when the canonical
row already contains it. Thus invented evidence absent from the canonical
variant survives. Extra `source` evidence on both virtual projections also
survives. These claims must either belong to a checked schema or be refused.

Required correction: define the permitted projection for each evidence variant,
compare all permitted fields, and reject extra fields and rows. Remove duplicate
projections where possible. Do not keep extending field allowlists while other
copies of the same fact remain unchecked.

## P1 — assembly offsets now corrupt non-ASCII host provenance

`evaluator.py:405–407` passes compiler byte offsets into `_program`, whose
`:321–326` treats them as Python character offsets and converts them to bytes
again. The following paired tiny hosts both pass the full checker:

| Prefix before the same assembly | Compiler span | Program span |
| --- | --- | --- |
| `let label="e"` | `[22,230)` | `[22,230)` |
| `let label="é"` | `[23,231)` | `[24,232)` |

The second claimed source slice begins `tring.concat` and includes the trailing
newline. Its real producer consumer also disappears. Reconstruction and the
checker agree on the same bad program span, so canonical self-agreement does
not detect the error. Required correction: use one explicit coordinate system
at each API boundary and join the exact producer node span independently.
Retain this ASCII/non-ASCII pair as complete-check tests.

## P1 — assembly evaluation overwrites the per-host program index

At `evaluator.py:343`, `host_start` is the index of the first program belonging
to the current host. New code at `:405` overwrites it with a source byte offset.
Line `:440` then slices `programs[host_start:]` to locate the RecoveryVault base.

The retained tiny control has a supported concat, a RecoveryVault raw literal,
an identity `replace_once` helper, and four calls. Slice 17's exact evaluator
source extracts four `A4G-derived-transform` rows. Slice 18 extracts zero.
Removing the preceding concat restores all four. The unchanged AST helper and
same frozen bundle are used for the prior/current comparison; the old evaluator
is loaded only from a reviewer evidence file.

This is an extractor regression, not an accepted forged-report claim. Both
complete synthetic reports separately hit the retained `missing independent
replay` rule. Required correction: keep the program-list index distinct from
source locations and add the paired regression before changing the evaluator.

## P2 — byte evaluation still decodes an intermediate separator too early

The previously wrong split-component case now preserves exact `c3 a9` bytes.
Invalid final bytes now remain obligations instead of fabricated Unicode
programs. But this equally valid operation is still misclassified:

```ocaml
let s = String.concat "\169" ["CONTRACT Caf\195"; "\nEND CONTRACT"]
```

Real OCaml emits valid UTF-8 `CONTRACT Café\nEND CONTRACT`. Extraction emits
no program and an `invalid-utf8-source-input` obligation containing those valid
final bytes. Full checking accepts without invoking AdaBasic. Both
`evaluator.py:385` and `virtual_hosts.py:617` require the separator itself
to decode, although only the assembled source must satisfy that boundary.

Required correction: keep separator and components as bytes. Decode only the
final source; diagnostic display fields must not govern classification.

The exact lowercase invalid-source regression is fixed for standalone and
assembled inputs, with removal of its obligation refused. Leading native
comments remain outside current classification: both valid and invalid-byte
`' note\ncontract ...` literals disappear, including through a located identity
consumer. This adjacent pre-existing classification gap remains evidence for
obligation 4, not a claim that the exact lowercase fix failed.

## P2 — complete checking still crashes on malformed evidence shapes

The requested `paths=[{}]`, mixed path types, and malformed host values now
produce structured authentication refusals. But `check()` uses `bundle.get`
after authentication has already failed (`checker.py:693–697`). Passing an
outer list, string, or integer raises `AttributeError` before any compiler runs.

Starting from the accepted assembly-table positive, replacing one component's
byte array with `[256]` raises `ValueError: bytes must be in range(0, 256)` at
the new byte reconstruction (`checker.py:907–913`). Canonical mismatch errors
do not prevent the later unchecked conversion. Required correction: refuse
invalid outer shapes before access and validate byte-array types/ranges before
conversion. These are bounded full-check calls, not isolated helper results.

## P2 — production generation with a real call fails its own checker

On the tiny frozen concat positive, unmodified `report.generate()` produces
inventory calls without `host_id`. Its report calls have the canonical host.
The complete checker returns `call projection field host_id` and
`report call occurrence binding`. Adding only each inventory call's canonical
host from `inventory.hosts` makes the same generated report pass.

The preceding complete-check semantic probes explicitly supply this canonical
physical projection, as the prior independent review did. They are not claims
that this production generation defect is fixed. Required correction: generate
the required inventory projection and retain a true generate → check control
containing an actual call. The no-call production control alone is insufficient.

## Improvements independently verified

- All 27 retained slice 16, 17, 18, and virtual-host tests pass.
- Standalone source host/span and attached virtual byte/node forgeries now
  refuse. Replacing an embedded assembly's inputs with an invented equivalent
  one-component assembly now refuses.
- Top-level consumer name/line/source mutations, omitted or duplicate consumer
  edges on bound programs, and the prior discarded-let forged edge now refuse.
- Parser-obligation host and diagnostic replacement now refuse. Missing,
  duplicate, and extra obligation rows refuse. Program, source-value, and
  virtual-row coverage and duplicate controls refuse.
- Prior accepted literal/assembly positives, five coherent assembly mutations,
  six HTML layouts, decimal/hex/continuation/raw/non-ASCII literal controls,
  and source-obligation deletion controls remain effective.
- Invalid assembled final bytes retain exact `ff`; bytes split across two
  components reconstruct exact `c3 a9`. Real OCaml output supplies the oracle.
- A fresh bounded build of the committed helper emits byte-identical JSON to
  the tracked executable on escaped, raw, invalid-byte, and flow controls.
- Actual parser timeout 0 → timeout, timeout 30 → accepted, and cache-copy
  isolation pass with two real CLI processes. Complete check valid → altered
  parser → identical valid gives accept → refuse → accept; the latter two
  use the cache without poisoning the valid result.
- On the retained real tiny pinned repository, generation and checking pass
  with audit hooks denying every Git subprocess and every source-repository
  file open. Fresh checking executes compiler-libs once and AdaBasic twice.
  This is bounded frozen-path evidence, not full obligation 6 closure.
- Missing/extra frozen hosts, wrong repo/pin, genuinely invalid base64, and
  invalid physical UTF-8 have structured refusals. The old `raw_base64` mutation
  that leaves authoritative `raw` present is not counted as an encoding test.

The retained supplementary dependency positive still freezes the owned source
and marks the external reference unavailable. Removing both dependency rows
still accepts; obligation 7 remains open.

## Historical `test_r6` investigation and bounds

The controller confirms only that the implementer's bounded historical run
stopped safely while in `test_checker`; no exact PID, phase trace, or preserved
log is available. **The cause of that stop is unknown.** It is inconclusive,
not a passing gate or evidence of a new performance root cause.

Source and metadata inspection establishes:

- `fixtures/test_r6.py:8–17` loads both retained reports: slice 3 is
  308,829,338 bytes; slice 11 is 708,667,089 bytes. The reports already exist,
  so its missing-file generation branches would not run here.
- `:41–47` invokes `bin/check.py` on the full historical slice 11 report with
  `capture_output=True` and no subprocess timeout. The assertions only exclude
  `AttributeError` and `Traceback`; they do not require a successful verdict.
- `checker.main` loads the full JSON, performs the full check, then prints.
  `check` freezes all owned sources, reruns AST evidence, and reconstructs all
  virtual programs. Individual parser/helper bounds do not bound the aggregate.

No large report was loaded or copied, and `test_r6` was not rerun. Tiny full
checks complete under the bounds below. The smallest useful next historical
check needs a controller lease: add default-off phase timings and an explicit
whole-process limit, retain output and timeout evidence, then run only this
single historical check. Measure before attributing or optimizing its cost.

## Commands and retained evidence

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice18-astra-review-qgrc44lt/`.
It contains scripts, raw outputs, result JSON, independent OCaml programs,
the helper rebuild, prior evaluator source, and preflight identities.

In the immutable candidate:

```sh
timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_virtual_hosts -v
git diff --check 7beb90d..7289bbe
```

Both exit 0; 27 tests run in 0.722 seconds. The direct test command avoids the
Makefile's tracked helper rebuild and the historical full `test_r6` setup.

From the evidence directory, all following commands exit 0 within their bounds:

```sh
timeout --kill-after=5s 30 ocamlfind ocamlopt \
  -package compiler-libs.common,yojson -linkpkg \
  -o ast_inventory.exe ast_inventory.ml > build.out 2>&1
timeout --kill-after=5s 60 python3 -B deep_probe.py > deep.out 2>&1
timeout --kill-after=5s 60 python3 -B supplemental.py > supplemental.out 2>&1
timeout --kill-after=5s 45 python3 -B final_controls.py > final.out 2>&1
timeout --kill-after=5s 45 python3 -B residual.py > residual.out 2>&1
timeout --kill-after=5s 60 python3 -B focused.py > focused.out 2>&1
timeout --kill-after=5s 60 python3 -B joins_and_regressions.py > joins.out 2>&1
timeout --kill-after=5s 30 python3 -B regression_compare.py > regression.out 2>&1
```

These scripts record observations; exit 0 is not a semantic acceptance verdict.
Actual `ocaml` and helper comparison subprocesses have 10-second bounds. Each
full-check semantic probe clears both caches and counts real tool processes,
except the explicitly labelled cache sequence. Synthetic frozen fixtures retain
186 paths with at most two nonempty source hosts. The real tiny pinned repo
remains `6454dda56cab3235b2dc5db52161e83f0bfa95ef` from slice 17.
No Dune, full mutation sweep, corpus generation, full gate, or integration ran.

The initial `focused.py` mutations of the unmodified generated assembly all
also hit the host-projection defect. They are not counted as successful
semantic refusals. `joins_and_regressions.py` supplies the accepted assembly
baseline and the explicit production projection repair used above.

| Evidence | SHA-256 |
| --- | --- |
| `deep_probe.py` | `95d3c17511952573de8b13c5152c8d01502dc47ecb5caa79db3579f617dea645` |
| `deep-results.json` | `11a049c3d6065d81eafe31b41c75266189badd263bbaf0c6d0251a3bad8a23a8` |
| `focused.py` | `bcb09659062d48da14d0cdcf57a26c7ec94276562c4915be87f8b903376f6043` |
| `focused-results.json` | `472c0f196506e2b508839ef4f6378b0d36372e14db96884c61da21b110cf4315` |
| `joins_and_regressions.py` | `ffa39daa7eb9eed1ea4c36c2ef7eafedf6e445e02c7b48b9e61452dc1488fb29` |
| `joins-results.json` | `2f584203604d3685c096595c69a166966971cd05dce22841b69b4cee098564d2` |
| `regression_compare.py` | `c25aac6e71dafd90732b037f64b9629fccf8fae177223f46597d3b23c7de30f1` |
| `regression-results.json` | `15c80a87cf33625c03909fa07ecc05794d9a2e0c2bac8882d01b0fdf9ce5453e` |
| Committed helper source | `1777390e0cd1056e4e0d7fb2893ab9023953b1d0afe2ceaf0dae4b2598b23d2a` |
| Tracked helper executable | `eb40604f65a2f600aa9a55a1f43aa0b3160ee5301d7319d9c7c6c8b2bd30e3a7` |
| Rebuilt helper executable | `9896d5e8fb8e275d7912f0e22f79da1ef63db800b53dbd22bec646d23ba4dd53` |
| Actual AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

## Authority, next correction, and unchanged gates

The locked target remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and ordinary typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Declarations and resolved types
supply meaning; no binding name supplies semantics. Actual CLI controls accept
the legacy positive, refuse the incomplete negative, and refuse the exact
locked fixture at line 2 with `ABAS-E2101: TARGET requires a dotted target name`.
This does not revise the lock or qualify locked-language support.

Next correction: repair the two location/index regressions first; replace
containment and first-containing-call selection with exact supported AST
relations; close or remove every duplicate evidence projection; preserve raw
bytes until the final boundary; and refuse malformed inputs before access or
conversion. Add complete production generation/checking controls with real
calls. Obtain fresh immutable review before requesting a serialized broad gate.

All eight obligations remain explicit:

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

The protected migration ledger was already dirty. It was never changed or
staged. Its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.

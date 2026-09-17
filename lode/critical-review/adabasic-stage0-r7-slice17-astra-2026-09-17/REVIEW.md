# AdaBasic Stage 0 R7 slice 17 — independent Astra review

**REJECT.** The prior assembly crash is fixed, and the retained literal/HTML,
attached-evidence, obligation-deletion, host-identity, and frozen-context
controls improve. The complete checker still accepts incorrect argument flow,
forged evidence projections, and assemblies whose claimed bytes differ from
actual OCaml execution. Lowercase invalid-UTF-8 source can still disappear.
Obligation 1 remains open. Obligations 2–8 remain open; this is not full-report
or integration acceptance.

Reviewed immutable candidate `7beb90d979834aa8a23ffbc68b681f558827ff0c` in
`/tmp/adabasic-stage0-r7-slice15-work`, including the complete ten-file range
from slice 16 `7032cd976a13dc9e1e78613859d16cc765f79cb9`: red commit `5b22eff`,
correction `6669598`, and final producer/consumer correction `7beb90d`.
The candidate was clean before and after review and was never modified.
Controller HEAD at review setup was
`059a08a41f26b2d786f6b8a309feae488fd5aa0c`. Only this report is committed.

Authority read: applicable agent instructions; the locked five-language goal;
`STAGE0-WORK-ORDERS.md`; the baseline census requirements in
`IMPLEMENTATION-WORK-ORDERS.md`; Phase 8's locked AdaBasic source and checked
meaning; and the complete slice 16 rejection report. No applicable
`CONTEXT.md` exists on these working paths. The earlier accepted physical
duplicate-row correction is not revoked.

## P1 — lexical containment still produces false consumer evidence

`lib/virtual_hosts.py:412–458` adds a textual exception for arguments beginning
with `let`, but it does not establish the argument's resulting value.
`lib/virtual_hosts.py:485–506`, used by the full checker at
`lib/checker.py:870`, still validates submitted consumers by containment,
physical host, and expression hash only.

Independent real `ocaml` executions and full checks give these results. `P`
below denotes the same 167-byte legacy AdaBasic positive, inserted as a raw
literal in the retained scripts.

| OCaml expression | Actual result | Reported consumers of all 167 source bytes | Full check |
| --- | --- | --- | --- |
| `String.length P` | `167` | `String.length` | Accept |
| `String.length (let unused = P in "ordinary text")` | `13` | None | Accept |
| `String.length ((* explanation *) let unused = P in "ordinary text")` | `13` | `String.length` | Accept |
| `String.length (begin ignore P; "ordinary text" end)` | `13` | `String.length`, `ignore` | Accept |
| `String.length (String.sub P 0 3)` | `3` | `String.length`, `String.sub` | Accept |

The last three contain false outer edges. The outer calls receive ordinary
text or a three-byte substring. These are coherent reports produced by the
candidate's own reconstruction, with the same false edges in their virtual
evidence. They are not failures caused by an invented AST or parser result.
Each full check clears both caches and executes compiler-libs and the actual
AdaBasic checker once.

Two additional mutations also return `[]` after repairing the report digest:

- Add the exact enclosing `String.length` call back to the corrected discarded
  `let` program's `consumer_provenance`. Keep the canonical empty virtual
  consumer list. The checker accepts the contradictory program projection.
- On the direct positive, change that projection's consumer name to
  `Surface.parse`, its line to `999`, and its source to an invented path,
  while retaining the actual call ID, physical host, expression, and hash.

The new assembly exception at `virtual_hosts.py:427–429` is also too broad.
For `String.concat "" (let unused = <valid inner concat> in ["ordinary text"])`,
the inner reconstructed program lists **both** `String.concat` calls as its
consumers. Full checking accepts. The outer call does not receive the discarded
inner result. A producer exception must join the exact producer occurrence,
not every enclosing call with the same spelling.

Required correction: derive exact argument-result flow from the located AST,
and use that same canonical relation to check every consumer projection.
Keep unsupported flow as a located obligation. A small supported fragment is
acceptable; claiming unproved edges is not. Add complete-check positives and
negatives for comments, sequences, transformed arguments, nested producers,
and mutations of the top-level consumer projection.

## P1 — assembly evaluation still substitutes incorrect bytes

`lib/evaluator.py:229–240` drops compiler-decoded constants that are not
individually UTF-8. `_term` at `:170–171` then falls back to `decode_ocaml`,
which converts escaped bytes into Unicode characters. Both production
extraction and virtual reconstruction use this path.

Two independently executed controls return accepted full reports with wrong
reconstructed program and virtual bytes:

```ocaml
let s = String.concat "\n" ["CONTRACT Bad\255"; "END CONTRACT"]
let s = String.concat "" ["CONTRACT Caf\195"; "\169\nEND CONTRACT"]
```

| Control | Actual OCaml bytes at the distinguishing position | Claimed bytes |
| --- | --- | --- |
| Invalid byte in first component | `ff` | `c3 bf` |
| Valid UTF-8 assembled across two components | `c3 a9` | `c3 83 c2 a9` |

Both full checks return `[]`, each after a fresh compiler-libs process and a
real AdaBasic process. An obligation for the first undecodable component is
retained, but it does not justify asserting or parsing different final bytes.
The actual checker is invoked on those incorrect reconstructed strings.

The prior single-component `Caf\195\169` assembly now agrees exactly with
actual OCaml output. That narrower correction passes. It does not cover byte
sequences split across arguments or an invalid final byte sequence.

Required correction: evaluate supported OCaml string operations as bytes using
the exact decoded constant evidence. Decode the resulting source only at the
appropriate boundary. If this is deferred, emit a source-operation obligation
and do not emit a proven value reconstructed by the legacy decoder.

## P1 — evidence projections and assembly inputs remain independently forgeable

The expanded field comparisons at `lib/checker.py:59–92` still omit exposed
evidence fields. All following separate full-check mutations accept, starting
from an accepted literal report, repairing its content digest, clearing both
caches, and running both real tools:

| Mutation | Result |
| --- | --- |
| Change standalone `source_values[0].host_id` to `physical-host:invented` | Accept |
| Change its `span` to lines 99–100 | Accept |
| Change attached `virtual_evidence.value_bytes` to `[0]` | Accept |
| Change attached `virtual_evidence.producer_node_id` to `constant@0:1` | Accept |
| Add an invented `host_id` to embedded `program.source_value` | Accept |

Canonical generation now uses the physical bundle identity for programs,
source values, and virtual hosts. Program and virtual host identities are
checked, but the standalone source-value host identity is not enforced.
Changing the attached exact byte array or producer node leaves those claims
in direct conflict with the verified virtual table.

Assembly input provenance has a similar gap. Starting from an accepted
multi-component assembly, replace `program.assembly` with a one-component
assembly containing the entire correct final source, an empty separator,
correct local hashes and length, and invented component, ordered-input, and
assembly IDs. Full checking returns `[]`. The canonical virtual construction
still records the real multiple inputs. `checker.py:873–880` only checks that
the submitted pieces recombine to the final value and have local hashes; it
does not join these input witnesses to the actual producer arguments.

Obligation identity coverage is now enforced, but some obligation provenance
can still be forged. For a retained parser-refusal obligation, changing
`virtual_host_id` to `virtual:invented`, or changing `diagnostic` while retaining
its genuine hash, also accepts. The allowlist at `checker.py:741–742` omits
these fields.

Required correction: compare each supported evidence projection in full with
its canonical row, including source host/span, exact byte and node witnesses,
assembly identities and ordered inputs, and obligation host/diagnostic fields.
Remove unnecessary duplicate projections if that makes the proof smaller.
Reject unsupported evidence fields rather than leaving them as trusted-looking
unchecked claims. Apply the same rule to top-level consumer evidence in P1
above.

## P1 — lowercase invalid-UTF-8 source still disappears

`lib/evaluator.py:278` uses a case-sensitive byte-prefix test for invalid UTF-8,
whereas source classification uses case-insensitive AdaBasic markers.

```ocaml
let s = Surface.parse "contract Bad\255\nend contract"
```

Compiler-libs retains the exact bytes, including `ff`. Production extraction
returns no program and no source obligation. Full checking returns `[]` and
executes no AdaBasic process. The uppercase equivalent retains a located
`invalid-utf8-source-input` obligation; removing that obligation is refused.
The lowercase valid-UTF-8 equivalent produces one program with its actual
parser-refusal obligation and also passes checking. Thus the loss is specific
to the invalid-byte path, not a general exclusion of lowercase source.

Required correction: preserve source-consumer byte inputs and classify their
ASCII syntax consistently without requiring successful UTF-8 decoding. An
undecodable source must remain an explicit encoding/parser obligation, never
an absent denominator entry. Include uppercase/lowercase and assembly controls.

## P2 — malformed frozen bundle path shapes can still crash authentication

The prior missing-host `KeyError` is fixed. Missing or extra hosts and invalid
base64 bytes now return `unauthenticated frozen source bundle`. Wrong repository
and pin return `frozen source bundle context`. Invalid physical UTF-8 bytes
produce an explicit `invalid utf8 <path>` refusal before reconstruction.

However, authentication calls `sorted(set(paths))` at
`lib/virtual_hosts.py:73` before validating individual path types:

```text
paths = [{}]        -> TypeError: unhashable type: 'dict'
paths = [1, "path"] -> TypeError: '<' not supported between instances of 'str' and 'int'
```

These are bounded full `check()` calls and invoke no compiler. Required
correction: validate the outer mapping and each path/host shape before hashing,
sorting, or context access. Malformed frozen input must produce a structured
refusal. This is separate from broader frozen-bundle authority obligation 6.

## Prior controls that now pass

- A real accepted `String.concat "\n" [...]` reaches the complete checker
  without an exception. Its nearby unrelated `String.length` is excluded.
- The five retained program mutations refuse on both the accepted literal
  baseline and the accepted assembly baseline: omitted programs/source values;
  forged source bytes with repaired local/report hashes; altered attached
  parser outcome; invented virtual identity/evidence; and an extra unbound
  program/source-value row. `final_controls.py` repeats the assembly mutations
  with repaired hashes and source-table joins, rather than relying on a stale
  digest failure.
- The exact prior attached producer/value/consumer mutations and the prior
  embedded source-value/byte-count mutation now refuse.
- Plain HTML, entity text, initial and internal highlighting, a `pre` attribute,
  and whitespace between `pre` and `code` all reconstruct and pass full checks.
  Each uses an actual AdaBasic positive.
- Decimal escapes, hex escapes, continuation lines, labelled raw literals, and
  literal non-ASCII text agree with independent `ocaml` output and pass full
  census checks. The intentionally incomplete sources retain their real
  parser-refusal obligations. No obsolete ownership error remains in these
  controls.
- The tracked helper now emits decoded constant bytes. All 21 focused tests
  pass directly against it. A fresh build of the committed helper source in
  the evidence directory emits byte-identical JSON to the tracked executable
  on escaped, non-ASCII/raw, invalid-byte, and argument-flow controls. This is
  source/behavior verification; binary hashes differ across build locations.
- Generated program, source-value, and virtual host `host_id` fields now use
  the canonical bundle physical identity. The earlier attempt to repair the program host ID to
  that identity is accepted. Unchecked source-value projections remain as
  described above.
- Removing the discovered incomplete-source obligation or the uppercase
  invalid-UTF-8 obligation is refused with complete-coverage errors.
- Actual CLI timeout/copy controls produce `timeout` at timeout 0, then
  `accepted` at timeout 30, then an unpoisoned accepted cache copy. Two real
  CLI executions occur. Full-check valid → altered parser → identical valid
  gives accept → refuse → accept.
- Real pinned generation and checking succeed after audit hooks deny every
  Git subprocess and every source-repository file open. The full check clears
  caches and executes compiler-libs once and the real AdaBasic checker twice.
  No tool response is mocked. This is bounded frozen-path evidence only.
- Bundle repository/pin mismatches and the previous missing-host control now
  refuse before reconstruction. The new malformed-shape exceptions remain.

The prior supplementary-dependency correction remains visible: an owned
dependency is frozen and an out-of-bundle reference is explicitly unavailable.
Removing both dependency rows still passes full checking. This is retained
evidence that obligation 7 remains open, not a new claim of dependency closure.

## Commands, retained evidence, and limits

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice17-astra-review-l02xf7sa/`.
It contains the reviewer scripts, outputs and JSON observations, the immutable
tiny Git fixture, independent OCaml controls, and the helper rebuild. The first
three scripts are retained slice 16 controls adapted to import this immutable
candidate. New scripts exercise the remaining projection and flow defects.

Direct candidate command:

```sh
timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_virtual_hosts -v
```

Exit 0: 21 tests pass. The candidate Makefile's `test` target rebuilds tracked
files first, so the direct focused command preserves the immutable candidate.

Commands from the evidence directory:

```sh
timeout --kill-after=5s 30 ocamlfind ocamlopt \
  -package compiler-libs.common,yojson -linkpkg \
  -o ast_inventory.exe ast_inventory.ml > build.out 2>&1
timeout --kill-after=5s 45 python3 -B probe.py > probe.out 2>&1
timeout --kill-after=5s 60 python3 -B supplemental.py > supplemental.out 2>&1
timeout --kill-after=5s 45 python3 -B residual.py > residual.out 2>&1
timeout --kill-after=5s 60 python3 -B deep_probe.py > deep.out 2>&1
timeout --kill-after=5s 45 python3 -B final_controls.py > final.out 2>&1
```

All exit 0 and complete within their bounds. The scripts record observations;
their process exit codes are not semantic acceptance verdicts. Actual `ocaml`
and helper comparison subprocesses have 10-second bounds. Full checks used for
the findings clear both caches and count actual tool subprocesses. The
malformed-bundle controls exit before tool use. The exploratory added
`raw_base64` field in `deep_probe.py` did not replace its bundle's authoritative
`raw` bytes and is not counted as an invalid-encoding control;
`final_controls.py` removes `raw` and proves the actual malformed-base64 refusal.

The pinned tiny repository is
`6454dda56cab3235b2dc5db52161e83f0bfa95ef`: one OCaml literal host, one HTML
host, and 184 empty text hosts. Other bounded synthetic frozen fixtures retain
the 186-path denominator with at most two nonempty source hosts. No Dune,
full mutation sweep, corpus-wide generation, broad gate, or integration ran.
`git diff --check 7032cd9..HEAD` in the candidate exits 0. Candidate status
remains clean at the reviewed commit.

| Evidence | SHA-256 |
| --- | --- |
| `probe.py` | `947bedd932a95228fd85211b2f8e47fb3cacc66be26bf8142b0088e195ebbe1b` |
| `results.json` | `e3ce9d1b127b5895e3f8c16312b6c2a2f96b6fea1751f9c9ebc34cc7eb2b057b` |
| `supplemental.py` | `1872c0904b1c4be144114ea6b1a003666dcd5eea182a7a243ddd0bb0b110fd58` |
| `supplemental-results.json` | `50b3ee095cd8707f8a846166924c17573ea3acd6a1773dc2f62973526834a36a` |
| `residual.py` | `998638dfc8689d72e5aeb5002bf5afdc54e2aba73535e5e9c1219652933a5aef` |
| `residual-results.json` | `d63ea08c48fdafc1aeb78f4fb76ee00341aece29eb94ef1cf5c5fdb6547a781e` |
| `deep_probe.py` | `95d3c17511952573de8b13c5152c8d01502dc47ecb5caa79db3579f617dea645` |
| `deep-results.json` | `c6b9e557af2ca51568bb7cacfabce715951e3a9cb2cc2dc1b23d7f7afe9cd33f` |
| `final_controls.py` | `550574cf28211cc0b183cf0664ac1c51c49cccc517061928d12ca9af0a507240` |
| `final-results.json` | `58d8007824d3da7db784fb45c98ef4b7586df4f5a9c242b7d4831db37dbbccaf` |
| Committed helper source | `1777390e0cd1056e4e0d7fb2893ab9023953b1d0afe2ceaf0dae4b2598b23d2a` |
| Tracked helper executable | `eb40604f65a2f600aa9a55a1f43aa0b3160ee5301d7319d9c7c6c8b2bd30e3a7` |
| Independently rebuilt helper | `9896d5e8fb8e275d7912f0e22f79da1ef63db800b53dbd22bec646d23ba4dd53` |
| Actual AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

## Locked authority and next correction

The target remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and ordinary typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Declarations and resolved types
supply purpose, datum presence, member access, and typing. No binding name
supplies semantics. Actual CLI controls accept the legacy positive, refuse
the deliberately incomplete source, and refuse the exact locked fixture at
line 2 with `ABAS-E2101: TARGET requires a dotted target name`. Those observations
do not change the lock or qualify locked-language support.

Next correction: remove unchecked duplicate evidence projections; make every
remaining host, byte, node, assembly-input, obligation, and consumer field join
the canonical proof. Replace the consumer text heuristic and legacy assembly
decode fallback with exact supported AST/byte relations or explicit unresolved
obligations. Preserve malformed source bytes without a case-sensitive omission.
Fix malformed bundle shape handling. Use paired complete-check controls from
the retained scripts and obtain fresh review of the immutable correction before
requesting the serialized broad-gate lease.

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

The protected migration ledger was already dirty. It was never edited or
staged. Its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.

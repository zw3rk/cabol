# P24-RED — complete independent PasCard ownership observations

P23 is rejected. This test-only work order repairs the exact contract defects
in rejection commit `7a8cb71aea992ba9c5ac24c158f76c764858109b`, report
`lode/critical-review/pascard-stage0-r23-red-astra-2026-09-18/REVIEW.md`.
The complete P23 design remains required except for the explicit corrections
below, including the D02 native-refusal disposition. No production ACL opens.

## Identity and author boundary

- Production base: `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f`.
- Rejected P23 candidate: `7d4517c4f2a0bcd70da16e87453f511129513c8b`.
  Preserve it and `/tmp/cabol-pascard-stage0-r23-luna` unchanged.
- New isolated author worktree: `/tmp/cabol-pascard-stage0-r24-astra`;
  explicit branch `family/pascard-stage0-r24-astra`, from the production base.
- Author ACL: `Makefile` and new `tests/test_r24_red_contract.py` only.
  Copy retained fixture constants with immutable provenance; import neither
  P22 nor P23 modules, since they do not exist at this production base.
- Use gpt-6-astra/high for the author and a fresh different Astra reviewer.
  This design author must not review the resulting candidate.
- Only the focused `test-r24-red` target is authorized. No accumulated tests,
  product replay, Dune build, heavy gate, production edits, API additions or
  push. Existing held-test approvals are not expanded.

This design pass read sources and reports only. It ran no tests or gates.
All old outcomes below are attributed to immutable reviews; new fixture
outcomes remain unmeasured until the author records them on the exact base.

## 1. Record every leaf before asserting anything

Build an explicit registry before fixture setup. Preserve all 125 P23 IDs in
an audit mapping: map each to retained authentic bytes, a corrected leaf, or
an invalid old specimen with the exact rejection reason. Invalid/reused P23
labels are provenance, not accepted P24 coverage. Add IDs for the missing
quoted structural payload pair, Dune ownership/dependency pairs, three exact
P22 anchors, and each denied-view valid sibling. The final registry spells
out every concrete ID; do not infer coverage from methods or aggregate counts.

For each leaf, persist its initial record and complete source bundle before
running observations. Run independent stages even if another stage fails:

1. Native support compile steps, host compile, link and execution, separately.
2. Real `ocaml_facts(repo, pin, paths)` and its complete compiler-libs facts.
3. Separate real `_checker_facts(repo, pin, paths)`, then fresh
   `_required_external_call` decisions on its own calls and pinned bytes.
4. Real `source_inventory(repo, pin, paths, producer_facts)` and complete rows.
5. Real `validate_ownership_obligations(repo, pin, rows, checker_facts)`.
6. Both actual record parsers, byte evaluators and Dune declaration/root APIs
   wherever required by the matrix.

Each stage has a separate exception boundary. Preserve the facts already
obtained if inventory throws. Validator without a producer row has status
`not-run:no-producer-row`, never `[]`. An unavailable stage records its named
failed prerequisite; it cannot fabricate an empty observation or stop later
independent stages/leaves. A timeout is inconclusive, not semantic red.
After observations are durably saved, assess each native, producer, checker,
parser, evaluator, span and validator claim in its own continuing assertion
boundary. Persist every assertion's expected value, observed value and verdict.
A checker failure must not suppress the producer or validator assertion.

Use one production observation path, with separate fixture instances for
external/local and exported/denied polarities. Shared immutable support may
be compiled once within a fixture, with actual stage references and hashes.
Never relabel another host's facts, stdout, sources or obligation set as a
local result. A denied sibling is a separate native program using the exact
same successfully compiled support view.

### Durable, JSON-serializable receipt

Provide default-off `PASCARD_R24_EVIDENCE_DIR`; acceptance sets a fresh retained
directory. Write a full initial manifest before setup, append per-stage events
as they finish, and atomically update the leaf/manifest before fixture cleanup.
Finalization must write completed and unfinished records **before** asserting
registry completeness. Do not rely on `tearDownClass` or memory-only `_record`.
If receipt serialization fails, retain raw sources/streams and report a harness
failure; never present the run as a complete red contract.

Use an explicit recursive JSON encoder with lossless tagged bytes (base64,
length, SHA-256), tuples and sets. Sets contain deterministically sorted encoded
members; preserve their type and complete values. Do not stringify whole root
sets, drop fields, or use `default=str`. Record exceptions by type/message and
raw traceback file. Verify `json.loads` of the written manifest reproduces all
leaf IDs and source/stream hashes, including real Dune sets and failed stages.

Required manifest fields:

- Schema, full author/base commits, test hash, production hashes, inspector
  binary/source identities, actual tool paths/versions, run timing and limits.
- Complete registry plus P23-to-P24 mapping, leaf status and assertion verdicts.
- Resolved fixture Git commit (never literal `HEAD`), selected paths, complete
  file-path/byte/hash table: all `.ml`, `.mli`, runner, `dune`, `dune-project`,
  package descriptions and opaque inputs; explicit missing-file declarations.
- Independent expected complete call and required-obligation tables with byte
  intervals, source hashes, host/call/dependency identity and all metadata.
- Every actual subprocess's ordered argv, cwd, environment relevant to the
  tool, start/end/elapsed, deadline, exit/signal/timeout, exact stdout/stderr
  bytes. Record actual executed support commands, not a proposed combined argv.
- Separate native support/host/link/run stages, producer and checker facts,
  per-call checker decisions, rows, validator diagnostics, parser entry/result,
  native/evaluator payloads, and all four Dune tables/roots.
- `pending`, `running`, `passed`, `semantic-failure`, `invalid`, `inconclusive`
  or `not-run:<reason>` as appropriate, with explicit missing/failed stages.
  Keep successful controls and failed assertions equally visible.

An externally terminated run leaves its initial registry and completed events
readable; the outer driver retains timeout/exit/log information. Unfinished
leaves remain incomplete and must be rerun as named serial subsets. Evidence
files live outside the author ACL and are not production inputs.

## 2. Exact source and occurrence oracles

Keep E as independently compiled
`Cabol_fake.Pascard.compile_source`, returning `external:` plus its argument.
Keep L as `(fun x -> "local:" ^ x)`. The native runner is outside the selected
host inventory. The deliberate Dune library selects Helper, not Cabol_fake;
separate package directories prevent accidental module overlap. Native linking
proves the value origin; it does not establish package ownership.

Assemble expected byte spans while constructing each UTF-8 source, before
inspection. Record **every** actual application, distinguishing those requiring
obligations from local/parameter-body calls which do not. Assert complete
occurrence identities `(path, source_sha256, start, end)` and full obligation
metadata independently for P and C. Preserve repeated calls separately. Counts,
producer/checker equality, suffix matching and snippet sets are insufficient.
The oracle follows declared fixture semantics, never observed base omissions.

Retain P23's authentic B01/B02/B04–B13/B15–B18 sources and independent polarities.
B13 must keep the locally defined second-component `fst`, B09 the direct array,
B11 the valid `let lazy f`, B17 the record update, and B18 the captured lambda.
Apply these minimal corrections/additions:

| Leaf family | Exact correction and required result |
| --- | --- |
| B03 | Keep the two-field record type. Use `let { compile = f; _ } = { compile = E; other = L }` then `f "x"`; swap the two values locally. External obligation is precisely the binder call; local set is empty. Preserve old B03 projection bytes as an additional named control, not B03 binder coverage. |
| B12 | Keep `let invoke fn x = fn x` and the actual-bearing `invoke E "x"`/`invoke L "x"`. Enumerate `fn x` and the outer application. External obligation belongs to the outer call; do not invent E as a resolved body parameter identity. Local set is empty. |
| B13 | Keep `let fst (_, b) = b`; `fst (L, E) "x"` versus `fst (E, L) "x"`. Register the actual compiler application occurrences and full outer application before inspection; selected second component determines external/local obligation and stdout. Do not impose standard-library fst semantics. |
| B14 | Keep `let compile = E` unchanged in **both** sources, followed by `let run compile = compile "x"`; only the actual in `run E`/`run L` changes. Enumerate body `compile "x"` and outer `run ...`; external outer obligation, no invented body callee, local empty. Preserve old outer-local/actual-local bytes as an extra control. |

Retain M03–M06 authentic sources, including M04's deliberately reversed old
label stdout. Add M03 with the exact `Alias.Inner.compile_source` spelling
from P22, without deleting the old `.compile` control. Repair:

| Family | Exact source distinction |
| --- | --- |
| M01 | Outer `P.compile=L`, inner `let module P` has `compile=E`; inverse outer E/inner L. Only `P.compile "x"` at the inner use determines the required set: one/empty and stdout `external:x`/`local:x`. Keep the old same-origin pair as controls. |
| M02 | `module P = struct let compile = L module Q = struct let compile = E end end`; inverse selected values. Call `P.Q.compile "x"`. The competing P value and intermediate Q identity must both be present. One/empty obligations and external/local stdout. Keep old no-competing-P sources as controls. |
| M07 | External: `let compile = E` then `let compile x = x and run = compile`, then `run "x"`. Local: `let compile = L` then `let compile = E and run = compile`, then `run "x"`. Both RHS lookups use the outer nonrecursive scope. The disputed application is `run "x"`; record any local L-body applications too, with no external obligation. Expected one/empty obligation sets, stdout `external:x`/`local:x`. Binding the new E as a value avoids introducing an unrelated direct external body call. Preserve P23's old `x`/`x` specimens separately, with their real unused-body obligation expectation. |

Do not change a passing authentic source just to simplify the shared builder.
Every corrected or added source needs new exact-base observations; old byte
positions do not transfer to it.

## 3. Literal framing, byte payloads and repeated spans

Keep all four P23 L01/L02 sources (`(` and `)`, external/local). Add a pair
whose note is the OCaml quoted string `{|field(compile;span(0,1,variable(E)))|}`.
For each, obtain the actual **record** tree from that reconstruction's value
facts, not a call's application tree. Invoke `source_replay._tree_parse` on
producer output and `checker_eval._tree_parse` on checker output independently.
Assert record field names, selected function variable and exact literal payload.
Inventory failure must not prevent either parser, native execution, fresh
checker or explicit no-row validator status. The structural-looking text is
one payload, not synthetic tree nodes or external origins.

Preserve all five L03 literal sources. Correct only the wrong escapes oracle:

| Leaf | Native/required evaluator hex | P23 observed P and C evaluator hex |
| --- | --- | --- |
| control `"A"` | `41` | `41` |
| decimal `"\255"` | `ff` | `c2ad` |
| utf8 `"é"` | `c3a9` | `0139350e39` |
| delimiters `"(;):"` | `283b293a` | `283b293a` |
| escapes `"\000\010\034\092\255"` | `000a225cff` | `000a225cc2ad` |

Decimal 034 is hex 22. P23's `000a1c5cff` is rejected test data; this pre-green
correction is explicit. Do not require production to emit it. For each real
`String.concat "" [LITERAL]` application register the exact interval first.
Invoke each existing byte evaluator with its own reconstruction's real tree
and ordered arguments. Use a transparent restored test-local entry recorder to
prove each real `_tree_parse` is entered; no fabricated tree/text-only fallback.
Compare each returned `bytes` independently with the fixed expected payload
and the separate compiled host runner's binary output. Keep the one unresolved
String.concat ownership occurrence, both fact streams and validator assertions.

Keep L04/external bytes unchanged (UTF-8 comment, identical applications at
59:64 and 73:78). Build a **different** local source by replacing only E with L;
pre-register that source's own two positions/hash. Execute each natively:
external stdout `external:x`, local `local:x`; required sets two/empty.
Apply the one-occurrence omission mutation to the exact UTF-8 external fixture,
after independently asserting its unchanged two-occurrence set and acceptance.
Retain the old non-UTF-8 50:55/64:69 mutation specimen as a separate control.

## 4. Real implementation, interface and wrapper views

For V01–V11, every exported host and every valid sibling must compile/link/run
against the precise selected support view. Every denied view must first pass
all support compilations, then fail **host compilation** with OCaml exit 2 and
the named unbound value/module diagnostic at its disputed call. Syntax errors,
missing support CMIs or link failures are invalid. Freeze the raw diagnostic,
including source location. Run the sibling independently despite denial.
The expected disputed-host obligation set is empty for exported and exactly
the denied application for denied, with fresh validator acceptance of correct
rows. Inspect native-invalid denied host syntax honestly as a negative specimen.

Use a valid `actual : int` value returning 1 as the sibling wherever needed;
its runner prints exactly `1`. Exported compile-source calls print exactly `x`.
These table fragments describe complete support intent; all actual `.ml/.mli`
bytes and commands must be frozen before the red candidate is reviewed.

| ID | Required exact support/view correction |
| --- | --- |
| V01 | No `.mli` in either polarity. Exported `pkg.ml` has top-level `compile_source`; denied has it only inside a value RHS. Both have top-level `actual=1`. Denied `Pkg.compile_source` must be unbound; sibling `Pkg.actual` succeeds. This isolates implementation scope. |
| V02 | No `.mli`. Use the **same name Private**: exported `module Private = struct ... end`; denied `let hidden = let module Private = struct ... end in Private.compile_source`. Host calls `Pkg.Private.compile_source`; actual is public in both. Do not call an unrelated absent Public module. |
| V03 | Put the documentation attribute in **pkg.mli**, alongside `val actual : int`, replacing the exported `val compile_source` only. Keep the identical implementation providing both values. Denied signature is `[@@@ocaml.doc {|val compile_source : string -> string|}]` plus actual. |
| V04 | As V03, with the exact valid interface comment `(* "*) val compile_source : string -> string " *)` and actual. Do not move this lexical specimen into implementation. |
| V05 | Preserve authentic nested module-type sources/interfaces. Add top-level actual to each valid support pair if absent, as a new named fixture variant; retain original bytes too. Denied `Pkg.M.compile_source` is not exported by `module type T`. Execute actual sibling. |
| V06 | Identical implementation in both views: Nested contains compile_source and actual. Only `.mli` changes between exporting both and exporting only actual. Host disputed `Pkg.Nested.compile_source`; sibling `Pkg.Nested.actual`. |
| V07 | Identical valid implementation provides both values. Exported `.mli`: `include sig val compile_source : string -> string val actual : int end`; denied: `include sig val actual : int end`. This is a signature include, not `include struct`. |
| V08 | Preserve authentic implementation alias distinction. Supply the selected Actual/Public module with actual in both polarities, and matching signatures. Execute `Pkg.Public.actual` sibling; retain original valid alias bytes separately. |
| V09 | Wrapped library `(name pkg) (wrapped true) (modules Pkg Public Hidden)` with real `public.ml`, `hidden.ml`, explicit `pkg.ml`; **no pkg.mli**. Both support modules provide compile_source. Exported wrapper has `module Public = Public` and `module Hidden = Hidden`; denied wrapper only Public. Both modules remain selected. Disputed `Pkg.Hidden.compile_source`, sibling `Pkg.Public.compile_source` (stdout x). |
| V10 | Same selected modules and same explicit wrapper implementation exporting both. Only `pkg.mli` changes: export Public and Hidden versus only Public. Support declarations use `module Public : sig val compile_source : string -> string end` and corresponding Hidden. Disputed/sibling as V09. |
| V11 | Explicit wrapper's own `let compile_source x = x` and `let actual = 1`; exported interface lists both, denied lists only actual. Disputed `Pkg.compile_source`, sibling `Pkg.actual`. Never `Pkg.Pkg.compile_source`. |
| V12 | Use the source-backed/absent construction below. Do not retain P23's inconsistent empty implementation plus required actual as a valid refusal. |

For native V09/V10, compile Public and Hidden first in their directory, then
wrapper interface if present, wrapper implementation, host and separate runner.
Pass exact include paths and link compiled units in dependency order. Do not
run Dune-generated code or relabel an unwrapped one-unit library as this test.
Record/check all four real Dune declaration/root APIs for every V fixture.

V12 uses a complete native source-backed control: `public.ml` supplies
`let compile_source x = x` and `let actual = 1`; `pkg.ml` supplies
`module Public = Public` and `let compile_source = Public.compile_source`.
Dune selects `(modules Pkg Public)` in a wrapped pkg library. There is **no
pkg.mli**. Compile Public, Pkg, host `Pkg.compile_source "x"`, runner: all
must succeed and output x. On the absent side retain the identical Public
support and Dune declaration, but omit both pkg.ml and pkg.mli entirely and
provide no rule/generator. Compile Public and run `Public.actual` successfully
(first proving support is valid); attempt host compilation without any Pkg CMI
and retain the expected unbound-module Pkg refusal. Do not try compiling a
nonexistent pkg.ml or fabricate a wrapper/interface. Record Dune description's
actual result separately; a generated/available wrapper would contradict the
absence premise and require controller disposition before freeze.

V12's missing-wrapper host is an explicit absence/refusal, with its single
unestablished call obligation required. It makes no native-success or
same-missing-wrapper sibling claim. The available Public sibling and the full
source-backed paired control are required. A missing source is not itself a
semantic red; granting its unestablished member ownership would be the red.

## 5. Dune freeze condition and exact ownership fixtures

The controller-design disposition of the escalated D02 evidence is explicit:
under reviewed Dune 3.18.2, `(wrapped "false")` is **rejected syntax**. P24
must not retain the P23 accepted-unwrapped premise for that form. Keep it as a
declared native-refusal/fail-open-ownership negative, paired with accepted
`(wrapped false)`. This changes the erroneous pre-green premise, not a passing
production test. D04 quoted `(enabled_if "true")` was accepted and retains the
same active-owner requirement as literal true.

Retain the old exact Helper declarations/description results as provenance
controls, then create actual ownership fixtures with Public selected and a
host calling the appropriate Public member. Use real pinned file layout,
explicit host module selection, separate package directories, and complete
native support. All four declaration/root APIs plus real facts, inventory,
fresh checker decisions and validator are mandatory. Assert full expected
library identities, selected modules, available/public names and path-root
sets; key presence/set type is insufficient.

| ID/form | Reviewed Dune 3.18.2 describe outcome on exact P23 sources | P24 semantic requirement |
| --- | --- | --- |
| D01 template `(enabled_if (not (= prefix-%{profile} known)))` | exit 0 | Native source may run, but unauthenticated profile context leaves selected call open. One invocation's profile is not an ownership certificate. |
| D01 literal `(enabled_if (not (= prefix-dev known)))` | exit 0 | Active literal owner; selected wrapped `Pkg.Public.compile_source` has no obligation. |
| D02 quoted `(wrapped "false")` | exit 1; `S-expression of the form (<atom> ...) or <atom> expected` | Explicit Dune syntax refusal; cannot authenticate Public. Native Public support/host may compile independently, but disputed call stays open. |
| D02 literal `(wrapped false)` | exit 0 | Unwrapped `Public.compile_source`, exact selected owner, empty obligation set. |
| D03 auto `(wrapped auto)` | exit 1; `Unknown constructor auto` | Explicit wrapper refusal; no established wrapped ownership, disputed wrapped call stays open. |
| D03 literal `(wrapped true)` | exit 0 | Explicit source-backed wrapper, `Pkg.Public.compile_source`, owned/empty set. |
| D04 quoted `(enabled_if "true")` | exit 0 | Accepted active wrapped view; exact same ownership as literal true. |
| D04 literal `(enabled_if true)` | exit 0 | Accepted active wrapped view, empty set. |

Real description argv is `dune describe rules --root <fixture> --no-config
--cache=disabled -j 1`, with a **10-second** deadline, pinned `(lang dune 3.18)`,
recorded actual executable/version and relevant environment/profile. Preserve
full original D02 stderr (cabol_fake/dune line 1, characters 36–43), source and
CLI in the retained provenance control. Do not transfer that location to the
new Public source. Rerun each new concrete CLI before candidate freeze.
If D02/D04's expected acceptance/refusal differs, or any option is unsupported,
retain the full result, mark the affected leaves invalid/inconclusive and
return it to the controller before freezing; never silently change the premise.

Add D05/owned and D05/excluded using identical real Public implementation and
native host; only selected module set changes, with an independent Helper
available. Public owned gives empty obligations; excluded gives exactly the
Public call obligation despite native success. Keep module names disjoint
between library stanzas.

Add D06/internal and D06/public: one real declaration `(name pkg_internal)`
with `(public_name fixture_pkg.lib)` and valid package metadata, selected Public
and explicit source-backed wrapper. Change only the host library dependency
between those two names. Both must resolve the **same declaration identity**,
full selected/root table and wrapped member with empty obligations. Include
the required package stanza in dune-project; native description failure from
missing package metadata invalidates this pair. Freeze complete source bytes
and results, not merely equal final member suffixes.

## 6. Exact P22 anchors, mixed rows and validator controls

Recover the three exact source bundles from immutable P22 test commit
`a9fc712f92d174f3b2f4607d686f0cdcb4b5b364`,
`tests/test_r22_red_contract.py`. Record the Git blob/source hashes. Copy the
literal bytes into the new test; do not import/execute the P22 test module or
rewrite its host spacing/layout. Add IDs `P22/destructuring`, `P22/interface`,
`P22/literal`. Preserve the complete original support and Dune files. A new
runner outside the inventory may report existing host exports without changing
host bytes. Fresh observations are required; old review receipts alone do not
satisfy retained coverage.

- Destructuring expected set: `190:206`, `256:273`, `376:393`, `457:473`,
  `483:498`, `590:612`, `682:700`, `767:783`; `fn "argument"@805:818` is
  excluded because this fixture never applies it to an external actual.
  Reviewed P=C contains only `190:206`, `376:393`, `682:700`; validator `[]`.
  Native compile/link/run succeeds. Keep the five omissions visible separately.
- Interface expected set empty; reviewed P=C falsely contains `118:152` and
  `173:208`, correctly excludes nested export `228:269`; validator `[]`.
  Support/interface/explicit wrapper/native host all succeed. Retain README
  opaque empty-obligation control with its exact source.
- Literal expected set `154:181`; reviewed producer throws
  `ValueError: located expression has trailing bytes`; C empty, validator
  `not-run:no-producer-row`. Native host succeeds and separate native payload
  is ff. Keep that byte witness distinct from L03's actual evaluator tests.

Preserve the exact seven-row mixed fixture, all 18 distinct copied/open/
malformed mutations on its six non-host rows, unchanged direct anchor and all
five omitted/duplicate/wrong-host/wrong-span/hash mutations. Add actual native
compilation of `empty.mli`, and native compile/run for the direct anchor and
retained non-UTF-8 two-occurrence mutation control. Mutation records reference
the full genuine baseline, changed candidate and real checker facts. Check
unchanged complete sets before mutation; never treat removing nothing as a
negative. These successful validator controls cannot be removed or relaxed.

## 7. Focused run, exact-base classification and acceptance

The target must bound the inspector build itself (60 seconds) and the whole
focused run (900 seconds), not use an unbounded `build` prerequisite before
the timeout. Use serial `make -j 1`, subprocess Git/description limits of 10
seconds and native compile/link/run limits of 20 seconds each. Retain build,
each subprocess and suite elapsed times plus raw progress logs. This is timing
for bounded verification, not a performance optimization claim.

Freeze actual invocation along this shape, with a fresh absolute evidence
path and a retained combined log whose pipeline preserves Make's exit status:

```sh
PASCARD_R24_EVIDENCE_DIR=<fresh-absolute-directory> timeout 900s make -j 1 test-r24-red
```

No run is performed by this design work. The author must record every leaf on
the exact production base before immutable review: expected-correct outcome,
actual P/C/native/validator/byte result, and pass/intended semantic failure/
invalid/inconclusive classification per observation. No invented fresh outcome
for corrected bytes. Invalid positive fixtures, unsupported API calls, missing
IDs, receipt errors and unobserved assertions prevent acceptance; they are not
intended semantic failures. A timeout requires named serial completion with
explicit bounds and retained logs, not a reduced matrix.

Acceptance checklist:

- [ ] All P23 IDs mapped; authentic sources and passing controls preserved.
- [ ] Missing B/M distinctions, all V views/siblings, D05/D06 and exact P22
  anchors executed with independent occurrence oracles and native premises.
- [ ] Separate local/external source/evidence; corrected escapes oracle and
  both byte/parser seams observed independently, even after inventory failure.
- [ ] Valid V12 support and source-backed control; actual absent-wrapper
  refusal is distinct from setup failure or a claim of native success.
- [ ] D02 disposition explicit; D02/D04 exact fresh CLI outcomes settled before
  freeze; full real ownership observations replace vacuous Dune assertions.
- [ ] Full JSON manifest round-trips, all sources/stages/verdicts retained
  before cleanup/assertions, no silent missing/failed stage or reused polarity.
- [ ] Exact-base outcomes and per-stage timing/logs bound to immutable commits.
- [ ] Fresh independent Astra reviewer accepts the test-only commit before
  production work is authorized. This author/design pass supplies no acceptance.

## Appendix: complete reviewed P23 base outcomes

The following is the complete outcome section of rejection commit
`7a8cb71aea992ba9c5ac24c158f76c764858109b`, preserved verbatim as historical
source-specific evidence. P/C sets refer to the **old authored bytes**. They
must not be relabeled as outcomes of P24's corrected fixtures. The report's
commands and evidence hashes remain the provenance for these observations.
The authored focused run had 7 methods, 23 failures, 1 manifest-serialization
error in 152.696 seconds (unittest exit 1, Make exit 2, no outer timeout).
The serial review observation run retained 125 records/unique IDs across 95
fixtures, with the same 23 failures/1 error in 159.745 seconds. Its observer
exit 0 was a reporting exit, not a passing test. The four-literal supplemental
observation exited 0. Tools were Python 3.12.10, OCaml 5.3.0, Dune 3.18.2.
Those counts do not certify complete coverage or a valid receipt.

**Exact fresh base outcomes, including passing controls**

In the next tables, P is the actual producer dependency interval set and C
is the independently recomputed checker-required set. `[]` is an empty set,
not missing data. Intervals are half-open source-byte positions. Full calls,
IDs, sources/hashes, facts and diagnostics are retained in the review receipt
described below. These tables describe actual authored sources; they do not
endorse substituted sources as coverage of the missing work-order cases.

Every B host compiles, links and runs with exit 0. External/local stdout is
exactly `external:x`/`local:x`, except B05 which gives `yes`/`no`. Producer and
checker parser statuses are `OK`. Validator result is `[]` except B17/local
and B18/external. Each table row represents both independently run polarities.

| B row | P external | C external | P local | C local |
| --- | --- | --- | --- | --- |
| B01 | `[]` | `[]` | `[]` | `[]` |
| B02 | `[]` | `[]` | `[]` | `[]` |
| B03 | `171:184` | `171:184` | `[]` | `[]` |
| B04 | `[]` | `[]` | `[]` | `[]` |
| B05 | `[]` | `[]` | `[]` | `[]` |
| B06 | `[]` | `[]` | `[]` | `[]` |
| B07 | `[]` | `[]` | `[]` | `[]` |
| B08 | `[]` | `[]` | `[]` | `[]` |
| B09 | `70:75` | `70:75` | `[]` | `[]` |
| B10 | `[]` | `[]` | `[]` | `[]` |
| B11 | `68:73` | `68:73` | `[]` | `[]` |
| B12 | `[]` | `[]` | `[]` | `[]` |
| B13 | `[]` | `[]` | `[]` | `[]` |
| B14 | `[]` | `[]` | `[]` | `[]` |
| B15 | `168:181` | `168:181` | `[]` | `[]` |
| B16 | `178:191` | `178:191` | `[]` | `[]` |
| B17 | `219:232` | `219:232` | `[]` | `229:242` |
| B18 | `114:119,136:149` | `114:119` | `[]` | `[]` |

The eleven empty external sets B01/B02/B04/B05/B06/B07/B08/B10/B12/B13/B14
are real omissions under valid native sources. The validator accepts these
incorrect empty sets because its fresh reconstruction has the same defect.
B17/local shows a checker false obligation; its diagnostics are
`ownership obligation coverage differs from fresh facts` and
`unresolved ownership cannot claim measured closure`. B18/external's producer
correctly retains both `run x` and `c.compile "x"`; the checker retains only
`run x`. Validation reports coverage mismatch and `unknown ownership obligation`.

Every M host also compiles, links and runs with exit 0 and `OK` parser statuses.
All validators return `[]`. M04's labels intentionally have reversed output;
M07's two outputs are identical because of the substitution identified above.

| M row | P=C external | P=C local | Native external / local |
| --- | --- | --- | --- |
| M01 | `160:173` | `[]` | `external:x` / `local:x` |
| M02 | `105:120` | `95:110` | `external:x` / `local:x` |
| M03 | `134:157` | `124:147` | `external:x` / `local:x` |
| M04 | `[]` | `157:168` | `local:x` / `external:x` |
| M05 | `128:139` | `[]` | `external:x` / `local:x` |
| M06 | `153:164` | `[]` | `external:x` / `local:x` |
| M07 | `34:69` | `[]` | `x` / `x` |

M02/local and M03/local are authentic false obligations. M03 retains a real
local nested-module alias defect, although its final member is named `compile`
rather than the work order's retained `compile_source` spelling.

For L01/external, L01/local, L02/external and L02/local, authored inventory
raises `ValueError('located expression has trailing bytes')`; no row exists.
Both inspector invocations had returned `OK`. The authored test discards those
facts and does not run native or the explicit parsers. A separate review-only
reconstruction from the exact saved bytes compiled and executed all four:
external leaves print `external:x`, local leaves print `local:x`, all exits 0.
Fresh C is empty in all four, which is wrong for the two external leaves.
The independently located `c.compile "x"` interval is `136:149` for each
external source and `126:139` for each local source.
Both independent actual record-tree parsers raise the same trailing-bytes
exception in all four. Their validator status is `not-run:no-producer-row`.
This establishes authentic framing defects, while leaving the authored
observation contract rejected.

| L03 leaf | Native bytes | Producer evaluator bytes | Checker evaluator bytes | Authored expected bytes | P=C interval |
| --- | --- | --- | --- | --- | --- |
| control | `41` | `41` | `41` | `41` | `13:35` |
| decimal | `ff` | `c2ad` | `c2ad` | `ff` | `13:38` |
| utf8 | `c3a9` | `0139350e39` | `0139350e39` | `c3a9` | `13:36` |
| delimiters | `283b293a` | `283b293a` | `283b293a` | `283b293a` | `13:38` |
| escapes | `000a225cff` | `000a225cc2ad` | `000a225cc2ad` | **`000a1c5cff`** | `13:54` |

All five byte-native builds/runs exit 0; all validators return `[]`.
Control and delimiters pass. Decimal and UTF-8 are authentic byte decoder
reds. Escapes contains both the authentic final-byte decoding defect and the
wrong test golden. For L04 the independent byte positions are `59:64` and
`73:78`; P and C contain both and the validator returns `[]`. Both authored
labels share that same external source and native `external:x` result.

Every V/exported support and host compiles/links/runs successfully, prints
`x`, and has P=C=`[]`. For V01–V11/denied, support interfaces and implementations
compile successfully, then host compilation exits 2 for the diagnostic below.
V12/denied exits 2 earlier at support implementation compilation. Every V
validator returns `[]`, including V05's incorrect empty set.

| V denied leaf | P=C intervals | Native result |
| --- | --- | --- |
| V01 | `13:35` | Unbound value `Pkg.compile_source` |
| V02 | `13:42` | Unbound module `Pkg.Public` |
| V03 | `13:35` | Unbound value `Pkg.compile_source` |
| V04 | `13:35` | Unbound value `Pkg.compile_source` |
| V05 | `[]` | Unbound value `Pkg.M.compile_source`; authentic omitted `13:37` obligation |
| V06 | `13:42` | Unbound value `Pkg.Nested.compile_source` |
| V07 | `13:35` | Unbound value `Pkg.compile_source` |
| V08 | `13:42` | Unbound value `Pkg.Public.compile_source` |
| V09 | `13:27` | Unbound value `Pkg.hidden` |
| V10 | `13:27` | Unbound value `Pkg.hidden` |
| V11 | `13:35` | Unbound value `Pkg.compile_source` |
| V12 | `13:35` | Support error: `The value "actual" is required but not provided`; not the required refusal |

All eight D labels pass the authored assertions. Each producer declaration
is `dune:cabol_fake/dune:library:0`, `name=cabol_fake`, `public_name=None`,
`modules_declared=True`, `available=True`. The producer is unwrapped only for
D02. The complete roots on this base are:

| D leaf | Dune describe exit | Producer host roots | Checker host roots |
| --- | --- | --- | --- |
| D01/template | 0 | `Cabol_fake.Helper.marker` | `[]` |
| D01/literal | 0 | `Cabol_fake.Helper.marker` | `Cabol_fake.Helper.marker` |
| D02/template | 1, quoted atom rejected | `Helper.marker` | `[]` |
| D02/literal | 0 | `Helper.marker` | `Helper.marker` |
| D03/template | 1, `Unknown constructor auto` | `Cabol_fake.Helper.marker` | `[]` |
| D03/literal | 0 | `Cabol_fake.Helper.marker` | `Cabol_fake.Helper.marker` |
| D04/template | 0 | `Cabol_fake.Helper.marker` | `[]` |
| D04/literal | 0 | `Cabol_fake.Helper.marker` | `Cabol_fake.Helper.marker` |

No D native host, producer inventory, fresh inspector/checker-required set or
ownership-validator result exists in the authored run. The table describes
root disagreement and native description only.

**Mixed rows, validator mutations and omitted retained anchors**

The complete genuine mixed inventory has exactly the required seven paths.
`host.ml` is open with one dependency; `notes.md`, `dune`, `grammar.mly`,
`lexer.mll`, `example.pascard` and `empty.mli` are measured with zero
dependencies. Fresh validation of the complete rows returns `[]`. The real
host compiles/runs and prints `external:x`. The empty interface is inspected
but never natively compiled. The five opaque files are not claimed executable.

All eighteen distinct negative mutations reach the real validator and reject:
for **each** of `notes.md`, `dune`, `grammar.mly`, `lexer.mll`,
`example.pascard`, `empty.mli`, `/copied` produces a coverage diagnostic,
`/open` produces `resolved ownership must be measured`, and `/malformed`
produces coverage and unknown-obligation diagnostics. Copied dependencies on
the shorter `dune`, `lexer.mll`, `example.pascard`, `empty.mli` also produce
an invalid-span diagnostic. These are actual fresh candidate mutations, not
substitute source facts. All eighteen assertions pass.

The direct alias anchor has a real dependency and accepts unchanged rows.
Its five distinct mutations all reject with the intended validator diagnostics:

| Anchor label | Actual diagnostic after `host.ml:` |
| --- | --- |
| unchanged | `[]` |
| omitted | `ownership obligation coverage differs from fresh facts` |
| duplicated | `duplicate ownership obligation` |
| wrong-host | `ownership obligation content differs from fresh facts` |
| wrong-span | `ownership obligation content differs from fresh facts`; `ownership obligation span is invalid` |
| changed-hash | `ownership obligation content differs from fresh facts` |

The separate `L04/omitted-occurrence` fixture really has two baseline
dependencies at `50:55` and `64:69`; the mutated row retains only `50:55`, and
validation rejects with coverage mismatch. It is not a no-op on this base.
The authored mutation assertions nevertheless lack the required unchanged
two-occurrence guard, UTF-8 source binding and native witness. Neither this
fixture nor the separate direct anchor is natively executed in the test.

The three named immutable P22 anchors are not in P23's registry or sources:
the exact destructuring host, interface host and literal host are all absent.
Their previously reviewed intervals and outcomes therefore have **no fresh
P23 retained observation**. Nearby B/M/V/L cases do not preserve their exact
fixture bytes. No stale P22 receipt is counted as current P23 execution.

**REJECT — P23 has authentic base defects, but the immutable test-only
candidate does not satisfy its exact work order. Production ACLs stay closed.**

The focused run reaches all 125 registered labels once. That is not complete
coverage: some labels reuse another polarity's result, some stop before native
or independent observations, and several required sources are replaced or
absent. The acceptance evidence option fails to serialize its manifest.
One byte golden is wrong. The work order's mandatory D02 native-support
escalation is also triggered and was not handled before the candidate froze.

**Authority, identity and scope**

This fresh independent Astra review uses
`lode/language-family/locked-surface-migration-2026-09-14/WO-PASCARD-P23-RED-DESIGN-2026-09-18.md`
(SHA-256 `6fe114291f6e28860dc2af2daae5883d36b7c49ba7b9c8918655cf53b1e607d0`),
including its P22 retained-anchor requirements. The prior P22 review supplies
provenance only; the P23 results below were executed anew. Applicable controller
instructions and current state were read. No additional `CONTEXT.md` was found
on the reviewed paths. The reviewer did not author the P23 design or candidate.

| Item | Immutable identity |
| --- | --- |
| Candidate | `7d4517c4f2a0bcd70da16e87453f511129513c8b` |
| Exact parent/base | `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f` |
| Candidate tree | `61886a3a26c6a2d094850ec1e85478569e9ca3ec` |
| Candidate worktree | `/tmp/cabol-pascard-stage0-r23-luna` |
| Test SHA-256 | `384f1f6cba5bc57395b8418b9e76e9a9de0aa425b530acd4fe955a6d030a25e4` |

The diff changes only `Makefile` and adds `tests/test_r23_red_contract.py`:
668 insertions and one deletion. The author ACL is respected. No P22 test is
imported or modified. `git diff --check BASE CANDIDATE` and
`git diff --exit-code BASE CANDIDATE -- src` both exit 0, with BASE/CANDIDATE
equal to the hashes above. The candidate is clean before and after review.
The inspector was rebuilt from these unchanged production sources:

| File | SHA-256 |
| --- | --- |
| `src/census.py` | `2d13b6a023a319b723f9c9dcf1956ada26e1e406980cde584e6046826ba27323` |
| `src/check.py` | `7558731ff55bf7ee663e15f04332211fefed24b6241342611acfa0e6548ac67d` |
| `src/ocaml_inventory.ml` | `fc11d2e91635c598d7f9cc32eb93fd13b30922a377cf71023ebd7bbe6dbda90c` |
| `src/source_replay.py` | `5b3928012cf96de17dc4f500afd5f9e3463b12c8780a26484e0fab127f8dc5a5` |
| `src/checker_eval.py` | `a121967368f529beccd242575340ffe83bb9fd83c6f933c40e167ebee90e61b9` |

**P1 — The required receipt is not emitted, and observations are not independent
under failure.**

At test lines 248–268, `tearDownClass` passes real Dune root sets to
`json.dumps`. With the required fresh `PASCARD_R23_EVIDENCE_DIR`, it raises
`TypeError: Object of type set is not JSON serializable`. No manifest is
written. Registry validation also precedes the write, so a future missing
leaf would prevent preservation of completed leaves. `_record` only stores
data in memory; scratch fixtures are deleted before serialization.

Even with serialization fixed, the receipt is incomplete. Most records say
`source_git="HEAD"`, support `.ml`/`.mli`, runner, Dune and project bytes are
not retained, and tool identities/deadlines are absent. `_native` lines 86–126
records a single proposed argv that is never executed for the interface
fixtures; the actual three compile/link steps and successful support streams
are discarded. A denied result accepts any compilation failure. Records do
not persist the subsequent per-observation assertion verdicts.

The helper's obligation subtest, lines 336–339, asserts checker count first.
If that fails, producer count and validator assertions are skipped. Literal
records are worse: `source_inventory` at line 392 throws before either direct
tree parser, native execution or validation. The handler saves only the source
and exception, discarding the already obtained facts. There is no explicit
`not-run:no-producer-row` validator result. Later L03 assertions also stop at
the first evaluator mismatch, hiding the checker assertion and native-byte
comparison. A missing API or setup error in several methods aborts their
remaining leaves instead of retaining independent outcomes.

The focused target bounds Python after the `build` prerequisite, so the
inspector build itself has no target-owned deadline. `_describe_dune` uses
20 seconds instead of the required 10, and some Git identity calls have no
timeout. Review supplied an outer wall-clock bound; that does not repair the
authored driver.

**P1 — Exact occurrence oracles and several binding/module controls are absent.**

At lines 300–343 the oracle is a count, plus producer/checker agreement on call
rows. No expected `(path, source_sha256, start, end)` set is assembled before
inspection, and dependency content is not compared with an independent expected
set. Equal counts can accept the wrong application. Agreement between the two
reconstructions does not establish correctness. All B/M rows share this gap.

Specific substitutions defeat requested distinctions:

- **B03:** line 157 selects `c.compile`; it never destructures a record pattern.
  It duplicates the projection family instead of testing the requested binder.
- **B12–B14:** actual outer and body applications are not enumerated in the
  oracle. For B12/external the native host contains `fn x@18:22` and
  `invoke Cabol_fake.Pascard.compile_source "x"@36:80`; both sets are empty.
  The obligation belongs to the actual-bearing outer application, without
  inventing a resolved identity for the parameter-body call. A count cannot
  enforce that distinction. B14 has analogous body/outer calls at `66:77`
  and `91:128`.
- **B14/local:** `_b_source` changes the outer `compile` to the local function
  as well as changing the actual. The required test retains outer E while
  passing L. The purported local control does not expose leakage from outer E.
- **M01:** lines 362–364 substitute the same value into OUTER and INNER. Neither
  polarity has the required opposing outer/inner origins.
- **M02:** there is no competing `P.compile`, only `P.Q.compile`. The required
  intermediate-module identity pair is not present.
- **M07:** both sources start with `let compile x = x`, and both runners return
  `x`. The external-labeled obligation is the unused new function body's
  direct external call at `34:69`. `run "x"@101:108` remains local. This is
  not the required outer-E/new-local versus outer-local/new-E nonrecursive
  pair. The required external result through `run` is absent.

B09's direct-array control, B11's valid lazy binder, B13's locally defined
`fst`, B15/B16 projections, B17's update and B18's captured field-lambda
are real sources. B18 retains the desired producer/checker disagreement.
Those useful controls do not cover the substitutions above.

**P1 — Literal and byte assertions omit required seams and contain a wrong
golden.**

The four L01/L02 labels cover `(` and `)` with two origins, but no quoted
`field(...;span(...))` payload pair exists. Even if inventory stopped throwing,
lines 395–410 would parse the checker call's `application_expression` twice,
then assert an application containing `c.compile`. They do not parse each
reconstruction's actual record tree or assert the record's literal and selected
field. On the exact base neither direct parser nor the native runner is reached.

The L03 hosts do reach both real byte-returning APIs on this base. Review
recording confirms that each API enters its actual `_tree_parse`. However,
both are fed the first checker call's tree/arguments, without an independent
pre-registered interval or the producer's own result. The test has no transparent
entry recorder to prevent fallback, no native-output byte comparison, and no
assertion of the one required ownership occurrence or validator result.

At line 425 the expected escaped payload is `000a1c5cff`. Native OCaml
`"\000\010\034\092\255"` actually writes **`000a225cff`**: decimal `034`
is byte `22`, not `1c`. The work order also specifies `000a225cff`. Fixing the
real decimal decoding defect would still fail this wrong golden. A green
implementation must not be made to emit the authored wrong byte.

L04/external genuinely has two equal-spelling calls after UTF-8. The test
checks only two different returned spans. It computes no independent expected
positions, source hash, lengths or identities. At lines 469–472, **L04/local
reuses the identical external facts, rows and native result, and asserts two
dependencies**. The same fixture prints `external:x` for both labels. There
is no local source or zero-obligation local result. The omission mutation
uses a different source without the UTF-8 comment and does not assert that
its unmodified baseline contains exactly the intended two occurrences.

**P1 — Interface, wrapper and source-free cases are replaced or underproved.**

All V rows use `(wrapped false) (modules Pkg)` with `pkg/pkg.ml` and
`pkg/pkg.mli`. The real producer/checker and four Dune declaration/root APIs
are called, but the required views differ from these sources:

| Row | Difference from the exact work order |
| --- | --- |
| V01 | Denied implementation has the local RHS binder, but an explicit `val actual` interface also hides it. Implementation-only scope is not isolated. |
| V02 | Public versus RHS-local module is present, but the denied use is `Pkg.Public`, not the locally declared `Private`; the explicit interface independently excludes it. |
| V03 | The documentation attribute is in `.ml`; denied `.mli` is simply `val actual : int`. The required interface lexical-scope case is absent. |
| V04 | The quoted-comment specimen is in `.ml`; denied `.mli` again contains only `val actual`. The required interface comment case is absent. |
| V05 | The nested module-type distinction is real and compiler-valid support. Its denied call exposes an authentic missing obligation. No native valid sibling in that denied view is provided. |
| V06 | The denied implementation removes `Nested.compile_source` as well as restricting the interface. It does not test restriction of the same implementation export. |
| V07 | Uses implementation `include struct`; `.mli` contains a direct `val`. The required `include sig` interface export pair is absent. |
| V08 | Implementation alias and selected interfaces are real; native support and host outcomes are valid. No valid sibling is executed in the denied view. |
| V09 | No selected Public/Hidden modules or explicit wrapper re-export. The single unwrapped Pkg defines values; it is not the required wrapper implementation test. |
| V10 | Same single-module sources as V09; no wrapper exposing/hiding Hidden while retaining Public. |
| V11 | `Pkg.compile_source` is correctly spelled without `Pkg.Pkg`. Denied view lacks an executed valid sibling; much of this fixture duplicates V09/V10. |
| V12 | The denied fixture contains an empty `pkg/pkg.ml` and an interface requiring `actual`. Support compilation fails because `actual` is not provided. This is neither missing source nor an authenticated source-free wrapper refusal. |

None of the twelve denied views compiles/runs a valid sibling through that
same view. For V01–V11, review receipts do establish successful support
compilation followed by the intended unbound host diagnostic. The authored
assertions do not check that distinction. V12 is an actual support/setup
failure accepted by the test, before host compilation.

**P1 — Dune methods pass without exercising ownership, and D02 violates the
explicit freeze condition.**

Lines 550–581 retain actual producer/checker declaration/root tables. They
never call `ocaml_facts`, `_checker_facts`, `source_inventory`, the ownership
validator or native OCaml compilation. Assertions check only that dictionary
keys exist and the checker root value is a set. All hosts call
`Cabol_fake.Pascard.compile_source`, while every selected library contains
only `Helper.marker`. Consequently the variants cannot prove the requested
selected Public member even if those missing observation calls are added.

The `/owned` versus `/excluded` module-set pair and internal/public dependency
identity pair are absent from both the registry and sources. Complete tables
are returned but never checked against independently specified declarations,
selected modules or full root sets. Dune versions/project/environment are not
bound in the authored receipt.

The actual D02/template command returns exit 1 under Dune 3.18.2:

```text
File "cabol_fake/dune", line 1, characters 36-43:
1 | (library (name cabol_fake) (wrapped "false") (modules Helper))
                                        ^^^^^^^
Error: S-expression of the form (<atom> ...) or <atom> expected
```

The work order says to return this diagnostic to the controller **before
freezing** a presumed-accepted D02/D04 contract. Instead, D02's test reports
success. This needs an explicit controller disposition in a revised design;
it must not be silently converted to native-success evidence.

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

**Commands, outcomes and retained review evidence**

The existing Nix environment provided Python 3.12.10, OCaml 5.3.0 and
Dune 3.18.2. No package install, product build, accumulated `make test`,
heavy qualification gate or push was run. All executions were serial.
Commands below ran in `/tmp/cabol-pascard-stage0-r23-luna`.

```sh
PASCARD_R23_EVIDENCE_DIR=/Users/angerman/Projects/zw3rk/cabol/SCRATCH/pascard-stage0-r23-red-astra-2026-09-18/authored timeout 240s make -j 1 test-r23-red
```

The target rebuilt `_build/ocaml_inventory` with
`ocamlfind ocamlopt -package compiler-libs.common -linkpkg -o
_build/ocaml_inventory src/ocaml_inventory.ml`, then ran
`timeout 900 python3 -B -m unittest tests.test_r23_red_contract -v`.
Result: **7 methods, 23 failures, 1 error, 152.696 seconds**, unittest exit 1,
Make exit 2; the outer timeout did not fire. There were thirteen B obligation
failures, one V failure, four literal-inventory failures, three L03 failures,
two M failures, and the manifest-serialization error.

The following second, serial run preserved observations that the authored
manifest discarded:

```sh
PASCARD_R23_EVIDENCE_DIR=/Users/angerman/Projects/zw3rk/cabol/SCRATCH/pascard-stage0-r23-red-astra-2026-09-18/observed-authored timeout 240s python3 -B /Users/angerman/Projects/zw3rk/cabol/SCRATCH/pascard-stage0-r23-red-astra-2026-09-18/observe.py
```

The review-only wrappers recorded original fixture bytes/pins, actual
subprocess argv/cwd/deadlines/exits/streams, inspector and production returns,
parser entry and record data, returning the original results unchanged.
The checker-required observations were recomputed from fresh checker facts
and each fixture's bytes. There were **125 labels, 125 records, 125 unique
IDs**, across 95 scratch fixtures; the L04 local label is still reused evidence.
The suite again had **23 failures and 1 error**, in **159.745 seconds**.
The observer exits 0 to report results; this is not a passing test result.
It makes no repair to the candidate's missing manifest or assertions.

```sh
timeout 45s python3 -B /Users/angerman/Projects/zw3rk/cabol/SCRATCH/pascard-stage0-r23-red-astra-2026-09-18/literal_observe.py
```

This final light command exits 0. It reconstructs only the four exact retained
L01/L02 sources and independently records native execution, both real facts,
fresh checker-required sets, inventory exceptions, and each actual record-tree
parser. It supplies the review observations above, not new authored coverage.

Raw review evidence is retained under
`SCRATCH/pascard-stage0-r23-red-astra-2026-09-18/` in the controller checkout.
Only this report is committed. The report contains the decision and exact
outcomes so it does not depend on an ephemeral path for its conclusions.

| Retained file | SHA-256 |
| --- | --- |
| `authored.log` | `9e2537ecc8b32a7cbc9ab462c3d026b25b41da2dc917d04563b9675220e9d8b9` |
| `observe.py` | `2dfd71f84a5d8425830bbefc184e58bf9413cc21701bf3dbb9b353653650680f` |
| `observed.log` | `0c204f8203f4d94357ebc2bf0bac7ee7da59811c24d487612f1f845ad8af795d` |
| `observed/results.json` | `f3b0a59a4baecfdab9d993639eafaddd4bd41d869ddc61c56885c190cbb9471f` |
| `observed/events.jsonl` | `9c27816f5bc657a2881be2ea26d9c67d3f509a38402f2342b14e09125a33fe90` |
| `literal_observe.py` | `92f39652adfaa798c177c2004803e0501f916bd4f50cfefb3e156f682f08255f` |
| `literal-observations.json` | `95bc74dffda9a3ad8c5eef6797d9627773f2efdda8a656aa02ed9a6789b77216` |

Before production work can begin, revise the test-only candidate to the exact
matrix, correct the escaped-byte golden, resolve the D02 native refusal with
the controller, make every independent observation survive other failures,
and retain a complete serializable receipt for a new immutable review.
No production change or expectation change after green is authorized here.

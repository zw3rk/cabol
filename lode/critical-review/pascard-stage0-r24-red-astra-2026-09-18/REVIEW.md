# PasCard P24 red contract — REJECT

Candidate: `3b59a0b1b99ba264ef049884c25df4b71814e564` in
`/tmp/cabol-pascard-stage0-r24-luna`.
Production base: `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f`.
Authority: `WO-PASCARD-P24-RED-DESIGN-2026-09-18.md`, including its retained
P23 requirements. This is a fresh independent review of the test-only commit.

**REJECT.** The candidate does not implement the frozen observation contract.
It contains wrong expectations, invalid or substituted native specimens,
placeholder controls, missing siblings and incomplete assertion/evidence
boundaries. A red test must fail for the intended semantic defect. Setup
failures, wrong oracles and missing observations do not meet that requirement.
No production ACL, expectation change after green, heavy gate or push is
authorized by this review.

The candidate is one commit directly above the required base. Its tracked diff
is confined to `Makefile` and new `tests/test_r24_red_contract.py`; the author
worktree was clean on entry. The five production files used below are byte
identical to the base. No P22/P23 module is imported by the candidate.
The focused target correctly bounds the inspector build at 60 seconds and
the suite at 900 seconds, with serial Make. These are useful retained changes.

## Blocking findings

### P1 — The observer does not assert the independent contract

At test lines 349–468, real producer facts, independent checker facts,
inventory and validator APIs are invoked with their existing signatures.
Native commands and fixture pins are also real. That does not make the
assertions complete:

- Lines 445–456 assert only native `ok`, stdout and the **count** of checker
  required calls. There is no producer obligation assertion, validator
  acceptance assertion, exact complete application oracle, byte interval/hash
  assertion or full dependency metadata assertion. Expected calls are not
  registered before inspection. A wrong producer set or validator diagnostic
  can coexist with a recorded `passed` leaf.
- `_required_external_call` runs on fresh checker facts and source bytes,
  which is correct. Only true calls are retained; the per-call decisions are
  not recorded. Its comprehension has no independent exception boundary.
  Missing checker facts become the local empty `required` list, so a
  zero-count control can pass without an observation.
- Inventory exceptions retain the producer/checker dictionaries, but the
  validator field is then omitted. The required explicit
  `not-run:no-producer-row` is absent.
- Parser results, Dune description exits, declarations and roots are stored
  without assertions. Checker index and roots share one exception boundary.
  Returning a timeout/error result dictionary still emits a `passed` Dune
  stage event. The final status ignores inventory, parser, validator and Dune
  failures. The two evaluator assertions share a boundary, so a first failure
  suppresses the second assertion.
- Mixed, direct-anchor and omission controls use separate observation paths
  with weaker records. Direct-anchor baseline acceptance, native execution,
  complete baseline identities and mutation-to-baseline references are not
  asserted or retained as required. Mixed opaque rows are labeled `passed`
  without asserting their complete empty-obligation/measured rows. Empty
  interface native compilation is invoked but its exit is not asserted.

The mixed fixture also changes three immutable source specimens: `notes.md`
loses its `field(compile;span(...))` payload, `grammar.mly` loses the same
structural-looking payload in its comment, and `lexer.mll` is shortened.
The work order requires the exact seven-row fixture. Passing mutations on
these substituted bytes do not retain the original opaque-input controls.

These are harness contract defects independent of how many unittest failures
the base produces. They permit both false green and misleading red results.

### P1 — 140 labels do not supply the required registry and retained fixtures

`registry()` produces **140 unique IDs**. All **125 P23 IDs** are present as
keys, but `mapping()` simply iterates the P24 registry and assigns either
`retained-authentic` or `corrected-or-added`. It does not map each old ID to
specific preserved/corrected bytes or explain rejected old specimens. It also
labels the 15 new IDs as if they belonged to the P23 audit mapping.

The added labels are precisely:

```text
B03/projection-control
B14/old-actual-local-control
D05/excluded
D05/owned
D06/excluded
D06/owned
L04/old-nonutf8-omission-control
L05/external
L05/local
M01/old-same-origin-control
M02/old-no-competing-p-control
M07/old-x-x-control
P22/destructuring
P22/interface
P22/literal
```

There are **no denied-view valid-sibling IDs**. D06 lacks the required
`internal`/`public` identities. The six old-control labels are placeholder
`_record` calls, not native/producer/checker/validator fixtures. B03 records
the text `old two-field projection specimen`; the old non-UTF-8 omission
control contains only the `let f` declaration, with neither application.
Old paired polarities, M03's genuine module alias and `.compile` control,
authentic V05/V08 controls, and old Dune provenance controls are not retained
as separate complete fixtures.

The byte comparison against the immutable P23 test confirms authentic B
sources except the explicitly corrected B03 pair and B14/local. B12, B13,
the direct array, valid lazy binder, record update and captured lambda bytes
are retained. B03's binder and B14's outer external binding correction are
present. Those improvements are undermined by these exact oracle/source
regressions:

| Family | Candidate defect |
| --- | --- |
| B05 | Lines 191–194 return expected count **0 for both polarities**. The external guard requires one obligation. This accepts the known external omission. |
| B18 | Lines 203–206 give every external case count 1. The captured external lambda requires both `run x` and `c.compile "x"`, namely two occurrences. |
| M03 | `module Alias = struct ... end` replaces `module Local ...; module Alias = Local`. Naming a module Alias does not test a module alias. The authentic `.compile` pair is gone. |
| M04 | Sources retain the deliberate reversed origin, but line 233 expects ordinary external/local stdout. The work order explicitly preserves `local:x` / `external:x` for these old labels. |
| M07/local | Keeps `let compile x = x and run = compile`. The required inner binding is `let compile = E and run = compile`; the specified competing external value is absent. |

M01 has the corrected competing outer/inner origins. M02 has the competing P
value and nested Q; its semicolon is compiler-valid and both native polarities
succeed. It is not classified as a syntax/setup failure.

### P1 — V01–V11 do not test the disputed denied calls and valid siblings

At line 590, an exported host calls `disputed`, while a denied host calls
**`sibling`**, always followed by `"x"`. A `Pkg.actual : int` value thus becomes
`Pkg.actual "x"`. This is a type error, not the required unbound disputed
member diagnostic. No separate sibling program prints `1`, and no disputed
denied host is inventoried for these views.

`_native` at lines 117–146 treats any `.ml` compilation or link failure as
success when `expect_success=False`, including missing support modules,
syntax/type errors, timeout and tool failure. It does not require successful
support builds, host exit 2 or the named diagnostic. All `.ml` compilations
share `support-or-host-compile`, so even the stage name does not enforce the
boundary. These invalid negatives can be marked `passed`.

| Family | Additional source/support violation |
| --- | --- |
| V01 | Exported and denied implementations both define top-level `compile_source`. The required value-RHS-only denied implementation is absent. |
| V02 | The Private implementation distinction is present, but denied host invokes integer sibling `Pkg.actual "x"`. |
| V03/V04 | Interface attribute/comment bytes and identical implementation are present, but the denied disputed call and successful sibling are absent. |
| V05 | Replaces the authentic nested module-type fixture with ordinary `module M` signatures; the module-type ownership defect is no longer tested. |
| V06 | Removes `Nested.compile_source` from implementation as well as signature. The required same-implementation interface restriction is absent. |
| V07 | The actual `include sig` pair is present, but denial/sibling evidence is invalid. |
| V08 | Preserves the Actual/Public alias distinction, adding actual to exported support as permitted. The original byte controls are not separately retained, and the denied host incorrectly applies the integer sibling. |
| V09 | Real Public/Hidden sources and explicit wrapper are declared, but native file list omits both support modules before compiling Pkg. |
| V10 | Has the same missing native support; native file list also skips the created pkg.mli because local variable `mli` is empty. Denied wrapper implementation removes Hidden too, instead of changing only its interface. |
| V11 | Correct `Pkg.compile_source` spelling; denied host is still the invalid integer-sibling application. |

V12 improves the prior invalid support: Public supplies both values, the
source-backed Pkg supplies the alias, and the absent side genuinely omits
Pkg sources. It still omits the required independent `Public.actual` native
sibling, explicit missing-file records, exact refused-host diagnostic
assertion, and assertions/disposition of the actual Dune description.

### P1 — Literal framing and byte evidence remain underproved

All six L01/L02/L05 source polarities are distinct native fixtures; the
structural-looking quoted string pair is present. Yet lines 395–409 parse
**call application trees**, never the actual record value tree. There is no
assertion of record field names, selected function variable or literal payload.
The required record parser defect can therefore be entirely bypassed by this
observation loop.

The five L03 source literals and the corrected escapes oracle
**`000a225cff`** are present. That correction is valid and must be preserved.
Lines 410–421 still feed **both evaluators the checker's** real tree and
arguments; the producer's own result is unused. There is no transparent
restored parser-entry recorder. Line 517 expects **zero** ownership
occurrences for `String.concat`, contrary to the required one unresolved
occurrence. Neither returned payload has an independent continuing assertion
against the native payload. No intervals are registered before observations.

L04/local now has its own source, facts and native execution; it is not
relabeled external evidence. Its external source retains the UTF-8 bytes.
The omission mutation nevertheless checks only a baseline count of two and
nonempty diagnostics. It does not assert the exact unmodified occurrence set
or baseline validator acceptance, and its record lacks the complete baseline
sources, facts and native witness.

### P1 — Dune outcomes are not frozen ownership controls; P22 bundles differ

D01–D04 still call `Cabol_fake.Pascard.compile_source` while their sole
declared library selects **Helper**. They do not create the required selected
Public ownership fixtures. Consequently several expected zero sets contradict
the deliberate unresolved external context. D02 has no refusal assertion;
D04 has no acceptance assertion. All four real Dune table/root APIs are
called, but none is compared with an independent full expected table. Real
CLI timeout or refusal cannot be inferred from the generic stage's `passed`
label.

D05 introduces real Public and a module-set pair, but has no complete root or
identity assertions. D06 changes the dependency between internal/public names
and supplies a package stanza. It retains a Pkg wrapper despite library name
`pkg_internal`, and it checks only checker count zero. This does not prove the
same declaration identity, valid native Dune configuration or full root sets.
Every root test stanza also omits the required explicit `(modules Host)`.

The three P22 **host bytes** match the immutable source exactly:

| Host | SHA-256 |
| --- | --- |
| Destructuring | `e8e1ea09ad6e50926ae96f7fa1143d5282923368755935804c5527eed5b0a2b6` |
| Interface | `947d60e15e1fe05da50a4e8b10b0ed34412e918250863b0a68a99cab30102c33` |
| Literal | `bec610a9329b2fe0c84c55c7ca36ec1f88f8625fc9665fa99f441c28d68fcdb1` |

Their **complete bundles do not match**. `_common` moves Helper and its Dune
library into a separate directory and rewrites the root declarations. All
three get an external implementation returning ff, including the two whose
original external function returned `external:` plus its argument. Interface
support changes the exact `.mli` layout and implementation function binding,
and loses the original pkg library and host pkg dependency entirely. The
original README opaque control is absent. Snippet sets are converted only to
counts, so the eight expected destructuring intervals, excluded parameter
application, interface empty set and literal interval are not asserted.

### P1 — The JSON encoder is improved, but the receipt is not complete/durable

The recursive bytes/tuple/set encoder preserves tagged bytes with base64,
length and SHA-256, and sorts encoded set members. It does not use
`default=str`. The initial manifest is written and later replaced atomically.
Those changes fix the prior direct set serialization error, but not the
required receipt protocol:

- Initially `records=[]`; pending leaf records and complete sources are not
  persisted. `_fixture` runs before the record/exception boundary. During
  observations the current record exists only in memory; events persist only
  status/time, not that record's obtained facts or source bytes. A termination
  can leave stage labels but lose the entire current fixture's evidence.
- Native support/host/link/run are only saved together after all native work;
  fixture Git command results are discarded. Production subprocess argv,
  raw inspector streams, deadlines, exits and timing are not observed.
- Production hashes, inspector binary/source identities, actual tool paths
  and versions, full-run start/end/elapsed, missing-file declarations,
  independent complete expected calls/dependencies and per-assertion
  expected/observed/verdict records are missing.
- `json.loads` only parses the written file. No recursive decoded hash/source
  equality or complete ID/stage round-trip assertion follows it. Exceptions
  in several APIs are reduced to repr, without a raw traceback.
- Finalization still relies on `tearDownClass`. It writes only records that
  happened to finish, before checking missing IDs; it does not materialize
  unfinished records or reject duplicate IDs. There is no resumable named
  leaf subset mechanism or append-only per-stage evidence stream.

The default-off evidence flag and current complete records are useful. They
must not be represented as the complete durable manifest required by P24.

## Verification and exact-base observations


The review ran the focused target in the existing Nix environment, with Python
3.12.10, OCaml 5.3.0 and Dune 3.18.2. The exact shell invocation, in the author
worktree, was:

```sh
mkdir -p /tmp/pascard-stage0-r24-red-astra-2026-09-18-review
set -o pipefail
PASCARD_R24_EVIDENCE_DIR=/tmp/pascard-stage0-r24-red-astra-2026-09-18-review/authored timeout 900s make -j 1 test-r24-red 2>&1 | tee /tmp/pascard-stage0-r24-red-astra-2026-09-18-review/authored.log
```

The inspector build returned 0. The target then ran
`timeout 900s python3 -B -m unittest tests.test_r24_red_contract -v`.
Result: **6 methods, 53 failures, zero unittest errors, 559.468 seconds**;
unittest exit 1, Make/pipeline exit 2. Neither outer nor inner timeout fired.
There was no native or Dune subprocess timeout in the retained records.
No accumulated test suite, Dune build, product replay, heavy qualification or
push was run. Native compilation was confined to the small fixture programs.
The author's earlier 120-second exploratory timeout remains inconclusive;
these are separate fresh review observations, not a reinterpretation of it.

The final JSON has **140 records, 140 unique IDs, no missing registered ID,
613 stage events, 103 native records and 104 each producer/checker records**.
It labels 58 records `passed`, 50 `semantic-failure`, six `retained-control`,
24 `semantic-negative`, and leaves two without a status. These authored
classifications are not endorsed by this review. Six controls have no real
observations, and registered denied siblings are still absent.

A separate read-only recursive audit of the final JSON verified all **1,976
encoded byte blocks**, **138 encoded sets**, **824 encoded tuples**, source
hash fields, unique registered IDs and deterministically sorted set members.
No retained byte length/hash mismatch was found. This establishes that the
values actually saved round-trip; it does not supply the missing fields,
assertions, raw production subprocess streams or pending-stage durability.
During execution, a readable snapshot had a completed `V06/denied` event but
no `V06/denied` record or source bundle, demonstrating the current-leaf gap.

The reviewed production/test identities are:

| File | SHA-256 |
| --- | --- |
| `src/census.py` | `2d13b6a023a319b723f9c9dcf1956ada26e1e406980cde584e6046826ba27323` |
| `src/check.py` | `7558731ff55bf7ee663e15f04332211fefed24b6241342611acfa0e6548ac67d` |
| `src/source_replay.py` | `5b3928012cf96de17dc4f500afd5f9e3463b12c8780a26484e0fab127f8dc5a5` |
| `src/checker_eval.py` | `a121967368f529beccd242575340ffe83bb9fd83c6f933c40e167ebee90e61b9` |
| `src/ocaml_inventory.ml` | `fc11d2e91635c598d7f9cc32eb93fd13b30922a377cf71023ebd7bbe6dbda90c` |
| `tests/test_r24_red_contract.py` | `cc4cf618cfd412290f1d6ca2dbfe4ddc5bff58d5dd4e01e7818486877a0d0739` |

Immutable P23 test blob: `20c22b95403c552d13304231229de2cc3fa86641`.
Immutable P22 test blob: `310775c0a0f6277271caaf734ec47a7ba81152a8`.
The source constants were compared by AST/literal extraction from `git show`;
neither old test module was imported or executed. Python source compilation
with built-in `compile(..., 'exec')` passed without writing a cache.

### All 140 registered labels: actual results, not coverage claims

P is the actual producer row's dependency byte intervals. C is the fresh
checker-required interval list explicitly saved by the candidate. Intervals
are half-open and refer to the exact saved host bytes, hashes and fixture pins.
`[]` is an observed empty list. `—` means the field/stage was **not recorded**;
it never means empty or accepted. `INV` is the saved inventory
`ValueError: located expression has trailing bytes`.

For mutation rows, `mut:` denotes the submitted candidate spans, not new
producer output. Mixed non-host baseline P rows and `empty.mli` compilation
are explicitly read from the **shared mixed fixture's** host record; they are
not separate invented executions. No fresh required-call list is claimed for
those rows or for the direct-anchor path, which did not record that stage.
The validator column reports actual diagnostics whether or not asserted:
`Q` coverage differs, `U` unknown obligation, `I` invalid span, `R` resolved
ownership must be measured, `C` content differs, `D` duplicate obligation.

Native `0:text` means support, host, runner, link and run all exited 0 and
stdout was exactly text. `0:empty` means empty stdout. A recorded integer type
error or missing support module is marked **INVALID**, regardless of the
candidate's `ok` flag. Only V12's actual unbound Pkg host is the intended
absence refusal. Every B and M native program succeeded. M04's two genuine
outputs expose its wrong expected stdout.

| ID | Native | P / submitted candidate | C | Validator | Authored status |
| --- | --- | --- | --- | --- | --- |
| `B01/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B01/local` | 0:local:x | [] | [] | [] | passed |
| `B02/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B02/local` | 0:local:x | [] | [] | [] | passed |
| `B03/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B03/local` | 0:local:x | [] | [] | [] | passed |
| `B04/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B04/local` | 0:local:x | [] | [] | [] | passed |
| `B05/external` | 0:yes | [] | [] | [] | passed |
| `B05/local` | 0:no | [] | [] | [] | passed |
| `B06/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B06/local` | 0:local:x | [] | [] | [] | passed |
| `B07/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B07/local` | 0:local:x | [] | [] | [] | passed |
| `B08/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B08/local` | 0:local:x | [] | [] | [] | passed |
| `B09/external` | 0:external:x | 70:75 | 70:75 | [] | passed |
| `B09/local` | 0:local:x | [] | [] | [] | passed |
| `B10/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B10/local` | 0:local:x | [] | [] | [] | passed |
| `B11/external` | 0:external:x | 68:73 | 68:73 | [] | passed |
| `B11/local` | 0:local:x | [] | [] | [] | passed |
| `B12/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B12/local` | 0:local:x | [] | [] | [] | passed |
| `B13/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B13/local` | 0:local:x | [] | [] | [] | passed |
| `B14/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `B14/local` | 0:local:x | [] | [] | [] | passed |
| `B15/external` | 0:external:x | 168:181 | 168:181 | [] | passed |
| `B15/local` | 0:local:x | [] | [] | [] | passed |
| `B16/external` | 0:external:x | 178:191 | 178:191 | [] | passed |
| `B16/local` | 0:local:x | [] | [] | [] | passed |
| `B17/external` | 0:external:x | 219:232 | 219:232 | [] | passed |
| `B17/local` | 0:local:x | [] | 229:242 | Q,ERR | semantic-failure |
| `B18/external` | 0:external:x | 114:119,136:149 | 114:119 | Q,U | passed |
| `B18/local` | 0:local:x | [] | [] | [] | passed |
| `B03/projection-control` | — | — | — | — | retained-control |
| `B14/old-actual-local-control` | — | — | — | — | retained-control |
| `L01/external` | 0:external:x | INV | [] | — | semantic-failure |
| `L01/local` | 0:local:x | INV | [] | — | passed |
| `L02/external` | 0:external:x | INV | [] | — | semantic-failure |
| `L02/local` | 0:local:x | INV | [] | — | passed |
| `L05/external` | 0:external:x | 173:186 | 173:186 | [] | passed |
| `L05/local` | 0:local:x | [] | [] | [] | passed |
| `L03/control` | 0:A | 13:35 | 13:35 | [] | semantic-failure |
| `L03/decimal` | 0:hex ff | 13:38 | 13:38 | [] | semantic-failure |
| `L03/utf8` | 0:hex c3a9 | 13:36 | 13:36 | [] | semantic-failure |
| `L03/delimiters` | 0:(;): | 13:38 | 13:38 | [] | semantic-failure |
| `L03/escapes` | 0:hex 000a225cff | 13:54 | 13:54 | [] | semantic-failure |
| `L04/external` | 0:external:x | 59:64,73:78 | 59:64,73:78 | [] | passed |
| `L04/local` | 0:local:x | [] | [] | [] | passed |
| `L04/old-nonutf8-omission-control` | — | — | — | — | retained-control |
| `M01/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `M01/local` | 0:local:x | 150:163 | 150:163 | [] | semantic-failure |
| `M02/external` | 0:external:x | [] | [] | [] | semantic-failure |
| `M02/local` | 0:local:x | 144:159 | 144:159 | [] | semantic-failure |
| `M03/external` | 0:external:x | 120:150 | 120:150 | [] | passed |
| `M03/local` | 0:local:x | 110:140 | 110:140 | [] | semantic-failure |
| `M04/external` | 0:local:x | [] | [] | [] | semantic-failure |
| `M04/local` | 0:external:x | 157:168 | 157:168 | [] | semantic-failure |
| `M05/external` | 0:external:x | 128:139 | 128:139 | [] | passed |
| `M05/local` | 0:local:x | [] | [] | [] | passed |
| `M06/external` | 0:external:x | 153:164 | 153:164 | [] | passed |
| `M06/local` | 0:local:x | [] | [] | [] | passed |
| `M07/external` | 0:external:x | 97:104 | 97:104 | [] | passed |
| `M07/local` | 0:local:x | [] | [] | [] | passed |
| `M01/old-same-origin-control` | — | — | — | — | retained-control |
| `M02/old-no-competing-p-control` | — | — | — | — | retained-control |
| `M07/old-x-x-control` | — | — | — | — | retained-control |
| `V01/exported` | 0:x | 13:35 | 13:35 | [] | semantic-failure |
| `V01/denied` | INVALID 2:host int-as-function | 13:27 | 13:27 | [] | passed |
| `V02/exported` | 0:x | 13:43 | 13:43 | [] | semantic-failure |
| `V02/denied` | INVALID 2:host int-as-function | 13:27 | 13:27 | [] | passed |
| `V03/exported` | 0:x | 13:35 | 13:35 | [] | semantic-failure |
| `V03/denied` | INVALID 2:host int-as-function | 13:27 | 13:27 | [] | passed |
| `V04/exported` | 0:x | 13:35 | 13:35 | [] | semantic-failure |
| `V04/denied` | INVALID 2:host int-as-function | 13:27 | 13:27 | [] | passed |
| `V05/exported` | 0:x | 13:37 | 13:37 | [] | semantic-failure |
| `V05/denied` | INVALID 2:host int-as-function | 13:29 | 13:29 | [] | passed |
| `V06/exported` | 0:x | 13:42 | 13:42 | [] | semantic-failure |
| `V06/denied` | INVALID 2:host int-as-function | 13:34 | 13:34 | [] | passed |
| `V07/exported` | 0:x | 13:35 | 13:35 | [] | semantic-failure |
| `V07/denied` | INVALID 2:host int-as-function | 13:27 | 13:27 | [] | passed |
| `V08/exported` | 0:x | 13:42 | 13:42 | [] | semantic-failure |
| `V08/denied` | INVALID 2:host int-as-function | 13:34 | 13:34 | [] | passed |
| `V09/exported` | INVALID 2:support Public | [] | [] | [] | semantic-failure |
| `V09/denied` | INVALID 2:support Public | [] | [] | [] | semantic-failure |
| `V10/exported` | INVALID 2:support Public | [] | [] | [] | semantic-failure |
| `V10/denied` | INVALID 2:support Public | [] | [] | [] | semantic-failure |
| `V11/exported` | 0:x | 13:35 | 13:35 | [] | semantic-failure |
| `V11/denied` | INVALID 2:host int-as-function | 13:27 | 13:27 | [] | passed |
| `V12/exported` | 0:x | 13:35 | 13:35 | [] | semantic-failure |
| `V12/denied` | 2:host unbound Pkg | 13:35 | 13:35 | [] | passed |
| `D01/template` | 0:external:x | 13:50 | 13:50 | [] | passed |
| `D01/literal` | 0:external:x | 13:50 | 13:50 | [] | semantic-failure |
| `D02/template` | 0:external:x | 13:50 | 13:50 | [] | passed |
| `D02/literal` | 0:external:x | 13:50 | 13:50 | [] | semantic-failure |
| `D03/template` | 0:external:x | 13:50 | 13:50 | [] | passed |
| `D03/literal` | 0:external:x | 13:50 | 13:50 | [] | semantic-failure |
| `D04/template` | 0:external:x | 13:50 | 13:50 | [] | semantic-failure |
| `D04/literal` | 0:external:x | 13:50 | 13:50 | [] | semantic-failure |
| `D05/owned` | 0:x | [] | [] | [] | passed |
| `D05/excluded` | 0:x | 13:42 | 13:42 | [] | passed |
| `D06/owned` | 0:x | 13:42 | 13:42 | [] | semantic-failure |
| `D06/excluded` | 0:x | 13:42 | 13:42 | [] | semantic-failure |
| `P22/destructuring` | 0:empty | 190:206,376:393,682:700 | 190:206,376:393,682:700 | [] | semantic-failure |
| `P22/interface` | 0:empty | 118:152,173:208,228:269 | 118:152,173:208,228:269 | [] | semantic-failure |
| `P22/literal` | 0:hex ff | INV | [] | — | semantic-failure |
| `mixed/host.ml` | 0:external:x | 13:50 | — | [] | — |
| `mixed/notes.md` | — | [] | — | — | passed |
| `mixed/dune` | — | [] | — | — | passed |
| `mixed/grammar.mly` | — | [] | — | — | passed |
| `mixed/lexer.mll` | — | [] | — | — | passed |
| `mixed/example.pascard` | — | [] | — | — | passed |
| `mixed/empty.mli` | 0:empty.mli (shared) | [] | — | — | passed |
| `mixed/negative/notes.md/copied` | — | mut:13:50 | — | Q,I | semantic-negative |
| `mixed/negative/notes.md/open` | — | mut:[] | — | R | semantic-negative |
| `mixed/negative/notes.md/malformed` | — | mut:malformed | — | Q,U | semantic-negative |
| `mixed/negative/dune/copied` | — | mut:13:50 | — | Q,I | semantic-negative |
| `mixed/negative/dune/open` | — | mut:[] | — | R | semantic-negative |
| `mixed/negative/dune/malformed` | — | mut:malformed | — | Q,U | semantic-negative |
| `mixed/negative/grammar.mly/copied` | — | mut:13:50 | — | Q,I | semantic-negative |
| `mixed/negative/grammar.mly/open` | — | mut:[] | — | R | semantic-negative |
| `mixed/negative/grammar.mly/malformed` | — | mut:malformed | — | Q,U | semantic-negative |
| `mixed/negative/lexer.mll/copied` | — | mut:13:50 | — | Q,I | semantic-negative |
| `mixed/negative/lexer.mll/open` | — | mut:[] | — | R | semantic-negative |
| `mixed/negative/lexer.mll/malformed` | — | mut:malformed | — | Q,U | semantic-negative |
| `mixed/negative/example.pascard/copied` | — | mut:13:50 | — | Q,I | semantic-negative |
| `mixed/negative/example.pascard/open` | — | mut:[] | — | R | semantic-negative |
| `mixed/negative/example.pascard/malformed` | — | mut:malformed | — | Q,U | semantic-negative |
| `mixed/negative/empty.mli/copied` | — | mut:13:50 | — | Q,I | semantic-negative |
| `mixed/negative/empty.mli/open` | — | mut:[] | — | R | semantic-negative |
| `mixed/negative/empty.mli/malformed` | — | mut:malformed | — | Q,U | semantic-negative |
| `anchor/unchanged` | — | 55:60 | — | [] | — |
| `anchor/omitted` | — | mut:[] | — | Q | semantic-negative |
| `anchor/duplicated` | — | mut:55:60,55:60 | — | D | semantic-negative |
| `anchor/wrong-host` | — | mut:55:60 | — | C | semantic-negative |
| `anchor/wrong-span` | — | mut:55:10060 | — | C,I | semantic-negative |
| `anchor/changed-hash` | — | mut:55:60 | — | C | semantic-negative |
| `L04/omitted-occurrence` | — | mut:59:64 | — | Q | semantic-negative |

The known B05 omission is labeled `passed`. B18/external is also labeled
`passed` despite producer `114:119,136:149`, checker `114:119`, and two
validator diagnostics. L01/local and L02/local are labeled `passed` despite
inventory exceptions and absent validator observations. The nine V01–V08
and V11 denied specimens are labeled `passed` after integer type errors.
These are concrete false-green examples, not merely hypothetical concerns.

The UTF-8 external L04 has exactly `59:64` and `73:78`, with native
`external:x` and validator `[]`. The separate local source has application
positions `49:54` and `63:68`, native `local:x`, empty P/C and validator `[]`.
The submitted omission candidate retains only `59:64` and rejects with Q.
Its placeholder old control does not execute the required original
`50:55`/`64:69` pair.

The actual mixed baseline has host status `open` and one dependency; its six
other rows are `measured` with zero dependencies. Empty interface compilation
exits 0 and the whole baseline validates with `[]`. All 18 distinct submitted
negative mutations reject as shown. The shorter substituted notes/grammar
sources additionally cause invalid-span diagnostics on copied dependencies;
this does not restore the lost structural-looking opaque fixtures.

The actual direct-anchor baseline has one `55:60` dependency and validates
with `[]`; five distinct mutations reject. The baseline acceptance assertion
was present in P23 and is absent in P24. Neither the direct anchor nor the
placeholder non-UTF-8 pair has the required native witness.

### Fresh Dune and native refusal details

All **36 V/D records** retain returns from the four actual declaration/root
APIs. All 36 real CLI commands finished within the 10-second limit. The only
nonzero descriptions are D02/template, D03/template and V12/denied.
No CLI result is inferred from an event status or a previous review.

| ID | Describe exit | Producer host roots | Checker host roots |
| --- | --- | --- | --- |
| D01/template | 0 | `Cabol_fake.Helper.marker` | `[]` |
| D01/literal | 0 | `Cabol_fake.Helper.marker` | `Cabol_fake.Helper.marker` |
| D02/template | 1 | `Helper.marker` | `[]` |
| D02/literal | 0 | `Helper.marker` | `Helper.marker` |
| D03/template | 1 | `Cabol_fake.Helper.marker` | `[]` |
| D03/literal | 0 | `Cabol_fake.Helper.marker` | `Cabol_fake.Helper.marker` |
| D04/template | 0 | `Cabol_fake.Helper.marker` | `[]` |
| D04/literal | 0 | `Cabol_fake.Helper.marker` | `Cabol_fake.Helper.marker` |
| D05/owned | 0 | `Pkg.Helper.marker`, `Pkg.Public.compile_source` | same complete set |
| D05/excluded | 0 | `Pkg.Helper.marker` | same complete set |
| D06/owned | 0 | `Pkg_internal.Public.compile_source` | same complete set |
| D06/excluded | 0 | `Pkg_internal.Public.compile_source` | same complete set |
| V12/exported | 0 | `Pkg.Pkg.compile_source`, `Pkg.Public.actual`, `Pkg.Public.compile_source` | same complete set |
| V12/denied | 1 | `Pkg.Public.actual`, `Pkg.Public.compile_source` | same complete set |

D06's two dependency names resolve the same real declaration in the returned
tables. Its host nevertheless calls **`Pkg.Public.compile_source`**, whereas
the authenticated root is **`Pkg_internal.Public.compile_source`**. Both
observed required obligations are correct for those concrete bytes. The
candidate's zero-count golden therefore creates a wrong-oracle failure;
production must not be changed to grant that differently named root.

D02/template's exact fresh stderr is:

```text
File "cabol_fake/dune", line 1, characters 36-43:
1 | (library (name cabol_fake) (wrapped "false") (modules Helper))
                                        ^^^^^^^
Error: S-expression of the form (<atom> ...) or <atom> expected
```

D03/template returns `Unknown constructor auto` at
`cabol_fake/dune`, line 1, characters 36–40. D04's quoted and literal forms
both exit 0. This settles their fresh CLI outcomes on the **retained Helper
sources only**; the required new Public ownership fixtures remain absent.

V01–V08 and V11 denied support compiles, then the host exits 2 for applying an
integer. For example, V01/denied produces:

```text
File "host.ml", line 1, characters 13-23:
1 | let result = Pkg.actual "x"
                 ^^^^^^^^^^
Error: This expression has type "int"
       This is not a function; it cannot be applied.
```

This is invalid denial evidence. V09/V10's four views instead fail while
compiling `pkg/pkg.ml`, line 1, characters 16–22, with
`Error: Unbound module "Public"`; neither support unit was compiled first.
The host is not reached.

V12/exported compiles Public, Pkg, host and runner, then links/runs with every
exit 0 and stdout `x`. On V12/denied, Public compiles with exit 0 and host
compilation exits 2 with the intended diagnostic:

```text
File "host.ml", line 1, characters 13-31:
1 | let result = Pkg.compile_source "x"
                 ^^^^^^^^^^^^^^^^^^
Error: Unbound module "Pkg"
```

Its Dune description separately exits 1 with
`Error: Module Pkg doesn't exist.` at `pkg/dune`, line 1, characters 44–47.
No generated Pkg wrapper was made available by that refused description.
The Public sibling is not run, and no assertion checks these exact refusal
premises. The source-backed producer/checker `Pkg.Pkg.compile_source` root
also demonstrates the false obligation on the valid `Pkg.compile_source`
positive; this does not excuse the absent sibling or missing assertions.

### Independent parser and byte supplement

After the relevant authored leaves finished, the reviewer ran
`timeout 20s python3 -B -` with a read-only stdin audit against their saved
fresh facts and source bytes. It called each real record parser on its own
`values` record tree and each real evaluator on its own call tree/arguments.
A transparent temporary wrapper counted each evaluator's real `_tree_parse`
entry, returned its original result unchanged and restored the function in a
`finally` block. Exit 0, no timeout. It wrote only review evidence outside the
author ACL. It makes no repair to the candidate's missing assertions or its
use of the checker tree for both evaluators.

For all four L01/L02 records and P22/literal, both **actual record** parsers
raise `ValueError: located expression has trailing bytes`. For L05/external
and L05/local, both parsers return the correct record fields `note` and
`compile`; the note remains the single literal
`field(compile;span(0,1,variable(E)))`. The selected external variable and local
lambda remain distinct. The structural payload is a successful parser
control on this base. Native external/local stdout is `external:x`/`local:x`.

| L03 leaf | Actual interval | Native / correct hex | Producer's own evaluator | Checker's own evaluator | Real parser entries P/C |
| --- | --- | --- | --- | --- | --- |
| control | `13:35` | `41` | `41` | `41` | 1 / 1 |
| decimal | `13:38` | `ff` | `c2ad` | `c2ad` | 1 / 1 |
| utf8 | `13:36` | `c3a9` | `0139350e39` | `0139350e39` | 1 / 1 |
| delimiters | `13:38` | `283b293a` | `283b293a` | `283b293a` | 1 / 1 |
| escapes | `13:54` | `000a225cff` | `000a225cc2ad` | `000a225cc2ad` | 1 / 1 |

The native control and delimiters payloads are correct; their authored test
failures come solely from the wrong zero-obligation expectation. Decimal,
UTF-8 and escapes additionally have authentic independent byte decoder
defects. The corrected escapes golden is confirmed by the compiled native
runner. Each L03 P/C ownership occurrence is present and its validator accepts
the actual row. None of these results supplies the missing predeclared
complete occurrence/metadata oracle.

The exact P22 destructuring host still has actual P=C
`190:206,376:393,682:700`, with successful native execution and validator `[]`.
Its five required missing occurrences are `256:273`, `457:473`, `483:498`,
`590:612`, `767:783`; the body-only parameter call `805:818` is correctly
excluded. The altered P22 interface bundle now has **three** P/C obligations,
including `228:269`, whereas the original reviewed pkg bundle excluded that
nested call. These outcomes must not be presented as an exact preserved P22
interface anchor. P22/literal has native ff, failed inventory, empty fresh C
and no saved validator field; the correct review disposition for that stage
is `not-run:no-producer-row`.

### Retained evidence and handoff

Raw review files remain at
`/tmp/pascard-stage0-r24-red-astra-2026-09-18-review/`. The authored manifest
contains the fixture source bytes, complete returned facts/rows/tables, native
commands/streams and Dune commands/streams that the candidate actually saves.
Missing data is identified above and is not synthesized. Only this report is
committed to the controller repository.

| File | SHA-256 |
| --- | --- |
| `authored.log` | `c27e566de6f95397f8e2abdf640d7bb3decb4b12498a03861fe35b6a8ddb2685` |
| `authored/manifest.json` | `0b0017c88a4efae6aa22ac72b9659b7650aad94b30820c91a515012567dd3757` |
| `literal-supplement.json` | `f2e2170d0c0e692bffecdbfc1733ab3a4f856cbafa7cac1614e1aac3197ad3e4` |
| Author `_build/ocaml_inventory` after bounded rebuild | `5011843998a57f4d2cd5d878c5a2897b7e9c9e17d91ff0f93223304282d05142` |

The author worktree remained clean at the same immutable commit after checks.
The review found no unsupported production API invocation; failures above
must not be described as absent APIs. The necessary next step is a new
test-only revision implementing the exact retained/corrected fixtures,
complete independent assertions and durable receipt. Reobserve that revision
on the immutable production base and obtain a new independent review before
opening production work. Heavyweight qualification is not required to repair
or review this red contract.

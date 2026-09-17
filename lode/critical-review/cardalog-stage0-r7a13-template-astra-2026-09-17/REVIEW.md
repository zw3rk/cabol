ACCEPTABLE-CORRECTION — R7a14 may implement the bounded design below without a
new user decision. REJECT-DESIGN — do not remove the blanket template guard and
then ignore actions, whitelist template spellings globally, or treat dependency
paths as module ownership. R7a13 is still partial; this is design acceptance,
not acceptance of its certificate, R7b, shared milestones C–F, or Stage 0.

Reviewed candidate: `/tmp/cardalog-stage0-r7a5-work` at
`3d010922dc2675c57601f078c9c9b951b9254e28`, including R7a12
`7767e85783e1b1255b79e0edcc8041267faf06ff`, R7a13 controls `8e8e9d7`, correction
`ddc054b8cebb58ad836c2c55509a5434755b38e8`, and the stale-evidence marker.
Authoritative source tree: `e6827f7ef3aca40b685f08f7de10c36af280540e` in
`/Users/angerman/Projects/zw3rk/cabol`. Controller preflight: branch
`integration/four-language-completion-20260908`, HEAD
`bcf8128248b8f2a40b9e9cf181f6a31e1209ab0a`; the migration ledger was already
modified. No candidate, source, ledger, or evidence artifact was changed.

Authority: applicable agent instructions; the locked five-language goal's
Stage 0 and ownership rules; `STAGE0-WORK-ORDERS.md`; the shared OCaml
host-evidence foundation design's Dune/support-closure and independent-checker
requirements; and the complete R7a12 review. No applicable `CONTEXT.md` was
found. This correction changes evidence handling, not a locked language,
supported behavior, census denominator, or migration disposition.

**1. The failure is clean, but the current guard is too broad.**

`/tmp/cardalog-r7a13-logs/regeneration.log` records a successful reconstruction
of 171 physical rows, followed by the template exception in
`dune_parse._stanza_form`. The manifest path hash remains
`1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e`.
Regeneration did not produce current Dune evidence. Preserve that failure and
the stale marker; do not repair its receipt by hand.

The authoritative Dune bytes are:

| Source | SHA-256 |
|---|---|
| `src/cardalog/dune` | `a861a735bddde2b20dc5c08eab776e8fdfc374874c51b29b643c9e615c1aa041` |
| `test/cardalog/dune` | `bd0f80dbd6d8a86af3d25ebe2af6964a71b938252f26c7794e91450177e10f91` |
| `dune-project` | `9a6558f53bc4714e3427d6df4a6b0e80cb635bf3013df665463ae07a56344526` |

The test file contains 46 template occurrences in 25 stanzas: 25 `%{test}`
occurrences and 21 `%{dep:...}` occurrences. All are within test actions;
the module selectors are literal. Their actual action forms are `setenv` and
`run`. The separate rule uses literal `progn`/`setenv`/`run` actions.

**2. Bind both executable version and Dune language version.**

The installed executable is
`/nix/store/yvyyzsqcbf74aw1bmrmbq4ls1nhsdhg3-dune-3.18.2/bin/dune`;
`dune --version` returns `3.18.2`. The pinned project declares
`(lang dune 3.0)`. These are different inputs.

The controls below were run with both language 3.18 and language 3.0. The
environment-valued `modules` selector succeeds under 3.18 but is refused under
3.0: nonconstant module lists require language 3.13. Thus the R7a12/R7a13
3.18 controls demonstrate a real parser boundary, but do not establish that
those selector templates are valid in this pinned project. Keep the negative
controls and authenticate `dune-project`; do not broaden the pinned grammar
based only on the executable version.

Official Dune 3.18.2 source was fetched from the tagged upstream archive and
retained with the probes. Archive SHA-256:
`5176172e1e460ae4efdc3828e146a638cfcb02177a64df6a0237c7f3de0df850`.
The installed Nix derivation's source was not available locally, so upstream
source reasoning was checked against the actual installed CLI. These are
tiny independent projects, not a build of the CABOL corpus.

**3. Exact template semantics and the admitted correction.**

`%{test}` is a binding supplied while constructing a test's action. Dune
instantiates it separately for each name in `tests` and each runnable mode.
It is a path value to the corresponding build-context test executable, with
the execution-context mapping applied. Default tests under language 3.0 use
`.exe`; explicit byte mode uses `.bc`. A `(modes byte exe)` test gets both
actions. The same variable in an ordinary rule action or a test's `modules`
field is rejected. Its presence in an `echo` does not itself prove that the
test executable was built or run; the consuming action matters. See the
[test-rule binding](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/test_rules.ml#L75)
and [test defaults](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/stanzas/tests.ml#L34).

R7a14 may authenticate the actual pinned `%{test}` occurrences from the exact
test stanza, unique literal name, default mode, project language, and admitted
action path. Record a symbolic build target bound to those inputs; do not
invent a binary hash or claim execution. If supporting `tests`, bind every
name separately. Nondefault modes and execution contexts must be implemented
from authenticated context or become precise context obligations. Never
assume every `%{test}` means the first name plus `.exe`.

`%{dep:p}` constructs a build-context path relative to the Dune stanza's
directory and registers a dependency on it. A separate `(deps p)` is **not
required**. It can refer to a source file or a generated target. A literal
`deps` entry corroborates the same edge; it does not authenticate the target's
existence or contents. See the
[dependency macro](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/expander.ml#L625).

Within `chdir`, the payload still resolves from the original stanza directory;
only its rendered path is relative to the current action directory. The probe
`(chdir sub (echo %{dep:input.txt}))` prints `../input.txt`, not a dependency on
`sub/input.txt`. `setenv` receives the rendered string at its own action
position. It is not a deferred path that is rebased by a later `chdir`. See the
[action directory handling](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/action_unexpanded.ml#L184).

R7a14 need only admit the literal action structure used by the pinned file:
known `setenv` names, one value, and one nested action; `run` with an admitted
program/argument sequence; and literal `progn`. Preserve the exact action tree
and template positions. A whole-token quoted `%{test}` or `%{dep:p}` has the
same single-value expansion as its unquoted counterpart. Other action shapes,
interpolated templates, or dynamic directories may remain explicitly
unsupported until paired controls qualify them. Do not silently skip them.

Template detection must happen while lexing. In a quoted string, `\%{test}`
and `\x25{test}` are literal text, not variable expansion; the CLI prints
`%{test}`. Likewise `"\%{dep:missing.txt}"` creates no missing-file dependency.
Both raw substring rejection and “decode escapes, then scan for `%{`” lose
this distinction. Preserve text versus template segments and byte spans;
recognize comments independently. The current quoted decoder also lacks
Dune's `\%` escape. Use the installed parser boundary required by the
foundation design, or make the bounded lexical subset and explicit refusals
auditable against the
[tagged lexer](https://github.com/ocaml/dune/blob/3.18.2/src/dune_sexp/lexer.mll#L262).

Keep these categories distinct:

| Input | Evidence treatment |
|---|---|
| `%{test}` in an admitted test action | Structural binding to that test instance and execution context. |
| `%{dep:p}` with a pinned source target | Structural dependency edge plus exact source path/blob/hash. |
| `%{dep:p}` with an authenticated generated target | Edge to its exact producer stanza/rule; separate recipe/input or artifact obligation if not proved. |
| Known variable requiring an unavailable environment, package, target, mode, or context | Source-located, typed context obligation; no guessed expansion or derived ownership. |
| Template in ownership-affecting fields without authenticated expansion | Refuse that ownership claim; do not emit an empty owner set or use a default value. |
| Unknown variable, malformed template, illegal position, duplicate field, or unsupported analyzer grammar | Explicit blocking refusal, not a fabricated context success. |

For an existing but unsupported valid Dune feature, distinguish “unsupported
by this analyzer” from “invalid Dune”. The minimum correction does not need a
general Dune interpreter.

**4. Authenticate support separately from the 171 physical rows.**

The physical scope contains the two CardaLog Dune files but not the governing
`dune-project`. Support closure must authenticate that file and relevant
ancestor configuration, includes, context/profile inputs, copy recipes, and
dependency sources at the same Git pin. Do not add them silently to the
physical source denominator. Do not parse every ancestor test as a CardaLog
owner merely because its file supplies governing context.

The action dependencies fall into three concrete groups:

- The referenced `.clog` files exist in the physical scope and pinned Git tree.
  Bind their exact paths and bytes.
- `test/family/frozen_semantic_cases.json` and
  `examples/family/contracts/FC04-nft-mint-one-shot/STATUS.md` exist at the pin
  but are outside the physical scope. Enroll them as support inputs, or emit
  exact missing-support obligations. Reading ambient checkout bytes is not
  enough.
- `src/cardalog/cardalog_main.exe` is a generated executable target, not a
  tracked source file. Its four dependency uses can bind to the exact
  `executable (name cardalog_main)` stanza in `src/cardalog/dune`. This proves
  target identity only. The executable's compilation/link context and any
  execution/artifact claims require their own evidence. Never resolve it by
  stripping `.exe` and declaring a source or public module export.

Two further support inputs are essential even though they are not templates:

```lisp
(copy_files# ../family/family_frozen_data.ml)
(copy_files# ../family/family_strict_json.ml)
```

They create build-directory modules used by three test stanzas. Physical-only
selector validation therefore still fails after the action-template problem
is isolated: `test_scriptcontext_abi_semantics`, `test_contract_context_fc0506`,
and `test_rb01_installed` select `family_frozen_data` and
`family_strict_json`. This was checked by masking templates in memory only to
expose the next refusal; no masked facts were emitted or accepted.

The copy sources exist at the pin outside the physical scope:

| Support source | SHA-256 |
|---|---|
| `test/family/family_frozen_data.ml` | `92cf878535eba3541241c239082c7e07a0cd641e5a5c87201c47b824261db666` |
| `test/family/family_strict_json.ml` | `cc9b9a25b6584815eab7adcd8c7e66a534067ce564cfe5a964efce1fe1d2af06` |

Create separate derived-unit records keyed by build context, destination,
compilation group, and exact OCaml module name. Bind each to its copy stanza
and original source. `copy_files#` adds a line directive: the tiny control
produced `# 1 "source/helper.ml"` before the original bytes. Do not claim its
generated-byte hash equals the source hash. A recipe-origin proof may be used
without claiming generated bytes. See
[copy rule construction](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/simple_rules.ml#L142).

The module universe for selector validation is the authenticated source and
derived-unit universe for that compilation directory/context. Do not fix the
failure by allowing every unknown selector. A known copy with unavailable
source creates a copy-origin obligation; an absent module with no admitted
producer remains an error. Multiple matching producers or ownership conflicts
must fail explicitly.

**5. Exact comparison must preserve the boundaries between facts.**

Keep `compare_ownership` strict. Extend what the checker independently derives
before reading supplied tables; do not weaken equality or exclude action
templates from validation. Producer/checker agreement alone is insufficient
when they share the same untested parser assumptions.

The minimum record separation is:

1. Original physical source identities and hashes, unchanged.
2. Support-input identities and the context that makes each relevant.
3. Source-located template bindings and dependency edges, including exact
   field/action position, kind, target, and proof or obligation reference.
4. Derived compilation units and copy/generated origin edges.
5. Module selection/private facts for each compilation group.
6. Independently enumerated typed obligations, including the existing two
   installed-client obligations and the shared C–F blocker.

Use a versioned schema and seal all new producer/checker inputs. Obligations
need deterministic identities, exact source spans, owning component, missing
input/context, and the claims they block. The checker must reject their
deletion, substitution, duplication, or conversion to a success. A partial
certificate can retain proved local facts while these obligations remain;
the qualification status must stay partial.

Dependency edges do not add module owners. A `.ml` file mentioned in `deps` or
`%{dep:...}` remains a data/build dependency unless a compilation stanza
actually selects its unit. `run %{test}` selects an executable action, not a
library export. Copied support modules belong to their destination compilation
groups; the source path does not acquire that Dune ownership. Installed-client
fixtures still require their actual compile-command contexts.

Ownership itself is not public export evidence. Wrapping, `private_modules`,
interfaces, library visibility and signature elaboration remain distinct
proofs. In particular, neither the copied family helpers nor `cardalog_main`
becomes a `Cabol_cardalog` public member through a template edge. Preserve
initial-letter module normalization only; retain internal case and all R7a12
ordered-set, empty-set, duplicate-field, and R7a13 missing-selector controls.

**6. Required paired tests before R7a14 regeneration.**

Tests must exercise both production reconstruction paths and the real
comparison entry point, not only helper dictionaries or exit counts.

| Positive control | Negative or mutation control |
|---|---|
| Exact pinned test action, literal name, `setenv` then `run %{test}` | Move `%{test}` into `modules` or an ordinary rule; require explicit refusal. |
| `tests (names one two)` binds two separate targets; byte mode binds `.bc` | Substitute the first target for both tests, or `.exe` for byte; comparison rejects. Unsupported modes may instead refuse explicitly. |
| Quoted/unquoted whole `%{dep:input.txt}` with authenticated source | Missing source and no producer; no empty resolution or guessed path. |
| The same dependency with and without `(deps input.txt)` | A spelling-only allowlist or requirement that the path appear in `deps` must fail the test. |
| Source target outside census but in pinned support closure | Same path with changed bytes, wrong pin, or removed support row; reject. |
| `.exe` dependency tied to the exact executable stanza | Point at a similarly named source, another directory's executable, or an invented target; reject. |
| Two real copy rules select destination helper units | Delete/change a copy source, forge its rule/span, or substitute a basename from another directory; reject or retain the exact blocked obligation. |
| Library selects only `good.ml`; action depends on `hidden.ml` | Inject ownership/export of `hidden.ml` from the dependency; comparison rejects. |
| Escaped percent and hex-percent strings stay literal | Reinterpret them as templates or dependencies; reject the supplied binding. Unknown unescaped variable must refuse. |
| Constant module selector under pinned language 3.0 | Dynamic selector must refuse there; a separately authenticated language 3.18 fixture retains the environment-context negative. |
| Complete independently reconstructed obligation set | Delete, relabel, duplicate, or falsely resolve any template/copy/context obligation; reject. |
| Reordered distinct legal fields retain equivalent ownership | Duplicate name/action/deps or selector fields cannot select a convenient first occurrence. |

If `chdir` is admitted, add the paired `../input.txt`/wrong `sub/input.txt`
target check. Otherwise require an explicit unsupported-action refusal.
Include the exact pinned `test/cardalog/dune` as a source-only regression with
the authenticated support slice: it must enumerate all 46 occurrences and
both copies, retaining any exact unresolved obligations. A later template
cannot disappear merely because an earlier one was supported.

Run the old R7a12/R7a13 focused controls unchanged in expectation. Add new
tests for valid action templates; do not turn the old environment-selector
negative into an acceptance test. Once the focused gate passes, the controller
may schedule regeneration and independent immutable review. Fresh evidence
must bind the final correction commit; old artifact hashes cannot qualify it.

**7. Verification and retained evidence.**

Raw sources, drivers, upstream source, complete command vectors, and stdout/
stderr are retained at `/tmp/cardalog-r7a13-template-review`. The report's
tables state the durable conclusions; scratch evidence is supporting material.

- `python3 /tmp/cardalog-r7a13-template-review/probe.py`: 21 completed tiny
  controls with language 3.18, each subprocess bounded to 10 seconds, Dune
  `-j 1`, `--no-config`, and `--cache=disabled`.
- `python3 /tmp/cardalog-r7a13-template-review/probe-lang3.0.py`: the same 21
  controls at the pinned language version. The environment-selector control
  changed from exit 0 to exit 1 as described above. Missing-copy refusal
  changed diagnostic from unmatched glob to absent module; it still refused.
- `python3 /tmp/cardalog-r7a13-template-review/extra-probe.py`: six completed
  controls for the real `setenv`/`run` action, quoted variables, escaped
  dependency text, copied output bytes, and dual test modes. All exited 0
  with the expected values. The executable printed
  `INPUT=input.txt CONTENT=alpha`.
- In the unchanged candidate:
  `timeout 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B r7a13_red_tests.py`
  and
  `timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -B r7a12_red_tests.py`
  both exited 0 with their PASS messages.

The two initial 21-case matrices also contain an exploratory absolute-path
dependency case. The installed Dune binary raised an internal error for
`%{dep:/etc/hosts}` in both language modes. This establishes no general Dune
rule for external paths. R7a14 should explicitly exclude unauthenticated
external paths from its bounded profile; this probe is not a product defect
diagnosis or a reason to change pinned source semantics.

No corpus build, regeneration, full lane gate, push, or ledger operation was
performed. The minimum next implementation is the contextual template parser,
support/copy slice, exact obligations, and paired comparison controls above.
Its scope is already authorized. A new user decision is needed only if someone
proposes changing the locked semantics, physical denominator, or acceptance
boundary instead of completing this correction.

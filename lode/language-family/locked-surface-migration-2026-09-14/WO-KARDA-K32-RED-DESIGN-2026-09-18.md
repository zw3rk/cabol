# Karda K32 — exact red-contract corrections

**Design only. K31 remains rejected; production ACLs remain closed.** This
order specifies a new test-only candidate and does not authorize its dispatch,
production work, a heavy build, integration, artifact replacement or a push.
The design author does not review the future candidate.

## Authority and immutable inputs

- Rejection: controller commit `0a5ef6980b37d809aa48437b06a79d54c5656416`,
  [K31 review](../../critical-review/karda-stage0-r31-red-astra-2026-09-18/REVIEW.md).
- Preserve test commit `a989d48c807f5968e389a93a1276065ae683eea9` in
  `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r31-luna`; its production
  base is `a9e64aaec6a3171a07d260f82526c291637d54e4`.
- [Stage 0 common acceptance requirements and K31 scope](STAGE0-RED-CONTRACT-WORK-ORDERS-2026-09-18.md)
  and [R30 rejection](../../critical-review/karda-stage0-r30-astra-2026-09-18/REVIEW.md)
  remain applicable. The current Astra-only provider rule supersedes their
  older Luna dispatch text.
- Source authority is `e6827f7ef3aca40b685f08f7de10c36af280540e`.
  Evidence under `/tmp/karda-r30-astra-review-20260918` and the K31 focused
  receipt are discovery inputs, not durable dependencies for the new test.
  Retain exact required bytes, commands and provenance in the new test package.
  Missing authority is incomplete evidence; never reconstruct it from memory.

On later controller dispatch, create a new task-qualified isolated worktree
from the immutable K31 test tip. Proposed author ACL: `Makefile` and new
`test_r32_red.py` only. Preserve `test_r31_red.py`, all older tests, production,
`source/`, manifests, `out/`, seals, ledger and shared status. Runtime fixtures
and receipts belong in isolated scratch directories. Keep the production-tree
hash equal to the K31 production base. Do not repair production to make a
missing red observation possible.

## 1. One explicit adapter mapping, with all 39 original inputs

Use a required call shape `call_adapter(adapter_id, path, source, assertion)`.
Resolve the callable only by `ADAPTERS[adapter_id]`. Validate that exact ID/path
against `EXPECTED` and the manifest. Never select the first adapter owning a
path, use an adapter-family fallback, or pass `None` for an available assertion.
Retain the complete assertion object and its hash in every receipt.

Keep K31's fresh authority root: install each supplied source at its selected
physical path and copy the authentic `source/src/karda/surface.ml`. Obtain the
record through the real independent compiler-libs walker. This prevents the
candidate-byte-equality shortcut from masquerading as dependency evidence.
Observe the actual adapter call and actual `_requires` input, forwarding to
the original functions; observation must not replace their return values.

Preserve all ten decoded `_EVIDENCE` objects, all source bytes, and these exact
registries from the immutable K31 file:

- `_RETAINED_REGISTRY`: R26 indices 1–20 and R27 indices 1–19, exactly 39
  unique leaves, with their adapter IDs, paths and variants.
- `_CASE_FORMS`: all 39 explicit ordered tuples, including the distinct
  GEN3/5/7/10/11, FC05–06 and installed-client forms. In particular retain
  `installed FC01` and `installed FC05`; do not derive tuples by family.

Assert complete key-set and tuple equality with that frozen authority, and
compare the actual call's tuple to its explicit row. Replay native commands
for every retained leaf; historical `execution` fields are provenance only.
All 39 are adapter negatives. Freeze their native outcomes independently
from the original commands and specimens. K31's five false accepts at R27
indices 8–12 must remain visible individually, not just as a total of five.

## 2. Dependency execution and exact runner/assertion controls

The three unchanged `r8-r25c-results.json` specimens require separate leaves:

| Leaf | Adapter ID | Physical path |
| --- | --- | --- |
| DEP-MODE | `mode-and-local-call-control` | `test/karda/clients/ox_fl_w2_compile_located_client.ml` |
| DEP-LOCATED | `located-client-exact-bytes` | `test/karda/clients/ox_fl_w2_compile_located_client.ml` |
| DEP-MIGRATION | `file-and-argv-edges` | `test/karda/test_karda_migration.ml` |

For each, retain dependency source/interface bytes, separately compile the
dependency, compile the unchanged client, link its actual dependency object,
and execute an entry point that reaches the selected call. If the retained
client only defines a function, use a separate, recorded driver; do not edit
the retained client. Assert observable execution and the exact selected
external declaration/module/interface identity. Record include-path order,
tool identity, all compile/link/run argv, cwd, exit and streams. `ocamlc -i`,
even with `-linkpkg`, is not execution evidence.

Each adapter must refuse unsupported external product identity with evidence
bound to that selected call. A missing `legacy_empty`, missing compiler form,
or generic non-null error does not satisfy this condition. Retain the current
outcomes separately: MODE and LOCATED accept under correct routing; MIGRATION
refuses a form. Preserve that last observation as an insufficient refusal,
not as successful dependency authentication. If an additional valid companion
is needed to satisfy a form prerequisite, append it with its own source and
native proof; never replace one of the three original specimens.

Preserve all twelve executable K31 controls: direct/alias positives must
accept and fail the real OUnit assertion against the deliberately false mock
compiler (runtime exit 1); the ten attacks must refuse and run with exit 0.
The mock proves runner/value flow only. Keep adapter and native verdicts in
different fields, and authenticate the selected runner, suite constructor,
assertion, comparison and consumed compiler-result occurrence independently.

Add the exact retained native/fake qualified assertion pair from R30's
`real-adapter-results.json` (keys beginning `r8-r26-assertion:0:` and
`r8-r26-assertion:1:`), plus R30's `real_qualified_assertion`
(`OUnit2.assert_bool`). The native assertions must accept and execute the real
failing assertion; imported fake assertions must refuse and exhibit the
recorded no-op execution. For `fake_imported_runner`, a refusal naming the
native `OUnit2.assert_bool` is a wrong-reason failure: prove selection of the
fake runner. Preserve the four false accepts (imported suite, local/imported
comparison, local fake `Surface`) as separate red leaves.

Retain the R30 adjacent completed controls: unqualified fake runner/assertion,
`renamed_consume`, bound/direct `let _` discard, `unrelated_ignored_call`, and
the valid composed compiler argument. They prevent spelling filters from
satisfying the new pairs. Direct and alias returned values and an independent
asserted compiler result are positives; discarded results are negatives.

## 3. Authentic installed writer, exact bytes and real child argv

Use the unchanged source-authority
`source/test/karda/test_installed_source_truth_client.ml` and its exact
`installed-client-vs-documentation` manifest assertion as the positive. Its
writer is **`let write_text path text = ...`**. Freeze its current adapter
regression (`write_text parameters are not authenticated`) and authentic R8
runner result. K31's three-parameter local-`Surface` mock is not this positive;
preserve it as a historical specimen, without a selected-product claim.

For the authentic positive, record the ordinary writer's destination and
exact `external_client_source` bytes, including escapes and newlines. Determine
expected OCaml string bytes independently of the candidate adapter. Capture
the file bytes and hash at the real compiler boundary, before `Fun.protect`
deletes the temporary files. Nonempty content or file existence is insufficient.

Observe the actual child chain without rewriting the client. A transparent
test observer may record then forward to the pinned real tool, with unchanged
argv, environment, cwd and exit. It must retain its own bytes/hash, identify
the real executable and never fabricate an invocation or successful status.
An equivalent real process/file trace is acceptable. Record both the real
`ocamlfind` invocation and expanded `ocamlopt` argv; the required ordered
outer child atoms are `ocamlopt -package cabol.karda -linkpkg -o <out_exe>
<client_source>`, with the actual `OCAMLPATH` and installed-library selection.
Keep the shell command as evidence too; do not turn shell text into guessed argv.

Prove the generated client's selected `Cabol_karda`/backend/kernel identities
come from the authentic installed closure, without workspace-CMI fallback.
Bind the compiled input hash, output path/hash, execution of that same output,
checked compiler/run statuses, and all seven stdout markers in the unchanged
outer test. Observe output before cleanup and cleanup afterwards. Neither a
false compiler stub nor a locally declared `Surface` can establish this chain.

Add R30's **exact named-parameter-shadowed specimen** from
`new-writer-results.json` / `new-writer/source/test/karda/test_installed_source_truth_client.ml`.
Keep both older unnamed-parameter negatives. The new negative currently
accepts, compiles/links and runs real OUnit with exit 0; it creates only the
zero-byte `unrelated-empty-output`, no `requested-client.ml`, no
`nonexistent-client-executable`, and no compiler child. Assert every observation
and require adapter refusal for the disconnected destination/bytes/compiler/
execution chain. Named parameters, regex matches and literal command bans are
not that proof.

The author may reuse a verified existing install; this order grants no
`dune build @install` or frontend build lease. If the real installed closure
or a faithful observation seam is unavailable, retain the adapter regression
and mark the native positive incomplete. Stop before claiming an accepted red
contract; ask the controller for the smallest concrete follow-up. Do not
replace the positive or count setup failure as the red.

## 4. Complete certificates, selected namespaces and hidden views

For each tiny fixture, generate a complete physical scope/application input
from its frozen bytes using the real walkers, run the real `scope_graph.py`
producer, then the full independent `check_scope.py` checker on its emitted
graph. A test-root adapter may bind `ROOT` and the exact fixture input hashes;
retain that adapter and hash derivation. Do not replace checker logic, omit
schema/identity checks, import producer answers into the oracle, or call only
`checker_resolution`. Raw walker results are additional independent receipts.

Freeze an expected declaration map from native OCaml selection plus physical
source byte spans: namespace, owner path, declaration span, module chain,
selected signature view and exported member. Compare both paths to that map,
including complete declaration/child/member/export/module-environment sets.
Comparing producer to checker, requiring non-null IDs, or constructing
`module_id:member_id` is insufficient. IDs must point to the independently
expected declaration, and both selected IDs must agree with it.

| Required leaves | Exact semantic condition |
| --- | --- |
| K31 nine-namespace fixture | Value, instance variable, type, constructor, label, class, class type, module and module type declarations retain exact identities and namespace membership. |
| Ordinary/destructive type constraints | Both compiler-valid K31 sources compile, link and run; `X.f` and the same-name **value** `X.t` bind the expected declarations. Destructive substitution removes only exported type `t`, preserving physical declarations and value `t`. |
| Retained destructive signature export | Run the previously unused `destructive_signature_type_export_source`; native `X.t` type access refuses and neither analyzer may export that hidden type. Pair with a valid use that needs no exported type. |
| Nested selected/hidden | Preserve exact `nested_constraint_good_source` and `nested_constraint_hidden_source`; `X.M.N.f` selects the expected member, while `X.M.N.hidden` is unavailable through the constrained view. |
| Unrelated empty sibling | Add exact R30 `constraint_selected_good` and `constraint_empty_hidden`; `X.M.N.f` is visible but `X.M.Empty.f` is not. |
| Unrelated abstract sibling | Add exact R30 `constraint_other_type_hidden`, and a valid `X.M.N.f` companion with that same `M.T`/distinct `U` environment; `X.M.P.f` remains hidden. |

Preserve retained R25–R28 collision/signature cases with full checker oracles:
module/constructor `C`, label/value `f`, hidden same-name value, destructive
module alias followed by `module type of`, ordinary/destructive module-type
constraints, and empty local open. Do not mutate held invalid older assertions.

Compile/link/execute every valid source, retaining native selection evidence
and runtime outcome. For intentionally invalid hidden accesses, record the
exact native rejection and still run both raw walkers and the complete
producer/checker route. A faithful blocked certificate can pass validation;
it must not claim a bound hidden member or zero relevant blockers. Mutating
the genuine complete certificate to export/bind the hidden member must be
refused by the full checker. No skip after a compiler rejection is allowed.

For both valid type constraints, invoke the two raw walkers independently even
if the first crashes. Retain each actual argv, exit 2 and `Pattern matching
failed` stderr on the base. Then attempt each available complete-certificate
step and mark dependency-blocked steps explicitly. These genuine production
crashes are red observations; they do not replace the expected complete
certificate and selected-identity assertions for a later repair.

## 5. Each physical Dune input follows one complete evidence chain

Use the following **exact bytes**, including its trailing newline, as DUNE-S1:

```text
(library (name x) (flags (:standard -pp "cat; cat" -open
 DoesNotExist)))
```

The source is K31's `multiline`, encoded as UTF-8 at `src/dune`. Its
`DoesNotExist` atom occupies byte range **[58,70)**. Keep `src/x.ml` as a
separately frozen compiler-valid source, and record `dune-project` bytes.
Feed this same physical file, hash and path through producer parsing, full
producer certificate, full independent checker and the real command:

```text
dune describe rules --root <same-source-root> --no-config --cache=disabled -j 1
```

Retain the emitted compilation rule for `src/x.ml`, parse its ordered argv
independently, and assert the selected flag sequence
`-pp`, `cat; cat`, `-open`, `DoesNotExist` in the real action. Compare each
parser's ordered result to that action and the frozen physical occurrences.
Retain real native missing-open rejection with that selected context; describing
rules successfully does not establish that compilation succeeds. Do not run a
different simple Dune file as the S1 oracle. Both certificate paths must retain
the [58,70) missing-import span and global blocking outcome, including when
`src/x.ml` contains no applications. The old 0:0 result is a red, not an oracle.

Apply that same chain independently to these retained paired cases:

- Valid quoted `flags ("-open" "List")` without `:standard`, and its valid
  `:standard` companion. Dune supplies two atoms; preserve their order.
- An actual semicolon comment outside quotes, separately from S1's quoted
  semicolon; inert comment text must produce no extra live atom or obligation.
- Repeated physical atoms, multiline atoms, retained UTF-8/comment-before-formula
  sources: distinct occurrence ranges and exact original byte slices, never
  a first `text.find` match reused for later occurrences.
- Invalid single atom `"-open DoesNotExist"`: one actual argv atom, not an
  invented two-atom open; retain native invalid-option rejection and a global
  context blocker, even without any application.
- Parent `env` open of `DoesNotExist` and child library without applications:
  real inherited ordered flags, parent physical span/owner and global blocker.
  Pair with valid inherited `List`; preserve the child/parent provenance.

Retain full contexts, complete global obligation sets, compilation-enabled
decisions, native commands/results and physical source spans. Checker exit 0
is not semantic acceptance if the graph is correctly blocked. Do not require
zero imported-authority blockers where accepted profile evidence is absent;
pin the exact supported/blocking distinction. No Dune build is authorized.

## 6. Leaf receipts and the immutable red acceptance condition

Use one explicit leaf registry covering retained and added controls. Every
leaf records source/dependency bytes and hashes, physical path, adapter ID,
assertion, explicit forms, expected semantic verdict, observed verdict/reason,
native compile/link/run commands, tool identity, timeout, cwd, exit and streams,
raw walker outcomes, complete certificates/checker results, and file/child
observations when applicable. Use JSON-serializable records with explicit
status for every phase; save each completed leaf before running the next.

Execute independent leaves after failures. Distinguish intended product
counterexamples from setup errors, missing tools, missing selected installed
authority, observer failures and timeouts. Never accept `--baseline` because
one test function raised. Freeze the exact base, complete expected leaf set,
expected semantic failure set and observed reasons before submitting the red
commit; the baseline receipt must match them and have no unclassified failure
or unrecorded leaf. A production crash at the already proved valid constraint
seam is distinct from a harness import error.

Keep one bounded `make test-r32-red` entry and a separately named receipt mode;
neither changes existing tests. Use Nix-provided tools, explicit per-process
bounds, sequential OUnit and Dune `-j 1`. This design runs no tests; the later
author/controller must schedule the focused checks. No full lane gate,
regeneration, Lean, mutation campaign or heavy install is included.

Before fresh independent Astra review, freeze a clean test-only commit, exact
base and production hash, complete registry, retained receipts and actual
commands/outcomes. Review acceptance must name that immutable commit.

## Handoff checklist

- [ ] Explicit ID/path/assertion dispatch; both shared-path adapters observed.
- [ ] All 39 authentic sources and ordered form tuples retained and replayed.
- [ ] Three dependencies compiled, linked and executed with selected identity.
- [ ] Native/fake assertion and runner/value-flow pairs fail for intended reasons.
- [ ] Authentic two-parameter installed positive, exact bytes, actual child argv
      and R30 named-parameter-shadowed negative observed independently.
- [ ] Full namespace certificates and native identities, including hidden,
      destructive, unrelated abstract and empty sibling cases.
- [ ] Both constraint crashes retained independently; complete post-repair
      assertions remain active.
- [ ] Same physical Dune source bound to real rules, ordered argv, original
      spans, full checker result and global blockers without applications.
- [ ] Exact-base leaf receipt complete; no setup failure counted as a red.
- [ ] Existing tests/artifacts and protected production remain unchanged;
      fresh reviewer assigned separately, production ACL still closed.

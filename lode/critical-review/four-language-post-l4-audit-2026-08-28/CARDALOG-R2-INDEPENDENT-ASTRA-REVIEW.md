# CardaLog R2 independent Astra review — APPROVE

**Decision:** APPROVE the bounded source repair in `3acfec7727f6ba821c959d8e251d206cc88b24f3..8638ba043bf22c2f48de33bede0ec01b97c9214f`. No blocking defect was found in that diff. The repair closes the two valid same-line occurrence failures recorded in `CARDALOG-ASTRA-CLEARED-REVIEW.md`. This is a source-review verdict supported by the preserved focused native checks. It is not a passing full gate, complete installation result, composed-tree approval, or artifact qualification.

Review completed on 2026-09-08 as the bounded continuation of the independent Astra review. The earlier job exited 124 at its 900-second bound without a report or verdict. This continuation reads its preserved evidence and finishes source reasoning; it does not infer approval from the terminated job. The continuation started at 02:38:07 UTC with a 600-second limit. No repository edits, new builds, test reruns, nested agents, provider jobs, commits, or pushes were performed.

**Immutable scope and current worktree.**

The reviewed commits are RED `4e4b4b00a2b183a16897480a0b5ae952b85f8a0d` and GREEN `8638ba043bf22c2f48de33bede0ec01b97c9214f`, above base `3acfec7727f6ba821c959d8e251d206cc88b24f3`. The exact patch contains five files, 175 insertions and 69 deletions:

- `src/cardalog/cardalog_public_private.ml`
- `src/cardalog/cardalog_tooling.ml`
- `src/cardalog/residual_sc_narrowing.ml`
- `src/cardalog/surface.ml`
- `test/cardalog/test_b05_origins.ml`

The patch SHA-256 is `66fadbf63a3f046f61152a5cf6622954e998b92bb31b25c35ad7b206ae83184c`. This continuation independently compared `git diff --binary` for the exact range with `astra-cardalog-r2-repair.patch`; they match. `git diff --check` for that range exits 0.

The lane is now clean at `27eb489efc1b4ab1161e503e24325eb141403032`. That later head composes the AdaBasic work through `969d5ef5a` and the paid-output phase repair `07d8facbb`. `git diff 8638ba043 HEAD -- src/cardalog test/cardalog` is empty. Source reasoning below uses `git show` at **8638ba043**, and comparisons use the exact base, rather than treating current HEAD as the review source. The later shared/backend changes are outside this verdict and are not credited to the saved native evidence.

Read: original `astra-cardalog-r2-review-wo.txt`, root `CLAUDE.md`, preserved `CARDALOG-ASTRA-CLEARED-REVIEW.md`, `CARDALOG-ASTRA-R2-REPAIR.md`, the wall checkpoint, independent probe JSON, small result logs, and the relevant probe scripts and exact source dependencies. No applicable `CONTEXT.md` was found in the saved verification or the repository inventory. The prior reviewer’s session log was not read. Earlier evidence and partials remain intact.

**Source reasoning: parsed occurrence to emitted use.** All source locations in this report refer to immutable commit `8638ba043` unless a base is stated.

1. **The owner comes from syntax.** `cardalog_public_private.ml:28–60` retains separate optional declaration, script, transaction and redeemer locations. It takes the first argument’s `Syntax.Variable` span from the corresponding parsed atom, preserving filename and both span endpoints while converting the parser’s one-based columns to the compiler’s zero-based columns. It visits facts and query goals; it does not search text, look for the first parenthesis on a line, or use the spelling/order of generated CPS variables. `syntax.ml:857–913,961–969` represents both conjunctions and normalized narrowing facts in the forms this fold visits. Several goals on one line therefore retain separate argument spans.

2. **One slot per role is valid for this grammar.** The fold would replace an earlier role on duplicate input, but that is not the lowering rule for an accepted narrowing program. `residual_sc_narrowing.ml:580–588,681–685,859–878` rejects duplicate context, redeemer, script and transaction roles. Lines 958–988 require the declaration and script and check that context-taking goals refer to the declared root. Lines 1288–1319 require the transaction path used by signatories and validity. The mapped public entry point performs syntax checking and narrowing validation before compiling (`cardalog_tooling.ml:1801–1833`). The mapped Surface path also reaches the narrowing parser through `Residual_sc_surface` before lowering (`surface.ml:1623–1644`; `residual_sc_surface.ml:1320–1323,2310–2312`). Ignored rule/declaration forms do not create an accepted alternate narrowing owner. This is a grammar-specific record, not a general multi-occurrence Datalog API.

3. **The same parsed source reaches both mapped entry points.** Public tooling passes its already parsed `syntax`, actual input filename/content, exact requested output filename, and fixed public O0 into `with_output` (`cardalog_tooling.ml:1827–1833`). `Surface.compile` passes the syntax parsed under `name`, that same source content, `name ^ ".uplc"`, and the mapped request’s optimization (`surface.ml:1626–1643`). The changed helper is in the existing private module. Its domain-local context saves the previous value and restores it with `Fun.protect`, including exceptional exits (`cardalog_public_private.ml:70–80`). It introduces no persistent occurrence queue or cross-domain owner table.

4. **Each projection receives its owner during construction.** `residual_sc_narrowing.ml:1548–1558` changes only a fragment site’s location, preserving its stable name. Membership, its overflow checks, and literal/bound validity reads use the transaction occurrence (1580–1632). Datum field/shape walks and the outer context decoder use the script occurrence (1705–1751). Bare and record redeemer projections use their own redeemer occurrence (1663–1689). Implicit mint and authority operations retain their script root (1640–1658); R2 does not invent a transaction occurrence for those source forms. Bounds, operation arguments, rejection strings, purpose selection, and composition order remain unchanged in the exact diff.

5. **Composition preserves child locations.** The existing fragment constructors derive a span from their supplied site and create located variable reads through `Cps_builder.var` (`residual_sc_fragment.ml:436,2404–2417,3154–3182,3192–3207,4898–4950`; `cps_builder.ml:20–26,43–44`). The decoder’s root read also uses its site (`residual_sc_fragment.ml:1402–1405`). Wrappers embed the existing `success.body` or callback body; they do not walk it to replace its origins. Generated binder names depend on scope/site stable names, role and index, not source coordinates (`residual_sc_fragment.ml:351–354`). Moving an occurrence therefore does not rename binders or change the lowering operations. This explains why same-name sibling reads can retain different spans despite nesting and why the UPLC can remain identical.

6. **There is no narrowing name/FIFO reassignment.** The former `narrowing_origins` whole-program line/name retrofit is deleted. The existing `map_variable_origin` remains for the separate, unchanged FC03 caller; exact-source search finds no narrowing call to it. Narrowing obtains its fragment map facts, empties `use_locs`, and adds only the explicit parameter declaration fallback under `ctx` (`residual_sc_narrowing.ml:1757–1776`; `cardalog_public_private.ml:82–86`). The backend keeps that declaration fact, qualifies node locations against the supplied source filename, and passes the empty use table into the printer (`backend/compile.ml:187–205,218–243`). With no queued use location, the printer selects the innermost node provenance before declaration fallback (`uplc/span_final_complete.ml:169–187,258`). Thus the name-keyed declaration entry does not redistribute generated reads. Nested provenance is restored when a child finishes.

**Config, raw compatibility and identity boundaries.**

Mapped `Surface.compile` requests retain the requested O0, O1, O2 or O3. The seven-case native suite checks `effective_optimization`, occurrence ownership and repeated artifact equality for those levels. Public tooling remains fixed at O0 and preserves the requested generated filename. Narrowing supplies the actual source path/content to the backend, and map generation uses the same compiled term and pretty output (`residual_sc_narrowing.ml:1778–1808`; `backend/compile.ml:210–243`). There is no post-generation filename or map-coordinate rewrite.

With no output context, raw `Residual_sc_narrowing.compile` retains its original line-only site fallback and emits no map. The new raw test parses and compiles all three layouts, compares the complete outcome with source-free `Surface.compile`, and checks identical UPLC across layouts (`test_b05_origins.ml:164–177`). The original no-map test also remains.

This does **not** establish general Backend_config compliance. Explicit `emit_source_map = false` takes the same legacy path as absent config; narrowing then builds its own default config at O1. Other caller config fields are not generally forwarded. This behavior exists at base `3acfec772` (`surface.ml:1638–1644`; `residual_sc_narrowing.ml:1770–1782`) and is unchanged by R2. Mapped O0–O3 and source-free behavior have native test evidence; the explicit false/config matrix has source reasoning only in this continuation. No new config regression or accepted same-line counterexample was found in this exact change.

The added tests preserve all four original test bodies byte-for-byte and add three cases. Their mapped checks retain the full ordered sequence of named Ctx ownership roles, including repeated script and transaction reads, across the three layouts. They validate source/output identity and generated positions against the emitted text, compare UPLC and role sequences between layouts, and compare complete artifacts on repeated calls (`test_b05_origins.ml:89–162`). These are stronger than the previous deduplicated coordinate-set assertions. They do not independently certify every generated identifier or every possible narrowing program. Redeemer, implicit mint and authority ownership were traced in source; the three saved CLI fixtures are the spending/datum/signer/validity case, not runtime coverage of all those other branches.

**Preserved independent execution evidence — consumed, not rerun.**

All evidence paths below are under `/private/tmp/cabol-completion-20260908/astra-cardalog-r2-independent-probes/`. `final-verification.json` and `identity.json` record a clean exact candidate, 590 matching build-source files, the matching saved patch, unchanged native hashes, preserved original test bodies, and unchanged public interfaces/Dune inventories. `verify_final.py` was inspected to establish what those assertions cover; it was not rerun against the later composed HEAD. Its clean-candidate statement is historical and is not a claim that current HEAD equals 8638ba043.

The independent driver sets `OUNIT_RUNNER=sequential` and prefixes each recorded child with `/nix/store/d72z8b7fvvcin2p84x7h5s0abkggplzc-coreutils-9.7/bin/timeout --kill-after=3s 30`. Exact argv and cwd are retained in `results.json`:

| Command after the timeout prefix | Recorded result |
|---|---|
| `.../astra-cardalog-r2-independent-probes/test_b05_origins.exe` | Exit 0; 7/7, 18.38s; `origins.log` |
| `<lane>/_build/default/test/cardalog/test_ox_h11_installed_client.exe` | Exit 0; 2/2, 17.43s; `h11.log` |
| `<lane>/_build/default/test/cardalog/test_ox_h12_installed_client.exe` | Exit 0; 3/3, 5.98s; `h12.log` |
| Copied `cardalog_main.exe compile ...`, each of three exact source files, twice | Six exits 0; exact argv/artifact hashes/coordinates in `results.json` |

Here `<lane>` is `/Users/angerman/Projects/zw3rk/cabol-cardalog-astra-completion-20260908`. The CLI command after the timeout prefix is exactly this shape, with `CASE` replaced by `baseline`, `tx_after_datum`, or `all_goals_one_line`, and cwd the corresponding independent-probes case directory:

```sh
/private/tmp/cabol-completion-20260908/astra-cardalog-r2-independent-probes/cardalog_main.exe compile --family-diagnostic --source /private/tmp/cabol-completion-20260908/astra-cardalog-cleared-probes/CASE/source.clog --out out.uplc --compact-out out.compact.uplc --map out.uplc.map --fingerprint out.fingerprint --blueprint out.blueprint
```

The three source files are the original review positive control, datum followed by tx on the same line, and the whole conjunction on one line. The independent decoder checks that every recorded source coordinate spells `Ctx` and every generated coordinate points to `Ctx` in the exact pretty UPLC. All coordinates below are Source Map v3 zero-based:

| Layout | Complete ordered Ctx source sequence |
|---|---|
| Original | `(1,11), (5,3), (5,3), (3,7), (3,7), (3,7), (3,7), (3,7)` |
| Datum and tx share a line | `(1,11), (4,51), (4,51), (3,7), (3,7), (3,7), (3,7), (3,7)` |
| All body goals share a line | `(1,11), (3,89), (3,89), (3,7), (3,7), (3,7), (3,7), (3,7)` |

The corresponding generated positions are identical in all three: `(0,20), (306,376), (352,268), (372,226), (391,186), (414,132), (448,56), (460,28)`. Map `file` is exactly `out.uplc`; each source identity is the actual input path. Both lost transaction mappings are restored without moving the script siblings or declaration.

For every CLI fixture, pretty and compact UPLC equal its pre-repair artifact. All three share pretty SHA-256 `99a6737b70e8570f4c67e5bd230fdc2fcac948ce73257df40e0034821c71714e` and compact SHA-256 `3850f919fb913deeb15ee4cd711b194d13237ed38d43fa491475abc30e7727db`. All five files—pretty, compact, map, fingerprint and blueprint—are byte-identical on each fixture’s repeated compilation. This is focused byte/occurrence evidence, not refreshed publication evidence or a new all-route runtime result.

**Installation and proof limits.**

- The copied native CLI hash is `0719dc37f78649614adf8e810c858991faba6b2c1542c0bf7cc66bbc5fc2a12a`; the copied native origin-test hash is `f1102f72bdd16a428b4d4c70e51de41c8acaabe81f2008f81901a2f8eb59e99e`. This continuation rehashed those retained copies and confirmed both against `identity.json`. H11/H12 ran their existing lane harnesses, not copied executables; their historical hashes and final unchanged checks remain in the preserved JSON. The source-copy and native-hash checks are not a clean reproducible rebuild or a proof that every installed artifact is current.
- H11/H12 check installed interface/CMI inventories and inferred source interfaces, then compile and run clients with **ocamlopt** (`test_ox_h11_installed_client.ml:400–416`; `test_ox_h12_installed_client.ml:236–251`). Their 5/5 result supports those API/native-client checks. It does not imply that the bytecode archive is coherent.
- The extra config probe did not execute its assertions. `extra-command.json` records exit 125 after the initial missing `dllcabol_common_stubs` load. After adjusting the stub path, `extra-command-retry.json` records exit 2: installed `cabol_cardalog.cma` and `cabol_cardalog__Surface.cmi` make inconsistent assumptions over `Cabol_cardalog__Surface`. Both small logs are preserved. This is a stale/inconsistent partial-bytecode-install limitation, not a demonstrated source-level config or occurrence failure, and it contributes no passing config matrix. A full install remains pending.
- No public `.mli`, production/test Dune inventory, frozen assertion, map/golden, profile, example, or shared source changes in R2. The private occurrence type and `with_output` change remain within the already private `cardalog_public_private` module. Unchanged inferred public-interface boundaries also have the saved H11/H12 evidence.
- The preceding cleared report’s 715 cases, 142 retained executions, and bounded-route reasoning remain earlier evidence. They were not rerun and are not restated as R2/full-gate passes. That report recorded failing aggregate/install commands due to the immutable candidate’s outside-ACL AdaBasic TLocated adaptation gap. The later composition does not itself prove those gates now pass.

**Disposition.** Close the prior review’s blocking same-line narrowing-origin finding for this exact R2 source range. No source changes are requested. Controller-scheduled full install and complete CardaLog/examples gates remain pending on the reviewed composed tree, within the existing serialized resource schedule. The smallest follow-up for the bytecode limitation is the scheduled complete install, followed by the retained explicit-config probe against that coherent installation. None of those commands was launched here. This report grants no artifact promotion, protected expectation refresh, Wave 6, PREP_CEK, or push authority.

The detailed report is separate from the final-output file `astra-cardalog-r2-review-final.md`. All prior evidence is retained.

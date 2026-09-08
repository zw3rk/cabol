**Verdict: APPROVE — final four-language D123 SOURCE COMPOSITION and the checked merge resolutions only.**

No actionable source-composition defect was found in the bounded compiler/driver review. No additional source repair or compatibility decision is required by this review. This verdict does not assert that the final four-frontend full40 gate has passed, qualify publication or maps, qualify Flat or PREP_CEK, lift Wave 6, or authorize a push.

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`.

- Commit: `33e070788278e87b6b47f7fd66416b512d15ea4b`.
- Tree: `159195600c2a12e65c28038d43704382d5442b92`.
- Review started at 2026-09-08 03:41:54 UTC, under the requested 900-second bound. Source/evidence assessment completed at 03:49:52 UTC; report preparation followed within that bound.
- Independent Astra review, with no nested agents, provider dispatch, repository edits, build, install, test execution, commit, or push. The only deliverable written is this external report. This was not a whole-repository or security review.

Root `CLAUDE.md` and its `AGENTS.md` adapter were read. A filesystem check of repository ancestors and the scoped source/test ancestors found no applicable `CONTEXT.md`. Source authority came from the controller dossier at `/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28`: the current-state handoff, approval packet, RP01 source/API and diagnostic reviews, UP01 repaired-provenance review, paid-phase review, AdaBasic completion/bounds addendum, Karda R2, CardaLog R2/config R2, and PasCard B05/RB and applied structural-compatibility reviews. Their runtime results are prior review evidence, not executions by this reviewer.

**Exact composition and merge evidence.**

Independent Git comparisons found the following exact equality. These comparisons include the full named source/test/example trees, not only the files called out in the handoff.

| Final component | Reviewed reference | Result |
|---|---|---|
| PasCard `src/pascard`, `test/pascard`, `examples/pascard` | `a6ca07392f739c47e35081d5cb082a3babcc58e8` | No differences |
| AdaBasic corresponding trees | `969d5ef5acd98749e6a06bb28bb5a7566dd8fe94` | No differences |
| Karda corresponding trees | `50c3ccbade77ab0761757920645e27247c276ad7` | No differences |
| CardaLog corresponding trees | `ee3f54085858f0ad95faec7b2d816faba3499837` | No differences |
| Shared `src/backend` and `src/kernel` | composed `d87afcd8a` | No differences |
| `src/cps`, `src/uplc` | repaired UP01 `93347f504` | No differences |
| Paid fragment ML/MLI and focused test | `07d8facbb` | No differences |
| `src/common`, `src/family_driver`, `src/family_evidence`, driver tests | RP01 plus stage diagnostics `1fce99ef4` | No differences |
| `test/family` and scoped installed R1/driver boundary scripts | `1fce99ef4` | No differences |

All family-example source files with the respective language extensions also equal their reviewed lane versions: 12 PasCard, 13 AdaBasic, 13 Karda and 15 CardaLog files. These are source-file counts, not additional enrolled routes. Each lane tip already has exactly the final CPS/UPLC sources and the inspected shared builder, compiler and paid-fragment sources. Thus the composition does not silently replace the shared provenance dependency under a reviewed frontend. CABOL, batch, LSP and backend input-interface adaptations also equal repaired UP01.

The checked merge sequence is `cfcf2a306` (shared/three frontends), `cf3c374fe` (RP01), `6ad04dffe` (CardaLog config), and `33e070788` (PasCard).

1. **RP packet conflict:** both parents share the same 130,164-byte packet prefix at merge base `38b7d441f152f7e2e5f8a5fad817e6ef26f4e9f5`. Each parent's entire appended suffix occurs byte-for-byte in the merged packet. Both complete parent line sequences are retained in order. The final packet equals the `cf3c374fe` resolution. Neither approval append was lost.
2. **PasCard PC03 conflict:** the complete final `test_pc03_installed_api.ml` equals the approved `a6ca07392` file. At lines 35–37 it retains Lower `b77c16ebed4391b52a2b7e254b2893ee`, Pascard `374cc50e0d31225fd8e8cfbef6d318ef`, and unchanged Surface_bridge `cccb474bea8a15b423e51365169cf088`, with the approved dependency comment. No extra pin or assertion change was introduced by this resolution.
3. **Makefile composition:** although its final content differs from both RP merge parents, it is exactly the controller parent's Makefile plus one separator newline and the reviewed RP D123 target block. This is ordinary additive composition, not an additional source conflict repair. The bounded install/suite commands, `-j 1`, sequential OUnit and all three appended diagnostic controls remain.

Git's final combined diff cannot reconstruct every historical conflict prompt. The evidence above verifies the actual resulting bytes and reported decisions; it does not infer historical conflict absence solely from an empty combined diff.

**Runtime invocation and final CLI interaction.**

The actual implementation is `src/family_evidence/cabol_family_evidence.ml`, not a similarly named test seam. Its private-output payload and constructor at lines 238–255 and 357–379 bind `absolute_path`, `route_cwd` and `argv_token` together. The token must be the accepted slot leaf, without path components or control bytes, and the absolute path must equal the directory/leaf join. Instantiation at lines 740–810 revalidates the accepted slot/profile, rejects duplicate or missing bindings and mixed output directories, tracks output ownership by absolute path, and expands the leaf into argv. `Invocation.cwd` remains `string option`; no-output profiles retain `None`.

The production D1 adapter forwards all three labels and the optional cwd. `driver_d1_core.ml:686` retains random, exclusive private root/route reservation and mode/identity checks. Source and file-input bindings remain absolute. At lines 1234–1285, outputs retain absolute ownership paths; D1 accepts `None` only with zero outputs, or the exact reserved directory with outputs. The only argv substitution remains resolution of the executable. `Entry.cwd` resolves no-output entries to the captured caller directory. D2 at `driver_d2_core.ml:990–991` passes that entry cwd into the common child-spawn implementation. It does not change the driver's parent cwd.

The production registry at `cabol_family_evidence.ml:845–884` supplies the same five leaves and public compile flags to all four frontends. I traced their final public branches:

| CLI | Actual compile call preserving the supplied output token |
|---|---|
| `src/pascard/pascard_main.ml:408–416` | `Pascard.compile_file ~output_file:profile.pretty profile.source` |
| `src/adabasic/adabasic_main.ml:508–511` | `Adabasic_canonical_cli.compile_source_for_output ~output_file:profile.pretty ~filename:profile.source` |
| `src/karda/karda_main.ml:586–600` | `Surface.compile_located_for_output ~path:profile.source ~output_file:profile.pretty` |
| `src/cardalog/cardalog_main.ml:462–470` | `Cardalog_tooling.compile_public_structured ~input_file:profile.source ~output_file:profile.pretty` |

Their owning route adapters carry that token to map construction and publish the five returned artifacts to those requested destinations. The inspected mapped paths do not replace `out.uplc` with a resolved private path before backend map generation. Alias/preflight checks use the child's actual directory while the source remains absolute. The backend at `src/backend/compile.ml:218–244` uses `source_map_locs.output_file` directly. The test's `map.file = "out.uplc"` assertion therefore checks the intended composed behavior rather than repairing a map after compilation.

**Diagnostics, origins and compatibility.**

The final common C source equals the independently reviewed stage-only `1fce99ef4` change. The diff records the failing spawn/setup operation and session-confirmation observations, preserves the existing success predicate and cleanup decisions, and restores the recorded result into errno before raising. It adds no retry or relaxed session check. The historical ESRCH failure's stage and cause remain unknown; this review makes no root-cause-fixed claim.

The final evaluator seam at `test/family/live_d123_composition_seam.ml:417–493` retains exact input, argv, cwd, streams, status and failure message before temporary-input cleanup. Missing/non-executable/format failures remain tool-unavailable. Spawn, timeout, output-limit, supervision, cleanup and invalid-request failures remain execution errors; signals remain execution errors even with unit stdout. Only a normal exit is eligible for the existing accept/reject classification. These sources equal the reviewed RP01 diagnostic tip. Diagnostic records remain separate from sealed artifact comparisons.

UP01's approved public `Uplc_ast.term.TLocated` constructor remains at `src/uplc/uplc_ast.mli:152`. Exhaustive external clients must unwrap it and rebuild. This is an already approved compatibility delta, not a new API finding. Codegen at `src/uplc/codegen_textual.ml:247` inherits the nearest CPS origin and attaches it to variable leaves. The retained-use identity repair at `src/uplc/optimize.ml:24–46`, transparent printers/reference evaluation, and exact filename qualification at `src/backend/compile.ml:187–205` remain unchanged from the reviewed shared code. PasCard's UPLC normalizer includes the approved unwrap case at `test_l_p2_properties.ml:226`; AdaBasic's halt replacement preserves wrappers at `basic_ir.ml:1114`. No merge drops a coordinated walker adaptation.

The paid core at `src/backend/residual_sc_fragment.ml:5431` still receives separate loop, projection, filter, sum, threshold and overflow sites. Its raw pseudo-lambda/function structure remains intact; child success fragments retain their own origins. The null/bound/projection ordering and public fragment MLI are unchanged from the approved paid repair. Since every lane is composed against these same bytes, no new phase-signature or origin-policy mismatch is introduced here.

CardaLog's mapped output-context optimization takes precedence at `residual_sc_narrowing.ml:1792`. Only unmapped resolved `Residual` reads the private request; other unmapped modes retain O1. The domain-local helper restores its prior value with `Fun.protect`. The final public mapped route therefore does not acquire the earlier rejected Fixture_residual config behavior.

Public D1/R1 handles remain abstract; the driver cores are embedded behind their MLIs by the existing Dune preprocessing, and the D123 composition executable remains a private, uninstalled seam. Required RP01 constructor labels and cwd accessors are the approved source-client rebuild boundary. Exact lane equality establishes no extra merge-induced FE API delta; it does not establish binary CMI stability.

The approved PasCard test reconciliations remain intact, including strict same-source raw program equality, location-only mutation rejection, transparent cross-source plan comparison, and operation-sensitive controls. No repeated approval stop is needed for those decisions. Karda's `c74fed19dcd48ad145ebf5783a1280f3206d5692` changes only three test/golden files relative to `d87afcd8a`; it is absent from this pinned tree. Its application/full gate and separate independent review remain separate from this source verdict. The controller packet now also records `K-CMI-REBUILD-01` for exactly Fc05_cps and Smoke. This review neither repeats that measurement nor broadens it to API growth, blanket CRC changes or reuse of old compiled objects.

**Final gate source and evidence limits.**

The actual gate in `test/family/test_live_d123_composition.ml:1376–1457` archives the staged candidate tree, builds its own four installed commands with `-j 1`, checks a tree/binary-hash closure marker, and writes the candidate receipt. The full40 path loads that archive's census and uses its installed commands. Source/profile and executable checks remain active. The generation loop at lines 606–757 attempts all 40 routes, keeps the required 568 vectors per generation, records every mismatch and seals distinct R5 generations. `cabol_family_evidence.ml:3495–3515` still rejects artifact differences rather than normalizing them. The inspected gate sources match RP01 exactly; the source change being qualified now is the final frontend composition.

During this review the controller's final install completed. I independently checked the saved log hash, the installed executable symlink targets, and exact `_build/default` copies for the evidence module, D1/D2/D3 cores, common C source, backend compiler/paid fragment, UPLC optimizer and all four CLI sources. All inspected production source copies match. The two sampled test-source copies were absent, as is consistent with an install-only build; no final test executable attribution or test pass is inferred from that install.

| Evidence read, not rerun | Exact result and limit |
|---|---|
| Final install at `33e070788`: `timeout --kill-after=30s 900s dune build -j1 @install` | Exit 0, 250.093 seconds. Log SHA256 `c39d7a98d102fd510a1a291f8fb2652189988be1903bca9d393916415fd121ac` verified. Supports the controller build result, not an independent rebuild. |
| Earlier RP01 at `634bd36de`: `timeout --kill-after=30s 3300s make test-live-d123-composition` | Full40 subgate reports 40/40, 80 cases and 568 vectors per generation, zero mismatch. Overall suite remains 31/32, command exit 2. It used older FE source and does not qualify this composition. Log SHA256 `a18a8b03b61ca206aae3bf593ddef8c49925f00acaa20f6d26891ee32b47163a` verified. |
| Stage-labelled `1fce99ef4` R4 FC04 plus three controls | Exit 0, 4 selected/28 skipped, outer 239.064 seconds; OUnit 230.53 seconds. Log SHA256 `65bfe72e9a1681b2bf2a327739b1b1bce290aa9a2dbbc2b59f7f30e34b4a652b` verified. No failure recurrence or cause-fix inference. |

The final actual-four-FE full40 gate remains required after the controller's shared gates. Its result must identify the final candidate tree and installed closure, including any subsequently integrated test-only Karda patch. Separate final lane/API/artifact gates retain their own status. None is converted into a source defect without a concrete counterexample, and this source approval does not waive any of them. No publication/map refresh or validated Flat qualification follows.

**Independent checks performed.**

- `git status --short` returned no output at entry and repeated source-integrity checks; `git rev-parse HEAD` returned the exact commit above.
- `git diff --name-status <reviewed-tip> 33e070788 -- <scoped paths>` produced the empty comparisons recorded in the table. Python byte comparisons of Git blobs verified packet suffix preservation, PC03 equality, the exact Makefile concatenation and all 53 language-family example source files.
- `git diff --check d87afcd8a 33e070788 -- src test scripts/test/family Makefile` and `git diff --check 1fce99ef4 33e070788 -- src test scripts/test/family Makefile` both exited 0.
- An initial unrestricted `git diff --check d87afcd8a 33e070788` exited 2 solely on whitespace in archived review text, patch context and a preserved review log. Those are not compiler/driver defects. No archived evidence was rewritten to make that check green.
- Python read-only checks verified the three saved execution-log SHA256 values and the inspected build-source equality. No compiler, driver, evaluator, lane suite, full40 suite or installed-client runtime was executed by this reviewer, as requested.

**Concurrent controller update, verified at 03:52:38 UTC.** During report preparation the worktree advanced to clean `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`, with parents `33e070788` and `c74fed19d`. `git diff --name-status 33e070788 HEAD` contains exactly `test/karda/audit_fc05.json.golden`, `test/karda/audit_fc05.text.golden`, and `test/karda/public_compile_profile_suite.ml`. `git diff --name-status 33e070788 HEAD -- src` is empty. The equality table and review verdict remain pinned to the requested `33e070788`; the controller's descendant has identical production source. This update records the integration, without replacing the separate Karda test/API review or claiming its full gate passed. I made no worktree changes.

**Disposition: APPROVE SOURCE COMPOSITION ONLY.** No code change is requested. Preserve the pending final gate and the separate Karda evidence boundaries when reporting campaign completion.

verdict: REVISE
# REWARDING accept cost-harness review

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed exactly `git diff c4dea8dba..HEAD`, the single commit
`f307f6020f7574106855704e75947d54c2753dab` on `family/rewarding-accept`.
The base is `c4dea8dba705b8f47e2060a8fff413d3763e9890`.
Read the supplied work order, author's final report and relevant harness,
language boundary, test and census code. The worktree was initially clean.

The requested value checks pass. One integration regression requires revision:
the four new examples enter the existing family census without inventory rows,
breaking `test-family-contract-coverage-audit`, which `make test` invokes.

All independent probes and their outputs are under:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/rewarding-probes/
```

Below, `P` means that directory; `T` means its ancestor `scratchpad/takeover`.
`commands.json`, `extra-commands.json`, `guard-search-commands.json` and
`trace-kind-commands.json` retain executed argument lists and exit statuses.
The only repository change made by this review is this dossier. No commit.

## Programs

All five use a real REWARDING boundary and a condition that can fail.
The four new programs are small and follow the current language idioms.

| Language | Program | Purpose and condition |
| --- | --- | --- |
| CABOL | `test/contracts/blaster_stake_credential_key_hash_accepts_theorem_test.cabol` | `SCRIPT-PURPOSE. REWARDING.`; match `CURRENT-STAKE-CRED` as constructor 0 and compare its key hash with the redeemer's expected hash. |
| PasCard | `examples/family/purpose/rewarding.pascard` | `purpose rewarding;`; `require Context.RewardCredIs(target)`. |
| AdaBasic | `examples/family/purpose/rewarding.abas` | `REWARDING CONTEXT Ctx`, `WITH PAYLOAD AS RewardPayload`; `REQUIRE REWARD_PAYS_TO_KEY(...)`. The small record/payload wrapper is required by this route. |
| Karda | `examples/family/purpose/rewarding.karda` | `PlutusV3.rewardingValidator[BeneficiaryDatumV1.BeneficiaryDatum;claimReward]`; require the credential's beneficiary in `tx\`signatories`. |
| CardaLog | `examples/family/purpose/rewarding.clog` | `claim(script_context(Tx, _Redeemer, rewarding_script(_Cred)))`; `tx_signer(Tx, pkh(...))`, with the required `signatories_of(1)` traversal declaration. |

The purpose syntax agrees with the existing examples cited in the new comments
and with the rewarding examples embedded in `test/pascard/test_xr_rewarding.ml`,
`test/adabasic/test_xr_rewarding.ml`, `test/karda/test_karda_rewarding_route.ml`
and `test/cardalog/test_locked_purpose.ml`. In particular, Karda's credential
record is the route's declared representation, not an invented datum wrapper.

Independently ran one search per suffix:

```sh
rg -i -n rewarding examples test -g '*.cabol'
rg -i -n rewarding examples test -g '*.pascard'
rg -i -n rewarding examples test -g '*.abas'
rg -i -n rewarding examples test -g '*.karda'
rg -i -n rewarding examples test -g '*.clog'
```

Results are `P/search-{cabol,pascard,abas,karda,clog}.stdout`. CABOL has existing
REWARDING programs. The suggested `current_stake_accepts` sibling has only
`ACCEPT` in its procedure, so choosing the key-hash sibling is justified.
The preexisting matches in the other four suffixes describe rewarding gaps in
comments, spending shells, omitted endpoints or library-only translations;
I found no existing standalone program declaring the needed rewarding entry.
For example CU-083 PasCard explicitly retains spending; CU-161 AdaBasic records
a spending shell; CU-115 Karda has no registered rewarding entry; CU-083
CardaLog records the missing purpose vocabulary. Embedded OCaml test source
templates exist and support the idiom, but are not standalone manifest inputs.
This supports adding the four examples; it is not a claim that every existing
source containing the word “rewarding” fails compilation.

## Contexts

Let `H = 0x72` repeated 28 bytes and `X = 0x78` repeated 28 bytes. Every accepting
context is `Constr 0 [TxInfo, Redeemer, Constr 2 [Constr 0 [B H]]]`.
`TxInfo` is constructor 0 with exactly 16 fields, matching
`src/common/plutus_v3.ml`: lists at 0/1/2/5/8/13, maps at 4/6/9/10/12, integer fee
at 3, interval at 7, a 32-byte transaction ID at 11, and Maybe amounts at 14/15.
The interval has a closed finite lower bound of 0 and positive-infinity upper
bound. The withdrawal map is empty. These are structurally well-formed V3 Data
fixtures; they are not submitted ledger transactions.

| Case | Redeemer | Signatories | Condition control |
| --- | --- | --- | --- |
| CABOL | `Constr 0 [B H]` | `[H]` | Replace only the ScriptInfo credential's hash with `X`. |
| PasCard | `I 0` | `[]` | Replace only the ScriptInfo credential's hash with `X`. |
| AdaBasic | `Constr 0 [Constr 0 [B H]]` | `[H]` | Replace only the ScriptInfo credential's hash with `X`; retain the payload. |
| Karda | `I 0` | `[H]` | Replace only TxInfo field 8 with an empty list. |
| CardaLog | `I 0` | `[H]` | Replace only TxInfo field 8 with an empty list. |

Each purpose control replaces only the whole ScriptInfo with well-formed
Spending `Constr 1 [Constr 0 [B txid, I 0], Constr 1 []]`; TxInfo and redeemer
remain equal. Independently inspected the helpers and asserted the structural
types, tags, lengths and control differences. Evidence:
`P/context-shapes.json`, `P/contexts.json`, and `P/extra_probes.py`.

All controls reject under the fixed evaluator at an error term, not a faulty
builtin. The original round-2 UPLC error sites are:

| Language | Purpose control | Condition control |
| --- | --- | --- |
| CABOL | `rewarding-cabol.uplc:319:69`, Rewarding tag check | `:279:69`, key-hash comparison |
| PasCard | `rewarding-pascard.uplc:66:76`, Rewarding tag check | `:42:155`, byte equality |
| AdaBasic | `rewarding-adabasic.uplc:98:77`, purpose preamble | `:54:235`, reward-key predicate |
| Karda | `rewarding-karda.uplc:168:254`, purpose tag | `:101:507`, signer requirement |
| CardaLog | `rewarding-cardalog.uplc:230:59` | `:230:59` |

CardaLog uses one final failure site. Additional diagnostic copies tracing
Boolean conditions distinguish its controls: spending fails `ll_r_44_6420`
(ScriptInfo tag equals 2); missing signer reaches the empty signer loop with
its initial satisfaction accumulator false. The accepting context reaches the
byte-equality true branch. See `P/cardalog-condition-*.stderr` and
`P/cardalog-trace-conditions.uplc`. These trace copies are diagnostic evidence;
the verdict and cost tables below use original compiler output.

## Values: compiler/evaluator combinations

Evaluators are named by absolute executable path, since both report version
0.2.0:

- **FIXED**: `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
- **OLD**: `/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`.

`P/value-summary.json` also records evaluator SHA-256 digests, compiler paths
and digests, UPLC digests, declared verdicts, original error sites and costs.
Round 2 uses `T/bin-staging-r2a`; base uses `T/bin-staging-r1`.

Executed the following matrix and expectation commands for each combination,
with the five explicit `--case rewarding-<language>` arguments on both commands:

```sh
python3 -B scripts/cost/guard.py matrix --bindir BINDIR --pluc EVALUATOR \
  --out P/LABEL.json --work P/LABEL-build \
  --case rewarding-cabol --case rewarding-pascard --case rewarding-adabasic \
  --case rewarding-karda --case rewarding-cardalog
python3 -B scripts/cost/guard.py expect P/LABEL.json \
  --case rewarding-cabol --case rewarding-pascard --case rewarding-adabasic \
  --case rewarding-karda --case rewarding-cardalog
```

`P/rerun.py` contains the concrete paths and commands. Mutation depth was the
normal default, 8, so these are the complete selected matrices, including
purpose and mutation rows. Each matrix command exited 0 without experiment
errors. The declared results are:

| Language | Round 2 / FIXED (`r2-fixed`) | Round 2 / OLD (`r2-old`) | Base / FIXED (`r1-fixed`) |
| --- | --- | --- | --- |
| CABOL | accept; both controls reject/check | reject/check; both controls reject/check | accept; both controls reject/check |
| PasCard | accept; both controls reject/check | accept; both controls reject/check | accept; both controls reject/check |
| AdaBasic | accept; both controls reject/check | accept; both controls reject/check | accept; both controls reject/check |
| Karda | accept; both controls reject/check | reject/check; both controls reject/check | accept; both controls reject/check |
| CardaLog | accept; both controls reject/check | reject/check; both controls reject/check | accept; both controls reject/check |
| `expect` exit | 0 | 1, names precisely the three failing accept rows | 0 |

Independently reran every declared row directly using the corresponding
evaluator with `--trace --costs-stdout UPLC --arg CONTEXT`; raw files are
`P/{r2-fixed,r2-old,r1-fixed}-rewarding-<language>-{accept,reject}.<context>.{stdout,stderr}`.
Fixed-evaluator check rejection exits 6; old-evaluator check rejection exits 1;
accepted evaluations exit 0 and return exactly unit. The harness correctly
classifies both evaluators' check failures.

Accepted-run execution costs (CPU / memory):

| Language | Round 2 / FIXED | Round 2 / OLD | Base / FIXED |
| --- | ---: | ---: | ---: |
| CABOL | 20,785,013 / 80,215 | rejects | 10,627,102 / 38,953 |
| PasCard | 7,299,133 / 27,413 | 7,299,728 / 27,413 | 7,299,133 / 27,413 |
| AdaBasic | 12,182,572 / 45,766 | 12,183,167 / 45,766 | 12,182,572 / 45,766 |
| Karda | 29,584,616 / 114,676 | rejects | 18,580,952 / 66,261 |
| CardaLog | 26,905,485 / 106,416 | rejects | 13,797,047 / 51,740 |

Why the old evaluator differs, one sentence per language:

- CABOL: the round-2 preamble kind-tests `v3_scriptInfo_3219`, whose Rewarding constructor tag 2 the OLD evaluator misclassifies as list, and rejects at original UPLC `330:69`.
- PasCard: this `RewardCredIs` route contains no `chooseData`, so it unwraps and tag-checks Rewarding with `unConstrData` and accepts under OLD.
- AdaBasic: this residual rewarding route also contains no `chooseData`, so its direct constructor/tag decoding accepts under OLD.
- Karda: the round-2 boundary kind-tests `lk_shape_head_12_7729`, the ScriptInfo field, and OLD misclassifies tag 2, rejecting at original UPLC `172:229`.
- CardaLog: the locked head kind-tests `ll_r_28_6407`, the ScriptInfo field, and OLD misclassifies tag 2, causing the final boolean policy to fail at original UPLC `230:59`.

Confirmed those scrutinees with trace-only copies of the three original scripts
(`P/trace_probes.py`, `P/*-trace-kinds.stderr`). A separate minimal
`chooseData (Constr 2 [])` branch-index probe returns integer 0 under FIXED and
integer 2 under OLD (`P/{fixed,old}-choose-tag2.stdout`). The two accepting
residual routes exercise rewarding semantics but do not themselves test the
new kind-discrimination behavior. No round-2 accepting-context compiler defect
was found with FIXED.

## Guard mode and tests

`expect` correctly checks each selected case's manifest-declared accepting and
rejecting rows. It reports the case and row for a verdict mismatch (exit 1),
and refuses missing/failed cases, missing declared rows and invalid verdict
cells (exit 2). Passing declared verdicts exit 0. Purpose and mutation rows
have no declared expectation. It shares matrix indexing, experiment-failure
and verdict/kind validation with `equal`; the only existing helper change is
the diagnostic label parameter. The implementation is bounded and consistent
with the existing modes.

The new tests cover a passing case, a rejecting accept row, an accepting reject
row, missing rows, compile failure, unknown cases and unreadable input. A fake
compiler/evaluator matrix exercises the real command path, following the
existing harness style. The other new tests cover context shape and recipe
structure.

There is no `test-cost-scripts` target and no cost unittest command in the
Makefile. Used the existing command documented in `USAGE.md:740`, with FIXED's
directory first on PATH, bytecode disabled, and TMPDIR under `P/tmp`:

```sh
python3 -B -m unittest discover -s scripts/test/cost
```

**96 tests passed**, exit 0 (`P/unit-tests.{stdout,stderr}`). Independently
probed the `expect` CLI using variants of the freshly produced FIXED matrix:
pass exits 0; flipped accepting/rejecting rows each exit 1 and name the row;
missing case, missing accept row, failed case and invalid rejection kind each
exit 2. See `P/guard-{pass,bad-accept,bad-reject,missing-case,missing-row,failed-case,invalid-kind}.*`.
These deliberate matrix edits test the guard, not validator correctness.

## Make target

`Makefile:1451-1474` declares `.PHONY`, supplies `##` help, and uses the same
`mktemp -d`, `&&` chain and exit-status-preserving EXIT trap as
`test-cost-fixture-matrix`. It invokes installed `_build/install/default/bin`
compilers, uses `pluc` from PATH, selects exactly the five cases in matrix and
expect, and adds no dependency to `make test`. `make -n --no-print-directory
test-cost-rewarding-accept` and `make -s help` both exited 0; captured outputs
are `P/target-dry-run.stdout` and `P/make-help.stdout`.

The target has no bindir override. As explicitly permitted by the review
request, ran its equivalent matrix/expect commands with the round-2 bindir and
FIXED evaluator; both exited 0. Did not install or replace repository binaries
or execute the hardcoded target against an unknown `_build` state.

## Side effects

Searched Makefile, scripts/ and test/ for glob, recursive traversal, directory
enumeration, tracked-file inventory and example paths. Evidence includes
`P/side-effect-search.txt` and `P/enumerations.txt`. Relevant hits and effects:

| Consumer / hit | Picks up the four files? Effect |
| --- | --- |
| `scripts/test/family/check_family_contract_coverage.py:1134-1172,1258-1275` | **Yes.** `git ls-files` plus the all-examples frontend-extension filter includes all four; archive fallback recursively does the same. Existing inventory has 154 rows, expected inventory becomes 158. Audit now exits 2 with `SOURCE-ROWS`. |
| Same checker `:1748-1761`, evidence-coverage traversal | No: restricted to `examples/family/contracts/<contract>/<language>`. |
| `Makefile:231,312-313,368-379` | Census audit/completeness/generation consumers inherit that inventory failure; `make test` invokes the audit. This is a regression even though the new rewarding target itself is intentionally outside `make test`. |
| `test/family/dune:46` | Yes, as `source_tree ../../examples/family` dependencies for `test_portfolio`; expands sandbox inputs and invalidates the dependency, but does not itself execute the new files. |
| `test/family/test_portfolio.ml:713-721` and `test/family/emit_cell_evidence.ml:444-458` | No: their runtime enumeration root is `examples/family/contracts`. Portfolio's other scan (`:1041`) is `examples/<language>/shared_*`. |
| `scripts/test/family/check_language_sample_parity.py:149-173` | No: recursive/native scans use `examples/<language>`, supplemental globs use `examples/family/contracts/*/<language>/*`. |
| `scripts/test/family/route_sweep.py:73-90` | No: reads the existing corpus `coverage.jsonl` artifact list; no general examples glob. |
| `Makefile:452-455` (`compile-examples`) | No: recursive examples search selects only `.cabol`; no CABOL file was added. |
| `Makefile:572-574,591-593,616-619,639-641` | No: language example suites glob only `examples/{pascard,adabasic,karda,cardalog}/*.<suffix>`. |
| `test/pascard/dune:34-38,337-355,540-555,766,840`; `test/adabasic/dune:510,523,709`; `test/karda/dune:18-23,256,272,288,305,411`; `test/cardalog/dune:11,226,570,584,602,626` | No: their globs/source trees cover native language directories, family contracts or the idiomatic corpus, not `family/purpose`. |
| `test/adabasic/test_adabasic.ml:5898`; `test/pascard/test_installed_elements_client.ml:279` | No: native AdaBasic source enumeration and native PasCard artifact-cleanliness scan, respectively. |
| `scripts/check_golden_uplc.sh:47,67` | No: walks existing golden `.uplc` files and resolves `.cabol` sources; new files have neither suffix. |
| `scripts/test_example_sourcemaps.sh:13,26`; `scripts/update_all_sourcemaps.sh:125` | No: enumerate tracked `.uplc` / `.uplc.map`, not source-only frontend examples. |
| `scripts/check_golden_sourcemap_candidates.py:340`; `scripts/nest_scriptcontext_linkage.py:441` | No: the candidate audit recursively selects `.pretty.uplc.map`; the manual linkage migration's recursive path accepts only `.ml`, `.cabol`, `.md` and `.cpy`. |
| `scripts/test/midnight_unlowered_guard.sh:50` | No: globs only `examples/midnight/*.cabol`. |
| `scripts/test_opt_differential.sh:32-58`, `scripts/test_pluc_integration.sh` | No additional value cases: the differential delegates to the fixed integration fixture list. The examples cleanliness check still passes for committed new files. |
| `scripts/generate_family_site_portfolio.py:180,235` | No: scans only the family contracts tree and explicit native samples. |
| `scripts/test/family/gap_census.py:104-112`, `register_draft_rewrite.py:209`, corpus normalization/rebaseline scripts | No: confined to the CU corpus / explicit supplied corpus files. |
| `scripts/test/family/check_locked_surface_migration_ledger.py:1828` | Historical inventory reads a pinned census revision, not the new HEAD files; its gate is also explicitly retired from `make test`. |
| `scripts/test/family/check_glm_dispatch_docs.py:556-572` | Tracked inventory sees the paths, but the Markdown filter discards them. |
| `scripts/contract_review/contract_review.py:304-316` | Yes: the review UI lists tracked contracts by all five language suffixes, so the four examples become reviewable. This is an inventory addition, not a failing gate. |
| `scripts/cost/{manifest,guard,measure}.py` | Intentionally includes five additional manifest cases in default runs; explicit unrelated case selections stay unchanged. |

Reproducer, no build:

```sh
python3 -B scripts/test/family/check_family_contract_coverage.py --audit
```

Result: `AUDIT-ERROR: SOURCE-ROWS`, exit 2 (`P/coverage-audit.stdout`). An
independent read-only control changes only the inventory input by removing the
four new paths: `source_rows` passes with 154 entries and the complete audit
passes, exit 0 (`P/coverage-control.json`, `P/coverage-audit-control.*`,
`P/trace_probes.py`). No checkout files were removed or changed for this control.
Also ran the census unit tests `CensusTests.test_audit` and
`CensusTests.test_inventory_attacks`: the two-test command exits 1 with one
failure and one error, both caused by `SOURCE-ROWS`
(`P/census-unit-tests-command.json`, `P/census-unit-tests.stderr`). The latter
test also pins the old source/showcase counts, which need updating with the
inventory.

## Findings and required changes

**R1 — existing integrated census gate breaks (required).** The new files are
in the census-owned examples tree, but the commit does not register them.
This is the only required revision. Preserve the census's inventory checks and
existing semantic/qualification claims.

1. **`test/family/family_contract_coverage.json`:** add the four
   `examples/family/purpose/rewarding.{abas,clog,karda,pascard}` source rows,
   recording their real byte lengths and SHA-256 digests as unqualified `L0`
   showcase sources with no FC policy/variant or qualification claim; retain
   sorted positional IDs and remap existing source-ID references to the same
   source paths. Update `inventory_assertion` to include the four new sources
   and one additional showcase per language. Do not change the 40
   implementations, 32 cells, semantic expectations or existing source bytes.
2. **`scripts/test/family/test_family_contract_coverage.py`:** update
   `test_audit` and `test_inventory_attacks` to expect 158 total source rows,
   showcase counts PasCard 46 / AdaBasic 19 / Karda 8 / CardaLog 18, and the
   corresponding report text. Keep the stale-cache, source-path and other
   rejection assertions intact. Refresh the nearby inventory-count comment.
3. **Existing generated census views:** regenerate the C32 sections with
   `python3 -B scripts/test/family/check_family_contract_coverage.py --generate`
   after the manifest fix. The affected view files are
   `lode/language-family/FAMILY-CONTRACT-COVERAGE.md`,
   `examples/family/{README,PORTFOLIO,DEFECTS,EXPOSE}.md`, and
   `examples/family/contracts/{FC00-always-accept,FC01-vesting,FC02-hello-owner,FC03-multisig-threshold,FC04-nft-mint-one-shot,FC05-vault-claim-cancel,FC06-htlc-hashlock,FC07-gift-simple}/{SPEC,STATUS}.md`.
   Preserve manual prose and qualification levels. Require `--audit` and
   `--check-generated` to exit 0 afterward.

These are required follow-up edits, not edits performed during this review.
They extend beyond the author's original no-lode/test-outside-cost write
scope, so the controller should assign that bounded integration correction.
No compiler, validator-condition, context, guard-mode or Make-recipe revision
is required by the evidence gathered here.

## What I did not check

No Dune, Lake, build, full `make test`, full corpus compile, release
qualification, compiler-source audit or on-chain submission. Did not rerun
unrelated language suites, route sweeps, published-artifact comparisons or
proof jobs; side effects there were assessed from their actual selection
logic. Did not run the hardcoded Make target against repository `_build`
binaries; used the permitted equivalent commands. Did not treat the OLD
evaluator as correctness authority or traced/modified UPLC as cost evidence.
Did not modify the proposed change, apply the required census fix, commit,
push, or write outside the requested dossier and probe directory.

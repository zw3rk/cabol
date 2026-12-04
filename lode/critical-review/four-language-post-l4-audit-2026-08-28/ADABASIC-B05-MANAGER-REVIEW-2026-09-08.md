# AdaBasic B05 review — preserved pre-repair evidence

## Snapshot

- Expected lane tip: `ff09115d6`.
- Previous bounded review ended at its 1200-second outer timeout before it wrote a report.
- Complete raw evidence: `/private/tmp/cabol-completion-20260908/adabasic-agent.log` (inspect only targeted ranges).
- No worktree edits were made by that review.

## Verified findings carried forward

- Production parameter-span attribution is blocking completion.
- The focused source probe around raw-log lines 11130–11165 showed FC05 `claim` parameter 0 mapped to target line 2 instead of its declaration; repeated uses also disagreed; all three context entries mapped to `2:1`.
- The repaired exhaustive `TLocated` walker appeared correct.
- `make test-adabasic` failed only on the installed raw `Basic_ir.cmi` byte-hash expectation.
- AB07 explicitly approves replacing that hash assertion with the 29-name CMI inventory, all seven complete inferred interfaces, `.mli` identity, byte/native source clients, and private-import negative checks. No other protected expectations are approved to change.
- Golden fixtures passed `86/86` unchanged.
- Example source maps passed `83/83` unchanged.

## Authorized next action

- Dispatch one bounded B05 repair to GLM in this isolated AdaBasic worktree.
- Fix real source binding/use attribution on shipped routes, including repeated parameters.
- Add positive and negative tests that assert true declaration/use source coordinates.
- Preserve public source APIs and implement only the AB07-approved test-boundary update.
- Do not refresh goldens or example maps.
- ACL: `src/adabasic/**` and `test/adabasic/**` only.

## Pre-dispatch manager confirmation

- `git rev-parse HEAD`: `ff09115d6d23a48f84f0f627f14dd8d8d4f85af2`.
- Branch: `family/adabasic-cps-spans-r1`.
- `git status --short`: empty (clean snapshot).
- No applicable `CONTEXT.md` exists in the worktree. `CLAUDE.md` and the controller `.grok/skills/glm-lane/SKILL.md` plus both referenced protocol files were read.
- A limited installed public-route probe reran `Adabasic_canonical_cli.compile_source_for_output` for canonical FC05 `claim.abas` and decoded its shipped source map. It reproduced the blocker:
  - `adabasic_parameter_0`: `2:1, 9:9, 9:9, 14:1`; declaration is line 4.
  - `adabasic_parameter_1`: `2:1, 16:1, 16:1`; declaration is line 5.
  - `adabasic_parameter_2`: `2:1, 16:1, 16:1, 16:1, 16:1`; declaration is line 6 and its semantic use is line 17.
  - `ctx`: `2:1, 2:1, 2:1`.
- Existing `test_ox_b05_cps_spans.ml` proves the extracted private FIFO helper but public FC01/FC03/FC05 route assertions require only nonempty maps and correct filenames. They do not assert exact source declaration/use coordinates.
- No broad test suite was rerun before repair.

## Work order

- Materialized: `/private/tmp/cabol-completion-20260908/adabasic/WO-ADABASIC-B05-SOURCE-COORDINATES-R1.md`.
- Base is the clean exact tip `ff09115d6d23a48f84f0f627f14dd8d8d4f85af2`.
- It requires shipped-public-route red/green coordinate tests, independent declaration/use expectations, a moved-coordinate control, byte-identical UPLC, and the exact AB07 interface/client/private-module boundary.
- It forbids golden/map refreshes, public helper CMIs/APIs, and all writes outside `src/adabasic/**` plus `test/adabasic/**`.

## GLM dispatch

- Controller wrapper: `/Users/angerman/Projects/zw3rk/cabol/.grok/skills/glm-lane/scripts/glm-bounded-sync.sh` around `glm-dispatch.sh --sync`.
- Bounds: 1200-second GLM timeout inside a 2400-second outer process.
- Prompt: read the absolute WORK ORDER path; no `--wo`, `--attach`, worktree copy, `--max-turns`, or shared launcher was used.
- The sandbox denied the wrapper's initial `/bin/ps` PGID query before ZCode started. A shell-local compatibility function supplied the job-control PGID and used `kill -0` for group-liveness checks; the controller scripts themselves were not modified.
- The one authorized GLM repair dispatch then ran for about 11 seconds and exited `1` before reading or implementing the work order.
- Exact ZCode error: `Error: attempt to write a readonly database (traceId: 8677c064-eaec-4d53-ab4f-85fbb11a3dca)`.
- GLM log: `/private/tmp/cabol-completion-20260908/adabasic/b05-glm-r1/adabasic.log` (92 bytes).
- Metadata: `/private/tmp/cabol-completion-20260908/adabasic/b05-glm-r1/adabasic.meta.env`; `BASE_TIP=ff09115d6`, `EXIT=1`, `END_TIP=ff09115d6`.
- Bounded wrapper log: `/private/tmp/cabol-completion-20260908/adabasic/b05-glm-r1-bounded.log`.
- No second dispatch is permitted this turn.

## Manager review and verification

- Review-prep dossier: `/private/tmp/cabol-completion-20260908/adabasic/b05-glm-r1/adabasic-review-prep.md`.
- `git diff --name-only ff09115d6..HEAD`: empty.
- `git diff --check ff09115d6..HEAD`: PASS.
- `git status --short`: empty.
- `git log ff09115d6..HEAD`: empty.
- ACL: PASS vacuously; no file was touched.
- Commit/acceptance: FAIL; GLM made no commit and implemented none of the B05 or AB07 acceptance items.
- Bounded focused OX-B05 command: `timeout --kill-after=10s 300 dune exec test/adabasic/test_ox_b05_cps_spans.exe`; PASS, 10/10. This is not completion evidence because the installed public coordinate probe still reproduces the bug.
- Bounded focused installed-API command: `timeout --kill-after=10s 300 dune exec test/adabasic/test_adabasic_installed_api.exe`; FAIL, 10/11. Sole failure: `installed Basic_ir.cmi SHA-256 vs exact base 504370356`.
- Bounded full command: `timeout --kill-after=20s 1200 make test-adabasic`; FAIL, Make exit 2. The only reported failing case is the same installed `Basic_ir.cmi` raw hash assertion (`Cases: 11 Tried: 11 Failures: 1`); every other emitted suite passed, including main `270/270`.
- Focused logs: `/private/tmp/cabol-completion-20260908/adabasic/b05-focused-spans.log`, `/private/tmp/cabol-completion-20260908/adabasic/b05-focused-installed-api.log`.
- Full log: `/private/tmp/cabol-completion-20260908/adabasic/b05-full-test-adabasic.log`.
- Pre-repair unchanged checks retained from the prior complete evidence: goldens `86/86`, example maps `83/83`.

## Verdict

`FAIL`: exact head remains `ff09115d6d23a48f84f0f627f14dd8d8d4f85af2`; no new commits; production source-coordinate attribution and AB07 remain open. The actionable infrastructure blocker is ZCode's read-only database failure in this sandbox.

## Controller replay inventory

- Exact minimal approved AB06 range: `79de5230..1e45f556c`; `git rev-list --count` = 11. The left anchor `79de5230` is excluded.
- `6087bcc1f613d668a30a9617b195f67612e79703` — `test(adabasic): RED public D123 compile and fc01-claim-accept eval`
- `740ba04ac1261efcbb8b6c700c1ba91642c66522` — `test(adabasic): RED canonical typed PaymentKeyHash const`
- `7c02e5908231f22307ee11a1d3989e884f618a34` — `feat(adabasic): add nominal typed constants`
- `8c3e87ad7ec8146999c5a8fa5c1631c71279783a` — `test(adabasic): expose canonical D123 route gaps`
- `3484b5550ffe6b0e06c756d91731f977e18f80a0` — `feat(adabasic): lower checked transaction predicates`
- `2079852fefc48992c9230176a6a36c3985e549d8` — `test(adabasic): close full-suite route coverage`
- `0889fc89c2d556773c0606beb540e4b45a01af7f` — `test(adabasic): resolve canonical sources from project root`
- `b15578b2c570f322f569cfb1eb089ed16f7ca581` — `test(adabasic): harden general residual boundaries`
- `4db5cb83157ebd80856fce11b70ead75b13fc1af` — `test(adabasic): pin approved AB-06 installed API digests`
- `f2a0db79a9f3c836addde1525d7b64a5df87bae0` — `test(adabasic): RED public explain typed TxId hex`
- `1e45f556cbbb5b3e403d6d1fab65655acc144c48` — `fix(adabasic): render TxId Bytes_literal as hex`
- Named-source dependency: `c45f5b46657ccc73ad8e86f5f7323ff8343b74e6` — `RED: migrate AdaBasic FC01-FC04/FC07 to canonical CONTRACT sources`.
- FC04-purpose dependency: `42a9951d2a28552aa3f29c59f1a879bb3532c06b` — `merge(controller): integrate approved CardaLog H12 R3`.

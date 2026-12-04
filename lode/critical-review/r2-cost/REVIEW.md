Reviewer: codex gpt-6-astra, lane 79 review r1 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12 UTC

Verdict: REVISE

Reviewed HEAD 48c2388ee60b4d807e2df3a48e7352b5073ff6c3 against BASE ce30d28ce. One blocking cost regression. No verdict or rejection-kind regression found. No code was changed.

**BLOCKING B1 — The unconditional R2 opening increases fees at -O0 when the body does not need an own-policy mint view.**

Location: `src/karda/locked_emit.ml:1845` (new call), with the retained projections emitted at `src/karda/locked_emit.ml:895-897`. Related incorrect completion claim: `lode/DEBT.md:3217`.

Minimal program (`accept.karda` in this review directory):

```karda
imports:`PlutusV3;
f:{[ctx] 1b };
compiledValidator:PlutusV3.anyValidator[f];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

Compile with `-O 0` and evaluate with the stipulated pluc on `purpose_context("minting")` from `scripts/cost/contexts.py`. The exact rendered argument is saved in `repro.arg`. Both versions accept:

| Metric | BASE | HEAD | HEAD minus BASE |
| --- | ---: | ---: | ---: |
| Flat bytes | 556 | 566 | +10 |
| CPU | 17,159,940 | 17,667,827 | +507,887 |
| Memory | 67,329 | 68,793 | +1,464 |
| Fee (lovelace) | 29,586.114974 | 30,147.2064267 | **+561.0914527** |

Fee uses exactly `bytes*44 + mem*0.0577 + cpu*0.0000721`.

The old ScriptInfo check binds only `unConstrData`. `open_cell` additionally binds `fstPair` and `sndPair` even when `continue` never consumes the opening. Those projections survive at -O0. In the minimal generated UPLC, both versions contain three `unConstrData` operations; BASE contains two each of `fstPair`/`sndPair`, HEAD three each. This agrees with the measured execution increase. At default and -O1 the unused projections disappear, leaving this program byte- and cost-identical.

This is not limited to an empty body. At -O0, the signatory-membership probe grows 752 -> 763 bytes, the validity-from probe 1098 -> 1109, and the whole-mint census (which does not derive an own policy) 726 -> 737. Their accepting cells add the same 507,887 CPU and 1,464 memory, giving a +605.0914527 lovelace fee increase. The main matrix contains 574 accepting comparisons with increased fees. A separate accepting raw-redeemer probe also grows 632 -> 642 bytes.

The task explicitly forbids **any** fee rise. The mint-path alias-let fix does not resolve this other -O0 path. Preserve the original cost on bodies that do not consume the opening, then rerun the non-mint -O0 probes and correct the unconditional “no rise on any program or config” claim. This is a requested outcome, not a code change made by this review.

Reproduction (all output paths stay in review scratch):

```sh
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
W="$T/r2cost/review-r1"
P=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
# These artifacts were freshly compiled by probe.py with a 120-second
# timeout per compile, using -O 0 and these two compiler binaries:
# BASE: $T/r2cost/r1/base/_build/install/default/bin/karda
# HEAD: $W/_build/install/default/bin/karda
"$P" --costs-stdout "$W/accept.O0.base.uplc" --arg "$(cat "$W/repro.arg")"
"$P" --costs-stdout "$W/accept.O0.head.uplc" --arg "$(cat "$W/repro.arg")"
"$P" --echo --output-format flat "$W/accept.O0.base.uplc" | wc -c
"$P" --echo --output-format flat "$W/accept.O0.head.uplc" | wc -c
```

**Compiler correctness and control flow**

The changed ScriptInfo check itself still rejects exactly non-Constr Data. `open_cell ~guard:true` calls the same `expect_data_kind ~want:0` with the same message. `fstPair` and `sndPair` operate on the successful `unConstrData` result and introduce no additional Data-shape restriction. The opening records no tag constant, arity or shape proof. Pure R2 acceptance therefore continues to accept unknown constructor tags and empty/arbitrary payloads. Its TxInfo check remains envelope-only: changing each of the sixteen fields individually to Integer Data still accepts when the body does not read it.

The opening's bindings enclose the continuation that emits `derive_own_policy` and the remaining statements. The recorded variables dominate both minting and spending dispatch arms and the found-policy continuation. `emit_isolated` snapshots/restores the opening table for Boolean alternatives (`locked_emit.ml:1225-1249`), and policy assembly resets it (`locked_decode.ml:38`). The new entry opening precedes those alternatives. Karda's public route inlines helpers into checked statements; CardaLog clause lowering is unchanged. I found no path where this change reuses unexecuted bindings.

The mint-view dispatch still rejects purposes without an own-policy interpretation, while spending can accept with a matching input carrying a Script payment credential. A mint read inside a short-circuit expression can still trigger eager own-policy derivation, as at BASE; this change does not introduce that behavior. Nested ScriptContext casts and casts after disjunctions also matched BASE, including malformed inner ScriptInfo. With `--unchecked=ledger-context`, fresh BASE/HEAD flat encodings matched for accept, mint, recast and branch-recast probes at all three requested levels.

Non-Constr ScriptInfo rejected as `check` at -O0/-O1 (also -O2 in the extra author-matrix run), and as `evaluator` at default/explicit -O3. No verdict or rejection-kind differences occurred in the executed comparisons.

**Cost measurements and debt entries**

The author's accepting R2 mint-view measurements reproduce exactly:

| Level | Flat bytes BASE -> HEAD | CPU BASE -> HEAD | Memory BASE -> HEAD | Fee BASE -> HEAD |
| --- | --- | --- | --- | --- |
| default / O3 | 350 -> 346 | 7,909,823 -> 7,805,235 | 26,547 -> 26,015 | 17,502.0601383 -> 17,287.8229435 |
| O0 | 1181 -> 1177 | 25,497,747 -> 25,393,159 | 92,817 -> 92,285 | 59,157.9284587 -> 58,943.6912639 |
| O1 | 1157 -> 1153 | 25,257,747 -> 25,153,159 | 91,317 -> 90,785 | 57,998.0744587 -> 57,783.8372639 |

Each reduces the unrounded fee by 214.2371948 lovelace. The extra O2 check also saves four bytes and the same CPU/memory.

`DEBT-R2-KARDA-DOUBLE-UNCONSTRDATA`: the double unwrap is removed on the intended path, and its local measurements are correct. The entry cannot serve as an unconditional successful cost-only closure while B1 violates the lane's acceptance condition. Its final no-rise statement is false.

`DEBT-R2-CARDALOG-REDUNDANT-SI-HEAD-CHECK`: leaving this OPEN is appropriate. The narrowing correctly identifies the need to preserve failure order, terminal/D2 behavior, and every-path dominance, including helper/clause alternatives. No CardaLog implementation changed. I freshly reproduced the unchanged body-narrowing probe: default 327 bytes / 7,443,652 CPU / 32,134 memory; -O1 984 bytes / 28,825,226 CPU / 112,427 memory. The suggested future analysis is a design sketch, not a proof that an implemented exemption is sound.

**Nonblocking notes**

- The sweep's scope should be stated precisely. There are 480 tracked `.karda`/`.clog` files; the supplied sweep intentionally excludes the two protected `test/family/locked_fc01` files. It checks default and -O1, not -O0. Its 478-source result is correct within that scope, but it cannot establish the claimed all-config no-rise result.
- The CardaLog debt paragraph retains the pre-existing wording that “the head check rejects every non-Spending and non-Constr SI.” Literally, the added variable/ignored-SI head check rejects non-Constr values; the subsequent `spending_outref` narrow rejects other purpose constructors. Clarifying that attribution would make the explanation more accurate. This wording was already present at BASE and is not a separate blocker.

**What I verified**

- Read the order, common rules, author report, diff, relevant Karda emitter/decoder/library/checker code, and CardaLog kind-check/dominance code. Inspected `before.json`, `after.json`, `mint-matrix.json`, probe comparison method/results, and sweep evidence.
- Fresh HEAD build: `DUNE_CACHE=disabled DUNE_BUILD_DIR="$W/_build" direnv exec . dune build -j 1 @install`, run from the requested worktree with a 600-second subprocess timeout. Exit 0; existing parser warnings only. Build products stayed in review scratch. Reused the supplied built BASE without rebuilding it.
- Ran `python3 -B "$W/probe.py"` through `run_probes.py`: 13 independent source programs × 3 levels × 223 contexts = **8,697 BASE/HEAD comparisons**, 0 verdict/kind differences, 0 experiment errors. Coverage includes all six purposes; all four non-Constr ScriptInfo kinds; raw SI tags/payloads; ScriptContext and TxInfo envelopes; unread TxInfo fields; accepting minting and resolved spending; signatories, validity, redeemer and both mint censuses; repeated mint reads; Boolean alternatives; and nested context casts. Full results: `results.json`, inputs: `contexts.json`, sources/artifacts alongside them.
- Ran `python3 -B "$W/supplement.py"`: freshly compiled the author's exact mint source and reran its exact 60-row matrix at default, O0, O1, O2 and O3: **300 comparisons**, 0 differences/errors. Results: `author-matrix.json`, `costs.json`. Extra literal-matching true-branch probes: **54 comparisons**, 0 differences/errors (`literal-branches.json`). Separately reproduced B1 on a plain valid minting context (`repro.json`).
- Verified all saved sweep artifacts against their recorded SHA-256 hashes: **548 successful compile pairs** identical and **408 refusal pairs** identical. Checked source-list coverage and both records of every refusal. Then freshly recompiled **12 stratified tracked sources / 24 default-and-O1 pairs** across Karda/CardaLog examples, corpus and tests; both compilers matched each other and the recorded hashes (`sweep-spots.json`). This is a full audit of stored sweep hashes plus fresh spot checks, not a second 478-source compile sweep.
- Fresh unchecked comparisons: **12 flat-byte-identical pairs** (`unchecked.json`). Fresh CardaLog narrow measurements: `cardalog-narrow.json`.
- Every probe compilation was bounded at 120 seconds or less; evaluations used only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, with timeouts. No full `dune test` or broad campaign was run. The author's broader suite results are reported evidence, not independently rerun claims.
- `git diff --check ce30d28ce 48c2388ee` passed. Final `git status --short` was empty for both worktrees. No fixes, commits, pushes, or stash operations were performed.

REVISE — B1 violates the explicit no-fee-rise requirement.

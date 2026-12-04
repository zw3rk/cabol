# Lane 43 (post-factor UPLC sharing, option D) — review round 1

Reviewer: Claude Fable (claude-fable-5-1), substituting for gpt-6.1-sol by user decision.
Worktree /Users/angerman/Projects/zw3rk/cabol-uplcshare, HEAD 8ddbbd9cd (HEADL md5 879ae8b2…), base L42R5 852315181 (md5 0eff07b7…), fixed pluc /nix/store/yybh1d81…/bin/pluc. Read-only on the repository; probes under …/codex/eq/uplcshare-probes/r1/ (perm/, drv/, fee/, corpus/, dis/, tests/, repin/, smap/). The order file …/eq/uplcshare-r1-order.txt named in the prompt does not exist; I followed the prompt's numbered list.

## VERDICT: REVISE

Three BLOCKING findings: two in the new guard logic of src/uplc/share_post_factor.ml (a value-changing agreed-mode conflation; a multiplicity bound that undercharges loops and lets a fee rise through) and one red repository gate (test-golden-sourcemaps on the protected evaluate_range_test fixture). Everything else requested checks out (corpus values, 0 growth, -O 1 identity, determinism, map validity, reg/matrix/differential suites, protected files).

## BLOCKING

### B1. Agreed-mode share conflates alpha-equal copies whose free variables are permuted — value changes vs L42R5

- src/uplc/share_post_factor.ml:796-804 (`decide_group`): the agreed mode is chosen when the occurrences' free-name **sets** are equal (`NSet.equal first_set`); the slot **order** is never compared. Two occurrences `E[a,b]` and `E[b,a]` have the same key (slots are numbered by first appearance), the same free set, and are then rewritten (line 950-966 `call_at` with `mode_a = true`, body = `g.first` at line 1163) to `postshare_N ()` calls of **one** body, i.e. every occurrence computes the first copy's expression.
- The header's soundness argument (lines 27-31, "scope agreement is verified by complete-name resolution") is therefore false: name resolution agrees, positions do not.

Evidence 1 (term level, the module's public entry): `drv/perm_drv.ml` builds `big(a,b,c)*1000 + big(b,a,c)` under `[(lam a (lam b (lam c …))) 5 2 1]` and calls `Share_post_factor.share_post_factor ~is_z:(fun _ -> false)` (linked against the worktree's `_build/default/src/uplc/cabol_uplc.cmxa`).
```
./perm_drv before > before.uplc; ./perm_drv after > after.uplc
before: (program 1.1.0 (con integer 3148009))  flat=150
after:  (program 1.1.0 (con integer 3154151))  flat=94
```
`after.uplc` reads `[(lam postshare_0 [addInteger [multiplyInteger [postshare_0 (con unit ())] 1000] [postshare_0 (con unit ())]]) (lam postshare_arg_1 <body over a_1 b_1 c_1>)]`.

Evidence 2 (CABOL source, default level, HEADL vs L42R5): `perm/permu.cabol` — `P`, `T` computed from datum fields; `S1 = SUM-OUTPUT-VALUE-AT-SCRIPT(A1, P, T)`, `S2 = VALUE-SPENT-OF-ASSET(T, P)`, `S3 = SUM-OUTPUT-VALUE-AT-SCRIPT(A3, P, T)`, `N = S1*10^6 + S2*10^4 + S3*100`. Factor refuses the walks (rec/poisoned flow); postshare finds the inner policy→token lookup loop three times (two with (P,T), one with (T,P)), free set `{P,T,Z,f_*}` equal, and takes it in agreed mode:
```
CABOL_DEBUG_UPLC_SHARE_STATS=1 HEADL compile perm/permu.cabol  →  postshare take round=0 bits=564 count=3 saving=1032 total=3 mode=agreed
TX: inputs [#8,#9] and outputs [#1,#2,#3] each with value Map[(I 7, Map[(I 16, I 100)])]; datum fields Z1=2, Z2=5 (P=7, T=16)  (perm/argw.txt)
head flat=611 (program 1.1.0 (con integer 102010000))
l42  flat=741 (program 1.1.0 (con integer 100010000))
```
S2 = `VALUE-SPENT-OF-ASSET(T,P)` must be 0 (no input holds (16,7)); HEAD returns 200 (it summed (P,T) over the two inputs). Any contract that compares such a sum flips its verdict. Earlier variants (perm/permv*, permx, permy) were saved only because a larger params-mode group outbid the agreed group by 18 bits (saving 1586 vs 1568), i.e. the exposure is one greedy tie-break away in the ordinary SUM-OUTPUT-VALUE-AT-SCRIPT idiom.

Fix: decide agreed mode on equal ordered slot lists (`g.slots` of every occurrence, as `call_at` already reads them), not on `NSet.equal`; or always use params mode when any slot order differs. Add a value cell with permuted operands (see T1 below).

### B2. Multiplicity bound ignores loops between the ancestor and the occurrences — fee rises on a valid transaction, and the documented 33-contact policy is not applied

- src/uplc/share_post_factor.ml:807-816 (`ancestor_bound`) walks `bound_mult` only along the common prefix to the ancestor A and charges `count × mult(A)` (line 883). Nothing inspects the path from A down to each occurrence. The header (lines 47-49: "coarse but sound: every occurrence evaluates at most as often as [A] evaluates") is false when a Z-loop body (or any forwarded closure/forced delay) lies between A and the occurrence: the call then runs once per iteration while the fee rule charged it once. The 33-per-level policy (Factor_model.factor_loop_contacts, applied by the factoring guard) is only reached via `X into Lambda when is_z f` (line 708), which in practice never fires because the final term applies a *variable* `Z_nnn`, not the combinator itself (stats show `escape-lam at X into app` for every loop body) — so the pass can only ever charge mult 1 below a pure spine.
- Consequence: every take in `perm/permv2.cabol` (4 copies of the SUM-OUTPUT-VALUE-AT-SCRIPT idiom; `postshare take … total=4`) sits inside the per-output loop body. Measured with the fixed pluc, M outputs per transaction (fee/arg{M}.txt), fee = bytes·44 + mem·0.0577 + cpu·0.0000721:

| M outputs | HEAD bytes/cpu/mem | L42R5 bytes/cpu/mem | fee HEAD | fee L42R5 |
|---|---|---|---|---|
| 4 | 733 / 73 594 863 / 188 838 | 951 / 71 386 863 / 175 038 | 48 454 | 57 091 |
| 32 | 733 / 516 885 921 / 1 201 920 | 951 / 499 893 921 / 1 095 720 | 138 870 | 141 109 |
| 64 | 733 / 1 023 504 273 / 2 359 728 | 951 / 989 616 273 / 2 147 928 | **242 203** | **237 131** |

Values identical at every M. Break-even ≈ 42 outputs; at 64 outputs the fee rises by ≈5 072 lovelace. Under the project's own R7 policy (33 contacts per level) the 706-bit take would have been charged 3 + 3·7·4·33 = 2 775 steps ≈ 19 213 lovelace against 8 723 lovelace of bytes saved and **refused**; the pass took it because it charged 4 calls. Nested loop levels (value-map walks inside output walks) multiply the undercharge. The judge fixtures do not reach this regime (vesting_claim: cpu/mem up, fee still down), which is why the judge reports KEEP.

Fix: after bounding A, charge each occurrence by the loop/forwarding depth on its own path from A (33 per Z level, refuse on unbounded steps such as X-into-lambda under a non-Z head or in-delay without single-force proof), or restrict agreed/params shares to occurrences whose A→occurrence path is pure in the same sense as the prefix walk.

### B3. `make test-golden-sourcemaps` is red on HEAD because of the lane (protected fixture)

`UPDATE=0 scripts/test_golden_sourcemaps.sh` on HEAD (exe = `_build/default/src/cabol.exe`, md5 879ae8b2… = HEADL): **84 passed, 2 failed** — `evaluate_range_test [single-line]` and `[pretty]`: "UPLC differs from golden" and "Sourcemap differs from golden". The same script with `CABOL_DEBUG_UPLC_DISABLE=postshare` passes `evaluate_range_test` (and then fails only the lane-re-pinned `multisig_simple` fixture), so the failure is caused by this pass: postshare shrinks `evaluate_range_test` (test/golden/evaluate_range_test.uplc was re-pinned 353 → 328) but the protected `test/golden/sourcemaps/evaluate_range_test/` goldens cannot follow (correctly left untouched by the author). The lane report lists the sourcemap gates as green; this one is not. Resolution needs a user decision (authorize the protected re-pin, or make the pass leave this fixture's output unchanged); either way the lane cannot land with a tracked gate red.

## NONBLOCKING

- N1. The report's and header's claim that each share is "verified by re-encoding in the real flat encoder" is not what the code does: decisions use the `Factor_model.factor_flat_bits` estimator plus a 128-bit margin (lines 787-880); no encoder call exists in the module (`grep -i encode src/uplc/share_post_factor.ml` is empty). The survey's 0-growth result rests on the margin, not on verification. Either implement the re-encode check or correct the documentation.
- N2. optimize.ml is not "move-only plus the hook": commit 505d3c073 restructured `best_factor_candidate` (fate computation, `collect` signature, `factor_report_round`). It is behaviour-preserving when the flag is unset as far as measured: `CABOL_DEBUG_UPLC_DISABLE=postshare` output is byte-identical to L42R5 on CU-230, CU-115, auction_english, opyn_covered_call, token_voting, family_vesting_claim, multisig_simple (dis/), and -O 1 output is byte-identical on 40 random tracked programs (corpus/). Worth stating accurately in the lane report.
- N3. Tests: reg_CBL43 has no agreed-mode value cell at all (c43_fires asserts `mode=params`), so the suite cannot catch B1; no cell exercises a transaction with more than a few list elements, so it cannot catch B2. Suggested cells: (T1) perm/permu.cabol with perm/argw.txt — HEAD must equal L42R5 (`100010000`); (T2) perm/permv2.cabol at 64 outputs — fee(HEAD) ≤ fee(L42R5) or the take must be refused.
- N4. `fresh_avoiding used` uses the name set of the original term only; correctness relies on `fresh_name`'s monotonic counter (fine today, worth a comment).

## Requested checks (results)

1. Soundness reading: definition is always a lambda value (dummy unit param in agreed mode, line 1161-1174), calls land at the occurrence site (replace_under, in place), Delay/Lambda-headed occurrences excluded, calls inside Delay/branches stay inside them; error/trace order preserved (c43 reject cells, my probes). Params mode is positional per occurrence (`call_at` reads the occurrence's own slots) and correct in every probe (perm/permc, permv1-3, permx, permy, permw). Hygiene: shadowed-below-ancestor and unhygienic-param refusals present. The one hole is B1.
2. Multiplicity bound: B2. (Loop bodies on the *prefix* are refused conservatively via escape-lam; the defect is below the ancestor.)
3. Determinism/termination: HEADL twice on CU-230 and CU-044 → UPLC byte-identical (maps differ only in the `"file"` field I named differently, same on L42R5). CU-229: HEAD compile 155 s wall (`real 155.28`), output 1 087 976 bytes (author: 1 087 976), vs the author's ~240 s base timing; no oscillation (greedy loop capped at 64 rounds, line 1056).
4. Source maps: smap/validate_map.py — see chain results below.
5. Corpus (corpus/corpus.log): default level HEAD vs L42R5 on CU-230 (1261/1482), CU-115 (1693/1959), CU-174 (3638/14042), CU-044 (4638/10773), auction_english (1665/1859), family_vesting_claim (717/820), opyn_covered_call (1801/1875), token_voting (796/796): 4 spending datums each, 32/32 identical first lines (all rejections with the generic datums; accept-path parity comes from the judge fixtures and my perm probes). 40 random tracked programs (corpus/random40.txt) at default and -O 1: grow=0, -O 1 byte-identical 32/32 of the compilable ones (8 are pre-existing source refusals on both exes). Judge recheck (uplcshare/r1/judge2/decision.json): 85 rows, 5 changed, only budget rises are vesting_claim cpu/memory in all five languages, 0 fee rises, per-language fee −1.01…−1.38 %.
6. Tests: reg_CBL43 5/5 OK, reg_CBL42 20/20 OK (L41 = l41-79544b4e3) on HEADL/L42R5 with the fixed pluc. The CBL62 and O3-differential exes in `_build` predated the U2c commit (built 00:03, U2c 01:29) and were rebuilt (`DUNE_CACHE=disabled dune build -j 1`, cabol.exe md5 unchanged) before running — see chain results below. `git diff 852315181..HEAD -- test/ examples/`: only the new stanza, the new suite and value-identical re-pins; no weakened assertion. Mutation: skipped (would need a scratch build of the compiler); B1 is a stronger demonstration of the suite's blind spot.
7. Protected files: `git diff 852315181..HEAD -- 'src/midnight*' test/golden/midnight 'examples/midnight*' '*.compact' test/family/locked_fc01 test/golden/sourcemaps/evaluate_range_test` is empty.

### Test chain results (tests/chain.log; PATH = fixed pluc, OUNIT_RUNNER=sequential, CABOL_REVIEW_CLI=HEADL)

| check | result |
|---|---|
| reg_CBL43_uplc_sharing (L42R5 provided) | 5/5 OK |
| reg_CBL42_continuation_sharing (L41 = l41-79544b4e3) | 20/20 OK, 89 s |
| reg_CBL62_operand_matrix, CABOL_MATRIX_BASE=R13 (rebuilt exe) | 3244/3244 OK, 0 SKIP, 74 s |
| reg_CBL62_table_field, CABOL_MATRIX_BASE=R13 (rebuilt exe) | 70/70 OK, 0 SKIP |
| test_o3_optimizer_differential default (rebuilt exe) | 4/4 OK |
| test_o3_optimizer_differential O3_DIFF_SEEDS=1000 | 4/4 OK, `seeds=1000 start=0 divergences=0` |
| scripts/check_golden_uplc.sh (make test-golden-uplc) | Passed 97, Failed 0, Skipped 18 |
| scripts/test_example_sourcemaps.sh (make test-example-sourcemaps) | PASS (83 tracked pairs) |
| scripts/test_golden_sourcemaps.sh UPDATE=0 (make test-golden-sourcemaps) | **84 passed, 2 failed: evaluate_range_test** (B3); passes with postshare disabled |
| worktree after all scripts | `git status --short` empty |

Re-pin spot check (repin/): committed HEAD file vs the base-commit file (852315181) and a fresh L42R5 compile, pluc value on the standard spending datum — multisig_simple 842 → 404, treasury_withdrawal 756 → 724, value_of_asset_test 708 → 677, subscription 1169 → 1080, nft_marketplace 1286 → 1211, name_registry 1627 → 1543 flat bytes; all six value/failure-kind EQUAL; the three goldens' base files are byte-identical to L42R5's output, the three examples' base files differ textually from a plain L42R5 compile (same flat size; pre-existing publication format, not lane-related).

Source-map spot check (smap/validate_map.py: V3 JSON, VLQ-decodable, source/name indices in range, generated columns within the UPLC line): multisig_simple (1015 segments), CU-230 (2603 segments), auction_english (3489 segments) — all `out_of_range=0`; the example-sourcemaps gate covers the 19 re-pinned pairs.

### Out of scope / not reproduced
Lane 41/42 behaviour inherited from the base; the CU-163 forwarded-closure remainder; reg_CBL77 and the Midnight LSP preview cell were not run (author-named pre-existing failures, not touched by my evidence).

### Probe inventory (…/uplcshare-probes/r1/)
env.sh; s1/ (c43 reproduction, 949 → 710, values equal); perm/ (perm2, perm4, permm, perml, permc, perms, permv1-3, permx, permy, permz, permw, permu + arg*.txt + *.stats); drv/perm_drv.ml (+ before/after.uplc); fee/ (permv2 budgets at 4/16/32/64 outputs); corpus/ (corpus.sh, corpus.log, random40.txt, cu229.head.uplc); det/ (CU-230 determinism); dis/ (disable-switch identity); tests/ (chain.sh, chain.log, matrix/table/o3d/golden/example/sourcemap outputs); repin/; smap/ (validate_map.py, maps); optimize.diff.

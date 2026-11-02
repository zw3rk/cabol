# Lane 34 final review, round 2 (r4) — reviewer: Claude Fable (substituting for gpt-6.1-sol)

**Verdict: REVISE.** The optimizer rules (a)/(b') are sound on every well-typed probe, the switch reproduces the pre-lane bytes, all requested suites pass, and REVIEW-R3's three findings are fixed. The round-9 front end, however, still proves facts that do not describe the term the lowering reads in three binder-shadowing shapes (SEARCH index after END-SEARCH, EVALUATE MATCHING arm binds, nested MAP loops), which refuses well-typed programs that run on STAGE, and there are O0-fail/O1..3-success classes outside the one accepted gap.

Worktree `cabol-totprec` HEAD 4e929f792, exe md5 08da8e0a… (= HEADL). Probe dir: `.../codex/eq/totprec-probes/r4/` (`fe/` CABOL battery + `fe_run.log`, `hand/` UPLC probes, `mutant/`, `repin/`, `sib/`, `sweep2/`, `tests/`, `r3rerun/`). `git status --short` and `git diff -- src` empty before and after.

## BLOCKING

### B1. Binder/SELECT fact survives `SEARCH … VARYING <same name>`; later reads observe the Int index — false refusals of running programs
`src/cps/transform.ml:4528-4548` pushes `B_search` on `inner_ctx` only (WHEN/AT END), but lane 38's Z1 rule (`transform_expr.ml:5225-5245`, walker arms 5243/5262 with `~binder:true`, i.e. never voiding) states and the lowering confirms that the index binding survives the statement through sequencing. After `END-SEARCH` `lane34_binder_kind` (`transform_expr.ml:6621-6640`) answers the MAP/SELECT fact again.

Input (`fe/n4-search-after-int-v.cabol`, datum `Map [(B #41, B #41)]`, T = `01 T PIC 9 OCCURS 2 TIMES VALUE 7`):
```
           PERFORM VARYING K, V IN M
           SEARCH T VARYING K
           AT END CONTINUE
           WHEN T(K) = 7 CONTINUE
           END-SEARCH
           IF K = 1 ACCEPT ELSE REJECT END-IF
           END-PERFORM.
```
`HEAD compile -O {0,1,3,default}` → rc 1 `error: [CBL-67] cannot compare K (alphanumeric) with numeric literal 1`; `STAGE` compiles at all four levels and `pluc --arg …` gives `(program 1.1.0 (con unit ()))` (the ACCEPT branch: K is the integer index 1). Same outcome for: `n4x-search-after-int-d` (dead form), `n4x-search-after-nested-int-v` (read inside a following IF), `n4x-search-after-ws9-int-v` (K also `01 K PIC 9`), `n4x-search-atend-after-int-v` (`K = 2` after a not-found SEARCH), and the SELECT variant `n4x-search-after-sel-int-v` (`SELECT K ASSIGN TO KEY-HASH "4142"` … `SEARCH T VARYING K` … `IF K = 1`: HEAD `cannot compare Data item K with numeric literal 1`, STAGE ACCEPTs). Wrong-kind lowering side: `n4-search-after-v` (`IF K = "A"` after the SEARCH) compiles on HEAD with the proven Bytes/Bytes `equalsByteString` and fails `Type mismatch: Expected bytestring constant` at every level — the proven fact does not describe the term, contradicting the totality.ml/.mli claim "a proven kind never reaches the wrong builtin".

### B2. EVALUATE MATCHING arm binds are not on the binder stack — false refusal
`transform.ml:7069 arm_ctx_of` installs `pattern_binders` only; `lane34_binder_stack` still holds the enclosing `B_map`. Input (`fe/n4z-match-bind-ws9-int-v.cabol`, WS `01 K PIC 9 VALUE 0.`, datum field `LD = Constr 0 [I 5]`):
```
           PERFORM VARYING K, V IN M
           EVALUATE MATCHING LD
           WHEN CONSTR 0 (K)
           IF K = 5 ACCEPT ELSE REJECT END-IF
           WHEN OTHER CONTINUE
           END-EVALUATE
           END-PERFORM.
```
HEAD rc 1 at all levels: `[CBL-67] cannot compare K (alphanumeric) with numeric literal 5`; STAGE compiles and evaluates `(program 1.1.0 (con unit ()))`. Without the WS homonym (`n4z-match-bind-int-v`) the bind is raw Data; HEAD refuses "K (alphanumeric)" (wrong reason) and STAGE faults, so only the homonym form is a false refusal.

### B3. After a nested MAP loop ends, the inner binder's kind is kept for the outer binder — false refusal
`transform_perform.ml:949-953` lowers the rest statements under `body_ctx` (inner `lane34_binder_stack`), while the read term after the inner loop is the outer binder (STAGE value). Input (`fe/n4z-nested-map2-after-bytes-v.cabol`, M bytes map, M2 `MAP-OF INTEGER TO INTEGER`):
```
           PERFORM VARYING K, V IN M
           PERFORM VARYING K, V IN M2
           CONTINUE
           END-PERFORM
           IF K = "A" ACCEPT ELSE REJECT END-IF
           END-PERFORM.
```
HEAD rc 1 at all levels `[CBL-67] cannot compare K (numeric) with alphanumeric literal "A"` (hook `K: Int`); STAGE evaluates `(program 1.1.0 (con unit ()))`. Dual: `n4z-nested-map2-after-int` (`IF K = 1`) compiles on HEAD from Int/Int and faults `Expected integer constant` at every level.

### B4. O0 run-time failure / O1..O3/default success outside the accepted gap (rule: "any OTHER O0-reject/O1..3-accept class is a finding")
All four levels compile; fixed pluc: HEAD O0 exit 6, HEAD O1/O3/default exit 0 `(con unit ())`; STAGE and HEAD with `CABOL_DEBUG_UPLC_DISABLE=totprec` exit 6 at every level. Each is a dead `IF … ACCEPT ELSE ACCEPT END-IF` whose operand is Unknown and ill-typed:
- (a) binder/SELECT read **before** a later write (the void in `transform_expr.ml:5850/6632/6643` is flow-insensitive, so the fact is dropped and the ill-typed compare compiles): `n4-map-read-then-write-d` (`PERFORM VARYING K, V IN M / IF K = 1 … / MOVE 1 TO K / END-PERFORM`), `n4-map-write-elsewhere-d` (the `MOVE 1 TO K` in a PERFORMed paragraph), `n4-sel-read-then-write-d` (`IF SLX = 1 …` then `MOVE 1 TO SLX`). O0: `Type mismatch: Expected integer constant`. totality.mli/USAGE describe this class as reads "after a voiding write"; the implementation voids regardless of order.
- (b) UTXO-REFERENCE SELECT vs numeric (`transform_expr.ml:6642` keeps it Unknown): `n3-sel-utxo-vs-1` (`SELECT U1 ASSIGN TO UTXO-REFERENCE "00…00#0"` … `IF U1 = 1`). O0: `Type mismatch: Expected data constant`. Every such name binds a TxOutRef Data term, so it is provable (Data or lane 38's Utxo kind).
- (c) REDEFINES alias with a crossing picture (`R_redefines` arm, `transform_expr.ml:6721`, answers Unknown): `cls-redef-x9-1` (`01 B PIC X VALUE "a". 01 R REDEFINES B PIC 9.` `IF R = 1`), `cls-redef-9x-1`, `cls-redef-9x-a`. Pre-existing classifier gap, widened by this lane into failure-to-success.
Not findings (the accepted gap DEBT-CBL67-UNKNOWN-MIXED-USAGE-DATA, "mixed-kind or unproven source"): `n1-move-linkn-d`, `n1-move-wsn-d`, `n1-move-ld-bad-d`, `n1y-move-sel-bad`, `n1y-move-mapk-bad`, `n1y-move-mapdata-bad`, `n1y-move-table-bad` show the same O0-6/O3-0 split for WS USAGE DATA with an Int/Data/unproven write.

## NONBLOCKING
- N1 (pre-existing, backlog): O3 miscompile independent of this lane. `fe/n1cov-searchend.cabol`: `01 W USAGE DATA.` … `SEARCH T VARYING N AT END MOVE 1 TO W WHEN T(N) = 8 CONTINUE END-SEARCH. IF W = 1 ACCEPT ELSE REJECT END-IF.` STAGE, HEAD and HEAD-off: O0/O1/O2 `(con unit ())`, O3/default `Type mismatch: Expected integer constant`; unchanged with `CABOL_DEBUG_UPLC_DISABLE=lazycase,choosedata,beta2,factorfree,totprec`; the `01 W PIC 9 VALUE 0` variant is fine at O3.
- N2 (docs): totality.mli:25-42 and USAGE.md:536-547 say "binder/SELECT reads after a voiding write" (see B4a) and omit UTXO-REFERENCE SELECT names from the Unknown list (B4b); the .ml/.mli claim "a proven kind never reaches the wrong builtin" is contradicted by B1/B3.
- N3 (pre-existing): `STRING`/`UNSTRING … INTO <USAGE DATA item>` is a parse error ("Unknown keyword") on STAGE and HEAD, so the `W_always \`Bytes` STRING join leg is unreachable for DATA items. `MOVE 1 TO K` with K undeclared compiles (n4-map-write-elsewhere-d).
- N4 (pre-existing): `Uplc_pp` prints `testBitByteString`, which the fixed pluc rejects (`Unknown builtin function`), so TestBitByteString terms cannot be cross-checked in pluc.

## Checks performed (all passed unless stated)
0. REVIEW-R3 probes rerun (`r3rerun/probes.py` against HEADL, L34R8, STAGE, HEAD-off): data-empty/-distinct compile and evaluate 0 at all levels on HEAD (L34R8 refused); data-write-bad refused CBL-67 at all four levels on HEAD (L34R8 0/6-0-0-0, STAGE 6 everywhere); select-write, map-write, map-search compile and evaluate 0 at all levels (L34R8 refused); map-both-bytes/-data HEAD exit 0 at all levels (L34R8 6/0/0/0, STAGE 6). All three findings fixed. N1–N4 battery: `fe/fe_probes.py` (175 programs × HEAD/HEAD-off/STAGE × O0/1/3/default + hook); full table in `fe/fe_run.log`. Write coverage: `MOVE 1 TO W` inside IF/ELSE/EVALUATE/WHEN OTHER/PERFORM UNTIL/VARYING/SEARCH WHEN/AT END/MAP body/performed paragraph/PERFORM THRU/ON SIZE ERROR/nested → hook `W: Unknown` and `IF W = 1` compiles everywhere (no missed write). N2 group member, VALUE clause, OCCURS subordinate, picless item: HEAD value = STAGE value. N3 values with pluc: `K = V`, `K < V` (bytes true/false), INTEGER maps, DATA maps, SELECT = SELECT, SELECT vs MAP DATA binder — HEAD correct at O0/1/3/default where STAGE faulted (`Expected integer constant`); Data ordering and Data-vs-literal refused.
1. Hand-built UPLC (`hand/hand.ml`, 102 rows incl. TLocated variants; `hand-reference.log`; pluc cross-check in `hand/out`): every well-typed row keeps its value through `optimize_at_level O3`; near-misses stay non-total (wrong force counts, 1/3-branch cases, partial/over-saturated scrutinees, failing branch, failing condition argument, nested ifThenElse condition, 4-argument ifThenElse, testBit out of domain, ed25519 bad key); only the deliberately ill-typed witnesses (`equalsInteger #78 1`, `nullList 1`, `equalsData` on bytestrings, `equalsString` on bytestrings) flip fail→42, per the documented precondition. All 16 `bool_returning_builtin` members evaluate to `con bool` in fixed pluc at the required saturation (testbit unparseable, see N4; eqdata after `(i n)`→`(I n)` syntax fix), and each has the force/arity the rule requires (`total_builtin_type_vars`/`total_static_arity`, PV11 signatures).
2. Precondition: rule (a)'s condition and rule (b')'s scrutinee rest on it; the comment is exact about *what* rests on it but its front-end guarantee is violated in B1–B3 and unmet in B4. Sibling languages (`sib/`): PasCard refuses non-canonical shapes (PASC-P5-E012/-CLI-LEGACY-RETIRE), AdaBasic refuses string literals in comparisons (ABAS-E2210) and a literal IF with no lowering (E2401), Karda refuses `1 = "a"`, `"a" = 1` and even `1 = 2` (KARD-E2304), CardaLog has no `=`; each identically at -O 0/1/3/default. No sibling O0-reject/O3-accept found.
3. Hook = check by construction (same `operand_runtime_kind`); every refusal wording matched the hooked kind; CBL-67 Data wording/location as documented (`cannot compare Data item SLX with numeric literal 7`, Data-side span; `Data supports only equality` hint at the left operand).
4. Byte sweep (`sweep2/mini.sh`, 77 tracked programs: test/family/cabol, examples/*.cabol, examples/complex, 15 test/contracts): HEAD-off ≡ STAGE at O0/O1/O3/default for all 77; HEAD rules-on differs only for `test/contracts/string_unstring_test.cabol` at O3 and default; O0 identical everywhere. Full 765-program sweep (`sweep/sweep.sh`, log `sweep/sweep.log`) still running at write time with no diff lines through examples/. Judge: recomputed from `takeover/totprec/judge-r9/decision.json` (85 programs): cabol 301500.6975586 → 297275.3453398, adabasic/cardalog/karda/pascard equal, the single changed program is string-unstring-cabol/fc00_byte 34990.45 → 30765.10 (recorded run, not re-measured).
5. Suites (`tests/chain.log`, all `OUNIT_RUNNER=sequential`, HEAD-built exes): nonbool 10/10; o3 differential default 4/4 and `O3_DIFF_SEEDS=1000` 4/4; binder_select_data 33/33; homonyms 36/36 (MAIN0); r8 29/29 (L37F); CBL77 134/134 (L36F); contains_linkage_occurs 20/20; LSP parity 3/3; lane 38 write_precision 15, r4 14, r5 25, r6 10, r7 19, homonyms_precedence 33 (L36F); parity 3/3; unknown_is_main 279 (L37F+MAIN0); table_field 70/70 and matrix 3244/3244 with R13, 0 skips; `make test-register-numbers` OK. Mutations (scratch copies `mutant/mutant_a.ml`: rule (a) accepts any total condition; `mutant_b.ml`: rule (b') accepts 1 or 2 branches): the suite's unit pins catch both (4 and 1 pins fail). Re-pins: h67-loopK, h66-loopK, h66-mapK — STAGE and MAIN0 compile and fault at run time at O0 and O3 (`Expected bytestring/bool constant`), HEAD refuses: legitimate. r8-n3-homonym-link: HEAD emits `unIData`+`equalsInteger`, L37F/STAGE `unBData`+`equalsByteString` against an integer literal (cannot succeed): legitimate. Matrix F9 cells: base pinned (0,6) (ran and faulted), now Ref with ibytes=false: legitimate. Parity/lane-38 r4/r5/r8 wording re-pins are exact new messages with the base message kept. 528e8ec9c's r5 change is `?(base_message = message)` → `~base_message` (test-only). No weakened assertion found.
6. `git diff 6bc8f3e79..HEAD` on the protected paths and the parser/AST/examples stat: empty.

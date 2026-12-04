# Critical review: CABOL language-family Tier-1+2 residual completion

You are **qwen3.8-max**. Perform an **adversarial product-honesty review** of the claimed Tier-1+2 residual completion for the CABOL monorepo (Cardano DSL family: CABOL, PasCard, AdaBasic, CardaLog, Karda).

## Context

Project claimed all Tier-1 and Tier-2 IDs **done** per:
- `lode/language-family/GOAL-TIER12-RESIDUAL-COMPLETE.md`
- `lode/language-family/TIER12-RESIDUAL-STATUS.md` (living status)

Controller tip around `46e311aa` / `69754047`. Residual-bar (W6–W16) is **baseline**, not this DoD.

### Claimed Tier-1 done

| ID | Claim |
|----|--------|
| X1 | CABOL Residual_c01 language_id=cabol, redeemer+lovelace CEK |
| X2 | Sc_fixture outputs list + multi-asset teaching Value; multi-output fixtures |
| A1 | AdaBasic FOR EACH sum over multi-output SC Data + surface REQUIRE SC_OUTPUTS_SUM |
| L2 | CardaLog SC redeemer residual under BE-009 |
| K3/K4 | Karda surface TABLE/ROW/THRESHOLD + product CLI |
| A5 | AdaBasic CIP-57-shaped blueprint + --blueprint |
| L5 | CardaLog pluc costs |

### Claimed Tier-2 done

| ID | Claim |
|----|--------|
| X6 | Residual_list_rec Z-combinator recursive list sum N=12 |
| P1 | PasCard Bound_coll recursive sum via X6 |
| K1 | Karda recursive table bulk via X6 |
| K2 | Multi-column Constr 0 [I key; I lovelace] residual |

### Known honesty notes already in-tree

- Teaching Value is Constr 0 [I lov] not real Plutus Map Value
- Fee field still I lovelace_have for legacy
- X1 is residual CPS stamped cabol, not full surface CABOL multi-require lowering
- A1 AUDIT-FREEZE still lists multi-asset Map Value and FOR EACH o IN SC.OUTPUTS sugar as open polish
- L2 is redeemer-axis only (not full Tx.Outputs list relations)
- K1 residual may be flat IData list via X6, not recursive Constr multi-col schema walk
- CardaLog optional X6 SKIP; bulk still N≤8
- Karda SC residual depth N/A in matrix

## Dossier facts (from tree)

=== HEAD ===
eb0325b2f278e1723ea34cb7aba724eb79c5f214
=== A1 residual APIs ===
src/adabasic/residual.mli:306:val eval_tx_outputs_residual :
src/adabasic/residual.mli:317:val default_tx_outputs_foreach_reject_message : string
src/adabasic/residual.mli:321:val compile_tx_outputs_foreach_cps :
src/adabasic/residual.mli:328:val compile_tx_outputs_foreach_outcome :
src/adabasic/residual.mli:337:val eval_tx_outputs_foreach_sum :
src/adabasic/residual.mli:344:val eval_tx_outputs_foreach_sum_fx :
src/adabasic/surface.ml:1021:    ([REQUIRE SC_OUTPUTS_SUM >= N])?
src/adabasic/surface.ml:1024:    has no container name and routes to [Residual_sc_outputs_foreach] which
src/adabasic/surface.ml:1028:  String.starts_with ~prefix:"REQUIRE SC_OUTPUTS_SUM " ul
src/adabasic/surface.ml:1030:(** Parse [REQUIRE SC_OUTPUTS_SUM >= N] → [Residual_sc_outputs_foreach]. *)
src/adabasic/surface.ml:1033:  | "REQUIRE" :: "SC_OUTPUTS_SUM" :: ">=" :: thr :: [] -> (
src/adabasic/surface.ml:1038:               "REQUIRE SC_OUTPUTS_SUM >= N: threshold %S is not an int" thr)
src/adabasic/surface.ml:1042:              Residual_sc_outputs_foreach
src/adabasic/surface.ml:1044:  | _ -> Error "expected: REQUIRE SC_OUTPUTS_SUM >= N"
src/adabasic/surface.ml:1388:                (* A1: REQUIRE SC_OUTPUTS_SUM >= N → real SC Data FOR EACH. *)
src/adabasic/surface.ml:1701:  | Residual_sc_outputs_foreach { threshold; reject_message = _; cont } ->
src/adabasic/surface.ml:1702:      Printf.sprintf "REQUIRE SC_OUTPUTS_SUM >= %d\n%s" threshold (pp_stmt cont)
=== X1 Residual_c01 ===
5:    Stamped [language_id = "cabol"] so family agreement names a CABOL residual
10:let language_id = "cabol"
101:    language_id;
112:    language_id;
122:let eval_c01 ?(redeemer_need = 0) ?(need = 5)
=== X6 Residual_list_rec ===
4:    the existing [VBuiltin "fix"] Z combinator (see codegen_textual) plus
5:    BE-009 list primops. The list length is {e not} unrolled into a fixed
15:let policy_note =
22:    Right-fold over [items] so the emitted CPS is a fixed-size constructor
95:  (* fix (λself. λxs. λacc. walk_body) list 0 *)
96:  let fix_term : Cps_ast.term =
98:      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
119:           fix_term,
156:let eval_sum ?(reject_message = default_reject) ~threshold ~items () :
=== CardaLog L2 - redeemer only? ===
1117:      (e.g. inputs vs. outputs) are each folded on-chain and compared with
1470:    the residual to project the SC redeemer axis (a fixture field) out of the
1472:    it to a threshold — the decision term reads the redeemer off the Data via
1473:    BE-009 primops, so two SC blobs with different redeemer fields yield
1480:    Tier-12 X1): SC = [Constr 0 [TxInfo; redeemer; scriptInfo]], redeemer =
1481:    [I redeemer_int]. Primop walk (BE-009 fragment only):
1484:PUnConstrData ctx → Pair(0, [txInfo; redeemer; scriptInfo])
1485:PSndPair           → [txInfo; redeemer; scriptInfo]
1486:PTailList          → [redeemer; scriptInfo]        skip txInfo
1487:PHeadList          → redeemer = I redeemer_int
1488:PUnIData           → redeemer_int : Integer
1489:PLte [threshold; redeemer_int] → ok   accept iff threshold ≤ redeemer
1497:    fixture's redeemer reaches [threshold] (a CardaLog sum-threshold shape
1498:    where the single projected integer is the "sum" of the redeemer column). *)
1500:(** Build the SC-redeemer-residual CPS body. Accept iff the redeemer integer
1502:    [threshold ≤ redeemer_int]. *)
1504:let residual_sc_redeemer_body (sp : Cps_builder.span) ~(reject_message : string)
1507:    (* sc_pair → [txInfo; redeemer; scriptInfo] *)
1509:       (* skip txInfo → [redeemer; scriptInfo] *)
1511:          (* redeemer = I redeemer_int *)
1512:          (Cps_builder.letcont sp "k_l2_red_data" [ "redeemer_data" ]
1513:             (* redeemer Data → Integer *)
1515:                (* accept iff threshold ≤ redeemer_int *)
1525:                   [ Cps_builder.var sp "redeemer_data" ] "k_l2_red_int"))
1535:(** Compile a residual that projects the redeemer off the shared SC Data blob
=== Karda K1 - flat IData via X6? ===
356:    {b Not full table fusion.} Full recursive ArrayCore map/filter/group
456:    [is_unsupported]. Full recursive ArrayCore table kernels (unbounded fold,
498:val bulk_table_row_multicol_sum_residual_program :
511:val compile_bulk_table_row_multicol_sum_residual :
520:(** {1 T12 K1 — recursive table bulk N>8 via X6 substrate}
522:    A recursive table-sum residual that is {e not} subject to the N≤
524:    (X6 substrate [Cabol_backend.Residual_list_rec]), so [amounts] may carry
528:(** Compile a K1 recursive table-sum residual: accept iff sum(amounts) ≥
532:val compile_table_sum_recursive_residual :
541:(** Compile + BE-009 evaluate the K1 recursive table-sum residual (Unit arg;
543:val eval_table_sum_recursive_residual :
=== PasCard P1 ===
95:val to_recursive_sum_cps :
102:(** Compile {!to_recursive_sum_cps} stamped [language_id = "pascard"] (Tier-12
104:val compile_recursive_sum :
=== X2 multi-asset honesty ===
63:    for teaching fixtures (Just with fields). *)
78:    Real Plutus Value is [Map CurrencySymbol (Map TokenName Integer)]. Residual
82:    - optional multi-asset teaching: [Constr 0 [ I lovelace; I token_amount ]]
85:let data_teaching_value ~(lovelace : int) ?(token_amount : int option = None) ()
98:let data_teaching_txout ~(address : string) ~(lovelace : int)
103:      data_teaching_value ~lovelace ~token_amount ();
110:    - [outputs] (index 2): [DataList] of teaching TxOut carrying lovelace_have
113:      walks that project the fee teaching axis (W9–W11 PasCard/AdaBasic).
130:           data_teaching_txout
142:      (* 2 outputs — X2 list materialization (1+ teaching TxOut) *)
163:(** Project lovelace amounts from TxInfo [outputs] teaching TxOut list.
165:    Returns [Error] if shape is not the teaching encoding above. Used by tests
179:            | _ -> Error "TxOut: expected teaching Constr [addr; Value; …]"
202:    Optional [~output_lovelaces] materializes multiple teaching TxOut rows in
411:(** C01 reject: deadline fails teaching check [500 < deadline_ms]
=== AUDIT-FREEZE A1 open items ===
11:SC-Data lovelace, **the C01 product residual**, **FOR EACH RESIDUAL** surface
21:`FREEZE-CANDIDATE: adabasic residual path W6–W15+T12/A1 (test-adabasic = 144; C01 product residual + pluc cost + FOR EACH RESIDUAL alias + MAP + W15 TX_OUTPUTS stand-in + T12 SC-Data Tx.Outputs residual (UnListData) + explain/format CLI + CONST + widened comparisons; multi-output FOR EACH fold, full BASIC, ledger costs open).`
156:### W12 / ABAS-3 — FOR EACH RESIDUAL surface alias + bounded-loops bar
164:- `FOR EACH RESIDUAL i = lo TO hi >= N` (ABAS-3 W12 alias)
170:- `test_w12_for_each_residual_negatives` — six malformed `FOR EACH RESIDUAL`
187:`Tx.Outputs` FOR EACH (still open — see open gaps).
231:fold time; `MAP_SUM` / `FOR EACH RESIDUAL v IN map` compile to
239:REM or: FOR EACH RESIDUAL v IN m >= 6
252:- `test_w14_map_for_each_residual_alias` — `FOR EACH RESIDUAL v IN m >= N`
256:- `test_w14_map_negatives` — malformed MAP_SUM / FOR EACH / DIM forms located.
265:| ABAS-3 | choices, functions, **bounded loops** | **advanced (A1)**: residual FOR / FOR EACH / MAP / W15 stand-in + **T12 SC-Data Tx.Outputs residual** (head TxOut Value via UnListData); multi-output FOR EACH fold still open |
281:REM or: FOR EACH RESIDUAL o IN outs >= 6
284:The `FOR EACH RESIDUAL v IN <name>` form resolves its container kind at build
298:- `test_w15_tx_outputs_for_each_residual_alias` — `FOR EACH RESIDUAL o IN outs
300:- `test_w15_for_each_map_kind_regression` — `FOR EACH RESIDUAL v IN <map>` still
302:- `test_w15_for_each_undeclared_container` — `FOR EACH RESIDUAL v IN <undeclared>`
307:  TX_OUTPUTS` / `FOR EACH RESIDUAL o IN outs` forms located.
337:reducer. **A1 full FOR EACH** over multi-output list is shipped (see next
342:## A1 — real SC Tx.Outputs FOR EACH (multi-output sum fold)
344:**Closed** for the Tier-12 product-hard bar: residual FOR EACH walks **every**
353:| `REQUIRE SC_OUTPUTS_SUM >= N` | surface/IR FOR EACH entry |
384:1. **Tx.Outputs multi-output FOR EACH / sum fold** — **A1 closed** for
385:   residual FOR EACH sum over SC Data outputs list + surface
386:   `REQUIRE SC_OUTPUTS_SUM >= N` (see A1 section above). Still open
388:   surface keyword `FOR EACH o IN SC.OUTPUTS` sugar (alias of SC_OUTPUTS_SUM),

## Status file excerpt

See TIER12-RESIDUAL-STATUS.md claims of complete with coverage matrix.

## Your tasks

1. **Executive verdict**: Is "Tier-1+2 complete" honest as *product-hard residual parity*, or only as *process-closed residual-bar+next-slice*? Separate **process-closed** vs **semantic/product-closed**.

2. **Per-ID severity table** for every ID X1,X2,A1,L2,K3,K4,A5,L5,X6,P1,K1,K2:
   - severity: critical | high | medium | low | none
   - overclaim? (yes/no)
   - defect description
   - what "done" should have meant vs what shipped

3. **Cross-language parity gaps**: where one language is far behind peers on SC depth, CLI, pluc, bulk.

4. **Test theater risks**: hardcoded outcomes, head-only disguised as FOR EACH, language_id stamp without surface path, Skip theater, empty sourcemaps, host-fold only paths.

5. **Substrate gaps** (kernel/backend): UnListData incomplete? Value Map? inputs list? chooseList? source maps?

6. **Prioritized defect list** (DEF-001…): severity, component, fix sketch, suggested lane (pascard|adabasic|karda|cardalog|kernel|backend|controller).

7. **Recommended next goal scope**: 4–6 concurrent lanes max; what must be Phase S substrate first.

Be ruthless. Prefer false-negative (call out theater) over rubber-stamp. Do not invent files; ground in dossier + general knowledge of residual teaching systems.

Output markdown only. No API keys. No code patches longer than 20 lines.

(** Functional regressions for SQL scope, cardinality, and Option semantics.
    Runtime cases use both checked and unchecked compiled artifacts and both
    evaluators through the shared support harness. *)
open OUnit2
open Cardaql_test_support

let bytes_literal b =
  "X'" ^ (Bytes.to_seq b |> List.of_seq
    |> List.map (fun c -> Printf.sprintf "%02x" (Char.code c))
    |> String.concat "") ^ "'"
let source expression =
  "TARGET CARDANO_UPLC_V3; CREATE VALIDATOR Regression (SPENDING) AS ASSERT correct: " ^ expression ^ ";"
let ctx outputs = context ~outputs (spending (uI 0))
let run name expression cases =
  run_source ~path:(name ^ ".upql") (source expression) cases
let reject ?code expression =
  match Cabol_cardaql.Cardaql.program_of_source ~path:"regression.upql" (source expression) with
  | Ok _ -> assert_failure ("expected a static rejection: " ^ expression)
  | Error ds ->
      assert_bool "error diagnostic" (List.exists (fun d -> d.D.severity = D.Error) ds);
      match code with
      | None -> ()
      | Some code ->
          assert_bool ("expected " ^ code ^ ": " ^ diag_text ds)
            (List.exists (fun d -> d.D.code = code) ds)

let test_asset_parent _ =
  (* An output_assets row is indexed by an actual output, not whichever
     UTXO-shaped relation happens to expose a matching idx. *)
  List.iter (fun expression -> reject ~code:"CQL-E3021" expression)
    [ "EXISTS (SELECT 1 FROM tx_inputs i JOIN tx_output_assets a ON a.output_idx = i.idx WHERE a.qty = 1)";
      "EXISTS (SELECT 1 FROM tx_outputs o JOIN tx_input_assets a ON a.input_idx = o.idx WHERE a.qty = 1)";
      "EXISTS (SELECT 1 FROM tx_reference_inputs i JOIN tx_input_assets a ON a.input_idx = i.idx WHERE a.qty = 1)" ];
  reject ~code:"CQL-E3021"
    "EXISTS (WITH tx_info AS (SELECT o.lovelace AS fee FROM tx_outputs o) SELECT 1 FROM tx_outputs a JOIN tx_info t ON t.fee = a.lovelace)";
  let asset_out = txout ~assets:[policy_id, token, 1] (addr_pkh buyer) 3 in
  run "output_asset_parent"
    "EXISTS (SELECT 1 FROM tx_outputs o JOIN tx_output_assets a ON a.output_idx = o.idx WHERE o.idx = 1 AND a.qty = 1)"
    [ "asset belongs to second output", true, ctx [txout (addr_pkh seller) 2; asset_out];
      "asset belongs to first output", false, ctx [asset_out; txout (addr_pkh seller) 2] ]

let test_cte_scope _ =
  reject "EXISTS (WITH selected AS (SELECT o.lovelace AS amount FROM tx_outputs o) SELECT 1 FROM selected s WHERE o.lovelace = 5)";
  run "cte_alias_reuse"
    "EXISTS (WITH selected AS (SELECT o.lovelace AS amount FROM tx_outputs o) SELECT 1 FROM selected o WHERE o.amount = 5)"
    [ "projected alias owns its columns", true, ctx [txout (addr_pkh buyer) 5];
      "projected value differs", false, ctx [txout (addr_pkh buyer) 4] ];
  reject "EXISTS (WITH first AS (SELECT o.lovelace AS amount FROM tx_outputs o), second AS (SELECT p.amount FROM first p WHERE o.lovelace = 5) SELECT 1 FROM second s)"

let test_scalar_where _ =
  run "scalar_without_from_where"
    "COALESCE((SELECT 7 WHERE FALSE), 9) = 9 AND COALESCE((SELECT 7 WHERE TRUE), 9) = 7 AND NOT EXISTS (SELECT 1 WHERE FALSE) AND EXISTS (SELECT 1 WHERE TRUE)"
    [ "WHERE filters singleton selection", true, ctx [] ];
  run "scalar_without_from_dynamic_where"
    "COALESCE((SELECT 7 WHERE (SELECT COUNT(*) FROM tx_outputs) = 1), 9) = 7"
    [ "dynamic WHERE true", true, ctx [txout (addr_pkh buyer) 2];
      "dynamic WHERE false", false, ctx [] ]

let test_scalar_cardinality _ =
  let seller_literal = bytes_literal seller in
  let expression =
    "COALESCE((SELECT o.address_pkh FROM tx_outputs o), " ^ seller_literal ^ ") = " ^ seller_literal in
  let null_row = txout (addr_script script_hash) 2 in
  let present_row = txout (addr_pkh seller) 3 in
  run "scalar_rows_include_null" expression
    [ "zero rows defaults", true, ctx [];
      "one NULL row defaults", true, ctx [null_row];
      "one present row", true, ctx [present_row];
      "two NULL rows reject", false, ctx [null_row; null_row];
      "NULL then present rejects", false, ctx [null_row; present_row];
      "present then NULL rejects", false, ctx [present_row; null_row];
      "duplicate present rows reject", false, ctx [present_row; present_row] ]

let test_coalesce_types _ =
  let seller_literal = bytes_literal seller in
  run "coalesce_null_literal"
    ("COALESCE(NULL, 1) = 1 AND COALESCE(NULL, NULL, 2) = 2 AND COALESCE(NULL, " ^ seller_literal ^ ") = " ^ seller_literal)
    [ "NULL adopts fallback type", true, ctx [] ];
  run "coalesce_hash_fallback"
    ("EXISTS (SELECT 1 FROM tx_outputs o WHERE COALESCE(o.address_pkh, " ^ seller_literal ^ ") = " ^ seller_literal ^ ")")
    [ "NULL hash falls back to bytes", true, ctx [txout (addr_script script_hash) 2];
      "present hash preserved", true, ctx [txout (addr_pkh seller) 2];
      "different hash preserved", false, ctx [txout (addr_pkh buyer) 2] ]

let test_projected_aggregate_coalesce _ =
  run "coalesce_inside_select"
    "(SELECT COALESCE(SUM(o.lovelace), 0) FROM tx_outputs o) = 0 AND (SELECT COALESCE(MIN(o.lovelace), 8) FROM tx_outputs o) = 8 AND (SELECT COALESCE(MAX(o.lovelace), 9) FROM tx_outputs o) = 9"
    [ "aggregate NULL defaults inside SELECT", true, ctx [];
      "nonempty aggregates keep values", false, ctx [txout (addr_pkh buyer) 2] ];
  run "aggregate_exists_after_filter"
    "EXISTS (SELECT COUNT(*) FROM tx_outputs WHERE FALSE) AND EXISTS (SELECT SUM(o.lovelace) FROM tx_outputs o WHERE FALSE)"
    [ "ungrouped aggregate emits a row even for no input", true, ctx [];
      "WHERE filters rows before aggregation", true, ctx [txout (addr_pkh buyer) 2] ];
  run "coalesce_inside_select_nonempty"
    "(SELECT COALESCE(SUM(o.lovelace), 99) FROM tx_outputs o) = 5"
    [ "aggregate folds both rows", true, ctx [txout (addr_pkh buyer) 2; txout (addr_pkh buyer) 3];
      "empty uses explicit fallback", false, ctx [] ]

let test_negation_through_case _ =
  List.iter (fun expression -> reject ~code:"CQL-E3018" expression)
    [ "EXISTS (SELECT 1 FROM tx_outputs o WHERE NOT (CASE WHEN TRUE THEN o.address_pkh = X'00' ELSE FALSE END))";
      "EXISTS (SELECT 1 FROM tx_outputs o WHERE NOT (CASE WHEN o.address_pkh = X'00' THEN TRUE ELSE FALSE END))";
      "EXISTS (SELECT 1 FROM tx_outputs o WHERE CASE WHEN TRUE THEN NOT (o.address_pkh = X'00') ELSE FALSE END)" ]

let test_nested_unbounded_scans _ =
  List.iter (fun expression -> reject ~code:"CQL-E3021" expression)
    [ "EXISTS (SELECT 1 FROM tx_outputs o WHERE EXISTS (SELECT 1 FROM tx_inputs i WHERE i.lovelace = o.lovelace))";
      "EXISTS (SELECT 1 FROM tx_outputs o WHERE (SELECT COUNT(*) FROM tx_signatories s) > 0)";
      "EXISTS (SELECT 1 FROM tx_outputs o WHERE COALESCE((SELECT SUM(i.lovelace) FROM tx_inputs i), 0) >= o.lovelace)";
      "EXISTS (SELECT 1 FROM tx_outputs o JOIN tx_output_assets a ON a.output_idx = o.idx JOIN tx_output_assets b ON b.output_idx = o.idx WHERE a.qty = b.qty)" ];
  run "nested_singleton_is_bounded"
    "EXISTS (SELECT 1 FROM tx_outputs o WHERE EXISTS (SELECT 1 FROM tx_info t WHERE t.fee = o.lovelace))"
    [ "singleton correlated to output", true, ctx [txout (addr_pkh buyer) 1];
      "singleton predicate false", false, ctx [txout (addr_pkh buyer) 2] ]

let test_discarded_projection_typing _ =
  List.iter (fun expression -> reject expression)
    [ "(SELECT COUNT(1 + TRUE) FROM tx_outputs) >= 0";
      "(SELECT COUNT(length(1)) FROM tx_outputs) >= 0";
      "EXISTS (SELECT missing_column FROM tx_outputs)" ];
  (* SQL EXISTS checks row presence. Its projection is still resolved and
     typed, but an otherwise valid expression need not be evaluated. *)
  run "exists_ignores_projection_value"
    "EXISTS (SELECT 1 / 0 FROM tx_outputs)"
    [ "present row does not divide", true, ctx [txout (addr_pkh buyer) 2];
      "empty relation stays false", false, ctx [] ]

let test_invariant_typechecking _ =
  let text = "CREATE VALIDATOR V (SPENDING) ASSERT ok: TRUE; BLASTER INVARIANT bad: 1 + TRUE = 3;" in
  match Cabol_cardaql.Cardaql.program_of_source ~path:"bad_invariant.upql" text with
  | Ok _ -> assert_failure "ill-typed invariant was ignored"
  | Error ds ->
      assert_bool "invariant receives full IR type validation"
        (List.exists (fun d -> d.D.severity = D.Error) ds)

(** Wave 4A defect 4a: a nullable pin must not fuse the asset lookup.
    [o.address_pkh] is NULL for script-address outputs; fusing would
    evaluate the raw pin projection on those rows (trapping) instead
    of the total unfused comparison. The script row is skipped and
    the later payment-key row still matches. *)
let test_nullable_pin_fusion _ =
  let pol = bytes_literal policy_id in
  let expression =
    "EXISTS (SELECT 1 FROM tx_outputs o JOIN tx_output_assets a ON a.output_idx = o.idx WHERE a.policy_id = "
    ^ pol ^ " AND a.asset_name = o.address_pkh AND a.qty >= 1)"
  in
  let script_out =
    txout ~assets:[ policy_id, seller, 1 ] (addr_script script_hash) 5
  in
  let pkh_out = txout ~assets:[ policy_id, seller, 1 ] (addr_pkh seller) 5 in
  let wrong_name =
    txout ~assets:[ policy_id, token, 1 ] (addr_pkh seller) 5
  in
  run "nullable_pin_no_trap" expression
    [ "null pin row skipped, present row matches", true, ctx [ script_out; pkh_out ];
      "only null pin rows", false, ctx [ script_out ];
      "present pin, wrong asset name", false, ctx [ wrong_name ] ]

(** Wave 4A defect 4b: a qualified [alias.col] resolves against the
    row alias even when the [DATUM] variable shares the alias name;
    the datum stays reachable through its kind name. *)
let test_alias_shadow _ =
  let src =
    "TARGET CARDANO_UPLC_V3;\n"
    ^ "CREATE TYPE SaleDatum AS (seller BYTES(28), price INT);\n"
    ^ "CREATE VALIDATOR V (SPENDING) DATUM d SaleDatum AS ASSERT ok: "
    ^ "EXISTS (SELECT 1 FROM tx_outputs d WHERE d.lovelace >= datum.price);"
  in
  let datum = uC 0 [ uB seller; uI 50 ] in
  let c lovelace =
    context ~outputs:[ txout (addr_pkh seller) lovelace ] (spending datum)
  in
  run_source ~path:"alias_shadow.upql" src
    [ "qualified aliascol reads the row", true, c 100;
      "qualified aliascol compares lovelace", false, c 10 ]

(** Wave 4A defect 4c: [SUM] asset fusion must keep the parent
    identity gate: an [tx_output_assets] join correlated to a
    [tx_inputs] row is refused (CQL-E3021), not fused into an
    [OutAsset] lookup on the wrong UTXO. The correctly-parented
    sum still fuses and totals. *)
let test_sum_parent_identity _ =
  let pol = bytes_literal policy_id in
  let tok = bytes_literal token in
  reject ~code:"CQL-E3021"
    ("COALESCE((SELECT SUM(a.qty) FROM tx_inputs i JOIN tx_output_assets a ON a.output_idx = i.idx WHERE a.policy_id = "
     ^ pol ^ " AND a.asset_name = " ^ tok ^ "), 0) = 3");
  let expression =
    "COALESCE((SELECT SUM(a.qty) FROM tx_outputs o JOIN tx_output_assets a ON a.output_idx = o.idx WHERE a.policy_id = "
    ^ pol ^ " AND a.asset_name = " ^ tok ^ "), 0) = 7"
  in
  let o1 = txout ~assets:[ policy_id, token, 3 ] (addr_pkh seller) 5 in
  let o2 = txout ~assets:[ policy_id, token, 4 ] (addr_pkh buyer) 5 in
  let o3 = txout ~assets:[ policy_id, token, 3 ] (addr_pkh seller) 5 in
  run "asset_sum_parent" expression
    [ "correct parent sums both outputs", true, ctx [ o1; o2 ];
      "missing one output shortens the sum", false, ctx [ o3 ] ]

(** Wave-5A 4a: CASE-wrapped aggregates take the aggregate scalar
    route (both [CASE WHEN .. THEN SUM ..] and
    [SUM(CASE WHEN .. END)] shapes under COALESCE). *)
let test_case_wrapped_aggregate _ =
  run "case_wrapped_sum"
    "COALESCE((SELECT CASE WHEN TRUE THEN SUM(o.lovelace) ELSE 0 END FROM tx_outputs o), 0) = 5"
    [ "CASE-wrapped SUM folds rows", true,
      ctx [ txout (addr_pkh buyer) 2; txout (addr_pkh buyer) 3 ];
      "empty folds to fallback", false, ctx [] ];
  run "agg_of_case"
    "COALESCE((SELECT SUM(CASE WHEN o.lovelace > 2 THEN o.lovelace ELSE 0 END) FROM tx_outputs o), 0) = 3"
    [ "SUM over CASE sums only matching rows", true,
      ctx [ txout (addr_pkh buyer) 2; txout (addr_pkh buyer) 3 ];
      "wrong total rejects", false,
      ctx [ txout (addr_pkh buyer) 2; txout (addr_pkh buyer) 2 ] ];
  (* -: a bare nullable aggregate without COALESCE still refuses. *)
  reject
    "(SELECT CASE WHEN TRUE THEN SUM(o.lovelace) ELSE 0 END FROM tx_outputs o) = 5"

(** Wave-5A 4b: mixed aggregate CTEs — closed-constant columns
    evaluate once; bare row-dependent columns refuse statically. *)
let test_mixed_cte_scalarize _ =
  run "mixed_cte_constant"
    "EXISTS (WITH t AS (SELECT 7 AS seven, COUNT(*) AS n FROM tx_outputs o) SELECT 1 FROM t WHERE t.seven = 7 AND t.n >= 1)"
    [ "constant column present with rows", true,
      ctx [ txout (addr_pkh buyer) 2; txout (addr_pkh buyer) 3 ];
      "count column is zero with no rows", false, ctx [] ];
  reject ~code:"CQL-E3025"
    "EXISTS (WITH t AS (SELECT o.lovelace AS amount, COUNT(*) AS n FROM tx_outputs o) SELECT 1 FROM t WHERE t.n >= 1)"

(** Wave-5A 4c: duplicate validator-level CTE names refuse. *)
let test_validator_cte_dups _ =
  let dup =
    "TARGET CARDANO_UPLC_V3; CREATE VALIDATOR V (SPENDING) AS WITH t AS (SELECT o.lovelace AS amount FROM tx_outputs o), t AS (SELECT o.lovelace AS amount FROM tx_outputs o WHERE o.lovelace > 100) ASSERT ok: EXISTS (SELECT 1 FROM t WHERE t.amount = 5);"
  in
  (match Cabol_cardaql.Cardaql.program_of_source ~path:"dup-cte.upql" dup with
   | Ok _ -> assert_failure "duplicate validator CTE accepted"
   | Error ds ->
       assert_bool "duplicate CTE diagnostic"
         (List.exists (fun d -> d.D.severity = D.Error) ds));
  run_source ~path:"uniq-cte.upql"
    "TARGET CARDANO_UPLC_V3; CREATE VALIDATOR V (SPENDING) AS WITH t AS (SELECT o.lovelace AS amount FROM tx_outputs o) ASSERT ok: EXISTS (SELECT 1 FROM t WHERE t.amount = 5);"
    [ "unique validator CTE compiles and runs", true,
      ctx [ txout (addr_pkh buyer) 5 ];
      "unique validator CTE mismatch rejects", false,
      ctx [ txout (addr_pkh buyer) 4 ] ]

let () = run_test_tt_main ("cardaql_regressions" >::: [
  "discarded projections still typecheck" >:: test_discarded_projection_typing;
  "nested unbounded scans" >:: test_nested_unbounded_scans;
  "full invariant type validation" >:: test_invariant_typechecking;
  "asset relation parent identity" >:: test_asset_parent;
  "CTE local alias isolation" >:: test_cte_scope;
  "scalar SELECT WHERE without FROM" >:: test_scalar_where;
  "scalar row cardinality counts NULL" >:: test_scalar_cardinality;
  "COALESCE resolves literal and hash types" >:: test_coalesce_types;
  "COALESCE inside aggregate projection" >:: test_projected_aggregate_coalesce;
  "nullable negation through CASE" >:: test_negation_through_case;
  "nullable pin lookup fusion" >:: test_nullable_pin_fusion;
  "qualified alias vs datum var" >:: test_alias_shadow;
  "SUM fusion parent identity" >:: test_sum_parent_identity;
  "CASE-wrapped aggregates" >:: test_case_wrapped_aggregate;
  "mixed-CTE scalarize" >:: test_mixed_cte_scalarize;
  "validator CTE duplicates" >:: test_validator_cte_dups ])

open OUnit2
open Cardaql_test_support

let wrap expr =
  "TARGET CARDANO_UPLC_V3;\nCREATE VALIDATOR Guards (SPENDING) AS\n  ASSERT bounded: " ^ expr ^ ";\n"

let reject ?code source =
  match Cabol_cardaql.Cardaql.program_of_source ~path:"guardrails.upql" source with
  | Ok _ -> assert_failure ("expected rejection: " ^ source)
  | Error [] -> assert_failure "rejection without diagnostic"
  | Error ds ->
      let errors = List.filter (fun d -> d.D.severity = D.Error) ds in
      assert_bool "error severity" (errors <> []);
      (match code with
      | None -> ()
      | Some expected ->
          assert_bool ("expected " ^ expected ^ ": " ^ diag_text ds)
            (List.exists (fun d -> d.D.code = expected) errors));
      List.iter (fun d -> match d.D.primary with
        | Some loc ->
            assert_equal ~printer:Fun.id "guardrails.upql" loc.D.filename;
            assert_bool "positive source line" (loc.line_start > 0);
            assert_bool "ordered source span" (loc.line_end >= loc.line_start)
        | None -> assert_failure ("unlocated diagnostic: " ^ D.to_string d)) errors

let test_nullable_negation _ =
  List.iter (fun expr -> reject ~code:"CQL-E3018" (wrap expr))
    [ "EXISTS (SELECT 1 FROM tx_outputs o WHERE o.address_pkh <> X'00')";
      "EXISTS (SELECT 1 FROM tx_outputs o WHERE NOT (o.script_hash = X'00'))";
      "EXISTS (SELECT 1 FROM tx_outputs o WHERE o.datum_hash <> X'00')" ]

let test_cross_joins _ =
  List.iter (fun expr -> reject ~code:"CQL-E3021" (wrap expr))
    [ "EXISTS (SELECT 1 FROM tx_outputs o, tx_inputs i WHERE o.lovelace = i.lovelace)";
      "EXISTS (SELECT 1 FROM tx_outputs a JOIN tx_outputs b ON a.lovelace = b.lovelace)" ]

let test_grouping _ =
  reject ~code:"CQL-E3022"
    (wrap "EXISTS (SELECT COUNT(*) FROM tx_outputs o GROUP BY o.lovelace)")

let test_unordered _ =
  let tables = [ "tx_mint"; "tx_output_assets"; "tx_input_assets";
    "tx_withdrawals"; "tx_votes"; "tx_datums"; "tx_redeemers" ] in
  List.iter (fun table ->
    List.iter (fun suffix -> reject ~code:"CQL-E3024"
      (wrap ("EXISTS (SELECT 1 FROM " ^ table ^ " m " ^ suffix ^ ")")))
      [ "ORDER BY 1"; "LIMIT 1"; "OFFSET 1"; "WHERE m.idx = 0" ]) tables

let test_recursive_and_mutation _ =
  reject (wrap "EXISTS (WITH RECURSIVE c AS (SELECT 1 FROM tx_outputs) SELECT 1 FROM c)");
  List.iter (fun source -> reject source)
    [ "INSERT INTO tx_outputs VALUES (1);";
      "DELETE FROM tx_outputs;";
      "UPDATE tx_outputs SET lovelace = 1;";
      "DROP TABLE tx_outputs;";
      "ALTER TABLE tx_outputs ADD x INT;" ]

let test_aggregate_option _ =
  List.iter (fun aggregate ->
    reject (wrap ("(SELECT " ^ aggregate ^ "(o.lovelace) FROM tx_outputs o) >= 0")))
    [ "SUM"; "MIN"; "MAX" ]

let test_variants _ =
  let prelude = "CREATE VARIANT Action AS (A(x INT), B());\nCREATE VALIDATOR V (SPENDING) REDEEMER r Action AS ASSERT ok: " in
  reject (prelude ^ "CASE WHEN r IS A(x) THEN x >= 0 END;");
  reject (prelude ^ "CASE WHEN r IS A(x) THEN x >= 0 WHEN r IS B() THEN x >= 0 END;");
  reject (prelude ^ "CASE WHEN r IS A() THEN TRUE WHEN r IS B() THEN TRUE END;")

let test_type_and_purpose_errors _ =
  reject (wrap "1 + TRUE = 2");
  reject (wrap "missing.field = 1");
  reject (wrap "own_mint.policy_id = X'00'");
  reject "TARGET UPLCRANE_V1; CREATE VALIDATOR V (MINTING) AS ASSERT ok: TRUE;"

let test_location _ =
  let source = "-- first line\nCREATE VALIDATOR V (SPENDING) AS\nASSERT ok: 1 + ;" in
  match Cabol_cardaql.Cardaql.program_of_source ~path:"broken.upql" source with
  | Error (d :: _) ->
      (match d.D.primary with
       | Some l -> assert_equal ~printer:string_of_int 3 l.D.line_start
       | None -> assert_failure "syntax error has no location")
  | _ -> assert_failure "expected a located syntax error"

let test_lexer_columns _ =
  let module L = Cabol_cardaql.Cardaql_lex in
  let line = "  CREATE VALIDATOR v (MINTING) AS ASSERT TRUE;" in
  let tokens = L.tokenize ~path:"columns.upql" ("-- heading\n" ^ line) in
  let first = tokens.(0).L.span in
  assert_equal ~printer:string_of_int 2 first.D.line_start;
  assert_equal ~printer:string_of_int 2 first.D.col_start;
  assert_equal ~printer:string_of_int 8 first.D.col_end;
  let last = tokens.(Array.length tokens - 1).L.span in
  assert_equal ~printer:string_of_int (String.length line) last.D.col_start;
  try
    ignore (L.tokenize ~path:"columns.upql" "-- heading\n  @");
    assert_failure "invalid character accepted"
  with Cabol_cardaql.Cardaql_ast.Refuse (code, span, _, _) ->
    assert_equal "CQL-E3001" code;
    assert_equal ~printer:string_of_int 2 span.D.line_start;
    assert_equal ~printer:string_of_int 2 span.D.col_start;
    assert_equal ~printer:string_of_int 3 span.D.col_end

let () = run_test_tt_main ("cardaql_static" >::: [
  "nullable negation" >:: test_nullable_negation;
  "unbounded joins" >:: test_cross_joins;
  "dynamic group keys" >:: test_grouping;
  "unordered maps" >:: test_unordered;
  "recursive and DML" >:: test_recursive_and_mutation;
  "aggregate NULL requires coalesce" >:: test_aggregate_option;
  "variant exhaustiveness and scope" >:: test_variants;
  "typing and purpose" >:: test_type_and_purpose_errors;
  "precise source location" >:: test_location;
  "zero based lexer columns" >:: test_lexer_columns ])

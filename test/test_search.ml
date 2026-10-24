(** Test SEARCH statement parsing and transformation *)

open OUnit2
open Cabol_parser
open Cabol_common.Ast

let test_search_basic _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-search.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 MY-TABLE.
   05 MY-ITEM OCCURS 5 TIMES INDEXED BY IDX.
      15 ITEM-ID PIC 9(2).
01 SEARCH-VALUE PIC 9(2).

PROCEDURE DIVISION.
    MAIN.
        SEARCH MY-ITEM VARYING IDX
            AT END
                DISPLAY "Not found"
            WHEN ITEM-ID(IDX) = SEARCH-VALUE
                DISPLAY "Found it"
        END-SEARCH.
        GO-BACK.

END CONTRACT test-search.
|} in
  match Parse.parse_string ~filename:"test_search.cabol" code with
  | Ok prog ->
      (* Check that SEARCH statement was parsed *)
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      assert_equal 2 (List.length stmts); (* SEARCH and GO-BACK *)
      
      (* Check first statement is SEARCH *)
      (match (List.nth stmts 0).node with
       | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses }) ->
           assert_equal "MY-ITEM" table_name;
           assert_equal (Some "IDX") (Option.map (fun v -> v.Cabol_common.Ast.node) varying);
           assert_equal 1 (List.length at_end);
           assert_equal 1 (List.length when_clauses)
       | _ -> assert_failure "Expected SEARCH statement")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_search_all _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-search-all.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SORTED-TABLE.
   05 SORTED-ITEM OCCURS 10 TIMES INDEXED BY S-IDX.
      15 ITEM-KEY PIC 9(4).

PROCEDURE DIVISION.
    MAIN.
        SEARCH ALL SORTED-ITEM
            AT END
                DISPLAY "Key not found"
            WHEN ITEM-KEY(S-IDX) = 1234
                DISPLAY "Found key"
        END-SEARCH.
        GO-BACK.

END CONTRACT test-search-all.
|} in
  match Parse.parse_string ~filename:"test_search_all.cabol" code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      
      (* Check first statement is SEARCH ALL *)
      (match (List.nth stmts 0).node with
       | SearchStmt (SearchAll { table_name; at_end; when_clause }) ->
           assert_equal "SORTED-ITEM" table_name;
           assert_equal 1 (List.length at_end);
           let (_, when_stmts) = when_clause in
           assert_equal 1 (List.length when_stmts)
       | _ -> assert_failure "Expected SEARCH ALL statement")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_search_cps_transform _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-cps.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 MY-TABLE.
   05 MY-ENTRY OCCURS 3 TIMES INDEXED BY MY-IDX.
      15 MY-VALUE PIC 9.

PROCEDURE DIVISION.
    MAIN.
        SEARCH MY-ENTRY
            AT END
                DISPLAY "Not found"
            WHEN MY-IDX = 2
                DISPLAY "Found at index 2"
        END-SEARCH.
        GO-BACK.

END CONTRACT test-cps.
|} in
  match Parse.parse_string ~filename:"test_cps.cabol" code with
  | Ok prog ->
      (* Apply type expansion *)
      let expanded = Cabol_common.Type_expansion.expand_program prog in
      (* Transform to CPS *)
      (try
         let _ = Cabol_cps.Transform.transform_program expanded in
         (* If we get here without exceptions, the transform succeeded *)
         ()
       with Cabol_cps.Transform_error.Error e ->
         assert_failure (Printf.sprintf "CPS transform error: %s" 
                          (Cabol_cps.Transform_error.to_string e)))
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let suite =
  "SEARCH Statement Tests" >::: [
    "test_search_basic" >:: test_search_basic;
    "test_search_all" >:: test_search_all;
    "test_search_cps_transform" >:: test_search_cps_transform;
  ]

let () =
  run_test_tt_main suite
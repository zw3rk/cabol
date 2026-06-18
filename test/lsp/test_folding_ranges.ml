(* Test CABOL LSP folding range functionality *)

open Lsp.Types
open Cabol_lsp

let assert_bool ~msg value =
  if not value then
    failwith msg

let assert_equal_int ~msg expected actual =
  if expected <> actual then
    failwith (Printf.sprintf "%s: expected %d, got %d" msg expected actual)

let test_basic_folding () =
  let content = {|IDENTIFICATION DIVISION.
CONTRACT-ID. BasicTest.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-DATA.
   05 WS-ITEM PIC X(10).

PROCEDURE DIVISION.
MAIN.
    MOVE "TEST" TO WS-ITEM.
    ACCEPT.

END CONTRACT BasicTest.|} in
  
  let ranges = Lsp_folding.get_folding_ranges content in
  assert_bool ~msg:"Should find folding ranges" (List.length ranges > 0);
  
  (* Check we have ranges for divisions *)
  let has_data = List.exists (fun r -> 
    r.FoldingRange.startLine >= 5 && r.endLine >= 8
  ) ranges in
  assert_bool ~msg:"Should have DATA DIVISION range" has_data;
  
  let has_procedure = List.exists (fun r -> 
    r.FoldingRange.startLine >= 10 && r.endLine >= 13
  ) ranges in
  assert_bool ~msg:"Should have PROCEDURE DIVISION range" has_procedure

let test_group_item_folding () =
  let content = {|IDENTIFICATION DIVISION.
CONTRACT-ID. GroupTest.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-GROUP.
   05 WS-FIELD-1 PIC X(10).
   05 WS-FIELD-2 PIC 9(5).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT GroupTest.|} in
  
  let ranges = Lsp_folding.get_folding_ranges content in
  
  (* Should have ranges for group items that span multiple lines *)
  let group_ranges = List.filter (fun r -> 
    r.FoldingRange.startLine >= 7 && r.startLine <= 9
  ) ranges in
  
  assert_bool ~msg:"Should find group item ranges" (List.length group_ranges > 0)

let test_empty_document () =
  let content = "" in
  let ranges = Lsp_folding.get_folding_ranges content in
  assert_equal_int ~msg:"Empty document should have no ranges" 0 (List.length ranges)

let test_malformed_document () =
  let content = "This is not valid CABOL code!!!" in
  let ranges = Lsp_folding.get_folding_ranges content in
  (* Should handle gracefully and return empty list *)
  assert_equal_int ~msg:"Malformed document should return empty ranges" 0 (List.length ranges)

let () =
  let _ = test_basic_folding () in
  let _ = test_group_item_folding () in
  let _ = test_empty_document () in
  let _ = test_malformed_document () in
  print_endline "All folding range tests passed!"
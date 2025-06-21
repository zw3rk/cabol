(** Simple unit tests for the CABOL parser *)

open Cabol_parser
open Cabol_common

(** Helper to parse a string *)
let parse_string str =
  let lexbuf = Lexing.from_string str in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = "test" };
  try
    Parser.program Lexer.token lexbuf
  with
  | Parser.Error ->
      let pos = lexbuf.lex_curr_p in
      failwith (Printf.sprintf "Parse error at line %d, column %d"
        pos.pos_lnum (pos.pos_cnum - pos.pos_bol))

(** Test result type *)
type test_result = Pass | Fail of string

(** Run a test *)
let run_test name test_fn =
  try
    test_fn ();
    Printf.printf "[PASS] %s\n" name;
    Pass
  with e ->
    Printf.printf "[FAIL] %s: %s\n" name (Printexc.to_string e);
    Fail (Printexc.to_string e)

(** Test minimal program *)
let test_minimal_program () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. TestContract.

ENVIRONMENT DIVISION.

DATA DIVISION.

PROCEDURE DIVISION.
MAIN-PARA.

END CONTRACT TestContract.|} in
  let prog = parse_string program_text in
  if prog.identification.node.contract_id <> "TestContract" then
    failwith "Contract ID mismatch";
  if prog.end_contract_name <> "TestContract" then
    failwith "End contract name mismatch"

(** Test data division with level numbers *)
let test_data_division () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. DataTest.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
    77 COUNTER PIC 9(3) VALUE 0.
    01 MY-RECORD.
        05 FIELD-1 PIC X(10).
        05 FIELD-2 PIC 9(5).

PROCEDURE DIVISION.
MAIN.

END CONTRACT DataTest.|} in
  let prog = parse_string program_text in
  let ws_entries = prog.data.node.working_storage in
  if List.length ws_entries < 3 then
    failwith (Printf.sprintf "Expected at least 3 working storage entries, got %d" (List.length ws_entries))

(** Test LINKAGE section *)
let test_linkage_section () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. LinkageTest.

ENVIRONMENT DIVISION.

DATA DIVISION.
LINKAGE SECTION.
    01 DATUM-RECORD.
        05 FIELD PIC X(10).
    01 REDEEMER-RECORD.
        05 ACTION PIC X(5).
    01 SCRIPT-CONTEXT-RECORD.
        05 INFO PIC X(20).

PROCEDURE DIVISION.
MAIN.

END CONTRACT LinkageTest.|} in
  let prog = parse_string program_text in
  if List.length prog.data.node.datum_record = 0 then
    failwith "Datum record not parsed";
  if List.length prog.data.node.redeemer_record = 0 then
    failwith "Redeemer record not parsed";
  if List.length prog.data.node.script_context_record = 0 then
    failwith "Script context record not parsed"

(** Test IF statement *)
let test_if_statement () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. IfTest.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
    77 X PIC 9(1) VALUE 5.
    77 Y PIC 9(1) VALUE 3.

PROCEDURE DIVISION.
MAIN.
    IF X > Y
        MOVE 1 TO X
    ELSE
        MOVE 2 TO X
    END-IF.

END CONTRACT IfTest.|} in
  let prog = parse_string program_text in
  let para = List.hd prog.procedure.node.paragraphs in
  let stmt = List.hd (List.hd para.node.sentences) in
  match stmt.node with
  | Ast.IfStmt { else_stmts = Some _; _ } -> ()
  | _ -> failwith "Expected IF statement with ELSE clause"

(** Test EVALUATE statement *)
let test_evaluate_statement () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. EvaluateTest.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
    77 CHOICE PIC 9(1) VALUE 1.

PROCEDURE DIVISION.
MAIN.
    EVALUATE CHOICE
        WHEN 1 MOVE 10 TO CHOICE
        WHEN 2 MOVE 20 TO CHOICE
    END-EVALUATE.

END CONTRACT EvaluateTest.|} in
  let prog = parse_string program_text in
  let para = List.hd prog.procedure.node.paragraphs in
  let stmt = List.hd (List.hd para.node.sentences) in
  match stmt.node with
  | Ast.EvaluateStmt { when_clauses; _ } -> 
      if List.length when_clauses <> 2 then
        failwith "Expected 2 WHEN clauses"
  | _ -> failwith "Expected EVALUATE statement"

(** Test EVALUATE TRUE *)
let test_evaluate_true () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. EvaluateTrueTest.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
    77 X PIC 9(1) VALUE 5.

PROCEDURE DIVISION.
MAIN.
    EVALUATE TRUE
        WHEN X = 5 MOVE 1 TO X
        WHEN X > 0 MOVE 2 TO X
    END-EVALUATE.

END CONTRACT EvaluateTrueTest.|} in
  let prog = parse_string program_text in
  if prog.identification.node.contract_id <> "EvaluateTrueTest" then
    failwith "Failed to parse EVALUATE TRUE"

(** Test array access *)
let test_array_access () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. ArrayTest.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
    01 MY-ARRAY OCCURS 10 TIMES.
    77 RESULT PIC 9(3).

PROCEDURE DIVISION.
MAIN.
    MOVE MY-ARRAY(5) TO RESULT.

END CONTRACT ArrayTest.|} in
  let prog = parse_string program_text in
  let para = List.hd prog.procedure.node.paragraphs in
  let stmt = List.hd (List.hd para.node.sentences) in
  match stmt.node with
  | Ast.MoveStmt (src, _) ->
      (match src.node with
       | Ast.OpArrayAccess ("MY-ARRAY", _) -> ()
       | _ -> failwith "Expected array access")
  | _ -> failwith "Expected MOVE statement"

(** Test qualified field reference *)
let test_qualified_field () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. QualifiedTest.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
    01 MY-RECORD.
        05 FIELD-1 PIC 9(5).
    77 RESULT PIC 9(5).

PROCEDURE DIVISION.
MAIN.
    MOVE FIELD-1 OF MY-RECORD TO RESULT.

END CONTRACT QualifiedTest.|} in
  let prog = parse_string program_text in
  let para = List.hd prog.procedure.node.paragraphs in
  let stmt = List.hd (List.hd para.node.sentences) in
  match stmt.node with
  | Ast.MoveStmt (src, _) ->
      (match src.node with
       | Ast.OpQualified ("FIELD-1", "MY-RECORD") -> ()
       | _ -> failwith "Expected qualified field reference")
  | _ -> failwith "Expected MOVE statement"

(** Test TRANSACTION SECTION *)
let test_transaction_section () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. TransactionTest.

ENVIRONMENT DIVISION.

DATA DIVISION.
TRANSACTION SECTION.
    01 TX-FEE PIC 9(10).

PROCEDURE DIVISION.
MAIN.
    IF TX-FEE > 1000000
        REJECT TRANSACTION BECAUSE "Fee too high"
    END-IF.

END CONTRACT TransactionTest.|} in
  let prog = parse_string program_text in
  if List.length prog.data.node.transaction_section = 0 then
    failwith "Transaction section not parsed"

(** Main test runner *)
let () =
  Printf.printf "Running CABOL Parser Tests\n";
  Printf.printf "=========================\n";
  
  let tests = [
    ("Minimal Program", test_minimal_program);
    ("Data Division", test_data_division);
    ("Linkage Section", test_linkage_section);
    ("IF Statement", test_if_statement);
    ("EVALUATE Statement", test_evaluate_statement);
    ("EVALUATE TRUE", test_evaluate_true);
    ("Array Access", test_array_access);
    ("Qualified Field", test_qualified_field);
    ("Transaction Section", test_transaction_section);
  ] in
  
  let results = List.map (fun (name, test) -> run_test name test) tests in
  let passed = List.filter (fun r -> r = Pass) results |> List.length in
  let total = List.length results in
  
  Printf.printf "\n=========================\n";
  Printf.printf "Tests passed: %d/%d\n" passed total;
  
  if passed < total then exit 1
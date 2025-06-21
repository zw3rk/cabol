(** Unit tests for the CABOL lexer *)

open OUnit2
open Cabol_parser

(** Helper to tokenize a string *)
let tokenize str =
  let lexbuf = Lexing.from_string str in
  let rec collect_tokens acc =
    match Lexer.read lexbuf with
    | Parser.EOF -> List.rev acc
    | tok -> collect_tokens (tok :: acc)
  in
  collect_tokens []

(** Test basic keywords *)
let test_keywords _ =
  let tokens = tokenize "IDENTIFICATION DIVISION CONTRACT-ID" in
  assert_equal ~printer:(fun l -> String.concat " " (List.map (fun _ -> "token") l))
    [Parser.IDENTIFICATION; Parser.DIVISION; Parser.CONTRACT_ID] 
    tokens

(** Test identifiers with hyphens *)
let test_hyphenated_identifiers _ =
  let tokens = tokenize "BENEFICIARY-PKH MY-VARIABLE-NAME" in
  match tokens with
  | [Parser.IDENTIFIER id1; Parser.IDENTIFIER id2] ->
      assert_equal "BENEFICIARY-PKH" id1;
      assert_equal "MY-VARIABLE-NAME" id2
  | _ -> assert_failure "Expected two identifiers"

(** Test numeric literals *)
let test_numbers _ =
  let tokens = tokenize "123 -456 0" in
  match tokens with
  | [Parser.INTEGER n1; Parser.MINUS; Parser.INTEGER n2; Parser.INTEGER n3] ->
      assert_equal 123 n1;
      assert_equal 456 n2;
      assert_equal 0 n3
  | _ -> assert_failure "Expected three numbers with minus operator"

(** Test string literals *)
let test_strings _ =
  let tokens = tokenize "\"Hello World\" \"CABOL\"" in
  match tokens with
  | [Parser.STRING s1; Parser.STRING s2] ->
      assert_equal "Hello World" s1;
      assert_equal "CABOL" s2
  | _ -> assert_failure "Expected two strings"

(** Test operators *)
let test_operators _ =
  let tokens = tokenize "+ - * / = < >" in
  assert_equal
    [Parser.PLUS; Parser.MINUS; Parser.MULTIPLY; Parser.DIVIDE; 
     Parser.EQUAL; Parser.LESS_THAN; Parser.GREATER_THAN]
    tokens

(** Test comments *)
let test_comments _ =
  let tokens = tokenize "IDENTIFICATION * This is a comment\nDIVISION" in
  assert_equal [Parser.IDENTIFICATION; Parser.DIVISION] tokens

(** Test picture clauses *)
let test_picture_clauses _ =
  let tokens = tokenize "PIC X(10) PICTURE S9(5)V99" in
  match tokens with
  | [Parser.PIC; Parser.PIC_STRING p1; Parser.PICTURE; Parser.PIC_STRING p2] ->
      assert_equal "X(10)" p1;
      assert_equal "S9(5)V99" p2
  | _ -> assert_failure "Expected PIC tokens"

(** Test level numbers *)
let test_level_numbers _ =
  let tokens = tokenize "01 05 10 15 77 88" in
  assert_equal
    [Parser.LEVEL01; Parser.LEVEL05; Parser.LEVEL10; 
     Parser.LEVEL15; Parser.LEVEL77; Parser.LEVEL88]
    tokens

(** Test error handling - invalid character *)
let test_invalid_character _ =
  assert_raises (Failure "Unexpected character: @") 
    (fun () -> tokenize "IDENTIFICATION @ DIVISION")

(** Test suite *)
let suite =
  "Lexer tests" >::: [
    "test_keywords" >:: test_keywords;
    "test_hyphenated_identifiers" >:: test_hyphenated_identifiers;
    "test_numbers" >:: test_numbers;
    "test_strings" >:: test_strings;
    "test_operators" >:: test_operators;
    "test_comments" >:: test_comments;
    "test_picture_clauses" >:: test_picture_clauses;
    "test_level_numbers" >:: test_level_numbers;
    "test_invalid_character" >:: test_invalid_character;
  ]

let () =
  run_test_tt_main suite
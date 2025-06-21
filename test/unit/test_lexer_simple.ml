(** Simple unit tests for the CABOL lexer *)

open Cabol_parser

(** Helper to tokenize a string *)
let tokenize str =
  let lexbuf = Lexing.from_string str in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = "test" };
  let rec collect_tokens acc =
    match Lexer.token lexbuf with
    | Parser.EOF -> List.rev acc
    | tok -> collect_tokens (tok :: acc)
  in
  collect_tokens []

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

(** Assert equal *)
let assert_equal expected actual =
  if expected <> actual then
    failwith (Printf.sprintf "Expected %s but got %s" 
      (String.concat ", " (List.map Lexer.string_of_token expected))
      (String.concat ", " (List.map Lexer.string_of_token actual)))

(** Test basic keywords *)
let test_keywords () =
  let tokens = tokenize "IDENTIFICATION DIVISION CONTRACT-ID" in
  assert_equal [Parser.IDENTIFICATION; Parser.DIVISION; Parser.CONTRACT_ID] tokens

(** Test extended keywords *)
let test_extended_keywords () =
  let tokens = tokenize "BINARY IN AND OR TRUE FUNCTION" in
  assert_equal [Parser.BINARY; Parser.IN; Parser.AND; Parser.OR; 
                Parser.TRUE; Parser.FUNCTION] tokens

(** Test identifiers *)
let test_identifiers () =
  let tokens = tokenize "MY-VAR COUNTER-1 FIELD-NAME" in
  match tokens with
  | [Parser.IDENTIFIER id1; Parser.IDENTIFIER id2; Parser.IDENTIFIER id3] ->
      if id1 <> "MY-VAR" || id2 <> "COUNTER-1" || id3 <> "FIELD-NAME" then
        failwith "Identifier values don't match"
  | _ -> failwith "Expected three identifiers"

(** Test numeric literals *)
let test_numbers () =
  let tokens = tokenize "123 0 999" in
  match tokens with
  | [Parser.INTEGER_LITERAL n1; Parser.INTEGER_LITERAL n2; Parser.INTEGER_LITERAL n3] ->
      if n1 <> 123 || n2 <> 0 || n3 <> 999 then
        failwith "Number values don't match"
  | _ -> failwith "Expected three numbers"

(** Test string literals *)
let test_strings () =
  let tokens = tokenize "\"Hello\" \"World\" \"CABOL Test\"" in
  match tokens with
  | [Parser.STRING_LITERAL s1; Parser.STRING_LITERAL s2; Parser.STRING_LITERAL s3] ->
      if s1 <> "Hello" || s2 <> "World" || s3 <> "CABOL Test" then
        failwith "String values don't match"
  | _ -> failwith "Expected three strings"

(** Test operators *)
let test_operators () =
  let tokens = tokenize "+ - = < >" in
  assert_equal
    [Parser.PLUS; Parser.MINUS; Parser.EQUAL; Parser.LESS_THAN; Parser.GREATER_THAN]
    tokens

(** Test level numbers *)
let test_level_numbers () =
  (* Note: level numbers must be at start of line to be recognized *)
  let tokens = tokenize "01 05 77" in
  assert_equal
    [Parser.LEVEL01; Parser.LEVEL05; Parser.LEVEL77]
    tokens

(** Test parentheses and comma *)
let test_punctuation () =
  let tokens = tokenize "( ) , ." in
  assert_equal
    [Parser.LPAREN; Parser.RPAREN; Parser.COMMA_DELIM; Parser.DOT]
    tokens

(** Test picture strings *)
let test_picture_strings () =
  (* Picture strings are recognized as identifiers followed by parens *)
  let tokens = tokenize "PIC PICTURE" in
  assert_equal [Parser.PIC; Parser.PICTURE] tokens

(** Main test runner *)
let () =
  Printf.printf "Running CABOL Lexer Tests\n";
  Printf.printf "========================\n";
  
  let tests = [
    ("Basic Keywords", test_keywords);
    ("Extended Keywords", test_extended_keywords);
    ("Identifiers", test_identifiers);
    ("Numeric Literals", test_numbers);
    ("String Literals", test_strings);
    ("Operators", test_operators);
    ("Level Numbers", test_level_numbers);
    ("Punctuation", test_punctuation);
    ("Picture Strings", test_picture_strings);
  ] in
  
  let results = List.map (fun (name, test) -> run_test name test) tests in
  let passed = List.filter (fun r -> r = Pass) results |> List.length in
  let total = List.length results in
  
  Printf.printf "\n========================\n";
  Printf.printf "Tests passed: %d/%d\n" passed total;
  
  if passed < total then exit 1
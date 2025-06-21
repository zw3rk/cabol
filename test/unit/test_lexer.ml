(** Unit tests for the CABOL lexer *)

(* Tests disabled temporarily - uncomment when ounit2 is available *)
(*
open OUnit2
open Cabol_parser

(** Helper to tokenize a string *)
let tokenize str =
  let lexbuf = Lexing.from_string str in
  let rec collect_tokens acc =
    match Lexer.read lexbuf with
    | Parser.EOF -> List.rev acc
    | token -> collect_tokens (token :: acc)
  in
  collect_tokens []

(** Test basic keywords *)
let test_keywords _ =
  let tokens = tokenize "IDENTIFICATION DIVISION CONTRACT-ID" in
  assert_equal 
    ~printer:(fun l -> String.concat ", " (List.map (fun _ -> "token") l))
    3
    (List.length tokens)

(** Test identifiers *)
let test_identifiers _ =
  let tokens = tokenize "FOO-BAR HELLO_WORLD X123" in
  assert_equal 4 (List.length tokens) (* 3 identifiers + EOF *)

(** Test numbers *)
let test_numbers _ =
  let tokens = tokenize "123 456.78 0" in
  assert_equal 4 (List.length tokens)

(** Test string literals *)
let test_strings _ =
  let tokens = tokenize "\"hello\" \"world\"" in
  assert_equal 3 (List.length tokens)

(** Test operators *)
let test_operators _ =
  let tokens = tokenize "+ - * / = < >" in
  assert_equal 8 (List.length tokens)

(** Test comments *)
let test_comments _ =
  let tokens = tokenize "FOO *> this is a comment\nBAR" in
  assert_equal 3 (List.length tokens) (* FOO, BAR, EOF *)

(** Test line continuation *)
let test_continuation _ =
  let tokens = tokenize "FOO-\n      -BAR" in
  assert_equal 2 (List.length tokens) (* FOO-BAR, EOF *)

(** Create test suite *)
let suite =
  "Lexer Tests" >::: [
    "keywords" >:: test_keywords;
    "identifiers" >:: test_identifiers;
    "numbers" >:: test_numbers;
    "strings" >:: test_strings;
    "operators" >:: test_operators;
    "comments" >:: test_comments;
    "continuation" >:: test_continuation;
  ]

let () = run_test_tt_main suite
*)
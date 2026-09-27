(** reg_A9 — DEF-A-09: UPLC textual string literals were escaped with
    OCaml's [String.escaped], which emits [\ddd] decimal (and [\b])
    escapes for control characters — forms the pluc textual-UPLC parser
    rejects (the same constraint [hex_of_bytes] documents for byte
    literals). The shared [Uplc_pp.string_literal] escaper now emits
    only grammar-defined escapes and fails loudly on anything else;
    every textual emission site (uplc_pp, span_final_complete) uses it.

    + grammar escapes render as named forms; printable and non-ASCII
      bytes pass through verbatim;
    − a control character with no grammar escape raises [Failure]
      instead of emitting a decimal escape;
    R the printed program text keeps its string content. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module P = Cabol_uplc.Uplc_pp

let program_of s = P.string_of_program (U.mk_program (U.Constant (U.String s)))

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let assert_renders ~msg literal source =
  assert_bool msg (contains (program_of source) literal)

let test_named_escapes _ =
  assert_renders ~msg:"quotes escaped" {|(con string "a\"b")|} {|a"b|};
  assert_renders ~msg:"backslash escaped" {|(con string "a\\b")|} "a\\b";
  assert_renders ~msg:"newline escaped" {|(con string "a\nb")|} "a\nb";
  assert_renders ~msg:"tab escaped" {|(con string "a\tb")|} "a\tb";
  assert_renders ~msg:"CR escaped" {|(con string "a\rb")|} "a\rb"

let test_printable_and_non_ascii_verbatim _ =
  assert_renders ~msg:"printable ASCII verbatim" {|(con string "a b!")|} "a b!";
  (* non-ASCII UTF-8 bytes must not become decimal escape sequences *)
  let non_ascii = "caf\xC3\xA9" in
  assert_renders ~msg:"non-ASCII verbatim"
    (Printf.sprintf "(con string \"%s\")" non_ascii)
    non_ascii

let test_control_char_fails_loudly _ =
  (* the exact pre-fix bug: control characters (bell, escape) rendered
     as OCaml escapes that the pluc parser rejects; now they fail. *)
  let bell_raises =
    try
      ignore (program_of (Printf.sprintf "a%c007b" (Char.chr 0x07)));
      false
    with Failure _ -> true
  in
  assert_bool "bell must fail loudly, not render as an OCaml escape"
    bell_raises;
  let esc_raises =
    try
      ignore (program_of "a\027b");
      false
    with Failure _ -> true
  in
  assert_bool
    "unrepresentable control character must fail loudly, not emit \\ddd"
    esc_raises

let () =
  run_test_tt_main
    ("reg-a9-string-literal-escapes"
    >::: [
           "named escapes" >:: test_named_escapes;
           "printable and non-ASCII verbatim" >:: test_printable_and_non_ascii_verbatim;
           "control characters fail loudly instead of OCaml escapes"
           >:: test_control_char_fails_loudly;
         ])

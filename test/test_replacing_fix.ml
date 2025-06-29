(** Test for COPY REPLACING fix *)

open OUnit2

let test_replacing_pattern _ =
  (* Test that the preprocessor correctly handles COPY REPLACING *)
  let content = {|01 DATUM-RECORD.
   05 :DATUM:-FIELD PIC X(10).
|} in
  let replacements = [(":DATUM:", "CONTRACT")] in
  let result = Cabol_preprocessor.Preprocessor.apply_replacements replacements content in
  (* Check if the result contains CONTRACT-FIELD *)
  let contains_contract_field = 
    try 
      let _ = Str.search_forward (Str.regexp "CONTRACT-FIELD") result 0 in
      true
    with Not_found -> false
  in
  assert_bool "Should replace :DATUM: with CONTRACT" contains_contract_field

let suite =
  "COPY REPLACING tests" >::: [
    "replacing pattern" >:: test_replacing_pattern;
  ]

let () = run_test_tt_main suite
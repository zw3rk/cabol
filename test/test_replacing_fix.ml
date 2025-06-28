open OUnit2
open Cabol_preprocessor

let test_replacing_clause _ =
  let test_content = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. TEST-REPLACING.
       DATA DIVISION.
       LINKAGE SECTION.
       COPY common/plutus_datum
            REPLACING ==CONTRACT-PREFIX== BY ==VESTING==.
|} in
  
  (* Set up copy directories - need to go up one level from test dir *)
  let copy_dirs = ["../copybooks"; "copybooks"] in
  
  (* Preprocess the content *)
  let result = Preprocessor.preprocess_string ~copy_dirs test_content in
  
  (* Check if the replacement worked correctly *)
  assert_bool "Result should contain VESTING-DATUM" 
    (String.contains result 'V' && String.contains result 'E');
  
  (* The result should contain VESTING-DATUM, not ==VESTING==-DATUM *)
  let has_correct_replacement = 
    try
      let _ = Str.search_forward (Str.regexp "VESTING-DATUM") result 0 in
      true
    with Not_found -> false in
  
  assert_bool "Should find VESTING-DATUM (not ==VESTING==-DATUM)" 
    has_correct_replacement;
  
  (* Make sure we don't have the wrong pattern *)
  let has_wrong_pattern =
    try
      let _ = Str.search_forward (Str.regexp "==VESTING==-DATUM") result 0 in
      true
    with Not_found -> false in
  
  assert_bool "Should NOT find ==VESTING==-DATUM" (not has_wrong_pattern);
  
  (* Print result for debugging *)
  Printf.printf "\nPreprocessed content:\n";
  let lines = String.split_on_char '\n' result in
  List.iter (fun line ->
    try
      let _ = Str.search_forward (Str.regexp "DATUM") line 0 in
      Printf.printf "  %s\n" line
    with Not_found -> ()
  ) lines

let suite = 
  "Replacing clause tests" >::: [
    "test_replacing_clause" >:: test_replacing_clause;
  ]

let () = run_test_tt_main suite
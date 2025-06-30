open OUnit2
open Cabol_parser
open Cabol_common.Ast
open Cabol_cps

let test_call_sha256_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-sha256.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 INPUT-DATA PIC X(32).
01 HASH-RESULT PIC X(64).

PROCEDURE DIVISION.
    MAIN.
        MOVE "test data" TO INPUT-DATA.
        CALL "sha256" USING INPUT-DATA RETURNING HASH-RESULT.
        GO-BACK.

END CONTRACT test-sha256.
|} in
  match Parse.parse_string ~filename:"test_sha256.cabol" code with
  | Ok prog ->
      (* Transform to CPS *)
      let cps = Transform.transform_program prog in
      
      (* Check that sha256 primitive is used *)
      let rec contains_sha256 = function
        | Cps_ast.TPrimApp (Cps_ast.PSha256, _, _) -> true
        | Cps_ast.TLet (_, e1, e2) -> contains_sha256 e1 || contains_sha256 e2
        | Cps_ast.TLetCont (_, _, e1, e2) -> contains_sha256 e1 || contains_sha256 e2
        | Cps_ast.TIf (_, t, f) -> contains_sha256 t || contains_sha256 f
        | _ -> false
      in
      assert_bool "CPS should contain SHA256 primitive" (contains_sha256 cps.body)
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_blake2b_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-blake2b.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 INPUT-DATA PIC X(32).
01 HASH-RESULT PIC X(64).

PROCEDURE DIVISION.
    MAIN.
        CALL "blake2b" USING INPUT-DATA RETURNING HASH-RESULT.
        GO-BACK.

END CONTRACT test-blake2b.
|} in
  match Parse.parse_string ~filename:"test_blake2b.cabol" code with
  | Ok prog ->
      (* Transform to CPS *)
      let cps = Transform.transform_program prog in
      
      (* Check that blake2b primitive is used *)
      let rec contains_blake2b = function
        | Cps_ast.TPrimApp (Cps_ast.PBlake2b_256, _, _) -> true
        | Cps_ast.TLet (_, e1, e2) -> contains_blake2b e1 || contains_blake2b e2
        | Cps_ast.TLetCont (_, _, e1, e2) -> contains_blake2b e1 || contains_blake2b e2
        | Cps_ast.TIf (_, t, f) -> contains_blake2b t || contains_blake2b f
        | _ -> false
      in
      assert_bool "CPS should contain Blake2b primitive" (contains_blake2b cps.body)
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_get_time_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-time.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 CURRENT-TIME PIC 9(10).

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
   05 SCR-CURRENT-TIME PIC 9(10).

PROCEDURE DIVISION.
    MAIN.
        CALL "get-current-time" RETURNING CURRENT-TIME.
        GO-BACK.

END CONTRACT test-time.
|} in
  match Parse.parse_string ~filename:"test_time.cabol" code with
  | Ok prog ->
      (* Transform to CPS *)
      let cps = Transform.transform_program prog in
      
      (* Check that TSelect is used to access SCR-CURRENT-TIME *)
      let rec contains_time_select = function
        | Cps_ast.TSelect (_, "SCR-CURRENT-TIME") -> true
        | Cps_ast.TLet (_, e1, e2) -> contains_time_select e1 || contains_time_select e2
        | Cps_ast.TLetCont (_, _, e1, e2) -> contains_time_select e1 || contains_time_select e2
        | Cps_ast.TIf (_, t, f) -> contains_time_select t || contains_time_select f
        | _ -> false
      in
      assert_bool "CPS should contain field selection for current time" (contains_time_select cps.body)
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_unknown_function _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unknown.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.

PROCEDURE DIVISION.
    MAIN.
        CALL "unknown-function".
        GO-BACK.

END CONTRACT test-unknown.
|} in
  match Parse.parse_string ~filename:"test_unknown.cabol" code with
  | Ok prog ->
      (* Transform to CPS *)
      let cps = Transform.transform_program prog in
      
      (* Check that error is generated for unknown function *)
      let rec contains_error = function
        | Cps_ast.TError msg -> 
            (try let _ = Str.search_forward (Str.regexp "Unknown function") msg 0 in true
             with Not_found -> false)
        | Cps_ast.TLet (_, e1, e2) -> contains_error e1 || contains_error e2
        | Cps_ast.TLetCont (_, _, e1, e2) -> contains_error e1 || contains_error e2
        | Cps_ast.TIf (_, t, f) -> contains_error t || contains_error f
        | _ -> false
      in
      assert_bool "CPS should contain error for unknown function" (contains_error cps.body)
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let suite =
  "CALL Statement CPS Tests" >::: [
    "test_call_sha256_cps" >:: test_call_sha256_cps;
    "test_call_blake2b_cps" >:: test_call_blake2b_cps;
    "test_call_get_time_cps" >:: test_call_get_time_cps;
    "test_call_unknown_function" >:: test_call_unknown_function;
  ]

let () =
  run_test_tt_main suite
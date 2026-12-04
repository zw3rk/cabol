(** reg_C03 — packet DEF-C-03: the division-by-zero lint did not recurse
    into the [Divide] branch's operands.

    Original repro: [Validator.validate_statement]'s [check_div_zero]
    matched [AEBinary (_, Divide, right)] and stopped after checking the
    immediate divisor against the literal 0 — [COMPUTE X = (1 / 0) / Y]
    passed with no STMT002 because the nested [1 / 0] sits in the LEFT
    operand, which the arm never visited.

    + (1 / 0) / Y reports STMT002;
    + 1 / (0) shorthand and the plain Y / 0 still report STMT002;
    − a clean division chain reports no STMT002. *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let parse prog =
  match Cabol_parser.Parse.parse_string ~filename:"reg-c03.cabol" prog with
  | Ok p -> p
  | Error e -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error e)

let validate_program prog =
  match Cabol_validation.Validator.validate_program (parse prog) with
  | Cabol_validation.Validator.Valid -> []
  | Cabol_validation.Validator.Invalid errors ->
      List.map
        (fun (e : Cabol_validation.Validator.validation_error) ->
          e.code ^ ":" ^ e.message)
        errors

let header = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c03.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-X PIC 9 VALUE 1.
01 WS-Y PIC 9 VALUE 2.
01 WS-Z PIC 9 VALUE 3.
|}

let footer = {|
        GO-BACK.

END CONTRACT reg-c03.
|}

let program body = header ^ "\nPROCEDURE DIVISION.\n" ^ body ^ footer

let check_has_code body code =
  let diags = validate_program (program body) in
  assert_bool
    (Printf.sprintf "expected %s in [%s]" code (String.concat ";" diags))
    (List.exists (fun d -> contains d code) diags)

let check_no_code body code =
  let diags = validate_program (program body) in
  assert_bool
    (Printf.sprintf "expected no %s in [%s]" code (String.concat ";" diags))
    (not (List.exists (fun d -> contains d code) diags))

let test_nested_left_division_reported _ =
  check_has_code
    {|
    MAIN.
        COMPUTE WS-X = ( 1 / 0 ) / WS-Y.
|}
    "STMT002"

let test_division_chain_reported _ =
  (* Left-associative: 1 / 0 / WS-Y === (1 / 0) / WS-Y. *)
  check_has_code
    {|
    MAIN.
        COMPUTE WS-X = 1 / 0 / WS-Y.
|}
    "STMT002"

let test_plain_division_by_zero_still_reported _ =
  check_has_code
    {|
    MAIN.
        COMPUTE WS-X = WS-Y / 0.
|}
    "STMT002"

let test_clean_division_chain_no_stmt002 _ =
  check_no_code
    {|
    MAIN.
        COMPUTE WS-X = ( 8 / WS-Y ) / WS-Z.
|}
    "STMT002"

let () =
  run_test_tt_main
    ("reg-c03-divzero-lint"
    >::: [
           "(1 / 0) / Y reported" >:: test_nested_left_division_reported;
           "1 / 0 / Y (chain) reported" >:: test_division_chain_reported;
           "Y / 0 still reported" >:: test_plain_division_by_zero_still_reported;
           "clean chain stays clean" >:: test_clean_division_chain_no_stmt002;
         ])

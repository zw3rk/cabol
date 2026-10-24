(** DEBT-RC-CABOL-BUILTIN-ARGS: builtin FUNCTION calls must be checked
    at the semantic check, and every subcommand running the CPS
    transform must report the same located diagnostic.

    a. FUNCTION INTEGER-TO-BYTES(WS-N, 8, TRUE) (wrong order) compiled;
       the order is (big-endian flag, width, value). Arity and argument
       kinds are checked table-driven (TYPE007).
    b. FUNCTION INTEGER-TO-STRING parsed and died late with
       "[BE-CODEGEN] Builtin INTEGER-TO-STRING not yet mapped". There is
       no UPLC builtin for it; unmapped FUNCTION names refuse at the
       semantic check listing the supported names (TYPE008).
    c. `cabol cps` on an unknown CALL name died with an uncaught
       Cabol_cps.Transform_error.Error, while `cabol compile` reported a
       diagnostic. Every transform-running subcommand reports the same
       located diagnostic and exits non-zero; `cabol parse` stays
       syntax-only.

    Pre-fix behavior (base 1d2a7b4ca):
    - compile of the wrong-order INTEGER-TO-BYTES exits 0 (artifact);
    - compile of INTEGER-TO-STRING exits 1 with the BE-CODEGEN line;
    - cps of the unknown CALL exits 2 with
      "Fatal error: exception Cabol_cps.Transform_error.Error(_)". *)

open OUnit2

module Type_checker = Cabol_validation.Type_checker

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-rc-builtin.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let check source = Type_checker.check_program (parse source)

let with_code code warnings =
  List.filter (fun (w : Type_checker.warning) -> w.w_code = code) warnings

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let program ?(target = "CARDANO-UPLC-V3") body =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-rc-builtin.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. %s.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9 VALUE 42.
01 WS-X PIC X(8) VALUE "abcdefgh".
01 WS-D USAGE DATA.
01 WS-GRP.
   05 WS-FIELD PIC 9 VALUE 1.

PROCEDURE DIVISION.
    MAIN.
        %s
        GO-BACK.

END CONTRACT reg-rc-builtin.
|}
    target body

let wrong_order =
  program "MOVE FUNCTION INTEGER-TO-BYTES(WS-N, 8, TRUE) TO WS-X."

let right_order =
  program "MOVE FUNCTION INTEGER-TO-BYTES(TRUE, 8, WS-N) TO WS-X."

let bad_arity = program "MOVE FUNCTION INTEGER-TO-BYTES(TRUE, 8) TO WS-X."

let unmapped = program "MOVE FUNCTION INTEGER-TO-STRING(WS-N) TO WS-X."

let midnight_persistent =
  program ~target:"MIDNIGHT-ZKIR-V1"
    "MOVE FUNCTION PERSISTENT-HASH(WS-X) TO WS-X."

(* ---- TYPE007: arity and argument kinds, table-driven ---- *)

let test_wrong_order_refused _ =
  let issues = with_code "TYPE007" (check wrong_order) in
  assert_bool "expected a TYPE007 diagnostic" (issues <> []);
  let text =
    String.concat "\n" (List.map (fun (w : Type_checker.warning) -> w.w_message) issues)
  in
  assert_bool ("names the function: " ^ text)
    (contains text "INTEGER-TO-BYTES");
  assert_bool ("names the argument position: " ^ text)
    (contains text "argument 1");
  assert_bool ("names the expected kind: " ^ text)
    (contains text "Boolean");
  assert_bool ("names the found kind: " ^ text) (contains text "WS-N");
  List.iter
    (fun (w : Type_checker.warning) ->
      assert_bool "diagnostic is located" (w.w_loc.line_start >= 12))
    issues

let test_bad_arity_refused _ =
  let issues = with_code "TYPE007" (check bad_arity) in
  assert_bool "expected a TYPE007 diagnostic" (issues <> []);
  let text =
    String.concat "\n" (List.map (fun (w : Type_checker.warning) -> w.w_message) issues)
  in
  assert_bool ("expects 3 arguments: " ^ text) (contains text "3 argument")

let test_right_order_accepted _ =
  let issues = check right_order in
  assert_bool
    ("right-order call must not warn: "
    ^ String.concat ";" (List.map (fun (w : Type_checker.warning) -> w.w_message) issues))
    (with_code "TYPE007" issues = [] && with_code "TYPE008" issues = [])

(* ---- TYPE008: unmapped FUNCTION names ---- *)

let test_unmapped_refused _ =
  let issues = with_code "TYPE008" (check unmapped) in
  assert_bool "expected a TYPE008 diagnostic" (issues <> []);
  let text =
    String.concat "\n" (List.map (fun (w : Type_checker.warning) -> w.w_message) issues)
  in
  assert_bool ("names the function: " ^ text)
    (contains text "INTEGER-TO-STRING");
  assert_bool ("lists a supported name: " ^ text)
    (contains text "INTEGER-TO-BYTESTRING")

let test_midnight_intrinsic _ =
  let issues = check midnight_persistent in
  assert_bool
    "Midnight PERSISTENT-HASH must not warn (midnight owns its intrinsics)"
    (with_code "TYPE007" issues = [] && with_code "TYPE008" issues = [])

(* ---- transform seam: unknown CALL is a located diagnostic ---- *)

let bad_call =
  program "CALL \"frobnicate-the-ledger\" USING WS-N RETURNING WS-N."

let test_unknown_call_located _ =
  let prog = parse bad_call in
  match
    (try
       ignore (Cabol_cps.Transform.transform_program_with_locations prog);
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure "expected the unknown CALL to raise"
  | Some (Cabol_cps.Transform_error.Located (Some loc, message)) ->
      assert_bool ("message names the call: " ^ message)
        (contains message "frobnicate-the-ledger");
      assert_bool "diagnostic carries the source line" (loc.line_start >= 16)
  | Some err ->
      assert_failure
        ("expected a located diagnostic, got: "
        ^ Cabol_cps.Transform_error.to_string err)

(* ---- CLI: every transform subcommand reports it; parse is syntax-only ---- *)

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> assert_failure "CABOL_REVIEW_CLI is not set"

let run_cli args input =
  let path = Filename.temp_file "reg-rc-builtin" ".cabol" in
  let out_path = path ^ ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove path with Sys_error _ -> ());
      (try Sys.remove out_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc input);
      let argv =
        Array.of_list
          (cabol_exe :: args
          @ (if List.mem "compile" args then [ "-o"; out_path ] else [])
          @ [ path ])
      in
      let out_r, w_out = Unix.pipe () in
      let err_r, w_err = Unix.pipe () in
      let pid = Unix.create_process cabol_exe argv Unix.stdin w_out w_err in
      Unix.close w_out;
      Unix.close w_err;
      let drain fd =
        let chan = Unix.in_channel_of_descr fd in
        let buf = Buffer.create 256 in
        (try
           while true do
             Buffer.add_char buf (input_char chan)
           done
         with End_of_file -> ());
        Buffer.contents buf
      in
      let out = drain out_r in
      let err = drain err_r in
      Unix.close out_r;
      Unix.close err_r;
      let status = status_code (snd (Unix.waitpid [] pid)) in
      (status, out, err))

let test_cli_cps_unknown_call _ =
  let status, _, err = run_cli [ "cps" ] bad_call in
  assert_bool "cps must exit non-zero" (status <> 0);
  assert_bool
    ("cps reports the diagnostic: " ^ err)
    (contains err "Unknown function: frobnicate-the-ledger")

let test_cli_compile_wrong_order _ =
  let status, _, err = run_cli [ "compile"; "-O"; "1" ] wrong_order in
  assert_bool ("compile must refuse the wrong order: " ^ err) (status <> 0);
  assert_bool ("compile names the function: " ^ err)
    (contains err "INTEGER-TO-BYTES")

let test_cli_compile_unmapped _ =
  let status, _, err = run_cli [ "compile"; "-O"; "1" ] unmapped in
  assert_bool "compile must refuse the unmapped FUNCTION" (status <> 0);
  assert_bool ("compile lists supported names: " ^ err)
    (contains err "INTEGER-TO-BYTESTRING")

let test_cli_parse_stays_syntax_only _ =
  let status, _, _ = run_cli [ "parse" ] bad_call in
  assert_equal ~msg:"parse stays syntax-only (unknown CALL is not a parse error)"
    0 status

let () =
  run_test_tt_main
    (TestList
       [ "wrong-order-refused" >:: test_wrong_order_refused;
         "bad-arity-refused" >:: test_bad_arity_refused;
         "right-order-accepted" >:: test_right_order_accepted;
         "unmapped-refused" >:: test_unmapped_refused;
         "midnight-intrinsic-skipped" >:: test_midnight_intrinsic;
         "unknown-call-located" >:: test_unknown_call_located;
         "cli-cps-unknown-call" >:: test_cli_cps_unknown_call;
         "cli-compile-wrong-order" >:: test_cli_compile_wrong_order;
         "cli-compile-unmapped" >:: test_cli_compile_unmapped;
         "cli-parse-syntax-only" >:: test_cli_parse_stays_syntax_only ])

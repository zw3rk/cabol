(** C2 + H1–H4 from the 2026-09-12 full review.

    C2: numeric REDEFINES offset=0 length<8 shares one [mod_result] binder.
    H1: full-width / prefix REDEFINES stamps at the base offset (relative 0).
    H2: SET 88 TO TRUE writes VInt/VByteString, not VString.
    H3: dynamic CALL compares bytestring names as VByteString.
    H4: PERFORM UNTIL EVALUATE ADD threads the mutated counter. *)

open OUnit2
open Cabol_cps.Cps_ast

let rec walk f term =
  f term;
  match term with
  | TLocated (_, t) -> walk f t
  | TLet (_, e1, e2) | TLetCont (_, _, e1, e2) -> walk f e1; walk f e2
  | TIf (c, t, e) -> walk f c; walk f t; walk f e
  | TSelect (e, _) | THalt e -> walk f e
  | TApp (fn, args) -> walk f fn; List.iter (walk f) args
  | TContApp (_, args) | TPrimApp (_, args, _) -> List.iter (walk f) args
  | TValue _ | TVar _ | TError _ -> ()

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"review.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let transform source = Cabol_cps.Transform.transform_program (parse source)

let contains_vstring term =
  let hit = ref false in
  walk
    (function
      | TValue (VString _) -> hit := true
      | _ -> ())
    term;
  !hit

let contains_vbytestring term =
  let hit = ref false in
  walk
    (function
      | TValue (VByteString _) -> hit := true
      | _ -> ())
    term;
  !hit

let equals_bytestring_uses_vstring term =
  let hit = ref false in
  walk
    (function
      | TPrimApp (PEqualsByteString, args, _) ->
          List.iter
            (function TValue (VString _) -> hit := true | _ -> ())
            args
      | _ -> ())
    term;
  !hit

let redefines_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-redefines.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DATE-FULL PIC 9(8) VALUE 20241231.
01 YEAR REDEFINES DATE-FULL PIC 9(4).
01 DATE-COPY REDEFINES DATE-FULL PIC 9(8).

PROCEDURE DIVISION.
    MAIN.
        DISPLAY YEAR.
        DISPLAY DATE-COPY.
        GO-BACK.

END CONTRACT review-redefines.
|}

let set88_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-set88.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FLAG PIC X VALUE SPACE.
88 IS-OK VALUE "Y".

PROCEDURE DIVISION.
    MAIN.
        SET IS-OK TO TRUE.
        GO-BACK.

END CONTRACT review-set88.
|}

let call_dyn_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-call.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-NAME PIC X(8) VALUE "sha2_256".
01 WS-IN PIC X(8) VALUE "abcdefgh".
01 WS-OUT PIC X(32).

PROCEDURE DIVISION.
    MAIN.
        CALL WS-NAME USING WS-IN RETURNING WS-OUT.
        GO-BACK.

END CONTRACT review-call.
|}

let perform_eval_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-perform.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-I PIC 9 VALUE 0.
01 WS-LIMIT PIC 9 VALUE 3.

PROCEDURE DIVISION.
    MAIN.
        PERFORM UNTIL WS-I >= WS-LIMIT
            EVALUATE WS-I
                WHEN 0
                    ADD 1 TO WS-I
                WHEN OTHER
                    ADD 1 TO WS-I
            END-EVALUATE
        END-PERFORM.
        GO-BACK.

END CONTRACT review-perform.
|}

let test_c2_no_free_mod_result _ =
  let cps = transform redefines_source in
  let check = Cabol_cps.Cps_validator.validate_program cps in
  match check.errors with
  | [] -> ()
  | issues ->
      assert_failure
        ("C2: numeric REDEFINES must not leave a free CPS variable: "
        ^ String.concat "; "
            (List.map Cabol_cps.Cps_validator.string_of_issue issues))

let test_h1_redefines_at_base_offset _ =
  let prog = parse redefines_source in
  let field_map =
    Cabol_cps.Redefines_utils.build_field_map prog.data.node.working_storage
  in
  let redef_map = Cabol_cps.Redefines_utils.build_redefines_map field_map in
  let year_off =
    match List.assoc_opt "YEAR" redef_map with
    | Some (_, info) -> info.Cabol_cps.Redefines_types.offset
    | None -> assert_failure "YEAR missing from redefines map"
  in
  let copy_off =
    match List.assoc_opt "DATE-COPY" redef_map with
    | Some (_, info) -> info.Cabol_cps.Redefines_types.offset
    | None -> assert_failure "DATE-COPY missing from redefines map"
  in
  assert_equal ~msg:"YEAR overlays DATE-FULL at relative offset 0, not 8"
    0 year_off;
  assert_equal ~msg:"full-width DATE-COPY overlays at relative offset 0"
    0 copy_off

let test_h2_set88_not_vstring _ =
  let cps = transform set88_source in
  assert_bool "SET 88 TO TRUE must not write VString"
    (not (contains_vstring cps.body));
  assert_bool "SET 88 TO TRUE writes VByteString (or VInt) for the reader"
    (contains_vbytestring cps.body)

let test_h3_dynamic_call_bytestring _ =
  let cps = transform call_dyn_source in
  assert_bool "dynamic CALL must not compare PEqualsByteString against VString"
    (not (equals_bytestring_uses_vstring cps.body));
  assert_bool "dynamic CALL compares against VByteString"
    (contains_vbytestring cps.body)

let test_h4_perform_until_evaluate_add_validates _ =
  let cps = transform perform_eval_source in
  let check = Cabol_cps.Cps_validator.validate_program cps in
  match check.errors with
  | [] -> ()
  | issues ->
      assert_failure
        ("H4 PERFORM UNTIL EVALUATE ADD must be well-formed CPS: "
        ^ String.concat "; "
            (List.map Cabol_cps.Cps_validator.string_of_issue issues))

let cabol_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

let test_c2_cli_compile_redefines _ =
  match cabol_exe with
  | None -> skip_if true "CABOL_REVIEW_CLI not set"
  | Some exe ->
      let src = Filename.temp_file "cabol-c2-redefines-" ".cabol" in
      let out = Filename.chop_extension src ^ ".uplc" in
      Out_channel.with_open_bin src (fun oc -> output_string oc redefines_source);
      Fun.protect
        ~finally:(fun () ->
          List.iter
            (fun p -> try Sys.remove p with Sys_error _ -> ())
            [ src; out ])
        (fun () ->
          let argv = Array.of_list [ exe; "compile"; src; "-o"; out ] in
          let stdout_ch, stdin_ch, stderr_ch =
            Unix.open_process_args_full exe argv (Unix.environment ())
          in
          close_out stdin_ch;
          let rec drain ch =
            try
              ignore (input_line ch);
              drain ch
            with End_of_file -> ()
          in
          drain stdout_ch;
          drain stderr_ch;
          let status = Unix.close_process_full (stdout_ch, stdin_ch, stderr_ch) in
          let code =
            match status with Unix.WEXITED c -> c | _ -> 256
          in
          assert_equal ~msg:"cabol compile REDEFINES must exit 0" 0 code;
          assert_bool "compiled UPLC exists" (Sys.file_exists out);
          let uplc = In_channel.with_open_bin out In_channel.input_all in
          assert_bool "UPLC nonempty" (String.length (String.trim uplc) > 0))

let () =
  run_test_tt_main
    ("cps-review-c2-h4"
    >::: [
           "C2 no free mod_result" >:: test_c2_no_free_mod_result;
           "H1 REDEFINES at base offset" >:: test_h1_redefines_at_base_offset;
           "H2 SET 88 not VString" >:: test_h2_set88_not_vstring;
           "H3 dynamic CALL VByteString" >:: test_h3_dynamic_call_bytestring;
           "H4 PERFORM UNTIL EVALUATE ADD validates"
           >:: test_h4_perform_until_evaluate_add_validates;
           "C2 CLI compile REDEFINES" >:: test_c2_cli_compile_redefines;
         ])

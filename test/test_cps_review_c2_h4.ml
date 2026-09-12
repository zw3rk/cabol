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

let rec strip = function TLocated (_, t) -> strip t | t -> t

let rec fold_term f acc term =
  let acc = f acc term in
  match term with
  | TLocated (_, t) -> fold_term f acc t
  | TLet (_, e1, e2) | TLetCont (_, _, e1, e2) ->
      fold_term f (fold_term f acc e1) e2
  | TIf (c, t, e) ->
      fold_term f (fold_term f (fold_term f acc c) t) e
  | TSelect (e, _) | THalt e -> fold_term f acc e
  | TApp (fn, args) ->
      List.fold_left (fold_term f) (fold_term f acc fn) args
  | TContApp (_, args) | TPrimApp (_, args, _) ->
      List.fold_left (fold_term f) acc args
  | TValue _ | TVar _ | TError _ -> acc

let self_call_args cps =
  fold_term
    (fun acc term ->
      match strip term with
      | TApp (fn, args) -> (
          match strip fn with TVar "self" -> args :: acc | _ -> acc)
      | _ -> acc)
    [] cps.body

let arg_is_var name term =
  match strip term with TVar v -> String.equal v name | _ -> false

let arg_is_unit term =
  match strip term with TValue VUnit -> true | _ -> false

let mentions_step msg =
  let rec has i =
    i + 4 <= String.length msg
    && (String.sub msg i 4 = "step"
       || String.sub msg i 4 = "Step"
       || String.sub msg i 4 = "fuel"
       || has (i + 1))
  in
  has 0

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

let perform_until_88_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-perform-88.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FLAG PIC X VALUE SPACE.
88 IS-OK VALUE "Y".

PROCEDURE DIVISION.
    MAIN.
        PERFORM UNTIL IS-OK
            SET IS-OK TO TRUE
        END-PERFORM.
        GO-BACK.

END CONTRACT review-perform-88.
|}

let compile_and_eval_until_88 () =
  let ast = parse perform_until_88_source in
  let cps_prog = Cabol_cps.Transform.transform_program ast in
  let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps_prog;
      source_files =
        [
          {
            path = "review-perform-88.cabol";
            content = Some perform_until_88_source;
          };
        ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let outcome =
    Cabol_backend.Compile.compile_from_cps
      (Cabol_backend.Backend_config.default ())
      input
  in
  match outcome.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("compile_from_cps failed: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))
  | Some arts -> (
      let sc =
        Cabol_kernel.Sc_fixture.to_script_context_data
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
      in
      match Cabol_backend.Eval_reference.evaluate_validator_with_data arts sc
      with
      | Cabol_backend.Eval_reference.Success _ -> ()
      | Cabol_backend.Eval_reference.Failure msg ->
          assert_bool
            ("PERFORM UNTIL SET 88 must terminate, not burn the step \
              budget: " ^ msg)
            (not (mentions_step msg));
          assert_failure ("PERFORM UNTIL SET 88 rejected: " ^ msg)
      | Cabol_backend.Eval_reference.Unsupported msg ->
          assert_bool
            ("unsupported eval must not be a step-budget miss: " ^ msg)
            (not (mentions_step msg)))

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

let test_h4_set_88_threads_parent_and_compiles _ =
  let cps = transform perform_until_88_source in
  let check = Cabol_cps.Cps_validator.validate_program cps in
  (match check.errors with
   | [] -> ()
   | issues ->
       assert_failure
         ("H4 PERFORM UNTIL SET 88 must be well-formed CPS: "
         ^ String.concat "; "
             (List.map Cabol_cps.Cps_validator.string_of_issue issues)));
  let calls = self_call_args cps in
  assert_bool
    "PERFORM UNTIL SET 88 must recurse through the fix combinator"
    (calls <> []);
  assert_bool
    "SET IS-OK TO TRUE must pass parent WS-FLAG as a loop accumulator \
     (pre-fix collected SetCondition as acc and recursed with unit)"
    (List.exists (fun args -> List.exists (arg_is_var "WS-FLAG") args) calls);
  assert_bool
    "must not recurse with only unit (that DCE's the SET and never terminates)"
    (not
       (List.for_all
          (fun args ->
            match args with [ one ] -> arg_is_unit one | _ -> false)
          calls));
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | None -> skip_if true "CABOL_REVIEW_CLI not set"
  | Some exe ->
      let src = Filename.temp_file "cabol-h4-set88-" ".cabol" in
      let out = Filename.chop_extension src ^ ".uplc" in
      Out_channel.with_open_bin src (fun oc ->
          output_string oc perform_until_88_source);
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
          let status =
            Unix.close_process_full (stdout_ch, stdin_ch, stderr_ch)
          in
          let code =
            match status with Unix.WEXITED c -> c | _ -> 256
          in
          assert_equal
            ~msg:"cabol compile PERFORM UNTIL SET 88 must exit 0" 0 code;
          assert_bool "compiled UPLC exists" (Sys.file_exists out);
          let uplc = In_channel.with_open_bin out In_channel.input_all in
          assert_bool "UPLC nonempty" (String.length (String.trim uplc) > 0);
          compile_and_eval_until_88 ())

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
           "H4 PERFORM UNTIL SET 88 threads parent WS-FLAG"
           >:: test_h4_set_88_threads_parent_and_compiles;
           "C2 CLI compile REDEFINES" >:: test_c2_cli_compile_redefines;
         ])

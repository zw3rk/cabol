(** reg_H4_perform_until_mutations — 2026-09-12 review H4.

    Original repro: [PERFORM UNTIL] mutation threading missed EVALUATE/
    SEARCH/SET/STRING/INSPECT bodies ([| _ -> acc |]), so an [ADD] inside
    [EVALUATE] never advanced the loop counter and a [SET 88 TO TRUE] inside
    the loop never terminated it. [collect_body_mutations] must recurse
    through those containers. *)

open OUnit2
open Cabol_cps.Cps_ast

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-h4.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let transform source = Cir_fixture.lower (parse source)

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
  | TConstr (_, fields) -> List.fold_left (fold_term f) acc fields
  | TCase (s, branches) ->
      List.fold_left (fold_term f) (fold_term f acc s) branches
  | TValue _ | TVar _ | TError _ -> acc

let self_call_args cps =
  (* The range loop binds a fresh self parameter. *)
  fold_term
    (fun acc term ->
      match strip term with
      | TApp (fn, args) -> (
          match strip fn with
          | TVar v when String.starts_with ~prefix:"cir_self_" v ->
              args :: acc
          | _ -> acc)
      | _ -> acc)
    [] cps.body

(* Follow the continuation arguments back to the SET literal. The
   loop counter is also a variable but cannot satisfy this check. *)
let receives_set cps term =
  let bindings = fold_term (fun acc t -> match t with
    | TLetCont (k, [v], _, _) -> (v, k) :: acc
    | _ -> acc) [] cps.body in
  let lets = fold_term (fun acc t -> match t with
    | TLet (v, rhs, _) -> (v, rhs) :: acc
    | _ -> acc) [] cps.body in
  let rec reaches seen t =
    match strip t with
    | TValue (VByteString b) -> Bytes.equal b (Bytes.of_string "Y")
    | TVar v when not (List.mem v seen) ->
        (match List.assoc_opt v lets, List.assoc_opt v bindings with
         | Some rhs, _ -> reaches (v :: seen) rhs
         | None, None -> false
         | None, Some k ->
             fold_term (fun found t -> found || match t with
               | TContApp (target, [x]) when target = k -> reaches (v :: seen) x
               | _ -> false) false cps.body)
    | _ -> false
  in
  reaches [] term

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

let compile_and_eval_until_88 () =
  let ast = parse perform_until_88_source in
  let cps_prog = Cir_fixture.lower ast in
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
    (List.exists (function [_index; acc] -> receives_set cps acc | _ -> false) calls);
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

let () =
  run_test_tt_main
    ("reg-h4-perform-until-mutations"
    >::: [
           "H4 PERFORM UNTIL EVALUATE ADD validates"
           >:: test_h4_perform_until_evaluate_add_validates;
           "H4 PERFORM UNTIL SET 88 threads parent WS-FLAG"
           >:: test_h4_set_88_threads_parent_and_compiles;
         ])

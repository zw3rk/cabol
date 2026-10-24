(** reg_A2 — DEF-A-02: [--validate] false-rejected almost every compiled
    program. [is_valid_force_target] only matched UNFORCED builtin heads,
    but codegen emits every polymorphic builtin FORCED (IfThenElse as
    [Force (Apply (Apply (Apply (Force (Builtin IfThenElse), …)))])), so
    the spine recursion ended on a [Force] node → [InvalidForceTarget].
    [count_builtin_args] had no [Force] case, so arity checks never fired
    for forced builtins; and [ChooseData] was pinned at 6 args where the
    emission (scrutinee + 6 branch lambdas) is 7.

    + the exact TIf emission shape validates; a fully-applied forced
      chooseData (7 args) validates;
    − over-application (IfThenElse + 4th arg, chooseData + 8th arg) is
      still rejected with [InvalidBuiltinArity]; [Force] of a lambda is
      still rejected;
    R end-to-end: a conditional contract compiles with
      [validate_semantics = true] (was BE-UPLC-SEM InvalidForceTarget). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module V = Cabol_uplc.Validator

let fresh =
  let counter = ref 0 in
  fun () ->
    incr counter;
    U.Name (Printf.sprintf "v%d" !counter, !counter)

let conditional_term =
  (* The exact codegen_textual TIf emission shape:
     Force (Apply (Apply (Apply (Force (Builtin IfThenElse), c), t), e)). *)
  let open U in
  let binder = fresh () in
  let applied =
    Apply
      (Apply
         (Apply (Force (Builtin IfThenElse), Var binder), Delay (Constant Unit)),
      Delay Error)
  in
  Lambda (binder, Force applied)

let force_of_lambda =
  let binder = fresh () in
  U.Force (U.Lambda (binder, U.Var binder))

(* The O2 share_forced_builtins shape: the forced builtin is bound once
   to a lambda parameter and every call site forces the Var:
   (lam f_ifThenElse. … (force [f_ifThenElse c (delay t) (delay e)]) …)
     (force (builtin ifThenElse)) *)
let shared_forced_builtin_term =
  let open U in
  let f = fresh () in
  let c = fresh () in
  let body =
    Force
      (Apply
         (Apply
            (Apply (Var f, Var c), Delay (Constant Unit)),
          Delay (Constant Unit)))
  in
  Apply (Lambda (f, Lambda (c, body)), Force (Builtin IfThenElse))

let apply_n f args = List.fold_left (fun acc a -> U.Apply (acc, a)) f args

let fully_applied_choose_data extra_args =
  let scrutinee = U.Constant (U.Data (U.I Z.zero)) in
  let branches = List.init (6 + extra_args) (fun _ -> U.Lambda (fresh (), U.Constant Unit)) in
  apply_n (U.Force (U.Builtin ChooseData)) (scrutinee :: branches)

let check term =
  match V.validate_program (U.mk_program term) with
  | V.Valid -> []
  | V.Invalid errors -> errors

let test_conditional_emission_is_valid _ =
  assert_equal ~msg:"TIf emission shape must validate" [] (check conditional_term)

let test_shared_forced_builtin_shape_is_valid _ =
  assert_equal
    ~msg:"share_forced_builtins call shape (Force of Var spine) must validate"
    []
    (check shared_forced_builtin_term)

let test_choose_data_seven_args_is_valid _ =
  assert_equal ~msg:"forced chooseData with 7 term args must validate" []
    (check (fully_applied_choose_data 0))

let test_choose_data_eight_args_rejected _ =
  assert_bool "chooseData over-application (8 args) must be rejected"
    (List.exists
       (function
         | V.InvalidBuiltinArity (U.ChooseData, 7, 8) -> true
         | _ -> false)
       (check (fully_applied_choose_data 1)))

let test_if_then_else_over_application_rejected _ =
  let open U in
  let term =
    Force
      (Apply
         (Apply
            ( Apply
                ( Apply (Force (Builtin IfThenElse), Constant (Bool true)),
                  Delay (Constant Unit) ),
              Delay (Constant Unit) ),
            Delay (Constant Unit)))
  in
  assert_bool
    "ifThenElse over-application (4 args) must be rejected"
    (List.exists
       (function
         | V.InvalidBuiltinArity (U.IfThenElse, 3, 4) -> true
         | _ -> false)
       (check term))

let test_force_of_lambda_still_rejected _ =
  assert_bool
    "Force of a lambda must still be an InvalidForceTarget"
    (List.exists
       (function V.InvalidForceTarget _ -> true | _ -> false)
       (check force_of_lambda))

(* CORRECTNESS-4: and/or/xorByteString take a fill Bool plus two
   bytestrings (arity 3) everywhere they are evaluated and emitted;
   the validator pinned them at 2, rejecting saturated calls. *)
let and_byte_string_applied extra_args =
  let open U in
  let args =
    Constant (Bool true)
    :: Constant (ByteString (Bytes.of_string "\xf0"))
    :: Constant (ByteString (Bytes.of_string "\x0f"))
    :: List.init extra_args (fun _ -> Constant Unit)
  in
  apply_n (Force (Builtin AndByteString)) args

let test_and_byte_string_three_args_is_valid _ =
  assert_equal ~msg:"forced andByteString with 3 term args must validate" []
    (check (and_byte_string_applied 0))

let test_and_byte_string_four_args_rejected _ =
  assert_bool "andByteString over-application (4 args) must be rejected"
    (List.exists
       (function
         | V.InvalidBuiltinArity (U.AndByteString, 3, 4) -> true
         | _ -> false)
       (check (and_byte_string_applied 1)))

(* ---- R end-to-end: --validate accepts a conditional contract ---- *)

let conditional_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-a2.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC S9(4) VALUE 5.

PROCEDURE DIVISION.
    MAIN.
        IF WS-N IS GREATER THAN 3
            ACCEPT
        ELSE
            REJECT BECAUSE "too small"
        END-IF.
        GO-BACK.

END CONTRACT reg-a2.
|}

let compile_validating source =
  let ast =
    match Cabol_parser.Parse.parse_string ~filename:"reg-a2.cabol" source with
    | Ok prog -> prog
    | Error err -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)
  in
  let cps_prog = Cabol_cps.Transform.transform_program ast in
  let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps_prog;
      source_files = [ { path = "reg-a2.cabol"; content = Some source } ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let config =
    {
      (Cabol_backend.Backend_config.default ()) with
      Cabol_backend.Backend_config.validate_semantics = true;
    }
  in
  Cabol_backend.Compile.compile_from_cps config input

let contains_string haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let test_conditional_contract_compiles_with_validate _ =
  let outcome = compile_validating conditional_source in
  let sem_errors =
    List.filter
      (fun d -> contains_string (Cabol_backend.Diagnostic.to_string d) "BE-UPLC-SEM")
      outcome.Cabol_backend.Compile.diagnostics
  in
  (match outcome.Cabol_backend.Compile.artifacts with
   | Some _ -> ()
   | None ->
       assert_failure
         ("--validate compile failed: "
         ^ String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string
                outcome.Cabol_backend.Compile.diagnostics)));
  assert_equal ~msg:"--validate must emit no BE-UPLC-SEM diagnostics" []
    (List.map Cabol_backend.Diagnostic.to_string sem_errors)

let () =
  run_test_tt_main
    ("reg-a2-validate-forced-builtins"
    >::: [
           "TIf emission shape validates" >:: test_conditional_emission_is_valid;
           "share_forced_builtins call shape validates"
           >:: test_shared_forced_builtin_shape_is_valid;
           "forced chooseData (7 args) validates" >:: test_choose_data_seven_args_is_valid;
           "chooseData (8 args) still rejected" >:: test_choose_data_eight_args_rejected;
           "ifThenElse (4 args) still rejected"
           >:: test_if_then_else_over_application_rejected;
           "Force of lambda still rejected" >:: test_force_of_lambda_still_rejected;
           "andByteString (3 args) validates"
           >:: test_and_byte_string_three_args_is_valid;
           "andByteString (4 args) still rejected"
           >:: test_and_byte_string_four_args_rejected;
           "conditional contract compiles with --validate"
           >:: test_conditional_contract_compiles_with_validate;
         ])

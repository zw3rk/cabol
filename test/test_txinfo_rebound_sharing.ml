(** TxInfo rebinding disables preamble sharing (cabol-context-once fix).

    A legal raw-Data [MOVE] to the TxInfo root rebinds the name with
    [TLet] and no [local_overrides] entry. TxInfo field reads must
    then decode the rebound value at the read location instead of
    projecting the preamble's entry decode. These value-level cells
    are the reviewer's rebound reproducer: each pins the baseline
    verdict and rejection kind, so a resurrected sharing bug fails
    here (pre-fix: two spurious accepts and one spurious check
    rejection). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast

let i n = U.I (Z.of_int n)
let constr tag fields = (U.Constr (Z.of_int tag, fields) : U.data)

(* Closure booleans are Data constrs: True = Constr 1, False = Constr 0. *)
let finite time = constr 1 [ i time ]
let bound extended closed = constr 0 [ extended; constr (if closed then 1 else 0) [] ]

(* Half-open [lower, upper): closed finite lower bound, open finite
   upper bound — the shape scripts/cost/contexts.py builds. *)
let interval_half_open lower upper =
  constr 0 [ bound (finite lower) true; bound (finite upper) false ]

let txinfo upper =
  let fields = List.init 16 (fun _ -> i 0) in
  let with_range =
    List.mapi (fun index field -> if index = 7 then interval_half_open 1000 upper else field) fields
  in
  constr 0 with_range

let tx_out_ref = constr 0 [ U.B (Bytes.make 32 '\000'); i 0 ]
let just datum = constr 0 [ datum ]
let spending_info = constr 1 [ tx_out_ref; just (constr 0 []) ]

let script_context entry_upper redeemer =
  constr 0 [ txinfo entry_upper; redeemer; spending_info ]

type outcome =
  | Accept
  | Reject of string
  | Compile_failed of string
  | Unsupported of string

let rebound_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 EXPIRY PIC S9(18) USAGE COMP-5 VALUE 3000.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           MOVE REDEEMER TO TX-INFO.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

(* Same program without the rebinding: the entry range is validated
   directly, and preamble sharing stays on. *)
let immutable_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. IMMUTABLE-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 EXPIRY PIC S9(18) USAGE COMP-5 VALUE 3000.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
       END CONTRACT IMMUTABLE-TXINFO.
|}

let eval_source source context =
  match Cabol_parser.Parse.parse_string ~filename:"rebound_txinfo.cabol" source with
  | Error err -> Compile_failed ("parse: " ^ Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cabol_cps.Transform.transform_program ast in
        let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
        let input : Cabol_backend.Backend_input.t =
          { program = cps_prog;
            source_files = [];
            field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None }
        in
        match
          (Cabol_backend.Compile.compile_from_cps (Cabol_backend.Backend_config.default ()) input)
            .artifacts
        with
        | None -> Compile_failed "compile produced no artifacts"
        | Some arts -> (
            match Cabol_backend.Eval_reference.evaluate_validator_with_data arts context with
            | result when Cabol_backend.Eval_reference.is_unit_success result -> Accept
            | Cabol_backend.Eval_reference.Success _ -> Reject "non-unit success"
            | Cabol_backend.Eval_reference.Failure msg -> Reject msg
            | Cabol_backend.Eval_reference.Unsupported msg -> Unsupported msg)
      with Cabol_cps.Transform_error.Error e ->
        Compile_failed (Cabol_cps.Transform_error.to_string e))

let expect_accept ~label source context =
  match eval_source source context with
  | Accept -> ()
  | Reject msg | Compile_failed msg | Unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)

(* CBL-57 (user decision 2026-10-24): a write to a LINKAGE item is a
   located compile error. The rebinding program below used to pin the
   context-once preamble-sharing behavior (entry range [1000,2000)
   with a rebound TxInfo root: malformed rebound stayed an evaluator
   fault, a late rebound kept the expiry check, a valid rebound
   accepted). The user decision converts it to a refusal pin: MOVE
   REDEEMER TO TX-INFO writes the LINKAGE item TX-INFO (REDEEMER is
   only read) and is refused naming the destination. The
   immutable-root control below keeps pinning the sharing-on path,
   which is unchanged. *)
let test_rebound_refused _ =
  (* Round 3: the CBL-57 refusal lives in the CPS transform, which
     fails fast with the first refusal. The program is otherwise
     valid, so the transform raises the single [LinkageWrite] naming
     TX-INFO. *)
  match Cabol_parser.Parse.parse_string ~filename:"rebound_txinfo.cabol" rebound_source with
  | Error err ->
      assert_failure
        (Printf.sprintf "rebound program must parse: %s"
           (Cabol_parser.Parse.format_error err))
  | Ok program -> (
      match Cabol_validation.Validator.validate_program program with
      | Cabol_validation.Validator.Invalid errors ->
          assert_failure
            (Printf.sprintf "rebound program: expected clean validation, got: %s"
               (String.concat "; "
                  (List.map
                     Cabol_validation.Validator.format_validation_error
                     errors)))
      | Cabol_validation.Validator.Valid -> (
          match
            (try
               let _ = Cabol_cps.Transform.transform_program program in
               None
             with Cabol_cps.Transform_error.Error
                    (Cabol_cps.Transform_error.LinkageWrite (_, message)) ->
               Some message
                | Cabol_cps.Transform_error.Error err ->
                  assert_failure
                    (Printf.sprintf "rebound program: expected CBL-57 refusal, got: %s"
                       (Cabol_cps.Transform_error.to_string err)))
          with
          | None ->
              assert_failure
                "rebound program: expected CBL-57 refusal, lowered"
          | Some message ->
              assert_equal
                "TX-INFO is a LINKAGE item (read-only transaction input); \
                 MOVE it into a WORKING-STORAGE item and write that."
                message
                ~msg:"rebound program must be refused naming TX-INFO"))

let test_immutable_root_accepts _ =
  (* Control: without the rebinding the entry range [1000,2000) is
     validated directly and accepts. *)
  expect_accept ~label:"immutable root" immutable_source (script_context 2000 (i 0))

let suite =
  "txinfo-rebound-sharing"
  >::: [ "rebound program refused (CBL-57)" >:: test_rebound_refused;
         "immutable root control accepts" >:: test_immutable_root_accepts ]

let () = run_test_tt_main suite

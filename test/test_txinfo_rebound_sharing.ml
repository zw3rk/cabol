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
let constr tag fields = U.Constr (Z.of_int tag, fields)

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

let contains haystack needle =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    true
  with Not_found -> false

let expect_accept ~label source context =
  match eval_source source context with
  | Accept -> ()
  | Reject msg | Compile_failed msg | Unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)

(* The reference evaluator renders an explicit program rejection
   ([TError], the pluc `check` kind) as "error term" and a builtin
   fault (the pluc `evaluator` kind) with the builtin's message, so
   the two rejection kinds pin exactly. *)
let expect_check_reject ~label source context =
  match eval_source source context with
  | Reject "error term" -> ()
  | Reject msg ->
      assert_failure (Printf.sprintf "%s: expected check rejection, got fault %S" label msg)
  | Accept ->
      assert_failure (Printf.sprintf "%s: expected check rejection, got accept" label)
  | Compile_failed msg | Unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected check rejection, got %s" label msg)

(* An evaluator fault (builtin applied to the wrong Data shape) must
   stay a fault: it must reject with the builtin's message, and must
   not masquerade as the program's explicit expiry check. *)
let expect_evaluator_fault ~label source context =
  match eval_source source context with
  | Reject msg when contains msg "unConstrData" -> ()
  | Reject msg ->
      assert_failure (Printf.sprintf "%s: expected evaluator fault, got %S" label msg)
  | Accept ->
      assert_failure (Printf.sprintf "%s: expected evaluator fault, got accept" label)
  | Compile_failed msg | Unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected evaluator fault, got %s" label msg)

let test_malformed_rebound_is_fault _ =
  (* Entry range [1000,2000), redeemer Integer 0: decoding the rebound
     value faults instead of accepting on the entry range. *)
  expect_evaluator_fault ~label:"malformed rebound" rebound_source (script_context 2000 (i 0))

let test_late_rebound_keeps_check _ =
  (* Entry range [1000,2000), redeemer range [1000,4000): the expiry
     predicate applies to the assigned value and rejects. *)
  expect_check_reject ~label:"rebound range too late" rebound_source (script_context 2000 (txinfo 4000))

let test_valid_rebound_accepts _ =
  (* Entry range [1000,4000), redeemer range [1000,2000): the assigned
     value satisfies the predicate. *)
  expect_accept ~label:"rebound range valid" rebound_source (script_context 4000 (txinfo 2000))

let test_immutable_root_accepts _ =
  (* Control: without the rebinding the entry range [1000,2000) is
     validated directly and accepts. *)
  expect_accept ~label:"immutable root" immutable_source (script_context 2000 (i 0))

let suite =
  "txinfo-rebound-sharing"
  >::: [ "malformed rebound stays an evaluator fault" >:: test_malformed_rebound_is_fault;
         "late rebound keeps the expiry check" >:: test_late_rebound_keeps_check;
         "valid rebound accepts" >:: test_valid_rebound_accepts;
         "immutable root control accepts" >:: test_immutable_root_accepts ]

let () = run_test_tt_main suite

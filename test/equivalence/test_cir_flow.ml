(** Regression tests for Review #7/#9 flow soundness in [Cabol_cir]:
    paragraph PERFORM returns must carry transitive modified state,
    loop-carried state must survive PERFORMed bodies, reversed
    PERFORM VARYING comparisons must normalize to the right exclusive
    bound, and non-unit / variable steps must be refused rather than
    miscompiled with a unit-step range index. *)

open OUnit2

module IR = Cabol_backend.Cardano_ir

let tmpdir = Filename.temp_dir "cir-flow" ""

let write_src name text =
  let path = Filename.concat tmpdir (name ^ ".cabol") in
  let oc = open_out path in
  output_string oc text;
  close_out oc;
  path

let lower_src name text =
  let path = write_src name text in
  match Cabol_parser.Parse.parse_file ~copy_dirs:[] path with
  | Error _ -> assert_failure (name ^ ": parse failed")
  | Ok prog -> Cabol_cir.lower_and_validate ~source_path:path prog

let header =
  "       IDENTIFICATION DIVISION.\n\
   \       CONTRACT-ID. CIR-FLOW-TEST.\n\
   \       AUTHOR. \"CABOL-TEST-SUITE\".\n\
   \       DATE-WRITTEN. \"2026-12-12\".\n\
   \       SCRIPT-PURPOSE. SPENDING.\n\
   \       ENVIRONMENT DIVISION.\n\
   \       CONFIGURATION SECTION.\n\
   \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
   \       DATA DIVISION.\n\
   \       WORKING-STORAGE SECTION.\n\
   \       01 WS-SUM  PIC S9(18) USAGE COMP-5 VALUE 0.\n\
   \       01 WS-IDX  PIC S9(18) USAGE COMP-5 VALUE 0.\n\
   \       01 WS-STEP PIC S9(18) USAGE COMP-5 VALUE 2.\n\
   \       LINKAGE SECTION.\n\
   \       01 SCRIPT-CONTEXT.\n\
   \       05 D-TRANSACTION.\n\
   \           10 FILLER PIC X(1).\n\
   \       05 D-REDEEMER.\n\
   \           10 FILLER PIC X(1).\n\
   \       05 SCRIPT-INFO.\n\
   \           10 D-DATUM.\n\
   \               15 FILLER PIC X(1).\n\
   \       PROCEDURE DIVISION.\n"

let end_contract = "       END CONTRACT CIR-FLOW-TEST.\n"

(* Review #7 probe shape: writer paragraph, then reader paragraph. *)
let perform_src =
  header
  ^ "       MAIN.\n\
     \           PERFORM LOAD-SUM.\n\
     \           PERFORM CHECK-SUM.\n\
     \           ACCEPT.\n\
     \       LOAD-SUM.\n\
     \           MOVE 7 TO WS-SUM.\n\
     \       CHECK-SUM.\n\
     \           IF WS-SUM = 7\n\
     \              REJECT BECAUSE \"must see seven\"\n\
     \           END-IF.\n"
  ^ end_contract

let loop_src until =
  header
  ^ "       MAIN.\n\
     \           PERFORM VARYING WS-IDX FROM 1 BY 1\n\
     \                   UNTIL " ^ until ^ "\n\
     \              ADD WS-IDX TO WS-SUM\n\
     \           END-PERFORM.\n\
     \           ACCEPT.\n"
  ^ end_contract

let loop_step_src by =
  header
  ^ "       MAIN.\n\
     \           PERFORM VARYING WS-IDX FROM 1 BY " ^ by ^ "\n\
     \                   UNTIL WS-IDX IS GREATER THAN 10\n\
     \              ADD WS-IDX TO WS-SUM\n\
     \           END-PERFORM.\n\
     \           ACCEPT.\n"
  ^ end_contract

(* Loop-carried accumulation through a PERFORMed paragraph. *)
let loop_carry_src =
  header
  ^ "       MAIN.\n\
     \           PERFORM 3 TIMES\n\
     \              PERFORM INC-SUM\n\
     \           END-PERFORM.\n\
     \           PERFORM CHECK-SUM.\n\
     \           ACCEPT.\n\
     \       INC-SUM.\n\
     \           ADD 1 TO WS-SUM.\n\
     \       CHECK-SUM.\n\
     \           IF WS-SUM = 3\n\
     \              REJECT BECAUSE \"must see three\"\n\
     \           END-IF.\n"
  ^ end_contract

let collect_for_his (prog : IR.program) : IR.expr list =
  let acc = ref [] in
  let rec go (e : IR.expr) =
    match e with
    | IR.EForRange (s, _) ->
        acc := s.IR.for_hi :: !acc;
        go s.IR.for_lo;
        go s.IR.for_acc_init;
        go s.IR.for_body
    | IR.ELet (_, _, a, b, _) -> go a; go b
    | IR.EIf (a, b, c, _) -> go a; go b; go c
    | IR.EBinop (_, a, b, _) -> go a; go b
    | IR.EUnop (_, a, _) -> go a
    | IR.ECall (_, args, _) -> List.iter go args
    | IR.EMakeRecord (_, xs, _) | IR.EMakeVariant (_, _, xs, _) ->
        List.iter go xs
    | IR.EProject (a, _, _) -> go a
    | IR.EMatchVariant (s, arms, _) ->
        go s;
        List.iter (fun (a : IR.match_arm) -> go a.IR.arm_body) arms
    | IR.EFold (s, _) -> go s.IR.fold_acc_init; go s.IR.fold_body
    | _ -> ()
  in
  go prog.IR.body;
  List.iter (fun (f : IR.fn_decl) -> go f.IR.fn_body) prog.IR.fns;
  !acc

let collect_for_acc_tys (prog : IR.program) : IR.ty list =
  let acc = ref [] in
  let rec go (e : IR.expr) =
    match e with
    | IR.EForRange (s, _) ->
        acc := s.IR.for_acc_ty :: !acc;
        go s.IR.for_lo;
        go s.IR.for_hi;
        go s.IR.for_acc_init;
        go s.IR.for_body
    | IR.ELet (_, _, a, b, _) -> go a; go b
    | IR.EIf (a, b, c, _) -> go a; go b; go c
    | IR.EBinop (_, a, b, _) -> go a; go b
    | IR.EUnop (_, a, _) -> go a
    | IR.ECall (_, args, _) -> List.iter go args
    | IR.EMakeRecord (_, xs, _) | IR.EMakeVariant (_, _, xs, _) ->
        List.iter go xs
    | IR.EProject (a, _, _) -> go a
    | IR.EMatchVariant (s, arms, _) ->
        go s;
        List.iter (fun (a : IR.match_arm) -> go a.IR.arm_body) arms
    | IR.EFold (s, _) -> go s.IR.fold_acc_init; go s.IR.fold_body
    | _ -> ()
  in
  go prog.IR.body;
  List.iter (fun (f : IR.fn_decl) -> go f.IR.fn_body) prog.IR.fns;
  !acc

let is_int e n = match e with IR.EInt (z, _) -> Z.equal z (Z.of_int n) | _ -> false

let is_bound_plus_one e =
  match e with
  | IR.EBinop (IR.Add, _, IR.EInt (z, _), _) -> Z.equal z Z.one
  | _ -> false

let expect_ok name prog_res =
  match prog_res with
  | Ok p -> p
  | Error diags ->
      assert_failure
        (name ^ " expected lowering, got: "
         ^ String.concat "; "
             (List.map (fun (d : Cabol_backend.Diagnostic.t) -> d.message) diags))

let expect_fallback name prog_res =
  match prog_res with
  | Ok _ -> assert_failure (name ^ " expected explicit fallback refusal, lowered")
  | Error diags ->
      assert_equal ~msg:(name ^ " refusal code")
        [ Cabol_cir.fallback_code ]
        (List.map (fun (d : Cabol_backend.Diagnostic.t) -> d.code) diags)

let test_perform_return_carries_writes _ctx =
  let prog = expect_ok "perform" (lower_src "perform" perform_src) in
  let load =
    List.find_opt
      (fun (f : IR.fn_decl) -> String.equal f.IR.fn_name "LOAD-SUM")
      prog.IR.fns
  in
  match load with
  | None -> assert_failure "LOAD-SUM paragraph fn missing"
  | Some f ->
      (* WS-SUM is S9(18): its write must survive in the return type. *)
      assert_equal ~msg:"LOAD-SUM return carries WS-SUM" IR.TInt f.IR.fn_return

let test_loop_carry_through_perform _ctx =
  let prog = expect_ok "loop-carry" (lower_src "loop_carry" loop_carry_src) in
  let tys = collect_for_acc_tys prog in
  let carries_sum =
    List.exists
      (fun ty ->
        match ty with
        | IR.TInt -> true (* single-mod join of WS-SUM *)
        | IR.TRecord { fields; _ } ->
            List.exists (fun (n, _) -> String.equal n "WS-SUM") fields
        | _ -> false)
      tys
  in
  assert_bool "loop accumulator carries WS-SUM written via PERFORM" carries_sum

let test_loop_reversed_less_than _ctx =
  let prog =
    expect_ok "loop-rev"
      (lower_src "loop_rev" (loop_src "10 IS LESS THAN WS-IDX"))
  in
  let his = collect_for_his prog in
  assert_bool "reversed 10 < WS-IDX gives exclusive bound 11"
    (List.exists is_bound_plus_one his)

let test_loop_reversed_not_greater _ctx =
  let prog =
    expect_ok "loop-rev-ng"
      (lower_src "loop_rev_ng" (loop_src "10 IS NOT GREATER THAN WS-IDX"))
  in
  let his = collect_for_his prog in
  (* 10 <= WS-IDX  <=>  WS-IDX >= 10: exclusive bound is exactly 10. *)
  assert_bool "reversed 10 <= WS-IDX gives exclusive bound 10"
    (List.exists (fun e -> is_int e 10) his && not (List.exists is_bound_plus_one his))

let test_loop_var_left_control _ctx =
  let prog =
    expect_ok "loop-control"
      (lower_src "loop_control" (loop_src "WS-IDX IS GREATER THAN 10"))
  in
  assert_bool "WS-IDX > 10 gives exclusive bound 11"
    (List.exists is_bound_plus_one (collect_for_his prog))

let test_loop_variable_step_refused _ctx =
  expect_fallback "loop-step-var"
    (lower_src "loop_step_var" (loop_step_src "WS-STEP"))

let test_loop_literal_step_refused _ctx =
  expect_fallback "loop-step-2" (lower_src "loop_step_2" (loop_step_src "2"))

let suite =
  "CIR flow soundness"
  >::: [
         "PERFORM return carries writes read by later paragraph"
         >:: test_perform_return_carries_writes;
         "loop-carried state through PERFORMed body" >:: test_loop_carry_through_perform;
         "reversed UNTIL 10 < idx bound" >:: test_loop_reversed_less_than;
         "reversed UNTIL 10 <= idx bound" >:: test_loop_reversed_not_greater;
         "UNTIL idx > 10 control bound" >:: test_loop_var_left_control;
         "variable PERFORM VARYING step refused" >:: test_loop_variable_step_refused;
         "literal BY 2 step refused" >:: test_loop_literal_step_refused;
       ]

let () = run_test_tt_main suite
